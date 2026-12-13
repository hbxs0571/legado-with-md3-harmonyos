/**
 * 封面相册管理页，逐项对齐上游 `ui/config/coverConfig/CoverAlbumManageScreen.kt`（449 行）。
 *
 * 页面只做「画」和「转发」：状态与全部动作在
 * `viewmodel/CoverAlbumManageViewModel.ets`（对齐上游 `CoverAlbumManageViewModel.kt`，169 行）。
 *
 * 上游形态是 `CoverAlbumManageRouteScreen`（持有 picker 与 effect 收集）+ `CoverAlbumManageScreen`
 * （纯 UI），本地合成一个 struct：
 * - 顶栏 `GlassMediumFlexibleTopAppBar(title = cover_albums, navigationIcon = 返回,
 *   actions = TopBarActionButton(Add, cover_album_create))` → 本地 `AppTopBar` + `TopBarButton`；
 * - 空态 `Box(Center){ Column(spacedBy 12){ AppIcon(Collections, 48dp, onSurfaceVariant) +
 *   AppText(cover_album_empty, onSurfaceVariant) } }`；
 * - 列表 `LazyColumn(adaptiveContentPadding(top + 8, bottom 120), spacedBy 12)`；
 * - 编辑器 `AppModalBottomSheet(title = album.name, endAction = MediumTonalButton(Add))`；
 * - 三个对话框：Create / Rename 共用一个名字输入框，Delete 是确认框。
 *
 * 本地四处平台/组件差异（各自位置另有注释）：
 * 1. 上游 `Icons.Outlined.Collections` 在 `AppGlyph` 里没有对应字形，用 `'folder'` 近似
 *    （`AppCoverSettingsPage.ets` 既有口径）；
 * 2. 上游 `SmallPlainButton` 本地无组件，自绘 32×32 全圆 + 18dp 图标 + `onSurfaceVariant`
 *    （Plain 档容器色透明，不画底）；
 * 3. 上游 `MediumTonalButton` 本地无组件，自绘 40×40 全圆 + 24dp 图标 +
 *    `surfaceContainerLow` 底 + `onSurfaceVariant` 内容色；
 * 4. 上游 `AppTextField` 本地无等价物（标签在框内、最小高 56dp），名字输入框直用 ArkUI
 *    `TextInput`，这是全仓口径。
 *
 * 编辑器页签没有复用 `components/PlayerCardTabRow.ets`：那份把选中/未选底色写成
 * `'#E8DEF8'` / `'#F3F3F8'` 的字面量并按 `dark` 开关切换，而本页需要跟随主题令牌
 * （`secondaryContainer` / `surfaceContainerLow` / `onSecondaryContainer` / `onSurfaceVariant`，
 * 即上游 `CardTabRow.kt:105-118` 的四个键），所以按上游参数自绘。
 */
import { AppTopBar, TopBarBackButton, TopBarButton } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../components/UiTokens';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import {
  CoverAlbumEffect, CoverAlbumImageUi, CoverAlbumIntent, CoverAlbumItemUi,
  CoverAlbumManageUiState, coverAlbumIntentAddImagesClick, coverAlbumIntentConfirmDelete,
  coverAlbumIntentCreateClick, coverAlbumIntentDeleteClick, coverAlbumIntentDismissDialog,
  coverAlbumIntentDismissEditor, coverAlbumIntentEditClick, coverAlbumIntentImagesSelected,
  coverAlbumIntentRemoveImage, coverAlbumIntentRenameClick, coverAlbumIntentSaveName,
  emptyCoverAlbumManageUiState
} from '../domain/contract/CoverAlbumContract';
import { CoverAlbumManageUiStateModel, CoverAlbumManageViewModel } from '../viewmodel/CoverAlbumManageViewModel';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import picker from '@ohos.file.picker';

