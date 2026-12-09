/**
 * 主题包管理页状态容器。
 *
 * 逐项对齐上游 `ui/config/themeManage/ThemeManageViewModel.kt`（231 行，全文）：
 *   - `init { loadSavedThemes() }` → 本地 `initialize(context)` 首次调用即加载；
 *   - `launchExclusive`（`Mutex.tryLock` 拿不到就丢弃本次动作）→ 本地 `busy` 布尔 +
 *     `tryBegin()`，语义一致：同一时刻只有一个读写主题目录的动作在跑；
 *   - `saveTheme` 成功时「若 `replacedTheme.name != 新名字` 则删旧主题」，与上游
 *     `?.takeIf { it.name != intent.name }?.let { deleteSavedTheme(it).getOrThrow() }` 一致；
 *   - `applySavedTheme` / `deleteSavedTheme` / `importPackage` / `importLegacyJson` /
 *     `migrateLegacyThemes` 失败各自发 `ShowResult(对应 R.string, detail)`；
 *   - `migrateLegacyThemes` 之后 `hasLegacyThemes = result.failedCount > 0`。
 *
 * **一处平台适配**：上游 `launchExclusive` 用 `Mutex.tryLock()` 在**主线程**判定，
 * 拿不到锁直接 `return`（动作被静默丢弃）。ArkTS 没有 `Mutex`，本地用
 * `private busy: boolean` + `tryBegin()` / `end()` 复刻同一行为：并发进来时
 * 后来的动作直接丢弃，不排队、不覆盖。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import {
  LegacyThemeMigrationResult, SavedThemeEntry, ThemeConfigPatch, ThemePackageImport,
  ThemePackageRepository, ThemePackageSource, fromPortableConfig
} from '../data/repository/ThemePackageRepository';
import { appContainer } from '../di/AppContainer';
import {
  ThemeManageDialog, ThemeManageEffect, ThemeManageIntent, ThemeManageUiState,
  emptyThemeManageUiState, themeManageDialogApply, themeManageDialogDelete,
  themeManageDialogEdit, themeManageDialogSave, themeManageEffectLegacyMigrationFinished,
  themeManageEffectShowResult
} from '../domain/contract/ThemeManageContract';

/**
 * 上游 `R.string.theme_manage_save_failed`（`values-zh-rCN/strings.xml:1685`）。
 * 文件头第 2 条适配：资源 id 在本地解析成中文原文。
 */
const MESSAGE_SAVE_FAILED: string = '主题保存失败';
/** 上游 `R.string.theme_manage_apply_failed`（`:1686`）。 */
const MESSAGE_APPLY_FAILED: string = '主题应用失败';
/** 上游 `R.string.theme_manage_delete_failed`（`:1687`）。 */
const MESSAGE_DELETE_FAILED: string = '主题删除失败';
/** 上游 `R.string.theme_manage_export_success`（`:1681`）。 */
const MESSAGE_EXPORT_SUCCESS: string = '主题导出成功';
/** 上游 `R.string.theme_manage_export_failed`（`:1682`）。 */
const MESSAGE_EXPORT_FAILED: string = '主题导出失败';
/** 上游 `R.string.theme_manage_import_success`（`:1683`）。 */
const MESSAGE_IMPORT_SUCCESS: string = '主题导入成功，部分设置需要重启生效';
/** 上游 `R.string.theme_manage_import_failed`（`:1684`）。 */
const MESSAGE_IMPORT_FAILED: string = '主题导入失败';
/** 上游 `R.string.theme_manage_migrate_success`（`:1712`）。 */
const MESSAGE_MIGRATE_SUCCESS: string = '已迁移 %1$d 个旧版主题';
/** 上游 `R.string.theme_manage_migrate_partial`（`:1713`）。 */
const MESSAGE_MIGRATE_PARTIAL: string = '已迁移 %1$d 个主题，%2$d 个迁移失败';
/** 上游 `R.string.theme_manage_save_theme`（`:1715`）。 */
const MESSAGE_SAVE_THEME: string = '保存主题';
/** 上游 `R.string.theme_manage_name_hint`（`:1717`）。 */
const MESSAGE_NAME_HINT: string = '请输入主题名称';

