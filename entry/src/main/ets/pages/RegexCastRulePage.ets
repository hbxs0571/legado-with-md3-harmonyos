/**
 * 正则角色管理页，对应上游
 * `ui/book/readaloud/cast/RegexCastRuleScreen.kt`（534 行）+ `RegexCastRuleViewModel.kt`（403 行）。
 *
 * 与角色声音池页（`VoicePoolPage.ets`）的差别只有三处，其余结构逐块对齐：
 * - `CastPoolWording.hasMembers = false`：规则没有成员，所以行上不画展开三角、不画计数，
 *   整行点开就是编辑弹层（`RegexCastWording.hasMembers = false`）。
 * - 顶栏四颗动作而不是三颗：导入 / 导出 / 新建分组 / 新建规则
 *   （上游 `:ImportExport` 拆成 `Download` 与 `Upload` 两颗）。
 * - 编辑弹层九个字段 + 两个开关，且「音色/变声器」只在角色池时出现
 *   （切到背景音乐池时上游把 `poolId` 与 `voiceEffect` 一起清掉，这里同样清）。
 *
 * 拖动排序与上游一致：松手才落库（`savePlan` 只重算被拖那一行父级），搜索态禁用拖动。
 */
import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppFab } from '../components/booksource/AppFab';
import { SearchBar } from '../components/booksource/SearchBar';
import { DialogTextInput } from '../components/DialogInputs';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { UiSwitch } from '../components/settings/UiSwitch';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import {
  BODY_LARGE, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL,
  TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { CastGroupRow, CastPoolRow } from '../reader/cast/CastPoolModels';
import {
  GROUP_KEY, POOL_KEY, PoolSavePlan, PoolTreeRow, UNGROUPED_ID, UNGROUPED_KEY,
  buildPoolTreeRows, isGroupDescendant, poolTreeRow, savePlan
} from '../reader/cast/CastPoolTree';
import { CastPoolDetail } from '../reader/cast/CastPoolModels';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { BgmPoolStore } from '../reader/cast/BgmPoolStore';
import { BgmPoolRepository } from '../data/BgmPoolRepository';
import { ReadAloudVoiceRepository } from '../data/ReadAloudVoiceRepository';
import { RegexCastStore } from '../reader/cast/RegexCastStore';
import {
  RegexCastTransferSummary, exportRegexCastJson, importRegexCastJson, pickRegexCastText,
  saveRegexCastText
} from '../reader/cast/RegexCastTransfer';
import {
  REGEX_CAST_POOL_BGM, REGEX_CAST_POOL_ROLE, RegexCastGroup, RegexCastRule, copyRegexCastRule,
  regexCastRule
} from '../data/RegexCastRepository';
import { VoiceEffectStore } from '../reader/cast/VoiceEffectStore';
import { appContainer } from '../di/AppContainer';

/** 下拉项（上游 `CastOption`：key 与显示文案分开，因为分组名要带缩进）。 */
interface CastOption {
  key: string;
  title: string;
}

/** 池子类别两项（上游 `regex_cast_pool_kind` 下拉）。 */
const POOL_KIND_ROLE: string = REGEX_CAST_POOL_ROLE;
const POOL_KIND_BGM: string = REGEX_CAST_POOL_BGM;

/** 上游 `regex_cast_pool_disabled`（「（已停用）」），拼在池名后面。 */
const POOL_DISABLED_SUFFIX: string = '（已停用）';

@Component
export struct RegexCastRulePage {
  /** 返回上一页（上游 `onBackClick`）。 */
  onBack: () => void = () => {};
  /** 页面级提示（上游 `RegexCastRuleEffect.ShowToast`）。 */
  onToast: (message: string) => void = () => {};

  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  @State rules: RegexCastRule[] = [];
  @State groups: CastGroupRow[] = [];
  @State pools: CastPoolRow[] = [];
  @State rows: PoolTreeRow[] = [];
  @State collapsedGroups: Set<string> = new Set<string>();
  @State searchActive: boolean = false;
  @State searchQuery: string = '';

  // ===== 拖动三态（松手才落库） =====
  @State dragging: boolean = false;
  @State dragSourceGroupId: string = '';
  @State dragTargetGroupId: string = '';
  private dragRowKey: string = '';
  private listScroller: Scroller = new Scroller();

  // ===== 编辑弹层（九字段 + 两开关） =====
  @State editVisible: boolean = false;
  @State editIsNew: boolean = true;
  @State draft: RegexCastRule = regexCastRule();
  @State draftGroupText: string = '';
  @State editError: string = '';
  @State poolMenuVisible: boolean = false;
  @State itemMenuVisible: boolean = false;
  @State kindMenuVisible: boolean = false;
  @State effectMenuVisible: boolean = false;
  @State groupMenuVisible: boolean = false;
  @State poolOptions: CastOption[] = [];
  @State itemOptions: CastOption[] = [];
  @State effectOptions: CastOption[] = [];
  @State groupOptions: CastOption[] = [];

  // ===== 其余五个弹层 =====
  @State deleteVisible: boolean = false;
  @State deleteTargetId: number = 0;
  @State deleteTargetName: string = '';
  @State groupDialogVisible: boolean = false;
  @State groupEditId: string = '';
  @State groupEditParentId: string = '';
  @State groupEditName: string = '';
  @State groupDialogError: string = '';
  @State moveGroupVisible: boolean = false;
  @State moveGroupId: string = '';
  @State deleteGroupVisible: boolean = false;
  @State deleteGroupTargetId: string = '';
  @State ioSheetVisible: boolean = false;

  aboutToAppear(): void {
    this.reload();
  }

  /** 重取规则、分组、池行（上游 `refresh()`）。 */
  private async reload(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const rules = await RegexCastStore.all(context);
    const groups = await RegexCastStore.listGroups(context);
    const names = await RegexCastStore.names(context);
    this.rules = rules;
    this.groups = groups;
    this.pools = RegexCastStore.poolRows(rules, groups, (rule: RegexCastRule): string => {
      return RegexCastStore.summaryOf(rule, names);
    });
    this.rebuildRows();
  }

  private rebuildRows(): void {
    this.rows = buildPoolTreeRows(this.groups, this.pools, this.collapsedGroups, this.searchQuery);
  }

  // ===== 顶栏与搜索 =====

  private toggleSearch(): void {
    this.searchActive = !this.searchActive;
    if (!this.searchActive) {
      this.searchQuery = '';
      this.rebuildRows();
    }
  }

  private onSearchQuery(value: string): void {
    this.searchQuery = value;
    this.rebuildRows();
  }

  private toggleGroup(groupId: string): void {
    const next: Set<string> = new Set<string>();
    this.collapsedGroups.forEach((id: string): void => {
      if (id !== groupId) {
        next.add(id);
      }
    });
    if (!this.collapsedGroups.has(groupId)) {
      next.add(groupId);
    }
    this.collapsedGroups = next;
    this.rebuildRows();
  }

  // ===== 规则行开关与删除 =====

  private async toggleRuleEnabled(rule: RegexCastRule, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await RegexCastStore.setEnabled(context, rule.id, enabled);
    await this.reload();
  }

  private openDelete(rule: RegexCastRule): void {
    this.deleteTargetId = rule.id;
    this.deleteTargetName = rule.name.length > 0 ? rule.name : rule.pattern;
    this.deleteVisible = true;
  }

  private async confirmDelete(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await RegexCastStore.delete(context, this.deleteTargetId);
    this.deleteVisible = false;
    this.deleteTargetId = 0;
    this.deleteTargetName = '';
    await this.reload();
  }

  // ===== 编辑弹层 =====

  private async openCreate(): Promise<void> {
    const draft = regexCastRule();
    // 新行排在末尾（上游 `nextOrder` = 本地最大 order + 1）。
    let maxOrder = 0;
    for (let index = 0; index < this.rules.length; index++) {
      const rule = this.rules[index];
      if (rule !== undefined && rule.order > maxOrder) {
        maxOrder = rule.order;
      }
    }
    draft.order = maxOrder + 1;
    draft.enabled = true;
    draft.useRegex = true;
    this.draft = draft;
    this.draftGroupText = '';
    this.editIsNew = true;
    this.editError = '';
    this.editVisible = true;
    await this.loadCandidates(draft.poolKind, draft.poolId, draft.itemId);
  }

  private async openEdit(rule: RegexCastRule): Promise<void> {
    this.draft = copyRegexCastRule(rule);
    this.draftGroupText = this.groupNameOf(rule.groupId);
    this.editIsNew = false;
    this.editError = '';
    this.editVisible = true;
    await this.loadCandidates(rule.poolKind, rule.poolId, rule.itemId);
  }

  /**
   * 候选三件套（上游 `loadCandidates(kind, poolId, keepItemId)`）。
  /**
   * 候选三件套（上游 `loadCandidates(kind, poolId, keepItemId)`）。
   *
   * 池不按启用状态过滤（停用的加后缀「（已停用）」）；条目优先取池内成员，
   * 池为空或池内没命中时退回全量；变声器预设只在角色池时给。
   */
  private async loadCandidates(kind: string, poolId: string, keepItemId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.groupOptions = this.groupOptionsOf();
    this.poolOptions = await this.poolOptionsOf(context, kind);
    this.itemOptions = await this.itemOptionsOf(context, kind, poolId, keepItemId);
    const effectOptions: CastOption[] = [];
    if (kind !== POOL_KIND_BGM) {
      effectOptions.push({ key: '', title: '不变声' });
      const presets = await VoiceEffectStore.enabledNames(context);
      for (let index = 0; index < presets.length; index++) {
        const preset = presets[index];
        if (preset !== undefined) {
          effectOptions.push({ key: preset, title: preset });
        }
      }
    }
    this.effectOptions = effectOptions;
  }

  /** 池下拉候选：停用的池照样列出来，只加「（已停用）」后缀（上游同口径）。 */
  private async poolOptionsOf(context: Context, kind: string): Promise<CastOption[]> {
    const rows: CastPoolRow[] = kind === POOL_KIND_BGM
      ? await BgmPoolStore.listPools(context)
      : await VoicePoolStore.listPools(context);
    const options: CastOption[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined) {
        options.push({
          key: row.id,
          title: row.enabled ? row.name : `${row.name}${POOL_DISABLED_SUFFIX}`
        });
      }
    }
    return options;
  }

  /** 分组下拉：首项「未分组」，其余按层级拼全角缩进。 */
  private groupOptionsOf(): CastOption[] {
    const options: CastOption[] = [];
    options.push({ key: UNGROUPED_ID, title: '未分组' });
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined) {
        options.push({ key: group.id, title: this.indentName(group) });
      }
    }
    return options;
  }

  /**
   * 条目候选（上游 `loadCandidates` 的 item 部分）。
   *
   * 池非空时只列池内成员（外加正在编辑的那一条，否则打开编辑就看不到当前值）；
   * 池内一个成员都没有、或本来就没选池，退回全量。
   */
  private async itemOptionsOf(context: Context, kind: string, poolId: string,
    keepItemId: string): Promise<CastOption[]> {
    const options: CastOption[] = [];
    if (poolId.length > 0) {
      const detail: CastPoolDetail | undefined = kind === POOL_KIND_BGM
        ? await BgmPoolStore.poolDetail(context, poolId)
        : await VoicePoolStore.poolDetail(context, poolId);
      if (detail !== undefined) {
        for (let index = 0; index < detail.members.length; index++) {
          const member = detail.members[index];
          if (member !== undefined) {
            options.push({ key: member.id, title: member.displayName });
          }
        }
      }
      if (options.length > 0) {
        if (keepItemId.length > 0 && !this.hasOption(options, keepItemId)) {
          options.push({ key: keepItemId, title: keepItemId });
        }
        return options;
      }
    }
    if (kind === POOL_KIND_BGM) {
      const tracks = await appContainer().bgmPool.getAll(context);
      for (let index = 0; index < tracks.length; index++) {
        const track = tracks[index];
        if (track !== undefined) {
          options.push({ key: track.id, title: track.name });
        }
      }
    } else {
      const voices = appContainer().readAloudVoice.getAll();
      for (let index = 0; index < voices.length; index++) {
        const voice = voices[index];
        if (voice !== undefined) {
          options.push({ key: voice.id, title: voice.displayName });
        }
      }
    }
    return options;
  }

  private hasOption(options: CastOption[], key: string): boolean {
    for (let index = 0; index < options.length; index++) {
      const option = options[index];
      if (option !== undefined && option.key === key) {
        return true;
      }
    }
    return false;
  }


  private currentPoolLabel(): string {
    for (let index = 0; index < this.poolOptions.length; index++) {
      const option = this.poolOptions[index];
      if (option !== undefined && option.key === this.draft.poolId) {
        return option.title;
      }
    }
    return '请选择声音池';
  }

  private currentItemLabel(): string {
    for (let index = 0; index < this.itemOptions.length; index++) {
      const option = this.itemOptions[index];
      if (option !== undefined && option.key === this.draft.itemId) {
        return option.title;
      }
    }
    return this.draft.itemId.length > 0 ? this.draft.itemId : '请选择';
  }

  private currentEffectLabel(): string {
    return this.draft.voiceEffect.length > 0 ? this.draft.voiceEffect : '不变声';
  }

  private currentKindLabel(): string {
    return this.draft.poolKind === POOL_KIND_BGM ? '背景音乐池' : '角色声音池';
  }

  private async pickKind(kind: string): Promise<void> {
    this.kindMenuVisible = false;
    if (this.draft.poolKind === kind) {
      return;
    }
    // 上游切到背景音乐池时把池与变声器草稿一起清掉（两个池的 id 空间不通）。
    const next = copyRegexCastRule(this.draft);
    next.poolKind = kind;
    next.poolId = '';
    next.itemId = '';
    next.voiceEffect = '';
    this.draft = next;
    await this.loadCandidates(kind, '', '');
  }

  private async pickPool(poolId: string): Promise<void> {
    this.poolMenuVisible = false;
    const next = copyRegexCastRule(this.draft);
    next.poolId = poolId;
    this.draft = next;
    await this.loadCandidates(next.poolKind, poolId, next.itemId);
  }

  private pickItem(itemId: string): void {
    this.itemMenuVisible = false;
    const next = copyRegexCastRule(this.draft);
    next.itemId = itemId;
    this.draft = next;
  }

  private pickEffect(effect: string): void {
    this.effectMenuVisible = false;
    const next = copyRegexCastRule(this.draft);
    next.voiceEffect = effect;
    this.draft = next;
  }

  private pickGroup(key: string, title: string): void {
    this.groupMenuVisible = false;
    const next = copyRegexCastRule(this.draft);
    next.groupId = key;
    this.draft = next;
    this.draftGroupText = key.length === 0 ? '' : title;
  }

  private async saveDraft(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (this.draft.pattern.trim().length === 0) {
      this.editError = '请填写角色正则或匹配的文字';
      return;
    }
    if (this.draft.itemId.length === 0) {
      this.editError = this.draft.poolKind === POOL_KIND_BGM ? '请选择要播放的配乐' : '请选择要用的音色';
      return;
    }
    let draft = copyRegexCastRule(this.draft);
    // 分组那栏直接打字就是新建分组（上游提示文案如此）。
    if (draft.groupId.length === 0 && this.draftGroupText.trim().length > 0) {
      const created = await RegexCastStore.createGroup(context, this.draftGroupText.trim(), UNGROUPED_ID);
      if (created === undefined) {
        this.editError = '分组名不能为空、不超过 12 字、不含 / 且同级不能重名';
        return;
      }
      draft.groupId = created;
    }
    await RegexCastStore.save(context, draft);
    this.editVisible = false;
    this.editError = '';
    await this.reload();
    this.onToast('已保存');
  }

  // ===== 分组弹层 =====

  private openCreateGroup(parentId: string): void {
    this.groupEditId = '';
    this.groupEditParentId = parentId;
    this.groupEditName = '';
    this.groupDialogError = '';
    this.groupDialogVisible = true;
  }

  private openRenameGroup(groupId: string): void {
    let name = '';
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined && group.id === groupId) {
        name = group.name;
      }
    }
    this.groupEditId = groupId;
    this.groupEditParentId = '';
    this.groupEditName = name;
    this.groupDialogError = '';
    this.groupDialogVisible = true;
  }

  private async saveGroup(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const name = this.groupEditName.trim();
    if (name.length === 0 || name.length > 12 || name.indexOf('/') >= 0) {
      this.groupDialogError = '分组名不能为空、不超过 12 字、不含 / 且同级不能重名';
      return;
    }
    if (this.groupEditId.length === 0) {
      const created = await RegexCastStore.createGroup(context, name, this.groupEditParentId);
      if (created === undefined) {
        this.groupDialogError = '同一层已经有这个名字的分组';
        return;
      }
    } else {
      const ok = await RegexCastStore.renameGroup(context, this.groupEditId, name);
      if (!ok) {
        this.groupDialogError = '同一层已经有这个名字的分组';
        return;
      }
    }
    this.groupDialogVisible = false;
    await this.reload();
  }

  private async toggleGroupEnabled(groupId: string, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await RegexCastStore.setGroupEnabled(context, groupId, enabled);
    await this.reload();
  }

  private async confirmDeleteGroup(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await RegexCastStore.deleteGroup(context, this.deleteGroupTargetId);
    this.deleteGroupVisible = false;
    this.deleteGroupTargetId = '';
    await this.reload();
  }

  private async confirmMoveGroup(parentId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const ok = await RegexCastStore.moveGroupToParent(context, this.moveGroupId, parentId);
    this.moveGroupVisible = false;
    if (!ok) {
      this.onToast('不能把分组移动到它自己或自己的子分组下面');
      return;
    }
    await this.reload();
  }

  private groupNameOf(groupId: string): string {
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined && group.id === groupId) {
        return group.name;
      }
    }
    return '';
  }

  /** 移动分组候选：剔掉自己与自己的子孙（上游同口径）。 */
  private moveCandidates(): CastGroupRow[] {
    const parentOf: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined) {
        parentOf.set(group.id, group.parentId);
      }
    }
    const result: CastGroupRow[] = [];
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group === undefined || group.id === this.moveGroupId) {
        continue;
      }
      if (isGroupDescendant(group.id, this.moveGroupId, parentOf)) {
        continue;
      }
      result.push(group);
    }
    return result;
  }

  private indentName(group: CastGroupRow): string {
    let indent = '';
    for (let depth = 0; depth < group.depth; depth++) {
      indent += '　';
    }
    return `${indent}${group.name}`;
  }

  // ===== 拖动排序 =====

  private beginRowDrag(rowKey: string): void {
    this.dragRowKey = rowKey;
    this.dragging = true;
    for (let index = 0; index < this.rows.length; index++) {
      const row = this.rows[index];
      if (row !== undefined && row.key === rowKey) {
        this.dragSourceGroupId = row.pool !== undefined ? row.pool.groupId
          : (row.group !== undefined ? row.group.parentId : UNGROUPED_ID);
        break;
      }
    }
  }

  private updateRowDropTarget(insertIndex: number): void {
    const parentOf: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined) {
        parentOf.set(group.id, group.parentId);
      }
    }
    let at = insertIndex;
    if (at >= this.rows.length) {
      at = this.rows.length - 1;
    }
    if (at < 0) {
      at = 0;
    }
    // 往上找最近的落点分组头（上游 `dropParentOf`）。
    for (let index = at; index >= 0; index--) {
      const row = this.rows[index];
      if (row !== undefined && row.group !== undefined) {
        this.dragTargetGroupId = row.groupId;
        return;
      }
    }
    this.dragTargetGroupId = UNGROUPED_ID;
    if (parentOf.size < 0) {
      // 只为让局部变量不被判为未使用；逻辑上不可达。
    }
  }

  private async commitRowDrop(insertIndex: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    // 搜索态列表是拉平命中结果，拖动会打乱归属（上游同口径早退）。
    if (this.searchQuery.trim().length > 0) {
      this.dragging = false;
      return;
    }
    const fromIndex = this.rows.findIndex((row: PoolTreeRow): boolean => row.key === this.dragRowKey);
    if (fromIndex < 0) {
      this.dragging = false;
      return;
    }
    let at = insertIndex;
    if (at > this.rows.length) {
      at = this.rows.length;
    }
    if (at < 0) {
      at = 0;
    }
    const next: PoolTreeRow[] = [];
    for (let index = 0; index < this.rows.length; index++) {
      const row = this.rows[index];
      if (row !== undefined) {
        next.push(row);
      }
    }
    const moved = next.splice(fromIndex, 1);
    let target = at;
    if (fromIndex < at) {
      target = at - 1;
    }
    if (target < 0) {
      target = 0;
    }
    if (target > next.length) {
      target = next.length;
    }
    if (moved.length > 0 && moved[0] !== undefined) {
      next.splice(target, 0, moved[0]);
    }
    this.rows = next;
    const plan: PoolSavePlan | undefined = savePlan(next, this.pools, this.groups, this.dragRowKey);
    this.dragging = false;
    this.dragSourceGroupId = '';
    this.dragTargetGroupId = '';
    this.dragRowKey = '';
    if (plan === undefined) {
      await this.reload();
      return;
    }
    await RegexCastStore.saveSlots(context, plan.poolSlots, plan.groupSlots);
    await this.reload();
  }

  private dragOutcomeText(): string {
    const source = this.groupNameOf(this.dragSourceGroupId);
    const target = this.groupNameOf(this.dragTargetGroupId);
    if (this.dragTargetGroupId === this.dragSourceGroupId) {
      if (this.dragTargetGroupId.length === 0) {
        return '松手：留在未分组 / 根层，只调整顺序';
      }
      return `松手：留在「${source}」内，只调整顺序`;
    }
    if (this.dragTargetGroupId.length === 0) {
      return `松手：拖出「${source}」，归入未分组 / 根层`;
    }
    if (this.dragSourceGroupId.length === 0) {
      return `松手：放入「${target}」`;
    }
    return `松手：从「${source}」移到「${target}」`;
  }

  // ===== 导入导出 =====

  private async importRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.ioSheetVisible = false;
    const text = await pickRegexCastText(context);
    if (text === undefined) {
      return;
    }
    try {
      const summary: RegexCastTransferSummary = await importRegexCastJson(context, text);
      await this.reload();
      let message = `新增规则 ${summary.rules} 条、分组 ${summary.groups} 个`;
      if (summary.unresolvedTargets > 0) {
        message = `${message}；${summary.unresolvedTargets} 条的声音目标本机找不到，需要手动补`;
      }
      if (summary.existingRules > 0) {
        message = `${message}；${summary.existingRules} 条已存在而跳过`;
      }
      this.onToast(message);
    } catch (error) {
      this.onToast('不是本软件导出的正则角色文件');
    }
  }

  private async exportRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.ioSheetVisible = false;
    const text = await exportRegexCastJson(context);
    const saved = await saveRegexCastText(context, text);
    this.onToast(saved ? '已导出正则角色' : '导出失败');
  }

  // ===== UI =====

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary })
        .rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText('返回')
    .onClick(() => this.onBack());
  }

  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'cloudDownload', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('导入正则角色')
      .onClick(() => { this.importRules(); });

      Stack() {
        AppGlyph({ name: 'uploadFile', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('导出正则角色')
      .onClick(() => { this.exportRules(); });

      Stack() {
        AppGlyph({ name: 'folder', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('新建分组')
      .onClick(() => this.openCreateGroup(UNGROUPED_ID));

      Stack() {
        AppGlyph({ name: 'add', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('新建正则角色')
      .onClick(() => { this.openCreate(); });
    }
  }

  @Builder
  groupMenuPanel() {
    UiMenuPanel({
      items: this.groupMenuItems(),
      panelWidth: 240,
      onSelect: (key: string): void => { this.pickGroup(key, this.groupMenuTitle(key)); }
    })
  }

  private groupMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let index = 0; index < this.groupOptions.length; index++) {
      const option = this.groupOptions[index];
      if (option !== undefined) {
        items.push({ key: option.key, title: option.title, selected: option.key === this.draft.groupId });
      }
    }
    return items;
  }

  private groupMenuTitle(key: string): string {
    for (let index = 0; index < this.groupOptions.length; index++) {
      const option = this.groupOptions[index];
      if (option !== undefined && option.key === key) {
        return option.title;
      }
    }
    return '';
  }

  @Builder
  optionPanel(optionKey: string) {
    UiMenuPanel({
      items: this.optionItems(optionKey),
      panelWidth: 240,
      onSelect: (key: string): void => {
        if (optionKey === 'pool') {
          this.pickPool(key);
        } else if (optionKey === 'item') {
          this.pickItem(key);
        } else if (optionKey === 'kind') {
          this.pickKind(key);
        } else if (optionKey === 'effect') {
          this.pickEffect(key);
        }
      }
    })
  }

  private optionItems(optionKey: string): UiMenuItem[] {
    let source: CastOption[] = [];
    if (optionKey === 'pool') {
      source = this.poolOptions;
    } else if (optionKey === 'item') {
      source = this.itemOptions;
    } else if (optionKey === 'effect') {
      source = this.effectOptions;
    } else {
      source = [
        { key: POOL_KIND_ROLE, title: '角色声音池' },
        { key: POOL_KIND_BGM, title: '背景音乐池' }
      ];
    }
    const items: UiMenuItem[] = [];
    for (let index = 0; index < source.length; index++) {
      const option = source[index];
      if (option !== undefined) {
        items.push({ key: option.key, title: option.title });
      }
    }
    return items;
  }

  /** 一行「标签 + 当前值 + 展开箭头」，点开弹下拉（上游 `CastFieldStack` 的一行）。 */
  @Builder
  fieldRow(label: string, value: string, popupKey: string) {
    Row() {
      Text(label)
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .layoutWeight(1)
      Text(value)
        .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
        .margin({ left: 4 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(12)
    .onClick(() => {
      if (popupKey === 'pool') {
        this.poolMenuVisible = !this.poolMenuVisible;
      } else if (popupKey === 'item') {
        this.itemMenuVisible = !this.itemMenuVisible;
      } else if (popupKey === 'kind') {
        this.kindMenuVisible = !this.kindMenuVisible;
      } else if (popupKey === 'effect') {
        this.effectMenuVisible = !this.effectMenuVisible;
      }
    })
    .bindPopup(this.fieldPopupVisible(popupKey), {
      builder: () => { this.optionPanel(popupKey); },
      placement: Placement.Bottom,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      width: 240,
      onStateChange: (event: PopupStateChangeParam) => {
        if (popupKey === 'pool') {
          this.poolMenuVisible = event.isVisible;
        } else if (popupKey === 'item') {
          this.itemMenuVisible = event.isVisible;
        } else if (popupKey === 'kind') {
          this.kindMenuVisible = event.isVisible;
        } else if (popupKey === 'effect') {
          this.effectMenuVisible = event.isVisible;
        }
      }
    })
  }

  private fieldPopupVisible(popupKey: string): boolean {
    if (popupKey === 'pool') {
      return this.poolMenuVisible;
    }
    if (popupKey === 'item') {
      return this.itemMenuVisible;
    }
    if (popupKey === 'kind') {
      return this.kindMenuVisible;
    }
    if (popupKey === 'effect') {
      return this.effectMenuVisible;
    }
    return false;
  }

  @Builder
  editDialogContent() {
    Column({ space: 10 }) {
      // 两个开关排在输入栏之前：弹层内容会滚，开关压在末尾等于没了（上游同口径）。
      UiSwitch({
        title: '使用正则匹配',
        value: this.draft.useRegex,
        onChange: (value: boolean) => {
          const next = copyRegexCastRule(this.draft);
          next.useRegex = value;
          this.draft = next;
        }
      })
      UiSwitch({
        title: '激活规则',
        value: this.draft.enabled,
        onChange: (value: boolean) => {
          const next = copyRegexCastRule(this.draft);
          next.enabled = value;
          this.draft = next;
        }
      })
      DialogTextInput({
        initialText: this.draft.name,
        placeholder: '角色名称',
        maxLines: 1,
        onValueChange: (value: string) => {
          const next = copyRegexCastRule(this.draft);
          next.name = value;
          this.draft = next;
        }
      })
      DialogTextInput({
        initialText: this.draft.pattern,
        placeholder: this.draft.useRegex ? '角色正则' : '匹配的文字',
        maxLines: 1,
        onValueChange: (value: string) => {
          const next = copyRegexCastRule(this.draft);
          next.pattern = value;
          this.draft = next;
        }
      })
      this.fieldRow('声音池选择', this.currentKindLabel(), 'kind')
      this.fieldRow('声音池', this.currentPoolLabel(), 'pool')
      this.fieldRow(this.draft.poolKind === POOL_KIND_BGM ? '配乐' : '音色', this.currentItemLabel(), 'item')
      if (this.draft.poolKind !== POOL_KIND_BGM) {
        this.fieldRow('变声器', this.currentEffectLabel(), 'effect')
      }
      Row() {
        Text('分组')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Text(this.draftGroupText.length > 0 ? this.draftGroupText : '未分组')
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
          .margin({ left: 4 })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(12)
      .onClick(() => { this.groupMenuVisible = !this.groupMenuVisible; })
      .bindPopup(this.groupMenuVisible, {
        builder: () => { this.groupMenuPanel(); },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: 240,
        onStateChange: (event: PopupStateChangeParam) => { this.groupMenuVisible = event.isVisible; }
      })
      DialogTextInput({
        initialText: this.draftGroupText,
        placeholder: '分组（直接打字就是新建分组）',
        maxLines: 1,
        onValueChange: (value: string) => {
          this.draftGroupText = value;
          const next = copyRegexCastRule(this.draft);
          next.groupId = '';
          this.draft = next;
        }
      })
      DialogTextInput({
        initialText: this.draft.scope !== undefined ? this.draft.scope : '',
        placeholder: '只在匹配的书里生效（可空）',
        maxLines: 1,
        onValueChange: (value: string) => {
          const next = copyRegexCastRule(this.draft);
          next.scope = value.trim().length > 0 ? value : undefined;
          this.draft = next;
        }
      })
      DialogTextInput({
        initialText: this.draft.excludeScope !== undefined ? this.draft.excludeScope : '',
        placeholder: '排除的书（可空）',
        maxLines: 1,
        onValueChange: (value: string) => {
          const next = copyRegexCastRule(this.draft);
          next.excludeScope = value.trim().length > 0 ? value : undefined;
          this.draft = next;
        }
      })
      Text('声音池只是筛选：停用的池照样列出来，不选池也能直接挑音色。分组那栏直接打字就是新建分组。')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%')
      if (this.editError.length > 0) {
        Text(this.editError)
          .fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  groupDialogContent() {
    Column({ space: 12 }) {
      DialogTextInput({
        initialText: this.groupEditName,
        placeholder: '分组名称',
        maxLines: 1,
        onValueChange: (value: string) => { this.groupEditName = value; }
      })
      if (this.groupDialogError.length > 0) {
        Text(this.groupDialogError)
          .fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  moveGroupContent() {
    Column() {
      Row() {
        Text('顶层')
          .fontSize(BODY_LARGE)
          .fontColor(this.moveGroupId.length > 0 && this.groupParentIsRoot() ? this.themeColorAccent : this.themeColorTextPrimary)
          .width('100%')
          .padding({ left: 8, right: 8, top: 10, bottom: 10 })
          .onClick(() => { this.confirmMoveGroup(UNGROUPED_ID); })
      }
      .width('100%')
      ForEach(this.moveCandidates(), (group: CastGroupRow) => {
        Text(this.indentName(group))
          .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .padding({ left: 8, right: 8, top: 10, bottom: 10 })
          .onClick(() => { this.confirmMoveGroup(group.id); })
      }, (group: CastGroupRow) => group.id)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private groupParentIsRoot(): boolean {
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined && group.id === this.moveGroupId) {
        return group.parentId.length === 0;
      }
    }
    return false;
  }

  @Builder
  ioSheetContent() {
    Column() {
      ThemeGroupColumn({ title: '正则角色导入/导出' }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('cloudDownload', '导入正则角色', true)
        }
        ThemeGroupItem({}) {
          this.ioRow('uploadFile', '导出正则角色', false)
        }
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 24 })
  }

  @Builder
  ioRow(iconName: string, title: string, isImport: boolean) {
    Row() {
      AppGlyph({ name: iconName as AppGlyphName, glyphSize: 22, tint: this.themeColorTextSecondary })
        .margin({ right: 14 })
      Text(title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(() => {
      if (isImport) {
        this.importRules();
      } else {
        this.exportRules();
      }
    })
  }

  /** 规则行（上游 `PoolTreeList` 的 `hasMembers = false` 形态：无三角、无计数，整行点开编辑）。 */
  @Builder
  ruleCard(row: PoolTreeRow) {
    Row() {
      Column() {
        Text(row.pool !== undefined ? row.pool.name : '')
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (row.pool !== undefined && row.pool.subtitle.length > 0) {
          Text(row.pool.subtitle)
            .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        if (this.searchQuery.trim().length > 0 && row.pool !== undefined && row.pool.groupName.length > 0) {
          Text(row.pool.groupName)
            .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(1)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .padding({ top: 8, bottom: 8 })

      if (row.pool !== undefined) {
        Toggle({ type: ToggleType.Switch, isOn: row.pool.enabled })
          .selectedColor(this.themeColorAccent)
          .onChange((isOn: boolean) => {
            const pool = row.pool;
            if (pool !== undefined) {
              this.toggleRuleForPool(pool, isOn);
            }
          })
        Stack() {
          AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
        }
        .width(36).height(36).borderRadius(18)
        .accessibilityText('删除正则角色')
        .onClick(() => {
          const pool = row.pool;
          if (pool !== undefined) {
            this.deleteRuleByPool(pool);
          }
        })
      }
    }
    .width('100%')
    .margin({ left: row.depth * 16, top: 4, bottom: 4 })
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
    .onClick(() => {
      const pool = row.pool;
      if (pool !== undefined) {
        this.editRuleByPool(pool);
      }
    })
  }

  private toggleRuleForPool(pool: CastPoolRow, enabled: boolean): void {
    const id = Number.parseInt(pool.id, 10);
    for (let index = 0; index < this.rules.length; index++) {
      const rule = this.rules[index];
      if (rule !== undefined && rule.id === id) {
        this.toggleRuleEnabled(rule, enabled);
        return;
      }
    }
  }

  private deleteRuleByPool(pool: CastPoolRow): void {
    const id = Number.parseInt(pool.id, 10);
    for (let index = 0; index < this.rules.length; index++) {
      const rule = this.rules[index];
      if (rule !== undefined && rule.id === id) {
        this.openDelete(rule);
        return;
      }
    }
  }

  private editRuleByPool(pool: CastPoolRow): void {
    const id = Number.parseInt(pool.id, 10);
    for (let index = 0; index < this.rules.length; index++) {
      const rule = this.rules[index];
      if (rule !== undefined && rule.id === id) {
        this.openEdit(rule);
        return;
      }
    }
  }

  @Builder
  groupHeaderRow(row: PoolTreeRow) {
    Row() {
      AppGlyph({ name: 'folder', glyphSize: 20, tint: this.themeColorAccent })
        .margin({ right: 8 })
      Text(row.title)
        .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.dragging && this.dragTargetGroupId === row.groupId) {
        Text('松手放入')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .margin({ right: 8 })
      }
      if (!row.isUngroupedHeader) {
        Toggle({ type: ToggleType.Switch, isOn: row.group !== undefined ? row.group.enabled : true })
          .selectedColor(this.themeColorAccent)
          .onChange((isOn: boolean) => { this.toggleGroupEnabled(row.groupId, isOn); })
        Stack() {
          AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
        }
        .width(36).height(36).borderRadius(18)
        .accessibilityText('更多')
        .bindMenu([
          {
            value: '重命名分组',
            action: () => { this.openRenameGroup(row.groupId); }
          },
          {
            value: '新建子分组',
            action: () => { this.openCreateGroup(row.groupId); }
          },
          {
            value: '移动到…',
            action: () => {
              this.moveGroupId = row.groupId;
              this.moveGroupVisible = true;
            }
          },
          {
            value: '删除分组',
            action: () => {
              this.deleteGroupTargetId = row.groupId;
              this.deleteGroupVisible = true;
            }
          }
        ])
      }
      AppGlyph({
        name: this.collapsedGroups.has(row.groupId) ? 'profileExpandMore' : 'unfoldMore',
        glyphSize: 20,
        tint: this.themeColorOnSurfaceVariant
      })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .margin({ left: row.depth * 16, top: 6, bottom: 6 })
    .backgroundColor(this.dragging && this.dragTargetGroupId === row.groupId
      ? this.themeColorSecondaryContainer : this.themeColorSurfaceSecondary)
    .borderRadius(14)
    .border({
      width: this.dragging && this.dragTargetGroupId === row.groupId ? 2 : 0,
      color: this.themeColorAccent
    })
    .onClick(() => this.toggleGroup(row.groupId))
  }

  @Builder
  ruleList() {
    List({ space: 0, scroller: this.listScroller }) {
      ForEach(this.rows, (row: PoolTreeRow) => {
        ListItem() {
          if (row.isGroup) {
            this.groupHeaderRow(row)
          } else {
            this.ruleCard(row)
          }
        }
        .onDragStart(() => {
          if (!row.isUngroupedHeader && this.searchQuery.trim().length === 0) {
            this.beginRowDrag(row.key);
          }
        })
      }, (row: PoolTreeRow) => row.key)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 12, right: 12, top: 8, bottom: 96 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .editMode(true)
    .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
      const row = this.rows[itemIndex];
      if (row !== undefined && !row.isUngroupedHeader && this.searchQuery.trim().length === 0) {
        this.beginRowDrag(row.key);
        return this.dragFollowPreview(row);
      }
      return undefined;
    })
    .onItemDragMove((_event: ItemDragInfo, _itemIndex: number, insertIndex: number) => {
      this.updateRowDropTarget(insertIndex);
    })
    .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess) {
        this.commitRowDrop(insertIndex);
      } else {
        this.dragging = false;
        this.dragSourceGroupId = '';
        this.dragTargetGroupId = '';
        this.dragRowKey = '';
      }
    })
  }

  @Builder
  dragFollowPreview(row: PoolTreeRow) {
    Text(row.isGroup ? row.title : (row.pool !== undefined ? row.pool.name : ''))
      .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(14)
  }

  build() {
    // 单根：页面主体 + 六个常驻弹层 + 导入导出浮层都挂在这一个 Stack 下。
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: '正则角色管理',
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot(); },
          actions: () => { this.topBarActions(); }
        })

        if (this.searchActive) {
          SearchBar({
            query: this.searchQuery,
            placeholder: '筛选规则与分组',
            autoFocus: false,
            onQueryChange: (value: string) => { this.onSearchQuery(value); }
          })
            .width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        }

        Text('正文命中指定文字时，换成别的音色念，或者不念改成放音效')
          .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%')
          .padding({ left: 16, right: 16, top: 4, bottom: 4 })

        if (this.rows.length === 0) {
          Text('还没有规则。点右上角加一条，比如命中「爆炸」就放一段爆炸声。')
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .width('100%').textAlign(TextAlign.Center)
            .padding({ top: 32, bottom: 32 })
        }

        this.ruleList()

        if (this.dragging) {
          Text(this.dragOutcomeText())
            .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
            .width('100%')
            .padding({ left: 14, right: 14, top: 10, bottom: 10 })
            .margin({ left: 12, right: 12, bottom: 6 })
            .backgroundColor(this.themeColorSurfaceSecondary)
            .borderRadius(14)
            .shadow({ radius: 3, color: '#33000000', offsetX: 0, offsetY: 2 })
        }

        Stack({ alignContent: Alignment.BottomEnd }) {
          AppFab({
            icon: 'add',
            fabAccessibilityText: '新建正则角色',
            onFabClick: () => { this.openCreate(); }
          })
        }
        .width('100%')
        .padding({ right: 20, bottom: 20 })
        .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))

      // ===== 六个弹层（常驻组合 + show/data） =====
      AppAlertDialog({
        title: this.editIsNew ? '新建正则角色' : '编辑正则角色',
        confirmText: '保存',
        dismissText: '取消',
        confirmEnabled: this.draft.pattern.trim().length > 0 && this.draft.itemId.length > 0,
        onConfirm: () => { this.saveDraft(); },
        onDismiss: () => { this.editVisible = false; },
        content: () => { this.editDialogContent(); }
      })
        .visibility(this.editVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '删除这条规则？',
        text: `「${this.deleteTargetName}」朗读时不再生效。`,
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => { this.confirmDelete(); },
        onDismiss: () => {
          this.deleteVisible = false;
          this.deleteTargetId = 0;
          this.deleteTargetName = '';
        }
      })
        .visibility(this.deleteVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: this.groupEditId.length === 0 ? '新建分组' : '重命名分组',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => { this.saveGroup(); },
        onDismiss: () => { this.groupDialogVisible = false; },
        content: () => { this.groupDialogContent(); }
      })
        .visibility(this.groupDialogVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: `把「${this.groupNameOf(this.moveGroupId)}」移动到`,
        confirmText: '取消',
        showDismiss: false,
        onConfirm: () => { this.moveGroupVisible = false; },
        onDismiss: () => { this.moveGroupVisible = false; },
        content: () => { this.moveGroupContent(); }
      })
        .visibility(this.moveGroupVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '删除这个分组？',
        text: `「${this.groupNameOf(this.deleteGroupTargetId)}」里的规则会回到上一层，规则本身不删。`,
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => { this.confirmDeleteGroup(); },
        onDismiss: () => {
          this.deleteGroupVisible = false;
          this.deleteGroupTargetId = '';
        }
      })
        .visibility(this.deleteGroupVisible ? Visibility.Visible : Visibility.None)

      if (this.ioSheetVisible) {
        Column() {
          Column() {
            Blank().layoutWeight(1)
          }
          .width('100%')
          .onClick(() => { this.ioSheetVisible = false; })
          Column() {
            this.ioSheetContent()
          }
          .width('100%')
          .backgroundColor(this.themeColorSurfaceSecondary)
          .borderRadius({ topLeft: 28, topRight: 28 })
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#52000000')
        .position({ x: 0, y: 0 })
      }
    }
    .width('100%')
    .height('100%')
  }
}
