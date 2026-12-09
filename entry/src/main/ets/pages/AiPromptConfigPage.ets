import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { BODY_MEDIUM } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import {
  AiPromptConfigDialog,
  AiPromptConfigEffect,
  AiPromptConfigIntent,
  AiPromptConfigUiState,
  AiPromptTaskItem,
  aiPromptConfigIntentCloseDialog,
  aiPromptConfigIntentOpenPromptDialog,
  aiPromptConfigIntentOpenRestoreAllDialog,
  aiPromptConfigIntentResetPrompt,
  aiPromptConfigIntentRestoreAllDefaults,
  aiPromptConfigIntentSavePrompt,
  aiPromptConfigIntentUpdateDialogPrompt,
  emptyAiPromptConfigUiState
} from '../domain/contract/AiPromptConfigContract';
import { AiPromptConfigUiStateModel, AiPromptConfigViewModel } from '../viewmodel/AiPromptConfigViewModel';
import { Strings } from '../lib/Strings';

/** 上游 `AiPromptConfigScreen.kt:150` 的 `heightIn(min = 200.dp, max = 400.dp)`。 */
const PROMPT_MIN_HEIGHT: number = 200;
const PROMPT_MAX_HEIGHT: number = 400;

/**
 * AI 提示词设置页，对齐上游 `ui/config/ai/prompt/AiPromptConfigScreen.kt`（178 行）。
 *
 * 上游形态 `AiPromptConfigScreen(state, effects, onIntent, onBackClick)` —— 页面不持有业务状态、
 * 不直连网关：8 行的「重置」钮、行本身、以及「全部恢复默认」都只发 Intent。
 *
 * 本地差异只有布局层：上游 `AppScaffold` + `GlassMediumFlexibleTopAppBar` + `LazyColumn`，
 * 本地设置子页统一用 `CollapsingSettingsHeader` + `Scroll`（与 `AppTranslationSettingsPage`、
 * `AiSummaryConfigPage` 一致）。
 */
@Component
export struct AiPromptConfigPage {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State uiState: AiPromptConfigUiState = emptyAiPromptConfigUiState();
  @State collapsedHeader: boolean = false;

  private settingsScroller: Scroller = new Scroller();
  private model: AiPromptConfigViewModel | undefined = undefined;

  aboutToAppear(): void {
    this.bindModel();
    this.model?.initialize();
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  /** 上游 `AiPromptConfigViewModel` 由 Koin 注入；本地在页面里建一次并绑两个出口。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    const model = new AiPromptConfigViewModel(appContainer().aiProfileGateway);
    model.bindStateSink((state: AiPromptConfigUiState) => {
      this.uiState = new AiPromptConfigUiStateModel(state);
    });
    model.bindEffectSink((effect: AiPromptConfigEffect) => this.onEffect(effect));
    this.model = model;
  }

  /** 上游 `effects.collectLatest { snackbarHostState.showSnackbar(it.message) }`：只有提示一支。 */
  private onEffect(effect: AiPromptConfigEffect): void {
    if (effect.message.length > 0) {
      this.onToast(effect.message);
    }
  }

  private send(intent: AiPromptConfigIntent): void {
    this.model?.onIntent(intent);
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true
      : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  private editPromptDialog(): AiPromptConfigDialog | undefined {
    const dialog = this.uiState.activeDialog;
    return dialog !== undefined && dialog.kind === 'EditPrompt' ? dialog : undefined;
  }

  private restoreAllDialog(): AiPromptConfigDialog | undefined {
    const dialog = this.uiState.activeDialog;
    return dialog !== undefined && dialog.kind === 'RestoreAllConfirm' ? dialog : undefined;
  }

  /**
   * 按任务类型从当前状态现取提示词。
   * `ForEach` 的 key 是 `item.taskType`，保存后 key 不变、ArkUI 复用旧节点，
   * 闭包里捕获的 `item.currentPrompt` 会是旧值；打开对话框时按类型重取一次。
   */
  private currentPromptOf(taskType: string): string {
    for (const item of this.uiState.items) {
      if (item.taskType === taskType) {
        return item.currentPrompt;
      }
    }
    return '';
  }

  /** 上游 `AppTextField(value = dialog.currentPrompt, singleLine = false, maxLines = 15)`。 */
  @Builder
  private PromptDialogContent() {
    TextArea({
      text: this.editPromptDialog() === undefined
        ? '' : (this.editPromptDialog() as AiPromptConfigDialog).currentPrompt,
      placeholder: ''
    })
      .fontSize(BODY_MEDIUM)
      .width('100%')
      .constraintSize({ minHeight: PROMPT_MIN_HEIGHT, maxHeight: PROMPT_MAX_HEIGHT })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(8)
      .onChange((text: string) => this.send(aiPromptConfigIntentUpdateDialogPrompt(text)))
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        CollapsingSettingsHeader({
          title: '提示词设置',
          collapsed: this.collapsedHeader,
          onBack: () => this.onBack()
        })

        Scroll(this.settingsScroller) {
          Column() {
            // 上游第一块：`SplicedColumnGroup(title = ai_prompt_setting)`，8 条任务逐行，
            // 行尾 `IconButton` + `Icons.Default.Restore` 单独触发单条重置。
            UiSection({ title: '提示词设置' }) {
              ForEach(this.uiState.items, (item: AiPromptTaskItem, index: number) => {
                UiAction({
                  title: item.name,
                  detail: item.description,
                  showDivider: index < this.uiState.items.length - 1,
                  trailingGlyph: 'restore',
                  onSelect: () => this.send(aiPromptConfigIntentOpenPromptDialog(
                    item.taskType, this.currentPromptOf(item.taskType))),
                  onTrailingTap: () => this.send(aiPromptConfigIntentResetPrompt(item.taskType))
                })
              }, (item: AiPromptTaskItem) => item.taskType)
            }

            // 上游第二块：无标题 `SplicedColumnGroup`，只有「全部恢复默认」一行。
            UiSection({ title: '' }) {
              UiAction({
                showDivider: false,
                title: Strings.get('ai_prompt_restore_all'),
                detail: Strings.get('ai_prompt_restore_all_desc'),
                onSelect: () => this.send(aiPromptConfigIntentOpenRestoreAllDialog())
              })
            }
          }.width('100%').padding({ top: 6, bottom: 120 })
        }
        .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .layoutWeight(1).scrollBar(BarState.Off)
        .onScroll(() => this.updateHeader())
      }.width('100%').height('100%')

      // 上游 `EditPrompt` 对话框：确认保存该条提示词，取消关框。
      if (this.editPromptDialog() !== undefined) {
        AppAlertDialog({
          title: Strings.get('ai_prompt_edit_title'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => {
            const dialog = this.editPromptDialog();
            if (dialog !== undefined) {
              this.send(aiPromptConfigIntentSavePrompt(dialog.taskType, dialog.currentPrompt));
            }
          },
          onDismiss: () => this.send(aiPromptConfigIntentCloseDialog()),
          content: () => { this.PromptDialogContent() }
        })
      }

      // 上游 `RestoreAllConfirm` 对话框：只有正文，没有输入区。
      if (this.restoreAllDialog() !== undefined) {
        AppAlertDialog({
          title: Strings.get('ai_prompt_restore_all'),
          text: Strings.get('ai_prompt_restore_all_confirm'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => this.send(aiPromptConfigIntentRestoreAllDefaults()),
          onDismiss: () => this.send(aiPromptConfigIntentCloseDialog())
        })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
