/**
 * 主题包管理页契约（状态 / Intent / Effect / Dialog）。
 *
 * 逐项对齐上游 `ui/config/themeManage/ThemeManageViewModel.kt`（231 行，全文）：
 *   - `ThemeManageUiState` 5 字段（`loading` / `savedThemes` / `searchQuery` /
 *     `hasLegacyThemes` / `dialog`）；
 *   - `ThemeManageDialog` 4 支（`Save(name)` / `Apply(theme)` / `Delete(theme)` /
 *     `Edit(theme)`）；
 *   - `ThemeManageIntent` 17 支；
 *   - `ThemeManageEffect` 5 支。
 *
 * **三处平台适配，都在对应处注明**：
 *   1. **`SavedTheme` → `SavedThemeEntry`**。上游 `help/config/SavedTheme.kt` 是
 *      `directoryName` + `name` + `config` 的简单数据类；本地对应物是
 *      `data/ThemePackageRepository.ets:139 SavedThemeEntry`，多带 `assets` 与
 *      `rootPath` 两个字段（本地从目录读清单时一并解出，避免「应用」时再读一次盘）。
 *      语义等价，字段是超集。
 *   2. **`@StringRes messageRes` → `message: string`**。上游 `ShowResult` 用
 *      `R.string.theme_manage_*` 资源 id，由 Compose 侧 `stringResource` 解析；ArkTS
 *      没有同形资源解析通道，本地在容器里直接取 `strings.xml` 的同一条中文原文，
 *      以字符串承载。文案逐条照 `values-zh-rCN/strings.xml` 抄，不自写。
 *   3. **三个「请求打开系统文件选择器」的 Effect 本地不需要**。上游
 *      `OpenExportDocument` / `OpenImportPackage` / `OpenImportLegacyJson` 存在，
 *      是因为 Android 侧要用 `ActivityResultLauncher` 拉起 SAF（`ACTION_CREATE_DOCUMENT`
 *      / `ACTION_OPEN_DOCUMENT`），选择器是**页面**的职责；本地
 *      `ThemePackageRepository.importPackage(context)` / `importLegacyJson(context)` /
 *      `exportCurrentTheme(context, ...)` / `exportSavedTheme(context, entry)` 内部
 *      自己拉系统选择器并直接返回结果（用户取消时返回 `undefined` 或 `false`），
 *      所以这三个 Effect 在本地没有对应动作可发 —— 容器直接调仓储。
 *      这是**能力位置不同**，不是功能缺失。
 */
import { SavedThemeEntry, ThemePackageSource } from '../../data/repository/ThemePackageRepository';

/**
 * 上游 `:166-172 ThemeManageUiState`（5 字段）。
 *
 * 默认值逐项照抄：`loading=false`、`savedThemes` 空、`searchQuery=''`、
 * `hasLegacyThemes=false`、`dialog=null`。
 *
 * **本地多两个字段**（`savingOpen` 不需要，用 `dialog.kind === 'Save'` 表达）：
 * `renamingDirectory` / `renamingName` 是「编辑主题」的输入草稿。上游把这两个值
 * 放在 `ThemeManageDialog.Edit(theme)` 里、由 `EditThemeSheet` 自己持有 `name`
 * 草稿；本地编辑面板与保存面板共用同一个底部输入条（ArkUI `showAlertDialog`
 * 不能带输入框，见 `pages/ThemeManagePage.ets` 的原注释），所以草稿要进状态。
 */
export interface ThemeManageUiState {
  loading: boolean;
  savedThemes: SavedThemeEntry[];
  searchQuery: string;
  hasLegacyThemes: boolean;
  dialog: ThemeManageDialog | undefined;
  /** 「编辑主题」面板的输入草稿：目标主题的目录名，空串表示没有在编辑。 */
  renamingDirectory: string;
  /** 「编辑主题」面板的输入草稿：新名字。 */
  renamingName: string;
}

/** 上游 `ThemeManageUiState()` 的默认值。 */
export function emptyThemeManageUiState(): ThemeManageUiState {
  return {
    loading: false,
    savedThemes: [],
    searchQuery: '',
    hasLegacyThemes: false,
    dialog: undefined,
    renamingDirectory: '',
    renamingName: ''
  };
}

