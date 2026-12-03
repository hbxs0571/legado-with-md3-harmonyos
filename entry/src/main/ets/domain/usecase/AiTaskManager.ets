/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/AiTaskManager.kt`（145 行）逐条转换。
 *
 * ## 上游是什么
 * 应用级（application-scoped）的 AI 任务运行器：界面订阅方消失时任务不中断，
 * 结果与终态错误都落成 `AiArtifact` 记录。上游用 `CoroutineScope(SupervisorJob() + Dispatchers.IO)`
 * 跑任务、用 `ConcurrentHashMap<String, Job>` 记录在跑的任务、用
 * `MutableStateFlow<Map<String, AiTaskSnapshot>>` 对外暴露快照、用 `Flow` 让界面订阅。
 *
 * ## 本地为什么这样落
 * ArkTS 没有协程，也没有 Flow，逐项映射如下（每一处都保持上游语义，不做近似）：
 * - `CoroutineScope.launch` → 直接 `await` 一个 Promise 链；`SupervisorJob` 的「一个任务失败不连带
 *   其它任务」由每个任务独立的 `try/catch` 保证（本文件里没有任何共享失败点）。
 * - `ConcurrentHashMap<String, Job>` 的 `isActive` 判定 → `activeTasks: Set<string>`。
 * - `MutableStateFlow<Map<String, AiTaskSnapshot>>` → 私有 `snapshots: Map<string, AiTaskSnapshot>`
 *   **整体替换**（每次 `publish` 新建一个 Map，不原地改），语义与 `MutableStateFlow.update` 一致：
 *   订阅方拿到的永远是某个时刻的完整快照表，不会看到半个更新。
 * - `Flow<AiTaskSnapshot?>` → 监听器注册（`observeTask` / `observeBookTask` 返回取消订阅函数）。
 *   上游 `Flow` 是冷流、每个收集者独立重放当前值；本地的监听器注册时**立即回调一次当前值**，
 *   之后每次 `publish` 再回调，等价于 `StateFlow` 的「订阅即得当前值」。
 * - `CancellationException` 原样抛出 → 本地没有协程取消，`work` 抛出的任何异常都按失败落盘；
 *   上游「取消不写 FAILED」这一分支在本地不存在取消通道，故不设。
 *
 * ## 上游没有的东西，这里也不加
 * 上游没有公开的 `cancel(taskId)`，本文件也不提供——取消只在 `submit` 替换同 id 任务时发生。
 */
import { AiArtifact, AI_ARTIFACT_STATUS_FAILED, AI_ARTIFACT_STATUS_RUNNING, AI_ARTIFACT_STATUS_SUCCESS } from '../../model/AiAssistant';
import { AiArtifactGateway } from '../gateway/AiArtifactGateway';

/** 上游 `data class AiTaskSnapshot`。字段顺序与默认值照抄。 */
export interface AiTaskSnapshot {
  id: string;
  taskType: string;
  bookUrl: string;
  chapterIndex?: number;
  status: number;
  output?: string;
  reasoning: string;
  toolNames: string[];
  errorMessage?: string;
}

/** 上游 `interface AiTaskReporter`：任务体内向外汇报进度。 */
export interface AiTaskReporter {
  appendContent(text: string): void;
  appendReasoning(text: string): void;
  reportToolCall(name: string): void;
}

/** 上游 `work: suspend AiTaskReporter.() -> String`：以 reporter 为接收者的挂起函数。 */
export type AiTaskWork = (reporter: AiTaskReporter) => Promise<string>;

/** 订阅回调。参数为当前快照；任务从未存在过时为 `undefined`（对应上游 `Flow<AiTaskSnapshot?>`）。 */
export type AiTaskListener = (snapshot: AiTaskSnapshot | undefined) => void;

/** 取消订阅函数。 */
export type AiTaskUnsubscribe = () => void;

/**
 * 上游 `error.localizedMessage ?: error.javaClass.simpleName` 的本地等价物。
 *
 * JS 里 `error.name` 就是构造器名（`BusinessError` / `TypeError` / `Error`…），
 * 与 JVM 的 `simpleName` 同义；`message` 为空时才退到它。
 */
function aiTaskErrorMessage(error: Error): string {
  if (error === undefined || error === null) {
    return 'Error';
  }
  const message: string = error.message;
  if (message !== undefined && message !== null && message.length > 0) {
    return message;
  }
  const name: string = error.name;
  if (name !== undefined && name !== null && name.length > 0) {
    return name;
  }
  return 'Error';
}

/** 上游 `AiArtifact.copy(...)` 的本地等价物：逐字段拷贝再覆盖指定项。 */
function copyArtifact(artifact: AiArtifact, status: number, output: string | undefined,
  errorMessage: string | undefined, updatedAt: number): AiArtifact {
  const copy: AiArtifact = {
    id: artifact.id,
    taskType: artifact.taskType,
    bookUrl: artifact.bookUrl,
    chapterIndex: artifact.chapterIndex,
    contentHash: artifact.contentHash,
    promptHash: artifact.promptHash,
    modelProfileId: artifact.modelProfileId,
    status: status,
    output: output,
    errorMessage: errorMessage,
    schemaVersion: artifact.schemaVersion,
    createdAt: artifact.createdAt,
    updatedAt: updatedAt,
  };
  return copy;
}

/** 上游 `AiTaskSnapshot.copy(...)` 的本地等价物。 */
function copySnapshot(snapshot: AiTaskSnapshot, output: string | undefined, reasoning: string,
  toolNames: string[], errorMessage: string | undefined): AiTaskSnapshot {
  const copy: AiTaskSnapshot = {
    id: snapshot.id,
    taskType: snapshot.taskType,
    bookUrl: snapshot.bookUrl,
    chapterIndex: snapshot.chapterIndex,
    status: snapshot.status,
    output: output,
    reasoning: reasoning,
    toolNames: toolNames,
    errorMessage: errorMessage,
  };
  return copy;
}

/**
 * 上游 `class AiTaskManager(aiArtifactGateway: AiArtifactGateway)`。
 */
export class AiTaskManager {
  private readonly artifactGateway: AiArtifactGateway;
  /** 上游 `jobs` 的 `isActive` 判定面：只记「还在跑」的 id。 */
  private readonly activeTasks: Set<string> = new Set<string>();
  /** 上游 `snapshots: MutableStateFlow<Map<String, AiTaskSnapshot>>`。 */
  private snapshots: Map<string, AiTaskSnapshot> = new Map<string, AiTaskSnapshot>();
  /** 按 taskId 订阅的监听器（上游 `observeTask`）。 */
  private readonly taskListeners: Map<string, AiTaskListener[]> = new Map<string, AiTaskListener[]>();
  /** 按 (bookUrl, taskType, chapterIndex) 订阅的监听器（上游 `observeBookTask`）。 */
  private readonly bookListeners: AiBookTaskListener[] = [];

  constructor(artifactGateway: AiArtifactGateway) {
    this.artifactGateway = artifactGateway;
  }

  /**
   * 上游 `observeTask(taskId): Flow<AiTaskSnapshot?>`。
   *
   * 注册即回调一次当前快照，之后每次 `publish` 再回调；返回取消订阅函数。
   */
  observeTask(taskId: string, listener: AiTaskListener): AiTaskUnsubscribe {
    const existing: AiTaskListener[] = this.taskListeners.get(taskId) ?? [];
    existing.push(listener);
    this.taskListeners.set(taskId, existing);
    listener(this.snapshots.get(taskId));
    return (): void => {
      const current: AiTaskListener[] = this.taskListeners.get(taskId) ?? [];
      const index: number = current.indexOf(listener);
      if (index >= 0) {
        current.splice(index, 1);
      }
      if (current.length === 0) {
        this.taskListeners.delete(taskId);
      }
    };
  }

  /**
   * 上游 `observeBookTask(bookUrl, taskType, chapterIndex?): Flow<AiTaskSnapshot?>`。
   *
   * 上游语义：从快照表里取**最后一个**匹配 `bookUrl` + `taskType`（且 `chapterIndex` 为 null 时不比对，
   * 否则要求相等）的快照。`lastOrNull` 依赖 Map 的插入顺序，本地 `Map` 同样保持插入顺序，
   * `publish` 整体替换时按原顺序重建，顺序语义一致。
   */
  observeBookTask(bookUrl: string, taskType: string, chapterIndex: number | undefined,
    listener: AiTaskListener): AiTaskUnsubscribe {
    const registration: AiBookTaskListener = {
      bookUrl: bookUrl,
      taskType: taskType,
      chapterIndex: chapterIndex,
      listener: listener,
    };
    this.bookListeners.push(registration);
    listener(this.findBookSnapshot(bookUrl, taskType, chapterIndex));
    return (): void => {
      const index: number = this.bookListeners.indexOf(registration);
      if (index >= 0) {
        this.bookListeners.splice(index, 1);
      }
    };
  }

  /** 同步读当前快照（上游没有此方法，本地为「不订阅也要读一次」的场景提供，不改变任何状态）。 */
  currentSnapshot(taskId: string): AiTaskSnapshot | undefined {
    return this.snapshots.get(taskId);
  }

  /**
   * 上游 `submit(artifact: AiArtifact, work: suspend AiTaskReporter.() -> String): String`。
   *
   * 三处必须照搬的语义：
   * 1. **同 id 已在跑则直接返回 id**，不重复启动（`jobs[id]?.takeIf { it.isActive }?.let { return id }`）。
   * 2. **先同步 publish RUNNING**，再异步落盘 + 执行；界面不会看到「已启动但快照还是旧状态」的空窗。
   * 3. **成功/失败都落盘并 publish**，且发布时把任务体内累积的 `reasoning`/`toolNames` 合并回去
   *    （上游 `withProgress`）——否则进度信息会在终态发布时丢掉。
   *
   * 返回 `artifact.id`（与上游一致，同步返回）。
   */
  submit(artifact: AiArtifact, work: AiTaskWork): string {
    if (this.activeTasks.has(artifact.id)) {
      return artifact.id;
    }
    this.publish(AiTaskManager.snapshotOf(artifact, AI_ARTIFACT_STATUS_RUNNING));
    this.activeTasks.add(artifact.id);
    this.runTask(artifact, work);
    return artifact.id;
  }

  /**
   * 上游 `scope.launch { ... }` 的本地等价物。
   *
   * 用 `.then/.catch` 而不是 `void expr`：ArkTS 不允许丢弃 Promise，
   * 且这样能保证任何抛出都被本函数吸收，不会变成未处理的 rejection。
   */
  private runTask(artifact: AiArtifact, work: AiTaskWork): void {
    const running: AiArtifact = copyArtifact(artifact, AI_ARTIFACT_STATUS_RUNNING,
      artifact.output, artifact.errorMessage, Date.now());
    this.artifactGateway.upsertArtifact(running)
      .then((): Promise<string> => work(new AiTaskReporterImpl(this, artifact.id)))
      .then((output: string): Promise<void> => {
        const success: AiArtifact = copyArtifact(artifact, AI_ARTIFACT_STATUS_SUCCESS,
          output, undefined, Date.now());
        return this.artifactGateway.upsertArtifact(success)
          .then((): void => {
            this.publish(this.withProgress(AiTaskManager.snapshotOf(success, AI_ARTIFACT_STATUS_SUCCESS)));
          });
      })
      .catch((error: Error): Promise<void> => {
        const failed: AiArtifact = copyArtifact(artifact, AI_ARTIFACT_STATUS_FAILED,
          artifact.output, aiTaskErrorMessage(error), Date.now());
        return this.artifactGateway.upsertArtifact(failed)
          .then((): void => {
            this.publish(this.withProgress(AiTaskManager.snapshotOf(failed, AI_ARTIFACT_STATUS_FAILED)));
          });
      })
      .then((): void => {
        this.activeTasks.delete(artifact.id);
      })
      .catch((error: Error): void => {
        // 落盘本身失败：任务已经结束，至少要把在跑标记清掉，避免同 id 永远无法重提。
        this.activeTasks.delete(artifact.id);
        this.publish(this.withProgress(AiTaskManager.snapshotOf(
          copyArtifact(artifact, AI_ARTIFACT_STATUS_FAILED, artifact.output,
            aiTaskErrorMessage(error), Date.now()), AI_ARTIFACT_STATUS_FAILED)));
      });
  }

  /** 上游 `private fun publish(snapshot: AiTaskSnapshot)`：整体替换快照表并通知订阅方。 */
  private publish(snapshot: AiTaskSnapshot): void {
    const next: Map<string, AiTaskSnapshot> = new Map<string, AiTaskSnapshot>();
    this.snapshots.forEach((value: AiTaskSnapshot, key: string): void => {
      next.set(key, value);
    });
    next.set(snapshot.id, snapshot);
    this.snapshots = next;
    const taskSubscribers: AiTaskListener[] = this.taskListeners.get(snapshot.id) ?? [];
    for (const subscriber of taskSubscribers) {
      subscriber(snapshot);
    }
    for (const registration of this.bookListeners) {
      const matched: AiTaskSnapshot | undefined = this.findBookSnapshot(registration.bookUrl,
        registration.taskType, registration.chapterIndex);
      registration.listener(matched);
    }
  }

  /** 上游 `AiArtifact.toSnapshot(status = this.status)`。 */
  private static snapshotOf(artifact: AiArtifact, status: number): AiTaskSnapshot {
    const snapshot: AiTaskSnapshot = {
      id: artifact.id,
      taskType: artifact.taskType,
      bookUrl: artifact.bookUrl,
      chapterIndex: artifact.chapterIndex,
      status: status,
      output: artifact.output,
      reasoning: '',
      toolNames: [],
      errorMessage: artifact.errorMessage,
    };
    return snapshot;
  }

  /** 上游 `AiTaskSnapshot.withProgress(taskId)`：把任务体内累积的进度合并回终态快照。 */
  private withProgress(snapshot: AiTaskSnapshot): AiTaskSnapshot {
    const active: AiTaskSnapshot | undefined = this.snapshots.get(snapshot.id);
    if (active === undefined) {
      return snapshot;
    }
    return copySnapshot(snapshot, snapshot.output, active.reasoning, active.toolNames, snapshot.errorMessage);
  }

  /** 上游 `snapshots.map { it.values.lastOrNull { ... } }` 的匹配规则。 */
  private findBookSnapshot(bookUrl: string, taskType: string, chapterIndex: number | undefined): AiTaskSnapshot | undefined {
    let matched: AiTaskSnapshot | undefined = undefined;
    this.snapshots.forEach((snapshot: AiTaskSnapshot): void => {
      if (snapshot.bookUrl !== bookUrl || snapshot.taskType !== taskType) {
        return;
      }
      if (chapterIndex !== undefined && snapshot.chapterIndex !== chapterIndex) {
        return;
      }
      matched = snapshot;
    });
    return matched;
  }

  /**
   * 上游 `inner class Reporter(taskId)`：三个方法都用 `snapshots.update { ... }` 追加。
   * 放在外部类里是为了让 `publish` 与 `withProgress` 的私有语义只在一个地方。
   */
  appendContent(taskId: string, text: string): void {
    const snapshot: AiTaskSnapshot | undefined = this.snapshots.get(taskId);
    if (snapshot === undefined) {
      return;
    }
    const output: string = (snapshot.output ?? '') + text;
    this.publish(copySnapshot(snapshot, output, snapshot.reasoning, snapshot.toolNames, snapshot.errorMessage));
  }

  appendReasoning(taskId: string, text: string): void {
    const snapshot: AiTaskSnapshot | undefined = this.snapshots.get(taskId);
    if (snapshot === undefined) {
      return;
    }
    this.publish(copySnapshot(snapshot, snapshot.output, snapshot.reasoning + text,
      snapshot.toolNames, snapshot.errorMessage));
  }

  reportToolCall(taskId: string, name: string): void {
    const snapshot: AiTaskSnapshot | undefined = this.snapshots.get(taskId);
    if (snapshot === undefined) {
      return;
    }
    const names: string[] = [];
    for (const existing of snapshot.toolNames) {
      if (names.indexOf(existing) < 0) {
        names.push(existing);
      }
    }
    if (names.indexOf(name) < 0) {
      names.push(name);
    }
    this.publish(copySnapshot(snapshot, snapshot.output, snapshot.reasoning, names, snapshot.errorMessage));
  }
}

/** 上游 `observeBookTask` 的订阅登记。 */
interface AiBookTaskListener {
  bookUrl: string;
  taskType: string;
  chapterIndex: number | undefined;
  listener: AiTaskListener;
}

/** 上游 `inner class Reporter(taskId) : AiTaskReporter`。 */
class AiTaskReporterImpl implements AiTaskReporter {
  private readonly manager: AiTaskManager;
  private readonly taskId: string;

  constructor(manager: AiTaskManager, taskId: string) {
    this.manager = manager;
    this.taskId = taskId;
  }

  appendContent(text: string): void {
    this.manager.appendContent(this.taskId, text);
  }

  appendReasoning(text: string): void {
    this.manager.appendReasoning(this.taskId, text);
  }

  reportToolCall(name: string): void {
    this.manager.reportToolCall(this.taskId, name);
  }
}