/** 列表底部留白（上游 `adaptiveContentPadding(bottom = 120.dp)`）。 */
const LIST_BOTTOM: number = 120;
/** 列表顶部（上游 `calculateTopPadding() + 8.dp`，本地顶栏之下取 16 与关系网页同口径）。 */
const LIST_TOP: number = 16;
/** 卡片内边距（上游 `CoverAlbumCard` 的 `padding(12.dp)`）。 */
const CARD_PADDING: number = 12;
/** 卡片圆角（上游 `GlassCard` 默认 `MiuixCardDefaults.CornerRadius` = 16dp）。 */
const CARD_RADIUS: number = 16;
/** 卡片缩略图（上游 `size(width 64.dp, height 88.dp)` + `clip(RoundedCornerShape(10.dp))`）。 */
const THUMB_WIDTH: number = 64;
const THUMB_HEIGHT: number = 88;
const THUMB_RADIUS: number = 10;
/** 缩略图占位图标（上游 `AppIcon(Collections, null)` 不传尺寸，走默认 24dp）。 */
const THUMB_GLYPH: number = 24;
/** 卡片右侧两个小按钮（上游 `SmallPlainButton`：32×32、图标 18dp）。 */
const SMALL_BUTTON_SIZE: number = 32;
const SMALL_BUTTON_GLYPH: number = 18;
/** 编辑器右上动作钮（上游 `MediumTonalButton` 图标态：40×40、图标 24dp）。 */
const SHEET_ACTION_SIZE: number = 40;
const SHEET_ACTION_GLYPH: number = 24;
/** 编辑器页签（上游 `CardTabRow`：`Row(spacedBy 8)`、每项圆角 12、内边距 h8/v8）。 */
const TAB_GAP: number = 8;
const TAB_RADIUS: number = 12;
const TAB_PADDING_H: number = 8;
const TAB_PADDING_V: number = 8;
/** 编辑器网格（上游 `GridCells.Fixed(3)`、`heightIn(max = 560.dp)`、两向 `spacedBy(8.dp)`）。 */
const GRID_COLUMNS: string = '1fr 1fr 1fr';
const GRID_GAP: number = 8;
const GRID_MAX_HEIGHT: number = 560;
/** 网格项宽高比（上游 `aspectRatio(5f / 7f)`）与圆角（`NormalCard(cornerRadius = 12.dp)`）。 */
const GRID_ITEM_RATIO: number = 5 / 7;
const GRID_ITEM_RADIUS: number = 12;
/** 网格项右上删除钮（上游 `size(28.dp)` + 图标 `size(16.dp)`，底 `surfaceContainer` 82%）。 */
const IMAGE_CLOSE_SIZE: number = 28;
const IMAGE_CLOSE_GLYPH: number = 16;
const IMAGE_CLOSE_ALPHA: number = 0.82;
/** 弹层标题左右留白（上游 `AppModalBottomSheet` 标题两侧各让出 56 给动作钮）。 */
const SHEET_TITLE_SIDE_PADDING: number = 56;
/** 名字输入框高度（本地 ArkUI `TextInput` 口径）。 */
const NAME_FIELD_HEIGHT: number = 48;

