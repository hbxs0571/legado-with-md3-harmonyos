import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { ThemeItemDivider } from '../components/ThemeItemDivider';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import {
  ThemeConfigPatch, ThemePackageSource, colorFromArgbInt
} from '../data/repository/ThemePackageRepository';
import { BODY_LARGE, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { SavedThemeEntry } from '../data/repository/ThemePackageRepository';
import {
  ThemeManageEffect, ThemeManageIntent, ThemeManageUiState, emptyThemeManageUiState,
  themeManageFilteredThemes, themeManageIntentApplySavedTheme, themeManageIntentDeleteSavedTheme,
  themeManageIntentDismissDialog, themeManageIntentImportLegacyJson,
  themeManageIntentImportPackage, themeManageIntentMigrateLegacyThemes,
  themeManageIntentOpenApplyDialog, themeManageIntentOpenDeleteDialog,
  themeManageIntentOpenEditSheet, themeManageIntentOpenSaveDialog,
  themeManageIntentRenameTheme, themeManageIntentRequestExport,
  themeManageIntentSaveTheme, themeManageIntentUpdateRenameName,
  themeManageIntentUpdateSaveName, themeManageIntentUpdateSearchQuery
} from '../domain/contract/ThemeManageContract';
import { ThemeManageViewModel } from '../viewmodel/ThemeManageViewModel';
import { Strings } from '../lib/Strings';

/**
 * 主题包管理页，对应上游 `ui/config/themeManage/ThemeManageScreen.kt`（331 行）
 * 与 `ThemeManageViewModel.kt`（231 行）。
 *
 * 结构与上游逐块对齐：
 * ① 顶部五个入口（`SplicedColumnGroup` + 5 个 `ClickableSettingItem`）：保存当前设置 /
 *    导出当前主题 / 导入主题包 / 导入旧版主题配置 / 条件渲染的迁移旧版主题；
 * ② `savedThemes.isNotEmpty()` 时才有：`SearchBar`（占位 `search_placeholder`=「搜索…」）
 *    + 「已保存的主题」标题（`titleSmall` / `onSurfaceVariant`）+ 主题卡片列表；
 * ③ 主题卡片：整卡可点 = 应用（`GlassCard(onClick)`）；左列名字单行 + 日/夜两组各 3 个
 *    12dp 色点（两组间距 8dp、组内 4dp）；右侧三个图标按钮（编辑 / 分享 / 删除）。
 *    **上游没有「日间」「夜间」文字标签，也没有「应用」文字按钮**；
 * ④ 四个对话框：保存（带名称输入）、应用、删除、编辑（改名）。
 *
 * 上游没有空态文案：`savedThemes.isEmpty()` 时整块搜索框与列表都不渲染，本地照做。
 *
 * 状态、动作与副作用全部走 `ThemeManageViewModel`；页面只负责渲染与转发 intent。
 * 宿主动作（当前设置快照、应用主题补丁）通过 `bindHostActions` 注入，与其它已迁移页面同口径。
 */
@Component
export struct ThemeManagePage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
  @StorageProp('themeCardBackground') themeCardBackground: string = '';
  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 取当前设置快照，用于「保存当前设置」「导出当前主题」。 */
  provideSource: () => ThemePackageSource = () => {
    throw new Error('未注入主题来源');
  };
  /** 应用一份主题补丁（配置 + 已落盘的资产路径），由 `Index` 实现。 */
  onApplyTheme: (patch: ThemeConfigPatch, assets: Record<string, string>) => void =
    (_patch: ThemeConfigPatch, _assets: Record<string, string>) => {};

  @State collapsedHeader: boolean = false;
  @State uiState: ThemeManageUiState = emptyThemeManageUiState();
  private model: ThemeManageViewModel | undefined = undefined;
  private settingsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const model = new ThemeManageViewModel();
    this.model = model;
    model.bindStateSink((state: ThemeManageUiState) => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: ThemeManageEffect) => {
      this.handleEffect(effect);
    });
    model.bindHostActions(() => this.provideSource(),
      (patch: ThemeConfigPatch, assets: Record<string, string>) => {
        this.onApplyTheme(patch, assets);
      });
    const context = this.hostContext();
    if (context !== undefined) {
      model.initialize(context);
    }
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: ThemeManageIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  private handleEffect(effect: ThemeManageEffect): void {
    if (effect.kind === 'ShowResult') {
      const text = effect.detail.length > 0 ? `${effect.message}：${effect.detail}` : effect.message;
      this.onUnavailableAction(text);
      return;
    }
    if (effect.kind === 'LegacyMigrationFinished') {
      if (effect.failedCount > 0) {
        this.onUnavailableAction(`已迁移 ${effect.migratedCount} 个主题，${effect.failedCount} 个迁移失败`);
      } else {
        this.onUnavailableAction(`已迁移 ${effect.migratedCount} 个旧版主题`);
      }
      return;
    }
    // `OpenExportDocument` / `OpenImportPackage` / `OpenImportLegacyJson`：本地由仓储
    // 自己拉系统选择器（见契约文件头第 3 条），这三个 effect 不会发出来。
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  private hostContext(): Context | undefined {
    return this.getUIContext().getHostContext();
  }

  /**
   * 上游 `ThemeColorGroup(primary, secondary, surface)` 的三个 12dp 圆点。
   *
   * 上游的取值链（`ThemeManageScreen.kt:247-271`）是「清单里对应色位非 0 就用它，
   * 否则逐级回退」；本地 `previewColors` 只做了第一步（0 → 空串），回退到
   * `MaterialTheme.colorScheme.*` 这一步在页面里补。
   */
  @Builder
  private ColorGroup(primary: string, secondary: string, surface: string) {
    Row({ space: 4 }) {
      Row().width(12).height(12).borderRadius(6)
        .backgroundColor(primary.length > 0 ? primary : this.themeColorAccent)
        .border({ width: 1, color: this.themeColorTextTertiary })
      Row().width(12).height(12).borderRadius(6)
        .backgroundColor(secondary.length > 0 ? secondary : primary.length > 0
          ? primary : this.themeColorAccent)
        .border({ width: 1, color: this.themeColorTextTertiary })
      Row().width(12).height(12).borderRadius(6)
        .backgroundColor(surface.length > 0 ? surface : '#F7F2FA')
        .border({ width: 1, color: this.themeColorTextTertiary })
    }
  }

  /** 上游 `SavedThemeItem` 的颜色回退链，见 `ColorGroup` 注释。 */
  private lightColors(entry: SavedThemeEntry): string[] {
    const config = entry.config;
    const primary = colorFromArgbInt(config.themeColor);
    const secondary = colorFromArgbInt(config.secondaryThemeColor);
    const surface = colorFromArgbInt(config.themeBackgroundColor);
    return [primary, secondary, surface];
  }

  private darkColors(entry: SavedThemeEntry): string[] {
    const config = entry.config;
    const lightPrimary = colorFromArgbInt(config.themeColor);
    const darkPrimary = colorFromArgbInt(config.themeColorNight);
    const darkSecondary = colorFromArgbInt(config.secondaryThemeColorNight);
    const darkSurface = colorFromArgbInt(config.themeBackgroundColorNight);
    // 上游：`darkPrimary = themeColorNight ?: cNPrimary ?: lightPrimary`；
    // `darkSecondary = secondaryThemeColorNight ?: lightSecondary`；
    // `darkSurface = themeBackgroundColorNight ?: (深色个性化 ? themeBackgroundColor : 纯黑 ? Black : 0xFF1C1B1F)`。
    const primary = darkPrimary.length > 0 ? darkPrimary
      : lightPrimary.length > 0 ? lightPrimary : '';
    const secondary = darkSecondary.length > 0 ? darkSecondary
      : colorFromArgbInt(config.secondaryThemeColor);
    let surface = darkSurface;
    if (surface.length === 0) {
      if (config.enableDeepPersonalization && config.themeBackgroundColor !== 0) {
        surface = colorFromArgbInt(config.themeBackgroundColor);
      } else {
        surface = config.isPureBlack ? '#000000' : '#1C1B1F';
      }
    }
    return [primary, secondary, surface];
  }

  /** 上游 `SmallPlainButton(icon, contentDescription)`：32dp 无底色图标按钮。 */
  @Builder
  private IconAction(icon: AppGlyphName, label: string, onTap: () => void) {
    SmallPlainIconButton({
      icon: icon,
      iconSize: 20,
      label: label,
      onSelect: onTap
    })
  }

  @Builder
  private SavedThemeCard(entry: SavedThemeEntry) {
    Row() {
      Column() {
        Text(entry.name)
          .fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').textAlign(TextAlign.Start)
        Row({ space: 4 }) {
          this.ColorGroup(this.lightColors(entry)[0], this.lightColors(entry)[1],
            this.lightColors(entry)[2])
          Blank().width(8)
          this.ColorGroup(this.darkColors(entry)[0], this.darkColors(entry)[1],
            this.darkColors(entry)[2])
        }.margin({ top: 4 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      // 上游三个 `SmallPlainButton`：编辑 / 分享 / 删除，`contentDescription` 取
      // `R.string.edit`「编辑」、`R.string.share`「分享」、`R.string.delete`「删除」。
      this.IconAction('edit', Strings.get('edit'), () => {
        this.dispatch(themeManageIntentOpenEditSheet(entry));
      })
      this.IconAction('share', Strings.get('share'), () => {
        this.dispatch(themeManageIntentRequestExport(entry));
      })
      this.IconAction('delete', '删除', () => {
        this.dispatch(themeManageIntentOpenDeleteDialog(entry));
      })
    }.width('calc(100% - 32vp)').padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .margin({ left: 16, right: 16, top: 4 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)
      .borderRadius(this.themeCardRadius)
      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
      .backgroundImage(this.themeContainerBackground.length > 0
        ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
      // 上游 `GlassCard(onClick = onApply)`：整卡可点 = 打开应用确认框。
      .onClick(() => {
        this.dispatch(themeManageIntentOpenApplyDialog(entry));
      })
  }

  @Builder
  private EntryRow(title: string, summary: string, onSelect: () => void) {
    Row() {
      Column() {
        Text(title).fontSize(BODY_LARGE).fontColor(this.themeColorTextSecondary)
        Text(summary).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Image($r('app.media.reader_next')).width(16).height(16).fillColor(this.themeColorTextTertiary)
    }.width('100%').padding({ left: 16, right: 16, top: 13, bottom: 13 }).onClick(onSelect)
  }

  /** 上游 `SearchBar(query, onQueryChange, placeholder = search_placeholder, autoFocus = false)`。 */
  @Builder
  private SearchRow() {
    Row() {
      AppGlyph({ name: 'search', glyphSize: 18, tint: this.themeColorTextTertiary })
      TextInput({ text: this.uiState.searchQuery, placeholder: Strings.get('search_placeholder') })
        .layoutWeight(1).backgroundColor(Color.Transparent)
        .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .padding({ left: 8 }).height(44)
        .onChange((value: string) => {
          this.dispatch(themeManageIntentUpdateSearchQuery(value));
        })
    }.width('calc(100% - 32vp)').padding({ left: 12, right: 12 })
      .margin({ left: 16, right: 16, top: 8 })
      .backgroundColor(this.themeCardBackground.length > 0
        ? this.themeCardBackground : this.themeColorSurfaceSecondary)
      .borderRadius(22)
      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
  }

  /** 保存对话框正文：上游 `AppTextField(placeholder = theme_manage_name_hint)`。 */
  @Builder
  private SaveNameInput() {
    TextInput({ text: this.saveDialogName(), placeholder: Strings.get('theme_manage_name_hint') })
      .width('100%').height(44)
      .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
      .placeholderColor(this.themeColorTextTertiary)
      .backgroundColor(this.themeColorSurfaceElevated)
      .borderRadius(10)
      .onChange((value: string) => {
        this.dispatch(themeManageIntentUpdateSaveName(value));
      })
  }

  private saveDialogName(): string {
    const dialog = this.uiState.dialog;
    return dialog !== undefined && dialog.kind === 'Save' ? dialog.name : '';
  }

  build() {
    // Stack 的 alignContent 只作用于对话框（内容 Column 是 100% 高，对齐不起作用），
    // 所以保持 Center 让对话框居中；列表贴顶由 Scroll 自己的 `.align(Alignment.Top)` 负责。
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        CollapsingSettingsHeader({
          title: Strings.get('theme_pack'), collapsed: this.collapsedHeader, onBack: () => this.onBack()
        })

        Scroll(this.settingsScroller) {
          Column() {
            // ① 五个入口，顺序与文案逐条对齐 `strings.xml` 的 theme_manage_*。
            Column() {
              this.EntryRow(Strings.get('theme_manage_save_current'), Strings.get('theme_manage_save_current_summary'), () => {
                this.dispatch(themeManageIntentOpenSaveDialog());
              })
              ThemeItemDivider()
              this.EntryRow(Strings.get('theme_manage_export_current'), Strings.get('theme_manage_export_current_summary'), () => {
                this.dispatch(themeManageIntentRequestExport(undefined));
              })
              ThemeItemDivider()
              this.EntryRow(Strings.get('theme_manage_import_package'), Strings.get('theme_manage_import_package_summary'), () => {
                this.dispatch(themeManageIntentImportPackage());
              })
              ThemeItemDivider()
              this.EntryRow(Strings.get('theme_manage_import_config'), Strings.get('theme_manage_import_config_summary'), () => {
                this.dispatch(themeManageIntentImportLegacyJson());
              })
              if (this.uiState.hasLegacyThemes) {
                ThemeItemDivider()
                this.EntryRow(Strings.get('theme_manage_migrate_legacy'), Strings.get('theme_manage_migrate_legacy_summary'), () => {
                  this.dispatch(themeManageIntentMigrateLegacyThemes());
                })
              }
            }.width('calc(100% - 32vp)').margin({ left: 16, right: 16, top: 12 })
              .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)
              .borderRadius(this.themeCardRadius)
              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
              .backgroundImage(this.themeContainerBackground.length > 0
                ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)

            // ② 上游只在有已存主题时显示搜索框、标题与列表；空态整块不渲染。
            if (this.uiState.savedThemes.length > 0) {
              this.SearchRow()
              Text(Strings.get('theme_manage_saved_themes')).fontSize(TITLE_SMALL).fontColor(this.themeColorOnSurfaceVariant)
                .alignSelf(ItemAlign.Start).padding({ left: 18, top: 8, bottom: 4 })
              ForEach(themeManageFilteredThemes(this.uiState), (entry: SavedThemeEntry) => {
                this.SavedThemeCard(entry)
              }, (entry: SavedThemeEntry) => entry.name)
            }

            Column().height(32)
          }.width('100%')
        }.layoutWeight(1).scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
          // 内容不足一屏时 ArkUI 的 Scroll 会把内容垂直居中，上游 `LazyColumn` 是从顶部排的；
          // 不显式钉住顶部，空态下四行入口会浮在屏幕中间（2026-12-07 上机截图证实）。
          .align(Alignment.Top)
          .onDidScroll(() => this.updateHeader())
      }.width('100%').height('100%')
        .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
          : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
        .backgroundImage(this.themeAppBackground.length > 0
          ? `file://${this.themeAppBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)

      // ③ 四个对话框，标题 / 正文 / 按钮文案逐条照 `strings.xml`。
      if (this.uiState.dialog !== undefined && this.uiState.dialog.kind === 'Save') {
        AppAlertDialog({
          title: Strings.get('theme_manage_save_theme'),
          confirmText: '保存',
          dismissText: '取消',
          onConfirm: () => {
            const name = this.saveDialogName().trim();
            if (name.length > 0) {
              // 上游：`SaveTheme(name)` 然后 `DismissDialog`；空名时按钮本就不可用。
              // source 传 undefined，由容器取页面注入的 provideSource()。
              this.dispatch(themeManageIntentSaveTheme(name, undefined, undefined));
              this.dispatch(themeManageIntentDismissDialog());
            }
          },
          onDismiss: () => {
            this.dispatch(themeManageIntentDismissDialog());
          },
          content: () => {
            this.SaveNameInput();
          }
        });
      }

      if (this.uiState.dialog !== undefined && this.uiState.dialog.kind === 'Apply') {
        AppAlertDialog({
          title: Strings.get('theme_manage_apply_theme'),
          text: this.applyDialogMessage(),
          confirmText: '应用',
          dismissText: '取消',
          onConfirm: () => {
            const dialog = this.uiState.dialog;
            if (dialog !== undefined && dialog.theme !== undefined) {
              this.dispatch(themeManageIntentApplySavedTheme(dialog.theme));
            }
            this.dispatch(themeManageIntentDismissDialog());
          },
          onDismiss: () => {
            this.dispatch(themeManageIntentDismissDialog());
          }
        });
      }

      if (this.uiState.dialog !== undefined && this.uiState.dialog.kind === 'Delete') {
        AppAlertDialog({
          title: Strings.get('theme_manage_delete_theme'),
          text: this.deleteDialogMessage(),
          confirmText: '删除',
          dismissText: '取消',
          onConfirm: () => {
            const dialog = this.uiState.dialog;
            if (dialog !== undefined && dialog.theme !== undefined) {
              this.dispatch(themeManageIntentDeleteSavedTheme(dialog.theme));
            }
            this.dispatch(themeManageIntentDismissDialog());
          },
          onDismiss: () => {
            this.dispatch(themeManageIntentDismissDialog());
          }
        });
      }

      // 编辑：上游是 `EditThemeSheet`（可改名字 + 日/夜各 6 个颜色位）。本地只改名字，
      // 颜色位编辑走 `CustomThemePage`（见文件头注释）。
      if (this.uiState.dialog !== undefined && this.uiState.dialog.kind === 'Edit') {
        AppAlertDialog({
          title: Strings.get('theme_manage_edit_theme'),
          confirmText: '保存',
          dismissText: '取消',
          onConfirm: () => {
            const dialog = this.uiState.dialog;
            if (dialog !== undefined && dialog.theme !== undefined) {
              const name = this.renameDraft().trim();
              if (name.length > 0) {
                this.dispatch(themeManageIntentRenameTheme(name, dialog.theme));
              }
            }
            this.dispatch(themeManageIntentDismissDialog());
          },
          onDismiss: () => {
            this.dispatch(themeManageIntentDismissDialog());
          },
          content: () => {
            this.RenameInput();
          }
        });
      }
    }.width('100%').height('100%')
  }

  private applyDialogMessage(): string {
    const dialog = this.uiState.dialog;
    const name = dialog !== undefined && dialog.theme !== undefined ? dialog.theme.name : '';
    return `确定应用主题「${name}」？应用后需要重启才能完全生效。`;
  }

  private deleteDialogMessage(): string {
    const dialog = this.uiState.dialog;
    const name = dialog !== undefined && dialog.theme !== undefined ? dialog.theme.name : '';
    return `确定删除主题「${name}」？此操作不可恢复。`;
  }

  private renameDraft(): string {
    return this.uiState.renamingName;
  }

  @Builder
  private RenameInput() {
    TextInput({ text: this.uiState.renamingName, placeholder: Strings.get('theme_manage_name_hint') })
      .width('100%').height(44)
      .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
      .placeholderColor(this.themeColorTextTertiary)
      .backgroundColor(this.themeColorSurfaceElevated)
      .borderRadius(10)
      .onChange((value: string) => {
        this.dispatch(themeManageIntentUpdateRenameName(value));
      })
  }
}
