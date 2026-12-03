/**
 * `DirectLinkSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/OtherConfigAuxiliaryRepositories.kt:23-56`
 * 的 `DirectLinkSettingsRepository`。
 *
 * 上游四个方法全是 `withContext(Dispatchers.IO)` 里的一行转发，没有任何业务逻辑：
 *
 * ```
 * override suspend fun loadRule(): DirectLinkRule = DirectLinkUpload.getRule().toDomain()
 * override suspend fun loadDefaultRules() = DirectLinkUpload.defaultRules.map { it.toDomain() }
 * override suspend fun saveRule(rule: DirectLinkRule) = DirectLinkUpload.putConfig(rule.toLegacy())
 * override suspend fun testRule(rule: DirectLinkRule): String = DirectLinkUpload.upLoad(
 *     fileName = "test.json", file = "{}", contentType = "application/json", rule = rule.toLegacy())
 * ```
 *
 * 本地对应物是 `lib/DirectLinkUpload.ets`：`DirectLinkUploadStore` 承担
 * `getRule`/`putConfig`（`loadRule`/`saveRule`），`DirectLinkUpload.upload` 承担 `upLoad`。
 * 域侧与本地侧的字段完全同形（`uploadUrl`/`downloadUrlRule`/`summary`/`compress`），
 * 唯一差别是本地 `compress` 必填、域侧可选，所以 `toLegacy` 要补默认 false。
 *
 * `testRule` 的三个固定参数（`test.json` / `{}` / `application/json`）逐字照抄上游：
 * 测试按钮只验证「这条规则能不能把内容传上去、能不能从响应里解析出直链」，
 * 与真实导出内容无关。
 */
import {
  DirectLinkRule as DomainDirectLinkRule, DirectLinkSettingsGateway
} from '../../domain/gateway/OtherConfigAuxiliaryGateways';
import {
  DEFAULT_DIRECT_LINK_RULES, DirectLinkRule as LocalDirectLinkRule, DirectLinkUpload,
  DirectLinkUploadStore
} from '../../lib/DirectLinkUpload';
import { appContext } from '../AppContext';

/** 本地 `DirectLinkRule`（`lib/`）→ 域侧 `DirectLinkRule`（`domain/gateway/`）。字段同名。 */
function toDomain(rule: LocalDirectLinkRule): DomainDirectLinkRule {
  return {
    uploadUrl: rule.uploadUrl,
    downloadUrlRule: rule.downloadUrlRule,
    summary: rule.summary,
    compress: rule.compress === true
  };
}

/** 域侧 `DirectLinkRule` → 本地 `DirectLinkRule`。本地 `compress` 必填，缺省 false。 */
function toLegacy(rule: DomainDirectLinkRule): LocalDirectLinkRule {
  return {
    uploadUrl: rule.uploadUrl,
    downloadUrlRule: rule.downloadUrlRule,
    summary: rule.summary,
    compress: rule.compress === true
  };
}

export class DirectLinkSettingsGatewayImpl implements DirectLinkSettingsGateway {
  /** 上游 `loadRule()`：没存过则回落到默认规则第一条（`DirectLinkUploadStore.loadRule` 已如此）。 */
  async loadRule(): Promise<DomainDirectLinkRule> {
    const rule = await DirectLinkUploadStore.loadRule(appContext());
    return toDomain(rule);
  }

  /**
   * 上游 `loadDefaultRules()`：`DirectLinkUpload.defaultRules` 全量映射。
   *
   * 上游 `defaultRules` 是 `assets/defaultData/directLinkUpload.json` 反序列化的静态列表，
   * 本地同一份三条规则以常量 `DEFAULT_DIRECT_LINK_RULES` 存在，直接逐条映射。
   */
  async loadDefaultRules(): Promise<DomainDirectLinkRule[]> {
    return DEFAULT_DIRECT_LINK_RULES.map(
      (rule: LocalDirectLinkRule): DomainDirectLinkRule => toDomain(rule));
  }

  /** 上游 `saveRule(rule)`：`putConfig(rule.toLegacy())`，串行队列写盘。 */
  async saveRule(rule: DomainDirectLinkRule): Promise<void> {
    await DirectLinkUploadStore.saveRule(appContext(), toLegacy(rule));
  }

  /**
   * 上游 `testRule(rule)`：用固定测试载荷真跑一次上传，返回解析出的直链。
   * 失败时 `DirectLinkUpload.upload` 抛 `DirectLinkError`，这里不吞——界面要显示原因。
   */
  async testRule(rule: DomainDirectLinkRule): Promise<string> {
    return DirectLinkUpload.upload(appContext(), 'test.json', '{}',
      'application/json', toLegacy(rule));
  }
}
