/**
 * 人物详情页，对齐上游 `ui/book/knowledge/BookCharacterDetailScreen.kt`（572 行）
 * 与 `BookCharacterDetailViewModel.kt`（298 行）。
 *
 * 页面本身只做「画」和「转发」：状态与全部动作在
 * `viewmodel/BookCharacterDetailViewModel.ets`（对齐上游同名 ViewModel）。
 *
 * 结构（上游 `AppScaffold`）：
 * - 顶栏 `character_detail`，`actions = { if (characterId != null) 删除; 保存 }`；
 * - 内容 `Column(padding h16/v12, spacedBy 12)`：
 *   `CharacterHeader`（72dp 圆头像，点开头像选来源；右侧信息区点开档案框）
 *   → `KnowledgeFlowTagEditor(character_tags, showCloseIcon = true)`
 *   → `KnowledgeEditFieldCard(character_personality, multiline)`
 *   → `KnowledgeEditFieldCard(character_summary, multiline)`
 *   → `CharacterReadonlySection(character_events)` 逐个 `InfoCard`
 *   → `CharacterReadonlySection(character_relations)` 逐个 `InfoCard`。
 *
 * 页面级状态只剩「视图自身」的量（顶栏折叠进度、四个对话框的开关、裁剪手势的中间量），
 * 其余全部来自容器。
 *
 * 上游三处「本地无对应能力」的地方，按任务书红线不画假控件：
 * 1. `voicePool` 的候选来自 `VoicePoolStore.enabledPoolNames()`，本地朗读音色池未迁移
 *    （`pages/AppReadAloudSettingsPage.ets:43` 自述「音色池管理页尚未迁移」），
 *    因此 `poolNames` 恒为空、下拉只显示「未分配」，字段本身照存不误；
 * 2. `SetAvatarUri` 在上游是「选完立即 save()」，容器已按同一口径实现；
 * 3. 头像来源面板与裁剪对话框在上游挂在导航层（`MainNavGraph.kt:1513-1554`）而非页面内，
 *    本地页面自持这两块；`CharacterAvatarStore.saveFromUrl` 对应上游
 *    `decodeCharacterAvatarBitmap` 的 http 分支，只在「编辑当前头像」重进裁剪时用到。
 *
 * 两处相对旧页面自持实现的修正：
 * - 头像链接**不进裁剪**：上游 `onUrl` 只有「关面板 + 发 SetAvatarUri」两句
 *   （`MainNavGraph.kt:1520-1525`），链接由 `AsyncImage` 直接加载；旧页面把 URL 拖进裁剪是错的；
 * - 新建档案时头像不再用 `'未命名'` 兜底：上游 `SetAvatarUri` 直接调 `save()`，name 为空
 *   会走 `character_name_empty` 报错分支。旧页面的兜底会让空名字悄悄落库。
 */
import { picker } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppGlyph, AppGlyphName } from '../../components/AppGlyph';
import { AppAlertDialog } from '../../components/AppAlertDialog';
import { UiMenuPanel, UiMenuItem } from '../../components/UiMenu';
import { SPACE_12, SPACE_16, SPACE_24, SPACE_4, SPACE_8 } from '../../components/UiTokens';
import {
  BODY_LARGE, BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL_EMPHASIZED, TITLE_MEDIUM,
  TITLE_MEDIUM_EMPHASIZED
} from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_RADIUS, KnowledgeEditFieldCard, KnowledgeEmptyCard,
  KnowledgeFlowTagEditor, KnowledgeInfoCard
} from '../../components/knowledge/KnowledgeShared';
import {
  CharacterDetailEffect, CharacterDetailIntent, CharacterDetailUiState, CharacterEventUi,
  CharacterRelationUi, characterDetailIntentAddTag, characterDetailIntentDelete,
  characterDetailIntentRemoveTag, characterDetailIntentSave, characterDetailIntentSetAliasesText,
  characterDetailIntentSetAvatarUri, characterDetailIntentSetName,
  characterDetailIntentSetPersonality, characterDetailIntentSetRole,
  characterDetailIntentSetSummary, characterDetailIntentSetVoiceGender,
  characterDetailIntentSetVoicePool, emptyCharacterDetailUiState
} from '../../domain/contract/BookKnowledgeContract';
import { relationBodyText } from '../../data/model/KnowledgeContract';
import {
  BK_ROLE_FEMALE_LEAD, BK_ROLE_FEMALE_SUPPORTING, BK_ROLE_MALE_LEAD, BK_ROLE_MALE_SUPPORTING
} from '../../data/repository/BookKnowledgeRepository';
import { CharacterAvatarCrop, CharacterAvatarStore } from '../../data/repository/CharacterAvatarStore';
import { BookCharacterDetailViewModel } from '../../viewmodel/BookCharacterDetailViewModel';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/** 头像直径（上游 `Box(size = 72.dp)`）。 */
const HEADER_AVATAR_SIZE: number = 72;
/** 头像卡片圆角（上游 `GlassCard(cornerRadius = 64.dp)`）。 */
const HEADER_AVATAR_RADIUS: number = 64;
/** 档案框里的下拉菜单宽度（本地 `UiMenuPanel` 默认 260）。 */
const PROFILE_MENU_WIDTH: number = 260;
/** 裁剪对话框里圆形取景框的最大边长（上游 `height(280.dp)` 与 `minOf(maxWidth, 280.dp)`）。 */
const CROP_VIEWPORT_MAX: number = 280;
/** 缩放区间（上游 `coerceIn(1f, 3f)`）。 */
const CROP_ZOOM_MIN: number = 1;
const CROP_ZOOM_MAX: number = 3;

