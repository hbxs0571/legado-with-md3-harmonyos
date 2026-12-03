/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookGroupMutationGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookGroupUpdate, NewBookGroup, TagGroupRuleUpdate } from '../model/BookGroupMutation';

export interface BookGroupMutationGateway {
  addGroup(group: NewBookGroup): Promise<void>;
  saveGroup(bookGroup: BookGroupUpdate, ruleToSave: TagGroupRuleUpdate | undefined, ruleIdToDelete: number | undefined): Promise<void>;
  saveTagGroupRule(rule: TagGroupRuleUpdate): Promise<void>;
  deleteTagGroupRule(ruleId: number): Promise<void>;
  deleteGroup(groupId: number): Promise<void>;
}