/** 可变的状态实现，字段与契约接口逐项对应。 */
export class ThemeManageUiStateModel implements ThemeManageUiState {
  loading: boolean = false;
  savedThemes: SavedThemeEntry[] = [];
  searchQuery: string = '';
  hasLegacyThemes: boolean = false;
  dialog: ThemeManageDialog | undefined = undefined;
  renamingDirectory: string = '';
  renamingName: string = '';

  constructor(state?: ThemeManageUiState) {
    if (state !== undefined) {
      this.loading = state.loading;
      this.savedThemes = ThemeManageUiStateModel.copyThemes(state.savedThemes);
      this.searchQuery = state.searchQuery;
      this.hasLegacyThemes = state.hasLegacyThemes;
      this.dialog = ThemeManageUiStateModel.copyDialog(state.dialog);
      this.renamingDirectory = state.renamingDirectory;
      this.renamingName = state.renamingName;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用（`assets` 记录尤其不能同引用）。 */
  clone(): ThemeManageUiStateModel {
    return new ThemeManageUiStateModel(this);
  }

  static copyTheme(entry: SavedThemeEntry): SavedThemeEntry {
    const assets: Record<string, string> = {};
    Object.keys(entry.assets).forEach((key: string): void => {
      assets[key] = entry.assets[key];
    });
    return {
      directoryName: entry.directoryName,
      name: entry.name,
      config: entry.config,
      assets: assets,
      rootPath: entry.rootPath
    };
  }

  static copyThemes(entries: SavedThemeEntry[]): SavedThemeEntry[] {
    return entries.map((entry: SavedThemeEntry): SavedThemeEntry =>
      ThemeManageUiStateModel.copyTheme(entry));
  }

  static copyDialog(dialog: ThemeManageDialog | undefined): ThemeManageDialog | undefined {
    if (dialog === undefined) {
      return undefined;
    }
    return {
      kind: dialog.kind,
      name: dialog.name,
      theme: dialog.theme !== undefined ? ThemeManageUiStateModel.copyTheme(dialog.theme) : undefined
    };
  }
}

export class ThemeManageViewModel {

  private state: ThemeManageUiStateModel = new ThemeManageUiStateModel(emptyThemeManageUiState());
  private stateSink: ((state: ThemeManageUiState) => void) | undefined = undefined;
  private effectSink: ((effect: ThemeManageEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 上游 `operationMutex.tryLock()` 的等价物：拿不到就直接丢弃本次动作。 */
  private busy: boolean = false;
  /**
   * 「当前设置」快照的提供者，由页面注入（`pages/Index.ets` 的 `themePackageSource()`）。
   * 上游 `SaveTheme(data)` 由调用方带 data；本地 intent 恒不带，容器在这里现取。
   */
  private sourceProvider: (() => ThemePackageSource) | undefined = undefined;
  /** 应用主题的回调，由页面注入（`Index` 的 `applyThemePackage`）。 */
  private applyTheme: ((patch: ThemeConfigPatch, assets: Record<string, string>) => void) | undefined =
    undefined;

  bindStateSink(sink: (state: ThemeManageUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ThemeManageEffect) => void): void {
    this.effectSink = sink;
  }

  /** 注入「当前设置」快照提供者与「应用主题」回调（两者都是宿主动作）。 */
  bindHostActions(sourceProvider: () => ThemePackageSource,
    applyTheme: (patch: ThemeConfigPatch, assets: Record<string, string>) => void): void {
    this.sourceProvider = sourceProvider;
    this.applyTheme = applyTheme;
  }

  currentState(): ThemeManageUiState {
    return this.snapshot();
  }

  /** 幂等初始化：首次进来按上游 `init { loadSavedThemes() }` 拉一次列表。 */
  initialize(context: Context): void {
    this.contextValue = context;
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.loadSavedThemes();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.contextValue = undefined;
    this.sourceProvider = undefined;
    this.applyTheme = undefined;
  }

  // ---- 上游 `onIntent` 17 支 ----

  onIntent(intent: ThemeManageIntent): void {
    if (this.disposed) {
      return;
    }
    switch (intent.kind) {
      case 'LoadSavedThemes':
        this.loadSavedThemes();
        break;
      case 'ExportPackage':
        this.exportPackage(intent.theme);
        break;
      case 'ImportPackage':
        this.importPackage();
        break;
      case 'ImportLegacyJson':
        this.importLegacyJson();
        break;
      case 'SaveTheme':
        this.saveTheme(intent);
        break;
      case 'ApplySavedTheme':
        if (intent.theme !== undefined) {
          this.applySavedTheme(intent.theme);
        }
        break;
      case 'DeleteSavedTheme':
        if (intent.theme !== undefined) {
          this.deleteSavedTheme(intent.theme);
        }
        break;
      case 'MigrateLegacyThemes':
        this.migrateLegacyThemes();
        break;
      case 'OpenSaveDialog':
        // 上游 `ThemeManageViewModel.kt:49-50` 是 `copy(dialog = ThemeManageDialog.Save())`，
        // 而 `:251 data class Save(val name: String = "")` —— 空串起步，输入框只显示
        // placeholder「请输入主题名称」。不预填默认名。
        this.mutate((state: ThemeManageUiStateModel): void => {
          state.dialog = themeManageDialogSave('');
        });
        break;
      case 'UpdateSaveName':
        this.mutate((state: ThemeManageUiStateModel): void => {
          const dialog: ThemeManageDialog | undefined = state.dialog;
          if (dialog === undefined || dialog.kind !== 'Save') {
            return;
          }
          state.dialog = themeManageDialogSave(intent.textValue);
        });
        break;
      case 'UpdateSearchQuery':
        this.mutate((state: ThemeManageUiStateModel): void => {
          state.searchQuery = intent.textValue;
        });
        break;
      case 'UpdateRenameName':
        this.mutate((state: ThemeManageUiStateModel): void => {
          state.renamingName = intent.textValue;
        });
        break;
      case 'OpenApplyDialog':
        if (intent.theme !== undefined) {
          const theme: SavedThemeEntry = intent.theme;
          this.mutate((state: ThemeManageUiStateModel): void => {
            state.dialog = themeManageDialogApply(theme);
          });
        }
        break;
      case 'OpenDeleteDialog':
        if (intent.theme !== undefined) {
          const theme: SavedThemeEntry = intent.theme;
          this.mutate((state: ThemeManageUiStateModel): void => {
            state.dialog = themeManageDialogDelete(theme);
          });
        }
        break;
      case 'OpenEditSheet':
        if (intent.theme !== undefined) {
          const theme: SavedThemeEntry = intent.theme;
          this.mutate((state: ThemeManageUiStateModel): void => {
            state.dialog = themeManageDialogEdit(theme);
            state.renamingDirectory = theme.directoryName;
            state.renamingName = theme.name;
          });
        }
        break;
      case 'DismissDialog':
        this.mutate((state: ThemeManageUiStateModel): void => {
          state.dialog = undefined;
          state.renamingDirectory = '';
          state.renamingName = '';
        });
        break;
      case 'RequestExport':
        // 文件头第 3 条：本地导出由仓储自己拉系统选择器，直接执行。
        this.exportPackage(intent.theme);
        break;
      case 'RequestImportPackage':
        this.importPackage();
        break;
      case 'RequestImportLegacyJson':
        this.importLegacyJson();
        break;
      default:
        break;
    }
  }

  // ---- 上游 `loadSavedThemes` ----

  private loadSavedThemes(): void {
    if (!this.tryBegin()) {
      return;
    }
    this.mutate((state: ThemeManageUiStateModel): void => {
      state.loading = true;
    });
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    try {
      const themes: SavedThemeEntry[] = appContainer().themePackage.loadSavedThemes(context);
      const hasLegacy: boolean = appContainer().themePackage.hasLegacySavedThemes(context);
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.loading = false;
        state.savedThemes = themes;
        state.hasLegacyThemes = hasLegacy;
      });
    } catch (error) {
      AppLog.put(`读取已保存主题失败\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.loading = false;
      });
      this.emit(themeManageEffectShowResult(MESSAGE_SAVE_FAILED,
        error instanceof Error ? error.message : ''));
    } finally {
      this.end();
    }
  }

  /** 上游 `refreshSavedThemes`：只重读列表，不动 `hasLegacyThemes`。 */
  private refreshSavedThemes(): void {
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      return;
    }
    const themes: SavedThemeEntry[] = appContainer().themePackage.loadSavedThemes(context);
    this.mutate((state: ThemeManageUiStateModel): void => {
      state.loading = false;
      state.savedThemes = themes;
    });
  }

  // ---- 上游 `saveTheme` ----

  private saveTheme(intent: ThemeManageIntent): void {
    if (!this.tryBegin()) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    this.mutate((state: ThemeManageUiStateModel): void => {
      state.loading = true;
    });
    const name: string = intent.textValue.trim();
    // 空名上游由输入框拦（`AppTextField` 的 confirm 按钮 enabled = name.isNotBlank()）；
    // 本地输入条没有按钮级校验，这里补一条，走同一条失败提示。
    if (name.length === 0) {
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.loading = false;
      });
      this.emit(themeManageEffectShowResult(MESSAGE_SAVE_FAILED, MESSAGE_NAME_HINT));
      this.end();
      return;
    }
    try {
      // 上游 `EditThemeSheet` 的保存也走 `SaveTheme(name, data, replacedTheme)`：
      // 名字变了、数据没变时，效果等于「按新名重存一份 + 删旧目录」。本地从
      // `SavedThemeEntry` 拿不到 `ThemePackageSource`（那是设置快照，不是主题包配置），
      // 所以这条路径直接走仓储已有的 `renameSavedTheme`（改目录名 + 改清单里的 name），
      // 落盘结果与上游一致，不另造一份。
      const replacedTheme: SavedThemeEntry | undefined = intent.theme;
      if (intent.source === undefined && replacedTheme !== undefined) {
        appContainer().themePackage.renameSavedTheme(context, replacedTheme.directoryName, name);
        this.refreshSavedThemes();
        this.end();
        return;
      }
      // 上游 `SaveTheme(data)` 的 data 由调用方带；本地 intent 恒不带，现取快照。
      const source: ThemePackageSource | undefined = intent.source !== undefined
        ? intent.source : (this.sourceProvider !== undefined ? this.sourceProvider() : undefined);
      if (source === undefined) {
        throw new Error('未注入主题来源');
      }
      appContainer().themePackage.saveTheme(context, name, source);
      // 上游 `intent.replacedTheme?.takeIf { it.name != intent.name }?.let { deleteSavedTheme(it).getOrThrow() }`。
      const replaced: SavedThemeEntry | undefined = intent.theme;
      if (replaced !== undefined && replaced.name !== name) {
        appContainer().themePackage.deleteSavedTheme(context, replaced.directoryName);
      }
      this.refreshSavedThemes();
      this.emit(themeManageEffectShowResult(MESSAGE_SAVE_THEME, ''));
      this.end();
    } catch (error) {
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.loading = false;
      });
      this.emit(themeManageEffectShowResult(MESSAGE_SAVE_FAILED,
        error instanceof Error ? error.message : ''));
      this.end();
    }
  }

  // ---- 上游 `applySavedTheme` ----

  private applySavedTheme(theme: SavedThemeEntry): void {
    if (!this.tryBegin()) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    this.mutate((state: ThemeManageUiStateModel): void => {
      state.loading = true;
    });
    try {
      const result: ThemePackageImport | undefined =
        appContainer().themePackage.readSavedTheme(context, theme.directoryName);
      if (result === undefined) {
        throw new Error('主题目录已损坏，无法应用');
      }
      const apply: ((patch: ThemeConfigPatch, assets: Record<string, string>) => void) | undefined =
        this.applyTheme;
      if (apply === undefined) {
        throw new Error('未注入主题应用回调');
      }
      apply(fromPortableConfig(result.config), result.assets);
      this.refreshSavedThemes();
      this.end();
    } catch (error) {
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.loading = false;
      });
      this.emit(themeManageEffectShowResult(MESSAGE_APPLY_FAILED,
        error instanceof Error ? error.message : ''));
      this.end();
    }
  }

  // ---- 上游 `deleteSavedTheme` ----

  private deleteSavedTheme(theme: SavedThemeEntry): void {
    if (!this.tryBegin()) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    this.mutate((state: ThemeManageUiStateModel): void => {
      state.loading = true;
    });
    try {
      appContainer().themePackage.deleteSavedTheme(context, theme.directoryName);
      this.refreshSavedThemes();
      this.end();
    } catch (error) {
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.loading = false;
      });
      this.emit(themeManageEffectShowResult(MESSAGE_DELETE_FAILED,
        error instanceof Error ? error.message : ''));
      this.end();
    }
  }

  // ---- 上游 `exportPackage` ----

  private exportPackage(theme: SavedThemeEntry | undefined): void {
    if (!this.tryBegin()) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    // 上游 `exportPackage(uri, themeName, themeData, savedTheme)` 的分支：
    // `savedTheme != null` → 导出一个已存主题；否则导出「当前设置」。
    const task: Promise<boolean> = theme !== undefined
      ? appContainer().themePackage.exportSavedTheme(context, theme)
      : this.exportCurrent(context);
    task.then((saved: boolean): void => {
      // 用户在选择器里取消时返回 false，上游此时也发失败提示（`result.isSuccess` 才发成功）。
      this.emit(saved ? themeManageEffectShowResult(MESSAGE_EXPORT_SUCCESS, '')
        : themeManageEffectShowResult(MESSAGE_EXPORT_FAILED, ''));
      this.end();
    }).catch((error: Error): void => {
      this.emit(themeManageEffectShowResult(MESSAGE_EXPORT_FAILED,
        error.message.length > 0 ? error.message : ''));
      this.end();
    });
  }

  /** 导出「当前设置」：上游 `themeData` 为空时走 `exportAssets(exportCurrent())`。 */
  private exportCurrent(context: Context): Promise<boolean> {
    const provider: (() => ThemePackageSource) | undefined = this.sourceProvider;
    if (provider === undefined) {
      return Promise.reject(new Error('未注入主题来源'));
    }
    const source: ThemePackageSource = provider();
    const name: string = appContainer().themePackage.uniqueSavedThemeName(context, '当前主题');
    return appContainer().themePackage.exportCurrentTheme(context, name, source);
  }

  // ---- 上游 `importPackage` / `importLegacyJson` / `emitImportResult` ----

  private importPackage(): void {
    if (!this.tryBegin()) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    appContainer().themePackage.importPackage(context).then(
      (result: ThemePackageImport | undefined): void => {
        this.emitImportResult(result, true);
        this.end();
      }).catch((error: Error): void => {
      this.emit(themeManageEffectShowResult(MESSAGE_IMPORT_FAILED,
        error.message.length > 0 ? error.message : ''));
      this.end();
    });
  }

  private importLegacyJson(): void {
    if (!this.tryBegin()) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    appContainer().themePackage.importLegacyJson(context).then(
      (result: ThemePackageImport | undefined): void => {
        // 上游 `importLegacyJson` 与 `importPackage` 走同一个 `emitImportResult`，
        // 成功文案都是 `theme_manage_import_success`。
        this.emitImportResult(result, true);
        this.end();
      }).catch((error: Error): void => {
      this.emit(themeManageEffectShowResult(MESSAGE_IMPORT_FAILED,
        error.message.length > 0 ? error.message : ''));
      this.end();
    });
  }

  /**
   * 上游 `emitImportResult`：成功则先 `refreshSavedThemes()` 再发成功提示。
   *
   * 与上游的一处差别：上游 `ThemePackageManager.kt:848 saveImportedTheme` 在导入后
   * 还会把「应用后的当前设置」另存成一条已存主题；本地仓储的 `importPackage` 只
   * 返回配置与资产，不自动落盘，所以这里补同样的两步（应用 → 存一条）。
   * 原页面注释已写明这个行为，容器照搬。
   */
  private emitImportResult(result: ThemePackageImport | undefined, applied: boolean): void {
    if (result === undefined) {
      // 用户取消选择器：上游 `importPackage` 返回 `Result.failure`，同样发失败提示。
      this.emit(themeManageEffectShowResult(MESSAGE_IMPORT_FAILED, ''));
      return;
    }
    const apply: ((patch: ThemeConfigPatch, assets: Record<string, string>) => void) | undefined =
      this.applyTheme;
    if (applied && apply !== undefined) {
      apply(fromPortableConfig(result.config), result.assets);
    }
    const context: Context | undefined = this.contextValue;
    if (context !== undefined) {
      try {
        const baseName: string = result.name.length > 0 ? result.name : '导入的主题';
        const name: string = appContainer().themePackage.uniqueSavedThemeName(context, baseName);
        const provider: (() => ThemePackageSource) | undefined = this.sourceProvider;
        if (provider !== undefined) {
          appContainer().themePackage.saveTheme(context, name, provider());
        }
      } catch (error) {
        AppLog.put(`导入后保存主题失败\n${error instanceof Error ? error.message : String(error)}`,
          error instanceof Error ? error : undefined);
      }
    }
    this.refreshSavedThemes();
    this.emit(themeManageEffectShowResult(MESSAGE_IMPORT_SUCCESS, ''));
  }

  // ---- 上游 `migrateLegacyThemes` ----

  private migrateLegacyThemes(): void {
    if (!this.tryBegin()) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      this.end();
      return;
    }
    this.mutate((state: ThemeManageUiStateModel): void => {
      state.loading = true;
    });
    try {
      const result: LegacyThemeMigrationResult =
        appContainer().themePackage.migrateLegacySavedThemes(context);
      this.refreshSavedThemes();
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.hasLegacyThemes = result.failedCount > 0;
      });
      this.emit(themeManageEffectLegacyMigrationFinished(result.migratedCount, result.failedCount));
      this.end();
    } catch (error) {
      this.mutate((state: ThemeManageUiStateModel): void => {
        state.loading = false;
      });
      this.emit(themeManageEffectShowResult(MESSAGE_MIGRATE_PARTIAL,
        error instanceof Error ? error.message : ''));
      this.end();
    }
  }

  // ---- 基础设施 ----

  /** 上游 `operationMutex.tryLock()`：拿到返回 true，拿不到直接丢弃本次动作。 */
  private tryBegin(): boolean {
    if (this.busy) {
      return false;
    }
    this.busy = true;
    return true;
  }

  private end(): void {
    this.busy = false;
  }

  private snapshot(): ThemeManageUiState {
    return this.state.clone();
  }

  private mutate(change: (state: ThemeManageUiStateModel) => void): void {
    const next: ThemeManageUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: ThemeManageEffect): void {
    if (this.disposed) {
      return;
    }
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
