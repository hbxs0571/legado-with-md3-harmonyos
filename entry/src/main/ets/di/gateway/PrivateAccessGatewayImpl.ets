import { common } from '@kit.AbilityKit';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';
import { PrivateAccessGateway } from '../../domain/gateway/PrivateAccessGateway';
import {
  PrivateAccessSettings as DomainPrivateAccessSettings
} from '../../domain/model/settings/PrivateAccessSettings';
import {
  PrivateAccessState,
  PrivateBiometricStatus as DomainBiometricStatus,
  PrivateUnlockBookTarget,
  PrivateUnlockGroupTarget,
  PrivateUnlockScope,
  PrivateUnlockTarget
} from '../../domain/model/PrivateAccess';
import {
  PrivateAccessSettings as LocalPrivateAccessSettings,
  PrivateBiometricStatus as LocalBiometricStatus,
  PRIVATE_STORE_APP_START_VERIFIED,
  PRIVATE_STORE_BIOMETRIC_ENABLED,
  PRIVATE_STORE_BIOMETRIC_STATUS,
  PRIVATE_STORE_ENABLED,
  PRIVATE_STORE_GRANTED_BOOK_KEYS,
  PRIVATE_STORE_GRANTED_GROUP_IDS,
  PRIVATE_STORE_UNLOCKED,
  PRIVATE_UNLOCK_APP_SESSION,
  PRIVATE_UNLOCK_EVERY_TIME,
  PRIVATE_UNLOCK_UNTIL_BACKGROUND
} from '../../data/repository/PrivateAccessRepository';

/**
 * 私密访问网关实现，对应上游
 * `app/src/main/java/io/legado/app/data/repository/PrivateAccessRepository.kt`。
 *
 * 这一层只做三件事：
 * 1. **口径互转**：本地 `data/PrivateAccessRepository.ets` 用数字码（`PRIVATE_UNLOCK_*` /
 *    `PrivateBiometricStatus` 数字枚举）落盘，领域层用字符串枚举（与上游 Kotlin 枚举同名同值）。
 *    两边都在本文件里一对一转换，不在别处再写第二套映射。
 * 2. **把「校验」与「授权」拼起来**：本地仓储的 `verifyPassword` 只回答「密码对不对」，
 *    授权由 `unlock` / `grant` / `markAppStartVerified` 三个动作表达；上游是一个
 *    `verifyPassword(password, target)` 内部按 `unlockScope` 分派。分派逻辑照抄在上面的
 *    `verifyPassword` 里——因为这是唯一知道「这次验证是为了看什么」的地方。
 * 3. **串行化校验+授权**：上游用 `unlockMutex` 保证并发两次验证不会「其中一次白验」。
 *    ArkTS 没有 Mutex，本地用一个模块级 Promise 链把这两步串起来（`withUnlockLock`）。
 *    不做的话，并发场景下会出现「A 校验通过但授权被 B 的 lock 清掉」。
 *
 * 与上游的平台差异（能力边界，不是简化）：
 * * 上游 `verifyPasswordOnly` 与 `verifyPassword` 是两条不同的实现（前者不碰授权）。
 *   本地仓储的 `verifyPassword` 本来就只校验，所以这里两条都走它；但保留两个方法名，
 *   让调用点的意图可读（见 `PrivateAccessGateway.verifyPasswordOnly` 的注释）。
 * * 上游 `onAppBackground` 内部判 `unlockScope != UntilBackground` 就直接 return；
 *   本地仓储的 `onBackground` 已经实现了同一条判定，这里直接转发，不再判一次。
 */

/** 数字解锁档 → 领域枚举。认不出时按上游 `entries.firstOrNull ?: AppSession` 的口径回落。 */
function toDomainUnlockScope(scope: number): PrivateUnlockScope {
  if (scope === PRIVATE_UNLOCK_EVERY_TIME) {
    return PrivateUnlockScope.EveryTime;
  }
  if (scope === PRIVATE_UNLOCK_UNTIL_BACKGROUND) {
    return PrivateUnlockScope.UntilBackground;
  }
  return PrivateUnlockScope.AppSession;
}

