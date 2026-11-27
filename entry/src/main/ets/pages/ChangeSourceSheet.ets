// 换源面板（P8）：候选源列表 + 迁移选项 + 换源执行。
// 挂 Index 根的条件覆盖组件（不用 bindSheet：BookInfoPage 已占用同组件的 sheet 槽），
// 搜索与校验在面板内完成，确认后把候选交给 Index 落库（Index 持有书架与进度写入能力）。
//
// 迁移选项：上游 `ui/widget/components/changeSource/ChangeSourceSheet.kt:575-583` 是右上角齿轮
// （`MediumTonalButton(icon = Icons.Outlined.Settings, contentDescription = R.string.setting)`）
// 打开公共的 `ChangeSourceMigrationOptionsSheet(title = "换源选项")`，确认后
// `viewModel.setMigrationOptions(options)` 记住、下次打开用它做 `initialOptions`。
// 本地原来把两个开关直接摊在候选列表下面，字段只有两项且与上游八项口径不符 —— 改为同一个公共组件。
import { Book } from '../model/Book';
import {
  ChangeSourceCoordinator, ChangeSourceCandidate, ChangeSourceMigrationOptions, defaultMigrationOptions
} from '../bookSource/ChangeSourceCoordinator';
import { BookSourceRepository } from '../data/BookSourceRepository';
import { ChangeSourceMigrationOptionsSheet } from '../components/booksource/ChangeSourceMigrationOptionsSheet';
import { AppGlyph } from '../components/AppGlyph';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import {
  ChangeSourceSettings, ChangeSourceSettingsRepository, copyChangeSourceSettings
} from '../data/ChangeSourceSettingsRepository';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM } from '../components/typography/TypographyTokens';

