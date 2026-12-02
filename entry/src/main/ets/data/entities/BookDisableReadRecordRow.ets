/**
 * `books` 表里「是否单独关闭阅读记录」的两列投影。
 *
 * 上游 ReadRecordRepository.kt:363-367 用 `bookDao.getBook(bookUrl)?.disableReadRecord`
 * 单本判定；本地会话的 `bookUrl` 列存的是 Book.id（文件名去扩展名），而 books 表的
 * `bookUrl` 列存完整路径，两边要先按同一套派生规则比对，所以需要把「精确命中行」
 * 与「全部禁用行」一起取出来，由仓储侧逐行比对。
 */
export interface BookDisableReadRecordRow {
  bookUrl: string;
  disableReadRecord: boolean;
}
