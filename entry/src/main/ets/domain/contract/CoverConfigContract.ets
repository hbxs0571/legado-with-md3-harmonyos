/**
 * 封面配置页的界面契约。
 *
 * 逐项对齐上游 ui/config/coverConfig/CoverConfigContract.kt（63 行）：
 * 封面加载/比例/阴影/描边/颜色/文字显示、封面规则（搜索 URL + 表达式）、专辑选择。
 *
 * 平台差异：上游 `ShowToast(stringRes: Int)` 的字符串资源 id 换成资源语义键字符串。
 */

import { CoverSettings } from '../model/settings/CoverSettings';
import { CoverAlbumSelectionUiState, emptyCoverAlbumSelectionUiState } from './CoverAlbumContract';

/** 颜色设置指向哪个字段。对齐上游 `enum CoverColorField { Text, Shadow, TextDark, ShadowDark }`。 */
export enum CoverColorField {
  Text = 0,
  Shadow = 1,
  TextDark = 2,
  ShadowDark = 3
}

/** 封面规则的三项（上游 `CoverRuleUiState`）。 */
export interface CoverRuleUiState {
  enabled: boolean;
  searchUrl: string;
  coverRule: string;
}

/** 封面规则默认值（上游三项分别 false / "" / ""）。 */
export function coverRuleUiState(): CoverRuleUiState {
  return { enabled: false, searchUrl: '', coverRule: '' };
}

/** 打开中的底部弹层。 */
export interface CoverConfigSheet {
  kind: string;
  /** Color 分支的目标字段。 */
  field: CoverColorField;
}

export function coverConfigSheetRule(): CoverConfigSheet {
  return { kind: 'Rule', field: CoverColorField.Text };
}

export function coverConfigSheetAlbum(): CoverConfigSheet {
  return { kind: 'Album', field: CoverColorField.Text };
}

export function coverConfigSheetColor(field: CoverColorField): CoverConfigSheet {
  return { kind: 'Color', field: field };
}

/** 封面配置页的界面状态。 */
export interface CoverConfigUiState {
  settings: CoverSettings;
  albumSelection: CoverAlbumSelectionUiState;
  activeSheet?: CoverConfigSheet;
  rule: CoverRuleUiState;
}

/**
 * 封面配置页的默认状态。
 *
 * 上游 `CoverSettings()` 各字段有默认值，但本地 `CoverSettings` 字段全可选（空对象即默认），
 * 所以这里给出与上游一致的显式默认值，避免界面读到 undefined。
 */
export function emptyCoverConfigUiState(): CoverConfigUiState {
  const settings: CoverSettings = {
    loadOnlyOnWifi: false,
    useDefaultCover: false,
    restrictCoverRatio: true,
    showShadow: false,
    showStroke: true,
    useDefaultColor: true,
    textColor: -16777216,
    shadowColor: -16777216,
    showName: true,
    showAuthor: true,
    textColorDark: -1,
    shadowColorDark: -1,
    showNameDark: true,
    showAuthorDark: true,
    infoOrientation: '0',
    exploreFilterState: 0,
    defaultCover: '',
    defaultCoverDark: ''
  };
  return {
    settings: settings,
    albumSelection: emptyCoverAlbumSelectionUiState(),
    rule: coverRuleUiState()
  };
}

/** 封面配置页的用户动作。 */
export interface CoverConfigIntent {
  kind: string;
  /** 字符串槽：infoOrientation / 规则搜索 URL / 规则表达式 / 选中的专辑 id。 */
  textValue: string;
  /** 布尔槽：十三个 Set 开头的布尔开关。 */
  boolValue: boolean;
  /** 数值槽：颜色值 / exploreFilterState。 */
  numberValue: number;
  /** 弹层：ShowSheet。 */
  sheet?: CoverConfigSheet;
}

function intent(kind: string): CoverConfigIntent {
  return { kind: kind, textValue: '', boolValue: false, numberValue: 0 };
}