/**
 * 上游 `:181-189 ThemeManageUiState.filteredThemes` 派生属性。
 *
 * 上游是 `get()`：`searchQuery` 空白时返回原列表，否则按 `name.contains(ignoreCase)` 过滤。
 * 接口不能有 getter，本地写成纯函数 —— 存成字段会在每次输入时漏更新。
 */
export function themeManageFilteredThemes(state: ThemeManageUiState): SavedThemeEntry[] {
  const keyword: string = state.searchQuery.trim().toLowerCase();
  if (keyword.length === 0) {
    return state.savedThemes;
  }
  return state.savedThemes.filter((entry: SavedThemeEntry): boolean =>
    entry.name.toLowerCase().includes(keyword));
}

/** 上游 `:191-196 ThemeManageDialog` 4 支的判别值。 */
export type ThemeManageDialogKind = 'Save' | 'Apply' | 'Delete' | 'Edit';

/**
 * 上游 `ThemeManageDialog`。
 *
 * 参数承载：
 * - `Save(name)` → `name`（输入框草稿，上游也放在 dialog 里）；
 * - `Apply(theme)` / `Delete(theme)` / `Edit(theme)` → `theme`。
 */
export interface ThemeManageDialog {
  kind: ThemeManageDialogKind;
  /** `Save(name)` 的名字草稿；其余分支为空串。 */
  name: string;
  /** 目标主题；`Save` 分支为 `undefined`。 */
  theme: SavedThemeEntry | undefined;
}

/** 上游 `ThemeManageDialog.Save(name = "")`。 */
export function themeManageDialogSave(name: string): ThemeManageDialog {
  return { kind: 'Save', name: name, theme: undefined };
}

/** 上游 `ThemeManageDialog.Apply(theme)`。 */
export function themeManageDialogApply(theme: SavedThemeEntry): ThemeManageDialog {
  return { kind: 'Apply', name: '', theme: theme };
}

/** 上游 `ThemeManageDialog.Delete(theme)`。 */
export function themeManageDialogDelete(theme: SavedThemeEntry): ThemeManageDialog {
  return { kind: 'Delete', name: '', theme: theme };
}

/** 上游 `ThemeManageDialog.Edit(theme)`。 */
export function themeManageDialogEdit(theme: SavedThemeEntry): ThemeManageDialog {
  return { kind: 'Edit', name: theme.name, theme: theme };
}

/** 上游 `:198-224 ThemeManageIntent` 17 支的判别值。 */
export type ThemeManageIntentKind =
  | 'LoadSavedThemes' | 'ExportPackage' | 'ImportPackage' | 'ImportLegacyJson' | 'SaveTheme'
  | 'ApplySavedTheme' | 'DeleteSavedTheme' | 'MigrateLegacyThemes' | 'OpenSaveDialog'
  | 'UpdateSaveName' | 'UpdateSearchQuery' | 'OpenApplyDialog' | 'OpenDeleteDialog'
  | 'OpenEditSheet' | 'DismissDialog' | 'RequestExport' | 'RequestImportPackage'
  | 'RequestImportLegacyJson' | 'UpdateRenameName';

/**
 * 上游 `ThemeManageIntent`。
 *
 * 参数承载：
 * - `SaveTheme(name, data, replacedTheme)` → `textValue`（名字）+ `source`（当前设置快照）
 *   + `theme`（被替换的旧主题）。上游 `data: ThemeExportData?` 是 Android 侧的
 *   导出模型；本地「当前设置」的形状是 `ThemePackageSource`（快照 + 主题模式），
 *   由页面注入的 `provideSource()` 提供，所以 intent 不带 data，容器在
 *   `saveTheme` 里现取 —— 与上游「`SaveTheme` 不带 data 时由调用方补」的
 *   `data: ThemeExportData? = null` 语义一致（本地恒为空，恒由容器补）。
 * - `UpdateSaveName(value)` / `UpdateSearchQuery(value)` → `textValue`。
 * - `ExportPackage(uri, themeName, themeData, savedTheme)` → `theme`（要导出的已存主题）。
 *   本地导出不带 uri：仓储自己拉选择器，见文件头第 3 条适配。
 * - `ImportPackage(uri)` / `ImportLegacyJson(uri)` → 本地同样不带 uri，见第 3 条。
 * - `ApplySavedTheme(theme)` / `OpenApplyDialog(theme)` / `OpenDeleteDialog(theme)` /
 *   `OpenEditSheet(theme)` / `RequestExport(theme)` → `theme`。
 */
