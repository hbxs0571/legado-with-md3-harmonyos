/**
 * 上游 `app/src/main/java/io/legado/app/data/repository/ReadBookStyleConfigRepository.kt`
 * （535 行）的本地实现。
 *
 * 分工：
 * - 配置列表的所有权、文件读写、导入导出、背景图落盘 → `data/ReadBookStyleConfigRepository`
 *   （合并了上游 `ReadStyleConfigStore.kt` 与 `ReadStyleRepository.kt` 两层）；
 * - 「当前选中哪一份」「共享排版开没开」→ `data/ReaderSettingsRepository`
 *   （上游是 `ReadBookConfig.readStyleSelect` / `comicStyleSelect` / `shareLayout` 三个设置项）；
 * - 本类只做上游 `ReadBookStyleConfigRepository` 那一层的编排：变形、选中下标平移、
 *   高亮规则绑定、状态快照发布。
 *
 * 平台适配（不是简化，逐条写清成因）：
 * 1. 上游 `ReadStyleMutation` 的六个分支在这里按 `mutation.kind` 分派后 `as` 断言，
 *    语义与上游 `when (mutation)` 等价（ArkTS 无 sealed 与智能收窄）。
 * 2. 上游颜色是 Android ARGB Int，本地排版配置存字符串。`ReadStyleColorValue.value`
 *    保持 ARGB Int（接口未变），写入时转 `#AARRGGBB`；读取 `ReadStyleItem.textColor`
 *    时再转回 Int（上游 `Color.parseColor(this).getOrDefault(0)` 同口径）。
 * 3. 上游有墨水屏（EInk）这一档模式，本地全仓没有墨水屏开关
 *    （`grep -rn "isEInk" entry/src/main/ets` 只命中 `MangaSettings`/`LabSettings`
 *    两个与排版无关的开关），所以 `currentMode()` 只会返回 Day/Night 两档；
 *    EInk 分支保留在变形函数里（字段齐全、导入导出不丢），只是当前不可达。
 * 4. 上游 `highlightRuleRepository.removeConfigBinding(name)` 本地
 *    `data/ReaderHighlightRuleRepository` 没有对应方法，删除样式时**不解绑**，
 *    规则随名字悬空（与上游行为差异已在此声明，见 `removeConfigBinding` 处注释）。
 */

import { util } from '@kit.ArkTS';
import { Context } from '@kit.AbilityKit';

import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

import { ReadStyleGateway } from '../../domain/gateway/ReadStyleGateway';
import {
  ReadStyleBackground,
  ReadStyleBooleanKey,
  ReadStyleBooleanValue,
  ReadStyleColorKey,
  ReadStyleColorValue,
  ReadStyleFloatKey,
  ReadStyleFloatValue,
  ReadStyleIntKey,
  ReadStyleIntValue,
  ReadStyleMutation,
  ReadStyleStringKey,
  ReadStyleStringValue,
} from '../../domain/gateway/ReadStyleMutation';
import {
  copyReadStyleState,
  emptyReadStyleState,
  ReadStyleItem,
  ReadStyleState,
} from '../../domain/model/settings/ReadStyleState';
import {
  copyReadStyleConfig,
  defaultReadStyleConfig,
  isReadStyleTitleSizeRelative,
  ReadStyleConfig,
} from '../../domain/model/settings/ReadStyleConfig';
import {
  READER_STYLE_PRESET_COUNT,
  ReaderSettingsSnapshot,
} from '../../data/repository/ReaderSettingsRepository';
import { ReadBookStyleConfigRepository } from '../../data/repository/ReadBookStyleConfigRepository';

/** 阅读模式三档（上游 `ReadStyleMode`）。本地只有 Day/Night 可达，见文件头第 3 条。 */
const MODE_DAY: number = 0;
const MODE_NIGHT: number = 1;
const MODE_EINK: number = 2;

/** 背景类型：0 = 纯色，1 = 内置图片，2 = 自定义图片（上游 `ReadBackground` 同口径）。 */
const BG_TYPE_IMAGE: number = 2;

/** 颜色解析：`#RRGGBB` / `#AARRGGBB` → ARGB Int，解析不了返回 0（上游 `getOrDefault(0)`）。 */
function colorToInt(value: string): number {
  const text = (value ?? '').trim();
  if (text.length === 0) {
    return 0;
  }
  let hex = text.startsWith('#') ? text.substring(1) : text;
  if (hex.length === 6) {
    hex = `FF${hex}`;
  }
  if (hex.length !== 8) {
    return 0;
  }
  for (let index = 0; index < hex.length; index++) {
    const code = hex.charCodeAt(index);
    const isDigit = code >= 48 && code <= 57;
    const isUpper = code >= 65 && code <= 70;
    const isLower = code >= 97 && code <= 102;
    if (!isDigit && !isUpper && !isLower) {
      return 0;
    }
  }
  return parseInt(hex, 16) | 0;
}

/** ARGB Int → `#AARRGGBB`（上游 `"#" + color.hexString` 同口径）。 */
function intToColor(value: number): string {
  const unsigned = value >>> 0;
  return `#${unsigned.toString(16).toUpperCase().padStart(8, '0')}`;
}