/** 角色下拉的可选项，顺序照上游 `BookCharacterProfile.ALL_ROLES`。文案走 `Strings.get`。 */
const ROLE_VALUES: string[] = [
  BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD, BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING
];
/** 对应 `role_male_lead` / `role_female_lead` / `role_male_supporting` / `role_female_supporting`。 */
const ROLE_STRING_KEYS: string[] = [
  'role_male_lead', 'role_female_lead', 'role_male_supporting', 'role_female_supporting'
];
/** 声音性别可选项，顺序照上游 `ALL_VOICE_GENDERS`（male / female / unknown）。 */
const VOICE_GENDER_VALUES: string[] = ['male', 'female', 'unknown'];

/** 头像来源面板的三项（上游 `CharacterAvatarSourceSheet` 的三行）。 */
const AVATAR_SOURCE_PICK: number = 0;
const AVATAR_SOURCE_URL: number = 1;
const AVATAR_SOURCE_EDIT: number = 2;
/**
 * 面板右上确认钮的命中区与图标尺寸。
 * 上游 `MediumTonalButton` 无文字时是 `MediumSeriesIconButtonSize = DpSize(40.dp, 40.dp)`，
 * 图标取 `IconButtonDefaults.mediumIconSize` = 24dp（`SeriesIconButton.kt:52-53`）。
 */
const SHEET_ACTION_SIZE: number = 40;
const SHEET_ACTION_GLYPH: number = 24;
/** 弹层标题左右各留的内边距（上游 `AppModalBottomSheet.kt:203` 的 `padding(horizontal = 56.dp)`）。 */
const SHEET_TITLE_SIDE_PADDING: number = 56;

