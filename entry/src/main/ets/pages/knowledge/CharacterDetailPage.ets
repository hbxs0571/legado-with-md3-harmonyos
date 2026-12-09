/**
 * 人物详情页，对齐上游 `ui/book/knowledge/BookCharacterDetailScreen.kt`（572 行）
 * 与 `BookCharacterDetailViewModel.kt`（298 行）。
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
 * 上游三处「本地无对应能力」的地方，按任务书红线不画假控件：
 * 1. `voicePool` 的候选来自 `VoicePoolStore.enabledPoolNames()`，本地朗读音色池未迁移
 *    （`pages/AppReadAloudSettingsPage.ets:43` 自述「音色池管理页尚未迁移」），
 *    因此 `poolNames` 恒为空、下拉只显示「未分配」，字段本身照存不误；
 * 2. `SetAvatarUri` 在上游是「选完立即 save()」，本地保留同一口径；
 * 3. 头像链接入口需要取图，本地走 `CharacterAvatarStore.saveFromUrl`（同一套裁剪）。
 */
import { picker } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppGlyph, AppGlyphName } from '../../components/AppGlyph';
import { AppAlertDialog } from '../../components/AppAlertDialog';
import { UiMenuPanel, UiMenuItem } from '../../components/UiMenu';
import { SPACE_12, SPACE_16, SPACE_24, SPACE_4, SPACE_8 } from '../../components/UiTokens';
import {
  BODY_LARGE, BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL
} from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_PADDING, KNOWLEDGE_CARD_RADIUS, KnowledgeEditFieldCard, KnowledgeEmptyCard,
  KnowledgeFlowTagEditor, KnowledgeInfoCard
} from '../../components/knowledge/KnowledgeShared';
import {
  CharacterDetailUiState, CharacterEventUi, CharacterRelationUi, aliasesToText,
  emptyCharacterDetailUiState, jsonArrayToList, listToJsonArray, relationBodyText, textToAliasesJson
} from '../../data/model/KnowledgeContract';
import {
  BK_ROLE_FEMALE_LEAD, BK_ROLE_FEMALE_SUPPORTING, BK_ROLE_MALE_LEAD, BK_ROLE_MALE_SUPPORTING,
  BK_SOURCE_USER, BK_STATUS_ACTIVE, BookKnowledgeRepository, BookCharacterProfile
} from '../../data/repository/BookKnowledgeRepository';
import { CharacterAvatarCrop, CharacterAvatarStore } from '../../data/repository/CharacterAvatarStore';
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

/** 角色下拉的可选项与文案，顺序照上游 `BookCharacterProfile.ALL_ROLES`。 */
const ROLE_VALUES: string[] = [
  BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD, BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING
];
const ROLE_LABELS: string[] = ['男主', '女主', '男配', '女配'];
/** 声音性别可选项与文案，顺序照上游 `ALL_VOICE_GENDERS`（male / female / unknown）。 */
const VOICE_GENDER_VALUES: string[] = ['male', 'female', 'unknown'];
const VOICE_GENDER_LABELS: string[] = ['男性', '女性', '未知'];

/** 头像来源面板的三项（上游 `CharacterAvatarSourceSheet` 的三行）。 */
const AVATAR_SOURCE_PICK: number = 0;
const AVATAR_SOURCE_URL: number = 1;
const AVATAR_SOURCE_EDIT: number = 2;

