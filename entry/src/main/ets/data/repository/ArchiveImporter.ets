import { fileIo } from '@kit.CoreFileKit';
// 归档解压走自编译的 libarchive（entry/src/main/cpp/archive_bridge.cpp）：
// 系统自带的 liboharchive.so 读取端是裁剪实现，实测只认 zip，而上游
// utils/compress/LibArchiveUtils.kt 用的是完整 libarchive 绑定，zip/tar/rar/rar5/7z 全开。
import { extract as extractArchive } from 'liblegadoarchive.so';
import { Book } from '../../model/Book';
import { BookRepository, CreatedLocalBook } from './BookRepository';
import { EpubRepository } from './EpubRepository';
import { appContainer } from '../../di/AppContainer';

/** 压缩包展开结果：可逐本落库的书 + 解析失败的书文件数。 */
export interface ArchiveImportResult {
  books: CreatedLocalBook[];
  failedCount: number;
}

/** 上游 AppPattern.kt:46 bookFileRegex 的等价后缀表。 */
const BOOK_SUFFIXES: string[] = ['.txt', '.epub', '.umd', '.pdf', '.mobi', '.azw3', '.azw'];
/** 上游 AppPattern.kt:48 archiveFileRegex = `.*\.(zip|cbz|rar|7z)$`（忽略大小写）。 */
const ARCHIVE_SUFFIXES: string[] = ['.zip', '.cbz', '.rar', '.7z'];
/** 上游 LocalBook.kt:407-416 判漫画包用的图片后缀集合。 */
const IMAGE_SUFFIXES: string[] = ['.jpg', '.jpeg', '.png', '.webp', '.gif', '.avif', '.bmp'];
const MAX_ARCHIVE_BYTES: number = 128 * 1024 * 1024;
const MAX_EXPANDED_BYTES: number = 256 * 1024 * 1024;
/** 与 EpubRepository.maximumArchiveEntries 同量级：防「解压出十万个条目」这类炸弹。 */
const MAX_ARCHIVE_ENTRIES: number = 65535;

/** 展开后的分类结果：书文件与图片文件都是绝对路径。 */
export interface ExtractedArchive {
  archiveName: string;
  extractedDirectory: string;
  bookFiles: string[];
  imageFiles: string[];
}

export class ArchiveImporter {
  /** 上游 ArchiveUtils.isArchive：archiveFileRegex 的等价判定（zip / cbz / rar / 7z）。 */
  static isArchiveUri(uri: string): boolean {
    const lower = uri.toLowerCase();
    for (let index = 0; index < ARCHIVE_SUFFIXES.length; index += 1) {
      const suffix = ARCHIVE_SUFFIXES[index];
      if (suffix !== undefined && lower.endsWith(suffix)) {
        return true;
      }
    }
    return false;
  }

