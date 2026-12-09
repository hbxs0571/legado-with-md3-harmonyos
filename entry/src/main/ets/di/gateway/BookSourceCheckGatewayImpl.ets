import {
  BookSourceCheckFailure,
  BookSourceCheckGateway,
  BookSourceCheckResult,
  BookSourceCheckState,
  BookSourceCheckStatus
} from '../../domain/gateway/BookSourceCheckGateway';
import {
  BookSourceCheckCoordinator,
  BookSourceCheckOptions,
  BookSourceCheckResult as LocalResult,
  BookSourceCheckState as LocalState
} from '../../bookSource/BookSourceCheckCoordinator';
import { CheckSourceSettingsRepository } from '../../data/repository/CheckSourceSettingsRepository';
import { appContext } from '../AppContext';

/**
 * 书源校验，对齐上游 `data/repository/BookSourceCheckRepository.kt`。
 *
 * 本地把校验流程放在 `bookSource/BookSourceCheckCoordinator`（静态类，页面直接调），
 * 这里只做「领域接口 ↔ 协调器」的适配：
 * ①状态里的 `results` 上游是 `Map<String, BookSourceCheckResult>`，领域接口用
 *   `Record<string, BookSourceCheckResult>`，逐条搬；
 * ②本地状态类型是字符串联合，领域接口是枚举，逐条映射；
 * ③校验选项不来自调用方，按上游 `check(sourceIds, keyword)` 的语义从
 *   `CheckSourceSettingsRepository` 现读（上游 Repository 构造注入了该 gateway）。
 *
 * 与上游的一处已知差异（不在本适配层，记在协调器文件头）：本地没有协程，
 * 超时用闸门标记 + 掐断在途 HTTP 实现；「js失效」按消息特征识别。
 */
export class BookSourceCheckGatewayImpl implements BookSourceCheckGateway {
  private readonly settingsRepository: CheckSourceSettingsRepository;

  constructor(settingsRepository: CheckSourceSettingsRepository) {
    this.settingsRepository = settingsRepository;
  }

  get state(): Promise<BookSourceCheckState> {
    return Promise.resolve(BookSourceCheckGatewayImpl.toDomainState(BookSourceCheckCoordinator.currentState()));
  }

  async check(sourceIds: string[], keyword: string): Promise<void> {
    const settings = await this.settingsRepository.load(appContext());
    const options: BookSourceCheckOptions = {
      // 上游 `settings.timeoutMillis`（毫秒），协调器按秒计时。
      timeoutSeconds: Math.floor((settings.timeoutMillis ?? 180000) / 1000),
      checkSearch: settings.checkSearch === true,
      checkDiscovery: settings.checkDiscovery === true,
      checkInfo: settings.checkInfo === true,
      checkCategory: settings.checkCategory === true,
      checkContent: settings.checkContent === true
    };
    // 协调器内部对「已在跑 / 空列表」直接返回 false，不抛错，与上游 `return` 一致。
    await BookSourceCheckCoordinator.check(sourceIds, keyword, options, appContext());
  }

  private static toDomainState(state: LocalState): BookSourceCheckState {
    const results: Record<string, BookSourceCheckResult> = {};
    state.results.forEach((result: LocalResult, url: string) => {
      results[url] = BookSourceCheckGatewayImpl.toDomainResult(result);
    });
    return {
      isRunning: state.isRunning,
      total: state.total,
      completed: state.completed,
      currentSourceName: state.currentSourceName,
      results: results
    };
  }

  private static toDomainResult(result: LocalResult): BookSourceCheckResult {
    const mapped: BookSourceCheckResult = {
      status: BookSourceCheckGatewayImpl.toDomainStatus(result.status)
    };
    if (result.failure !== undefined) {
      mapped.failure = BookSourceCheckGatewayImpl.toDomainFailure(result.failure);
    }
    if (result.detail !== undefined) {
      mapped.detail = result.detail;
    }
    return mapped;
  }

  private static toDomainStatus(status: string): BookSourceCheckStatus {
    if (status === 'Running') { return BookSourceCheckStatus.Running; }
    if (status === 'Succeeded') { return BookSourceCheckStatus.Succeeded; }
    if (status === 'Failed') { return BookSourceCheckStatus.Failed; }
    if (status === 'Cancelled') { return BookSourceCheckStatus.Cancelled; }
    return BookSourceCheckStatus.Pending;
  }

  private static toDomainFailure(failure: string): BookSourceCheckFailure {
    if (failure === 'SourceMissing') { return BookSourceCheckFailure.SourceMissing; }
    if (failure === 'SaveFailed') { return BookSourceCheckFailure.SaveFailed; }
    if (failure === 'Incomplete') { return BookSourceCheckFailure.Incomplete; }
    return BookSourceCheckFailure.CheckFailed;
  }
}
