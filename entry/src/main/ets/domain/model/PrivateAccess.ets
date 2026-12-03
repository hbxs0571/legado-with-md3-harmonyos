/**
 * 由上游 `app/src/main/java/io/legado/app/domain/model/PrivateAccess.kt` 逐条转换。
 *
 * 上游 `sealed interface PrivateUnlockTarget` 的两个 `data class` 变体，本地改成
 * 「带 `kind` 判别字段的 interface + 两个子接口」：ArkTS 没有 sealed 与智能类型收窄，
 * 调用方按 `target.kind` 分支后用 `as` 断言到具体接口，语义与上游 `when (target)` 等价。
 * 与 `domain/model/ReadStyleMutation.ets` 同一套写法。
 */

/**
 * 生物识别能力的显式建模。
 * 平台能力不可用时必须如实上报，不得用"可用"伪造支持：书架与设置页据此决定
 * 是弹出系统验证框、还是直接回退到应用内密码输入。
 *
 * 注意与 `data/PrivateAccessRepository.ets` 里的同名枚举区分：那一份是落盘/界面用的数字码
 * （多出 `NOT_SET_PASSWORD` 一档，因为鸿蒙侧把"没设密码"也当作能力态展示），
 * 这一份是领域层的语义枚举，与上游五值一一对应。两者由
 * `di/gateway/PrivateAccessGatewayImpl.ets` 里的 `toDomainBiometricStatus` 互转。
 */
export enum PrivateBiometricStatus {
  /** 设备有可用生物识别且已录入凭据 */
  Available = 'Available',
  /** 有硬件但尚未录入指纹/人脸 */
  NotEnrolled = 'NotEnrolled',
  /** 设备没有生物识别硬件 */
  NoHardware = 'NoHardware',
  /** 硬件暂时不可用（系统策略、维修模式等） */
  Unavailable = 'Unavailable',
  /** 系统版本过低，无法做加密绑定的生物解锁 */
  UnsupportedSystem = 'UnsupportedSystem'
}

/** 验证通过后保持多久 */
export enum PrivateUnlockScope {
  /** 每次进入私密分组/打开私密书籍都要重新验证 */
  EveryTime = 'EveryTime',
  /** 进入应用验证一次，本次进程内不再重复 */
  AppSession = 'AppSession',
  /**
   * 验证一次，直到应用离开前台为止。
   *
   * 介于上面两者之间：不像 EveryTime 那样每本书都要问一次，也不像 AppSession
   * 那样进程活着就一直免验证——切到后台再回来就要重新验证。
   */
  UntilBackground = 'UntilBackground'
}

/**
 * 私密内容访问状态。
 *
 * 解锁状态只存活于当前进程：进程重启后回到锁定态。
 * `grantedBookUrls` / `grantedGroupIds` 只在 `PrivateUnlockScope.EveryTime` 下使用，
 * 记录"刚刚验证过的那一个目标"，离开它即失效。
 */
export interface PrivateAccessState {
  isUnlocked: boolean;
  hasPassword: boolean;
  /**
   * 是否已通过"启动应用时验证"这道门槛。
   *
   * 与 `isUnlocked` 是两件事：启动验证只证明"进得来"，不代表对任何分组/书籍的授权。
   * "每次都要验证"频率下过一次启动验证就把全部私密内容解锁，会让分组与单书验证形同虚设。
   */
  isAppStartVerified: boolean;
  biometricStatus: PrivateBiometricStatus;
  biometricEnabled: boolean;
  grantedBookUrls: Set<string>;
  grantedGroupIds: Set<number>;
  /**
   * 私密功能总开关。关掉时 `isTargetGranted` 恒真——不验证、不脱敏、不守卫；
   * 密码与标记都留着，重新打开即刻恢复。判定集中在这里，所以各处不用各判一次。
   */
  isEnabled: boolean;
}

/**
 * 是否可以直接弹系统生物验证框（而不是密码输入）。
 * 上游是 `PrivateAccessState` 的派生属性，ArkTS 的 interface 不能带实现体，改为纯函数。
 */
export function canUseBiometricShortcut(state: PrivateAccessState): boolean {
  return state.biometricEnabled && state.biometricStatus === PrivateBiometricStatus.Available;
}

/** 私密功能是否可用：没有本地密码时一律不可用。 */
export function isPrivateAccessAvailable(state: PrivateAccessState): boolean {
  return state.hasPassword;
}