@Component
export struct CharacterDetailPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E3E2E9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#FFFFFF';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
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

  /** 唯一一份页面状态（上游 `CharacterDetailUiState` 17 字段）。 */
  @State private uiState: CharacterDetailUiState = emptyCharacterDetailUiState('', '');
  /** 顶栏折叠进度。 */
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  // ── 档案对话框（上游 `showProfileDialog` + 六个 dialog* 本地态）──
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

  aboutToAppear(): void {
    const state: CharacterDetailUiState = emptyCharacterDetailUiState(this.bookUrl, this.characterId);
    state.isLoading = this.characterId.length > 0;
    this.uiState = state;
    if (this.characterId.length > 0) {
      this.load();
    }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  /** 上游 `BookCharacterDetailViewModel.load()`：profile → events(30) → relations(80) → profiles(80) 建 nameMap。 */
  private load(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) { return; }
    appContainer().bookKnowledge.getCharacterProfile(context, this.bookUrl, this.characterId)
      .then((profile: BookCharacterProfile | undefined) => {
        if (profile === undefined) {
          this.toast(Strings.get('character_load_failed'));
          this.patchLoading(false);
          return;
        }
        const next: CharacterDetailUiState = emptyCharacterDetailUiState(this.bookUrl, profile.id);
        next.name = profile.name;
        next.aliasesText = aliasesToText(profile.aliasesJson);
        next.avatarUri = profile.avatarUri ?? '';
        next.tags = jsonArrayToList(profile.tagsJson);
        next.role = profile.role;
        next.voiceGender = profile.voiceGender.length > 0 ? profile.voiceGender : 'unknown';
        // 上游 `poolNameOrEmpty`：库里可能是年龄档（child/teen/…），那些值不算用户池名。
        next.voicePool = CharacterDetailPage.poolNameOrEmpty(profile.voiceAgeBand);
        next.personality = profile.personality;
        next.summary = profile.summary;
        this.uiState = next;
        return appContainer().bookKnowledge.getCharacterEvents(context, this.bookUrl, profile.id, undefined, 30)
          .then((events) => {
            const eventUi: CharacterEventUi[] = events.map((event): CharacterEventUi => {
              const title: string = CharacterDetailPage.joinNonBlank(' · ',
                [event.chapterTitle, event.eventTimeText]);
              return {
                id: event.id,
                title: title.length > 0 ? title : Strings.get('character_events'),
                content: event.content
              };
            });
            const withEvents: CharacterDetailUiState = this.copyState();
            withEvents.events = eventUi;
            withEvents.isLoading = false;
            this.uiState = withEvents;
            return appContainer().bookKnowledge.getCharacterRelations(context, this.bookUrl, profile.id, 80);
          })
          .then((relations) => {
            return appContainer().bookKnowledge.getCharacterProfiles(context, this.bookUrl, 80)
              .then((profiles: BookCharacterProfile[]) => {
                const nameMap: Map<string, string> = new Map<string, string>();
                for (const item of profiles) { nameMap.set(item.id, item.name); }
                const relationUi: CharacterRelationUi[] = relations.map((relation): CharacterRelationUi => {
                  return {
                    id: relation.id,
                    fromName: nameMap.get(relation.fromCharacterId) ?? '',
                    toName: nameMap.get(relation.toCharacterId) ?? '',
                    relationType: relation.relationType,
                    summary: relation.summary,
                    attitude: relation.attitude
                  };
                });
                const withRelations: CharacterDetailUiState = this.copyState();
                withRelations.relations = relationUi;
                withRelations.isLoading = false;
                this.uiState = withRelations;
              });
          });
      })
      .catch(() => {
        this.toast(Strings.get('character_load_failed'));
        this.patchLoading(false);
      });
  }

  /** 上游 `Uuid.random().toString()`；本地沿用仓储里的短 id 口径（时间基 36 进制 + 随机尾）。 */
  private static newId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
  }

  /** 上游 `poolNameOrEmpty(raw)`：空值或年龄档一律当未分配。 */
  private static poolNameOrEmpty(raw: string): string {
    const trimmed: string = raw.trim();
    if (trimmed.length === 0) { return ''; }
    const ageBands: string[] = ['child', 'teen', 'young_adult', 'adult', 'elderly', 'unknown'];
    return ageBands.includes(trimmed) ? '' : trimmed;
  }

  /** 上游 `listOfNotNull(a, b).joinToString(sep)`：去掉空串再拼。 */
  private static joinNonBlank(sep: string, parts: string[]): string {
    const kept: string[] = parts.filter((part: string): boolean => part.trim().length > 0);
    return kept.join(sep);
  }

  private copyState(): CharacterDetailUiState {
    const source: CharacterDetailUiState = this.uiState;
    const next: CharacterDetailUiState = emptyCharacterDetailUiState(source.bookUrl, source.characterId);
    next.isLoading = source.isLoading;
    next.isSaving = source.isSaving;
    next.name = source.name;
    next.aliasesText = source.aliasesText;
    next.avatarUri = source.avatarUri;
    next.tags = source.tags.slice();
    next.tagInput = source.tagInput;
    next.role = source.role;
    next.voiceGender = source.voiceGender;
    next.voicePool = source.voicePool;
    next.poolNames = source.poolNames.slice();
    next.personality = source.personality;
    next.summary = source.summary;
    next.events = source.events.slice();
    next.relations = source.relations.slice();
    return next;
  }

  private patchLoading(loading: boolean): void {
    const next: CharacterDetailUiState = this.copyState();
    next.isLoading = loading;
    this.uiState = next;
  }

  private setField(field: string, value: string): void {
    const next: CharacterDetailUiState = this.copyState();
    if (field === 'name') { next.name = value; }
    else if (field === 'personality') { next.personality = value; }
    else if (field === 'summary') { next.summary = value; }
    this.uiState = next;
  }

  /** 上游 `AddTag`：去重后追加，清空输入。 */
  private addTag(tag: string): void {
    const trimmed: string = tag.trim();
    if (trimmed.length === 0) { return; }
    const next: CharacterDetailUiState = this.copyState();
    if (!next.tags.includes(trimmed)) { next.tags.push(trimmed); }
    next.tagInput = '';
    this.uiState = next;
  }

  /** 上游 `RemoveTag(index)`。 */
  private removeTag(index: number): void {
    const next: CharacterDetailUiState = this.copyState();
    if (index >= 0 && index < next.tags.length) { next.tags.splice(index, 1); }
    this.uiState = next;
  }

  /** 上游 `save()`：name 空报错；id 沿用已有；`voiceAgeBand = voicePool`。 */
  private save(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const state: CharacterDetailUiState = this.uiState;
    const name: string = state.name.trim();
    if (name.length === 0) {
      this.toast(Strings.get('character_name_empty'));
      return;
    }
    const now: number = Date.now();
    const existingId: string = state.characterId.length > 0 ? state.characterId : '';
    const profile: BookCharacterProfile = {
      id: existingId.length > 0 ? existingId : CharacterDetailPage.newId(),
      bookUrl: this.bookUrl,
      name: name,
      aliasesJson: textToAliasesJson(state.aliasesText),
      avatarUri: state.avatarUri.length > 0 ? state.avatarUri : undefined,
      tagsJson: listToJsonArray(state.tags),
      role: state.role,
      voiceGender: state.voiceGender.length > 0 ? state.voiceGender : 'unknown',
      voiceAgeBand: state.voicePool.length > 0 ? state.voicePool : 'unknown',
      personality: state.personality.trim(),
      summary: state.summary.trim(),
      status: BK_STATUS_ACTIVE,
      source: BK_SOURCE_USER,
      confidence: 1,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    const saving: CharacterDetailUiState = this.copyState();
    saving.isSaving = true;
    this.uiState = saving;
    appContainer().bookKnowledge.upsertCharacterProfile(context, profile)
      .then(() => {
        const done: CharacterDetailUiState = this.copyState();
        done.isSaving = false;
        done.characterId = profile.id;
        this.uiState = done;
        this.toast(Strings.get('character_saved'));
      })
      .catch(() => {
        const failed: CharacterDetailUiState = this.copyState();
        failed.isSaving = false;
        this.uiState = failed;
        this.toast(Strings.get('character_save_failed'));
      });
  }

  /**
   * 上游 `SetAvatarUri` 的「立即 save()」：头像不是打字，选完就该落库。
   * 只改头像与 updatedAt，其余字段沿用当前 state。
   */
  private saveAvatar(avatarUri: string): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const state: CharacterDetailUiState = this.uiState;
    const withAvatar: CharacterDetailUiState = this.copyState();
    withAvatar.avatarUri = avatarUri;
    this.uiState = withAvatar;
    this.avatarLoadFailed = false;
    const now: number = Date.now();
    const profile: BookCharacterProfile = {
      id: state.characterId.length > 0 ? state.characterId : CharacterDetailPage.newId(),
      bookUrl: this.bookUrl,
      name: state.name.trim().length > 0 ? state.name.trim() : '未命名',
      aliasesJson: textToAliasesJson(state.aliasesText),
      avatarUri: avatarUri.length > 0 ? avatarUri : undefined,
      tagsJson: listToJsonArray(state.tags),
      role: state.role,
      voiceGender: state.voiceGender.length > 0 ? state.voiceGender : 'unknown',
      voiceAgeBand: state.voicePool.length > 0 ? state.voicePool : 'unknown',
      personality: state.personality.trim(),
      summary: state.summary.trim(),
      status: BK_STATUS_ACTIVE,
      source: BK_SOURCE_USER,
      confidence: 1,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    appContainer().bookKnowledge.upsertCharacterProfile(context, profile)
      .then(() => {
        const done: CharacterDetailUiState = this.copyState();
        done.characterId = profile.id;
        this.uiState = done;
      })
      .catch(() => { this.toast(Strings.get('character_save_failed')); });
  }

  /** 上游 `delete(Delete)`：删档案 → 按两个 Checkbox 连带处理 → `NavigateBack`。 */
  private deleteProfile(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const characterId: string = this.uiState.characterId;
    if (characterId.length === 0) { return; }
    const avatarUri: string = this.uiState.avatarUri;
    const chain: Promise<void> = appContainer().bookKnowledge.deleteCharacterProfile(context, this.bookUrl, characterId);
    chain
      .then(() => {
        if (!this.deleteRelations) { return Promise.resolve(); }
        return appContainer().bookKnowledge.deleteRelationsForCharacter(context, characterId);
      })
      .then(() => {
        if (!this.deleteEvents) { return Promise.resolve(); }
        return appContainer().bookKnowledge.deleteEventsForCharacter(context, this.bookUrl, characterId);
      })
      .then(() => {
        CharacterAvatarStore.delete(context, avatarUri);
        this.onBack();
      })
      .catch(() => { this.toast(Strings.get('delete_failed')); });
  }

  /** 打开档案框：把当前 state 灌进六个本地态（上游 `remember(state.xxx)`）。 */
  private openProfileDialog(): void {
    const state: CharacterDetailUiState = this.uiState;
    this.dialogName = state.name;
    this.dialogAliases = state.aliasesText;
    this.dialogRole = state.role;
    this.dialogVoiceGender = state.voiceGender.length > 0 ? state.voiceGender : 'unknown';
    this.dialogPool = state.voicePool;
    this.showProfileDialog = true;
  }

  /** 档案框确认：一次性提交六个字段（上游 `onConfirm` 连发六条 intent）。 */
  private confirmProfileDialog(): void {
    const next: CharacterDetailUiState = this.copyState();
    next.name = this.dialogName;
    next.aliasesText = this.dialogAliases;
    next.role = this.dialogRole;
    next.voiceGender = this.dialogVoiceGender;
    next.voicePool = this.dialogPool;
    this.uiState = next;
    this.showProfileDialog = false;
  }

  // ── 头像：来源面板 → 选图 / 填链接 / 重裁 ──

  /** 上游 `onPickLocal`：系统选图器挑一张，再进裁剪。 */
  private pickAvatarLocal(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    this.showAvatarSheet = false;
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp', '图片|.bmp'];
    options.maxSelectNumber = 1;
    new picker.DocumentViewPicker(context).select(options)
      .then((uris: string[]) => {
        if (uris.length === 0) { return; }
        this.openCrop(uris[0]);
      })
      .catch(() => { this.toast('选择图片失败'); });
  }

  /** 上游 `onUrl(url)`：链接直接进裁剪（上游 `decodeCharacterAvatarBitmap` 的 http 分支）。 */
  private applyAvatarUrl(): void {
    const url: string = this.avatarUrlInput.trim();
    this.showAvatarSheet = false;
    if (url.length === 0) { return; }
    this.openCrop(url);
  }

  /** 上游 `onEditAvatar`：拿已存下的那一份重新进裁剪。 */
  private editAvatar(): void {
    const uri: string = this.uiState.avatarUri;
    this.showAvatarSheet = false;
    if (uri.length === 0) { return; }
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
    if (source === undefined) { return; }
    source.getImageInfo()
      .then((info: image.ImageInfo) => {
        if (info.size.width > 0 && info.size.height > 0) {
          this.cropImageWidth = info.size.width;
          this.cropImageHeight = info.size.height;
        }
      })
      .catch(() => {})
      .finally(() => { source.release(); });
  }

  /** 裁剪确认：算 `sourceRect` 交给 `CharacterAvatarStore` 落盘，再立即保存。 */
  private confirmCrop(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const crop: CharacterAvatarCrop = {
      zoom: this.cropZoom,
      offsetX: this.cropOffsetX,
      offsetY: this.cropOffsetY,
      viewportSize: this.cropViewportSize
    };
    const sourceUri: string = this.cropSourceUri;
    this.cropSourceUri = '';
    const isRemote: boolean = sourceUri.startsWith('http://') || sourceUri.startsWith('https://');
    const task: Promise<string> = isRemote
      ? CharacterAvatarStore.saveFromUrl(context, sourceUri, crop)
      : CharacterAvatarStore.save(context, sourceUri, crop);
    task
      .then((avatarUri: string) => {
        const old: string = this.uiState.avatarUri;
        if (old.length > 0 && old !== avatarUri) { CharacterAvatarStore.delete(context, old); }
        this.saveAvatar(avatarUri);
      })
      .catch(() => { this.toast('头像处理失败'); });
  }

  /** 缩放/拖动的夹取（上游 `detectTransformGestures` 里那三段 coerceIn）。 */
  private applyCropGesture(zoomDelta: number, panX: number, panY: number): void {
    const sizePx: number = this.cropViewportSize;
    if (sizePx <= 1) { return; }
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
    return index >= 0 ? ROLE_LABELS[index] : '';
  }

  private voiceGenderLabel(value: string): string {
    if (value === 'male') { return '男性'; }
    if (value === 'female') { return '女性'; }
    return '未知';
  }

  private updateHeader(): void {
    const limit: number = 48;
    const offset: number = this.scroller.currentOffset().yOffset;
    const next: number = Math.min(1, Math.max(0, offset / limit));
    if (Math.abs(next - this.headerFraction) > 0.001) { this.headerFraction = next; }
    const shouldCollapse: boolean = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) { this.collapsedHeader = shouldCollapse; }
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  /** 上游 `actions = { if (characterId != null) Delete; Save }`。 */
  @Builder
  topActions() {
    Row() {
      if (this.uiState.characterId.length > 0) {
        TopBarButton({
          icon: 'delete',
          showDivider: false,
          accessibilityLabel: '删除',
          onSelect: () => { this.showDeleteDialog = true; }
        })
      }
      TopBarButton({
        icon: 'profileSave',
        showDivider: false,
        accessibilityLabel: '保存',
        onSelect: () => this.save()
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
      .backgroundColor(this.themeColorSurfaceContainerHighest)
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
          Text(this.uiState.name.length > 0 ? this.uiState.name : '—')
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1).textAlign(TextAlign.Start)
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
      .padding(KNOWLEDGE_CARD_PADDING)
      .borderRadius(KNOWLEDGE_CARD_RADIUS)
      .onClick(() => this.openProfileDialog())
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /** 上游 `TextCard`：`secondaryContainer` 底 + `labelSmall` + padding 10/10/6/6 + radius 4。 */
  @Builder
  headerChip(text: string) {
    Text(text)
      .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .borderRadius(4)
      .backgroundColor(this.themeColorSecondaryContainer)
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
      Text('角色').fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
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
        title: ROLE_LABELS[index],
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
    for (let index = 0; index < VOICE_GENDER_VALUES.length; index++) {
      items.push({
        key: VOICE_GENDER_VALUES[index],
        title: VOICE_GENDER_LABELS[index],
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
      Text('声音池').fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
      Row() {
        Text(this.dialogPool.length > 0 ? this.dialogPool : '未分配')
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
    const items: UiMenuItem[] = [{ key: '', title: '未分配', selected: selected.length === 0 }];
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
   * 头像来源面板（上游 `CharacterAvatarSourceSheet`）：三行来源，或填链接那一屏。
   * 用 `AppAlertDialog` 承载而不是 bindSheet —— 本页已有两个对话框叠在页面上，
   * 再挂 sheet 会让返回键顺序与遮罩互相抢，本地既有的「对话框栈」口径更稳。
   */
  @Builder
  avatarSheetDialog() {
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
                title: '标签',
                tags: this.uiState.tags,
                showCloseIcon: true,
                onAddTag: (tag: string) => this.addTag(tag),
                onRemoveTag: (index: number) => this.removeTag(index)
              })

              KnowledgeEditFieldCard({
                label: Strings.get('character_personality'),
                value: this.uiState.personality,
                multiline: true,
                onValueChange: (value: string) => this.setField('personality', value)
              })

              KnowledgeEditFieldCard({
                label: Strings.get('character_summary'),
                value: this.uiState.summary,
                multiline: true,
                onValueChange: (value: string) => this.setField('summary', value)
              })

              this.readonlySection('事记', '还没有事记', this.uiState.events.length === 0)
              if (this.uiState.events.length > 0) {
                ForEach(this.uiState.events, (event: CharacterEventUi) => {
                  this.eventCard(event)
                }, (event: CharacterEventUi) => event.id)
              }

              this.readonlySection('人物关系', '还没有人物关系', this.uiState.relations.length === 0)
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
            confirmText: '应用',
            dismissText: '取消',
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
            title: '删除',
            text: Strings.get('character_delete_message'),
            confirmText: '删除',
            dismissText: '取消',
            onConfirm: () => {
              this.showDeleteDialog = false;
              this.deleteProfile();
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
      if (this.showAvatarSheet) {
        Column() {
          AppAlertDialog({
            title: this.avatarSheetEditUrl ? '图片链接' : Strings.get('character_avatar_source'),
            text: '',
            confirmText: this.avatarSheetEditUrl ? '确定' : '取消',
            dismissText: this.avatarSheetEditUrl ? '取消' : '',
            onConfirm: () => {
              if (this.avatarSheetEditUrl) { this.applyAvatarUrl(); }
              else { this.showAvatarSheet = false; }
            },
            onDismiss: () => {
              if (this.avatarSheetEditUrl) {
                this.avatarSheetEditUrl = false;
              } else {
                this.showAvatarSheet = false;
              }
            }
          }) {
            this.avatarSheetDialog()
          }
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorScrim)
      }

      // ── 裁剪框 ──
      if (this.cropSourceUri.length > 0) {
        Column() {
          AppAlertDialog({
            title: Strings.get('character_avatar_crop'),
            text: '',
            confirmText: '应用',
            dismissText: '取消',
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
  }
}
