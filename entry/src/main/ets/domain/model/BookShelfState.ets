// 书架状态，对齐上游 `domain/model/BookShelfState.kt:3-7`。
//
// 上游定义在领域模型里，被搜索结果、发现页、首页书源卡片共用。本地最初把它写在
// `components/booksource/SearchBookItems.ets`（那里也定义了 `SearchBookListItem` 等组件），
// 现在迁到领域层，UI 文件反向转出以保住既有 import。
export enum BookShelfState {
  IN_SHELF = 0,
  SAME_NAME_AUTHOR = 1,
  NOT_IN_SHELF = 2
}
