// 可删除书籍的标识，对齐上游 `domain/model/DeletableBook.kt`。
//
// 上游用它在「批量删除书籍」时只取判断删除策略需要的三列：
// `origin` 决定是否允许删除源书（本地书不允许）、`isLocal` 决定缓存目录要不要一起清。
export interface DeletableBook {
  bookUrl: string;
  origin: string;
  isLocal: boolean;
}
