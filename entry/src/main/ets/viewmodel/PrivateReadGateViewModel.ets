/**
 * 阅读器入口私密闸门容器。
 *
 * 逐项对齐上游 `ui/widget/components/privacy/PrivateReadGateViewModel.kt`（112 行）。
 *
 * 上游的定位（文件头注释原文）：私密判定原先只存在于书架卡片与书籍详情页两个 UI 点，
 * 于是任何**绕过这两个点**直接进阅读器的路径（阅读记录、通知栏继续阅读、深链、文件关联、
 * 导入完成、音频播放页…）都能在未授权状态下读到正文。这里把它收敛成阅读器路由入口这一处的
 * 唯一闸门，而不是给每个入口各打一个补丁——后者必然漏。
 *
 * 与上游的四处结构差异（都是平台形态，不是简化）：
 * 1. 上游 `init` 里两条 `collect` 把 `state` / `settings` 灌进 UiState；本地没有 Flow，
 *    改为 `initialize(...)` 时各取一次 + `refresh()` 供宿主在回到前台时重取。
 * 2. 上游 `resolve` 的入参是 `String?`；本地 ArkTS 没有可空字符串参数的习惯用法，
 *    用空串表示「按阅读器自己的回退规则解析」（`BookRepository.getLastReadBook`）。
 * 3. 上游 `hasResolved` / `resolvedKey` 两个字段保留：避免重组时重复查库。
 * 4. 上游 `verifyPassword` 失败只发 Effect；本地同口径，**不**在容器里改 UiState——
 *    解锁成功与否由 `access` 变化体现，这正是上游「isLocked 是派生属性」的设计。
 */

import { Context } from '@kit.AbilityKit';
import {
  PrivateReadGateEffect,
  PrivateReadGateIntent,
  PrivateReadGateUiState,
  emptyPrivateReadGateUiState,
  privateReadGateEffectNavigateToLocalPasswordSettings,
  privateReadGateEffectShowMessage,
  privateReadGateTarget,
  PRIVATE_UNLOCK_PASSWORD_ERROR
} from '../domain/contract/PrivateReadGateContract';
import { PrivateAccessGateway } from '../domain/gateway/PrivateAccessGateway';
import { PrivateContentGateway } from '../domain/gateway/PrivateContentGateway';
import {
  PrivateAccessState,
  PrivateBookFacts,
  PrivateUnlockTarget,
  privateUnlockBook
} from '../domain/model/PrivateAccess';
import { PrivateAccessSettings } from '../domain/model/settings/PrivateAccessSettings';
import { Book } from '../model/Book';
import { BookRepository } from '../data/repository/BookRepository';

/** UiState 的可变实现：`snapshot()` 逐字段重建，ArkTS 不能 spread。 */
export class PrivateReadGateUiStateModel implements PrivateReadGateUiState {
  isChecking: boolean = true;
  bookUrl: string = '';
  facts: PrivateBookFacts;
  access: PrivateAccessState;
  settings: PrivateAccessSettings;

  constructor() {
    const empty = emptyPrivateReadGateUiState();
    this.facts = empty.facts;
    this.access = empty.access;
    this.settings = empty.settings;
  }

  clone(): PrivateReadGateUiStateModel {
    const next = new PrivateReadGateUiStateModel();
    next.isChecking = this.isChecking;
    next.bookUrl = this.bookUrl;
    next.facts = { isPrivate: this.facts.isPrivate, groupMask: this.facts.groupMask };
    next.access = {
      isUnlocked: this.access.isUnlocked,
      hasPassword: this.access.hasPassword,
      isAppStartVerified: this.access.isAppStartVerified,
      biometricStatus: this.access.biometricStatus,
      biometricEnabled: this.access.biometricEnabled,
      grantedBookUrls: new Set<string>(Array.from(this.access.grantedBookUrls)),
      grantedGroupIds: new Set<number>(Array.from(this.access.grantedGroupIds)),
      isEnabled: this.access.isEnabled
    };
    next.settings = {
      verifyOnEnterGroup: this.settings.verifyOnEnterGroup,
      verifyOnOpenBook: this.settings.verifyOnOpenBook,
      verifyOnAppStart: this.settings.verifyOnAppStart,
      unlockScope: this.settings.unlockScope,
      enabled: this.settings.enabled,
      backgroundGraceSeconds: this.settings.backgroundGraceSeconds
    };
    return next;
  }
}

export class PrivateReadGateViewModel {
  private state: PrivateReadGateUiStateModel = new PrivateReadGateUiStateModel();
  private stateSink: ((state: PrivateReadGateUiState) => void) | undefined = undefined;
  private effectSink: ((effect: PrivateReadGateEffect) => void) | undefined = undefined;

  private accessGateway: PrivateAccessGateway | undefined = undefined;
  private contentGateway: PrivateContentGateway | undefined = undefined;
  private books: BookRepository | undefined = undefined;
  /** 上游容器能从 `LocalContext` 拿到宿主 Context；本地由 `initialize` 传入并保存。 */
  private contextValue: Context | undefined = undefined;

  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  /** 上游 `resolvedKey`：已判定过的入参，避免重组时重复查库。 */
  private resolvedKey: string = '';
  /** 上游 `hasResolved`。 */
  private hasResolved: boolean = false;

