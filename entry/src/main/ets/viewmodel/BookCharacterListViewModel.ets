/**
 * 人物列表页状态容器。逐项对齐上游
 * `ui/book/knowledge/BookCharacterListViewModel.kt`（297 行，全文）。
 *
 * 上游成员与本地对应：
 * - `init { load(); loadPersistedCandidates(); observeIdentifyTask() }` → 幂等
 *   `initialize(context, bookUrl, repository, identifyBookCharacters)`，三步按同序启动；
 * - `onIntent` 九支：`SetRoleFilter` 改状态后重跑 `applyFilter()`；`OpenCharacter` /
 *   `AddCharacter` 只发 Effect；`OpenAiIdentify` / `DismissAiIdentify` /
 *   `SetAiIdentifyReasoningLevel` / `ToggleAiCandidate` 只改状态；`RunAiIdentify` 走
 *   `identifyCharacters()`、`SaveAiCandidates` 走 `saveIdentifiedCandidates()`；
 * - `refresh()` → 页面 `ON_RESUME` 调它；
 * - `load()`：`CastProfileMirror.backfillAll` 先补档案，再 `getCharacterProfiles(bookUrl, 200)`；
 * - `applyFilter()`：`filter { roleFilter.isEmpty() || role == roleFilter }`
 *   + `sortedBy { ROLE_ORDER[role] ?: 99 }`，**只有角色一级排序**（上游没有按名字的二级比较）；
 * - `loadPersistedCandidates()`：读最近一次成功产物，只在「弹层没在跑、也没有候选」时回填；
 * - `observeIdentifyTask()`：订阅该书的识别任务快照，按 RUNNING / SUCCESS / FAILED 三分支写弹层；
 * - `identifyCharacters()` / `saveIdentifiedCandidates()`：见各自注释。
 *
 * ## 与上游的一处结构差异（不是简化）
 * 上游 `identifyBookCharacters.start(bookUrl, level)` 内部调 `aiTaskManager.submit(...)`，
 * 由 UseCase 自己把任务体接起来。本地 `IdentifyBookCharactersUseCase` 没有 `start` / `observeTask`
 * （它的文件头注释写明了原因：relationalStore 无变更订阅），所以「提交任务」这一步落在本容器：
 * `prepare()` 算产物 id 与提示词 → `aiTaskManager.submit(artifact, work)` → `work` 里用
 * `identifyStream(...)` 跑流、把候选 JSON 当返回值。产物 id 三处（`prepare` / `identifyStream`
 * 内部落盘 / `submit` 终态落盘）用同一公式算出，幂等覆盖，语义与上游一致。
 *
 * 另一处：上游用 `CharacterListEffect.ShowToast(e.localizedMessage ?: getString(...))`，
 * 本地 `errorMessage(error, key, fallback)` 同义。
 */
import {
  BookCharacterProfile, BookKnowledgeRepository
} from '../data/repository/BookKnowledgeRepository';
import {
  BookCharacterCandidate, IdentifyArtifactPlan, IdentifyBookCharactersUseCase
} from '../domain/usecase/IdentifyBookCharactersUseCase';
import { AiTaskManager, AiTaskSnapshot, AiTaskUnsubscribe } from '../domain/usecase/AiTaskManager';
import {
  AI_ARTIFACT_STATUS_FAILED, AI_ARTIFACT_STATUS_RUNNING, AI_ARTIFACT_STATUS_SUCCESS, AiArtifact
} from '../model/AiAssistant';
import { AI_REASONING_AUTO, AI_TASK_IDENTIFY_CHARACTERS } from '../model/AiGeneration';
import { CastProfileMirror } from '../reader/cast/CastProfileMirror';
import { jsonArrayToList } from '../data/model/KnowledgeContract';
import {
  CharacterIdentifyCandidateUi, CharacterIdentifySheet, CharacterListItemUi, CharacterListEffect,
  CharacterListIntent, CharacterListUiState, emptyCharacterIdentifySheet, emptyCharacterListUiState,
  characterListEffectOpenCharacterDetail, characterListEffectShowToast
} from '../domain/contract/BookCharacterListContract';
import { Strings } from '../lib/Strings';

