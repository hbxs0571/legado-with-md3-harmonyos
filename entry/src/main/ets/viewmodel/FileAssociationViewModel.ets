/**
 * 外部文件打开 / 分享进来时的分派容器。
 *
 * 上游：`ui/association/FileAssociationViewModel.kt`（66 行）+ `FileAssociationActivity.kt`（281 行）。
 *
 * 上游四个出口：
 *   `importBookLiveData<Uri>`  —— 是书籍文件，交给 `FileAssociationActivity` 走导入确认
 *   `onLineImportLive<Uri>`    —— 不是本地 scheme，交给 `OnLineImportActivity` 按地址导入
 *   `openBookLiveData<Book>`   —— 已导入的书，直接打开
 *   `notSupportedLiveData<Pair<Uri,String>>` —— 不支持的类型，提示文件名
 *
 * `dispatchIntent(uri)` 的分派（上游 :30-51）：
 *   content/file scheme → `FileDoc.fromUri(uri, false)`
 *     文件名匹配 `AppPattern.archiveFileRegex` → `ArchiveUtils.deCompress(TEMP_PATH)`，
 *     过滤 `bookFileRegex` 后逐条 `dispatch(FileDoc.fromFile(it))`
 *     否则单文件 `dispatch(fileDoc)`
 *   非本地 scheme → `onLineImportLive.postValue(uri)`
 *   `onError` → `"无法打开文件\n${it.localizedMessage}"` + `AppLog.put`
 *
 * `dispatch(fileDoc)`（上游 :53-64）：
 *   先 `runCatching { if (fileDoc.openInputStream().getOrNull().isJson()) { importJson(uri); return } }`
 *   再 `name.matches(bookFileRegex)` → `importBookLiveData`
 *   否则 `notSupportedLiveData.postValue(Pair(uri, name))`
 *
 * 本地对应物：
 *   - 压缩包：`data/ArchiveImporter.ets` 的 `isArchiveUri`/`listBookEntries`/
 *     `importFromUri`/`importFromUriEntries`（已实现解压 + 逐条入库 + 漫画判定）
 *   - 本地书导入：`data/BookRepository.importLocalBook(context, ...)` / `importLocalBooks`
 *   - JSON 导入：由宿主分派到对应的 Import 容器（书源/规则/主题…），这里只报出「这是 JSON」
 *
 * 与上游的一处形态差异：鸿蒙没有 `startActivity` + LiveData 这套，改为
 * 容器发效果（effect），宿主 `pages/Index.ets` 收到后决定弹哪个面板。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { ArchiveImporter } from '../data/repository/ArchiveImporter';
import { BookRepository } from '../data/repository/BookRepository';
import { Book } from '../model/Book';
import { ImportTextSource } from '../data/model/ImportTextSource';

/** 分派结果种类。 */
export enum FileAssociationOutcomeKind {
  /** 是书籍文件，需要宿主弹「导入到书架」确认。 */
  ImportBook = 'ImportBook',
  /** 不是本地 scheme，需要宿主按地址在线导入。 */
  OnLineImport = 'OnLineImport',
  /** 已成功导入，直接打开这本书。 */
  OpenBook = 'OpenBook',
  /** 不支持的类型。 */
  NotSupported = 'NotSupported',
  /** 是 JSON 文件，宿主按内容分派到书源/规则/主题等导入流程。 */
  ImportJson = 'ImportJson',
  /** 出错。 */
  Error = 'Error'
}

/** 分派结果。 */
export interface FileAssociationOutcome {
  kind: FileAssociationOutcomeKind;
  /** 原始 uri。 */
  uri: string;
  /** 文件名（NotSupported 时用于提示，OpenBook 时是书名）。 */
  name: string;
  /** 出错文案或提示文案；无则为空串。 */
  message: string;
  /** OpenBook 时的书对象；其它种类为 undefined。 */
  book: Book | undefined;
}