@Component
export struct ChangeSourceSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  book: Book | null = null;
  onClose: () => void = () => {};
  /** 确认换源：Index 负责迁移进度、替换书与目录、清缓存。 */
  onConfirm: (candidate: ChangeSourceCandidate, options: ChangeSourceMigrationOptions) => Promise<void> =
    async (_c: ChangeSourceCandidate, _o: ChangeSourceMigrationOptions): Promise<void> => {};

  @State candidates: ChangeSourceCandidate[] = [];
  @State selectedUrl: string = '';
  @State searching: boolean = true;
  @State options: ChangeSourceMigrationOptions = defaultMigrationOptions();
  @State resultMessage: string = '';
  /** 迁移选项面板显隐（上游 `showMigrationOptions`，`:128`）。 */
  @State showMigrationOptions: boolean = false;
  /**
   * 换源设置的当前快照，对齐上游 `ChangeSourceSheet.kt:259-300` 右上 MoreVert 菜单里的
   * 四个开关。初值取仓储缓存（默认全 false），`aboutToAppear` 里再按偏好库刷新一次。
   */
  @State settings: ChangeSourceSettings = copyChangeSourceSettings({
    searchScope: '', checkAuthor: false, loadInfo: false, loadToc: false, loadWordCount: false
  });
  /** MoreVert 菜单显隐（上游 `showOptionsMenu`）。 */
  @State showOptionsMenu: boolean = false;
  /** 打开书源管理页（上游菜单最后一项「书源管理」→ `MainActivity.createBookSourceManageIntent`）。 */
  onOpenSourceManage: () => void = () => {};

  aboutToAppear(): void {
    this.loadSettings();
    this.runSearch();
  }

  /** 先把换源设置读进面板，再据此跑候选搜索（顺序影响 checkAuthor 是否生效）。 */
  private async loadSettings(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await ChangeSourceSettingsRepository.load(context);
    this.settings = copyChangeSourceSettings(ChangeSourceSettingsRepository.current());
  }

  /**
   * 改一个开关后重新搜索，对齐上游 `ChangeBookSourceComposeViewModel.kt:411-435`：
   * 四个 setter 各自 `if (settings.value.xxx == enabled) return` 早退，改完再 `refresh()`。
   * 这里用「值没变就早退」保持同样语义。
   */
  private async toggleSetting(key: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    // 菜单项是「点一下取反」（上游 `onClick = { viewModel.onCheckAuthorChange(!checkAuthor) }`），
    // 与 setter 内部「传入值与当前相同就早退」是两回事，这里取反后必变，不需要早退判断。
    const next = copyChangeSourceSettings(this.settings);
    if (key === 'checkAuthor') {
      next.checkAuthor = !next.checkAuthor;
    } else if (key === 'loadInfo') {
      next.loadInfo = !next.loadInfo;
    } else if (key === 'loadToc') {
      next.loadToc = !next.loadToc;
    } else if (key === 'loadWordCount') {
      next.loadWordCount = !next.loadWordCount;
    } else {
      return;
    }
    this.settings = await ChangeSourceSettingsRepository.update(
      context, (_current: ChangeSourceSettings) => next
    );
    // 上游 `:411-435` 四个 setter 改完都重新搜一遍，本地同样重跑候选搜索。
    this.runSearch();
  }

  /** 菜单项：四项开关（已开为 selected）+ 分隔线 + 「书源管理」。 */
  private optionsMenuItems(): UiMenuItem[] {
    return [
      { key: 'checkAuthor', title: '校验作者', selected: this.settings.checkAuthor },
      { key: 'loadInfo', title: '加载详情', selected: this.settings.loadInfo },
      { key: 'loadToc', title: '加载目录', selected: this.settings.loadToc },
      { key: 'loadWordCount', title: '显示更多信息', selected: this.settings.loadWordCount },
      { key: 'divider', title: '', divider: true },
      { key: 'manage', title: '书源管理' }
    ];
  }

  /** 菜单回调：开关项切换并重搜，分隔线忽略，管理项打开书源管理页。 */
  private onOptionsSelect(key: string): void {
    this.showOptionsMenu = false;
    if (key === 'divider') { return; }
    if (key === 'manage') { this.onOpenSourceManage(); return; }
    this.toggleSetting(key);
  }

  /** MoreVert 菜单面板，挂右上按钮的 bindPopup。 */
  @Builder
  OptionsMenuPopup() {
    UiMenuPanel({
      items: this.optionsMenuItems(),
      panelWidth: 200,
      onSelect: (key: string) => this.onOptionsSelect(key)
    })
  }

  private async runSearch(): Promise<void> {
    if (this.book === null) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.searching = true;
    this.candidates = [];
    this.resultMessage = '';
    await BookSourceRepository.load(context);
    // 上游 `ChangeSourceSearchUseCase.search(name, author, scope, oldBook, fromReadBookActivity)`：
    // 换源面板从书架进来，不是从阅读页，`fromReadBookActivity` 传 false（取字数时选最后一章）。
    const list = await ChangeSourceCoordinator.searchCandidates(
      this.book.title, this.book.author, this.book.origin ?? '', this.settings, this.book, false
    );
    this.candidates = list;
    // 默认选第一个校验通过的候选。
    const first = list.find((c: ChangeSourceCandidate) => c.verified);
    if (first !== undefined) { this.selectedUrl = first.sourceUrl; }
    this.searching = false;
    if (list.length === 0) { this.resultMessage = '没有可用的候选源'; }
  }

  private selectedCandidate(): ChangeSourceCandidate | undefined {
    return this.candidates.find((c: ChangeSourceCandidate) => c.sourceUrl === this.selectedUrl);
  }

  private async confirm(): Promise<void> {
    const picked = this.selectedCandidate();
    if (picked === undefined || !picked.verified) {
      this.resultMessage = '请选择一个校验通过的候选源';
      return;
    }
    this.resultMessage = '正在换源…';
    await this.onConfirm(picked, this.options);
    this.onClose();
  }

  @Builder
  CandidateView(item: ChangeSourceCandidate) {
    Row() {
      Column() {
        Text(item.sourceName).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).maxLines(1)
        Text(item.verified
          ? `${item.chapterCount} 章 · 校验通过`
          : (item.message.length > 0 ? item.message : '校验失败'))
          .fontSize(BODY_SMALL).fontColor(item.verified ? this.themeColorAccent : this.themeColorTextTertiary)
          .margin({ top: 4 }).maxLines(2)
        if (item.book !== null) {
          Text(item.book.name + (item.book.author.length > 0 ? ' · ' + item.book.author : ''))
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 }).maxLines(1)
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      if (item.sourceUrl === this.selectedUrl && item.verified) {
        Text('✓').fontSize(TITLE_LARGE).fontColor(this.themeColorAccent)
      }
    }.width('100%').padding(12)
      .backgroundColor(this.itemBackground(item))
      .borderRadius(12).margin({ bottom: 8 })
      .onClick(() => {
        if (item.verified) { this.selectedUrl = item.sourceUrl; }
      })
  }

  private itemBackground(item: ChangeSourceCandidate): string {
    if (item.sourceUrl === this.selectedUrl && item.verified) { return this.themeColorAccent; }
    return this.themePureBlack ? '#1E1F26' : this.themeColorSurfaceElevated;
  }

  /**
   * 迁移选项面板。
   *
   * 对齐上游 `ChangeSourceSheet.kt:575-583`：
   * `ChangeSourceMigrationOptionsSheet(show = showMigrationOptions, title = "换源选项",
   *   initialOptions = settings.migrationOptions(), onDismissRequest = { showMigrationOptions = false },
   *   onConfirm = { options -> viewModel.setMigrationOptions(options); showMigrationOptions = false })`。
   */
  @Builder
  MigrationOptionsPanel() {
    ChangeSourceMigrationOptionsSheet({
      title: '换源选项',
      subtitle: '',
      showDeleteDownloaded: true,
      initialOptions: this.options,
      onDismissRequest: () => { this.showMigrationOptions = false; },
      onConfirm: (options: ChangeSourceMigrationOptions) => {
        this.options = options;
        this.showMigrationOptions = false;
      }
    })
  }

  build() {
    Stack() {
      // 上半透明遮罩，点空白处关闭。
      Column()
        .width('100%').height('100%')
        .backgroundColor(this.themePureBlack ? '#99000000' : '#66000000')
        .onClick(() => this.onClose())

      Column() {
        Row() {
          Text('换源').fontSize(TITLE_LARGE).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          // 上游 `ChangeSourceSheet.kt:262-298`：右上两个按钮——MoreVert 下拉菜单（四项开关 + 书源管理）
          // 与齿轮（迁移选项），两者都是 `MediumTonalButton`，40vp 圆形热区。
          Row() {
            AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
          }
          .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
          .accessibilityText('更多')
          .onClick(() => { this.showOptionsMenu = !this.showOptionsMenu; })
          .bindPopup(this.showOptionsMenu, {
            builder: this.OptionsMenuPopup,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: 200,
            onStateChange: (event: PopupStateChangeParam) => {
              this.showOptionsMenu = event.isVisible;
            }
          })
          Row() {
            AppGlyph({ name: 'settings', glyphSize: 20, tint: this.themeColorTextSecondary })
          }
          .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
          .margin({ left: 4 })
          .accessibilityText('设置')
          .onClick(() => { this.showMigrationOptions = true; })
          Text('✕').fontSize(TITLE_LARGE).fontColor(this.themeColorTextTertiary)
            .margin({ left: 4 })
            .onClick(() => this.onClose())
        }.width('100%').padding({ bottom: 12 })

        if (this.searching) {
          Row() {
            Text('正在搜索候选源并校验目录…').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          }.width('100%').justifyContent(FlexAlign.Center).padding(24)
        } else if (this.candidates.length > 0) {
          Scroll() {
            Column() {
              ForEach(this.candidates, (item: ChangeSourceCandidate) => {
                this.CandidateView(item)
              }, (item: ChangeSourceCandidate) => item.sourceUrl)
            }.width('100%')
          }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
        } else {
          Row() {
            Text(this.resultMessage.length > 0 ? this.resultMessage : '没有候选源')
              .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          }.width('100%').justifyContent(FlexAlign.Center).padding(24)
        }

        if (this.resultMessage.length > 0 && !this.searching) {
          Text(this.resultMessage).fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
            .margin({ bottom: 6 })
        }

        Row() {
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
            .padding({ left: 24, right: 24, top: 12, bottom: 12 })
            .onClick(() => this.onClose())
          Text('确认换源').fontSize(LABEL_LARGE).fontColor('#FFFFFF')
            .backgroundColor(this.themeColorAccent).borderRadius(10)
            .padding({ left: 24, right: 24, top: 12, bottom: 12 })
            .onClick(() => this.confirm())
        }.width('100%').justifyContent(FlexAlign.SpaceEvenly).margin({ top: 8 })
      }
      .width('100%')
      .height('72%')
      .align(Alignment.Bottom)
      .backgroundColor(this.themePureBlack ? '#121216' : '#F2F3F6')
      .borderRadius({ topLeft: 20, topRight: 20 })
      .padding({ left: 20, right: 20, top: 20, bottom: 24 })
      .onClick((_e: ClickEvent) => { /* 阻止冒泡到遮罩 */ })
      .bindSheet(this.showMigrationOptions, this.MigrationOptionsPanel(), {
        backgroundColor: this.themeColorSurfaceElevated,
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        onDisappear: () => { this.showMigrationOptions = false; }
      })
    }.width('100%').height('100%')
  }
}
