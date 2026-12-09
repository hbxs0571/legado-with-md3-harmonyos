import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogTextInput } from '../components/DialogInputs';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import {
  BODY_LARGE, BODY_SMALL, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../components/UiTokens';
import { lerpHexColor } from '../data/model/ColorLerp';
import { picker } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import {
  BookVoiceCastingEffect,
  BookVoiceCastingIntent,
  BookVoiceCastingUiState,
  CastingSubjectKind,
  VoiceCastingItemUi,
  bookVoiceCastingIntentRefresh,
  bookVoiceCastingIntentSaveCharacterOrder,
  bookVoiceCastingIntentSetAvatar,
  bookVoiceCastingIntentSetNarratorVoice,
  emptyBookVoiceCastingUiState
} from '../domain/contract/BookVoiceCastingContract';
import {
  ROLE_TIER_LEAD,
  ROLE_TIER_SUPPORTING,
  ROLE_TIER_UNASSIGNED,
  BookVoiceCastingViewModel,
  castRoleTierOf
} from '../viewmodel/BookVoiceCastingViewModel';
import { CharacterAvatarCrop, CharacterAvatarStore } from '../data/repository/CharacterAvatarStore';
import { BINDING_SUBJECT_CHARACTER } from '../data/repository/CastRepository';
import { BookCastStore, CastEditBundle, CastVoiceCandidate } from '../reader/cast/BookCastStore';
import { CastMarkers } from '../reader/cast/CastMarkers';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { ReaderHighlightRuleSheet } from './ReaderHighlightRuleSheet';
import { Strings } from '../lib/Strings';

/**
 * 人物配音页（阅读菜单「配音表」/ 朗读设置「人物与角色配音」），对齐上游
 * `ui/book/readaloud/casting/BookVoiceCastingScreen.kt`（635 行）
 * + `BookVoiceCastingViewModel.kt` + `CastRoleEditing.kt`（17004B）+ `CastRoleVisuals.kt`（3284B）。
 *
 * 页面结构逐段对应上游：
 * ① 顶栏「人物配音」+ 两颗动作（引擎与音色 / 刷新）；
 * ② 列表首项是长说明 `book_voice_casting_summary`；
 * ③ 旁白卡（唯一一条 specialItem，上游 ViewModel 不列未知男/女/未知三条兜底）；
 * ④ 小节标题「人物」+ 空态「还没有人物档案」；
 * ⑤ 角色卡按 `sortOrder → castRoleTierOf(role) → lineCount 降序 → name` 排，
 *    长按拖动排序，松手才落库（`SaveCharacterOrder`）；
 * ⑥ 角色卡行尾「更多」菜单五项（编辑 / 设置头像 / 设置气泡 / 不设气泡 / 删除角色）；
 * ⑦ 编辑面板就地展开在卡内，**不再套高度动画**（上游注释明写：整卡是 ReorderableItem 一行，
 *    自带 animateItem()，再叠一条每帧改高度的动画会抖）；
 * ⑧ 四个常驻弹层：删除确认 / 气泡（单条高亮规则编辑）/ 头像来源 / 头像裁剪。
 *
 * **与上游的已知差异，如实写明、不做假实现**：
 * 1. 上游 `castRoleCardVisuals` 用 `lerp(surfaceContainerLow, primaryContainer, 0.32f)` 算男主/女主
 *    的容器色，本地用 `data/ColorLerp` 的 `lerpHexColor` 按同一插值系数算（`cardColorOf`），
 *    描边与高度照上游原值（1.5dp / 1dp / 4dp）。
 * 2. 上游编辑面板头部有 `VoiceAuditionButton`（按音色合成一段试听）；鸿蒙 SDK 没有
 *    「TTS 合成到文件」的 API（同 `VoiceEffectPage` 文件头所述），故不放试听按钮。
 * 3. 上游 `CastMemoryMirror` 依赖 `book_cast_memory` 表，本地无该表，该层未落。
 *
 * 状态与意图全部走 `BookVoiceCastingViewModel`（上游 `BookVoiceCastingViewModel.kt` 306 行）：
 * 页面只留「面板开关 + 编辑草稿 + 拖动临时顺序」这类纯 UI 状态，读库、排序、写绑定、
 * 写档案、清旧头像文件都在容器里。
 */

/**
 * 旁白 / 角色不再另立 `KIND_*` 常量：契约里的 `CastingSubjectKind` 就是上游那张表
 * （五类，本地这一页只用 `NARRATOR` 与 `CHARACTER`，其余三类上游本页也不列）。
 * 角色档次同理走容器导出的 `ROLE_TIER_*`，与容器排序用的是同一套判定。
 */
/** 上游 `VoiceNameMaxChars`。 */
const VOICE_NAME_MAX_CHARS: number = 8;
const CROP_ZOOM_MIN: number = 1;
const CROP_ZOOM_MAX: number = 4;
const CROP_VIEWPORT_MAX: number = 280;
const AVATAR_SOURCE_PICK: number = 0;
const AVATAR_SOURCE_URL: number = 1;
const AVATAR_SOURCE_EDIT: number = 2;

/** 下拉候选项（上游 `CastOption`）。 */
interface CastOption {
  key: string;
  title: string;
}

/**
 * 列表行类型改用契约的 `VoiceCastingItemUi`（上游 `VoiceCastingItemUi` 逐字段一致），
 * 页面不再自己维护一份影子结构 —— 上一版少了 `description`，角色档位（男主/女主…）
 * 因此显示不出来。
 */
type VoiceCastingRow = VoiceCastingItemUi;

@Component
export struct BookVoiceCastingPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 书的身份：本地 `Book` 没有 bookUrl 字段，这里传的是 `Book.id`（与 `CastCharacter.bookUrl` 同义）。 */
  @Prop bookId: string = '';
  @Prop bookTitle: string = '';
  /**
   * 高亮规则配置名（气泡面板的排版下拉）。
   *
   * 容器里 `configNames` 取的是 `ReadStyleGateway.currentState.items`，与宿主传进来的
   * `backgroundStyles` 同源；这里保留 `@Prop` 只是为了宿主不用改挂载点，取不到时
   * 回落到容器那份（`stateConfigNames()`）。
   */
  @Prop configNames: string[] = [];

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};
  onOpenEngine: () => void = () => {};
  onOpenCharacterDetail: (characterId: string) => void = (_characterId: string) => {};

  // ===== 容器 =====
  /**
   * 上游 `BookVoiceCastingUiState` 的本地快照。
   *
   * 列表、音色候选、排版配置名全部来自这里；页面不再自己读库拼行
   * （上一版按 `profile.name` 找档案，档案改名/重名会张冠李戴，容器改回按 id）。
   */
  @State uiState: BookVoiceCastingUiState = emptyBookVoiceCastingUiState();
  private model: BookVoiceCastingViewModel | undefined = undefined;

  /**
   * 拖动排序的临时顺序（角色 id 数组）。
   *
   * 上游是页面级 `remember`，松手才发 `SaveCharacterOrder` 落库；
   * 落库回来的顺序与它一致了就清空，把显示交还给 state（新加/删掉的角色立刻反映）。
   */
  @State dragOrder: string[] = [];
  @State dragging: boolean = false;
  private dragSourceIndex: number = -1;

  // ===== 编辑态 =====
  @State editingId: string = '';
  @State editingKind: CastingSubjectKind = CastingSubjectKind.CHARACTER;
  @State editName: string = '';
  @State editPool: string = '';
  @State editVoiceId: string = '';
  @State editEffect: string = '';
  @State editError: string = '';
  @State nameMenuVisible: boolean = false;
  @State poolMenuVisible: boolean = false;
  @State voiceMenuVisible: boolean = false;
  @State effectMenuVisible: boolean = false;
  @State nameOptions: CastOption[] = [];
  @State poolOptions: CastOption[] = [];
  @State voiceOptions: CastOption[] = [];
  @State effectOptions: CastOption[] = [];
  @State bundle: CastEditBundle | undefined = undefined;

  // ===== 删除确认 =====
  @State deleteVisible: boolean = false;
  @State deleteTargetId: string = '';
  @State deleteTargetName: string = '';

  // ===== 气泡弹层 =====
  @State bubbleVisible: boolean = false;
  @State bubbleTargetId: string = '';
  /** 拖动过程中的落点下标（仅用于列表态提示，-1 = 未在拖动）。 */
  @State dragTargetIndex: number = -1;
  @State bubbleTargetName: string = '';
  @State bubbleRules: ReaderHighlightRule[] = [];

  // ===== 头像 =====
  @State avatarVisible: boolean = false;
  @State avatarTargetId: string = '';
  @State avatarHasCurrent: boolean = false;
  @State avatarUrlMode: boolean = false;
  @State avatarUrlInput: string = '';
  @State cropVisible: boolean = false;
  @State cropSourceUri: string = '';
  @State cropZoom: number = CROP_ZOOM_MIN;
  @State cropOffsetX: number = 0;
  @State cropOffsetY: number = 0;
  @State cropViewportSize: number = 1;
  @State cropImageWidth: number = 1;
  @State cropImageHeight: number = 1;

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext();
  }

  // ===== 容器绑定 =====

  /** 上游 `BookVoiceCastingViewModel(...)` + `init { load() }`。 */
  private bindModel(): void {
    const context = this.ctx();
    if (context === undefined || this.bookId.length === 0) {
      return;
    }
    const model = new BookVoiceCastingViewModel();
    model.bindStateSink((state: BookVoiceCastingUiState): void => {
      this.uiState = state;
      this.syncDragOrder(state.items);
    });
    model.bindEffectSink((effect: BookVoiceCastingEffect): void => {
      this.onEffect(effect);
    });
    this.model = model;
    model.initialize(context, this.bookId);
  }

  /** 上游 `onIntent(...)`。 */
  private dispatch(intent: BookVoiceCastingIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** 上游 `BookVoiceCastingEffect`：本页只有 `ShowToast` 一支。 */
  private onEffect(effect: BookVoiceCastingEffect): void {
    if (effect.kind === 'ShowToast' && effect.message.length > 0) {
      this.onToast(effect.message);
    }
  }

  /**
   * 上游 `LaunchedEffect(ordered, dragOrder, characters)`：落库回来的顺序与拖动顺序
   * 一致后清空 `dragOrder`，让显示重新跟着 state 走。
   */
  private syncDragOrder(items: VoiceCastingItemUi[]): void {
    if (this.dragOrder.length === 0) {
      return;
    }
    const characters = this.charactersOf(items);
    if (characters.length !== this.dragOrder.length) {
      return;
    }
    for (let index = 0; index < characters.length; index++) {
      const item = characters[index];
      if (item === undefined || item.subjectId !== this.dragOrder[index]) {
        return;
      }
    }
    this.dragOrder = [];
  }

  /** 上游 `state.items.filter { it.kind != CastingSubjectKind.Character }`。 */
  private specialItemsOf(items: VoiceCastingItemUi[]): VoiceCastingItemUi[] {
    return items.filter((item: VoiceCastingItemUi): boolean =>
      item.kind !== CastingSubjectKind.CHARACTER);
  }

  /** 上游 `state.items.filter { it.kind == CastingSubjectKind.Character }`。 */
  private charactersOf(items: VoiceCastingItemUi[]): VoiceCastingItemUi[] {
    return items.filter((item: VoiceCastingItemUi): boolean =>
      item.kind === CastingSubjectKind.CHARACTER);
  }

  /**
   * 上游 `ordered`：拖动中按 `dragOrder` 重排，不在表里的（新加的）追加到末尾。
   *
   * 与上游一样用 `mapNotNull` 语义 —— 拖动中删掉的角色自然被丢掉。
   */
  private orderedCharacters(): VoiceCastingItemUi[] {
    const characters = this.charactersOf(this.uiState.items);
    if (this.dragOrder.length === 0) {
      return characters;
    }
    const byId: Map<string, VoiceCastingItemUi> = new Map<string, VoiceCastingItemUi>();
    for (let index = 0; index < characters.length; index++) {
      const item = characters[index];
      if (item !== undefined) {
        byId.set(item.subjectId, item);
      }
    }
    const head: VoiceCastingItemUi[] = [];
    for (let index = 0; index < this.dragOrder.length; index++) {
      const item = byId.get(this.dragOrder[index]);
      if (item !== undefined) {
        head.push(item);
      }
    }
    const tail: VoiceCastingItemUi[] = characters.filter((item: VoiceCastingItemUi): boolean =>
      this.dragOrder.indexOf(item.subjectId) < 0);
    return head.concat(tail);
  }

  /** 气泡面板的排版配置名：优先宿主传的，为空时用容器那份（同一份来源）。 */
  private stateConfigNames(): string[] {
    return this.configNames.length > 0 ? this.configNames : this.uiState.configNames;
  }


  // ===== 展示辅助（上游 CastRoleVisuals / VoiceCastingCard） =====

  /** 上游 `castRoleTierOf(role)`：与容器排序用的是同一个函数，不在这里另抄一份判定。 */
  private tierOf(role: string): number {
    return castRoleTierOf(role);
  }

  private cardColorOf(tier: number): string {
    // 逐条对齐上游 `CastRoleVisuals.kt castRoleCardVisuals`：
    //   Lead       = lerp(surfaceContainerLow, primaryContainer, 0.32f)
    //   Supporting = lerp(surfaceContainerLow, secondaryContainer, 0.18f)
    //   Unassigned = surfaceContainerLow
    // 本地 surfaceContainerLow 映射 themeColorSurfaceSecondary（见 data/ThemePalette.ets:20）。
    if (tier === ROLE_TIER_LEAD) {
      return lerpHexColor(this.themeColorSurfaceSecondary, this.themeColorPrimaryContainer, 0.32);
    }
    if (tier === ROLE_TIER_SUPPORTING) {
      return lerpHexColor(this.themeColorSurfaceSecondary, this.themeColorSecondaryContainer, 0.18);
    }
    return this.themeColorSurfaceSecondary;
  }

  private cardBorderWidthOf(tier: number): number {
    if (tier === ROLE_TIER_LEAD) {
      return 1.5;
    }
    return tier === ROLE_TIER_SUPPORTING ? 1 : 0;
  }

  private cardBorderColorOf(tier: number): string {
    return tier === ROLE_TIER_LEAD ? this.themeColorAccent : this.themeColorOutlineVariant;
  }

  private cardElevationOf(tier: number): number {
    return tier === ROLE_TIER_LEAD ? 4 : 0;
  }

  /** 上游 `subjectTitle(kind, name)`。 */
  private titleOf(row: VoiceCastingRow): string {
    return row.kind === CastingSubjectKind.NARRATOR ? '旁白' : row.name;
  }

  /** 上游 `shortenVoiceName(name)`：括号前的名字，超过 8 字截断加省略号。 */
  private shortenVoiceName(name: string): string {
    const trimmed = name.trim();
    if (trimmed.length === 0) {
      return '';
    }
    let head = trimmed;
    const parenIndex = trimmed.indexOf('(');
    if (parenIndex > 0) {
      head = trimmed.substring(0, parenIndex);
    }
    const fullParenIndex = trimmed.indexOf('（');
    if (fullParenIndex > 0 && (parenIndex < 0 || fullParenIndex < parenIndex)) {
      head = trimmed.substring(0, fullParenIndex);
    }
    head = head.trim();
    const label = head.length > 0 ? head : trimmed;
    return label.length > VOICE_NAME_MAX_CHARS ? label.substring(0, VOICE_NAME_MAX_CHARS) + '…' : label;
  }

  /** 上游 `voiceText` 四分支。 */
  private voiceTextOf(row: VoiceCastingRow): string {
    if (!row.hasBinding) {
      return Strings.get('voice_not_assigned');
    }
    const short = this.shortenVoiceName(row.voiceName);
    if (row.voiceAvailable) {
      return short;
    }
    if (short.length > 0) {
      return `${short}（不可用）`;
    }
    return Strings.get('voice_unavailable');
  }

  /** 上游副行：`voiceText` + 可选 `cast_table_row_count`。 */
  private subtitleOf(row: VoiceCastingRow): string {
    const voiceText = this.voiceTextOf(row);
    if (row.lineCount > 0) {
      return `${voiceText} · ${row.chapterCount} 章 · ${row.lineCount} 句`;
    }
    return voiceText;
  }

  private subtitleColorOf(row: VoiceCastingRow): string {
    return row.hasBinding && !row.voiceAvailable ? '#E5484D' : this.themeColorAccent;
  }

  private avatarGlyphOf(row: VoiceCastingRow): AppGlyphName {
    if (row.kind === CastingSubjectKind.NARRATOR) {
      return 'book';
    }
    return row.kind === CastingSubjectKind.CHARACTER ? 'profile' : 'recordVoiceOver';
  }

  // ===== 拖动排序 =====

  /**
   * 上游 `charOffset = 2 + specialItems.size`：列表前缀是「说明 + 旁白卡 + 人物小节标题」，
   * 拖动回调给的是整个 LazyColumn 的绝对下标，减掉前缀才是第几张角色卡。
   */
  private characterOffset(): number {
    return 2 + this.specialItemsOf(this.uiState.items).length;
  }

  private beginRowDrag(subjectId: string): void {
    const characters: VoiceCastingItemUi[] = this.orderedCharacters();
    let position = -1;
    for (let index = 0; index < characters.length; index++) {
      const row = characters[index];
      if (row !== undefined && row.subjectId === subjectId) {
        position = index;
        break;
      }
    }
    if (position < 0) {
      return;
    }
    this.dragging = true;
    // 记的是列表里的绝对下标（与 `onItemDrop` 的 insertIndex 同一坐标系），
    // 松手时统一减 `characterOffset()` 折回角色序。
    this.dragSourceIndex = position + this.characterOffset();
  }

  /**
   * 上游 `moveCharacter(ordered, from, to)`：只改页面记的 `dragOrder`，不动 state。
   *
   * 落库由容器做（`SaveCharacterOrder` 只写库、不重发状态），显示继续跟着 `dragOrder`
   * 走，等下一次 `Refresh` 回来的顺序与它一致了再交还给 state。
   */
  private commitRowDrop(insertIndex: number): void {
    const offset = this.characterOffset();
    const from = this.dragSourceIndex - offset;
    const to = insertIndex - offset;
    this.dragging = false;
    this.dragSourceIndex = -1;
    this.dragTargetIndex = -1;
    const characters: VoiceCastingItemUi[] = this.orderedCharacters();
    if (from < 0 || from >= characters.length || to < 0 || to >= characters.length || from === to) {
      return;
    }
    const moved = characters.splice(from, 1);
    const item = moved.length > 0 ? moved[0] : undefined;
    if (item === undefined) {
      return;
    }
    characters.splice(to, 0, item);
    const ids: string[] = [];
    for (let index = 0; index < characters.length; index++) {
      const row = characters[index];
      if (row !== undefined) {
        ids.push(row.subjectId);
      }
    }
    this.dragOrder = ids;
    this.dispatch(bookVoiceCastingIntentSaveCharacterOrder(ids));
  }

  // ===== 编辑 =====

  private async openEdit(row: VoiceCastingRow): Promise<void> {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    this.editingId = row.subjectId;
    this.editingKind = row.kind;
    this.editName = row.name;
    this.editPool = row.poolLabel;
    this.editVoiceId = row.voiceId;
    this.editEffect = row.voiceEffect;
    this.editError = '';
    const bundle: CastEditBundle = await BookCastStore.editBundle(context, this.bookId);
    this.bundle = bundle;
    this.refreshOptions(row);
  }

  /**
   * 上游 `CastFieldSpec` 四组候选：
   * name = 其他角色的 `CastMarkers.labelOf`；pool = 全部声音池；
   * voice = `pool 为空 || poolNames 含 pool` 的音色；effect = 启用的变声器预设。
   */
  private refreshOptions(row: VoiceCastingRow): void {
    const bundle = this.bundle;
    const nameOptions: CastOption[] = [];
    const poolOptions: CastOption[] = [];
    const voiceOptions: CastOption[] = [];
    const effectOptions: CastOption[] = [];
    if (bundle !== undefined) {
      for (let index = 0; index < bundle.characters.length; index++) {
        const character = bundle.characters[index];
        if (character !== undefined && character.id !== row.subjectId) {
          nameOptions.push({ key: character.id, title: CastMarkers.labelOf(character.name, character.poolLabel) });
        }
      }
      for (let index = 0; index < bundle.pools.length; index++) {
        const pool = bundle.pools[index];
        if (pool !== undefined) {
          poolOptions.push({ key: pool, title: pool });
        }
      }
      const pool = this.editPool.trim();
      for (let index = 0; index < bundle.voices.length; index++) {
        const voice = bundle.voices[index];
        if (voice === undefined) {
          continue;
        }
        if (pool.length === 0 || voice.poolNames.indexOf(pool) >= 0) {
          voiceOptions.push({ key: voice.id, title: this.voiceOptionTitle(voice) });
        }
      }
      for (let index = 0; index < bundle.effects.length; index++) {
        const effect = bundle.effects[index];
        if (effect !== undefined) {
          effectOptions.push({ key: effect, title: effect });
        }
      }
    }
    if (row.kind === CastingSubjectKind.NARRATOR) {
      // 上游旁白候选项首项是「跟随朗读引擎（不单独指定音色）」，保存空串即删绑定。
      const narratorOptions: CastOption[] = [{ key: '', title: Strings.get('cast_narrator_voice_default') }];
      for (let index = 0; index < voiceOptions.length; index++) {
        const option = voiceOptions[index];
        if (option !== undefined) {
          narratorOptions.push(option);
        }
      }
      this.voiceOptions = narratorOptions;
      this.nameOptions = [];
      this.poolOptions = [];
      this.effectOptions = [];
      return;
    }
    this.nameOptions = nameOptions;
    this.poolOptions = poolOptions;
    this.voiceOptions = voiceOptions;
    this.effectOptions = effectOptions;
  }

  private voiceOptionTitle(voice: CastVoiceCandidate): string {
    return voice.displayName;
  }

  private currentNameLabel(): string {
    return this.editName.length > 0 ? this.editName : '未命名';
  }

  private currentPoolLabel(): string {
    return this.editPool.length > 0 ? this.editPool : '不限';
  }

  private currentVoiceLabel(): string {
    if (this.editVoiceId.length === 0) {
      return this.editingKind === CastingSubjectKind.NARRATOR ? '跟随朗读引擎' : '未指定';
    }
    const options = this.voiceOptions;
    for (let index = 0; index < options.length; index++) {
      const option = options[index];
      if (option !== undefined && option.key === this.editVoiceId) {
        return option.title;
      }
    }
    return this.editVoiceId;
  }

  private currentEffectLabel(): string {
    return this.editEffect.length > 0 ? this.editEffect : Strings.get('regex_cast_effect_none');
  }

  /** 上游：选中别的角色当模板时，把对方 name/pool/voiceId/voiceEffect 整套抄过来。 */
  private pickName(key: string): void {
    this.nameMenuVisible = false;
    const bundle = this.bundle;
    if (bundle === undefined) {
      return;
    }
    for (let index = 0; index < bundle.characters.length; index++) {
      const character = bundle.characters[index];
      if (character !== undefined && character.id === key) {
        this.editName = character.name;
        this.editPool = character.poolLabel;
        this.editVoiceId = character.voiceId;
        this.editEffect = character.voiceEffect;
        this.refreshOptions(this.editingRow());
        return;
      }
    }
  }

  /** 上游：换池时若当前音色不属于新池就清空 voiceId。 */
  private pickPool(key: string): void {
    this.poolMenuVisible = false;
    this.editPool = key;
    const row = this.editingRow();
    this.refreshOptions(row);
    if (this.editVoiceId.length === 0) {
      return;
    }
    const pool = key.trim();
    if (pool.length === 0) {
      return;
    }
    const bundle = this.bundle;
    if (bundle === undefined) {
      return;
    }
    for (let index = 0; index < bundle.voices.length; index++) {
      const voice = bundle.voices[index];
      if (voice !== undefined && voice.id === this.editVoiceId) {
        if (voice.poolNames.indexOf(pool) < 0) {
          this.editVoiceId = '';
        }
        return;
      }
    }
  }

  private editingRow(): VoiceCastingRow {
    const items = this.uiState.items;
    for (let index = 0; index < items.length; index++) {
      const row = items[index];
      if (row !== undefined && row.subjectId === this.editingId) {
        return row;
      }
    }
    return {
      subjectType: BINDING_SUBJECT_CHARACTER, subjectId: this.editingId, name: this.editName,
      kind: this.editingKind, description: '', role: '', avatarUri: undefined, poolLabel: this.editPool,
      voiceEffect: this.editEffect, hasBinding: false, voiceId: '', voiceName: '',
      voiceAvailable: false, chapterCount: 0, lineCount: 0, sortOrder: 0, bubbleRuleJson: ''
    };
  }

  /** 上游：保存角色（`BookCastStore.updateCharacter`）。 */
  private async saveCharacter(): Promise<void> {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    if (!CastMarkers.isValidName(this.editName)) {
      this.editError = '角色名不能为空，且不能含分隔符。';
      return;
    }
    const ok = await BookCastStore.updateCharacter(context, this.bookId, this.editingId,
      this.editName.trim(), this.editPool.trim(), this.editVoiceId, this.editEffect);
    if (!ok) {
      this.editError = '保存失败，请重试。';
      return;
    }
    this.editingId = '';
    this.onToast('已保存');
    this.dispatch(bookVoiceCastingIntentRefresh());
  }

  /**
   * 上游 `onIntent(SetNarratorVoice(voiceId))` + `onChanged()`。
   *
   * 写绑定这件事整条搬进了容器（`setNarratorVoice`：空串删绑定、非空必须可用且启用的音色、
   * 写 `locked` 的用户绑定），页面这里只剩发意图与收面板。
   */
  private saveNarrator(): void {
    this.editingId = '';
    this.dispatch(bookVoiceCastingIntentSetNarratorVoice(this.editVoiceId));
    this.onToast('已保存');
  }

  // ===== 更多菜单 =====

  private rowMenuItems(row: VoiceCastingRow): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: 'edit', title: Strings.get('edit') },
      { key: 'avatar', title: Strings.get('character_avatar_source') },
      { key: 'bubble', title: Strings.get('cast_bubble_menu') }
    ];
    if (row.bubbleRuleJson.length > 0) {
      items.push({ key: 'clearBubble', title: Strings.get('cast_bubble_clear') });
    }
    items.push({ key: 'delete', title: Strings.get('cast_delete_character') });
    return items;
  }

  /**
   * 把 `rowMenuItems` 转成 `bindMenu` 要的 `MenuElement[]`。
   *
   * 单独抽成普通方法而不是在 `@Builder` 里直接 `.map(...)`：ArkTS 的
   * `arkts-no-untyped-obj-literals` 要求对象字面量有显式类型，而 `.map()` 的
   * 回调返回值拿不到 `bindMenu` 的上下文类型，必须在回调上标 `MenuElement`。
   */
  private rowMenuElements(row: VoiceCastingRow): MenuElement[] {
    return this.rowMenuItems(row).map((item: UiMenuItem): MenuElement => {
      return { value: item.title, action: () => { this.onRowMenuSelect(row, item.key); } };
    });
  }

  private async onRowMenuSelect(row: VoiceCastingRow, key: string): Promise<void> {
    if (key === 'edit') {
      await this.openEdit(row);
    } else if (key === 'avatar') {
      this.avatarTargetId = row.subjectId;
      const current: string | undefined = row.avatarUri;
      this.avatarHasCurrent = current !== undefined && current.length > 0;
      this.avatarUrlMode = false;
      this.avatarUrlInput = '';
      this.avatarVisible = true;
    } else if (key === 'bubble') {
      this.bubbleTargetId = row.subjectId;
      this.bubbleTargetName = row.name;
      this.bubbleRules = this.parseBubbleRules(row.bubbleRuleJson);
      this.bubbleVisible = true;
    } else if (key === 'clearBubble') {
      const context = this.ctx();
      if (context !== undefined) {
        await BookCastStore.updateBubble(context, this.bookId, row.subjectId, '');
        this.dispatch(bookVoiceCastingIntentRefresh());
      }
    } else if (key === 'delete') {
      this.deleteTargetId = row.subjectId;
      this.deleteTargetName = row.name;
      this.deleteVisible = true;
    }
  }

  /**
   * 气泡规则串 → 单条规则数组。
   *
   * 上游 `CastBubbleSheet` 保存的是 `HighlightRule` 的 GSON 串；本地 `bubbleRuleJson`
   * 存的是本地规则对象的 JSON，字段名与 `ReaderHighlightRule` 一致，直接解析即可。
   */
  private parseBubbleRules(json: string): ReaderHighlightRule[] {
    if (json.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(json) as ReaderHighlightRule;
      return [parsed];
    } catch (_) {
      return [];
    }
  }

  private async saveBubbleRules(rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> {
    const context = this.ctx();
    if (context === undefined) {
      return rules;
    }
    // 上游 `HighlightRule.setsNothing()`：一个可见效果都没设时存空串，等于「不设气泡」，
    // 别在库里留一条什么都不做的空规则。
    const json = rules.length === 0 || this.bubbleSetsNothing(rules[0]) ? '' : JSON.stringify(rules[0]);
    await BookCastStore.updateBubble(context, this.bookId, this.bubbleTargetId, json);
    this.dispatch(bookVoiceCastingIntentRefresh());
    return rules;
  }

  /**
   * 上游 `HighlightRule.setsNothing()`：背景图、背景色、字色、下划线、字体、字重、斜体、
   * 字号偏移、四个间距全为默认值时，这条规则等于什么都没设。
   */
  private bubbleSetsNothing(rule: ReaderHighlightRule): boolean {
    const bgImage = rule.bgImage;
    const fontPath = rule.fontPath;
    const noBgImage = bgImage === undefined || bgImage === null || bgImage.length === 0;
    const noFont = fontPath === undefined || fontPath === null || fontPath.length === 0;
    return noBgImage &&
      (rule.bgColor === undefined || rule.bgColor === null) &&
      (rule.textColor === undefined || rule.textColor === null) &&
      rule.underlineMode === 0 &&
      noFont &&
      rule.fontWeight === 400 &&
      rule.isItalic !== true &&
      rule.fontSizeOffset === 0 &&
      (rule.letterSpacingBefore ?? 0) === 0 &&
      (rule.letterSpacingAfter ?? 0) === 0 &&
      (rule.lineSpacingTop ?? 0) === 0 &&
      (rule.lineSpacingBottom ?? 0) === 0;
  }

  private async confirmDelete(): Promise<void> {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    await BookCastStore.deleteCharacter(context, this.bookId, this.deleteTargetId, this.deleteTargetName);
    this.deleteVisible = false;
    this.onToast('已删除');
    this.dispatch(bookVoiceCastingIntentRefresh());
  }

  // ===== 头像 =====

  private pickAvatarLocal(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    this.avatarVisible = false;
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
      .catch(() => { this.onToast('选择图片失败'); });
  }

  private applyAvatarUrl(): void {
    const url = this.avatarUrlInput.trim();
    this.avatarVisible = false;
    if (url.length === 0) {
      return;
    }
    this.openCrop(url);
  }

  private editCurrentAvatar(): void {
    this.avatarVisible = false;
    const row = this.findRow(this.avatarTargetId);
    const current: string | undefined = row !== undefined ? row.avatarUri : undefined;
    if (current !== undefined && current.length > 0) {
      this.openCrop(current);
    }
  }

  private findRow(subjectId: string): VoiceCastingRow | undefined {
    const items = this.uiState.items;
    for (let index = 0; index < items.length; index++) {
      const row = items[index];
      if (row !== undefined && row.subjectId === subjectId) {
        return row;
      }
    }
    return undefined;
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
    this.cropVisible = true;
  }

  private readCropImageSize(sourceUri: string): void {
    const source = image.createImageSource(sourceUri);
    if (source === undefined) {
      return;
    }
    source.getImageInfo().then((info: image.ImageInfo) => {
      if (info.size.width > 0 && info.size.height > 0) {
        this.cropImageWidth = info.size.width;
        this.cropImageHeight = info.size.height;
      }
    }).catch(() => {}).finally(() => { source.release(); });
  }

  private applyCropGesture(zoomDelta: number, panX: number, panY: number): void {
    const sizePx = this.cropViewportSize;
    const newZoom = Math.min(CROP_ZOOM_MAX, Math.max(CROP_ZOOM_MIN, this.cropZoom * zoomDelta));
    const baseScale = Math.max(sizePx / this.cropImageWidth, sizePx / this.cropImageHeight);
    const maxOffsetX = Math.max(0, this.cropImageWidth * baseScale * newZoom - sizePx) / 2;
    const maxOffsetY = Math.max(0, this.cropImageHeight * baseScale * newZoom - sizePx) / 2;
    this.cropZoom = newZoom;
    this.cropOffsetX = Math.min(maxOffsetX, Math.max(-maxOffsetX, this.cropOffsetX + panX));
    this.cropOffsetY = Math.min(maxOffsetY, Math.max(-maxOffsetY, this.cropOffsetY + panY));
  }

  private async confirmCrop(): Promise<void> {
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
    const sourceUri = this.cropSourceUri;
    const isRemote = sourceUri.startsWith('http://') || sourceUri.startsWith('https://');
    try {
      const avatarUri = isRemote
        ? await CharacterAvatarStore.saveFromUrl(context, sourceUri, crop)
        : await CharacterAvatarStore.save(context, sourceUri, crop);
      const row = this.findRow(this.avatarTargetId);
      const previous: string | undefined = row !== undefined ? row.avatarUri : undefined;
      if (previous !== undefined && previous.length > 0 && previous !== avatarUri) {
        CharacterAvatarStore.delete(context, previous);
      }
      await this.commitAvatar(avatarUri);
    } catch (_) {
      this.onToast('头像处理失败');
    }
  }

  /**
   * 上游 `commitAvatar(avatarUri)`：`avatarTargetId ?: return` → 清 target → 关面板 → 发意图。
   *
   * 写档案与清理旧头像文件都由容器 `setAvatar` 负责（它还要 `reloadReaderChapter`），
   * 页面只把「给谁、换成什么」交出去。
   */
  private async commitAvatar(avatarUri: string): Promise<void> {
    const targetId = this.avatarTargetId;
    this.avatarTargetId = '';
    this.cropVisible = false;
    this.avatarVisible = false;
    if (targetId.length === 0) {
      return;
    }
    this.dispatch(bookVoiceCastingIntentSetAvatar(targetId, avatarUri));
  }

  // ===== 弹层候选 =====

  private optionItems(options: CastOption[]): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let index = 0; index < options.length; index++) {
      const option = options[index];
      if (option !== undefined) {
        items.push({ key: option.key, title: option.title });
      }
    }
    return items;
  }

  // ===== @Builder =====

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary })
        .rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
    .onClick(() => this.onBack());
  }

  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'recordVoiceOver', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('read_aloud_engines_and_voices'))
      .onClick(() => this.onOpenEngine());

      Stack() {
        AppGlyph({ name: 'profileRefresh', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('refresh'))
      .onClick(() => { this.dispatch(bookVoiceCastingIntentRefresh()); });
    }
  }

  @Builder
  avatarBlock(row: VoiceCastingRow) {
    Stack({ alignContent: Alignment.Center }) {
      if (row.avatarUri !== undefined && row.avatarUri.length > 0) {
        Image(row.avatarUri).width(44).height(44).borderRadius(22).objectFit(ImageFit.Cover)
      } else {
        AppGlyph({ name: this.avatarGlyphOf(row), glyphSize: 22, tint: this.themeColorOnSurfaceVariant })
      }
    }
    .width(44).height(44).borderRadius(22)
    .backgroundColor(this.themeColorSurfaceTertiary)
    .margin({ right: SPACE_12 });
  }

  @Builder
  chip(text: string) {
    Text(text)
      .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(8)
      .margin({ right: 6 });
  }

  @Builder
  cardBody(row: VoiceCastingRow) {
    Column() {
      Row() {
        this.avatarBlock(row);
        Column() {
          Row() {
            Text(this.titleOf(row))
              .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')

          if (row.description.length > 0) {
            Text(row.description)
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
              .margin({ top: 2 })
          }

          Row() {
            if (row.poolLabel.length > 0) {
              this.chip(row.poolLabel);
            }
            if (row.voiceEffect.length > 0) {
              this.chip(row.voiceEffect);
            }
          }
          .width('100%')
          .margin({ top: 2 })

          Text(this.subtitleOf(row))
            .fontSize(LABEL_MEDIUM).fontColor(this.subtitleColorOf(row))
            .maxLines(2)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1);
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.editingId === row.subjectId) {
        this.editPanel(row);
      }
    }
    .layoutWeight(1)
    .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_12, bottom: SPACE_12 })
    .alignItems(HorizontalAlign.Start);
  }

  @Builder
  fieldRow(label: string, value: string, popupKey: string) {
    Row() {
      Text(label)
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .layoutWeight(1)
      Text(value)
        .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .constraintSize({ maxWidth: '55%' })
      AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
        .margin({ left: 4 })
    }
    .width('100%')
    .padding({ left: SPACE_12, right: SPACE_12, top: 10, bottom: 10 })
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(12)
    .onClick(() => {
      if (popupKey === 'name') {
        this.nameMenuVisible = !this.nameMenuVisible;
      } else if (popupKey === 'pool') {
        this.poolMenuVisible = !this.poolMenuVisible;
      } else if (popupKey === 'voice') {
        this.voiceMenuVisible = !this.voiceMenuVisible;
      } else {
        this.effectMenuVisible = !this.effectMenuVisible;
      }
    })
    .bindPopup(popupKey === 'name' ? this.nameMenuVisible
      : (popupKey === 'pool' ? this.poolMenuVisible
        : (popupKey === 'voice' ? this.voiceMenuVisible : this.effectMenuVisible)), {
      builder: () => { this.optionPanel(popupKey); },
      placement: Placement.Bottom,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      width: 260,
      onStateChange: (event: PopupStateChangeParam) => {
        if (popupKey === 'name') {
          this.nameMenuVisible = event.isVisible;
        } else if (popupKey === 'pool') {
          this.poolMenuVisible = event.isVisible;
        } else if (popupKey === 'voice') {
          this.voiceMenuVisible = event.isVisible;
        } else {
          this.effectMenuVisible = event.isVisible;
        }
      }
    });
  }

  @Builder
  optionPanel(popupKey: string) {
    UiMenuPanel({
      items: this.optionItems(popupKey === 'name' ? this.nameOptions
        : (popupKey === 'pool' ? this.poolOptions
          : (popupKey === 'voice' ? this.voiceOptions : this.effectOptions))),
      panelWidth: 260,
      onSelect: (key: string): void => {
        if (popupKey === 'name') {
          this.pickName(key);
        } else if (popupKey === 'pool') {
          this.pickPool(key);
        } else if (popupKey === 'voice') {
          this.editVoiceId = key;
          this.voiceMenuVisible = false;
        } else {
          this.editEffect = key;
          this.effectMenuVisible = false;
        }
      }
    })
  }

  @Builder
  editPanel(row: VoiceCastingRow) {
    Column({ space: SPACE_8 }) {
      if (row.kind === CastingSubjectKind.CHARACTER) {
        DialogTextInput({
          initialText: this.editName,
          placeholder: '角色名',
          maxLines: 1,
          onValueChange: (value: string) => { this.editName = value; }
        })
        this.fieldRow('声音池', this.currentPoolLabel(), 'pool');
      }
      this.fieldRow('音色', this.currentVoiceLabel(), 'voice');
      if (row.kind === CastingSubjectKind.CHARACTER) {
        this.fieldRow('变声器', this.currentEffectLabel(), 'effect');
      }
      if (this.editError.length > 0) {
        Text(this.editError).fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
      Row({ space: SPACE_8 }) {
        Button('取消')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .height(40).layoutWeight(1).borderRadius(20)
          .onClick(() => {
            this.editingId = '';
            this.editError = '';
          })
        Button('保存')
          .fontSize(LABEL_MEDIUM).fontColor('#FFFFFF')
          .backgroundColor(this.themeColorAccent)
          .height(40).layoutWeight(1).borderRadius(20)
          .onClick(() => {
            if (row.kind === CastingSubjectKind.NARRATOR) {
              this.saveNarrator();
            } else {
              this.saveCharacter();
            }
          })
      }
      .width('100%')
      .margin({ top: SPACE_4 })
    }
    .width('100%')
    .margin({ top: SPACE_12 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  castingCard(row: VoiceCastingRow) {
    Column() {
      Row() {
        this.cardBody(row);
        if (row.kind === CastingSubjectKind.CHARACTER) {
          Stack() {
            AppGlyph({
              name: 'more',
              glyphSize: 20,
              tint: this.editingId === row.subjectId ? this.themeColorAccent : this.themeColorTextTertiary
            })
          }
          .width(36).height(36).borderRadius(18)
          .accessibilityText(Strings.get('more'))
          .bindMenu(this.rowMenuElements(row))
          .margin({ right: SPACE_4 })
        } else if (row.hasBinding && !row.voiceAvailable) {
          AppGlyph({ name: 'profileRunningWithErrors', glyphSize: 20, tint: '#E5484D' })
            .margin({ right: SPACE_4 })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .backgroundColor(this.cardColorOf(this.tierOf(row.role)))
    .borderRadius(16)
    .border({
      width: this.cardBorderWidthOf(this.tierOf(row.role)),
      color: this.cardBorderColorOf(this.tierOf(row.role))
    })
    .shadow({
      radius: this.dragging ? 8 : this.cardElevationOf(this.tierOf(row.role)),
      color: '#22000000', offsetX: 0, offsetY: 2
    })
    .onClick(() => {
      if (row.kind === CastingSubjectKind.CHARACTER) {
        if (this.editingId === row.subjectId) {
          this.editingId = '';
        } else {
          this.onOpenCharacterDetail(row.subjectId);
        }
      } else {
        if (this.editingId === row.subjectId) {
          this.editingId = '';
        } else {
          this.openEdit(row);
        }
      }
    })
  }

  @Builder
  avatarSheetContent() {
    Column({ space: SPACE_4 }) {
      if (this.avatarUrlMode) {
        TextInput({ text: this.avatarUrlInput, placeholder: Strings.get('character_avatar_url') })
          .height(48).borderRadius(12)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .fontColor(this.themeColorTextPrimary)
          .onChange((value: string) => { this.avatarUrlInput = value; })
        Row({ space: SPACE_8 }) {
          Button('取消')
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
            .backgroundColor(this.themeColorSurfaceTertiary)
            .height(40).layoutWeight(1).borderRadius(20)
            .onClick(() => { this.avatarUrlMode = false; })
          Button(Strings.get('dialog_confirm'))
            .fontSize(LABEL_MEDIUM).fontColor('#FFFFFF')
            .backgroundColor(this.themeColorAccent)
            .height(40).layoutWeight(1).borderRadius(20)
            .onClick(() => { this.applyAvatarUrl(); })
        }
        .width('100%')
      } else {
        this.avatarSourceRow('profileDownload', Strings.get('select_image'), AVATAR_SOURCE_PICK);
        this.avatarSourceRow('link', Strings.get('character_avatar_url'), AVATAR_SOURCE_URL);
        if (this.avatarHasCurrent) {
          this.avatarSourceRow('edit', Strings.get('character_avatar_edit'), AVATAR_SOURCE_EDIT);
        }
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  avatarSourceRow(icon: AppGlyphName, text: string, action: number) {
    Row({ space: SPACE_16 }) {
      AppGlyph({ name: icon, glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
      Text(text)
        .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
        .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ left: SPACE_16, right: SPACE_16, top: 14, bottom: 14 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      if (action === AVATAR_SOURCE_PICK) {
        this.pickAvatarLocal();
      } else if (action === AVATAR_SOURCE_URL) {
        this.avatarUrlMode = true;
      } else {
        this.editCurrentAvatar();
      }
    })
  }

  @Builder
  cropDialogContent() {
    Column({ space: SPACE_12 }) {
      Stack({ alignContent: Alignment.Center }) {
        Image(this.cropSourceUri)
          .width('100%').height('100%')
          .objectFit(ImageFit.Cover)
          .scale({ x: this.cropZoom, y: this.cropZoom })
          .translate({ x: this.cropOffsetX, y: this.cropOffsetY })
        Row()
          .width(CROP_VIEWPORT_MAX).height(CROP_VIEWPORT_MAX)
          .borderRadius(CROP_VIEWPORT_MAX / 2)
          .border({ width: 2, color: this.themeColorAccent })
      }
      .width('100%').height(CROP_VIEWPORT_MAX)
      .clip(true)
      .borderRadius(CROP_VIEWPORT_MAX / 2)
      .backgroundColor(this.themeColorSurfaceTertiary)
      .accessibilityLevel('no')
      .onAreaChange((_old: Area, next: Area) => {
        const side = Math.min(Number(next.width), Number(next.height));
        if (side > 0) {
          this.cropViewportSize = side;
        }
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
    // 单根：主体 + 五个常驻弹层 + 头像浮层。
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: Strings.get('book_voice_casting'),
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot(); },
          actions: () => { this.topBarActions(); }
        })

        // 项间距照上游 `LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp))`
        // （BookVoiceCastingScreen.kt:232-240），行距由列表统一给，卡片自己不加 margin。
        List({ space: SPACE_8 }) {
          ListItem() {
            Text(Strings.get('book_voice_casting_summary'))
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .width('100%')
              .padding({ bottom: SPACE_8 })
          }

          // 旁白卡（上游 `specialItems`：`kind != Character` 的那批，当前只有旁白一条，
          // 不可删除、无头像、无气泡）。位置固定在人物小节之前，与上游 `charOffset = 2 + specialItems.size` 对齐。
          ForEach(this.specialItemsOf(this.uiState.items), (row: VoiceCastingRow) => {
            ListItem() {
              this.castingCard(row)
            }
          }, (row: VoiceCastingRow) => `special-${row.subjectId}`)

          ListItem() {
            Text(Strings.get('book_characters'))
              .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
              .width('100%')
              .padding({ top: SPACE_12, bottom: SPACE_4 })
          }

          if (this.charactersOf(this.uiState.items).length === 0) {
            ListItem() {
              Text(Strings.get('character_empty_hint'))
                .fontSize(BODY_LARGE).fontColor(this.themeColorOnSurfaceVariant)
                .width('100%').textAlign(TextAlign.Center)
                .padding({ top: 24, bottom: 24 })
            }
          }

          ForEach(this.orderedCharacters(), (row: VoiceCastingRow) => {
            ListItem() {
              this.castingCard(row)
            }
            .onDragStart(() => {
              this.beginRowDrag(row.subjectId);
            })
          }, (row: VoiceCastingRow) => `cast-${row.subjectId}`)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .padding({ left: SPACE_16, right: SPACE_16, top: 24, bottom: SPACE_16 })
        .editMode(true)
        .onItemDragMove((_event: ItemDragInfo, _itemIndex: number, insertIndex: number) => {
          this.dragTargetIndex = insertIndex;
        })
        .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
          if (isSuccess) {
            this.commitRowDrop(insertIndex);
          } else {
            this.dragging = false;
            this.dragSourceIndex = -1;
            this.dragTargetIndex = -1;
          }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))

      AppAlertDialog({
        title: Strings.get('cast_delete_character'),
        text: `删除「${this.deleteTargetName}」及其全部分配？`,
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => { this.confirmDelete(); },
        onDismiss: () => { this.deleteVisible = false; }
      })
        .visibility(this.deleteVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('character_avatar_source'),
        confirmText: '关闭',
        dismissText: '',
        onConfirm: () => { this.avatarVisible = false; },
        onDismiss: () => { this.avatarVisible = false; },
        content: () => { this.avatarSheetContent(); }
      })
        .visibility(this.avatarVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('character_avatar_crop'),
        confirmText: Strings.get('dialog_confirm'),
        dismissText: '取消',
        onConfirm: () => { this.confirmCrop(); },
        onDismiss: () => { this.cropVisible = false; },
        content: () => { this.cropDialogContent(); }
      })
        .visibility(this.cropVisible ? Visibility.Visible : Visibility.None)

      // 气泡弹层：直接复用高亮规则面板的单条模式（上游 `CastBubbleSheet` 就是
      // `HighlightRuleEditSheet(showRuleInfo = false)`，保存时把规则序列化进 cast_characters）。
      if (this.bubbleVisible) {
        ReaderHighlightRuleSheet({
          rules: this.bubbleRules,
          chapterLength: 0,
          configNames: this.stateConfigNames(),
          currentConfigName: '',
          singleMode: true,
          showRuleInfo: false,
          onDismiss: () => { this.bubbleVisible = false; },
          onSave: (rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> => this.saveBubbleRules(rules)
        })
      }
    }
    .width('100%')
    .height('100%')
  }


  private indexOfRow(subjectId: string): number {
    const items = this.uiState.items;
    for (let index = 0; index < items.length; index++) {
      const row = items[index];
      if (row !== undefined && row.subjectId === subjectId) {
        return index;
      }
    }
    return -1;
  }
}