export function fileAssociationOutcome(kind: FileAssociationOutcomeKind, uri: string,
  name: string, message: string, book: Book | undefined): FileAssociationOutcome {
  return { kind: kind, uri: uri, name: name, message: message, book: book };
}

/**
 * 上游 `AppPattern.bookFileRegex`（`app/src/main/java/io/legado/app/constant/AppPattern.kt`）：
 *   `.*\.(txt|epub|pdf|mobi|azw3|azw|prc|pdb|updb|zip|rar|7z|cbz|cbr)$`
 * 大小写不敏感。压缩包也在里面 —— 上游先按 `archiveFileRegex` 拆包，拆出来的条目再走这一条。
 */
const BOOK_FILE_REGEX = /\.(txt|epub|pdf|mobi|azw3|azw|prc|pdb|updb|zip|rar|7z|cbz|cbr)$/i;

/** 上游 `AppPattern.archiveFileRegex`：`.*\.(zip|rar|7z|cbz|cbr)$`，大小写不敏感。 */
const ARCHIVE_FILE_REGEX = /\.(zip|rar|7z|cbz|cbr)$/i;

/** 上游 `R.string.unknown_error` 之外的本地兜底文案（与上游 `无法打开文件` 一致）。 */
const OPEN_FILE_FAILED = '无法打开文件';

export class FileAssociationViewModel {
  private bookRepository: BookRepository;
  private notifyOutcome: (outcome: FileAssociationOutcome) => void =
    (_outcome: FileAssociationOutcome): void => {};

  constructor(bookRepository: BookRepository) {
    this.bookRepository = bookRepository;
  }

  bindOutcomeSink(sink: (outcome: FileAssociationOutcome) => void): void {
    this.notifyOutcome = sink;
  }

  dispose(): void {
    this.notifyOutcome = (_outcome: FileAssociationOutcome): void => {};
  }

  /** 对齐上游 `name.matches(bookFileRegex)`。 */
  static isBookFile(name: string): boolean {
    return BOOK_FILE_REGEX.test(name);
  }

  /** 对齐上游 `name.matches(archiveFileRegex)`。 */
  static isArchiveFile(name: string): boolean {
    return ARCHIVE_FILE_REGEX.test(name);
  }

