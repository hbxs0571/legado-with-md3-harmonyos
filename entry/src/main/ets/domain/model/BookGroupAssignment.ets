// 书籍与分组的归属关系，对齐上游 `domain/model/BookGroupAssignment.kt`。
//
// 上游用它做「批量改分组」：只带 `bookUrl` 与目标 `group`，不带整行 Book。
// `group` 是 Long（分组 id），0 表示「全部书籍」这个内置分组。
export interface BookGroupAssignment {
  bookUrl: string;
  group: number;
}