/** 领域枚举 → 数字解锁档。 */
function toLocalUnlockScope(scope: PrivateUnlockScope): number {
  if (scope === PrivateUnlockScope.EveryTime) {
    return PRIVATE_UNLOCK_EVERY_TIME;
  }
  if (scope === PrivateUnlockScope.UntilBackground) {
    return PRIVATE_UNLOCK_UNTIL_BACKGROUND;
  }
  return PRIVATE_UNLOCK_APP_SESSION;
}

/**
 * 数字能力态 → 领域枚举。
 *
 * `NOT_SET_PASSWORD` 在领域层没有对应值：上游把它当能力态的一个取值，本地 `detectBiometricStatus`
 * 也返回它，但领域枚举只建模「设备能力」五值。这里映射成 `Unavailable`——
 * 语义是「此刻不能用生物快捷」，与上游 `canUseBiometricShortcut` 的判定结果一致
 * （`biometricEnabled && status == Available`），且不会伪造出「可用」。
 */
function toDomainBiometricStatus(status: LocalBiometricStatus): DomainBiometricStatus {
  if (status === LocalBiometricStatus.AVAILABLE) {
    return DomainBiometricStatus.Available;
  }
  if (status === LocalBiometricStatus.NOT_ENROLLED) {
    return DomainBiometricStatus.NotEnrolled;
  }
  if (status === LocalBiometricStatus.NO_HARDWARE) {
    return DomainBiometricStatus.NoHardware;
  }
  if (status === LocalBiometricStatus.UNAVAILABLE) {
    return DomainBiometricStatus.Unavailable;
  }
  return DomainBiometricStatus.Unavailable;
}

/** 本地设置快照 → 领域设置项（丢掉 `hasPassword` / `unlocked` 两个能力状态字段）。 */
function toDomainSettings(local: LocalPrivateAccessSettings): DomainPrivateAccessSettings {
  return {
    verifyOnEnterGroup: local.verifyOnEnterGroup,
    verifyOnOpenBook: local.verifyOnOpenBook,
    verifyOnAppStart: local.verifyOnAppStart,
    unlockScope: toDomainUnlockScope(local.unlockScope),
    enabled: local.enabled,
    backgroundGraceSeconds: local.backgroundGraceSeconds
  };
}

/** 领域设置项 → 本地设置快照（能力状态字段从当前快照继承，不由变换结果决定）。 */
function toLocalSettings(domain: DomainPrivateAccessSettings,
  current: LocalPrivateAccessSettings): LocalPrivateAccessSettings {
  return {
    enabled: domain.enabled,
    hasPassword: current.hasPassword,
    unlockScope: toLocalUnlockScope(domain.unlockScope),
    unlocked: current.unlocked,
    verifyOnEnterGroup: domain.verifyOnEnterGroup,
    verifyOnOpenBook: domain.verifyOnOpenBook,
    verifyOnAppStart: domain.verifyOnAppStart,
    backgroundGraceSeconds: domain.backgroundGraceSeconds
  };
}

/**
 * 模块级串行链，等价上游 `unlockMutex`。
 * 只包住「校验 + 授权」这两步，不包读状态——读状态是同步的，包进去只会让并发读排更长的队。
 */
let unlockChain: Promise<void> = Promise.resolve();

function withUnlockLock<T>(body: () => Promise<T>): Promise<T> {
  const next = unlockChain.then(body, body);
  // 链上只保留「已完成」这一事实，不传播失败：一次校验失败不该卡住后续所有验证。
  unlockChain = next.then((): void => {
  }, (): void => {
  });
  return next;
}

export class PrivateAccessGatewayImpl implements PrivateAccessGateway {
  /** 取上下文：`EntryAbility.onCreate` 已 `setAppContext`，这里只做取用。 */
  private context(): common.Context {
    return appContext();
  }

