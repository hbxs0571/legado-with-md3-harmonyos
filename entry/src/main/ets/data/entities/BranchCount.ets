/**
 * 分支计数（上游 `data/dao/AiChatDao.kt` 的 `BranchCount`）。
 *
 * AI 对话支持「同一条用户消息下重答多次」，每次重答是一条 branch。
 * `getBranchCounts(conversationId)` 按 `parentMessageId` 分组统计每条消息挂了几条分支，
 * 界面用它画「1/3」这类切换器。
 */
export interface BranchCount {
  /** 父消息 id。 */
  parentMessageId: string;
  /** 该父消息下的分支数量。 */
  cnt: number;
}
