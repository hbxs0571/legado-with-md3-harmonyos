// 在线书内容提供器实现（P3-E）。对齐上游 BookHelp.getContent 的缓存优先 + 网络兜底：
// 1) 先读沙箱里的章节缓存文件（对应 .nb 缓存），命中直接返回；
// 2) 未命中走 BookSourceRuntime 按书源网络抓取，成功后落缓存；
// 3) 目录从书源抓取后适配成 BookChapter（在线章靠 url + index，无字节偏移）。

import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { Book, BookChapter } from '../model/Book';
import { isAudioBook } from '../model/AudioPlay';
import { AppLog } from '../lib/AppLog';
import { BookChapterDao } from '../data/dao/BookChapterDao';
import { ImageProgressListener, OnlineBookProvider } from '../data/model/OnlineBookProvider';
import { BookImageService } from './BookImageService';
import { BookSourceRuntime } from './BookSourceRuntime';
import { RemoteChapter, SourceStageState } from './SourceModels';

/** 章节正文缓存根目录（对应上游 book_cache/）。 */
const CACHE_DIR: string = 'online_book_cache';

export class OnlineBookService implements OnlineBookProvider {
  private readonly context: Context;

  constructor(context: Context) {
    this.context = context;
  }

  /** md5 十六进制（缓存文件名用完整 32 位，与上游标题 MD5 同口径）。 */
  private static md5(text: string): string {
    try {
      const md = cryptoFramework.createMd('MD5');
      md.updateSync({ data: new Uint8Array(new util.TextEncoder().encodeInto(text)) });
      const digest = md.digestSync();
      let hex: string = '';
      for (let index = 0; index < digest.data.length; index++) {
        hex += (digest.data[index] as number).toString(16).padStart(2, '0');
      }
      return hex;
    } catch (_) {
      let hash: number = 0;
      for (let i = 0; i < text.length; i++) {
        hash = (hash * 31 + text.charCodeAt(i)) | 0;
      }
      return (hash >>> 0).toString(16).padStart(8, '0');
    }
  }

