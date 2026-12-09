/**
 * 封面配置页状态容器。
 *
 * 逐项对齐上游 `ui/config/coverConfig/CoverConfigViewModel.kt`（150 行）：
 *   - 上游 `init` 用 `combine(albums, selection, settings)` 三流合成状态；
 *     本地没有 Flow，改成「每次写操作后 `refresh()` 重取」——语义等价（写完全量重取），
 *     只是少了上游的增量推送。
 *   - 16 个 `SetXxx` 一律走 `settingsGateway.update { it.copy(field = value) }`，
 *     由网关负责落盘与双向类型映射（本地颜色存 `'#RRGGBB'`，上游是 ARGB Int）。
 *   - `ShowSheet(Rule)` 额外读一次封面规则（上游 `BookCover.getCoverRule()`）；
 *     `RestoreDefaultRule` 只改草稿不落库；`SaveRule` 的两道护栏照抄上游
 *     （空值拦截 → 提示；与默认规则相同 → 删缓存而不是写一份和默认一样的）。
 */

import { Context } from '@kit.AbilityKit';
import {
  CoverConfigEffect,
  CoverConfigIntent,
  CoverConfigSheet,
  CoverConfigUiState,
  CoverRuleUiState,
  coverConfigEffectShowToast,
  coverRuleUiState,
  emptyCoverConfigUiState
} from '../domain/contract/CoverConfigContract';
import {
  CoverAlbumImageUi,
  CoverAlbumItemUi,
  CoverAlbumSelectionUiState,
  emptyCoverAlbumSelectionUiState
} from '../domain/contract/CoverAlbumContract';
import { CoverSettings } from '../domain/model/settings/CoverSettings';
import { CoverAlbum, CoverAlbumImage } from '../domain/model/CoverAlbum';
import { CoverAlbumUseCase } from '../domain/usecase/CoverAlbumUseCase';
import { CoverSettingsGateway } from '../domain/gateway/CoverSettingsGateway';
import { CoverRule, CoverRuleRepository, DEFAULT_COVER_RULE, copyCoverRule, isDefaultCoverRule } from '../data/repository/CoverRuleRepository';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class CoverConfigUiStateModel implements CoverConfigUiState {
  settings: CoverSettings = {};
  albumSelection: CoverAlbumSelectionUiState = emptyCoverAlbumSelectionUiState();
  activeSheet?: CoverConfigSheet = undefined;
  rule: CoverRuleUiState = coverRuleUiState();

  constructor(state?: CoverConfigUiState) {
    if (state !== undefined) {
      this.settings = CoverConfigUiStateModel.copySettings(state.settings);
      this.albumSelection = CoverConfigUiStateModel.copyAlbumSelection(state.albumSelection);
      const sheet: CoverConfigSheet | undefined = state.activeSheet;
      this.activeSheet = sheet === undefined
        ? undefined
        : { kind: sheet.kind, field: sheet.field };
      this.rule = {
        enabled: state.rule.enabled,
        searchUrl: state.rule.searchUrl,
        coverRule: state.rule.coverRule
      };
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): CoverConfigUiStateModel {
    return new CoverConfigUiStateModel(this);
  }

  /** 逐字段复制设置（ArkTS 不能用对象展开语法）。 */
  static copySettings(settings: CoverSettings): CoverSettings {
    return {
      loadOnlyOnWifi: settings.loadOnlyOnWifi,
      useDefaultCover: settings.useDefaultCover,
      restrictCoverRatio: settings.restrictCoverRatio,
      showShadow: settings.showShadow,
      showStroke: settings.showStroke,
      useDefaultColor: settings.useDefaultColor,
      textColor: settings.textColor,
      shadowColor: settings.shadowColor,
      showName: settings.showName,
      showAuthor: settings.showAuthor,
      textColorDark: settings.textColorDark,
      shadowColorDark: settings.shadowColorDark,
      showNameDark: settings.showNameDark,
      showAuthorDark: settings.showAuthorDark,
      infoOrientation: settings.infoOrientation,
      exploreFilterState: settings.exploreFilterState,
      defaultCover: settings.defaultCover,
      defaultCoverDark: settings.defaultCoverDark
    };
  }

  static copyImage(image: CoverAlbumImageUi): CoverAlbumImageUi {
    return { id: image.id, path: image.path };
  }

  static copyAlbum(album: CoverAlbumItemUi): CoverAlbumItemUi {
    return {
      id: album.id,
      name: album.name,
      lightImages: album.lightImages.map((image: CoverAlbumImageUi) => CoverConfigUiStateModel.copyImage(image)),
      darkImages: album.darkImages.map((image: CoverAlbumImageUi) => CoverConfigUiStateModel.copyImage(image))
    };
  }

  static copyAlbumSelection(selection: CoverAlbumSelectionUiState): CoverAlbumSelectionUiState {
    return {
      albums: selection.albums.map((album: CoverAlbumItemUi) => CoverConfigUiStateModel.copyAlbum(album)),
      selectedAlbumId: selection.selectedAlbumId
    };
  }
}

export class CoverConfigViewModel {
  private state: CoverConfigUiStateModel = new CoverConfigUiStateModel(emptyCoverConfigUiState());
  private stateSink: ((state: CoverConfigUiState) => void) | undefined = undefined;
  private effectSink: ((effect: CoverConfigEffect) => void) | undefined = undefined;
  private settingsGatewayValue: CoverSettingsGateway | undefined = undefined;
  private albumUseCaseValue: CoverAlbumUseCase | undefined = undefined;
  private ruleRepositoryValue: CoverRuleRepository | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免「连点两次开关」并发写。 */
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: CoverConfigUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: CoverConfigEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): CoverConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化：首次拉一次全量，重复调用只补一次重取。 */
  initialize(context: Context, settingsGateway: CoverSettingsGateway,
    albumUseCase: CoverAlbumUseCase, ruleRepository: CoverRuleRepository): void {
    this.contextValue = context;
    this.settingsGatewayValue = settingsGateway;
    this.albumUseCaseValue = albumUseCase;
    this.ruleRepositoryValue = ruleRepository;
    const first: boolean = !this.initialized;
    this.initialized = true;
    this.enqueue(async (): Promise<void> => {
      await this.reloadSettings();
      await this.reloadAlbums();
      if (first) {
        await this.loadRule();
      }
    });
  }

  /** 供界面在重新进入页面时刷新（对应上游 `WhileSubscribed` 的重新订阅）。 */
  refresh(): void {
    if (!this.initialized) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.reloadSettings();
      await this.reloadAlbums();
    });
  }

  onIntent(intent: CoverConfigIntent): void {
    switch (intent.kind) {
      case 'SetLoadOnlyOnWifi':
        this.updateSettings((draft: CoverSettings): void => { draft.loadOnlyOnWifi = intent.boolValue; });
        return;
      case 'SetUseDefaultCover':
        this.updateSettings((draft: CoverSettings): void => { draft.useDefaultCover = intent.boolValue; });
        return;
      case 'SetRestrictCoverRatio':
        this.updateSettings((draft: CoverSettings): void => { draft.restrictCoverRatio = intent.boolValue; });
        return;
      case 'SetShowShadow':
        this.updateSettings((draft: CoverSettings): void => { draft.showShadow = intent.boolValue; });
        return;
      case 'SetShowStroke':
        this.updateSettings((draft: CoverSettings): void => { draft.showStroke = intent.boolValue; });
        return;
      case 'SetUseDefaultColor':
        this.updateSettings((draft: CoverSettings): void => { draft.useDefaultColor = intent.boolValue; });
        return;
      case 'SetInfoOrientation':
        this.updateSettings((draft: CoverSettings): void => { draft.infoOrientation = intent.textValue; });
        return;
      case 'SetExploreFilterState':
        this.updateSettings((draft: CoverSettings): void => { draft.exploreFilterState = intent.numberValue; });
        return;
      case 'SetShowName':
        this.updateSettings((draft: CoverSettings): void => { draft.showName = intent.boolValue; });
        return;
      case 'SetShowAuthor':
        this.updateSettings((draft: CoverSettings): void => { draft.showAuthor = intent.boolValue; });
        return;
      case 'SetShowNameDark':
        this.updateSettings((draft: CoverSettings): void => { draft.showNameDark = intent.boolValue; });
        return;
      case 'SetShowAuthorDark':
        this.updateSettings((draft: CoverSettings): void => { draft.showAuthorDark = intent.boolValue; });
        return;
      case 'SetTextColor':
        this.updateSettings((draft: CoverSettings): void => { draft.textColor = intent.numberValue; });
        return;
      case 'SetShadowColor':
        this.updateSettings((draft: CoverSettings): void => { draft.shadowColor = intent.numberValue; });
        return;
      case 'SetTextColorDark':
        this.updateSettings((draft: CoverSettings): void => { draft.textColorDark = intent.numberValue; });
        return;
      case 'SetShadowColorDark':
        this.updateSettings((draft: CoverSettings): void => { draft.shadowColorDark = intent.numberValue; });
        return;
      case 'ShowSheet':
        this.showSheet(intent.sheet);
        return;
      case 'DismissSheet':
        this.mutate((): void => { this.state.activeSheet = undefined; });
        return;
      case 'SelectAlbum':
        this.selectAlbum(intent.textValue);
        return;
      case 'SetRuleEnabled':
        this.mutate((): void => { this.state.rule.enabled = intent.boolValue; });
        return;
      case 'SetRuleSearchUrl':
        this.mutate((): void => { this.state.rule.searchUrl = intent.textValue; });
        return;
      case 'SetRuleExpression':
        this.mutate((): void => { this.state.rule.coverRule = intent.textValue; });
        return;
      case 'RestoreDefaultRule':
        this.restoreDefaultRule();
        return;
      case 'SaveRule':
        this.saveRule();
        return;
      default:
        return;
    }
  }

  private showSheet(sheet: CoverConfigSheet | undefined): void {
    if (sheet === undefined) {
      return;
    }
    this.mutate((): void => {
      this.state.activeSheet = { kind: sheet.kind, field: sheet.field };
    });
    if (sheet.kind === 'Rule') {
      this.enqueue(async (): Promise<void> => {
        await this.loadRule();
      });
    }
  }

  private updateSettings(transform: (value: CoverSettings) => void): void {
    const gateway: CoverSettingsGateway = this.requireSettingsGateway();
    this.enqueue(async (): Promise<void> => {
      await gateway.update((value: CoverSettings): CoverSettings => {
        const draft: CoverSettings = CoverConfigUiStateModel.copySettings(value);
        transform(draft);
        return draft;
      });
      await this.reloadSettings();
    });
  }

  private selectAlbum(albumId: string): void {
    const useCase: CoverAlbumUseCase = this.requireAlbumUseCase();
    const target: string | undefined = albumId.length === 0 ? undefined : albumId;
    this.enqueue(async (): Promise<void> => {
      await useCase.selectAlbum(target);
      await this.reloadAlbums();
    });
  }

  private restoreDefaultRule(): void {
    this.mutate((): void => {
      this.state.rule = {
        enabled: DEFAULT_COVER_RULE.enable,
        searchUrl: DEFAULT_COVER_RULE.searchUrl,
        coverRule: DEFAULT_COVER_RULE.coverRule
      };
    });
    this.emit(coverConfigEffectShowToast('restore_default'));
  }

  private saveRule(): void {
    const rule: CoverRuleUiState = this.state.rule;
    // 上游用 `isBlank()`（纯空白也算空），本地 trim 后判长度等价。
    if (rule.searchUrl.trim().length === 0 || rule.coverRule.trim().length === 0) {
      this.emit(coverConfigEffectShowToast('cover_rule_fields_required'));
      return;
    }
    const repository: CoverRuleRepository = this.requireRuleRepository();
    const context: Context = this.context();
    this.enqueue(async (): Promise<void> => {
      const draft: CoverRule = copyCoverRule(DEFAULT_COVER_RULE);
      draft.enable = rule.enabled;
      draft.searchUrl = rule.searchUrl;
      draft.coverRule = rule.coverRule;
      if (isDefaultCoverRule(draft)) {
        await repository.del(context);
      } else {
        await repository.save(context, draft);
      }
      this.mutate((): void => { this.state.activeSheet = undefined; });
    });
  }

  private async loadRule(): Promise<void> {
    const repository: CoverRuleRepository = this.requireRuleRepository();
    const context: Context = this.context();
    const rule: CoverRule = await repository.load(context);
    this.mutate((): void => {
      this.state.rule = {
        enabled: rule.enable,
        searchUrl: rule.searchUrl,
        coverRule: rule.coverRule
      };
    });
  }

  private async reloadSettings(): Promise<void> {
    const gateway: CoverSettingsGateway = this.requireSettingsGateway();
    const settings: CoverSettings = await gateway.settings;
    this.mutate((): void => {
      this.state.settings = CoverConfigUiStateModel.copySettings(settings);
    });
  }

  private async reloadAlbums(): Promise<void> {
    const useCase: CoverAlbumUseCase = this.requireAlbumUseCase();
    const albums: CoverAlbum[] = await useCase.albums;
    const selection = await useCase.selection;
    const items: CoverAlbumItemUi[] = albums.map((album: CoverAlbum): CoverAlbumItemUi => {
      return {
        id: album.id,
        name: album.name,
        lightImages: album.lightImages.map((image: CoverAlbumImage): CoverAlbumImageUi => {
          return { id: image.id, path: image.path };
        }),
        darkImages: album.darkImages.map((image: CoverAlbumImage): CoverAlbumImageUi => {
          return { id: image.id, path: image.path };
        })
      };
    });
    this.mutate((): void => {
      this.state.albumSelection = {
        albums: items,
        selectedAlbumId: selection.albumId
      };
    });
  }

  private requireSettingsGateway(): CoverSettingsGateway {
    if (this.settingsGatewayValue === undefined) {
      throw new Error('CoverConfigViewModel 尚未 initialize');
    }
    return this.settingsGatewayValue;
  }

  private requireAlbumUseCase(): CoverAlbumUseCase {
    if (this.albumUseCaseValue === undefined) {
      throw new Error('CoverConfigViewModel 尚未 initialize');
    }
    return this.albumUseCaseValue;
  }

  private requireRuleRepository(): CoverRuleRepository {
    if (this.ruleRepositoryValue === undefined) {
      throw new Error('CoverConfigViewModel 尚未 initialize');
    }
    return this.ruleRepositoryValue;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('CoverConfigViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`封面配置操作失败：${error.message}`);
      });
  }

  private snapshot(): CoverConfigUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: CoverConfigEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
