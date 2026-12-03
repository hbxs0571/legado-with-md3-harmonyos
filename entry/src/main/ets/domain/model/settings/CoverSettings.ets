/**
 * 由上游 `CoverSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface CoverSettings {
  loadOnlyOnWifi?: boolean;
  useDefaultCover?: boolean;
  /**
   * 限制封面比例：开启（默认）时搜索/发现/详情页封面固定 5:7，
   * 关闭后按原图宽高比自适应（书架、网格等其他布局不受影响）。
   */
  restrictCoverRatio?: boolean;
  showShadow?: boolean;
  showStroke?: boolean;
  useDefaultColor?: boolean;
  textColor?: number;
  shadowColor?: number;
  showName?: boolean;
  showAuthor?: boolean;
  textColorDark?: number;
  shadowColorDark?: number;
  showNameDark?: boolean;
  showAuthorDark?: boolean;
  infoOrientation?: string;
  exploreFilterState?: number;
  defaultCover?: string;
  defaultCoverDark?: string;
}