  /** 缓存目录名：书名前 9 字（去非法字符）+ bookUrl md5，对齐上游 getFolderNameNoCache。 */
  private static folderNameOf(book: Book): string {
    return book.title.replace(/[\\/:*?"<>|\s]/g, '').slice(0, 9) + OnlineBookService.md5(book.contentPath ?? '');
  }

  /** 缓存文件目录：book_cache/<书名9字+bookUrl md5>/，对齐上游 getFolderNameNoCache。 */
  private bookDir(book: Book): string {
    const folder = OnlineBookService.folderNameOf(book);
    const dir = `${this.context.filesDir}/${CACHE_DIR}/${folder}`;
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
    } catch (_) {
    }
    return dir;
  }

  /**
   * 只拼缓存目录路径，不建目录（统计用，第十一表 I-10）。
   *
   * `bookDir()` 会顺手 mkdir，而缓存管理页要「数一数这本书目录下有几个 .nb」，
   * 不能因为看一眼统计就在磁盘上凭空造出一个空目录。所以这里单独给一条只读路径。
   */
  static cacheDirOf(context: Context, book: Book): string {
    const folder = OnlineBookService.folderNameOf(book);
    return `${context.filesDir}/${CACHE_DIR}/${folder}`;
  }

  /**
   * 已缓存的章节文件数（对齐上游 `BookCacheManageViewModel.kt:455`
   * `val cachedFileCount = cacheFiles.count { it.endsWith(".nb") }`）。
   *
   * 上游按目录里的 .nb 文件数算「已缓存章数」，而不是按数据库字段推断——
   * 这样即使数据库与磁盘不一致，显示的也是磁盘实况。本地同口径。
   */
  static countCachedChapterFiles(context: Context, book: Book): number {
    const dir = OnlineBookService.cacheDirOf(context, book);
    try {
      if (!fileIo.accessSync(dir)) {
        return 0;
      }
      const names: string[] = fileIo.listFileSync(dir);
      let count = 0;
      for (const name of names) {
        if (name.endsWith('.nb')) {
          count++;
        }
      }
      return count;
    } catch (_) {
      return 0;
    }
  }

  /** 缓存目录占用字节（书籍卡「占用」与排序都用得上）。 */
  static cacheDirSizeOf(context: Context, book: Book): number {
    const dir = OnlineBookService.cacheDirOf(context, book);
    try {
      if (!fileIo.accessSync(dir)) {
        return 0;
      }
      const names: string[] = fileIo.listFileSync(dir);
      let total = 0;
      for (const name of names) {
        try {
          total += fileIo.statSync(`${dir}/${name}`).size;
        } catch (_) {
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  /**
   * 第九表 J-10：书籍改名后把章节缓存目录搬到新名字下。
   *
   * 对齐上游 `help/book/BookHelp.kt:135-157 updateCacheFolder(oldBook, newBook)`：
   * 目录名由书名派生，改名后旧目录会变成孤儿；这里在改名那一刻把旧目录整体 rename 到新目录。
   * 上游用 `if (oldFolderName == newFolderName) return` 短路，本地同样先比目录名。
   * 目标目录已存在时合并：逐个搬文件，同名文件以新目录已有的为准（与上游 move 失败留待清理同口径）。
   */
  static moveCacheFolder(context: Context, oldBook: Book, newBook: Book): void {
    const oldName = OnlineBookService.folderNameOf(oldBook);
    const newName = OnlineBookService.folderNameOf(newBook);
    if (oldName === newName) {
      return;
    }
    const root = `${context.filesDir}/${CACHE_DIR}`;
    const oldDir = `${root}/${oldName}`;
    const newDir = `${root}/${newName}`;
    try {
      if (!fileIo.accessSync(oldDir)) {
        return;
      }
      if (!fileIo.accessSync(newDir)) {
        fileIo.renameSync(oldDir, newDir);
        return;
      }
      // 新目录已存在：逐文件合并，搬完清空旧目录。
      const names: string[] = fileIo.listFileSync(oldDir);
      for (const name of names) {
        const source = `${oldDir}/${name}`;
        const target = `${newDir}/${name}`;
        if (!fileIo.accessSync(target)) {
          fileIo.renameSync(source, target);
        }
      }
      fileIo.rmdirSync(oldDir);
    } catch (_) {
      // 搬目录失败不影响保存本身：缓存丢了只是下次重新抓取，不能因此让书籍信息保存失败。
    }
  }

  /** 章节缓存文件：%05d-标题md5.nb，对齐上游 BookChapter.getFileName。 */
  private chapterFile(book: Book, chapter: BookChapter): string {
    const name = `${chapter.index.toString().padStart(5, '0')}-${OnlineBookService.md5(chapter.title)}.nb`;
    return `${this.bookDir(book)}/${name}`;
  }

  async getChapterList(book: Book): Promise<BookChapter[]> {
    const origin = book.origin ?? '';
    if (origin.length === 0) {
      throw new Error('在线书缺少书源标识');
    }
    const tocUrl = book.tocUrl ?? (book.contentPath ?? '');
    // 变量链：上游目录阶段用 `AnalyzeRule(book, bookSource)`（`BookChapterList.kt:196`），
    // book.variable 里带着详情阶段 `@put:` 写进去的键（七猫的 bid）。本地把落库的变量带下去。
    const state = new SourceStageState();
    state.bookVariable = book.variable ?? '';
    // 上游 `WebBook.kt:330-338`：书地址与目录地址相同、且详情页 HTML 已存下时直接复用，不重抓。
    const remote: RemoteChapter[] = await BookSourceRuntime.toc(origin, book.contentPath ?? '', tocUrl, state,
      book.tocHtml ?? '');
    const rows: BookChapter[] = [];
    for (let index = 0; index < remote.length; index++) {
      const chapter = remote[index];
      // 批3（r359）：卷标题行要按 ruleToc.isVolume 的求值结果落库，
      // 否则在线书的目录永远折不出卷（CatalogPage 靠 isVolume 折叠，见 :188/:190）。
      const volume = chapter.isVolume === true;
      rows.push({
        url: chapter.url,
        title: chapter.title,
        isVolume: volume,
        // 卷标题是第 0 级，卷内章节是第 1 级，对齐上游 tocLevel 口径（CatalogPage 缩进用）。
        tocLevel: volume ? 0 : 1,
        bookUrl: book.contentPath ?? '',
        index: index,
        // 上游 BookChapter.isVip/isPay 由 ruleToc 求值写入，章节付费判定（isPayable）要用，
        // 之前投影时丢了这两列，导致在线书永远判不出可付费章节。
        isVip: chapter.isVip === true,
        isPay: chapter.isPay === true,
        // 上游目录阶段逐章 `setChapter(bookChapter)`（`BookChapterList.kt:232-271`），
        // 章级 `java.put` 落在这一章上，正文阶段要用，所以随目录一起落库。
        variable: chapter.variable ?? '',
        // 在线章节靠 url + index 标识，start/end 是本地 TXT 字节偏移，这里不设。
      });
    }
    return rows;
  }

  /**
   * 批2（:442）：缓存文件在不在，就是「已下载」这一档的真值。
   * 不读内容，只 access，够快，列表里逐章判也不卡。
   */
  isChapterCached(book: Book, chapter: BookChapter): boolean {
    try {
      return fileIo.accessSync(this.chapterFile(book, chapter));
    } catch (_) {
      return false;
    }
  }

  /** 批2（:443）：删除单章缓存文件；删不掉（不存在/被占用）静默。 */
  deleteChapterCache(book: Book, chapter: BookChapter): void {
    try {
      const file = this.chapterFile(book, chapter);
      if (fileIo.accessSync(file)) {
        fileIo.unlinkSync(file);
      }
    } catch (_) {
    }
  }

  /**
   * 批2（:469）：清整本书的章节缓存。只删 bookDir 下的 .nb，不删目录本身，
   * 也不碰本地书的 contentPath —— 调用方（Index.deleteSelectedBookCaches）已经按 isLocal 分过流，
   * 这里的入参只应是在线书。
   */
  clearBookCache(book: Book): void {
    try {
      const dir = this.bookDir(book);
      if (!fileIo.accessSync(dir)) {
        return;
      }
      const names = fileIo.listFileSync(dir);
      for (let index = 0; index < names.length; index++) {
        const name = names[index];
        if (!name.endsWith('.nb')) {
          continue;
        }
        try {
          fileIo.unlinkSync(`${dir}/${name}`);
        } catch (_) {
        }
      }
    } catch (_) {
    }
    // 第十一表 F-5/F-6：图片目录一并清掉，否则删完缓存图片还留着。
    this.clearBookImages(book);
  }

  /**
   * 第十一表 F-5/F-6：下载一章正文里的图片并把 `<img>` 改写成 `[[EPUB_IMAGE:...]]`。
   *
   * 对齐上游 `BookHelp.saveImages`（BookHelp.kt:379-409）：正文抓完之后单独跑一遍图片，
   * 按 `(completed, total)` 回报进度。返回的是改写后的正文，调用方（下载队列）只拿它判断要不要继续；
   * 缓存文件里存的仍是原始正文，与上游「正文与图片分开缓存」一致——图片按 src 的 md5 命名，
   * 同一张图跨章节天然复用，所以正文缓存不必因图片变化而失效。
   */
  async ensureChapterImages(book: Book, chapter: BookChapter, content: string,
    onProgress?: ImageProgressListener): Promise<string> {
    const cacheDir = OnlineBookService.cacheDirOf(this.context, book);
    const origin = book.origin ?? '';
    if (origin.length === 0) {
      throw new Error('在线书缺少书源标识');
    }
    await BookImageService.saveImages(origin, cacheDir, chapter.url, content, onProgress);
    return BookImageService.rewriteContent(cacheDir, chapter.url, content);
  }

  /** 第十一表 F-5/F-6：删掉整本书的图片缓存。 */
  clearBookImages(book: Book): void {
    BookImageService.clearImages(OnlineBookService.cacheDirOf(this.context, book));
  }

  /**
   * 清掉整个章节缓存根目录，对齐上游 `BookHelp.kt:119-121 clearCache()`
   * （`deleteImageCacheDirectory(FileUtils.getPath(downloadDir, cacheFolderName))`）。
   */
  static clearAllCache(context: Context): void {
    OnlineBookService.removeDirectoryRecursive(`${context.filesDir}/${CACHE_DIR}`);
  }

  /**
   * 清掉一本书的整个缓存目录（正文 .nb + 图片），对齐上游 `BookHelp.kt:123-126 clearCache(book)`。
   *
   * 与 `clearBookCache(book)` 的区别：那个只删 `.nb` 与图片目录、保留外层目录本身
   * （缓存管理页还要数文件数）；这里照上游直接删整个书目录。
   */
  static clearBookCacheDir(context: Context, book: Book): void {
    OnlineBookService.removeDirectoryRecursive(OnlineBookService.cacheDirOf(context, book));
  }

  /** 递归删除目录，删不掉不抛（缓存清理是尽力而为）。 */
  private static removeDirectoryRecursive(path: string): void {
    try {
      if (!fileIo.accessSync(path)) {
        return;
      }
      const names: string[] = fileIo.listFileSync(path);
      for (const name of names) {
        const child = `${path}/${name}`;
        try {
          if (fileIo.lstatSync(child).isDirectory()) {
            OnlineBookService.removeDirectoryRecursive(child);
          } else {
            fileIo.unlinkSync(child);
          }
        } catch (_) {
        }
      }
      fileIo.rmdirSync(path);
    } catch (_) {
    }
  }

  async getContent(book: Book, chapter: BookChapter, allowCache: boolean = true): Promise<string> {
    const file = this.chapterFile(book, chapter);
    // ① 缓存优先：对应上游 BookHelp.getContent 先读 cachedChapterContentFile。
    try {
      if (fileIo.accessSync(file)) {
        const cached = fileIo.readTextSync(file);
        if (cached.length > 0) {
          return cached;
        }
      }
    } catch (_) {
    }
    // ② 网络兜底：对应上游 CacheBook → WebBook.getContentAwait。
    const origin = book.origin ?? '';
    if (origin.length === 0) {
      throw new Error('在线书缺少书源标识');
    }
    // 变量链：上游正文阶段 `AnalyzeRule(book, source)` + `setChapter(chapter)`
    // （`WebBook.kt:420-427`），七猫正文规则 `java.get('bid')` 读的是 book.variable。
    const state = new SourceStageState();
    state.bookVariable = book.variable ?? '';
    state.chapterVariable = chapter.variable ?? '';
    const audio: boolean = isAudioBook(book);
    const result = await BookSourceRuntime.contentWithLyric(origin, chapter.url, state,
      book.contentPath ?? '', chapter.title, chapter.index, book.tocHtml ?? '', audio);
    const raw: string = result.text;
    if (raw.length === 0) {
      throw new Error('在线正文为空');
    }
    // 上游 `BookContent.kt:141`：音频书的 `subContent` 结果写进 `chapter.variable["lyric"]`，
    // 由 `AudioPlay.contentLoadFinish` 读 `chapter.getVariable("lyric")` 取歌词。
    // 本地 `BookChapter.variable` 是整串 JSON，所以合进已有键再整串写回。
    if (audio && result.lyric.length > 0) {
      const merged: string = OnlineBookService.withLyricVariable(chapter.variable, result.lyric);
      if (merged !== (chapter.variable ?? '')) {
        chapter.variable = merged;
        try {
          await BookChapterDao.update(this.context, [chapter]);
        } catch (error) {
          AppLog.put(`歌词落盘失败 ${chapter.title}：` +
            `${error instanceof Error ? error.message : String(error)}`);
        }
      }
    }
    // ③ 落缓存：对应上游 BookHelp.saveContent/saveText。
    // 批2（:455）：队列被停止后不许再写缓存文件，所以这一句要看 allowCache。
    if (!allowCache) {
      return raw;
    }
    try {
      const f = fileIo.openSync(file, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(f.fd, raw);
      } finally {
        fileIo.closeSync(f);
      }
    } catch (_) {
    }
    return raw;
  }

  /**
   * 把歌词合进章节变量串（上游 `bookChapter.putVariable("lyric", subContent)`）。
   *
   * 本地 `BookChapter.variable` 是整串 JSON（与上游 `variable: String?` 同形），
   * 上游 `putVariable` 是「读整串 → 解析成 map → 放键 → 序列化回串」，
   * 这里照同一语义做，保留其余键。空串或坏 JSON 当空 map 处理（与上游 `getVariable` 一致）。
   */
  private static withLyricVariable(variable: string | undefined, lyric: string): string {
    const text: string = variable ?? '';
    let map: Record<string, Object> = {};
    if (text.length > 0 && text !== 'null') {
      try {
        const parsed: Object = JSON.parse(text);
        if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
          map = parsed as Record<string, Object>;
        }
      } catch (_) {
      }
    }
    map['lyric'] = lyric;
    return JSON.stringify(map);
  }
}
