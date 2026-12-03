/**
 * `BookshelfAutoGroupPromptGateway` 的实现，逐字对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookshelfAutoGroupRepository.kt` 里
 * `getPromptText()` 用的 14 条资源（`app/src/main/res/values/strings.xml`）。
 *
 * 上游把文案放在 `strings.xml`，本地对应放在
 * `entry/src/main/resources/base/element/string.json`（同名同值，逐字照抄英文原文）。
 * 这里只做「资源名 → 文本」的取用，不在代码里内联字符串：
 * 文案是用户可见的提示词，将来要翻译成中文时只改资源文件即可。
 *
 * 上游接口是同步的（`fun getPromptText(): BookshelfAutoGroupPromptText`），
 * 但鸿蒙取资源要 `context`，所以本类在构造时缓存一次上下文，
 * 首次调用时同步取全部 14 条并缓存，之后直接返回缓存。
 */
import { common } from '@kit.AbilityKit';
import { BookshelfAutoGroupPromptText } from '../../domain/model/BookshelfAutoGroupPromptText';
import { BookshelfAutoGroupPromptGateway } from '../../domain/gateway/BookshelfAutoGroupPromptGateway';
import { appContext } from '../AppContext';

/** 资源名常量：与 `string.json` 里的 `name` 一一对应，改一处必须同步改另一处。 */
const RES_DEFAULT_SYSTEM_PROMPT: string = 'ai_prompt_default_bookshelf_auto_group';
const RES_MANDATORY_RULES: string = 'ai_auto_group_prompt_mandatory_rules';
const RES_GENERATE_TASK: string = 'ai_auto_group_prompt_generate_task';
const RES_REVISE_TASK: string = 'ai_auto_group_prompt_revise_task';
const RES_EXISTING_GROUPS: string = 'ai_auto_group_prompt_existing_groups';
const RES_NO_EXISTING_GROUPS: string = 'ai_auto_group_prompt_no_existing_groups';
const RES_USER_REQUIREMENTS: string = 'ai_auto_group_prompt_user_requirements';
const RES_PREVIOUSLY_PROPOSED: string = 'ai_auto_group_prompt_previously_proposed_groups';
const RES_REUSE_RULE: string = 'ai_auto_group_prompt_reuse_group_names_rule';
const RES_REASON_RULE: string = 'ai_auto_group_prompt_reason_rule';
const RES_CURRENT_PLAN: string = 'ai_auto_group_prompt_current_plan';
const RES_BOOKS: string = 'ai_auto_group_prompt_books';
const RES_SCHEMA_LABEL: string = 'ai_auto_group_prompt_output_schema_label';
const RES_SCHEMA: string = 'ai_auto_group_prompt_output_schema';

export class BookshelfAutoGroupPromptGatewayImpl implements BookshelfAutoGroupPromptGateway {
  /** 取到一次就缓存：提示词在一次会话内不会变，没必要每轮都走 resourceManager。 */
  private cached: BookshelfAutoGroupPromptText | undefined = undefined;

  /**
   * 上游 `getPromptText()` 同步返回。
   *
   * 取不到资源时**不能**返回空串冒充成功——空提示词会让模型乱编分组。
   * 这里让异常直接冒出去（`getStringByNameSync` 找不到会抛），
   * 由调用方按「缺模型」同一档处理，而不是静默降级。
   */
  getPromptText(): BookshelfAutoGroupPromptText {
    const cached: BookshelfAutoGroupPromptText | undefined = this.cached;
    if (cached !== undefined) {
      return cached;
    }
    const context: common.Context = appContext();
    const text: BookshelfAutoGroupPromptText = {
      defaultSystemPrompt: context.resourceManager.getStringByNameSync(RES_DEFAULT_SYSTEM_PROMPT),
      mandatoryRules: context.resourceManager.getStringByNameSync(RES_MANDATORY_RULES),
      generateTask: context.resourceManager.getStringByNameSync(RES_GENERATE_TASK),
      reviseTask: context.resourceManager.getStringByNameSync(RES_REVISE_TASK),
      existingGroups: context.resourceManager.getStringByNameSync(RES_EXISTING_GROUPS),
      noExistingGroups: context.resourceManager.getStringByNameSync(RES_NO_EXISTING_GROUPS),
      userRequirements: context.resourceManager.getStringByNameSync(RES_USER_REQUIREMENTS),
      previouslyProposedGroups: context.resourceManager.getStringByNameSync(RES_PREVIOUSLY_PROPOSED),
      reuseGroupNamesRule: context.resourceManager.getStringByNameSync(RES_REUSE_RULE),
      reasonRule: context.resourceManager.getStringByNameSync(RES_REASON_RULE),
      currentPlan: context.resourceManager.getStringByNameSync(RES_CURRENT_PLAN),
      books: context.resourceManager.getStringByNameSync(RES_BOOKS),
      outputSchemaLabel: context.resourceManager.getStringByNameSync(RES_SCHEMA_LABEL),
      outputSchema: context.resourceManager.getStringByNameSync(RES_SCHEMA)
    };
    this.cached = text;
    return text;
  }
}
