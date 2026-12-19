/**
 * AI 自动分组状态容器（阶段B 状态容器方向，r464）。
 *
 * 上游：`ui/main/bookshelf/autoGroup/AiAutoGroupViewModel.kt`（500 行）+
 * `AiAutoGroupContract.kt`（119 行）——八阶段会话、方案编辑（改名/删组/加组/移书/不处理）、
 * 重新调整、确认执行与结果四指标都是上游 VM 的职责。
 * 本地 `entry/src/main/ets/pages/BookshelfPage.ets` 的 C-14 面板（`AiAutoGroupContent` 及
 * `ai*` 十六个 @State 与 `openAiAutoGroup/runAiAnalyze/aiConfirmApply/...` 等方法）此前内联在
 * struct 并直连 `AutoGroupEngine` 与页面回调，属容器化缺口，有真实消费者（书架→更多→AI 自动分组），
 * 非凑数字薄壳。本容器照 r453–r463 已验证范式收口：
 *
 * - 权威状态整份回推（snapshot）：页面同名镜像 @State，只读、不写 getter（E-060）。
 * - 写操作走 VM：页面 UI 的每次状态写入改为 `vm.update({ ... })` 或 VM 方法，由 VM 权威发布。
 * - 页面输入（books / 公开分组 / 分组落库回调）经 AiAutoGroupHost 实时读，避免 @Prop 过期。
 * - 派生计数（候选书数 / 已有分组书数 / 已分配书数 / 新建分组数）留在页面读镜像字段触发响应；
 *   VM 内部另有一份私有同名计算，二者口径一致。
 */
import { Book } from '../model/Book';
import { BookGroup, BookGroupDraft } from '../model/BookGroup';
import {
  AutoGroupApplyResultUi,
  AutoGroupBookUi,
  AutoGroupEngine,
  AutoGroupError,
  AutoGroupGroupUi,
  AutoGroupIgnoredBookUi,
  AutoGroupOptions,
  AutoGroupPhase,
  AutoGroupPlan
} from '../data/model/AutoGroupEngine';
import { Strings } from '../lib/Strings';

/** 页面镜像权威快照：十六个业务 @State 一一对应（字段名与页面保持一致，便于 applySnapshot 核对）。 */
export interface AiAutoGroupSnapshot {
  showAiAutoGroup: boolean;
  aiPhase: AutoGroupPhase;
  aiIncrementalOnly: boolean;
  aiIncludeBookIntro: boolean;
  aiDeepThinking: boolean;
  aiGroupingInstruction: string;
  aiGroups: AutoGroupGroupUi[];
  aiIgnoredBooks: AutoGroupIgnoredBookUi[];
  aiApplyResult: AutoGroupApplyResultUi | undefined;
  aiErrorText: string;
  aiRevisionInstruction: string;
  aiNewGroupName: string;
  aiBatchText: string;
  aiMoveMenuKey: string;
}

function emptySnapshot(): AiAutoGroupSnapshot {
  return {
    showAiAutoGroup: false,
    aiPhase: 'LoadingSource',
    aiIncrementalOnly: true,
    aiIncludeBookIntro: false,
    aiDeepThinking: false,
    aiGroupingInstruction: '',
    aiGroups: [],
    aiIgnoredBooks: [],
    aiApplyResult: undefined,
    aiErrorText: '',
    aiRevisionInstruction: '',
    aiNewGroupName: '',
    aiBatchText: '',
    aiMoveMenuKey: ''
  };
}

/**
 * 宿主注入：页面输入 getter（@Prop 实时读）与页面回调转发。
 * 全部用函数类型属性，避开 arkts-no-untyped-obj-literals。
 */
export interface AiAutoGroupHost {
  getBooks: () => Book[];
  /** 全部自定义分组（页面 `getUserGroups()`）；VM 内再分公开 / 私密，对齐上游「私密分组不参与」。 */
  getUserGroups: () => BookGroup[];
  /** 书籍稳定键（contentPath 优先），与 books 表主键同口径。 */
  getBookKey: (book: Book) => string;
  /** 新建分组（页面 `onAddGroupDraft`，落库 + 刷新宿主 groups）。 */
  onAddGroupDraft: (draft: BookGroupDraft) => Promise<void>;
  /** 批量写书的 groupNames（页面 `onSetBooksGroupsByNames`）。 */
  onSetBooksGroupsByNames: (bookKeys: string[], groupNames: string[]) => Promise<void>;
  /** 页面提示条（toast 文案）。 */
  onUnavailableAction: (message: string) => void;
  /** 打开 / 关闭「确认执行分组方案」对话框（对话框本身是页面 UI）。 */
  onOpenApplyDialog: () => void;
  onCloseApplyDialog: () => void;
}