/** 上游 `getCharacterProfiles(bookUrl, 200)` 的 limit。 */
const PROFILE_LIMIT: number = 200;

/**
 * 上游 `private val ROLE_ORDER`（`:26-31`）：男主 0 / 女主 1 / 男配 2 / 女配 3，其余 99。
 *
 * 上游是 `mapOf(角色常量 to 序号)`，本地用同序的判定函数；`sortedBy` 是稳定排序，
 * 同序元素保持库里的返回顺序 —— 这一点与上游一致（上游也没有二级比较键）。
 */
function characterRoleOrder(role: string): number {
  if (role === 'male_lead') { return 0; }
  if (role === 'female_lead') { return 1; }
  if (role === 'male_supporting') { return 2; }
  if (role === 'female_supporting') { return 3; }
  return 99;
}

export class BookCharacterListViewModel {
  private state: CharacterListUiState = emptyCharacterListUiState();
  private notifyState: ((state: CharacterListUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: CharacterListEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private repository: BookKnowledgeRepository | undefined = undefined;
  private identify: IdentifyBookCharactersUseCase | undefined = undefined;
  private taskManager: AiTaskManager | undefined = undefined;
  /** 上游 `private var allProfiles: List<BookCharacterProfile>`：未过滤的全量档案。 */
  private allProfiles: BookCharacterProfile[] = [];
  /** 上游 `private var identifiedCandidates: List<Candidate>`：候选原文，保存时按 UI 侧 id 反查。 */
  private identifiedCandidates: BookCharacterCandidate[] = [];
  /** 上游 `observeIdentifyTask()` 的收集器；`dispose` 时取消订阅。 */
  private unsubscribeTask: AiTaskUnsubscribe | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: CharacterListUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: CharacterListEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): CharacterListUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    const unsubscribe = this.unsubscribeTask;
    this.unsubscribeTask = undefined;
    if (unsubscribe !== undefined) {
      unsubscribe();
    }
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /**
   * 上游构造器初值 `CharacterListUiState(bookUrl, isLoading = true)` 加
   * `init { load(); loadPersistedCandidates(); observeIdentifyTask() }`。幂等。
   */
  initialize(context: Context, bookUrl: string, repository: BookKnowledgeRepository,
    identifyBookCharacters: IdentifyBookCharactersUseCase, taskManager: AiTaskManager): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.repository = repository;
    this.identify = identifyBookCharacters;
    this.taskManager = taskManager;
    const state: CharacterListUiState = emptyCharacterListUiState();
    state.bookUrl = bookUrl;
    state.isLoading = true;
    this.state = state;
    this.enqueue((): Promise<void> => this.load());
    this.enqueue((): Promise<void> => this.loadPersistedCandidates());
    this.observeIdentifyTask();
  }