  bindStateSink(sink: (state: PrivateReadGateUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: PrivateReadGateEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): PrivateReadGateUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 上游 `init { collect(state) + collect(settings) }`。
   *
   * 幂等：重复调用只重取一次状态，不会重复订阅或重复查库。
   */
  initialize(context: Context, accessGateway: PrivateAccessGateway, contentGateway: PrivateContentGateway,
    books: BookRepository): void {
    this.contextValue = context;
    this.accessGateway = accessGateway;
    this.contentGateway = contentGateway;
    this.books = books;
    if (this.initialized) {
      this.enqueue((): Promise<void> => this.reload());
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.reload());
  }

  /** 宿主在回到前台 / 从设置页返回时调用：重取 access 与 settings。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.reload());
  }

  onIntent(intent: PrivateReadGateIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: PrivateReadGateIntent): Promise<void> {
    switch (intent.kind) {
      case 'Resolve':
        await this.resolve(intent.bookUrl);
        return;
      case 'SubmitPassword':
        await this.submitPassword(intent.password);
        return;
      case 'OpenLocalPasswordSettings':
        this.emit(privateReadGateEffectNavigateToLocalPasswordSettings());
        return;
      case 'RevokeGrant':
        await this.revokeGrant(intent.revokeBookUrl);
        return;
      default:
        return;
    }
  }

  private async reload(): Promise<void> {
    const gateway = this.accessGateway;
    if (gateway === undefined) {
      return;
    }
    const access: PrivateAccessState = await gateway.state;
    const settings: PrivateAccessSettings = await gateway.settings;
    this.mutate((next: PrivateReadGateUiStateModel): void => {
      next.access = access;
      next.settings = settings;
    });
  }

  /**
   * 上游 `resolve(bookUrl: String?)`。
   *
   * bookUrl 为空时按**阅读器自己的回退规则**（`BookRepository.getLastReadBook`）解析目标：
   * 闸门必须与阅读器看到同一本书，否则会出现「放行了 A、打开的却是 B」。
   */
  private async resolve(bookUrl: string): Promise<void> {
    if (this.hasResolved && this.resolvedKey === bookUrl) {
      return;
    }
    this.hasResolved = true;
    this.resolvedKey = bookUrl;

    let url = bookUrl;
    if (url.length === 0) {
      const books = this.books;
      if (books !== undefined) {
        const last: Book | undefined = await books.lastReadBook(this.context());
        url = last === undefined ? '' : books.bookUrlOf(last);
      }
    }

    let facts: PrivateBookFacts = { isPrivate: false, groupMask: 0 };
    if (url.length > 0) {
      const content = this.contentGateway;
      if (content !== undefined) {
        facts = await content.factsOf(url);
      }
    }

    this.mutate((next: PrivateReadGateUiStateModel): void => {
      next.isChecking = false;
      next.bookUrl = url;
      next.facts = facts;
    });
  }

  /**
   * 上游 `submitPassword(password: String)`。
   *
   * 成功后不需要任何「继续打开」的回调：授权集合变化会让 `isLocked` 自然翻假，
   * 内容分支自己就接上了。失败只发 Effect（上游 `private_unlock_password_error`）。
   */
  private async submitPassword(password: string): Promise<void> {
    if (password.length === 0) {
      return;
    }
    const target: PrivateUnlockTarget | undefined = privateReadGateTarget(this.snapshot());
    if (target === undefined) {
      return;
    }
    const gateway = this.accessGateway;
    if (gateway === undefined) {
      return;
    }
    let verified = false;
    try {
      verified = await gateway.verifyPassword(password, target);
    } catch (error) {
      console.error(`验证本地密码失败：${error instanceof Error ? error.message : error}`);
      verified = false;
    }
    if (!verified) {
      this.emit(privateReadGateEffectShowMessage(PRIVATE_UNLOCK_PASSWORD_ERROR));
      return;
    }
    // 授权已由网关写入；重取一次让 isLocked 立刻翻假。
    await this.reload();
  }

  /**
   * 上游 `revokeGrant(bookUrl: String)`。
   *
   * 离开阅读器即撤销这次的一次性授权：授权范围是「这一次阅读」而不是「这个会话」，
   * 不撤的话回到书架卡片仍是解锁态，与「每次打开都要验证」的语义不符。
   */
  private async revokeGrant(bookUrl: string): Promise<void> {
    if (bookUrl.length === 0) {
      return;
    }
    const gateway = this.accessGateway;
    if (gateway === undefined) {
      return;
    }
    gateway.revoke(privateUnlockBook(bookUrl));
    // 上游 `state` 是网关推的 Flow，撤销后会自动重发；本地 `state` 是现拼的快照，
    // 不回读的话容器里的 grantedBookUrls 还留着这本，判定不会翻回锁定。
    await this.reload();
  }

  /** 上游 `LocalContext.current` 的等价物：宿主在 `initialize` 时传入。 */
  private context(): Context {
    const context = this.contextValue;
    if (context === undefined) {
      throw new Error('PrivateReadGateViewModel 尚未初始化：先调 initialize(context, ...)');
    }
    return context;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[PrivateReadGateViewModel] ${error.message}`);
    });
  }

  private snapshot(): PrivateReadGateUiStateModel {
    return this.state.clone();
  }

  private mutate(change: (next: PrivateReadGateUiStateModel) => void): void {
    const next = this.snapshot();
    change(next);
    this.state = next;
    if (this.stateSink !== undefined) {
      this.stateSink(next);
    }
  }

  private emit(effect: PrivateReadGateEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
