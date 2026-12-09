import { AppTopBar } from '../components/TopBar';
import { AppGlyph } from '../components/AppGlyph';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import { UiInput } from '../components/settings/UiInput';
import { BODY_SMALL, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import { CastSyntax } from '../reader/cast/CastSyntax';
import {
  MultiRoleRecognitionEffect, MultiRoleRecognitionUiState,
  emptyMultiRoleRecognitionUiState, multiRoleIntentReset, multiRoleIntentSetSymbol
} from '../domain/contract/MultiRoleRecognitionContract';
import { MultiRoleRecognitionViewModel, castSymbolFieldOf } from '../viewmodel/MultiRoleRecognitionViewModel';
import { Strings } from '../lib/Strings';

/**
 * 多角色识别页（多角色规则 → 多角色识别），对齐上游
 * `ui/book/readaloud/cast/MultiRoleRecognitionScreen.kt`（157 行）+
 * `MultiRoleRecognitionViewModel.kt`（96 行）。
 *
 * 页面结构逐段照上游 LazyColumn 的五个 item：
 * ① 说明文案（`multi_role_recognition_hint`）；
 * ② 一个 SplicedColumnGroup 里四个 `InputSettingItem`（前包裹 / 后包裹 / 声音池前 / 声音池后）；
 * ③ 预览行（`cast_syntax_preview`，出错时换成错误文案并用 error 色）；
 * ④ 一个 SplicedColumnGroup 里「恢复默认」；
 * ⑤ 结尾说明（`cast_syntax_applies_next_chapter`）。
 *
 * 校验是**整组维度**的（空 / 超长 / 互相重复），所以每次改动都先把新值并进当前配置再整体校验：
 * 合法即落库并刷新预览，非法保留原配置并只给出错误文案（上游 `save()` 同口径）。
 */
@Component
export struct MultiRoleRecognitionPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 容器回灌的页面状态（`config` / `preview` / `errorText`）。 */
  @State uiState: MultiRoleRecognitionUiState = emptyMultiRoleRecognitionUiState();
  private model: MultiRoleRecognitionViewModel | undefined = undefined;

  onBack: () => void = () => {};

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model = new MultiRoleRecognitionViewModel();
    model.bindStateSink((state: MultiRoleRecognitionUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((_effect: MultiRoleRecognitionEffect): void => {
      // 上游把 `errorRes` 直接放进 UiState，页面只读状态；Effect 在这里没有额外副作用。
    });
    this.model = model;
    model.initialize(context);
  }

  aboutToDisappear(): void {
    const model = this.model;
    this.model = undefined;
    if (model !== undefined) {
      model.dispose();
    }
  }

  /** 改一位：与当前配置合并后整组校验，合法才落库（上游 `onIntent(SetSymbol)`）。 */
  private setSymbol(field: string, value: string): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.onIntent(multiRoleIntentSetSymbol(castSymbolFieldOf(field), value));
  }

  /** 恢复默认四个符号（上游 `onIntent(Reset)`）。 */
  private restoreDefault(): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.onIntent(multiRoleIntentReset());
  }

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
    .onClick(() => this.onBack());
  }

  /** 上游 `SymbolHint`：bodySmall、左右 20、上下 8，出错时用 error 色。 */
  @Builder
  hint(text: string, isError: boolean) {
    Text(text)
      .fontSize(BODY_SMALL)
      .fontColor(isError ? '#E5484D' : this.themeColorTextTertiary)
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 8 });
  }

  build() {
    Column() {
      AppTopBar({
        title: Strings.get('multi_role_recognition'),
        hasNavigation: true,
        collapsed: true,
        navigationIcon: () => { this.navigationSlot() }
      })

      Scroll() {
        Column() {
          this.hint('已分配的台词会在正文里写成「前包裹符号 + 名字 + 池前符号 + 声音池 + 池后符号 + 后包裹符号」的标记，'
            + '例如 <<张三（男青年）>>。下面的符号决定阅读器写入与识别的形式。', false)

          ThemeGroupColumn({ title: '' }) {
            ThemeGroupItem({ first: true }) {
              UiInput({
                title: Strings.get('cast_mark_start'),
                value: this.uiState.config.markStart,
                defaultValue: CastSyntax.DEFAULT_MARK_START,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('markStart', text)
              })
            }
            ThemeGroupItem({}) {
              UiInput({
                title: Strings.get('cast_mark_end'),
                value: this.uiState.config.markEnd,
                defaultValue: CastSyntax.DEFAULT_MARK_END,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('markEnd', text)
              })
            }
            ThemeGroupItem({}) {
              UiInput({
                title: Strings.get('cast_pool_start'),
                value: this.uiState.config.poolStart,
                defaultValue: CastSyntax.DEFAULT_POOL_START,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('poolStart', text)
              })
            }
            ThemeGroupItem({}) {
              UiInput({
                title: Strings.get('cast_pool_end'),
                value: this.uiState.config.poolEnd,
                defaultValue: CastSyntax.DEFAULT_POOL_END,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('poolEnd', text)
              })
            }
          }

          if (this.uiState.errorText.length > 0) {
            this.hint(this.uiState.errorText, true)
          } else {
            this.hint(`预览：${this.uiState.preview}`, false)
          }

          ThemeGroupColumn({ title: '' }) {
            ThemeGroupItem({ first: true }) {
              Row() {
                Text('恢复默认')
                  .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
                AppGlyph({ name: 'keyboardArrowRight', glyphSize: 20, tint: this.themeColorTextTertiary })
              }
              .width('100%')
              .padding({ left: 16, right: 14, top: 15, bottom: 15 })
              .onClick(() => this.restoreDefault());
            }
          }

          this.hint(Strings.get('cast_syntax_applies_next_chapter'), false)
        }
        .width('100%')
        .padding({ bottom: 120 })
      }
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