  /** 上游 `refresh()`：页面 `onPageShow` 调。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.load());
  }

  onIntent(intent: CharacterListIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'SetRoleFilter') {
      this.mutate((state: CharacterListUiState): void => {
        state.roleFilter = intent.textValue;
      });
      this.applyFilter();
      return;
    }
    if (intent.kind === 'OpenCharacter') {
      this.emit(characterListEffectOpenCharacterDetail(this.state.bookUrl, intent.textValue));
      return;
    }
    if (intent.kind === 'AddCharacter') {
      // 上游 `OpenCharacterDetail(bookUrl, null)`：null 表示新建，本地用 undefined。
      this.emit(characterListEffectOpenCharacterDetail(this.state.bookUrl, undefined));
      return;
    }
    if (intent.kind === 'OpenAiIdentify') {
      this.mutate((state: CharacterListUiState): void => {
        state.aiSheet = state.aiSheet ?? emptyCharacterIdentifySheet();
        state.isAiSheetVisible = true;
      });
      return;
    }
    if (intent.kind === 'DismissAiIdentify') {
      // 上游只收起显隐，保留 aiSheet 内容（下次打开还能看到上次的候选）。
      this.mutate((state: CharacterListUiState): void => {
        state.isAiSheetVisible = false;
      });
      return;
    }
    if (intent.kind === 'RunAiIdentify') {
      this.identifyCharacters();
      return;
    }
    if (intent.kind === 'SetAiIdentifyReasoningLevel') {
      // 上游 `state.aiSheet?.copy(...)`：sheet 为 null 时整个状态不变。
      this.mutate((state: CharacterListUiState): void => {
        const sheet = state.aiSheet;
        if (sheet !== undefined) {
          state.aiSheet = copyIdentifySheet(sheet, sheet.loading, sheet.error,
            sheet.candidates, sheet.reasoning, sheet.toolNames, sheet.startedAt, intent.level);
        }
      });
      return;
    }
    if (intent.kind === 'ToggleAiCandidate') {
      this.toggleAiCandidate(intent.textValue);
      return;
    }
    if (intent.kind === 'SaveAiCandidates') {
      this.enqueue((): Promise<void> => this.saveIdentifiedCandidates());
    }
  }

  /**
   * 上游 `ToggleAiCandidate(id)`：
   * `aiSheet?.copy(candidates = candidates.map { if (it.id == id) it.copy(selected = !it.selected) else it })`。
   */
  private toggleAiCandidate(id: string): void {
    this.mutate((state: CharacterListUiState): void => {
      const sheet = state.aiSheet;
      if (sheet === undefined) {
        return;
      }
      const next: CharacterIdentifyCandidateUi[] =
        sheet.candidates.map((item: CharacterIdentifyCandidateUi): CharacterIdentifyCandidateUi => {
          if (item.id === id) {
            return {
              id: item.id,
              name: item.name,
              summary: item.summary,
              selected: !item.selected
            };
          }
          return {
            id: item.id,
            name: item.name,
            summary: item.summary,
            selected: item.selected
          };
        });
      state.aiSheet = copyIdentifySheet(sheet, sheet.loading, sheet.error, next,
        sheet.reasoning, sheet.toolNames, sheet.startedAt, sheet.reasoningLevel);
    });
  }

  /**
   * 上游 `load()`（:106-128）：
   * `CastProfileMirror.backfillAll(bookUrl)` 先补档案（配音角色与官方人物是同一批人，
   * 只有 cast_characters 行的老角色要先补出档案才能列），再取 200 条，然后 `applyFilter()`。
   */
  private async load(): Promise<void> {
    const context = this.context;
    const repository = this.repository;
    if (context === undefined || repository === undefined) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    if (bookUrl.length === 0) {
      this.mutate((state: CharacterListUiState): void => {
        state.isLoading = false;
      });
      return;
    }
    this.mutate((state: CharacterListUiState): void => {
      state.isLoading = true;
    });
    try {
      await CastProfileMirror.backfillAll(context, bookUrl);
      const profiles: BookCharacterProfile[] =
        await repository.getCharacterProfiles(context, bookUrl, PROFILE_LIMIT);
      if (this.disposed) {
        return;
      }
      this.allProfiles = profiles;
      this.applyFilter();
    } catch (error) {
      if (this.disposed) {
        return;
      }
      // 上游 `catch (e: Throwable)`：只置 isLoading=false 再发 Toast，列表保持原值。
      this.mutate((state: CharacterListUiState): void => {
        state.isLoading = false;
      });
      this.emit(characterListEffectShowToast(this.errorMessage(error, 'load_failed', '加载失败')));
    }
  }

