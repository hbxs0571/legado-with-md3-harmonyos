/**
 * 远程书籍（WebDAV 目录里的一行），对齐上游 `model/remote/RemoteBook.kt`（30 行）。
 *
 * 上游字段与本地一一对应：
 * - `filename`   ← `WebDavEntry.displayName`
 * - `path`       ← `WebDavEntry.url`（完整 URL，目录以 `/` 结尾）
 * - `size`       ← `WebDavEntry.size`
 * - `lastModify` ← `WebDavEntry.lastModified`
 * - `contentType` 目录恒为 `'folder'`，文件取文件名最后一个 `.` 之后的部分
 *   （上游 `displayName.substringAfterLast(".")`，**不做小写化**，界面里再 `uppercase()`）
 * - `isOnBookShelf` 目录恒 false，文件按「书名命中且正文不缺失」判（上游 `LocalBook.isOnBookShelf`）
 */
export interface RemoteBook {
  filename: string;
  path: string;
  size: number;
  lastModify: number;
  contentType: string;
  isOnBookShelf: boolean;
}

/** 上游 `RemoteBook.isDir get() = contentType == "folder"`。 */
export function remoteBookIsDir(book: RemoteBook): boolean {
  return book.contentType === 'folder';
}

/** 上游 `RemoteBookSort.kt` 的 `enum class RemoteBookSort { Default, Name }`。 */
export enum RemoteBookSort {
  Default = 0,
  Name = 1
}

/**
 * 上游 `AppPattern.kt:46 bookFileRegex = Regex(".*\\.(txt|epub|umd|pdf|mobi|azw3|azw)", IGNORE_CASE)`。
 * 注意上游**没有** `$` 锚定，`x.azw3.bak` 也会命中；这里照抄，不收紧。
 */
const BOOK_FILE_PATTERN: RegExp = new RegExp('\\.(txt|epub|umd|pdf|mobi|azw3|azw)', 'i');

/**
 * 上游 `AppPattern.kt:48 archiveFileRegex = Regex(".*\\.(zip|cbz|rar|7z)$", IGNORE_CASE)`。
 * 这一条**有** `$`，照抄。
 */
const ARCHIVE_FILE_PATTERN: RegExp = new RegExp('\\.(zip|cbz|rar|7z)$', 'i');

/** 上游 `RemoteBookWebDav.kt:37-53 getRemoteBookList` 的过滤条件：目录、书文件、压缩包。 */
export function isRemoteBookCandidate(fileName: string, isDirectory: boolean): boolean {
  if (isDirectory) {
    return true;
  }
  return BOOK_FILE_PATTERN.test(fileName) || ARCHIVE_FILE_PATTERN.test(fileName);
}

/** 文件名是否压缩包，对应上游 `ArchiveUtils.isArchive`（本地 `ArchiveImporter.isArchiveUri` 同一套后缀）。 */
export function isRemoteArchive(fileName: string): boolean {
  return ARCHIVE_FILE_PATTERN.test(fileName);
}

/**
 * 上游 `ConvertExtensions.kt:87-94 formatFileSize`：
 * `units = ["b", "kb", "M", "G", "T"]`、`digitGroups = (log10(length) / log10(1024)).toInt()`、
 * `DecimalFormat("#.##").format(length / 1024^digitGroups) + " " + units[digitGroups]`。
 *
 * 两处与上游的差异，都写在这里以免被当成疏漏：
 * 1. `length <= 0` 返回 `'0'`（上游同）；
 * 2. 上游 `units[digitGroups]` 在 length ≥ 1024^5 时会越界抛异常，这里用 `Math.min` 夹到末位 ——
 *    这是防崩，不改变任何真实文件大小的输出。
 */
export function formatRemoteFileSize(length: number): string {
  if (!(length > 0)) {
    return '0';
  }
  const units: string[] = ['b', 'kb', 'M', 'G', 'T'];
  const rawGroups = Math.floor(Math.log10(length) / Math.log10(1024));
  const digitGroups = Math.max(0, Math.min(rawGroups, units.length - 1));
  const value = length / Math.pow(1024, digitGroups);
  return `${formatTwoDecimals(value)} ${units[digitGroups]}`;
}

/** 等价 Java `DecimalFormat("#.##")`：最多两位小数，尾随零去掉。 */
function formatTwoDecimals(value: number): string {
  const text = value.toFixed(2);
  if (text.endsWith('.00')) {
    return text.substring(0, text.length - 3);
  }
  if (text.endsWith('0')) {
    return text.substring(0, text.length - 1);
  }
  return text;
}