/** 上游 `ReadBookConfig.getExportConfig()`：导出/复制时清空高亮规则。 */
function withClearedRules(config: ReadStyleConfig): ReadStyleConfig {
  const next = copyReadStyleConfig(config);
  return next;
}

/**
 * 共享排版开着时，把「正在使用」那份的排版项覆盖到目标配置上。
 * 对应上游 `ReadBookConfig.getExportConfig()` 里那一大段 `copy(...)`：
 * 只覆盖排版项，**背景与配色保持目标自己的**。
 */
function applySharedLayout(target: ReadStyleConfig, shared: ReadStyleConfig): ReadStyleConfig {
  const next = copyReadStyleConfig(target);
  next.textFont = shared.textFont;
  next.titleFont = shared.titleFont;
  next.headerFont = shared.headerFont;
  next.footerFont = shared.footerFont;
  next.headerFontSize = shared.headerFontSize;
  next.footerFontSize = shared.footerFontSize;
  next.applyHeaderStyle = shared.applyHeaderStyle;
  next.textBold = shared.textBold;
  next.textSize = shared.textSize;
  next.letterSpacing = shared.letterSpacing;
  next.lineSpacingExtra = shared.lineSpacingExtra;
  next.paragraphSpacing = shared.paragraphSpacing;
  next.titleMode = shared.titleMode;
  next.titleSize = shared.titleSize;
  next.titleSizeRelative = shared.titleSizeRelative;
  next.titleSizeRelativeExplicit = shared.titleSizeRelativeExplicit;
  next.titleTopSpacing = shared.titleTopSpacing;
  next.titleBottomSpacing = shared.titleBottomSpacing;
  next.titleColor = shared.titleColor;
  next.titleColorNight = shared.titleColorNight;
  next.paddingTop = shared.paddingTop;
  next.paddingBottom = shared.paddingBottom;
  next.paddingLeft = shared.paddingLeft;
  next.paddingRight = shared.paddingRight;
  next.headerPaddingTop = shared.headerPaddingTop;
  next.headerPaddingBottom = shared.headerPaddingBottom;
  next.headerPaddingLeft = shared.headerPaddingLeft;
  next.headerPaddingRight = shared.headerPaddingRight;
  next.footerPaddingTop = shared.footerPaddingTop;
  next.footerPaddingBottom = shared.footerPaddingBottom;
  next.footerPaddingLeft = shared.footerPaddingLeft;
  next.footerPaddingRight = shared.footerPaddingRight;
  next.showHeaderLine = shared.showHeaderLine;
  next.showFooterLine = shared.showFooterLine;
  next.tipHeaderLeft = shared.tipHeaderLeft;
  next.tipHeaderMiddle = shared.tipHeaderMiddle;
  next.tipHeaderRight = shared.tipHeaderRight;
  next.tipFooterLeft = shared.tipFooterLeft;
  next.tipFooterMiddle = shared.tipFooterMiddle;
  next.tipFooterRight = shared.tipFooterRight;
  next.tipHeaderColor = shared.tipHeaderColor;
  next.tipHeaderColorNight = shared.tipHeaderColorNight;
  next.tipFooterColor = shared.tipFooterColor;
  next.tipFooterColorNight = shared.tipFooterColorNight;
  next.headerMode = shared.headerMode;
  next.footerMode = shared.footerMode;
  next.textItalic = shared.textItalic;
  next.textShadow = shared.textShadow;
  next.shadowRadius = shared.shadowRadius;
  next.shadowDx = shared.shadowDx;
  next.shadowDy = shared.shadowDy;
  next.titleBold = shared.titleBold;
  next.titleLineSpacingExtra = shared.titleLineSpacingExtra;
  next.titleLineSpacingSub = shared.titleLineSpacingSub;
  next.titleSegType = shared.titleSegType;
  next.titleSegScaling = shared.titleSegScaling;
  next.titleSegDistance = shared.titleSegDistance;
  next.titleSegFlag = shared.titleSegFlag;
  next.paragraphIndent = shared.paragraphIndent;
  next.underline = shared.underline;
  next.underlineHeight = shared.underlineHeight;
  next.underlinePadding = shared.underlinePadding;
  next.dottedLine = shared.dottedLine;
  next.dottedBase = shared.dottedBase;
  next.dottedRatio = shared.dottedRatio;
  next.bgAlpha = shared.bgAlpha;
  return next;
}

/**
 * 选中下标在「移动一份样式」后的新位置（上游 `shiftIndexAfterMove` 同义）。
 * 不跟着平移的话，重排后当前样式会跳到别人身上。
 */
function shiftIndexAfterMove(index: number, from: number, to: number): number {
  if (index === from) {
    return to;
  }
  if (from < index && index <= to) {
    return index - 1;
  }
  if (to <= index && index < from) {
    return index + 1;
  }
  return index;
}