  /**
   * 上游 `applyFilter()`（:130-147）：
   * `filter { roleFilter.isEmpty() || it.role == roleFilter }.sortedBy { ROLE_ORDER[it.role] ?: 99 }`
   * 再映射成 `CharacterListItemUi`（`tags = tags.joinToString(", ")`）。
   */
  private applyFilter(): void {
    const filter: string = this.state.roleFilter;
    const matched: BookCharacterProfile[] = this.allProfiles
      .filter((profile: BookCharacterProfile): boolean =>
        filter.length === 0 || profile.role === filter);
    // 上游 `sortedBy` 是稳定排序：同角色序保持库里的原顺序，这里用同样的比较器。
    matched.sort((left: BookCharacterProfile, right: BookCharacterProfile): number =>
      characterRoleOrder(left.role) - characterRoleOrder(right.role));
    const characters: CharacterListItemUi[] =
      matched.map((profile: BookCharacterProfile): CharacterListItemUi => {
        return {
          id: profile.id,
          name: profile.name,
          avatarUri: profile.avatarUri,
          role: profile.role,
          summary: profile.summary,
          tags: jsonArrayToList(profile.tagsJson).join(', ')
        };
      });
    this.mutate((state: CharacterListUiState): void => {
      state.isLoading = false;
      state.characters = characters;
    });
  }

  /**
   * 上游 `loadPersistedCandidates()`（:149-168）：读最近一次成功产物。
   *
   * 只在「弹层没在跑、也没有候选」时回填 —— 否则会把用户眼前这次识别的结果冲掉。
   */
  private async loadPersistedCandidates(): Promise<void> {
    const context = this.context;
    const identify = this.identify;
    if (context === undefined || identify === undefined) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    if (bookUrl.length === 0) {
      return;
    }
    try {
      const candidates: BookCharacterCandidate[] = await identify.loadLatest(context, bookUrl);
      if (this.disposed || candidates.length === 0) {
        return;
      }
      this.identifiedCandidates = candidates;
      const ui: CharacterIdentifyCandidateUi[] = toCandidateUi(candidates);
      this.mutate((state: CharacterListUiState): void => {
        const sheet = state.aiSheet;
        if (sheet !== undefined && (sheet.loading || sheet.candidates.length > 0)) {
          return;
        }
        if (sheet === undefined) {
          const created: CharacterIdentifySheet = emptyCharacterIdentifySheet();
          created.candidates = ui;
          state.aiSheet = created;
          return;
        }
        state.aiSheet = copyIdentifySheet(sheet, sheet.loading, sheet.error, ui,
          sheet.reasoning, sheet.toolNames, sheet.startedAt, sheet.reasoningLevel);
      });
    } catch (error) {
      // 上游这一段没有 catch（异常会冒到 viewModelScope 的默认处理器），本地不弹提示也不改状态。
      console.error('[BookCharacterList] 读取历史候选失败');
    }
  }

  /**
   * 上游 `observeIdentifyTask()`（:170-216）：订阅该书的识别任务快照。
   *
   * 本地用 `AiTaskManager.observeBookTask(bookUrl, IDENTIFY_CHARACTERS, undefined, listener)`，
   * 注册即回调当前快照，之后每次 `publish` 再回调；`chapterIndex` 传 undefined 表示不比对
   * （识别任务是整本书级的，没有章节维度）。
   */
  private observeIdentifyTask(): void {
    const taskManager = this.taskManager;
    const identify = this.identify;
    if (taskManager === undefined || identify === undefined) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    if (bookUrl.length === 0) {
      return;
    }
    this.unsubscribeTask = taskManager.observeBookTask(bookUrl, AI_TASK_IDENTIFY_CHARACTERS,
      undefined, (snapshot: AiTaskSnapshot | undefined): void => {
        this.onIdentifyTaskSnapshot(snapshot, identify);
      });
  }