  /**
   * 展开一个压缩包并按后缀分类。解压目录按包名 md5 复用（表格 I6 判据），
   * 同包二次导入不重新解压 —— listBookEntries 与两个导入入口共用这一份，
   * 不许各自复制一套解压逻辑。
   */
  private static async extract(context: Context, uri: string): Promise<ExtractedArchive> {
    const archiveName = appContainer().book.getFileName(uri);
    const workDirectory = `${context.cacheDir}/archive-import/${appContainer().book.archiveCacheKey(archiveName)}`;
    const zipPath = `${workDirectory}/${archiveName}`;
    const extractedDirectory = `${workDirectory}/content`;
    const result: ExtractedArchive = {
      archiveName: archiveName, extractedDirectory: extractedDirectory, bookFiles: [], imageFiles: []
    };

    let alreadyExtracted = false;
    try {
      alreadyExtracted = fileIo.accessSync(extractedDirectory)
        && fileIo.lstatSync(extractedDirectory).isDirectory();
    } catch (_) {
      alreadyExtracted = false;
    }
    if (!alreadyExtracted) {
      ArchiveImporter.ensureDirectory(workDirectory);
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        const compressedBytes = fileIo.statSync(source.fd).size;
        if (compressedBytes <= 0 || compressedBytes > MAX_ARCHIVE_BYTES) {
          throw new Error('压缩包为空或超过 128 MB');
        }
        fileIo.copyFileSync(source.fd, zipPath);
      } finally {
        fileIo.closeSync(source);
      }
      // 上游 ArchiveUtils.deCompress 把整个容器交给 LibArchiveUtils.unArchive：
      // 逐条 readNextHeader + readDataIntoFd，边读边写，路径越界当场抛 SecurityException。
      // 本地桥把条目数上限与解压总量上限一起下推（防 zip 炸弹），错误码在下面翻译成中文。
      ArchiveImporter.ensureDirectory(extractedDirectory);
      let extractCode = 0;
      try {
        extractCode = extractArchive(zipPath, extractedDirectory,
          MAX_ARCHIVE_ENTRIES, MAX_EXPANDED_BYTES);
      } catch (error) {
        // 桥抛异常时同样要清掉半成品目录，否则下次调用会看到空目录就跳过解压。
        ArchiveImporter.removeDirectory(extractedDirectory);
        throw error instanceof Error ? error : new Error(String(error));
      }
      if (extractCode !== 0) {
        // 解压失败必须清掉刚建出来的目录：留着它，下一次调用的 alreadyExtracted
        // 就会命中这个空目录，跳过解压直接返回空列表——损坏的包会静默变成「没有书」。
        ArchiveImporter.removeDirectory(extractedDirectory);
      }
      ArchiveImporter.throwIfExtractFailed(extractCode);
    }