export interface ThemeManageIntent {
  kind: ThemeManageIntentKind;
  textValue: string;
  theme: SavedThemeEntry | undefined;
  /** 保存时用的「当前设置」快照；其余分支为 `undefined`。 */
  source: ThemePackageSource | undefined;
}

/** 构造只带 `kind` 的意图（无参分支）。 */
function themeManageIntent(kind: ThemeManageIntentKind): ThemeManageIntent {
  return { kind: kind, textValue: '', theme: undefined, source: undefined };
}

/** 上游 `LoadSavedThemes`。 */
export function themeManageIntentLoadSavedThemes(): ThemeManageIntent {
  return themeManageIntent('LoadSavedThemes');
}

/** 上游 `ImportPackage(uri)`：本地由仓储自己拉选择器。 */
export function themeManageIntentImportPackage(): ThemeManageIntent {
  return themeManageIntent('ImportPackage');
}

/** 上游 `ImportLegacyJson(uri)`：本地由仓储自己拉选择器。 */
export function themeManageIntentImportLegacyJson(): ThemeManageIntent {
  return themeManageIntent('ImportLegacyJson');
}

/**
 * 上游 `SaveTheme(name, data, replacedTheme)`。
 *
 * `source` 可空：上游 `data: ThemeExportData? = null`，为空时由 ViewModel 侧补
 * （本地补法是调用页面注入的 `provideSource()`）。页面不自己取快照，避免
 * 「未注入 → 抛错」这条路径绕过容器的 try/catch。
 */
export function themeManageIntentSaveTheme(name: string, source: ThemePackageSource | undefined,
  replacedTheme: SavedThemeEntry | undefined): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('SaveTheme');
  intent.textValue = name;
  intent.source = source;
  intent.theme = replacedTheme;
  return intent;
}

/**
 * 上游 `EditThemeSheet` 的保存：`SaveTheme(name, data, replacedTheme)` 但**只改名字**。
 *
 * 上游 `EditThemeSheet` 允许同时改名字与日/夜各 6 个颜色位，保存时把整份
 * `ThemeExportData` 回传；本地编辑面板只能改名字（颜色位编辑走 `CustomThemePage`，
 * 见 `pages/ThemeManagePage.ets` 的文件头注释），所以这条分支不带 `source`，
 * 容器识别到「有 replacedTheme、无 source」时走 `renameSavedTheme`。
 */
export function themeManageIntentRenameTheme(name: string,
  replacedTheme: SavedThemeEntry): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('SaveTheme');
  intent.textValue = name;
  intent.theme = replacedTheme;
  return intent;
}

/** 上游 `ApplySavedTheme(theme)`。 */
export function themeManageIntentApplySavedTheme(theme: SavedThemeEntry): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('ApplySavedTheme');
  intent.theme = theme;
  return intent;
}

/** 上游 `DeleteSavedTheme(theme)`。 */
export function themeManageIntentDeleteSavedTheme(theme: SavedThemeEntry): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('DeleteSavedTheme');
  intent.theme = theme;
  return intent;
}

/** 上游 `MigrateLegacyThemes`。 */
export function themeManageIntentMigrateLegacyThemes(): ThemeManageIntent {
  return themeManageIntent('MigrateLegacyThemes');
}

/** 上游 `OpenSaveDialog`。 */
export function themeManageIntentOpenSaveDialog(): ThemeManageIntent {
  return themeManageIntent('OpenSaveDialog');
}

/** 上游 `UpdateSaveName(value)`。 */
export function themeManageIntentUpdateSaveName(value: string): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('UpdateSaveName');
  intent.textValue = value;
  return intent;
}

/** 上游 `UpdateSearchQuery(value)`。 */
export function themeManageIntentUpdateSearchQuery(value: string): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('UpdateSearchQuery');
  intent.textValue = value;
  return intent;
}

/**
 * 「编辑主题」面板的新名字草稿。
 *
 * 上游把改名草稿放在 `EditThemeSheet` 自己的 `remember` 里，不进 UiState；
 * 本地编辑面板与保存面板共用同一套 `AppAlertDialog` + 输入框，草稿必须进状态
 * 才能在重绘后保住，所以多这一支。
 */