  /**
   * 当前访问状态。
   *
   * 上游是 `state: Flow<PrivateAccessState>` 由六路 combine；本地没有 Flow，改为
   * 「调用时现拼」——所有输入都在 AppStorage 里同步可读，现拼比维护一份可能过期的缓存更稳。
   * 生物能力态取 `PRIVATE_STORE_BIOMETRIC_STATUS`（由 `refreshBiometricStatus` 刷新），
   * 未探测过时现探一次并落进 AppStorage，避免首帧显示成 `Unavailable`。
   */
  get state(): Promise<PrivateAccessState> {
    const repository = appContainer().privateAccess;
    const local = repository.get();
    let status = AppStorage.get<number>(PRIVATE_STORE_BIOMETRIC_STATUS);
    if (status === undefined) {
      repository.refreshBiometricStatus();
      status = AppStorage.get<number>(PRIVATE_STORE_BIOMETRIC_STATUS);
    }
    const biometricStatus = toDomainBiometricStatus(
      (status === undefined ? LocalBiometricStatus.UNAVAILABLE : status) as LocalBiometricStatus);
    const bookUrls = AppStorage.get<string[]>(PRIVATE_STORE_GRANTED_BOOK_KEYS) ?? [];
    const groupIds = AppStorage.get<number[]>(PRIVATE_STORE_GRANTED_GROUP_IDS) ?? [];
    const state: PrivateAccessState = {
      isUnlocked: local.unlocked,
      hasPassword: local.hasPassword,
      isAppStartVerified: AppStorage.get<boolean>(PRIVATE_STORE_APP_START_VERIFIED) === true,
      biometricStatus: biometricStatus,
      biometricEnabled: AppStorage.get<boolean>(PRIVATE_STORE_BIOMETRIC_ENABLED) === true,
      grantedBookUrls: new Set<string>(bookUrls),
      grantedGroupIds: new Set<number>(groupIds),
      isEnabled: local.enabled
    };
    return Promise.resolve(state);
  }

  /** 当前设置项。 */
  get settings(): Promise<DomainPrivateAccessSettings> {
    return Promise.resolve(toDomainSettings(appContainer().privateAccess.get()));
  }

  /**
   * 一次 copy 原子提交设置，对应上游 `updateSettings(transform)`。
   * 上游「无变化就不写盘」的判定在仓储里（`data/PrivateAccessRepository.updateSettings`），
   * 这里只负责口径互转。
   */
  async updateSettings(transform: (value: DomainPrivateAccessSettings) => DomainPrivateAccessSettings): Promise<void> {
    const repository = appContainer().privateAccess;
    const current = repository.get();
    await repository.updateSettings(this.context(), (local: LocalPrivateAccessSettings): LocalPrivateAccessSettings => {
      return toLocalSettings(transform(toDomainSettings(local)), local);
    });
    // 上游 `updateSettings` 写完后 `biometricStatusFlow` 不动（能力没变）；但总开关关闭时
    // 上游会把 `unlockedFlow` 一起清掉（`setEnabled(false)` 内部 `lock()`），本地在仓储里做了，
    // 这里不需要再补。`current` 只用于调试时可读性，不参与逻辑。
    void current;
  }

  /**
   * 用本地密码解锁。
   *
   * 分派照抄上游 `PrivateAccessRepository.kt:270-300`：
   * * 校验失败 → false，不动任何授权；
   * * `unlockScope != EveryTime` → 整个会话解锁（`unlockedFlow = true`）；
   * * `target == null`（如启动验证）→ 标记启动门槛已过，**不**解锁内容；
   * * `target` 是书 → 只授权这本书；是分组 → 只授权这个分组。
   *
   * 校验与授权在同一个串行链里：并发两次验证时，后一次的 `lock()` 不会插进前一次的
   * 「校验通过 → 授权」中间。
   */
  verifyPassword(password: string, target?: PrivateUnlockTarget | undefined): Promise<boolean> {
    const repository = appContainer().privateAccess;
    return withUnlockLock(async (): Promise<boolean> => {
      const ok = await repository.verifyPassword(this.context(), password);
      if (!ok) {
        return false;
      }
      const settings = repository.get();
      if (settings.unlockScope !== PRIVATE_UNLOCK_EVERY_TIME) {
        repository.unlock();
        return true;
      }
      if (target === undefined) {
        repository.markAppStartVerified();
        return true;
      }
      if (target.kind === 'Book') {
        repository.grant((target as PrivateUnlockBookTarget).bookUrl, 0);
        return true;
      }
      repository.grant('', (target as PrivateUnlockGroupTarget).groupId);
      return true;
    });
  }