export class AiAutoGroupViewModel {
  private s: AiAutoGroupSnapshot = emptySnapshot();
  private stateSink: ((state: AiAutoGroupSnapshot) => void) | undefined = undefined;
  private host: AiAutoGroupHost | undefined = undefined;
  private disposed: boolean = false;

  bindStateSink(sink: (state: AiAutoGroupSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: AiAutoGroupHost): void {
    this.host = host;
  }

  currentState(): AiAutoGroupSnapshot {
    return this.s;
  }

  /** 页面 aboutToAppear：本容器无持久化状态，只需把当前快照回推一次。 */
  attach(): void {
    this.publish();
  }

  detach(): void {
    // 本容器不落盘（方案只在确认执行时写库），无需写回。
  }

  /** 页面 aboutToDisappear：断 sink/host（样板 dispose 语义）。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.host = undefined;
  }

  private publish(): void {
    if (this.disposed) { return; }
    if (this.stateSink !== undefined) { this.stateSink(this.s); }
  }

  /** 页面 UI 写入口：整份合并 + 回推（样板 update 语义）。 */
  update(p: Partial<AiAutoGroupSnapshot>): void {
    this.patch(p);
    this.publish();
  }

  private patch(p: Partial<AiAutoGroupSnapshot>): void {
    const s = this.s;
    s.showAiAutoGroup = p.showAiAutoGroup !== undefined ? p.showAiAutoGroup : s.showAiAutoGroup;
    s.aiPhase = p.aiPhase !== undefined ? p.aiPhase : s.aiPhase;
    s.aiIncrementalOnly = p.aiIncrementalOnly !== undefined ? p.aiIncrementalOnly : s.aiIncrementalOnly;
    s.aiIncludeBookIntro = p.aiIncludeBookIntro !== undefined ? p.aiIncludeBookIntro : s.aiIncludeBookIntro;
    s.aiDeepThinking = p.aiDeepThinking !== undefined ? p.aiDeepThinking : s.aiDeepThinking;
    s.aiGroupingInstruction = p.aiGroupingInstruction !== undefined ? p.aiGroupingInstruction : s.aiGroupingInstruction;
    s.aiGroups = p.aiGroups !== undefined ? p.aiGroups : s.aiGroups;
    s.aiIgnoredBooks = p.aiIgnoredBooks !== undefined ? p.aiIgnoredBooks : s.aiIgnoredBooks;
    s.aiApplyResult = p.aiApplyResult !== undefined ? p.aiApplyResult : s.aiApplyResult;
    s.aiErrorText = p.aiErrorText !== undefined ? p.aiErrorText : s.aiErrorText;
    s.aiRevisionInstruction = p.aiRevisionInstruction !== undefined ? p.aiRevisionInstruction : s.aiRevisionInstruction;
    s.aiNewGroupName = p.aiNewGroupName !== undefined ? p.aiNewGroupName : s.aiNewGroupName;
    s.aiBatchText = p.aiBatchText !== undefined ? p.aiBatchText : s.aiBatchText;
    s.aiMoveMenuKey = p.aiMoveMenuKey !== undefined ? p.aiMoveMenuKey : s.aiMoveMenuKey;
  }

  // ───────────────────────── 会话生命周期 ─────────────────────────

  /**
   * 打开 AI 自动分组面板。上游 StartSession 先读书架（LoadingSource），
   * 再进预检页；本地书架数据已在内存，同样先亮一次 LoadingSource 再转 Preflight，
   * 保持与上游一致的阶段序列。
   */
  openSession(): void {
    this.patch({
      aiPhase: 'LoadingSource',
      aiIncrementalOnly: true,
      aiIncludeBookIntro: false,
      aiDeepThinking: false,
      aiGroupingInstruction: '',
      aiGroups: [],
      aiIgnoredBooks: [],
      aiApplyResult: undefined,
      aiErrorText: '',
      aiRevisionInstruction: '',
      aiNewGroupName: '',
      aiBatchText: '',
      showAiAutoGroup: true
    });
    if (this.host !== undefined) { this.host.onCloseApplyDialog(); }
    this.publish();
    setTimeout(() => {
      if (this.s.aiPhase === 'LoadingSource') {
        this.update({ aiPhase: 'Preflight' });
      }
    }, 60);
  }

  /** 关闭面板（页面各处「取消 / 关闭 / 完成」统一走这里）。 */
  closeSession(): void {
    this.update({ showAiAutoGroup: false });
  }

  /** 进度页「取消」：回到预检并提示已取消（上游 CancelRunning）。 */
  cancelRunning(): void {
    this.update({ aiPhase: 'Preflight' });
    if (this.host !== undefined) {
      this.host.onUnavailableAction(Strings.get('ai_auto_group_message_cancelled'));
    }
  }

  // ───────────────────────── 预检计算 ─────────────────────────

  /** 全部自定义分组。 */
  private userGroups(): BookGroup[] {
    return this.host !== undefined ? this.host.getUserGroups() : [];
  }

  /** 参与分析的公开分组：私密分组不参与（上游：私密分组保持不变）。 */
  private publicGroups(): BookGroup[] {
    return this.userGroups().filter((group: BookGroup) => !group.isPrivate);
  }

  private books(): Book[] {
    return this.host !== undefined ? this.host.getBooks() : [];
  }

  /** 增量模式下的候选书数，用于预检页「将分析 N 本书」。 */
  private candidateCount(): number {
    const privateNames: string[] = this.userGroups()
      .filter((group: BookGroup) => group.isPrivate)
      .map((group: BookGroup) => group.groupName);
    return this.books().filter((book: Book) => {
      if (book.notShelf === true || book.isPrivate === true) { return false; }
      const names: string[] = book.groupNames === undefined ? [] : book.groupNames;
      if (names.some((name: string) => privateNames.indexOf(name) >= 0)) { return false; }
      if (this.s.aiIncrementalOnly && names.length > 0) { return false; }
      return true;
    }).length;
  }

  /** 已有分组的书籍数（预检页第二行）。 */
  private existingGroupedCount(): number {
    return this.books().filter((book: Book) => {
      const names: string[] = book.groupNames === undefined ? [] : book.groupNames;
      return names.length > 0;
    }).length;
  }

  /** 方案里已分配的书本数。 */
  assignedCount(): number {
    return AutoGroupEngine.assignedBookCount(this.s.aiGroups);
  }

  /** 方案里要新建的分组数。 */
  newGroupCount(): number {
    return AutoGroupEngine.newGroupCount(this.s.aiGroups);
  }

  // ───────────────────────── 预检开关与输入 ─────────────────────────

  setIncrementalOnly(enabled: boolean): void {
    this.update({ aiIncrementalOnly: enabled });
  }

  setIncludeBookIntro(enabled: boolean): void {
    this.update({ aiIncludeBookIntro: enabled });
  }

  setDeepThinking(enabled: boolean): void {
    this.update({ aiDeepThinking: enabled });
  }

  setGroupingInstruction(instruction: string): void {
    this.update({ aiGroupingInstruction: instruction });
  }

  setRevisionInstruction(instruction: string): void {
    this.update({ aiRevisionInstruction: instruction });
  }

  setNewGroupName(name: string): void {
    this.update({ aiNewGroupName: name });
  }

  // ───────────────────────── 分析 / 重新调整 ─────────────────────────

  /** 执行一次分析，进 Reviewing 或 Error。 */
  private runAnalyze(): void {
    const options: AutoGroupOptions = {
      incrementalOnly: this.s.aiIncrementalOnly,
      includeBookIntro: this.s.aiIncludeBookIntro,
      enableDeepThinking: this.s.aiDeepThinking,
      groupingInstruction: this.s.aiGroupingInstruction
    };
    try {
      const plan: AutoGroupPlan = AutoGroupEngine.analyze({
        books: this.books(),
        publicGroups: this.publicGroups(),
        options: options
      });
      this.update({
        aiGroups: plan.groups,
        aiIgnoredBooks: plan.ignoredBooks,
        aiErrorText: '',
        aiBatchText: '',
        aiPhase: 'Reviewing'
      });
    } catch (error) {
      const kind = error instanceof AutoGroupError ? (error as AutoGroupError).kind : 'Unexpected';
      this.update({
        aiErrorText: kind === 'EmptyBookshelf'
          ? Strings.get('ai_auto_group_error_empty_shelf')
          : Strings.get('ai_auto_group_error_unexpected'),
        aiPhase: 'Error'
      });
    }
  }

  /** 预检页「开始分析」。 */
  startAnalyze(): void {
    if (this.candidateCount() === 0) {
      this.update({
        aiErrorText: this.s.aiIncrementalOnly
          ? Strings.get('ai_auto_group_no_ungrouped_books')
          : Strings.get('ai_auto_group_error_empty_shelf'),
        aiPhase: 'Error'
      });
      return;
    }
    this.update({ aiPhase: 'Analyzing' });
    setTimeout(() => {
      if (this.s.aiPhase !== 'Analyzing') { return; }
      this.runAnalyze();
    }, 80);
  }

  /** Review 页「重新调整」：把调整要求并进补充要求后重算。 */
  revise(): void {
    const extra = this.s.aiRevisionInstruction.trim();
    if (extra.length === 0) {
      if (this.host !== undefined) {
        this.host.onUnavailableAction(Strings.get('ai_auto_group_message_enter_revision'));
      }
      return;
    }
    const merged = this.s.aiGroupingInstruction.length > 0
      ? `${this.s.aiGroupingInstruction}；${extra}`
      : extra;
    this.update({ aiGroupingInstruction: merged, aiRevisionInstruction: '', aiPhase: 'Revising' });
    setTimeout(() => {
      if (this.s.aiPhase !== 'Revising') { return; }
      this.runAnalyze();
    }, 80);
  }

  // ───────────────────────── 方案编辑 ─────────────────────────

  /** Review 页改分组名；复用标志保持不变。 */
  renameGroup(key: string, name: string): void {
    const next: AutoGroupGroupUi[] = this.s.aiGroups.map((group: AutoGroupGroupUi): AutoGroupGroupUi => {
      if (group.key !== key) { return group; }
      return {
        key: group.key,
        name: name,
        description: group.description,
        reuseExisting: group.reuseExisting,
        books: group.books
      };
    });
    this.update({ aiGroups: next });
  }

  /** Review 页删分组：组里的书转入未处理，不丢书。 */
  removeGroup(key: string): void {
    const target = this.s.aiGroups.find((group: AutoGroupGroupUi) => group.key === key);
    if (target === undefined) { return; }
    const moved: AutoGroupIgnoredBookUi[] = target.books.map((book: AutoGroupBookUi): AutoGroupIgnoredBookUi => {
      return { bookUrl: book.bookUrl, name: book.name, author: book.author, reason: '已从方案中移除' };
    });
    this.update({
      aiIgnoredBooks: this.s.aiIgnoredBooks.concat(moved),
      aiGroups: this.s.aiGroups.filter((group: AutoGroupGroupUi) => group.key !== key)
    });
  }

  /** Review 页新增一个空分组。 */
  addGroup(): void {
    const name = this.s.aiNewGroupName.trim();
    if (name.length === 0) {
      if (this.host !== undefined) { this.host.onUnavailableAction('分组名称不能为空'); }
      return;
    }
    if (this.s.aiGroups.some((group: AutoGroupGroupUi) => group.key === name)) {
      if (this.host !== undefined) { this.host.onUnavailableAction('分组名称已存在'); }
      return;
    }
    const reuse = this.publicGroups().some((group: BookGroup) => group.groupName === name);
    this.update({
      aiGroups: this.s.aiGroups.concat([{
        key: name,
        name: name,
        description: '手动新增的分组',
        reuseExisting: reuse,
        books: []
      }]),
      aiNewGroupName: ''
    });
  }

  /** Review 页把一本书移到另一组。 */
  moveBook(bookUrl: string, targetKey: string): void {
    let moved: AutoGroupBookUi | undefined = undefined;
    const without: AutoGroupGroupUi[] = this.s.aiGroups.map((group: AutoGroupGroupUi): AutoGroupGroupUi => {
      const hit = group.books.find((book: AutoGroupBookUi) => book.bookUrl === bookUrl);
      if (hit === undefined) { return group; }
      moved = hit;
      return {
        key: group.key,
        name: group.name,
        description: group.description,
        reuseExisting: group.reuseExisting,
        books: group.books.filter((book: AutoGroupBookUi) => book.bookUrl !== bookUrl)
      };
    });
    if (moved === undefined) { return; }
    const target = moved as AutoGroupBookUi;
    const next: AutoGroupGroupUi[] = without.map((group: AutoGroupGroupUi): AutoGroupGroupUi => {
      if (group.key !== targetKey) { return group; }
      return {
        key: group.key,
        name: group.name,
        description: group.description,
        reuseExisting: group.reuseExisting,
        books: group.books.concat([target])
      };
    });
    this.update({ aiGroups: next });
  }

  /** Review 页把一本书标成不处理。 */
  ignoreBook(bookUrl: string): void {
    let moved: AutoGroupBookUi | undefined = undefined;
    const without: AutoGroupGroupUi[] = this.s.aiGroups.map((group: AutoGroupGroupUi): AutoGroupGroupUi => {
      const hit = group.books.find((book: AutoGroupBookUi) => book.bookUrl === bookUrl);
      if (hit === undefined) { return group; }
      moved = hit;
      return {
        key: group.key,
        name: group.name,
        description: group.description,
        reuseExisting: group.reuseExisting,
        books: group.books.filter((book: AutoGroupBookUi) => book.bookUrl !== bookUrl)
      };
    });
    if (moved === undefined) { return; }
    const target = moved as AutoGroupBookUi;
    this.update({
      aiGroups: without,
      aiIgnoredBooks: this.s.aiIgnoredBooks.concat([{
        bookUrl: target.bookUrl,
        name: target.name,
        author: target.author,
        reason: '手动不处理'
      }])
    });
  }

  // ───────────────────────── 确认执行 / 重启 ─────────────────────────

  /** Review 页「确认执行」入口：有已分配书才弹确认对话框（对话框在页面）。 */
  requestApply(): void {
    if (this.assignedCount() <= 0) { return; }
    if (this.host !== undefined) { this.host.onOpenApplyDialog(); }
  }

  /** 确认执行：新建缺失的分组，再按组批量写书的 groupNames。 */
  async confirmApply(): Promise<void> {
    this.update({ aiPhase: 'Applying' });
    const host = this.host;
    if (host === undefined) { return; }
    try {
      const existingNames: string[] = host.getUserGroups().map((group: BookGroup) => group.groupName);
      let created = 0;
      let reused = 0;
      for (let index = 0; index < this.s.aiGroups.length; index++) {
        const group = this.s.aiGroups[index];
        if (existingNames.indexOf(group.name) >= 0) {
          reused += 1;
          continue;
        }
        const draft: BookGroupDraft = {
          groupName: group.name,
          enableRefresh: true,
          bookSort: -1,
          isPrivate: false
        };
        await host.onAddGroupDraft(draft);
        created += 1;
      }
      const byId: Map<string, Book> = new Map<string, Book>();
      host.getBooks().forEach((book: Book) => { byId.set(book.id, book); });
      let updated = 0;
      for (let index = 0; index < this.s.aiGroups.length; index++) {
        const group = this.s.aiGroups[index];
        const keys: string[] = [];
        group.books.forEach((item: AutoGroupBookUi) => {
          const book = byId.get(item.bookUrl);
          if (book !== undefined) { keys.push(host.getBookKey(book)); }
        });
        if (keys.length === 0) { continue; }
        if (this.s.aiIncrementalOnly) {
          // 增量：追加到已有分组，不清空原有归属。
          const merged: string[] = [];
          group.books.forEach((item: AutoGroupBookUi) => {
            item.currentGroupNames.forEach((name: string) => {
              if (merged.indexOf(name) < 0) { merged.push(name); }
            });
          });
          if (merged.indexOf(group.name) < 0) { merged.push(group.name); }
          await host.onSetBooksGroupsByNames(keys, merged);
        } else {
          await host.onSetBooksGroupsByNames(keys, [group.name]);
        }
        updated += keys.length;
      }
      this.update({
        aiApplyResult: {
          createdGroupCount: created,
          reusedGroupCount: reused,
          updatedBookCount: updated,
          ignoredBookCount: this.s.aiIgnoredBooks.length
        },
        aiPhase: 'Result'
      });
      host.onUnavailableAction(Strings.get('ai_auto_group_completed'));
    } catch (error) {
      this.update({
        aiErrorText: Strings.get('ai_auto_group_error_unexpected'),
        aiPhase: 'Error'
      });
    }
  }

  /** 结果页「重新分析」回到预检。 */
  restart(): void {
    this.update({
      aiGroups: [],
      aiIgnoredBooks: [],
      aiApplyResult: undefined,
      aiErrorText: '',
      aiRevisionInstruction: '',
      aiPhase: 'Preflight'
    });
  }
}