export function themeManageIntentUpdateRenameName(value: string): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('UpdateRenameName');
  intent.textValue = value;
  return intent;
}

/** 上游 `OpenApplyDialog(theme)`。 */
export function themeManageIntentOpenApplyDialog(theme: SavedThemeEntry): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('OpenApplyDialog');
  intent.theme = theme;
  return intent;
}

/** 上游 `OpenDeleteDialog(theme)`。 */
export function themeManageIntentOpenDeleteDialog(theme: SavedThemeEntry): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('OpenDeleteDialog');
  intent.theme = theme;
  return intent;
}

/** 上游 `OpenEditSheet(theme)`。 */
export function themeManageIntentOpenEditSheet(theme: SavedThemeEntry): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('OpenEditSheet');
  intent.theme = theme;
  return intent;
}

/** 上游 `DismissDialog`。 */
export function themeManageIntentDismissDialog(): ThemeManageIntent {
  return themeManageIntent('DismissDialog');
}

/** 上游 `RequestExport(theme)`。 */
export function themeManageIntentRequestExport(theme: SavedThemeEntry | undefined): ThemeManageIntent {
  const intent: ThemeManageIntent = themeManageIntent('RequestExport');
  intent.theme = theme;
  return intent;
}

/** 上游 `RequestImportPackage`。 */
export function themeManageIntentRequestImportPackage(): ThemeManageIntent {
  return themeManageIntent('RequestImportPackage');
}

/** 上游 `RequestImportLegacyJson`。 */
export function themeManageIntentRequestImportLegacyJson(): ThemeManageIntent {
  return themeManageIntent('RequestImportLegacyJson');
}

/** 上游 `:226-244 ThemeManageEffect` 5 支的判别值。 */
export type ThemeManageEffectKind =
  | 'OpenExportDocument' | 'OpenImportPackage' | 'OpenImportLegacyJson'
  | 'LegacyMigrationFinished' | 'ShowResult';

/**
 * 上游 `ThemeManageEffect`。
 *
 * 参数承载：
 * - `ShowResult(messageRes, detail)` → `message`（资源 id 已解析成中文原文，见文件头第 2 条）
 *   + `detail`（异常消息）；
 * - `LegacyMigrationFinished(migratedCount, failedCount)` → `migratedCount` / `failedCount`；
 * - `OpenExportDocument(theme)` → `theme`。
 */
export interface ThemeManageEffect {
  kind: ThemeManageEffectKind;
  message: string;
  detail: string;
  migratedCount: number;
  failedCount: number;
  theme: SavedThemeEntry | undefined;
}

/** 构造只带 `kind` 的 effect。 */
function themeManageEffect(kind: ThemeManageEffectKind): ThemeManageEffect {
  return { kind: kind, message: '', detail: '', migratedCount: 0, failedCount: 0, theme: undefined };
}

/** 上游 `OpenExportDocument(theme)`。 */
export function themeManageEffectOpenExportDocument(theme: SavedThemeEntry | undefined): ThemeManageEffect {
  const effect: ThemeManageEffect = themeManageEffect('OpenExportDocument');
  effect.theme = theme;
  return effect;
}

/** 上游 `OpenImportPackage`。 */
export function themeManageEffectOpenImportPackage(): ThemeManageEffect {
  return themeManageEffect('OpenImportPackage');
}

/** 上游 `OpenImportLegacyJson`。 */
export function themeManageEffectOpenImportLegacyJson(): ThemeManageEffect {
  return themeManageEffect('OpenImportLegacyJson');
}

/** 上游 `LegacyMigrationFinished(migratedCount, failedCount)`。 */
export function themeManageEffectLegacyMigrationFinished(migratedCount: number,
  failedCount: number): ThemeManageEffect {
  const effect: ThemeManageEffect = themeManageEffect('LegacyMigrationFinished');
  effect.migratedCount = migratedCount;
  effect.failedCount = failedCount;
  return effect;
}

/** 上游 `ShowResult(messageRes, detail = null)`。 */
export function themeManageEffectShowResult(message: string, detail: string): ThemeManageEffect {
  const effect: ThemeManageEffect = themeManageEffect('ShowResult');
  effect.message = message;
  effect.detail = detail;
  return effect;
}
