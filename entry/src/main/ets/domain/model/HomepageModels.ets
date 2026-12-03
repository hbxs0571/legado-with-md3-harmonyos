/**
 * 由上游 `HomepageModels.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

/**
 * 供 Gateway 和 ViewModel 使用的不可变模块模型
 */
export interface ModuleItem {
  id: string;
  sourceUrl: string;
  moduleKey: string;
  type: string;
  title: string;
  /** 上游 `customTitle: String? = null`。 */
  customTitle?: string;
  /** 上游 `customSetTitle: String? = null`。 */
  customSetTitle?: string;
  /** 上游 `args: String? = null`。 */
  args?: string;
  /** 上游 `layoutConfig: String? = null`。 */
  layoutConfig?: string;
  /** 上游 `url: String? = null`。 */
  url?: string;
  isEnabled: boolean;
  /** 上游 `customSetId: String? = null`。 */
  customSetId?: string;
  isUserCreated: boolean;
  sortOrder: number;
  /** 上游 `sourceJsonHash: String? = null`。 */
  sourceJsonHash?: string;
  syncedAt: number;
}

export interface CustomSetItem {
  id: string;
  name: string;
  sortOrder: number;
}

/**
 * 模块定义（来自书源 JSON 解析或用户手动添加）。
 *
 * 上游 `ModuleDef` 带一个 `companion object` 的 `globalIdOf`，
 * 本地没有伴生对象，改成模块级函数 `homepageModuleGlobalId`（见文件末尾）。
 */
export interface ModuleDef {
  key: string;
  type: string;
  title: string;
  /** 上游 `args: String? = null`。 */
  args?: string;
  /** 上游 `layoutConfig: String? = null`。 */
  layoutConfig?: string;
  /** 上游 `url: String? = null`。 */
  url?: string;
  sourceUrl: string;
}

/**
 * 首页模块类型（上游 `HomepageModuleType` 枚举项）。
 */
export interface HomepageModuleType {
  key: string;
  title: string;
}

/**
 * 上游 `ModuleDef.Companion.globalIdOf`：
 * `val targetSetId = setId ?: "src_$sourceUrl"; return "$targetSetId::$sourceUrl::$key"`。
 */
export function homepageModuleGlobalId(sourceUrl: string, key: string, setId?: string): string {
  const targetSetId: string = setId !== undefined ? setId : `src_${sourceUrl}`;
  return `${targetSetId}::${sourceUrl}::${key}`;
}

/** 上游 `ModuleItem.displayTitle = customTitle ?: title`。 */
export function homepageModuleDisplayTitle(item: ModuleItem): string {
  return item.customTitle !== undefined ? item.customTitle : item.title;
}