  /** 上游 `when (task?.status)` 的三个分支。 */
  private onIdentifyTaskSnapshot(snapshot: AiTaskSnapshot | undefined,
    identify: IdentifyBookCharactersUseCase): void {
    if (this.disposed || snapshot === undefined) {
      return;
    }
    if (snapshot.status === AI_ARTIFACT_STATUS_RUNNING) {
      this.mutate((state: CharacterListUiState): void => {
        const sheet: CharacterIdentifySheet = state.aiSheet ?? emptyCharacterIdentifySheet();
        // 上游 `startedAt = if (sheet.startedAt == 0L) now else sheet.startedAt`：只记第一次。
        const startedAt: number = sheet.startedAt === 0 ? Date.now() : sheet.startedAt;
        state.aiSheet = copyIdentifySheet(sheet, true, undefined, sheet.candidates,
          snapshot.reasoning, snapshot.toolNames, startedAt, sheet.reasoningLevel);
      });
      return;
    }
    if (snapshot.status === AI_ARTIFACT_STATUS_SUCCESS) {
      const candidates: BookCharacterCandidate[] = identify.decodeCandidates(snapshot.output);
      this.identifiedCandidates = candidates;
      const ui: CharacterIdentifyCandidateUi[] = toCandidateUi(candidates);
      this.mutate((state: CharacterListUiState): void => {
        const sheet: CharacterIdentifySheet = state.aiSheet ?? emptyCharacterIdentifySheet();
        state.aiSheet = copyIdentifySheet(sheet, false, undefined, ui,
          snapshot.reasoning, snapshot.toolNames, sheet.startedAt, sheet.reasoningLevel);
      });
      return;
    }
    if (snapshot.status === AI_ARTIFACT_STATUS_FAILED) {
      const message: string = snapshot.errorMessage !== undefined && snapshot.errorMessage.length > 0
        ? snapshot.errorMessage : Strings.get('load_failed', '加载失败');
      this.mutate((state: CharacterListUiState): void => {
        const sheet: CharacterIdentifySheet = state.aiSheet ?? emptyCharacterIdentifySheet();
        state.aiSheet = copyIdentifySheet(sheet, false, message, sheet.candidates,
          sheet.reasoning, sheet.toolNames, sheet.startedAt, sheet.reasoningLevel);
      });
    }
  }

  /**
   * 上游 `identifyCharacters()`（:218-253）。
   *
   * 先把弹层置成「正在跑」（保留上一次选的思考档，`startedAt` 重置为当前），
   * 再提交任务。提交失败时上游把**整个 sheet 换成只带 error 的新 sheet**（候选与推理文本丢掉），
   * 这里照搬同一语义 —— 那是上游的行为，不是本地失误。
   */
  private identifyCharacters(): void {
    const context = this.context;
    const identify = this.identify;
    const taskManager = this.taskManager;
    if (context === undefined || identify === undefined || taskManager === undefined) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    if (bookUrl.length === 0) {
      return;
    }
    const previous: CharacterIdentifySheet | undefined = this.state.aiSheet;
    const level: string = previous !== undefined ? previous.reasoningLevel : AI_REASONING_AUTO;
    this.mutate((state: CharacterListUiState): void => {
      const sheet: CharacterIdentifySheet = emptyCharacterIdentifySheet();
      sheet.reasoningLevel = level;
      sheet.loading = true;
      sheet.startedAt = Date.now();
      state.aiSheet = sheet;
      state.isAiSheetVisible = true;
    });
    this.enqueue((): Promise<void> => this.startIdentify(context, bookUrl, identify, taskManager, level));
  }