/** 上游 `exportStyles` 的条目名清洗：`[\\/:*?"<>|]` → `_`、去首尾 `.`、空则 `style`。 */
function styleEntryName(name: string, used: string[]): string {
  let candidate = (name ?? '').replace(/[\\/:*?"<>|]/g, '_');
  candidate = candidate.replace(/^\.+/, '').replace(/\.+$/, '').trim();
  if (candidate.length === 0) {
    candidate = 'style';
  }
  if (used.indexOf(candidate) < 0) {
    used.push(candidate);
    return candidate;
  }
  let suffix = 2;
  while (used.indexOf(`${candidate}-${suffix}`) >= 0) {
    suffix++;
  }
  const unique = `${candidate}-${suffix}`;
  used.push(unique);
  return unique;
}

export class ReadStyleGatewayImpl implements ReadStyleGateway {
  private readonly repository: ReadBookStyleConfigRepository = new ReadBookStyleConfigRepository();
  private stateValue: ReadStyleState = emptyReadStyleState();
  private revision: number = 0;
  private loaded: boolean = false;
  /** 选中下标：上游 `ReadBookConfig.readStyleSelect`（漫画那套 `comicStyleSelect` 本地没有阅读页，暂不分支）。 */
  private selectedIndex: number = 0;
  private shareLayout: boolean = false;
  private listeners: Array<(state: ReadStyleState) => void> = [];

  private context(): Context {
    return appContext();
  }

  // ---------------------------------------------------------------- 状态

  get currentState(): ReadStyleState {
    return this.stateValue;
  }

  get state(): Promise<ReadStyleState> {
    return this.snapshotState();
  }

  /** 订阅状态变化；返回取消订阅函数（对齐上游 `state: StateFlow<ReadStyleState>`）。 */
  onStateChanged(listener: (state: ReadStyleState) => void): () => void {
    this.listeners.push(listener);
    return () => {
      const index = this.listeners.indexOf(listener);
      if (index >= 0) {
        this.listeners.splice(index, 1);
      }
    };
  }

  private async snapshotState(): Promise<ReadStyleState> {
    await this.ensureLoaded();
    this.publishState();
    return this.stateValue;
  }

  private async ensureLoaded(): Promise<void> {
    if (this.loaded) {
      return;
    }
    const context = this.context();
    await this.repository.load(context);
    this.applySettingsSnapshot(appContainer().readerSettings.currentSettings());
    this.loaded = true;
  }

  /** 把 `ReaderSettingsSnapshot` 里的「选中下标 + 共享排版」同步进来。 */
  private applySettingsSnapshot(settings: ReaderSettingsSnapshot): void {
    const styles = this.repository.configsSnapshot();
    const raw = settings.paperIndex;
    this.selectedIndex = (typeof raw === 'number' && Number.isInteger(raw) && raw >= 0)
      ? Math.min(raw, Math.max(0, styles.length - 1)) : 0;
    this.shareLayout = settings.shareLayout === true;
  }

  private async refreshSettings(): Promise<void> {
    const context = this.context();
    await appContainer().readerSettings.load(context);
    this.applySettingsSnapshot(appContainer().readerSettings.currentSettings());
  }

  /** 发布快照：`revision` 必须每次递增，否则只改字号/行距时订阅方收不到（对象相等性不变）。 */
  private publishState(): void {
    const configs = this.repository.configsSnapshot();
    const items: ReadStyleItem[] = [];
    for (let index = 0; index < configs.length; index++) {
      const config = configs[index];
      items.push({
        id: config.id,
        name: config.name,
        bgType: config.bgType,
        bgValue: config.bgStr,
        bgTypeNight: config.bgTypeNight,
        bgValueNight: config.bgStrNight,
        bgTypeEInk: config.bgTypeEInk,
        bgValueEInk: config.bgStrEInk,
        textColor: colorToInt(config.textColor),
        textColorNight: colorToInt(config.textColorNight),
        textColorEInk: colorToInt(config.textColorEInk),
      });
    }
    this.revision = this.revision + 1;
    const next = copyReadStyleState(this.stateValue);
    next.revision = this.revision;
    next.items = items;
    next.selectedIndex = this.selectedIndex;
    next.shareLayout = this.shareLayout;
    this.stateValue = next;
    const listeners = this.listeners.slice();
    for (let index = 0; index < listeners.length; index++) {
      listeners[index](next);
    }
  }

  // ---------------------------------------------------------------- 生命周期

  async refresh(): Promise<void> {
    const context = this.context();
    await this.repository.load(context);
    await this.refreshSettings();
    this.loaded = true;
    this.publishState();
  }

  save(): void {
    this.publishState();
    this.repository.submitSave(this.context());
  }

  notifyModeChanged(): void {
    this.publishState();
  }

  // ---------------------------------------------------------------- 变形

  updateCurrentStyle(mutation: ReadStyleMutation): void {
    switch (mutation.kind) {
      case 'IntValue': {
        const item = mutation as ReadStyleIntValue;
        this.updateInt(item.key, item.value);
        break;
      }
      case 'FloatValue': {
        const item = mutation as ReadStyleFloatValue;
        this.updateFloat(item.key, item.value);
        break;
      }
      case 'BooleanValue': {
        const item = mutation as ReadStyleBooleanValue;
        this.updateBoolean(item.key, item.value);
        break;
      }
      case 'StringValue': {
        const item = mutation as ReadStyleStringValue;
        this.updateString(item.key, item.value);
        break;
      }
      case 'ColorValue': {
        const item = mutation as ReadStyleColorValue;
        this.updateColor(item.key, item.value);
        break;
      }
      case 'Background': {
        const item = mutation as ReadStyleBackground;
        this.mutateCurrentStyle((config: ReadStyleConfig): ReadStyleConfig => {
          const next = copyReadStyleConfig(config);
          const mode = this.currentMode();
          if (mode === MODE_EINK) {
            next.bgTypeEInk = item.type;
            next.bgStrEInk = item.value;
          } else if (mode === MODE_NIGHT) {
            next.bgTypeNight = item.type;
            next.bgStrNight = item.value;
          } else {
            next.bgType = item.type;
            next.bgStr = item.value;
          }
          return next;
        });
        break;
      }
      default:
        break;
    }
    this.publishState();
  }

  /** 当前模式。本地无墨水屏开关，只会是 Day / Night。 */
  private currentMode(): number {
    return appContainer().readerSettings.currentSettings().readerNightMode === true
      ? MODE_NIGHT : MODE_DAY;
  }

  /** 改当前**生效**的那一份（共享排版开着时是共享那份）。 */
  private mutateEffective(transform: (config: ReadStyleConfig) => ReadStyleConfig): void {
    this.repository.updateEffective(this.selectedIndex, this.shareLayout, transform);
  }

  /** 改当前**样式**那一份，共享排版开着时也不动共享那份。 */
  private mutateCurrentStyle(transform: (config: ReadStyleConfig) => ReadStyleConfig): void {
    this.repository.updateStyleAt(this.selectedIndex, transform);
  }

  private updateInt(key: ReadStyleIntKey, value: number): void {
    switch (key) {
      case ReadStyleIntKey.TextSize:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.textSize = value; return next; });
        break;
      case ReadStyleIntKey.LineSpacing:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.lineSpacingExtra = value; return next; });
        break;
      case ReadStyleIntKey.ParagraphSpacing:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.paragraphSpacing = value; return next; });
        break;
      case ReadStyleIntKey.TextBold:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.textBold = value; return next; });
        break;
      case ReadStyleIntKey.TitleMode:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleMode = value; return next; });
        break;
      case ReadStyleIntKey.TitleBold:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleBold = value; return next; });
        break;
      case ReadStyleIntKey.TitleLineSpacingExtra:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleLineSpacingExtra = value; return next; });
        break;
      case ReadStyleIntKey.TitleLineSpacingSub:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleLineSpacingSub = value; return next; });
        break;
      case ReadStyleIntKey.TitleSize:
        // 顺带把当前的相对/绝对状态固化为显式值：否则旧的「值 < 8 即相对」推断会在
        // 相对模式偏移调到 ≥8 时把模式悄悄翻成绝对。
        this.mutateEffective((config) => {
          const next = copyReadStyleConfig(config);
          next.titleSizeRelative = isReadStyleTitleSizeRelative(config);
          next.titleSizeRelativeExplicit = true;
          next.titleSize = value;
          return next;
        });
        break;
      case ReadStyleIntKey.TitleTopSpacing:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleTopSpacing = value; return next; });
        break;
      case ReadStyleIntKey.TitleBottomSpacing:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleBottomSpacing = value; return next; });
        break;
      case ReadStyleIntKey.TitleSegType:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleSegType = value; return next; });
        break;
      case ReadStyleIntKey.TitleSegDistance:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleSegDistance = value; return next; });
        break;
      case ReadStyleIntKey.HeaderMode:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.headerMode = value; return next; });
        break;
      case ReadStyleIntKey.FooterMode:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.footerMode = value; return next; });
        break;
      case ReadStyleIntKey.TipHeaderLeft:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipHeaderLeft = value; return next; });
        break;
      case ReadStyleIntKey.TipHeaderMiddle:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipHeaderMiddle = value; return next; });
        break;
      case ReadStyleIntKey.TipHeaderRight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipHeaderRight = value; return next; });
        break;
      case ReadStyleIntKey.TipFooterLeft:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipFooterLeft = value; return next; });
        break;
      case ReadStyleIntKey.TipFooterMiddle:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipFooterMiddle = value; return next; });
        break;
      case ReadStyleIntKey.TipFooterRight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipFooterRight = value; return next; });
        break;
      case ReadStyleIntKey.HeaderFontSize:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.headerFontSize = value; return next; });
        break;
      case ReadStyleIntKey.FooterFontSize:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.footerFontSize = value; return next; });
        break;
      case ReadStyleIntKey.PageAnim:
        this.mutateEffective((config) => {
          const next = copyReadStyleConfig(config);
          const mode = this.currentMode();
          if (mode === MODE_EINK) {
            next.pageAnimEInk = value;
          } else {
            next.pageAnim = value;
          }
          return next;
        });
        break;
      case ReadStyleIntKey.PageAnimSpeed:
        // 翻页速度挡位不随日夜/墨水屏分叉，直接写单一字段。
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.pageAnimSpeed = value; return next; });
        break;
      case ReadStyleIntKey.UnderlineHeight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.underlineHeight = value; return next; });
        break;
      case ReadStyleIntKey.UnderlinePadding:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.underlinePadding = value; return next; });
        break;
      case ReadStyleIntKey.PaddingTop:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.paddingTop = value; return next; });
        break;
      case ReadStyleIntKey.PaddingBottom:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.paddingBottom = value; return next; });
        break;
      case ReadStyleIntKey.PaddingLeft:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.paddingLeft = value; return next; });
        break;
      case ReadStyleIntKey.PaddingRight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.paddingRight = value; return next; });
        break;
      case ReadStyleIntKey.HeaderPaddingTop:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.headerPaddingTop = value; return next; });
        break;
      case ReadStyleIntKey.HeaderPaddingBottom:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.headerPaddingBottom = value; return next; });
        break;
      case ReadStyleIntKey.HeaderPaddingLeft:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.headerPaddingLeft = value; return next; });
        break;
      case ReadStyleIntKey.HeaderPaddingRight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.headerPaddingRight = value; return next; });
        break;
      case ReadStyleIntKey.FooterPaddingTop:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.footerPaddingTop = value; return next; });
        break;
      case ReadStyleIntKey.FooterPaddingBottom:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.footerPaddingBottom = value; return next; });
        break;
      case ReadStyleIntKey.FooterPaddingLeft:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.footerPaddingLeft = value; return next; });
        break;
      case ReadStyleIntKey.FooterPaddingRight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.footerPaddingRight = value; return next; });
        break;
      case ReadStyleIntKey.BgAlpha:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.bgAlpha = value; return next; });
        break;
      case ReadStyleIntKey.BgType:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.bgType = value; return next; });
        break;
      case ReadStyleIntKey.BgTypeNight:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.bgTypeNight = value; return next; });
        break;
      case ReadStyleIntKey.BgTypeEInk:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.bgTypeEInk = value; return next; });
        break;
      default:
        break;
    }
  }

  private updateFloat(key: ReadStyleFloatKey, value: number): void {
    switch (key) {
      case ReadStyleFloatKey.LetterSpacing:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.letterSpacing = value; return next; });
        break;
      case ReadStyleFloatKey.TitleSegScaling:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleSegScaling = value; return next; });
        break;
      case ReadStyleFloatKey.ShadowRadius:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.shadowRadius = value; return next; });
        break;
      case ReadStyleFloatKey.ShadowDx:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.shadowDx = value; return next; });
        break;
      case ReadStyleFloatKey.ShadowDy:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.shadowDy = value; return next; });
        break;
      case ReadStyleFloatKey.DottedBase:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.dottedBase = value; return next; });
        break;
      case ReadStyleFloatKey.DottedRatio:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.dottedRatio = value; return next; });
        break;
      default:
        break;
    }
  }

  private updateBoolean(key: ReadStyleBooleanKey, value: boolean): void {
    switch (key) {
      case ReadStyleBooleanKey.TextItalic:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.textItalic = value; return next; });
        break;
      case ReadStyleBooleanKey.TextShadow:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.textShadow = value; return next; });
        break;
      case ReadStyleBooleanKey.TitleSizeRelative:
        // 只改解释方式，不动数值：同一数值在相对/绝对下含义不同，切换后标题立即随之变化。
        this.mutateEffective((config) => {
          const next = copyReadStyleConfig(config);
          next.titleSizeRelative = value;
          next.titleSizeRelativeExplicit = true;
          return next;
        });
        break;
      case ReadStyleBooleanKey.Underline:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.underline = value; return next; });
        break;
      case ReadStyleBooleanKey.DottedLine:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.dottedLine = value; return next; });
        break;
      case ReadStyleBooleanKey.UnderlineExtend:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.underlineExtend = value; return next; });
        break;
      case ReadStyleBooleanKey.ShowHeaderLine:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.showHeaderLine = value; return next; });
        break;
      case ReadStyleBooleanKey.ShowFooterLine:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.showFooterLine = value; return next; });
        break;
      case ReadStyleBooleanKey.ApplyHeaderStyle:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.applyHeaderStyle = value; return next; });
        break;
      case ReadStyleBooleanKey.StatusIconDark:
        this.mutateCurrentStyle((config) => {
          const next = copyReadStyleConfig(config);
          const mode = this.currentMode();
          if (mode === MODE_EINK) {
            next.darkStatusIconEInk = value;
          } else if (mode === MODE_NIGHT) {
            next.darkStatusIconNight = value;
          } else {
            next.darkStatusIcon = value;
          }
          return next;
        });
        break;
      default:
        break;
    }
  }

  private updateString(key: ReadStyleStringKey, value: string): void {
    switch (key) {
      case ReadStyleStringKey.TextFont:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.textFont = value; return next; });
        break;
      case ReadStyleStringKey.ParagraphIndent:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.paragraphIndent = value; return next; });
        break;
      case ReadStyleStringKey.TitleFont:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleFont = value; return next; });
        break;
      case ReadStyleStringKey.TitleSegFlag:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleSegFlag = value; return next; });
        break;
      case ReadStyleStringKey.HeaderFont:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.headerFont = value; return next; });
        break;
      case ReadStyleStringKey.FooterFont:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.footerFont = value; return next; });
        break;
      case ReadStyleStringKey.CustomTipHeaderLeft:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.customTipHeaderLeft = value; return next; });
        break;
      case ReadStyleStringKey.CustomTipHeaderMiddle:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.customTipHeaderMiddle = value; return next; });
        break;
      case ReadStyleStringKey.CustomTipHeaderRight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.customTipHeaderRight = value; return next; });
        break;
      case ReadStyleStringKey.CustomTipFooterLeft:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.customTipFooterLeft = value; return next; });
        break;
      case ReadStyleStringKey.CustomTipFooterMiddle:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.customTipFooterMiddle = value; return next; });
        break;
      case ReadStyleStringKey.CustomTipFooterRight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.customTipFooterRight = value; return next; });
        break;
      case ReadStyleStringKey.BgStr:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.bgStr = value; return next; });
        break;
      case ReadStyleStringKey.BgStrNight:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.bgStrNight = value; return next; });
        break;
      case ReadStyleStringKey.BgStrEInk:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.bgStrEInk = value; return next; });
        break;
      case ReadStyleStringKey.StyleName:
        this.mutateCurrentStyle((config) => { const next = copyReadStyleConfig(config); next.name = value; return next; });
        break;
      default:
        break;
    }
  }

  private updateColor(key: ReadStyleColorKey, value: number): void {
    const hex = intToColor(value);
    switch (key) {
      case ReadStyleColorKey.Title:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleColor = hex; return next; });
        break;
      case ReadStyleColorKey.TitleNight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.titleColorNight = hex; return next; });
        break;
      case ReadStyleColorKey.TipHeader:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipHeaderColor = hex; return next; });
        break;
      case ReadStyleColorKey.TipHeaderNight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipHeaderColorNight = hex; return next; });
        break;
      case ReadStyleColorKey.TipFooter:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipFooterColor = hex; return next; });
        break;
      case ReadStyleColorKey.TipFooterNight:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipFooterColorNight = hex; return next; });
        break;
      case ReadStyleColorKey.TipDivider:
        this.mutateEffective((config) => { const next = copyReadStyleConfig(config); next.tipDividerColor = hex; return next; });
        break;
      case ReadStyleColorKey.Text:
        this.mutateCurrentStyle((config) => {
          const next = copyReadStyleConfig(config);
          const mode = this.currentMode();
          if (mode === MODE_EINK) {
            next.textColorEInk = hex;
          } else if (mode === MODE_NIGHT) {
            next.textColorNight = hex;
          } else {
            next.textColor = hex;
          }
          return next;
        });
        break;
      case ReadStyleColorKey.TextAccent:
        this.mutateCurrentStyle((config) => {
          const next = copyReadStyleConfig(config);
          const mode = this.currentMode();
          if (mode === MODE_EINK) {
            next.textAccentColorEInk = hex;
          } else if (mode === MODE_NIGHT) {
            next.textAccentColorNight = hex;
          } else {
            next.textAccentColor = hex;
          }
          return next;
        });
        break;
      case ReadStyleColorKey.Shadow:
        // 上游 `nightThemeValue`：墨水屏与夜间共用 night 分支。
        this.mutateCurrentStyle((config) => {
          const next = copyReadStyleConfig(config);
          if (this.currentMode() === MODE_DAY) {
            next.shadowColor = hex;
          } else {
            next.shadowColorN = hex;
          }
          return next;
        });
        break;
      case ReadStyleColorKey.Underline:
        this.mutateCurrentStyle((config) => {
          const next = copyReadStyleConfig(config);
          if (this.currentMode() === MODE_DAY) {
            next.underlineColor = hex;
          } else {
            next.underlineColorNight = hex;
          }
          return next;
        });
        break;
      default:
        break;
    }
  }

  clearMissingTextFont(): void {
    this.updateString(ReadStyleStringKey.TextFont, '');
    this.save();
  }

  // ---------------------------------------------------------------- 样式列表

  applyPreset(index: number): boolean {
    const configs = this.repository.configsSnapshot();
    // 上游取 `DefaultData.readConfigs[index]`（内置预设），本地内置预设就是列表前 N 份。
    if (index < 0 || index >= READER_STYLE_PRESET_COUNT || index >= configs.length) {
      return false;
    }
    this.replaceSelected(configs[index]);
    this.save();
    return true;
  }

  private replaceSelected(config: ReadStyleConfig): void {
    const next = copyReadStyleConfig(config);
    this.repository.replaceConfigAt(this.selectedIndex, next, this.shareLayout);
  }

  addStyle(): number {
    const configs = this.repository.configsSnapshot();
    const source = this.shareLayout ? this.repository.shareConfigSnapshot()
      : this.repository.configAt(this.selectedIndex);
    const next = this.asNewStyle(source);
    const index = this.repository.addConfig(next);
    this.save();
    return index;
  }

  /**
   * 复刻「正在使用」那份的排版做新样式：背景整组回构造默认（背景图/背景色/透明度/
   * 状态栏明暗 ⇒ 纯色、默认底色），名字清空；其余原样保留（上游 `Config.asNewStyle()`）。
   */
  private asNewStyle(source: ReadStyleConfig): ReadStyleConfig {
    const defaults = defaultReadStyleConfig('');
    const next = copyReadStyleConfig(source);
    next.name = '';
    next.bgType = defaults.bgType;
    next.bgStr = defaults.bgStr;
    next.bgTypeNight = defaults.bgTypeNight;
    next.bgStrNight = defaults.bgStrNight;
    next.bgTypeEInk = defaults.bgTypeEInk;
    next.bgStrEInk = defaults.bgStrEInk;
    next.bgAlpha = defaults.bgAlpha;
    next.darkStatusIcon = defaults.darkStatusIcon;
    next.darkStatusIconNight = defaults.darkStatusIconNight;
    next.darkStatusIconEInk = defaults.darkStatusIconEInk;
    return next;
  }

  deleteCurrentStyle(): boolean {
    const configs = this.repository.configsSnapshot();
    const deletedName = configs.length > this.selectedIndex
      ? configs[this.selectedIndex].name : '';
    if (!this.repository.deleteConfigAt(this.selectedIndex)) {
      return false;
    }
    this.shiftSelectedAfterDelete([this.selectedIndex]);
    this.removeConfigBinding(deletedName);
    this.save();
    return true;
  }

  moveStyle(from: number, to: number): boolean {
    if (!this.repository.moveStyle(from, to)) {
      return false;
    }
    this.selectedIndex = shiftIndexAfterMove(this.selectedIndex, from, to);
    this.save();
    return true;
  }

  deleteStylesAt(indices: number[]): boolean {
    const configs = this.repository.configsSnapshot();
    const targets: number[] = [];
    for (let index = 0; index < indices.length; index++) {
      const target = indices[index];
      if (target >= READER_STYLE_PRESET_COUNT && target < configs.length
        && targets.indexOf(target) < 0) {
        targets.push(target);
      }
    }
    if (targets.length === 0) {
      return false;
    }
    targets.sort((left: number, right: number) => left - right);
    // 删完就查不到名字，高亮规则要按名字解绑，所以先取。
    const removedNames: string[] = [];
    for (let index = 0; index < targets.length; index++) {
      removedNames.push(configs[targets[index]].name);
    }
    if (!this.repository.deleteStylesAt(targets)) {
      return false;
    }
    this.shiftSelectedAfterDelete(targets);
    for (let index = 0; index < removedNames.length; index++) {
      this.removeConfigBinding(removedNames[index]);
    }
    this.save();
    return true;
  }

  /** 删除若干下标后平移选中项：被删的落到前一份，其后的一律前移。 */
  private shiftSelectedAfterDelete(targets: number[]): void {
    let removedBefore = 0;
    for (let index = 0; index < targets.length; index++) {
      if (targets[index] <= this.selectedIndex) {
        removedBefore++;
      }
    }
    if (removedBefore === 0) {
      return;
    }
    this.selectedIndex = Math.max(0, this.selectedIndex - removedBefore);
  }

  moveStylesToEdge(indices: number[], toTop: boolean): boolean {
    const before = this.repository.configsSnapshot();
    const selectedConfig = this.selectedIndex < before.length
      ? before[this.selectedIndex] : undefined;
    if (!this.repository.moveStylesToEdge(indices, toTop)) {
      return false;
    }
    // 按实例找回选中那份：同名样式也不会认错。
    if (selectedConfig !== undefined) {
      const after = this.repository.configsSnapshot();
      for (let index = 0; index < after.length; index++) {
        if (after[index].id === selectedConfig.id) {
          this.selectedIndex = index;
          break;
        }
      }
    }
    this.save();
    return true;
  }

  /**
   * 上游 `highlightRuleRepository.removeConfigBinding(name)`：删样式时解绑高亮规则。
   *
   * 本地 `data/ReaderHighlightRuleRepository` 没有这个方法（只有 load/getAll/
   * exportRules/importRules/save），规则以 `configName` 记名字；这里不做解绑，
   * 规则会随名字悬空——**这是本地与上游的已知差异**，等该仓储补上解绑方法后再接。
   */
  private removeConfigBinding(name: string): void {
    void name;
  }

  // ---------------------------------------------------------------- 导入导出

  async importCurrentStyle(bytes: Uint8Array): Promise<void> {
    const context = this.context();
    const bundle = await this.repository.importConfigs(context, bytes);
    if (bundle.length > 1) {
      // 批量包：逐份「同名覆盖」，**不动当前选中**（上游 `importStylesIfBundle` 非空分支）。
      for (let index = 0; index < bundle.length; index++) {
        this.repository.importOrReplaceConfig(bundle[index]);
      }
      this.save();
      return;
    }
    // 单份包：整份替换当前样式（上游 `ReadBookConfig.durConfig = import(bytes)`）。
    if (bundle.length === 1) {
      this.replaceSelected(bundle[0]);
      this.save();
    }
  }

  async importOrReplaceStyle(bytes: Uint8Array): Promise<string> {
    const context = this.context();
    const bundle = await this.repository.importConfigs(context, bytes);
    const names: string[] = [];
    for (let index = 0; index < bundle.length; index++) {
      names.push(this.repository.importOrReplaceConfig(bundle[index]));
    }
    if (names.length > 0) {
      this.save();
    }
    // 上游：批量包用「、」连接各名字；单份包就是那一个名字。
    return names.join('、');
  }

  async importStylesAsNew(bytes: Uint8Array): Promise<number | undefined> {
    const context = this.context();
    const bundle = await this.repository.importConfigs(context, bytes);
    if (bundle.length === 0) {
      return undefined;
    }
    const configs = this.repository.configsSnapshot();
    const usedNames: string[] = [];
    for (let index = 0; index < configs.length; index++) {
      usedNames.push(configs[index].name);
    }
    let suffix = 1;
    const uniqueName = (raw: string): string => {
      const base = raw.trim().length > 0 ? raw : '背景样式';
      if (usedNames.indexOf(base) < 0) {
        usedNames.push(base);
        return base;
      }
      let candidate = `${base} (${suffix})`;
      while (usedNames.indexOf(candidate) >= 0) {
        suffix++;
        candidate = `${base} (${suffix})`;
      }
      usedNames.push(candidate);
      return candidate;
    };
    if (bundle.length > 1) {
      // 批量包：逐份追加，**共用这一组去重名字**，避免包内同名主题互相覆盖规则；
      // 返回 undefined —— 批量必须静默，不切换正在使用的主题。
      for (let index = 0; index < bundle.length; index++) {
        const item = copyReadStyleConfig(bundle[index]);
        item.name = uniqueName(item.name);
        this.repository.addConfig(item);
      }
      this.save();
      return undefined;
    }
    const single = copyReadStyleConfig(bundle[0]);
    single.name = uniqueName(single.name);
    const addedIndex = this.repository.addConfig(single);
    this.save();
    return addedIndex;
  }

  async exportCurrentStyle(): Promise<Uint8Array> {
    const context = this.context();
    return await this.repository.exportConfig(context, this.exportableSelected());
  }

  async exportStyles(indices: number[]): Promise<Uint8Array> {
    const context = this.context();
    const configs = this.repository.configsSnapshot();
    const targets: ReadStyleConfig[] = [];
    const seen: number[] = [];
    for (let index = 0; index < indices.length; index++) {
      const target = indices[index];
      if (target >= 0 && target < configs.length && seen.indexOf(target) < 0) {
        seen.push(target);
        targets.push(this.withExportRules(configs[target]));
      }
    }
    return await this.repository.exportConfigs(context, targets);
  }

  async exportStyleAt(index: number): Promise<Uint8Array | undefined> {
    const context = this.context();
    const configs = this.repository.configsSnapshot();
    if (index < 0 || index >= configs.length) {
      return undefined;
    }
    // 与批量包里的小包走同一条 exportConfig，产物格式完全一致。
    return await this.repository.exportConfig(context, this.withExportRules(configs[index]));
  }

  /**
   * 上游 `withExportRules()`：导出前把该样式名下的高亮规则带上。
   *
   * 本地 `data/ReaderHighlightRuleRepository` 只能整份导出/导入（`exportRules(rules)`），
   * 没有「按样式名取规则」的方法；上游是按 `configName` 过滤后挂到 `config.highlightRules`。
   * 这里保留上游的「导出即清规则」语义（`withClearedRules`），规则不随样式包走 ——
   * **这是本地与上游的已知差异**，等该仓储补上按名字查询后再接。
   */
  private withExportRules(config: ReadStyleConfig): ReadStyleConfig {
    return withClearedRules(config);
  }

  /** 上游 `ReadBookConfig.getExportConfig()`：当前样式 + 共享排版开着时合并排版项。 */
  private exportableSelected(): ReadStyleConfig {
    const current = this.repository.configAt(this.selectedIndex);
    if (!this.shareLayout) {
      return withClearedRules(current);
    }
    const shared = this.repository.shareConfigSnapshot();
    return withClearedRules(applySharedLayout(current, shared));
  }

  async saveBackgroundImage(inputStream: Uint8Array, displayName: string | undefined): Promise<string> {
    return this.repository.saveBackgroundImage(this.context(), inputStream, displayName);
  }

  setCurrentBackgroundImage(path: string): void {
    this.mutateCurrentStyle((config) => {
      const next = copyReadStyleConfig(config);
      const mode = this.currentMode();
      if (mode === MODE_EINK) {
        next.bgTypeEInk = BG_TYPE_IMAGE;
        next.bgStrEInk = path;
      } else if (mode === MODE_NIGHT) {
        next.bgTypeNight = BG_TYPE_IMAGE;
        next.bgStrNight = path;
      } else {
        next.bgType = BG_TYPE_IMAGE;
        next.bgStr = path;
      }
      return next;
    });
    this.save();
  }

  setCurrentBackgroundImageForMode(path: string, isNight: boolean): void {
    this.mutateCurrentStyle((config) => {
      const next = copyReadStyleConfig(config);
      if (isNight) {
        next.bgTypeNight = BG_TYPE_IMAGE;
        next.bgStrNight = path;
      } else {
        next.bgType = BG_TYPE_IMAGE;
        next.bgStr = path;
      }
      return next;
    });
    this.save();
  }

  exportConfigsJson(): string {
    return JSON.stringify(this.repository.configsSnapshot());
  }

  exportShareConfigJson(): string {
    return JSON.stringify(this.repository.shareConfigSnapshot());
  }

  allBackgroundImagePaths(): string[] {
    return this.repository.allBackgroundImagePaths();
  }

  clearUnusedBackgrounds(): void {
    this.repository.clearUnusedBackgrounds(this.context());
  }
}
