/**
 * 由上游 `ReadStyleState.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface ReadStyleState {
  items?: ReadStyleItem[];
  selectedIndex?: number;
  shareLayout?: boolean;
}

export interface ReadStyleItem {
  id: string;
  name: string;
  bgType: number;
  bgValue: string;
  bgTypeNight: number;
  bgValueNight: string;
  bgTypeEInk: number;
  bgValueEInk: string;
  textColor: number;
  textColorNight: number;
  textColorEInk: number;
}