  /**
   * 只校验密码、不授予任何访问，对应上游 `verifyPasswordOnly`。
   * 隐私设置页这类「证明你是本人」的场景用它，避免在 AppSession 档下顺手打开保险箱。
   */
  async verifyPasswordOnly(password: string): Promise<boolean> {
    return appContainer().privateAccess.verifyPasswordOnly(this.context(), password);
  }

  /**
   * 撤销单个目标的授权，对应上游 `revoke(target)`。
   *
   * 上游只在 `unlockScope == EveryTime` 下真正撤销（其它档位是会话级授权，撤单个目标没意义）。
   * 这条判定照抄——否则 AppSession 档下离开一本书会把会话解锁也一并清掉。
   */
  revoke(target: PrivateUnlockTarget): void {
    const repository = appContainer().privateAccess;
    if (repository.get().unlockScope !== PRIVATE_UNLOCK_EVERY_TIME) {
      return;
    }
    if (target.kind === 'Book') {
      repository.revoke((target as PrivateUnlockBookTarget).bookUrl, 0);
      return;
    }
    repository.revoke('', (target as PrivateUnlockGroupTarget).groupId);
  }

  /**
   * 同步判定「这个目标此刻是否已获准」，对应上游 `isGrantedNow`。
   * 只读内存，不查盘、不做 IO；判定复用本地仓储的同名方法（含总开关与会话解锁两层）。
   */
  isGrantedNow(bookUrl: string, group: number): boolean {
    return appContainer().privateAccess.isGrantedNow(bookUrl, group);
  }

  /**
   * 关闭生物快捷：清空信封并落成关闭，对应上游 `disableBiometricShortcut`。
   * 上游写 `ENABLED=false, ENVELOPE="", IV=""` 三键，本地仓储一次写完并 flush。
   */
  async disableBiometricShortcut(): Promise<void> {
    await appContainer().privateAccess.disableBiometricShortcut(this.context());
  }

  /**
   * 保存生物认证产出的信封，对应上游 `storeBiometricEnvelope`。
   * 三道闸（空信封 / 能力不可用 / 写成功）都在仓储里；这里只转上下文。
   */
  async storeBiometricEnvelope(ciphertext: string, iv: string): Promise<boolean> {
    return appContainer().privateAccess.storeBiometricEnvelope(this.context(), ciphertext, iv);
  }

  /**
   * 读回信封，对应上游 `BiometricUnlockLauncher.launch` 里那段 prefs 读取。
   * 上游读的是 `BiometricEnvelopeStore`，本地同一份数据在 `data/PrivateAccessRepository`。
   * 放在网关上是为了让界面层不必直连 `data/` 仓储（`docs/CODE-CONVENTIONS.md` 的依赖方向）。
   */
  async readBiometricEnvelope(): Promise<string[]> {
    return appContainer().privateAccess.readBiometricEnvelope(this.context());
  }

  /** 重新探测生物识别能力，对应上游 `refreshBiometricStatus`。 */
  refreshBiometricStatus(): void {
    appContainer().privateAccess.refreshBiometricStatus();
  }

  /**
   * 主动回到锁定态，对应上游 `lock()`。
   * 上游同时清 `appStartVerified`（「锁了却还留在应用里」不合理）；本地仓储的 `lock()`
   * 只清解锁态与两个授权集合，启动门槛在 `AppStorage` 里单独存，所以这里补一句。
   */
  lock(): void {
    appContainer().privateAccess.lock();
    AppStorage.setOrCreate(PRIVATE_STORE_APP_START_VERIFIED, false);
  }

  /**
   * 应用离开前台，对应上游 `onAppBackground`。
   * 「只在 UntilBackground 档真正锁」的判定在仓储的 `onBackground` 里（含宽限期），直接转发。
   */
  onAppBackground(): void {
    appContainer().privateAccess.onBackground();
  }
}