/**
 * 某个目标当前是否已获准查看。
 *
 * `group` 是书籍的分组位掩码：所属分组已获准时，组内书籍一并视为已获准，
 * 否则"进了私密分组还要逐本再验证"会非常吵。
 *
 * 掩码比较用「除后取奇数位」而不是 `&` 位运算：本地 groupId 从 1 起逐位左移分配，
 * 几十个分组就会到 2^52 量级，ArkTS 的 `&` 只保留低 32 位，会算错高位分组。
 * 与 `data/PrivateAccessRepository.ets:isPrivateBook`、`BookGroupRepository.namesFromMask` 同一套算法。
 */
export function isTargetGranted(state: PrivateAccessState, bookUrl: string | undefined,
  group: number): boolean {
  if (!state.isEnabled) { return true; }
  if (state.isUnlocked) { return true; }
  if (bookUrl !== undefined && bookUrl.length > 0 && state.grantedBookUrls.has(bookUrl)) {
    return true;
  }
  if (group === 0) { return false; }
  for (const granted of state.grantedGroupIds) {
    if (granted > 0 && Math.floor(group / granted) % 2 === 1) {
      return true;
    }
  }
  return false;
}

/**
 * 把分组位掩码拆回各个分组 id（每个 id 都是 2 的幂）。
 *
 * 上游直接 `(mask and id) != 0L` 判位，本地 `&` 只保留低 32 位而 groupId 会到 2^52 量级，
 * 所以改成「逐个 2 的幂做整除取奇偶」——与 `BookGroupRepository.namesFromMask` 同一套算法。
 */
export function privateGroupIdsOf(mask: number): number[] {
  const ids: number[] = [];
  let remaining = mask;
  let guard = 0;
  while (remaining > 0 && guard < 64) {
    const id = Math.pow(2, Math.floor(Math.log2(remaining)));
    ids.push(id);
    remaining -= id;
    guard += 1;
  }
  return ids;
}

/**
 * 私密判定的唯一实现：单本标记 ∪ 所属私密分组。
 *
 * 纯函数，便于单测；数据层与 UI 都只复用它，避免长出第二套判定。
 * 上游式：`bookUrl in privateBookUrls || (privateGroupMask != 0L && (group and privateGroupMask) != 0L)`。
 */
export function isPrivateBook(bookUrl: string, group: number,
  privateBookUrls: Set<string>, privateGroupMask: number): boolean {
  if (privateBookUrls.has(bookUrl)) { return true; }
  if (privateGroupMask === 0) { return false; }
  return privateGroupIdsOf(privateGroupMask)
    .some((groupId: number) => groupId > 0 && Math.floor(group / groupId) % 2 === 1);
}

/**
 * 一本书的私密事实：是否私密 + 所属分组位掩码。
 *
 * 中心 gate（阅读器路由入口）只拿得到一个 bookUrl，需要这两项才能复用
 * `isTargetGranted` 的分组授权语义——否则"刚在书架解锁了私密分组"的用户，
 * 从组内点开一本书会被再问一次。
 *
 * 与 `data/entities/PrivateBookFacts.ets` 里的同名接口字段完全一致（那一份是 DAO 读出的行结构，
 * 这一份是领域模型）；`PrivateContentGateway` 用的是 data 那份，实现时直接透传即可。
 */
export interface PrivateBookFacts {
  isPrivate: boolean;
  groupMask: number;
}

/** 判别字段的取值类型（两个变体名之一）。 */
export type PrivateUnlockTargetKind = 'Book' | 'Group';

/** 两个变体的公共父类型：只声明判别字段，具体载荷在子接口上。 */
export interface PrivateUnlockTarget {
  readonly kind: PrivateUnlockTargetKind;
}

/** 打开某本私密书籍（书架点击 / 详情页进入） */
export interface PrivateUnlockBookTarget extends PrivateUnlockTarget {
  readonly kind: 'Book';
  readonly bookUrl: string;
}

/** 查看某个私密分组内容 */
export interface PrivateUnlockGroupTarget extends PrivateUnlockTarget {
  readonly kind: 'Group';
  readonly groupId: number;
}

/** 构造「打开某本书」目标。 */
export function privateUnlockBook(bookUrl: string): PrivateUnlockBookTarget {
  return { kind: 'Book', bookUrl: bookUrl };
}

/** 构造「查看某个分组」目标。 */
export function privateUnlockGroup(groupId: number): PrivateUnlockGroupTarget {
  return { kind: 'Group', groupId: groupId };
}
