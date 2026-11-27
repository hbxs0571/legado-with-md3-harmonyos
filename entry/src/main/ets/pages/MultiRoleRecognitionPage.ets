import { AppTopBar } from '../components/TopBar';
import { AppGlyph } from '../components/AppGlyph';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import { UiInput } from '../components/settings/UiInput';
import { BODY_SMALL, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import {
  CastSyntaxConfig, CastSyntaxStore, CastSyntaxValidationError, defaultCastSyntaxConfig, withCastSymbol
} from '../data/CastSyntaxStore';
import { CastSyntax } from '../reader/cast/CastSyntax';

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

  @State config: CastSyntaxConfig = defaultCastSyntaxConfig();
  @State preview: string = '';
  /** 最近一次保存失败的原因，空串表示无错误（上游 `errorRes == 0`）。 */
  @State errorText: string = '';

  onBack: () => void = () => {};

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    CastSyntaxStore.config(context).then((config: CastSyntaxConfig): void => {
      this.config = config;
      this.preview = CastSyntaxStore.preview(config);
    });
  }

  /** 改一位：与当前配置合并后整组校验，合法才落库（上游 `onIntent(SetSymbol)`）。 */
  private setSymbol(field: string, value: string): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const next = withCastSymbol(this.config, field, value);
    CastSyntaxStore.save(context, next).then((error: CastSyntaxValidationError): void => {
      if (error === 'none') {
        CastSyntaxStore.config(context).then((saved: CastSyntaxConfig): void => {
          this.config = saved;
          this.preview = CastSyntaxStore.preview(saved);
          this.errorText = '';
        });
        return;
      }
      this.errorText = CastSyntaxStore.errorText(error);
    });
  }

  /** 恢复默认四个符号（上游 `onIntent(Reset)`）。 */
  private restoreDefault(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    CastSyntaxStore.save(context, defaultCastSyntaxConfig())
      .then((error: CastSyntaxValidationError): void => {
        if (error === 'none') {
          CastSyntaxStore.config(context).then((saved: CastSyntaxConfig): void => {
            this.config = saved;
            this.preview = CastSyntaxStore.preview(saved);
            this.errorText = '';
          });
          return;
        }
        this.errorText = CastSyntaxStore.errorText(error);
      });
  }

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText('返回')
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
        title: '多角色识别',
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
                title: '前包裹符号',
                value: this.config.markStart,
                defaultValue: CastSyntax.DEFAULT_MARK_START,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('markStart', text)
              })
            }
            ThemeGroupItem({}) {
              UiInput({
                title: '后包裹符号',
                value: this.config.markEnd,
                defaultValue: CastSyntax.DEFAULT_MARK_END,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('markEnd', text)
              })
            }
            ThemeGroupItem({}) {
              UiInput({
                title: '声音池前符号',
                value: this.config.poolStart,
                defaultValue: CastSyntax.DEFAULT_POOL_START,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('poolStart', text)
              })
            }
            ThemeGroupItem({}) {
              UiInput({
                title: '声音池后符号',
                value: this.config.poolEnd,
                defaultValue: CastSyntax.DEFAULT_POOL_END,
                showDivider: false,
                onConfirm: (text: string) => this.setSymbol('poolEnd', text)
              })
            }
          }

          if (this.errorText.length > 0) {
            this.hint(this.errorText, true)
          } else {
            this.hint(`预览：${this.preview}`, false)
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

          this.hint('名字与声音池之间也接受 . · 、 等分隔（如 张三.男青年）。改动在此之后打开的章节生效。', false)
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