export function coverConfigIntentSetLoadOnlyOnWifi(value: boolean): CoverConfigIntent {
  const it = intent('SetLoadOnlyOnWifi');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetUseDefaultCover(value: boolean): CoverConfigIntent {
  const it = intent('SetUseDefaultCover');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetRestrictCoverRatio(value: boolean): CoverConfigIntent {
  const it = intent('SetRestrictCoverRatio');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetShowShadow(value: boolean): CoverConfigIntent {
  const it = intent('SetShowShadow');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetShowStroke(value: boolean): CoverConfigIntent {
  const it = intent('SetShowStroke');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetUseDefaultColor(value: boolean): CoverConfigIntent {
  const it = intent('SetUseDefaultColor');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetInfoOrientation(value: string): CoverConfigIntent {
  const it = intent('SetInfoOrientation');
  it.textValue = value;
  return it;
}

export function coverConfigIntentSetExploreFilterState(value: number): CoverConfigIntent {
  const it = intent('SetExploreFilterState');
  it.numberValue = value;
  return it;
}

export function coverConfigIntentSetShowName(value: boolean): CoverConfigIntent {
  const it = intent('SetShowName');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetShowAuthor(value: boolean): CoverConfigIntent {
  const it = intent('SetShowAuthor');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetShowNameDark(value: boolean): CoverConfigIntent {
  const it = intent('SetShowNameDark');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetShowAuthorDark(value: boolean): CoverConfigIntent {
  const it = intent('SetShowAuthorDark');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetTextColor(value: number): CoverConfigIntent {
  const it = intent('SetTextColor');
  it.numberValue = value;
  return it;
}

export function coverConfigIntentSetShadowColor(value: number): CoverConfigIntent {
  const it = intent('SetShadowColor');
  it.numberValue = value;
  return it;
}

export function coverConfigIntentSetTextColorDark(value: number): CoverConfigIntent {
  const it = intent('SetTextColorDark');
  it.numberValue = value;
  return it;
}

export function coverConfigIntentSetShadowColorDark(value: number): CoverConfigIntent {
  const it = intent('SetShadowColorDark');
  it.numberValue = value;
  return it;
}

export function coverConfigIntentShowSheet(sheet: CoverConfigSheet): CoverConfigIntent {
  const it = intent('ShowSheet');
  it.sheet = sheet;
  return it;
}

export function coverConfigIntentDismissSheet(): CoverConfigIntent {
  return intent('DismissSheet');
}

/** `id` 为空串表示取消专辑选择（上游 `String?` 传 null）。 */
export function coverConfigIntentSelectAlbum(id: string | undefined): CoverConfigIntent {
  const it = intent('SelectAlbum');
  it.textValue = id === undefined ? '' : id;
  return it;
}

export function coverConfigIntentSetRuleEnabled(value: boolean): CoverConfigIntent {
  const it = intent('SetRuleEnabled');
  it.boolValue = value;
  return it;
}

export function coverConfigIntentSetRuleSearchUrl(value: string): CoverConfigIntent {
  const it = intent('SetRuleSearchUrl');
  it.textValue = value;
  return it;
}

export function coverConfigIntentSetRuleExpression(value: string): CoverConfigIntent {
  const it = intent('SetRuleExpression');
  it.textValue = value;
  return it;
}

export function coverConfigIntentRestoreDefaultRule(): CoverConfigIntent {
  return intent('RestoreDefaultRule');
}

export function coverConfigIntentSaveRule(): CoverConfigIntent {
  return intent('SaveRule');
}

/** 封面配置页的一次性副作用。 */
export interface CoverConfigEffect {
  kind: string;
  /** 提示文案的资源语义键。 */
  stringResKey: string;
}

export function coverConfigEffectShowToast(stringResKey: string): CoverConfigEffect {
  return { kind: 'ShowToast', stringResKey: stringResKey };
}
