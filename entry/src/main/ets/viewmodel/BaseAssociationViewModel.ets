/**
 * 「导入 JSON 并识别类型」的状态容器基类，对应上游
 * `ui/association/BaseAssociationViewModel.kt`（49 行）。
 *
 * 上游做一件事：读一个 JSON 文件，按顶层键判断它是什么规则，然后发「成功（类型, uri）」
 * 或「失败（格式不对）」。
 *
 * 键 → 类型的映射（顺序即优先级，先命中先返回，与上游 `when` 一致）：
 * | 顶层键 | 类型 |
 * | --- | --- |
 * | `bookSourceUrl` | `bookSource` |
 * | `sourceUrl` | `rssSource` |
 * | `pattern` | `replaceRule` |
 * | `themeName` | `theme` |
 * | `showRule` | `dictRule` |
 * | `name` + `rule` | `txtRule` |
 * | `name` + `url` | `httpTts` |
 *
 * 上游先试 `$[0]`（数组第一个元素），读不出来再试 `$`（根对象）——因为导出文件
 * 有时是单对象、有时是数组。
 *
 * ArkTS 差异：上游用 `MutableLiveData` 推结果；本地用 `onSuccess`/`onError` 两个回调，
 * 由页面在 `aboutToAppear` 里绑定。JSON 解析用 `JSON.parse`（`jsonPath` 库本地没有）。
 */

import { BaseViewModel } from './BaseViewModel';

/** 上游 `successLive.postValue("bookSource" to uri)` 的 `first` 取值。 */
export enum AssociationRuleType {
  NONE = '',
  BOOK_SOURCE = 'bookSource',
  RSS_SOURCE = 'rssSource',
  REPLACE_RULE = 'replaceRule',
  THEME = 'theme',
  DICT_RULE = 'dictRule',
  TXT_RULE = 'txtRule',
  HTTP_TTS = 'httpTts'
}

/** 识别结果：`type` 为 `NONE` 表示失败，看 `message`。 */
export interface AssociationImportResult {
  type: AssociationRuleType;
  /** 原始 URI（上游把 `uri.toString()` 一起传下去，接收方再读一次文件）。 */
  uri: string;
  /** 仅失败时有值；上游固定文案「格式不对」。 */
  message: string;
}

/** 上游 `errorLive.postValue("格式不对")` 的文案，一字不改。 */
export const ASSOCIATION_FORMAT_ERROR: string = '格式不对';

export abstract class BaseAssociationViewModel extends BaseViewModel {

  /** 上游 `successLive`。 */
  private onSuccessValue: (type: AssociationRuleType, uri: string) => void =
    (_type: AssociationRuleType, _uri: string): void => {};

  /** 上游 `errorLive`。 */
  private onErrorValue: (message: string) => void = (_message: string): void => {};

  /** 页面绑定成功回调（上游 `successLive.observe`）。 */
  bindSuccessSink(sink: (type: AssociationRuleType, uri: string) => void): void {
    this.onSuccessValue = sink;
  }

  /** 页面绑定失败回调（上游 `errorLive.observe`）。 */
  bindErrorSink(sink: (message: string) => void): void {
    this.onErrorValue = sink;
  }

  /**
   * 上游 `importJson(uri)`：读文件 → 识别类型 → 发结果。
   *
   * 文件读取由调用方完成（ArkTS 要 Context 与 `fileIo`），这里只做识别，
   * 因为识别逻辑是纯函数、可单测；读文件那一步是平台差异。
   */
  importJsonText(uri: string, text: string): AssociationImportResult {
    const result: AssociationImportResult = this.detect(text);
    result.uri = uri;
    if (result.type === AssociationRuleType.NONE) {
      this.onErrorValue(result.message);
    } else {
      this.onSuccessValue(result.type, uri);
    }
    return result;
  }

  /**
   * 上游 `importJson` 里的识别段：先试数组第一个元素，再试根对象。
   *
   * 上游用 `jsonPath.parse(it).read<Map<String, *>>("$[0]")`，读失败返回 `null`
   * 后 fallback 到 `"$"`；本地等价物是 `JSON.parse` 后看是不是数组。
   */
  detect(text: string): AssociationImportResult {
    let parsed: Object | undefined = undefined;
    try {
      parsed = JSON.parse(text) as Object;
    } catch (error) {
      return { type: AssociationRuleType.NONE, uri: '', message: ASSOCIATION_FORMAT_ERROR };
    }
    const map: Map<string, Object> | undefined = this.pickFirstMap(parsed);
    if (map === undefined) {
      return { type: AssociationRuleType.NONE, uri: '', message: ASSOCIATION_FORMAT_ERROR };
    }
    const type: AssociationRuleType = this.detectType(map);
    if (type === AssociationRuleType.NONE) {
      return { type: AssociationRuleType.NONE, uri: '', message: ASSOCIATION_FORMAT_ERROR };
    }
    return { type: type, uri: '', message: '' };
  }

  /**
   * 上游 `$[0]` 优先、失败回落 `$`。
   *
   * 数组且首元素是对象 → 用首元素；对象 → 用自身；其余 → `undefined`（判失败）。
   */
  private pickFirstMap(parsed: Object): Map<string, Object> | undefined {
    if (Array.isArray(parsed)) {
      const list: Object[] = parsed as Object[];
      if (list.length === 0) {
        return undefined;
      }
      return this.asMap(list[0]);
    }
    return this.asMap(parsed);
  }

  /** 把 `JSON.parse` 出来的对象转成 `Map`，非对象返回 `undefined`。 */
  private asMap(value: Object): Map<string, Object> | undefined {
    if (value === null || typeof value !== 'object' || Array.isArray(value)) {
      return undefined;
    }
    const record: Record<string, Object> = value as Record<string, Object>;
    const map: Map<string, Object> = new Map<string, Object>();
    const keys: string[] = Object.keys(record);
    for (let i = 0; i < keys.length; i++) {
      map.set(keys[i], record[keys[i]]);
    }
    return map;
  }

  /** 上游 `when { map.containsKey(...) }` 的七条分支，顺序不可调换。 */
  private detectType(map: Map<string, Object>): AssociationRuleType {
    if (map.has('bookSourceUrl')) {
      return AssociationRuleType.BOOK_SOURCE;
    }
    if (map.has('sourceUrl')) {
      return AssociationRuleType.RSS_SOURCE;
    }
    if (map.has('pattern')) {
      return AssociationRuleType.REPLACE_RULE;
    }
    if (map.has('themeName')) {
      return AssociationRuleType.THEME;
    }
    if (map.has('showRule')) {
      return AssociationRuleType.DICT_RULE;
    }
    if (map.has('name') && map.has('rule')) {
      return AssociationRuleType.TXT_RULE;
    }
    if (map.has('name') && map.has('url')) {
      return AssociationRuleType.HTTP_TTS;
    }
    return AssociationRuleType.NONE;
  }
}
