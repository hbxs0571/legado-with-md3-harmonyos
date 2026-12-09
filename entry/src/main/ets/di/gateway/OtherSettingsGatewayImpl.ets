/**
 * `OtherSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt`
 * 里的 `class OtherSettingsRepository : OtherSettingsGateway`。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toOtherSettings()`
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toOtherSettings() }`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应（`data/OtherSettingsRepository.ets`）：`get()` / `load(context)` / `save(context, x)`。
 *
 * **类型差异**：本地 `OtherSettings` 与上游 `domain/model/settings/OtherSettings.kt` 的
 * 26 个字段已逐项对齐（批3 补全），另外多两个本地扩展字段
 * （`deleteBookOriginal`、`remoteServerId`，来源在接口注释里写明）。
 * 因为本地是「全必填」而上游是「全可选」，`update` 里进 `transform` 前需要一份转换：
 * 上游形态的每个字段都从本地值填充，回来时只把上游定义过的 26 个字段写回，
 * 两个本地扩展字段原样保留。
 */
import {
  copyOtherSettings, OtherSettings as LocalOtherSettings, OtherSettingsRepository
} from '../../data/repository/OtherSettingsRepository';
import { OtherSettings as DomainOtherSettings } from '../../domain/model/settings/OtherSettings';
import { OtherSettingsGateway } from '../../domain/gateway/OtherSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 本地（全必填）→ 上游（全可选）。 */
function toDomainSettings(local: LocalOtherSettings): DomainOtherSettings {
  return {
    updateToVariant: local.updateToVariant,
    autoCheckUpdateOnStart: local.autoCheckUpdateOnStart,
    webServiceAutoStart: local.webServiceAutoStart,
    autoRefresh: local.autoRefresh,
    defaultToRead: local.defaultToRead,
    notificationsPost: local.notificationsPost,
    ignoreBatteryPermission: local.ignoreBatteryPermission,
    firebaseEnable: local.firebaseEnable,
    defaultBookTreeUri: local.defaultBookTreeUri.length === 0 ? undefined : local.defaultBookTreeUri,
    antiAlias: local.antiAlias,
    replaceEnableDefault: local.replaceEnableDefault,
    autoClearExpired: local.autoClearExpired,
    showAddToShelfAlert: local.showAddToShelfAlert,
    showMangaUi: local.showMangaUi,
    webServiceWakeLock: local.webServiceWakeLock,
    sourceEditMaxLine: local.sourceEditMaxLine,
    webPort: local.webPort,
    processText: local.processText,
    recordLog: local.recordLog,
    recordHeapDump: local.recordHeapDump,
    audioPlayUseWakeLock: local.audioPlayUseWakeLock,
    importKeepName: local.importKeepName,
    importKeepGroup: local.importKeepGroup,
    importKeepEnable: local.importKeepEnable,
    fontSort: local.fontSort,
    blockSourceBrowser: local.blockSourceBrowser
  };
}

/** 上游（全可选）→ 本地（全必填）：未给的字段保留本地现值。 */
function toLocalSettings(domain: DomainOtherSettings, fallback: LocalOtherSettings): LocalOtherSettings {
  const next: LocalOtherSettings = copyOtherSettings(fallback);
  next.updateToVariant = domain.updateToVariant ?? next.updateToVariant;
  next.autoCheckUpdateOnStart = domain.autoCheckUpdateOnStart ?? next.autoCheckUpdateOnStart;
  next.webServiceAutoStart = domain.webServiceAutoStart ?? next.webServiceAutoStart;
  next.autoRefresh = domain.autoRefresh ?? next.autoRefresh;
  next.defaultToRead = domain.defaultToRead ?? next.defaultToRead;
  next.notificationsPost = domain.notificationsPost ?? next.notificationsPost;
  next.ignoreBatteryPermission = domain.ignoreBatteryPermission ?? next.ignoreBatteryPermission;
  next.firebaseEnable = domain.firebaseEnable ?? next.firebaseEnable;
  // 上游是 nullable，本地空串表示未设置。
  next.defaultBookTreeUri = domain.defaultBookTreeUri ?? next.defaultBookTreeUri;
  next.antiAlias = domain.antiAlias ?? next.antiAlias;
  next.replaceEnableDefault = domain.replaceEnableDefault ?? next.replaceEnableDefault;
  next.autoClearExpired = domain.autoClearExpired ?? next.autoClearExpired;
  next.showAddToShelfAlert = domain.showAddToShelfAlert ?? next.showAddToShelfAlert;
  next.showMangaUi = domain.showMangaUi ?? next.showMangaUi;
  next.webServiceWakeLock = domain.webServiceWakeLock ?? next.webServiceWakeLock;
  next.sourceEditMaxLine = domain.sourceEditMaxLine ?? next.sourceEditMaxLine;
  next.webPort = domain.webPort ?? next.webPort;
  next.processText = domain.processText ?? next.processText;
  next.recordLog = domain.recordLog ?? next.recordLog;
  next.recordHeapDump = domain.recordHeapDump ?? next.recordHeapDump;
  next.audioPlayUseWakeLock = domain.audioPlayUseWakeLock ?? next.audioPlayUseWakeLock;
  next.importKeepName = domain.importKeepName ?? next.importKeepName;
  next.importKeepGroup = domain.importKeepGroup ?? next.importKeepGroup;
  next.importKeepEnable = domain.importKeepEnable ?? next.importKeepEnable;
  next.fontSort = domain.fontSort ?? next.fontSort;
  next.blockSourceBrowser = domain.blockSourceBrowser ?? next.blockSourceBrowser;
  // `deleteBookOriginal` / `remoteServerId` 是本地扩展，上游没有，保持 fallback 值。
  return next;
}

export class OtherSettingsGatewayImpl implements OtherSettingsGateway {
  get currentSettings(): DomainOtherSettings {
    return toDomainSettings(appContainer().otherSettings.get());
  }

  get settings(): Promise<DomainOtherSettings> {
    return this.loadSettings();
  }

  async update(transform: (value: DomainOtherSettings) => DomainOtherSettings): Promise<void> {
    const repo: OtherSettingsRepository = appContainer().otherSettings;
    const local: LocalOtherSettings = repo.get();
    const nextDomain: DomainOtherSettings = transform(toDomainSettings(local));
    await repo.save(appContext(), toLocalSettings(nextDomain, local));
  }

  private async loadSettings(): Promise<DomainOtherSettings> {
    const local: LocalOtherSettings = await appContainer().otherSettings.load(appContext());
    return toDomainSettings(local);
  }
}