@Component
export struct CoverAlbumManagePage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#1D192B';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E8DEF8';
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorScrim') themeColorScrim: string = '#66000000';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 返回上一页（上游 `onBackClick`）。 */
  onBack: () => void = () => {};
  /** 弹提示（上游 effect `ShowMessage`）。 */
  onToast: (message: string) => void = (_message: string) => {};

  @State private uiState: CoverAlbumManageUiState = emptyCoverAlbumManageUiState();
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  /** 编辑器页签：0 日间、1 夜间（上游 `remember(album?.id) { mutableIntStateOf(0) }`）。 */
  @State private editorTab: number = 0;
  /** 名字输入框草稿（上游 `CoverAlbumNameDialog` 的 `remember(initialName, show)`）。 */
  @State private nameDraft: string = '';

  private scroller: Scroller = new Scroller();
  private model: CoverAlbumManageViewModel | undefined = undefined;
  /** 上一次进入编辑器时的相册 id，用来判断是否要重置页签（上游 `remember(album?.id)`）。 */
  private lastEditorAlbumId: string = '';
  /**
   * 上一次同步进输入框的对话框签名。
   *
   * 上游是 `remember(initialName, show) { mutableStateOf(initialName) }` —— 只在对话框打开或
   * 初始名变化时重置草稿。本地每次状态推送都会进 `syncNameDraft`，若只比
   * `nameDraft !== dialog.name`，用户输入会被下一次推送重置回初始名，所以按签名判重。
   */
  private lastDialogKey: string = '';

  aboutToAppear(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    const model: CoverAlbumManageViewModel = new CoverAlbumManageViewModel();
    model.bindStateSink((state: CoverAlbumManageUiState): void => {
      this.uiState = state;
      this.syncNameDraft(state);
    });
    model.bindEffectSink((effect: CoverAlbumEffect): void => {
      this.handleEffect(effect);
    });
    this.model = model;
    model.initialize(context, appContainer().coverAlbumUseCase);
  }

  aboutToDisappear(): void {
    const model = this.model;
    this.model = undefined;
    if (model !== undefined) {
      model.dispose();
    }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  /**
   * 上游 `LaunchedEffect(Unit) { effects.collectLatest { … } }`：
   * `SelectImages` → 记下目标相册与明暗后拉起系统选图；`ShowMessage` → toast。
   */
  private handleEffect(effect: CoverAlbumEffect): void {
    if (effect.kind === 'SelectImages') {
      this.pickImages(effect.albumId, effect.isDark);
      return;
    }
    if (effect.kind === 'ShowMessage' && effect.message.length > 0) {
      this.onToast(effect.message);
    }
  }

  /**
   * 上游 `rememberLauncherForActivityResult(GetMultipleContents())`：回调里
   * `albumId != null && uris.isNotEmpty()` 才发 `ImagesSelected`。
   */
  private pickImages(albumId: string, isDark: boolean): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp', '图片|.bmp'];
    // 上游 `GetMultipleContents()` 不设上限；本地 `CoverAlbumRepository.addImages` 历史上按
    // 9 张取，这里保持同一口径，避免一次导入过多把首帧卡住。
    options.maxSelectNumber = 9;
    new picker.DocumentViewPicker(context).select(options)
      .then((uris: string[]) => {
        if (albumId.length === 0 || uris.length === 0) {
          return;
        }
        this.dispatch(coverAlbumIntentImagesSelected(albumId, isDark, uris));
      })
      .catch((error: Error) => {
        console.error(`选择相册图片失败：${error.message}`);
      });
  }

  private dispatch(intent: CoverAlbumIntent): void {
    const model = this.model;
    if (model !== undefined) {
      model.onIntent(intent);
    }
  }

  /**
   * 上游 `remember(initialName, show)`：对话框一开就把初始名填进输入框。
   * 只在该「种类 + 相册 id + 初始名」组合变化时重置，避免用户输入被状态推送覆盖。
   */
  private syncNameDraft(state: CoverAlbumManageUiState): void {
    const dialog = state.dialog;
    if (dialog === undefined || dialog.kind === 'Delete') {
      this.lastDialogKey = '';
      return;
    }
    const key: string = `${dialog.kind}|${dialog.albumId}|${dialog.name}`;
    if (key === this.lastDialogKey) {
      return;
    }
    this.lastDialogKey = key;
    this.nameDraft = dialog.name;
  }

  /** 顶栏折叠进度（本地 `AppTopBar` 机制，上游由 `scrollBehavior` 内部处理）。 */
  private updateHeader(): void {
    const limit: number = 48;
    const offset: number = this.scroller.currentOffset().yOffset;
    const fraction: number = offset <= 0 ? 0 : (offset >= limit ? 1 : offset / limit);
    if (Math.abs(fraction - this.headerFraction) > 0.001) {
      this.headerFraction = fraction;
    }
    const shouldCollapse: boolean = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  /** 上游 `state.albums.firstOrNull { it.id == state.editingAlbumId }`。 */
  private editingAlbum(): CoverAlbumItemUi | undefined {
    const id = this.uiState.editingAlbumId;
    if (id === undefined) {
      return undefined;
    }
    return this.uiState.albums.find((item: CoverAlbumItemUi) => item.id === id);
  }

  /** 打开编辑器时重置页签，等价上游 `remember(album?.id) { mutableIntStateOf(0) }`。 */
  private syncEditorTab(): void {
    const album = this.editingAlbum();
    const id: string = album === undefined ? '' : album.id;
    if (id !== this.lastEditorAlbumId) {
      this.lastEditorAlbumId = id;
      this.editorTab = 0;
    }
  }

  /** 上游 `lightImages.firstOrNull()?.path ?: darkImages.firstOrNull()?.path`。 */
  private previewPath(album: CoverAlbumItemUi): string {
    if (album.lightImages.length > 0) {
      return album.lightImages[0].path;
    }
    if (album.darkImages.length > 0) {
      return album.darkImages[0].path;
    }
    return '';
  }

  /** 上游 `stringResource(R.string.cover_album_day_night_count, light, dark)`。 */
  private dayNightCount(album: CoverAlbumItemUi): string {
    return Strings.format('cover_album_day_night_count',
      [album.lightImages.length, album.darkImages.length]);
  }

  /** 编辑器当前页签那一套图（上游 `if (isDark) album?.darkImages.orEmpty() else …`）。 */
  private editorImages(album: CoverAlbumItemUi): CoverAlbumImageUi[] {
    return this.editorTab === 1 ? album.darkImages : album.lightImages;
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  /** 上游 `actions = TopBarActionButton(CreateClick, Icons.Default.Add, cover_album_create)`。 */
  @Builder
  topActions() {
    TopBarButton({
      icon: 'add',
      showDivider: false,
      accessibilityLabel: Strings.get('cover_album_create'),
      onSelect: () => this.dispatch(coverAlbumIntentCreateClick())
    })
  }

  /**
   * 上游 `SmallPlainButton`：`SeriesButton(size = smallContainerSize() = 32dp,
   * enforceMinimumInteractiveSize = false, shape = SmallButtonShape = RoundedCornerShape(50),
   * contentColor = onSurfaceVariant){ SeriesButtonContent(iconSize = smallIconSize = 18.dp) }`。
   * Plain 档容器色透明，所以这里不画底。
   */
  @Builder
  smallPlainButton(icon: AppGlyphName, label: string, action: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: icon, glyphSize: SMALL_BUTTON_GLYPH, tint: this.themeColorOnSurfaceVariant })
    }
    .width(SMALL_BUTTON_SIZE)
    .height(SMALL_BUTTON_SIZE)
    .borderRadius(SMALL_BUTTON_SIZE / 2)
    .accessibilityText(label)
    .onClick(action)
  }

  /**
   * 上游 `MediumTonalButton`（图标态，`endAction`）：
   * `size = MediumSeriesIconButtonSize = 40×40`、`iconSize = MediumSeriesIconSize = 24dp`、
   * Tonal 容器色 `surfaceContainerLow`、内容色 `onSurfaceVariant`、shape 走
   * `IconButtonDefaults.extraSmallRoundShape`（= `CornerFull`，全圆）。
   */
  @Builder
  mediumTonalIconButton(icon: AppGlyphName, label: string, action: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: icon, glyphSize: SHEET_ACTION_GLYPH, tint: this.themeColorOnSurfaceVariant })
    }
    .width(SHEET_ACTION_SIZE)
    .height(SHEET_ACTION_SIZE)
    .borderRadius(SHEET_ACTION_SIZE / 2)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .accessibilityText(label)
    .onClick(action)
  }

  /**
   * 上游 `CoverAlbumCard`：`GlassCard(onClick, fillMaxWidth)`（默认 `containerColor =
   * surfaceContainer`、圆角 16）内 `Row(fillMaxWidth, padding 12, spacedBy 12, CenterVertically)`：
   * 64×88 圆角 10 缩略图 + 名称 / 日夜计数 / 「当前使用」三行 + 右侧改名与删除两个小按钮。
   */
  @Builder
  albumCard(album: CoverAlbumItemUi) {
    Row({ space: SPACE_12 }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.previewPath(album).length > 0) {
          Image(this.previewPath(album))
            .width('100%').height('100%').objectFit(ImageFit.Cover)
        } else {
          // 上游 `AppIcon(Icons.Outlined.Collections, null, tint = onSurfaceVariant)`。
          AppGlyph({ name: 'folder', glyphSize: THUMB_GLYPH, tint: this.themeColorOnSurfaceVariant })
        }
      }
      .width(THUMB_WIDTH)
      .height(THUMB_HEIGHT)
      .borderRadius(THUMB_RADIUS)
      .clip(true)

      Column({ space: SPACE_4 }) {
        // 上游 `AppText(album.name, style = titleSmall, maxLines = 1)`。
        Text(album.name)
          .fontSize(TITLE_SMALL).fontColor(this.themeColorOnSurface)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').textAlign(TextAlign.Start)
        // 上游 `AppText(day_night_count, style = bodySmall, color = onSurfaceVariant)`。
        Text(this.dayNightCount(album))
          .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').textAlign(TextAlign.Start)
        if (this.uiState.selectedAlbumId === album.id) {
          // 上游 `AppText(cover_album_selected, style = labelSmall, color = primary)`。
          Text(Strings.get('cover_album_selected'))
            .fontSize(LABEL_SMALL).fontColor(this.themeColorPrimary)
            .maxLines(1).width('100%').textAlign(TextAlign.Start)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      // 上游 `Column{ SmallPlainButton(Edit); SmallPlainButton(Delete) }`，两个按钮纵向紧贴。
      Column() {
        this.smallPlainButton('pencil', Strings.get('cover_album_rename'),
          () => this.dispatch(coverAlbumIntentRenameClick(album.id)))
        this.smallPlainButton('delete', Strings.get('cover_album_delete'),
          () => this.dispatch(coverAlbumIntentDeleteClick(album.id)))
      }
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainer)
    .alignItems(VerticalAlign.Center)
    .onClick(() => this.dispatch(coverAlbumIntentEditClick(album.id)))
  }

  /**
   * 空态：上游 `AppIcon(Collections, size 48.dp, tint = onSurfaceVariant)` +
   * `AppText(cover_album_empty, color = onSurfaceVariant)`（不传 style，走 `bodyMedium`）。
   */
  @Builder
  emptyState() {
    Column({ space: SPACE_12 }) {
      AppGlyph({ name: 'folder', glyphSize: 48, tint: this.themeColorOnSurfaceVariant })
      Text(Strings.get('cover_album_empty'))
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 上游 `CardTabRow(tabTitles = [day, night], selectedTabIndex, onTabSelected)`：
   * 每项一张 `NormalCard(cornerRadius = 12.dp)`，选中 `secondaryContainer` + `onSecondaryContainer`、
   * 未选 `surfaceContainerLow` + `onSurfaceVariant`，文字 `labelMediumEmphasized`，选中加粗。
   */
  @Builder
  editorTabs() {
    Row({ space: TAB_GAP }) {
      ForEach([Strings.get('day'), Strings.get('night')], (title: string, index: number) => {
        Text(title)
          .fontSize(LABEL_MEDIUM)
          .fontWeight(index === this.editorTab ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(index === this.editorTab
            ? this.themeColorOnSecondaryContainer : this.themeColorOnSurfaceVariant)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
          .layoutWeight(1)
          .padding({
            left: TAB_PADDING_H, right: TAB_PADDING_H, top: TAB_PADDING_V, bottom: TAB_PADDING_V
          })
          .backgroundColor(index === this.editorTab
            ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainerLow)
          .borderRadius(TAB_RADIUS)
          .onClick(() => { this.editorTab = index; })
      }, (title: string, index: number) => `${index}_${title}`)
    }
    .width('100%')
  }

  /** 网格里的一张图 + 右上删除钮（上游 `NormalCard(5:7, 12) + AppIconButton(28dp)`）。 */
  @Builder
  editorImageCell(album: CoverAlbumItemUi, image: CoverAlbumImageUi) {
    Stack({ alignContent: Alignment.TopEnd }) {
      Image(image.path)
        .width('100%')
        .aspectRatio(GRID_ITEM_RATIO)
        .objectFit(ImageFit.Cover)
        .borderRadius(GRID_ITEM_RADIUS)
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'profileClose', glyphSize: IMAGE_CLOSE_GLYPH, tint: this.themeColorOnSurface })
      }
      .width(IMAGE_CLOSE_SIZE)
      .height(IMAGE_CLOSE_SIZE)
      .borderRadius(IMAGE_CLOSE_SIZE / 2)
      .backgroundColor(this.themeColorSurfaceContainer)
      .opacity(IMAGE_CLOSE_ALPHA)
      .margin({ top: SPACE_4, right: SPACE_4 })
      .accessibilityText(Strings.get('delete'))
      .onClick(() => {
        this.dispatch(coverAlbumIntentRemoveImage(album.id, this.editorTab === 1, image.id));
      })
    }
    .width('100%')
  }

  /**
   * 上游 `CoverAlbumEditorSheet`：`AppModalBottomSheet(show = album != null, title = album?.name,
   * endAction = MediumTonalButton(Add, cover_album_add_images))`，内容是
   * `CardTabRow(日间/夜间)` + 三列网格。
   */
  @Builder
  editorSheetContent(album: CoverAlbumItemUi) {
    Column() {
      // 弹层标题行：标题居中，左右各让出 56 给两侧动作钮，右侧放「添加图片」。
      Stack({ alignContent: Alignment.Center }) {
        Text(album.name)
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding({ left: SHEET_TITLE_SIDE_PADDING, right: SHEET_TITLE_SIDE_PADDING })
        Row() {
          this.mediumTonalIconButton('add', Strings.get('cover_album_add_images'), () => {
            this.dispatch(coverAlbumIntentAddImagesClick(album.id, this.editorTab === 1));
          })
        }
        .position({ x: '100%', y: 0 })
        .markAnchor({ x: SHEET_ACTION_SIZE, y: 0 })
      }
      .width('100%')
      .height(SHEET_ACTION_SIZE)
      .margin({ bottom: SPACE_16 })

      this.editorTabs()

      Grid() {
        ForEach(this.editorImages(album), (image: CoverAlbumImageUi) => {
          GridItem() { this.editorImageCell(album, image) }
        }, (image: CoverAlbumImageUi) => image.id)
      }
      .columnsTemplate(GRID_COLUMNS)
      .columnsGap(GRID_GAP)
      .rowsGap(GRID_GAP)
      .width('100%')
      .constraintSize({ maxHeight: GRID_MAX_HEIGHT })
      .padding({ top: GRID_GAP, bottom: GRID_GAP })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: SPACE_16, right: SPACE_16, bottom: SPACE_16 })
  }

  /**
   * 上游 `CoverAlbumNameDialog`：`AppAlertDialog(title, confirmText = ok,
   * onConfirm = { if (name.isNotBlank()) onSave(name) }, dismissText = cancel,
   * content = AppTextField(placeholder = cover_album_name, singleLine = true))`。
   */
  @Builder
  nameDialogContent() {
    TextInput({ text: this.nameDraft, placeholder: Strings.get('cover_album_name') })
      .height(NAME_FIELD_HEIGHT)
      .width('100%')
      .fontSize(BODY_MEDIUM)
      .fontColor(this.themeColorOnSurface)
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .borderRadius(8)
      .onChange((value: string) => { this.nameDraft = value; })
  }

  build() {
    Stack() {
      Column() {
        AppTopBar({
          title: Strings.get('cover_albums'),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        if (this.uiState.albums.length === 0) {
          Column() { this.emptyState() }.width('100%').layoutWeight(1)
        } else {
          List({ space: SPACE_12, scroller: this.scroller }) {
            ForEach(this.uiState.albums, (album: CoverAlbumItemUi) => {
              ListItem() { this.albumCard(album) }
            }, (album: CoverAlbumItemUi) => album.id)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: SPACE_16, right: SPACE_16, top: LIST_TOP })
          .contentEndOffset(LIST_BOTTOM)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => this.updateHeader())
        }
      }
      .width('100%')
      .height('100%')

      // ── 对话框：上游 `CoverAlbumDialogs(state.dialog, onIntent)` 的三支 ──
      if (this.uiState.dialog !== undefined && this.uiState.dialog.kind === 'Delete') {
        Column() {
          AppAlertDialog({
            title: Strings.get('cover_album_delete'),
            text: Strings.format('cover_album_delete_confirmation',
              [this.uiState.dialog.name]),
            confirmText: Strings.get('delete'),
            dismissText: Strings.get('cancel'),
            onConfirm: () => this.dispatch(coverAlbumIntentConfirmDelete()),
            onDismiss: () => this.dispatch(coverAlbumIntentDismissDialog())
          })
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorScrim)
      } else if (this.uiState.dialog !== undefined) {
        Column() {
          AppAlertDialog({
            title: this.uiState.dialog.kind === 'Rename'
              ? Strings.get('cover_album_rename') : Strings.get('cover_album_create'),
            text: '',
            confirmText: Strings.get('ok'),
            dismissText: Strings.get('cancel'),
            onConfirm: () => {
              // 上游 `onConfirm = { if (name.isNotBlank()) onSave(name) }`：空名只拦在对话框，
              // 容器 `saveName` 另有 trim 后为空的 return（两处都保留）。
              if (this.nameDraft.trim().length > 0) {
                this.dispatch(coverAlbumIntentSaveName(this.nameDraft));
              }
            },
            onDismiss: () => this.dispatch(coverAlbumIntentDismissDialog())
          }) {
            this.nameDialogContent()
          }
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorScrim)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    .bindSheet(this.editingAlbum() !== undefined, this.editorSheetContent(this.editorAlbumOrEmpty()), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onAppear: () => { this.syncEditorTab(); },
      onDisappear: () => { this.dispatch(coverAlbumIntentDismissEditor()); }
    })
  }

  /**
   * `bindSheet` 的 `@BuilderParam` 无法判空（与 `AppTopBar` 的 `bottomContent` 同一处境），
   * 所以给它一个空相册占位；`isShow` 已由 `editingAlbum() !== undefined` 守住，
   * 占位内容不会真的显示出来。
   */
  private editorAlbumOrEmpty(): CoverAlbumItemUi {
    const album = this.editingAlbum();
    if (album !== undefined) {
      return album;
    }
    return { id: '', name: '', lightImages: [], darkImages: [] };
  }
}
