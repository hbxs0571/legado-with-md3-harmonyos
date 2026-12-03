/**
 * 由上游 `BookshelfAutoGroupPromptText.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

/**
 * Localized text used to assemble bookshelf auto-group prompts.
 * JSON field names remain protocol constants and are therefore not localized.
 */
export interface BookshelfAutoGroupPromptText {
  defaultSystemPrompt: string;
  mandatoryRules: string;
  generateTask: string;
  reviseTask: string;
  existingGroups: string;
  noExistingGroups: string;
  userRequirements: string;
  previouslyProposedGroups: string;
  reuseGroupNamesRule: string;
  reasonRule: string;
  currentPlan: string;
  books: string;
  outputSchemaLabel: string;
  outputSchema: string;
}