  /**
   * 上游 `dispatchIntent(uri)`。
   *
   * 鸿蒙侧的 URI 形态：`file://` / `content://`（picker 返回）与 `http(s)://`（分享链接）。
   * 上游判定 `uri.isContentScheme() || uri.isFileScheme()`，本地等价判定用
   * `ImportTextSource.isUri`（同一条规则：`content://` 或 `file://`）。
   */
  async dispatchIntent(context: Context, uri: string): Promise<void> {
    const trimmed = uri.trim();
    if (trimmed.length === 0) {
      return;
    }
    if (!ImportTextSource.isUri(trimmed)) {
      // 非本地 scheme：上游 `onLineImportLive.postValue(uri)`。
      this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.OnLineImport,
        trimmed, FileAssociationViewModel.fileNameOf(trimmed), '', undefined));
      return;
    }
    try {
      const name = FileAssociationViewModel.fileNameOf(trimmed);
      if (FileAssociationViewModel.isArchiveFile(name)) {
        // 上游 `ArchiveUtils.deCompress(fileDoc, TEMP_PATH) { it.matches(bookFileRegex) }`
        // 后逐条 `dispatch(FileDoc.fromFile(it))`；本地 `ArchiveImporter.listBookEntries`
        // 就是「解压后过滤出书籍条目」的等价物。
        const entries = await ArchiveImporter.listBookEntries(context, trimmed);
        if (entries.length === 0) {
          this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.NotSupported,
            trimmed, name, '', undefined));
          return;
        }
        // 压缩包整体交给宿主做「多选导入确认」（上游 `FileAssociationActivity` 的多选列表）；
        // 上游在这里是逐条 dispatch，但每条最终都落到 importBookLiveData，
        // 宿主拿到 ImportBook 后一次弹多选，行为等价。
        this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.ImportBook,
          trimmed, name, '', undefined));
        return;
      }
      await this.dispatchFile(context, trimmed, name);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`${OPEN_FILE_FAILED}\n${message}`, error instanceof Error ? error : undefined);
      this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.Error,
        trimmed, '', `${OPEN_FILE_FAILED}\n${message}`, undefined));
    }
  }

  /**
   * 上游 `dispatch(fileDoc)`：
   *   先试 JSON（`fileDoc.openInputStream().getOrNull().isJson()`），再按书名匹配，最后报不支持。
   */
  private async dispatchFile(context: Context, uri: string, name: string): Promise<void> {
    // 上游 `isJson()`：trim 后以 `{` 或 `[` 开头。这里直接读文件首字节判断更省，
    // 但上游是整份读进来再判，本地也整份读（JSON 文件本来就小）。
    let head = '';
    try {
      head = ImportTextSource.readUriText(uri).trim();
    } catch (error) {
      // 上游 `runCatching {}.onFailure { AppLog.put("尝试导入为JSON文件失败\n...") }`：
      // 读失败不算致命，继续走书名判定。
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`尝试导入为JSON文件失败\n${message}`, error instanceof Error ? error : undefined);
    }
    if (head.startsWith('{') || head.startsWith('[')) {
      this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.ImportJson,
        uri, name, '', undefined));
      return;
    }
    if (FileAssociationViewModel.isBookFile(name)) {
      // 上游 `importBookLiveData.postValue(fileDoc.uri)`，真正的导入在
      // `FileAssociationActivity` 里调 `LocalBook.importFile`；本地交给宿主弹确认。
      this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.ImportBook,
        uri, name, '', undefined));
      return;
    }
    this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.NotSupported,
      uri, name, '', undefined));
  }

  /**
   * 上游 `importBook(uri)` → `LocalBook.importFile(uri)` → `openBookLiveData`。
   *
   * 本地把「导入」与「打开」分成两步：宿主在确认面板点「导入」后调这里，
   * 成功则直接回 `OpenBook`。
   */
  async importBook(context: Context, uri: string, name: string): Promise<void> {
    try {
      // 上游 `LocalBook.importFile(uri)` 是「已知 uri，直接导入」。
      // 本地对应的是 `importSingleUri(context, uri)`；`importLocalBook(context)`
      // 会先弹系统选择器，不适合这条已有 uri 的路径。
      const created = await this.bookRepository.importSingleUri(context, uri);
      if (created === undefined || created.book === undefined) {
        this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.Error,
          uri, name, '导入书籍失败', undefined));
        return;
      }
      this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.OpenBook,
        uri, created.book.title, '', created.book));
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`导入书籍失败\n${message}`, error instanceof Error ? error : undefined);
      this.notifyOutcome(fileAssociationOutcome(FileAssociationOutcomeKind.Error,
        uri, name, `导入书籍失败\n${message}`, undefined));
    }
  }

  /**
   * 从 uri 取文件名。上游用 `FileDoc.fromUri(...).name`（`DocumentFile.getName()`）。
   * 本地没有 DocumentFile，按最后一个 `/` 之后、去掉查询串即可 ——
   * 鸿蒙 picker 返回的 `file://...` 与 `content://...` 都符合这个形状。
   */
  static fileNameOf(uri: string): string {
    let path = uri;
    const queryIndex = path.indexOf('?');
    if (queryIndex >= 0) {
      path = path.substring(0, queryIndex);
    }
    const slashIndex = path.lastIndexOf('/');
    const raw = slashIndex >= 0 ? path.substring(slashIndex + 1) : path;
    try {
      return decodeURIComponent(raw);
    } catch (_) {
      return raw;
    }
  }
}