@Component
export struct CharacterDetailPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#ECE6F0';
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E3E2E9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#FFFFFF';
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorScrim') themeColorScrim: string = '#66000000';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 书籍标识。 */
  @Prop bookUrl: string = '';
  /** 人物 id；空串表示新建（上游 `characterId: String? = null`）。 */
  @Prop characterId: string = '';
  /** 返回上一页。 */
  onBack: () => void = () => {};
  /** 展示一条提示（上游 `CharacterDetailEffect.ShowToast`）。 */
  onToast: (message: string) => void = () => {};

  /** 容器推过来的唯一状态（上游 `CharacterDetailUiState` 17 字段）。 */
  @State private uiState: CharacterDetailUiState = emptyCharacterDetailUiState();
  /** 顶栏折叠进度。 */
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  // ── 档案对话框（上游 `showProfileDialog` + 五个 dialog* 本地态）──
  @State private showProfileDialog: boolean = false;
  @State private dialogName: string = '';
  @State private dialogAliases: string = '';
  @State private dialogRole: string = '';
  @State private dialogVoiceGender: string = 'unknown';
  @State private dialogPool: string = '';
  @State private roleMenuVisible: boolean = false;
  @State private voiceGenderMenuVisible: boolean = false;
  @State private poolMenuVisible: boolean = false;

  // ── 删除对话框（上游 `CharacterDeleteDialog` 两个 Checkbox）──
  @State private showDeleteDialog: boolean = false;
  @State private deleteRelations: boolean = false;
  @State private deleteEvents: boolean = false;

  // ── 头像来源面板（上游 `CharacterAvatarSourceSheet`）──
  @State private showAvatarSheet: boolean = false;
  @State private avatarSheetEditUrl: boolean = false;
  @State private avatarUrlInput: string = '';

  // ── 裁剪对话框（上游 `CharacterAvatarCropDialog`）──
  @State private cropSourceUri: string = '';
  @State private cropZoom: number = CROP_ZOOM_MIN;
  @State private cropOffsetX: number = 0;
  @State private cropOffsetY: number = 0;
  @State private cropViewportSize: number = 1;
  @State private cropImageWidth: number = 1;
  @State private cropImageHeight: number = 1;

  private scroller: Scroller = new Scroller();
  /** 头像解码失败标记（上游 `avatarLoadFailed`），失败后退回占位图标。 */
  @State private avatarLoadFailed: boolean = false;

  private model: BookCharacterDetailViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    const model: BookCharacterDetailViewModel = new BookCharacterDetailViewModel();
    model.bindStateSink((state: CharacterDetailUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: CharacterDetailEffect): void => {
      this.handleEffect(effect);
    });
    // 上游 `NavigateBack` 是 effect，页面收到就返回；容器也留了 finish 通道，
    // 这里挂同一动作，保证两条路都落到 onBack（幂等，重复调用无副作用）。
    model.bindFinishAction(() => this.onBack());
    this.model = model;
    const id: string | undefined = this.characterId.length > 0 ? this.characterId : undefined;
    model.initialize(context, this.bookUrl, id, appContainer().bookKnowledgeGateway);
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

  /** 上游 `LaunchedEffect(effects)` 的两支。 */
  private handleEffect(effect: CharacterDetailEffect): void {
    if (effect.kind === 'NavigateBack') {
      this.onBack();
      return;
    }
    if (effect.kind === 'ShowToast' && effect.message.length > 0) {
      this.onToast(effect.message);
    }
  }

  private dispatch(intent: CharacterDetailIntent): void {
    const model = this.model;
    if (model !== undefined) {
      model.onIntent(intent);
    }
  }

  /** 打开档案框：把当前 state 灌进五个本地态（上游 `remember(state.xxx)`）。 */
  private openProfileDialog(): void {
    const state: CharacterDetailUiState = this.uiState;
    this.dialogName = state.name;
    this.dialogAliases = state.aliasesText;
    this.dialogRole = state.role;
    this.dialogVoiceGender = state.voiceGender.length > 0 ? state.voiceGender : 'unknown';
    this.dialogPool = state.voicePool;
    this.showProfileDialog = true;
  }

  /** 档案框确认：一次性提交五个字段（上游 `onConfirm` 连发五条 intent）。 */
  private confirmProfileDialog(): void {
    this.dispatch(characterDetailIntentSetName(this.dialogName));
    this.dispatch(characterDetailIntentSetAliasesText(this.dialogAliases));
    this.dispatch(characterDetailIntentSetRole(this.dialogRole));
    this.dispatch(characterDetailIntentSetVoiceGender(this.dialogVoiceGender));
    this.dispatch(characterDetailIntentSetVoicePool(this.dialogPool));
    this.showProfileDialog = false;
  }

  // ── 头像：来源面板 → 选图 / 填链接 / 重裁 ──

  /** 上游 `onPickLocal`：系统选图器挑一张，再进裁剪。 */
  private pickAvatarLocal(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    this.showAvatarSheet = false;
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp', '图片|.bmp'];
    options.maxSelectNumber = 1;
    new picker.DocumentViewPicker(context).select(options)
      .then((uris: string[]) => {
        if (uris.length === 0) {
          return;
        }
        this.openCrop(uris[0]);
      })
      .catch(() => {
        // 上游 `onPickLocal` 失败走 `toastOnUi(it.localizedMessage ?: save_failed)`。
        this.onToast(Strings.get('save_failed', '保存失败'));
      });
  }

  /**
   * 上游 `onUrl(url)`（`MainNavGraph.kt:1520-1525`）：链接**不进裁剪**，直接发 `SetAvatarUri`。
   *
   * 上游原文只有两句：`showAvatarSource = false` 与 `viewModel.onIntent(SetAvatarUri(url))`；
   * 触发条件是 `if (url.isNotBlank()) onUrl(url.trim())` —— **空串时不关面板**。
   * 链接头像由 `AsyncImage` 直接加载，容器随后按「选完立即 save()」的口径落库。
   */
  private applyAvatarUrl(): void {
    const url: string = this.avatarUrlInput.trim();
    if (url.length === 0) {
      return;
    }
    this.showAvatarSheet = false;
    this.avatarLoadFailed = false;
    this.dispatch(characterDetailIntentSetAvatarUri(url));
  }

  /** 上游 `onEditAvatar`：拿已存下的那一份重新进裁剪。 */
  private editAvatar(): void {
    const uri: string = this.uiState.avatarUri;
    this.showAvatarSheet = false;
    if (uri.length === 0) {
      return;
    }
    this.openCrop(uri);
  }

  private openCrop(sourceUri: string): void {
    this.cropSourceUri = sourceUri;
    this.cropZoom = CROP_ZOOM_MIN;
    this.cropOffsetX = 0;
    this.cropOffsetY = 0;
    this.cropViewportSize = 1;
    this.cropImageWidth = 1;
    this.cropImageHeight = 1;
    this.readCropImageSize(sourceUri);
  }

  /** 读原图尺寸（上游 `onSuccess` 读 `painter.intrinsicSize`）。 */
  private readCropImageSize(sourceUri: string): void {
    const source = image.createImageSource(sourceUri);
    if (source === undefined) {
      return;
    }
    source.getImageInfo()
      .then((info: image.ImageInfo) => {
        if (info.size.width > 0 && info.size.height > 0) {
          this.cropImageWidth = info.size.width;
          this.cropImageHeight = info.size.height;
        }
      })
      .catch(() => {})
      .finally(() => {
        source.release();
      });
  }

  /**
   * 裁剪确认：算 `sourceRect` 交给 `CharacterAvatarStore` 落盘，再发 `SetAvatarUri`。
   *
   * 旧头像在这里**当场删**，与上游一致（`MainNavGraph.kt:1544-1546`：
   * `onSuccess { avatarUri -> deleteCharacterAvatar(context, state.avatarUri); viewModel.onIntent(SetAvatarUri(avatarUri)) }`）。
   * 此时新文件已落盘，删旧的不会让界面上的图裂开；容器 `save()` 的 `avatarChanged` 分支还会再删一次
   * `currentProfile.avatarUri` —— 上游也是两处都删，第二次删的是已不存在的路径，`CharacterAvatarStore.delete`
   * 里 `accessSync` 判过，重复调用无副作用。
   */
  private confirmCrop(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    const crop: CharacterAvatarCrop = {
      zoom: this.cropZoom,
      offsetX: this.cropOffsetX,
      offsetY: this.cropOffsetY,
      viewportSize: this.cropViewportSize
    };
    const sourceUri: string = this.cropSourceUri;
    this.cropSourceUri = '';
    const previousUri: string = this.uiState.avatarUri;
    const isRemote: boolean = sourceUri.startsWith('http://') || sourceUri.startsWith('https://');
    const task: Promise<string> = isRemote
      ? CharacterAvatarStore.saveFromUrl(context, sourceUri, crop)
      : CharacterAvatarStore.save(context, sourceUri, crop);
    task
      .then((avatarUri: string) => {
        CharacterAvatarStore.delete(context, previousUri);
        this.avatarLoadFailed = false;
        this.dispatch(characterDetailIntentSetAvatarUri(avatarUri));
      })
      .catch((error: Error) => {
        // 上游 `onFailure { toastOnUi(it.localizedMessage ?: getString(save_failed)) }`。
        this.onToast(error.message.length > 0
          ? error.message : Strings.get('save_failed', '保存失败'));
      });
  }

  /** 缩放/拖动的夹取（上游 `detectTransformGestures` 里那三段 coerceIn）。 */
  private applyCropGesture(zoomDelta: number, panX: number, panY: number): void {
    const sizePx: number = this.cropViewportSize;
    if (sizePx <= 1) {
      return;
    }
    const newZoom: number = Math.min(CROP_ZOOM_MAX,
      Math.max(CROP_ZOOM_MIN, this.cropZoom * zoomDelta));
    const baseScale: number = Math.max(sizePx / this.cropImageWidth, sizePx / this.cropImageHeight);
    const maxOffsetX: number = Math.max(0, this.cropImageWidth * baseScale * newZoom - sizePx) / 2;
    const maxOffsetY: number = Math.max(0, this.cropImageHeight * baseScale * newZoom - sizePx) / 2;
    this.cropZoom = newZoom;
    this.cropOffsetX = Math.min(maxOffsetX, Math.max(-maxOffsetX, this.cropOffsetX + panX));
    this.cropOffsetY = Math.min(maxOffsetY, Math.max(-maxOffsetY, this.cropOffsetY + panY));
  }

  private roleLabel(role: string): string {
    const index: number = ROLE_VALUES.indexOf(role);
    return index >= 0 ? Strings.get(ROLE_STRING_KEYS[index]) : '';
  }

  /** 上游 `voiceGenderDisplayName`：male / female / 其余 → `voice_gender_*` 三条文案。 */
  private voiceGenderLabel(value: string): string {
    if (value === 'male') {
      return Strings.get('voice_gender_male');
    }
    if (value === 'female') {
      return Strings.get('voice_gender_female');
    }
    return Strings.get('voice_gender_unknown');
  }

  /** 上游 `characterId != null` 才画删除按钮。 */
  private hasCharacterId(): boolean {
    const id: string | undefined = this.uiState.characterId;
    return id !== undefined && id.length > 0;
  }

  /** 上游 `listOfNotNull(a, b).joinToString(sep)`：去掉空串再拼。 */
  private static joinNonBlank(sep: string, parts: string[]): string {
    const kept: string[] = parts.filter((part: string): boolean => part.trim().length > 0);
    return kept.join(sep);
  }

  private updateHeader(): void {
    const limit: number = 48;
    const offset: number = this.scroller.currentOffset().yOffset;
    const next: number = Math.min(1, Math.max(0, offset / limit));
    if (Math.abs(next - this.headerFraction) > 0.001) {
      this.headerFraction = next;
    }
    const shouldCollapse: boolean = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  /** 上游 `actions = { if (characterId != null) Delete; Save }`。 */
  @Builder
  topActions() {
    Row() {
      if (this.hasCharacterId()) {
        TopBarButton({
          icon: 'delete',
          showDivider: false,
          accessibilityLabel: Strings.get('delete'),
          onSelect: () => { this.showDeleteDialog = true; }
        })
      }
      TopBarButton({
        icon: 'profileSave',
        showDivider: false,
        accessibilityLabel: Strings.get('save'),
        onSelect: () => this.dispatch(characterDetailIntentSave())
      })
    }
  }

  /**
   * 上游 `CharacterHeader`：左侧 72dp 圆头像（点击选来源），右侧信息区（点击开档案框），
   * 信息区第一行是 name + role/voiceGender/voicePool 三个 TextCard，第二行是别名。
   */
  @Builder
  characterHeader() {
    Row({ space: SPACE_12 }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.uiState.avatarUri.length > 0 && !this.avatarLoadFailed) {
          Image(this.uiState.avatarUri).width(HEADER_AVATAR_SIZE).height(HEADER_AVATAR_SIZE)
            .borderRadius(HEADER_AVATAR_SIZE / 2).objectFit(ImageFit.Cover)
            .onError(() => { this.avatarLoadFailed = true; })
        } else {
          AppGlyph({ name: 'profile', glyphSize: 36, tint: this.themeColorOnSurfaceVariant })
        }
      }
      .width(HEADER_AVATAR_SIZE).height(HEADER_AVATAR_SIZE)
      .borderRadius(HEADER_AVATAR_RADIUS)
      // 上游 `GlassCard(cornerRadius = 64.dp, containerColor = surfaceContainerLow)`（`:443-447`）。
      .backgroundColor(this.themeColorSurfaceContainerLow)
      // 上游 `BookCharacterDetailScreen.kt:444-470` 的 `GlassCard(onClick = onPickAvatar)`
      // 内部 AsyncImage 与 AppIcon 都是 `contentDescription = null`，整块不读屏。
      .accessibilityLevel('no')
      .onClick(() => {
        this.avatarSheetEditUrl = false;
        this.avatarUrlInput = '';
        this.showAvatarSheet = true;
      })

      Column({ space: SPACE_4 }) {
        Row({ space: SPACE_8 }) {
          // 上游 `AnimatedTextLine(name.ifBlank { "—" }, titleMedium, modifier = weight(1f, fill = false))`：
          // `fill = false` 表示名字只占自己需要的宽度，三个 chip 紧跟其后；名字过长时才被压缩。
          Text(this.uiState.name.length > 0 ? this.uiState.name : '—')
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .flexShrink(1).textAlign(TextAlign.Start)
          if (this.roleLabel(this.uiState.role).length > 0) {
            this.headerChip(this.roleLabel(this.uiState.role))
          }
          if (this.uiState.voiceGender !== 'unknown') {
            this.headerChip(this.voiceGenderLabel(this.uiState.voiceGender))
          }
          if (this.uiState.voicePool.length > 0) {
            this.headerChip(this.uiState.voicePool)
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(this.uiState.aliasesText.length > 0 ? this.uiState.aliasesText : Strings.get('character_no_aliases'))
          .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').textAlign(TextAlign.Start)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      // 上游 `Column(weight 1f, clip RoundedCornerShape(12.dp), clickable, padding 12, spacedBy 4)`（`:473-479`）。
      .padding(12)
      .borderRadius(12)
      .onClick(() => this.openProfileDialog())
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /**
   * 上游 `TextCard(resolvedRole)` 等三处**不带任何参数**，即全走默认值
   * （`card/TextCard.kt:34-47`）：`cornerRadius = 8.dp`、`horizontalPadding = 8.dp`、
   * `verticalPadding = 4.dp`、背景 `surfaceContainer`、内容色 `onSurface`、
   * `textStyle = labelSmallEmphasized`、`maxLines = 2` + Ellipsis。
   */
  @Builder
  headerChip(text: string) {
    Text(text)
      .fontSize(LABEL_SMALL_EMPHASIZED).fontColor(this.themeColorOnSurface)
      .fontWeight(FontWeight.Medium)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .borderRadius(8)
      .backgroundColor(this.themeColorSurfaceContainer)
      .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
  }

  /** 上游 `CharacterReadonlySection`：标题 + 空态卡 / 内容。 */
  @Builder
  readonlySection(title: string, emptyText: string, isEmpty: boolean) {
    Column({ space: SPACE_8 }) {
      Text(title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Start)
      if (isEmpty) {
        KnowledgeEmptyCard({ text: emptyText })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  eventCard(event: CharacterEventUi) {
    KnowledgeInfoCard({ title: event.title, body: event.content })
  }

  @Builder
  relationCard(relation: CharacterRelationUi) {
    KnowledgeInfoCard({
      title: CharacterDetailPage.joinNonBlank(' - ', [relation.fromName, relation.toName]),
      body: relationBodyText(relation.relationType, relation.attitude, relation.summary)
    })
  }

  /** 档案框里的角色下拉（上游 `ProfileRoleDropdown`：再点已选项会清空）。 */
  @Builder
  roleDropdown() {
    Column({ space: SPACE_4 }) {
      Text(Strings.get('character_role')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
      Row() {
        Text(this.roleLabel(this.dialogRole).length > 0 ? this.roleLabel(this.dialogRole) : '—')
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
          .layoutWeight(1).textAlign(TextAlign.Start)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width('100%')
      .padding(SPACE_12)
      .borderRadius(KNOWLEDGE_CARD_RADIUS)
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(VerticalAlign.Center)
      .onClick(() => { this.roleMenuVisible = true; })
      .bindPopup(this.roleMenuVisible, {
        builder: () => { this.roleMenu() },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: PROFILE_MENU_WIDTH,
        onStateChange: (event) => {
          if (!event.isVisible) { this.roleMenuVisible = false; }
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  roleMenu() {
    UiMenuPanel({
      items: CharacterDetailPage.roleMenuItems(this.dialogRole),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => {
        // 上游 `onRoleSelected(if (selectedRole == role) "" else role)`：再点一次取消。
        this.dialogRole = this.dialogRole === key ? '' : key;
        this.roleMenuVisible = false;
      }
    })
  }

  private static roleMenuItems(selected: string): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let index = 0; index < ROLE_VALUES.length; index++) {
      items.push({
        key: ROLE_VALUES[index],
        title: Strings.get(ROLE_STRING_KEYS[index]),
        selected: ROLE_VALUES[index] === selected
      });
    }
    return items;
  }

  /** 档案框里的声音性别下拉（上游 `ProfileVoiceTraitDropdown`）。 */
  @Builder
  voiceGenderDropdown() {
    Column({ space: SPACE_4 }) {
      Text(Strings.get('character_voice_gender')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
      Row() {
        Text(this.voiceGenderLabel(this.dialogVoiceGender))
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
          .layoutWeight(1).textAlign(TextAlign.Start)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width('100%')
      .padding(SPACE_12)
      .borderRadius(KNOWLEDGE_CARD_RADIUS)
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(VerticalAlign.Center)
      .onClick(() => { this.voiceGenderMenuVisible = true; })
      .bindPopup(this.voiceGenderMenuVisible, {
        builder: () => { this.voiceGenderMenu() },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: PROFILE_MENU_WIDTH,
        onStateChange: (event) => {
          if (!event.isVisible) { this.voiceGenderMenuVisible = false; }
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  voiceGenderMenu() {
    UiMenuPanel({
      items: CharacterDetailPage.voiceGenderMenuItems(this.dialogVoiceGender),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => {
        this.dialogVoiceGender = key;
        this.voiceGenderMenuVisible = false;
      }
    })
  }

  private static voiceGenderMenuItems(selected: string): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    const labels: string[] = [
      Strings.get('voice_gender_male'), Strings.get('voice_gender_female'),
      Strings.get('voice_gender_unknown')
    ];
    for (let index = 0; index < VOICE_GENDER_VALUES.length; index++) {
      items.push({
        key: VOICE_GENDER_VALUES[index],
        title: labels[index],
        selected: VOICE_GENDER_VALUES[index] === selected
      });
    }
    return items;
  }

  /**
   * 档案框里的声音池下拉（上游 `ProfileVoiceTraitDropdown(character_voice_age_band, dialogPool,
   * options = poolOptions)`，`poolOptions = [""] + poolNames + (当前值若不在池中)`）。
   * 本地音色池未迁移，`poolNames` 恒空，因此只会有「未分配」与当前值两项。
   */
  @Builder
  voicePoolDropdown() {
    Column({ space: SPACE_4 }) {
      Text(Strings.get('character_voice_age_band')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
      Row() {
        Text(this.dialogPool.length > 0 ? this.dialogPool : Strings.get('cast_unassigned'))
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
          .layoutWeight(1).textAlign(TextAlign.Start)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width('100%')
      .padding(SPACE_12)
      .borderRadius(KNOWLEDGE_CARD_RADIUS)
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(VerticalAlign.Center)
      .onClick(() => { this.poolMenuVisible = true; })
      .bindPopup(this.poolMenuVisible, {
        builder: () => { this.poolMenu() },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: PROFILE_MENU_WIDTH,
        onStateChange: (event) => {
          if (!event.isVisible) { this.poolMenuVisible = false; }
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  poolMenu() {
    UiMenuPanel({
      items: CharacterDetailPage.poolMenuItems(this.dialogPool, this.uiState.poolNames),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => {
        this.dialogPool = key;
        this.poolMenuVisible = false;
      }
    })
  }

  private static poolMenuItems(selected: string, poolNames: string[]): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: '', title: Strings.get('cast_unassigned'), selected: selected.length === 0 }
    ];
    for (const name of poolNames) {
      items.push({ key: name, title: name, selected: name === selected });
    }
    if (selected.length > 0 && !poolNames.includes(selected)) {
      items.push({ key: selected, title: selected, selected: true });
    }
    return items;
  }

  /** 档案框内容（上游 `AppAlertDialog(character_detail / apply)` 的 content）。 */
  @Builder
  profileDialogContent() {
    Column({ space: SPACE_12 }) {
      TextInput({ text: this.dialogName, placeholder: Strings.get('character_name') })
        .height(48).borderRadius(KNOWLEDGE_CARD_RADIUS)
        .backgroundColor(this.themeColorSurfaceContainerLow)
        .fontColor(this.themeColorOnSurface)
        .onChange((value: string) => { this.dialogName = value; })
      TextInput({ text: this.dialogAliases, placeholder: Strings.get('character_aliases') })
        .height(48).borderRadius(KNOWLEDGE_CARD_RADIUS)
        .backgroundColor(this.themeColorSurfaceContainerLow)
        .fontColor(this.themeColorOnSurface)
        .onChange((value: string) => { this.dialogAliases = value; })
      this.roleDropdown()
      this.voiceGenderDropdown()
      this.voicePoolDropdown()
    }
    .width('100%')
  }

  /** 删除框内容（上游 `CharacterDeleteDialog` 的两个 CheckboxItem）。 */
  @Builder
  deleteDialogContent() {
    Column({ space: SPACE_8 }) {
      Row({ space: SPACE_8 }) {
        Checkbox()
          .select(this.deleteRelations)
          .onChange((checked: boolean) => { this.deleteRelations = checked; })
        Text(Strings.get('character_delete_relations')).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
          .layoutWeight(1).textAlign(TextAlign.Start)
      }
      .width('100%').alignItems(VerticalAlign.Center)

      Row({ space: SPACE_8 }) {
        Checkbox()
          .select(this.deleteEvents)
          .onChange((checked: boolean) => { this.deleteEvents = checked; })
        Text(Strings.get('character_delete_events')).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
          .layoutWeight(1).textAlign(TextAlign.Start)
      }
      .width('100%').alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }

  /**
   * 头像来源面板的标题行，对齐上游 `AppModalBottomSheet.kt:171-221` 的 hasHeader 布局：
   * 标题 `titleMediumEmphasized` 居中、左右各留 56dp 给 action，`endAction` 贴右。
   * 上游 `CharacterAvatarSourceSheet` 只给了 `endAction`，且**仅 editUrl 态才有**
   * （一枚 `MediumTonalButton(icon = AppIcons.Check, contentDescription = ok)`）。
   */
  @Builder
  avatarSheetHeader() {
    Stack({ alignContent: Alignment.Center }) {
      Text(this.avatarSheetEditUrl
        ? Strings.get('character_avatar_url')
        : Strings.get('character_avatar_source'))
        .fontSize(TITLE_MEDIUM_EMPHASIZED)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .padding({ left: SHEET_TITLE_SIDE_PADDING, right: SHEET_TITLE_SIDE_PADDING })

      if (this.avatarSheetEditUrl) {
        // 上游 `MediumTonalButton` 无文字形态：40×40 圆、`surfaceContainerLow` 底、24dp 图标。
        Row() {
          AppGlyph({ name: 'profileCheck', glyphSize: SHEET_ACTION_GLYPH, tint: this.themeColorOnSurfaceVariant })
        }
        .width(SHEET_ACTION_SIZE)
        .height(SHEET_ACTION_SIZE)
        .borderRadius(SHEET_ACTION_SIZE / 2)
        .backgroundColor(this.themeColorSurfaceContainerLow)
        .justifyContent(FlexAlign.Center)
        .position({ x: '100%', y: 0 })
        .markAnchor({ x: SHEET_ACTION_SIZE, y: 0 })
        .accessibilityText(Strings.get('ok'))
        .onClick(() => this.applyAvatarUrl())
      }
    }
    .width('100%')
    .height(SHEET_ACTION_SIZE)
    .padding({ bottom: SPACE_16 })
  }

  /**
   * 头像来源面板内容（上游 `CharacterAvatarSourceSheet` 的 content）：
   * `if (editUrl) AppTextFieldSurface(...) else Column(spacedBy 4.dp){ 三行来源 }`。
   *
   * 外层 `padding({ left: 16, right: 16, bottom: 16 })` 对齐上游 `AppModalBottomSheet.kt:159-160`
   * —— `contentPaddingEnabled` 默认 true 时 Material 分支给内容区补 start/end/bottom 各 16dp
   * （此时 header 的 action 不再额外补，见 `:186` / `:212`）。
   */
  @Builder
  avatarSheetContent() {
    Column() {
      this.avatarSheetHeader()
      Column({ space: SPACE_4 }) {
        if (this.avatarSheetEditUrl) {
          TextInput({ text: this.avatarUrlInput, placeholder: Strings.get('character_avatar_url') })
            .height(48).borderRadius(KNOWLEDGE_CARD_RADIUS)
            .backgroundColor(this.themeColorSurfaceContainerLow)
            .fontColor(this.themeColorOnSurface)
            .onChange((value: string) => { this.avatarUrlInput = value; })
        } else {
          this.avatarSourceRow('profileDownload', Strings.get('select_image'), AVATAR_SOURCE_PICK)
          this.avatarSourceRow('link', Strings.get('character_avatar_url'), AVATAR_SOURCE_URL)
          if (this.uiState.avatarUri.length > 0) {
            this.avatarSourceRow('edit', Strings.get('character_avatar_edit'), AVATAR_SOURCE_EDIT)
          }
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: SPACE_16, right: SPACE_16, bottom: SPACE_16 })
    .alignItems(HorizontalAlign.Start)
  }

  /** 上游 `AvatarSourceRow`：`Row(clickable, padding h16/v14, spacedBy 16)` 图标 24 + 文案 bodyLarge。 */
  @Builder
  avatarSourceRow(icon: AppGlyphName, text: string, action: number) {
    Row({ space: SPACE_16 }) {
      AppGlyph({ name: icon, glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
      Text(text).fontSize(BODY_LARGE).fontColor(this.themeColorOnSurface)
        .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Start)
    }
    .width('100%')
    .padding({ left: SPACE_16, right: SPACE_16, top: 14, bottom: 14 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      if (action === AVATAR_SOURCE_PICK) { this.pickAvatarLocal(); }
      else if (action === AVATAR_SOURCE_URL) { this.avatarSheetEditUrl = true; }
      else { this.editAvatar(); }
    })
  }

  /**
   * 裁剪对话框（上游 `CharacterAvatarCropDialog`）：圆形取景框 + 双指缩放/拖动 + 确认。
   * 本地用 `PinchGesture` + `PanGesture` 组合，`cropViewportSize` 由 `onAreaChange` 实测。
   */
  @Builder
  cropDialogContent() {
    Column({ space: SPACE_12 }) {
      Stack({ alignContent: Alignment.Center }) {
        Image(this.cropSourceUri)
          .width('100%').height('100%')
          .objectFit(ImageFit.Cover)
          .scale({ x: this.cropZoom, y: this.cropZoom })
          .translate({ x: this.cropOffsetX, y: this.cropOffsetY })
        // 圆形取景框边框（上游 `Box(size cropSize, border 2dp primary, CircleShape)`）。
        Row()
          .width(CROP_VIEWPORT_MAX).height(CROP_VIEWPORT_MAX)
          .borderRadius(CROP_VIEWPORT_MAX / 2)
          .border({ width: 2, color: this.themeColorPrimary })
      }
      .width('100%').height(CROP_VIEWPORT_MAX)
      .clip(true)
      .borderRadius(CROP_VIEWPORT_MAX / 2)
      .backgroundColor(this.themeColorSurfaceContainerHighest)
      .accessibilityLevel('no')
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        const side: number = Math.min(Number(newValue.width), Number(newValue.height));
        if (side > 0) { this.cropViewportSize = side; }
      })
      .gesture(
        GestureGroup(GestureMode.Parallel,
          PinchGesture()
            .onActionUpdate((event: GestureEvent) => {
              this.applyCropGesture(event.scale, 0, 0);
            }),
          PanGesture()
            .onActionUpdate((event: GestureEvent) => {
              this.applyCropGesture(1, event.offsetX, event.offsetY);
            })
        )
      )
    }
    .width('100%')
  }

  build() {
    Stack() {
      Column() {
        AppTopBar({
          title: Strings.get('character_detail'),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        if (this.uiState.isLoading) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          Scroll(this.scroller) {
            Column({ space: SPACE_12 }) {
              this.characterHeader()

              KnowledgeFlowTagEditor({
                title: Strings.get('character_tags'),
                tags: this.uiState.tags,
                showCloseIcon: true,
                onAddTag: (tag: string) => this.dispatch(characterDetailIntentAddTag(tag)),
                onRemoveTag: (index: number) => this.dispatch(characterDetailIntentRemoveTag(index))
              })

              KnowledgeEditFieldCard({
                label: Strings.get('character_personality'),
                value: this.uiState.personality,
                multiline: true,
                onValueChange: (value: string) =>
                  this.dispatch(characterDetailIntentSetPersonality(value))
              })

              KnowledgeEditFieldCard({
                label: Strings.get('character_summary'),
                value: this.uiState.summary,
                multiline: true,
                onValueChange: (value: string) =>
                  this.dispatch(characterDetailIntentSetSummary(value))
              })

              this.readonlySection(Strings.get('character_events'),
                Strings.get('character_events_empty'), this.uiState.events.length === 0)
              if (this.uiState.events.length > 0) {
                ForEach(this.uiState.events, (event: CharacterEventUi) => {
                  this.eventCard(event)
                }, (event: CharacterEventUi) => event.id)
              }

              this.readonlySection(Strings.get('character_relations'),
                Strings.get('character_relations_empty'), this.uiState.relations.length === 0)
              if (this.uiState.relations.length > 0) {
                ForEach(this.uiState.relations, (relation: CharacterRelationUi) => {
                  this.relationCard(relation)
                }, (relation: CharacterRelationUi) => relation.id)
              }
            }
            .width('100%')
            .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12, bottom: SPACE_24 })
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => this.updateHeader())
        }
      }
      .width('100%')
      .height('100%')

      // ── 档案框 ──
      if (this.showProfileDialog) {
        Column() {
          AppAlertDialog({
            title: Strings.get('character_detail'),
            text: '',
            confirmText: Strings.get('apply'),
            dismissText: Strings.get('cancel'),
            onConfirm: () => this.confirmProfileDialog(),
            onDismiss: () => { this.showProfileDialog = false; }
          }) {
            this.profileDialogContent()
          }
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorScrim)
        .onClick(() => { this.showProfileDialog = false; })
      }

      // ── 删除框 ──
      if (this.showDeleteDialog) {
        Column() {
          AppAlertDialog({
            title: Strings.get('delete'),
            text: Strings.get('character_delete_message'),
            confirmText: Strings.get('delete'),
            dismissText: Strings.get('cancel'),
            onConfirm: () => {
              this.showDeleteDialog = false;
              this.dispatch(characterDetailIntentDelete(this.deleteRelations, this.deleteEvents));
            },
            onDismiss: () => { this.showDeleteDialog = false; }
          }) {
            this.deleteDialogContent()
          }
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorScrim)
        .onClick(() => { this.showDeleteDialog = false; })
      }

      // ── 头像来源 ──
      // 上游 `CharacterAvatarSourceSheet` 是 `AppModalBottomSheet`（底部弹层），
      // 不是居中对话框；外壳与动画交给 ArkUI `bindSheet`，挂在根 Stack 上。
      // （面板本体在 build 末尾的 bindSheet 里）

      // ── 裁剪框 ──
      if (this.cropSourceUri.length > 0) {
        Column() {
          AppAlertDialog({
            title: Strings.get('character_avatar_crop'),
            text: '',
            confirmText: Strings.get('apply'),
            dismissText: Strings.get('cancel'),
            onConfirm: () => this.confirmCrop(),
            onDismiss: () => { this.cropSourceUri = ''; }
          }) {
            this.cropDialogContent()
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
    // 上游 `AppModalBottomSheet` 的 Material 分支（`AppModalBottomSheet.kt:145-153`）：
    // 底部弹层、抓手在顶部、容器色 `surfaceContainer`（本地 `themeColorSurfaceTertiary`）。
    // 本地全仓同形用法见 `pages/AppCoverSettingsPage.ets:495`、`components/knowledge/CharacterIdentifySheet.ets:732`。
    .bindSheet(this.showAvatarSheet, this.avatarSheetContent(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => {
        // 上游 `onDismissRequest` 关掉面板；editUrl 态再关一次退回来源列表
        // （上游 `remember(show)` 在 show 变 false 时把 editUrl 重置，这里等价处理）。
        this.showAvatarSheet = false;
        this.avatarSheetEditUrl = false;
        this.avatarUrlInput = '';
      }
    })
  }
}
