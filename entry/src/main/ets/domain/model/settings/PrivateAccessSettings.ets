/**
 * 由上游 `app/src/main/java/io/legado/app/domain/model/settings/PrivateAccessSettings.kt` 逐条转换。
 *
 * 与 `data/PrivateAccessRepository.ets` 里的同名接口区分：那一份是落盘快照，多出
 * `hasPassword` / `unlocked` 两个**能力状态**字段（它们不属于设置项，见本文件头注释），
 * 且 `unlockScope` 是本地数字码。这一份是领域层的设置项，`unlockScope` 用
 * `PrivateUnlockScope` 枚举，字段与上游一一对应。两者由
 * `di/gateway/PrivateAccessGatewayImpl.ets` 的 `toDomainSettings` / `toLocalSettings` 互转。
 */

import { PrivateUnlockScope } from '../PrivateAccess';

/**
 * 私密内容的验证时机与频率。
 *
 * 只描述"什么时候要求验证、验证后保持多久"；本地密码是否存在、生物识别是否可用属于
 * 能力状态，由 `PrivateAccessState` 承载，不混进设置项。
 */
export interface PrivateAccessSettings {
  /** 切到私密分组时验证 */
  verifyOnEnterGroup: boolean;
  /** 打开私密书籍时验证 */
  verifyOnOpenBook: boolean;
  /** 启动应用后主动验证一次（否则等到首次访问私密内容才验证） */
  verifyOnAppStart: boolean;
  /** 验证通过后保持多久：每次都要验证 / 本次进程验证一次 / 到离开前台为止 */
  unlockScope: PrivateUnlockScope;
  /**
   * 总开关。关掉即整体休眠：不做任何验证、不脱敏、不放守卫；本地密码与书籍/分组标记
   * 全部留着，重新打开即刻恢复原样。
   */
  enabled: boolean;
  /**
   * 离开前台后多久才要求重新验证（秒）。只在 `PrivateUnlockScope.UntilBackground` 下有意义：
   * 0 表示"离开即失效"，>0 表示这段时间内回来不重验。
   */
  backgroundGraceSeconds: number;
}

/** 上游各字段的默认值（`data class` 的默认参数），逐项照抄。 */
export function defaultPrivateAccessSettings(): PrivateAccessSettings {
  return {
    verifyOnEnterGroup: true,
    verifyOnOpenBook: true,
    verifyOnAppStart: false,
    unlockScope: PrivateUnlockScope.AppSession,
    enabled: false,
    backgroundGraceSeconds: 0
  };
}
