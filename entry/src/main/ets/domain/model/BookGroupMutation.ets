/**
 * 由上游 `BookGroupMutation.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface NewBookGroup {
  groupName: string;
  bookSort: number;
  enableRefresh: boolean;
  isPrivate: boolean;
  cover: string | undefined;
  pattern: string | undefined;
}

export interface BookGroupUpdate {
  groupId: number;
  groupName: string;
  cover: string | undefined;
  order: number;
  enableRefresh: boolean;
  show: boolean;
  bookSort: number;
  isPrivate: boolean;
}

export interface TagGroupRuleUpdate {
  id: number;
  pattern: string;
  groupName: string;
  order: number;
}