  /**
   * 上游 `identifyBookCharacters.start(bookUrl, level)` 的本地等价物：
   * `prepare()` 算产物 id 与提示词 → `aiTaskManager.submit(artifact, work)`。
   *
   * `work` 体内跑 `identifyStream(...)`，把 `onReasoning` / `onToolCall` 转成任务进度、
   * 把 `onDone` 的候选留作返回值（上游 `GSON.toJson(candidates)`）。`identifyStream` 自己在
   * 结束时也会写一次 SUCCESS 产物（同 id），与 `submit` 的终态落盘幂等覆盖。
   */
  private async startIdentify(context: Context, bookUrl: string,
    identify: IdentifyBookCharactersUseCase, taskManager: AiTaskManager, level: string): Promise<void> {
    try {
      const plan: IdentifyArtifactPlan = await identify.prepare(context, bookUrl);
      if (this.disposed) {
        return;
      }
      const now: number = Date.now();
      const artifact: AiArtifact = {
        id: plan.artifactId,
        taskType: AI_TASK_IDENTIFY_CHARACTERS,
        bookUrl: bookUrl,
        contentHash: plan.contentHash,
        promptHash: plan.promptHash,
        modelProfileId: plan.preset.model.id,
        status: AI_ARTIFACT_STATUS_RUNNING,
        schemaVersion: 1,
        createdAt: now,
        updatedAt: now
      };
      taskManager.submit(artifact, (reporter): Promise<string> => {
        let candidates: BookCharacterCandidate[] = [];
        return identify.identifyStream(context, bookUrl, {
          onReasoning: (text: string): void => {
            reporter.appendReasoning(text);
          },
          onToolCall: (name: string): void => {
            reporter.reportToolCall(name);
          },
          onDone: (value: BookCharacterCandidate[]): void => {
            candidates = value;
          }
        }, level).then((): string => JSON.stringify(candidates));
      });
    } catch (error) {
      if (this.disposed) {
        return;
      }
      // 上游 `catch (e: Throwable)`：整份换成一个只带 error 的新 sheet。
      this.mutate((state: CharacterListUiState): void => {
        const sheet: CharacterIdentifySheet = emptyCharacterIdentifySheet();
        sheet.error = this.errorMessage(error, 'load_failed', '加载失败');
        state.aiSheet = sheet;
        state.isAiSheetVisible = true;
      });
    }
  }

  /**
   * 上游 `saveIdentifiedCandidates()`（:255-285）。
   *
   * `sheet.candidates.filter { it.selected }.mapNotNull { identifiedCandidates.getOrNull(id) }`
   * —— UI 侧 id 是候选数组下标的字符串，用它反查原文候选。一个都没选就直接返回（不提示）。
   * 成功后关弹层并重载列表。
   */
  private async saveIdentifiedCandidates(): Promise<void> {
    const context = this.context;
    const identify = this.identify;
    if (context === undefined || identify === undefined) {
      return;
    }
    const sheet: CharacterIdentifySheet | undefined = this.state.aiSheet;
    if (sheet === undefined) {
      return;
    }
    const selected: BookCharacterCandidate[] = [];
    for (let index = 0; index < sheet.candidates.length; index++) {
      const item: CharacterIdentifyCandidateUi = sheet.candidates[index];
      if (!item.selected) {
        continue;
      }
      const position: number = Number.parseInt(item.id, 10);
      if (Number.isNaN(position) || position < 0 || position >= this.identifiedCandidates.length) {
        continue;
      }
      selected.push(this.identifiedCandidates[position]);
    }
    if (selected.length === 0) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    this.mutate((state: CharacterListUiState): void => {
      const current = state.aiSheet;
      if (current !== undefined) {
        state.aiSheet = copyIdentifySheet(current, true, current.error, current.candidates,
          current.reasoning, current.toolNames, current.startedAt, current.reasoningLevel);
      }
    });
    try {
      await identify.save(context, bookUrl, selected);
      if (this.disposed) {
        return;
      }
      this.mutate((state: CharacterListUiState): void => {
        state.aiSheet = undefined;
        state.isAiSheetVisible = false;
      });
      await this.load();
    } catch (error) {
      if (this.disposed) {
        return;
      }
      const message: string = this.errorMessage(error, 'save_failed', '保存失败');
      this.mutate((state: CharacterListUiState): void => {
        const current = state.aiSheet;
        if (current === undefined) {
          return;
        }
        state.aiSheet = copyIdentifySheet(current, false, message, current.candidates,
          current.reasoning, current.toolNames, current.startedAt, current.reasoningLevel);
      });
    }
  }

