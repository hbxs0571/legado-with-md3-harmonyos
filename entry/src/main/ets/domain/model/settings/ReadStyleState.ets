/**
 * 由上游 `app/src/main/java/io/legado/app/domain/model/settings/ReadStyleState.kt` 逐条转换。
 */

export interface ReadStyleState {
  items?: ReadStyleItem[];
  selectedIndex?: number;
  shareLayout?: boolean;
  /**
   * 排版配置的变更序号，每次发布递增。
   *
   * 排版底座 `ReadStyleConfig` 是可变全局、无 flow，本状态只投影了
   * items/selectedIndex/shareLayout 三项。没有本字段时，「只改了字号/行距/下划线」这类
   * 变更不会让对象的相等性发生变化，订阅方永远收不到通知。
   */
  revision?: number;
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

/**
 * 列表前这么多份是内置预设：不可删、不可拖、不可插到它们前面
 * （`applyPreset(index)` 按这些下标取数据，配置缺斤少两时也靠它们补齐）。
 *
 * 放在领域模型而不是 data 层的仓储：UI（主题列表的管理模式）也要用它判断「预设钉死」。
 */
export const READ_STYLE_PRESET_COUNT: number = 5;

/** 空状态，`revision` 从 0 起。 */
export function emptyReadStyleState(): ReadStyleState {
  return { items: [], selectedIndex: 0, shareLayout: false, revision: 0 };
}

/** 逐字段复制（ArkTS 无展开运算符）。 */
export function copyReadStyleState(state: ReadStyleState): ReadStyleState {
  const items: ReadStyleItem[] = [];
  const source = state.items ?? [];
  for (let index = 0; index < source.length; index++) {
    const item = source[index];
    items.push({
      id: item.id,
      name: item.name,
      bgType: item.bgType,
      bgValue: item.bgValue,
      bgTypeNight: item.bgTypeNight,
      bgValueNight: item.bgValueNight,
      bgTypeEInk: item.bgTypeEInk,
      bgValueEInk: item.bgValueEInk,
      textColor: item.textColor,
      textColorNight: item.textColorNight,
      textColorEInk: item.textColorEInk
    });
  }
  return {
    items: items,
    selectedIndex: state.selectedIndex ?? 0,
    shareLayout: state.shareLayout ?? false,
    revision: state.revision ?? 0
  };
}