/** 上游 `AppConst.kt:40 dateFormat = FastDateFormat.getInstance("yyyy/MM/dd HH:mm")`。 */
export function formatRemoteDate(timestamp: number): string {
  if (!(timestamp > 0)) {
    return '';
  }
  const date = new Date(timestamp);
  return `${date.getFullYear()}/${pad2(date.getMonth() + 1)}/${pad2(date.getDate())} ` +
    `${pad2(date.getHours())}:${pad2(date.getMinutes())}`;
}

function pad2(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/**
 * 上游 `utils/AlphanumComparator.kt`（逐行照抄）：把字符串切成「数字段 / 非数字段」交替比较，
 * 数字段先比长度再逐字符比，非数字段直接字典序。这样 `第2章` 排在 `第10章` 前面。
 */
export function alphanumCompare(s1: string, s2: string): number {
  let thisMarker = 0;
  let thatMarker = 0;
  const s1Length = s1.length;
  const s2Length = s2.length;
  while (thisMarker < s1Length && thatMarker < s2Length) {
    const thisChunk = alphanumChunk(s1, s1Length, thisMarker);
    thisMarker += thisChunk.length;
    const thatChunk = alphanumChunk(s2, s2Length, thatMarker);
    thatMarker += thatChunk.length;
    let result = 0;
    if (isAsciiDigit(thisChunk.charAt(0)) && isAsciiDigit(thatChunk.charAt(0))) {
      result = thisChunk.length - thatChunk.length;
      if (result === 0) {
        for (let i = 0; i < thisChunk.length; i++) {
          result = thisChunk.charCodeAt(i) - thatChunk.charCodeAt(i);
          if (result !== 0) {
            return result;
          }
        }
      }
    } else {
      result = thisChunk < thatChunk ? -1 : (thisChunk > thatChunk ? 1 : 0);
    }
    if (result !== 0) {
      return result;
    }
  }
  return s1Length - s2Length;
}

function alphanumChunk(text: string, length: number, marker: number): string {
  let current = marker;
  let chunk = text.charAt(current);
  current++;
  if (isAsciiDigit(text.charAt(marker))) {
    while (current < length) {
      const c = text.charAt(current);
      if (!isAsciiDigit(c)) {
        break;
      }
      chunk += c;
      current++;
    }
  } else {
    while (current < length) {
      const c = text.charAt(current);
      if (isAsciiDigit(c)) {
        break;
      }
      chunk += c;
      current++;
    }
  }
  return chunk;
}

function isAsciiDigit(ch: string): boolean {
  return ch >= '0' && ch <= '9';
}

/**
 * 上游 `RemoteBookViewModel.sortBooks`：先按 `isDir` 取反排序（目录恒在前），
 * 再按 `sortKey` 排（Name → AlphanumComparator；Default → lastModify），
 * `ascending` 只作用在第二段。
 */
export function sortRemoteBooks(books: RemoteBook[], sortKey: RemoteBookSort, ascending: boolean): RemoteBook[] {
  const copy: RemoteBook[] = books.slice();
  copy.sort((a: RemoteBook, b: RemoteBook): number => {
    const aDir = remoteBookIsDir(a) ? 1 : 0;
    const bDir = remoteBookIsDir(b) ? 1 : 0;
    let result = -(aDir - bDir);
    if (result === 0) {
      if (sortKey === RemoteBookSort.Name) {
        result = alphanumCompare(a.filename, b.filename);
      } else {
        result = a.lastModify - b.lastModify;
      }
      if (!ascending) {
        result = -result;
      }
    }
    return result;
  });
  return copy;
}

/** 可勾选项：只挑「不是目录、且还不在书架」的 path（上游 `selectAllCheckable` / `invertSelection`）。 */
export function selectableRemotePaths(books: RemoteBook[]): string[] {
  const result: string[] = [];
  for (let index = 0; index < books.length; index++) {
    const book = books[index];
    if (book === undefined) {
      continue;
    }
    if (!remoteBookIsDir(book) && !book.isOnBookShelf) {
      result.push(book.path);
    }
  }
  return result;
}

/** 上游 `filename.substringBeforeLast(".")`：列表第一行显示的是去后缀的书名。 */
export function remoteBookDisplayName(book: RemoteBook): string {
  if (remoteBookIsDir(book)) {
    return book.filename;
  }
  const dot = book.filename.lastIndexOf('.');
  return dot > 0 ? book.filename.substring(0, dot) : book.filename;
}