    const files: string[] = [];
    ArchiveImporter.listFiles(extractedDirectory, files);
    for (let index = 0; index < files.length; index += 1) {
      const filePath = files[index];
      if (filePath === undefined) {
        continue;
      }
      const lower = filePath.toLowerCase();
      let matchedImage = false;
      for (let s = 0; s < IMAGE_SUFFIXES.length; s += 1) {
        const suffix = IMAGE_SUFFIXES[s];
        if (suffix !== undefined && lower.endsWith(suffix)) {
          matchedImage = true;
          break;
        }
      }
      if (matchedImage) {
        result.imageFiles.push(filePath);
        continue;
      }
      for (let s = 0; s < BOOK_SUFFIXES.length; s += 1) {
        const suffix = BOOK_SUFFIXES[s];
        if (suffix !== undefined && lower.endsWith(suffix)) {
          result.bookFiles.push(filePath);
          break;
        }
      }
    }
    result.bookFiles.sort();
    return result;
  }

  /** 条目在压缩包内的相对路径（列表展示与勾选都用它，绝对路径只在内部分配）。 */
  private static entryNameOf(extractedDirectory: string, filePath: string): string {
    const prefix = `${extractedDirectory}/`;
    return filePath.startsWith(prefix) ? filePath.substring(prefix.length) : appContainer().book.getFileName(filePath);
  }

  /**
   * 批7（:1162，上游 `BookInfoViewModel.kt:1501-1541`）：列出压缩包里的书文件。
   *
   * 只列 BOOK_SUFFIXES 命中的条目；**包里有图时返回空数组** —— 上游 `LocalBook.kt:407-416`
   * 是 any：任一张图就整包当漫画，那种情况没有「按条目选书」的语义。
   */
  static async listBookEntries(context: Context, uri: string): Promise<string[]> {
    const extracted = await ArchiveImporter.extract(context, uri);
    if (extracted.imageFiles.length > 0) {
      return [];
    }
    const names: string[] = [];
    for (let index = 0; index < extracted.bookFiles.length; index += 1) {
      const filePath = extracted.bookFiles[index];
      if (filePath === undefined) {
        continue;
      }
      names.push(ArchiveImporter.entryNameOf(extracted.extractedDirectory, filePath));
    }
    return names;
  }

  /** 展开一个压缩包（全部条目）：漫画包整册成一本书，普通包逐本走 importSingleUri。 */
  static async importFromUri(context: Context, uri: string): Promise<ArchiveImportResult> {
    return ArchiveImporter.importFromUriEntries(context, uri, []);
  }

  /**
   * 只导入指定的条目；`entryNames` 为空 = 全部（等价旧行为）。
   *
   * 语义两处不许动：
   * - 包内有图 → 整包成一本漫画并直接返回（上游 any 语义，条目选择对漫画包不生效）；
   * - 包里一个书文件都没有 → 抛「压缩包里没有可导入的书籍或图片」，
   *   而「用户勾了 0 项」是在界面层挡住的（按钮禁用），不靠这里抛错。
   */
  static async importFromUriEntries(context: Context, uri: string,
    entryNames: string[]): Promise<ArchiveImportResult> {
    const extracted = await ArchiveImporter.extract(context, uri);
    const result: ArchiveImportResult = { books: [], failedCount: 0 };
    if (extracted.imageFiles.length > 0) {
      const comic = await ArchiveImporter.importComicArchive(context, uri, extracted.archiveName,
        extracted.imageFiles);
      result.books.push(comic);
      return result;
    }
    if (extracted.bookFiles.length === 0) {
      throw new Error('压缩包里没有可导入的书籍或图片');
    }
    const selected: string[] = [];
    for (let index = 0; index < extracted.bookFiles.length; index += 1) {
      const filePath = extracted.bookFiles[index];
      if (filePath === undefined) {
        continue;
      }
      if (entryNames.length === 0) {
        selected.push(filePath);
        continue;
      }
      const entryName = ArchiveImporter.entryNameOf(extracted.extractedDirectory, filePath);
      if (entryNames.includes(entryName)) {
        selected.push(filePath);
      }
    }
    if (selected.length === 0) {
      throw new Error('没有选中压缩包里的任何书文件');
    }
    for (let index = 0; index < selected.length; index += 1) {
      const bookFile = selected[index];
      if (bookFile === undefined) {
        continue;
      }
      try {
        const created = await appContainer().book.importSingleUri(context, bookFile);
        result.books.push(created);
      } catch (_) {
        result.failedCount += 1;
      }
    }
    return result;
  }

  /** 漫画包：每张图一章，图复制进 filesDir/book-images（不能引用会被系统清掉的 cacheDir）。 */
  private static async importComicArchive(context: Context, uri: string,
    archiveName: string, imageFiles: string[]): Promise<CreatedLocalBook> {
    imageFiles.sort();
    const bookId = `local-${appContainer().book.archiveCacheKey(uri)}`;
    let title = archiveName;
    const dot = title.lastIndexOf('.');
    if (dot > 0) {
      title = title.substring(0, dot);
    }
    const booksDirectory = `${context.filesDir}/books`;
    const imagesDirectory = `${context.filesDir}/book-images/${bookId}`;
    ArchiveImporter.ensureDirectory(booksDirectory);
    // 重导入先清旧图目录，避免 copyFileSync 目标已存在失败，也避免旧图残留。
    await appContainer().epub.removeBackupWorkDirectory(imagesDirectory);
    ArchiveImporter.ensureDirectory(imagesDirectory);

    const titles: string[] = [];
    const offsets: number[] = [];
    const volumes: boolean[] = [];
    const contentSegments: string[] = [];
    let contentLength = 0;
    for (let index = 0; index < imageFiles.length; index += 1) {
      const imageFile = imageFiles[index];
      if (imageFile === undefined) {
        continue;
      }
      const imageTarget = `${imagesDirectory}/${index}.img`;
      const source = fileIo.openSync(imageFile, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(source.fd, imageTarget);
      } finally {
        fileIo.closeSync(source);
      }
      const baseName = appContainer().book.getFileName(imageFile);
      const nameDot = baseName.lastIndexOf('.');
      const chapterTitle = nameDot > 0 ? baseName.substring(0, nameDot) : baseName;
      const section = `${chapterTitle}\n\n[[EPUB_IMAGE:file://${imageTarget}]]\n\n`;
      titles.push(chapterTitle);
      offsets.push(contentLength);
      volumes.push(false);
      contentSegments.push(section);
      contentLength += section.length;
    }
    const content = contentSegments.join('');
    const contentPath = `${booksDirectory}/${bookId}.txt`;
    const contentFile = fileIo.openSync(contentPath,
      fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(contentFile.fd, content);
    } finally {
      fileIo.closeSync(contentFile);
    }
    const chapters = appContainer().book.buildChaptersForImport(contentPath, titles, offsets,
      volumes, content, undefined);
    const lastTitle = titles.length > 0 ? (titles[titles.length - 1] ?? '全文') : '全文';
    const book: Book = {
      id: bookId,
      title: title,
      author: '',
      // 上游本地书导入时 kind 是空的，标签由 `upKind()` 现算（格式名 + 文件大小 + 字数）。
      // 本地原来把 kind 写死成「本地」，详情页标签行就多出一个上游没有的「本地」。
      category: '',
      groupName: '本地未分组',
      groupNames: [],
      chapterIndex: 0,
      chapterProgress: 0,
      lastChapter: lastTitle,
      progress: 0,
      coverUri: `file://${imagesDirectory}/0.img`,
      description: '',
      chapterCount: titles.length.toString(),
      contentPath: contentPath,
      format: 'txt',
      bookType: 'image',
      latestChapterTime: Date.now(),
      isLocal: true
    };
    const created: CreatedLocalBook = { book: book, chapters: chapters, fileName: archiveName };
    return created;
  }

  /** 递归列出解压目录下所有文件的绝对路径（子目录结构、中文名原样保留）。 */
  private static listFiles(directory: string, out: string[]): void {
    let names: string[] = [];
    try {
      names = fileIo.listFileSync(directory);
    } catch (_) {
      return;
    }
    for (let index = 0; index < names.length; index += 1) {
      const raw = names[index];
      if (raw === undefined) {
        continue;
      }
      const name = raw.startsWith('/') ? raw.substring(1) : raw;
      const full = `${directory}/${name}`;
      let isDirectory = false;
      try {
        isDirectory = fileIo.lstatSync(full).isDirectory();
      } catch (_) {
        continue;
      }
      if (isDirectory) {
        ArchiveImporter.listFiles(full, out);
      } else {
        out.push(full);
      }
    }
  }

  /**
   * 把 native 侧返回码翻译成用户可读的错误。
   *
   * 桥的约定见 entry/src/main/cpp/types/liblegadoarchive/Index.d.ts：
   * 0 成功；-1 打不开；-2 参数不合法；-3 条目超限；-4 解压量超限；-5 路径越界；
   * 其余正数/负数为 libarchive 原始错误码（-30 = ARCHIVE_FATAL）。
   */
  private static throwIfExtractFailed(code: number): void {
    if (code === 0) {
      return;
    }
    if (code === -1) {
      throw new Error('无法打开压缩包，文件可能已损坏或格式不受支持');
    }
    if (code === -2) {
      throw new Error('压缩包路径无效');
    }
    if (code === -3) {
      throw new Error('压缩包条目数超出支持范围，已停止导入');
    }
    if (code === -4) {
      throw new Error('压缩包解压后超过 256 MB，已停止导入');
    }
    if (code === -5) {
      throw new Error('压缩包内含越界路径，已停止导入');
    }
    throw new Error(`压缩包解析失败（错误码 ${code}）`);
  }

  private static ensureDirectory(path: string): void {
    try {
      fileIo.mkdirSync(path, true);
    } catch (_) {
      // 目录已存在时忽略，与 EpubRepository.ensureDirectory 同口径。
    }
  }

  /**
   * 递归删目录（解压失败时清掉半成品）。
   *
   * 必须递归：桥可能已经写出若干条目，只删最外层会因非空而失败。
   */
  private static removeDirectory(path: string): void {
    try {
      if (!fileIo.accessSync(path)) {
        return;
      }
      const entries = fileIo.listFileSync(path);
      for (let index = 0; index < entries.length; index += 1) {
        const name = entries[index];
        if (name === undefined) {
          continue;
        }
        const child = `${path}/${name}`;
        if (fileIo.lstatSync(child).isDirectory()) {
          ArchiveImporter.removeDirectory(child);
        } else {
          fileIo.unlinkSync(child);
        }
      }
      fileIo.rmdirSync(path);
    } catch (_) {
      // 清理是尽力而为：删不掉也不该把原始错误盖掉。
    }
  }
}