  /** 上游 `e.localizedMessage ?: getString(默认键)`。 */
  private errorMessage(error: Object, key: string, fallback: string): string {
    if (error instanceof Error && error.message.length > 0) {
      return error.message;
    }
    return Strings.get(key, fallback);
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[BookCharacterList] 动作失败：${error.message}`);
    });
  }

  /** 深拷贝一份状态（数组逐项复制），避免把内部引用交给界面。 */
  private snapshot(): CharacterListUiState {
    const source: CharacterListUiState = this.state;
    const characters: CharacterListItemUi[] =
      source.characters.map((item: CharacterListItemUi): CharacterListItemUi => {
        return {
          id: item.id,
          name: item.name,
          avatarUri: item.avatarUri,
          role: item.role,
          summary: item.summary,
          tags: item.tags
        };
      });
    const sheet: CharacterIdentifySheet | undefined =
      source.aiSheet === undefined ? undefined : copyIdentifySheet(source.aiSheet,
        source.aiSheet.loading, source.aiSheet.error, source.aiSheet.candidates,
        source.aiSheet.reasoning, source.aiSheet.toolNames, source.aiSheet.startedAt,
        source.aiSheet.reasoningLevel);
    return {
      bookUrl: source.bookUrl,
      isLoading: source.isLoading,
      roleFilter: source.roleFilter,
      characters: characters,
      aiSheet: sheet,
      isAiSheetVisible: source.isAiSheetVisible
    };
  }

  private mutate(change: (state: CharacterListUiState) => void): void {
    const next: CharacterListUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: CharacterListEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** `CharacterIdentifySheet.copy(...)` 的本地等价物：逐字段拷贝再覆盖指定项。 */
function copyIdentifySheet(source: CharacterIdentifySheet, loading: boolean,
  error: string | undefined, candidates: CharacterIdentifyCandidateUi[], reasoning: string,
  toolNames: string[], startedAt: number, reasoningLevel: string): CharacterIdentifySheet {
  const next: CharacterIdentifySheet = {
    reasoningLevel: reasoningLevel,
    loading: loading,
    error: error,
    candidates: candidates.map((item: CharacterIdentifyCandidateUi): CharacterIdentifyCandidateUi => {
      return {
        id: item.id,
        name: item.name,
        summary: item.summary,
        selected: item.selected
      };
    }),
    reasoning: reasoning,
    toolNames: toolNames.slice(),
    startedAt: startedAt
  };
  return next;
}

/**
 * 上游私有扩展 `List<Candidate>.toCandidateUi()`（:288-297）：
 * `mapIndexed { index, c -> CharacterIdentifyCandidateUi(id = index.toString(), name = c.name,
 * summary = listOf(c.summary, c.evidence).filter(String::isNotBlank).joinToString("\n")) }`。
 *
 * `selected` 取上游 data class 的默认值 `true` —— 识别结果默认全选。
 */
function toCandidateUi(candidates: BookCharacterCandidate[]): CharacterIdentifyCandidateUi[] {
  return candidates.map((candidate: BookCharacterCandidate, index: number): CharacterIdentifyCandidateUi => {
    const parts: string[] = [];
    if (candidate.summary.trim().length > 0) {
      parts.push(candidate.summary);
    }
    if (candidate.evidence.trim().length > 0) {
      parts.push(candidate.evidence);
    }
    return {
      id: `${index}`,
      name: candidate.name,
      summary: parts.join('\n'),
      selected: true
    };
  });
}
