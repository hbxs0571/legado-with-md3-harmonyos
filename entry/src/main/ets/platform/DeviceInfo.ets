/**
 * 设备信息的平台适配层（批10 S-3 / 批2② 收口）。
 *
 * ## 为什么要有这一层
 * 批2② 的判据是 `pages/` 下不再出现 `Repository.` 直调。原先
 * `ProfileSubPages.ets` 为了拿 ABI 列表去调 `AppUpdateRepository.supportedAbis()`，
 * 而那个方法读的是 `deviceInfo.abiList`——纯设备信息，跟「应用更新仓储」没有关系。
 * 平台能力按批10 S-3 统一收进 `platform/`，页面与仓储都从这里取。
 *
 * ## 上游对应
 * 上游 `Build.SUPPORTED_ABIS`（`AppReleaseInfo.kt` 里用来挑 ABI 匹配的 release 资产）。
 * HarmonyOS 侧的等价物是 `deviceInfo.abiList`（逗号分隔字符串，可能为空）。
 */
import { deviceInfo } from '@kit.BasicServicesKit';

/** 设备支持的 ABI 列表；取不到时返回空数组（上游 `SUPPORTED_ABIS` 不会为空，但本地 API 允许）。 */
export function platformSupportedAbis(): string[] {
  const raw = deviceInfo.abiList;
  if (raw === undefined || raw.length === 0) {
    return [];
  }
  return raw.split(',').map((item: string): string => item.trim())
    .filter((item: string): boolean => item.length > 0);
}
