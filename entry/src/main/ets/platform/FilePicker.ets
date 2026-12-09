/**
 * 文件/图片/音频选择器的平台封装。
 *
 * ## 收口对象
 * 上游（Android）用 Activity Result API 的 `OpenDocument` / `CreateDocument` / `PickVisualMedia`
 * 三类 intent，全部集中在 `ui/**` 的 `rememberLauncherForActivityResult` 里。本地此前 32 个文件
 * 各自 `import { picker } from '@kit.CoreFileKit'`、各自 `new picker.DocumentViewPicker(context)`，
 * 一共 134 处 —— 平台调用散在业务层，且每处都重复处理同一批平台差异。
 *
 * ## 收窄了什么（不是「把 import 挪个位置」）
 * 1. **取消的表示**：平台在用户取消时**不抛异常**，而是返回空数组（`DictRuleRepository.ets:146-150`
 *    等调用点都靠 `uris[0] === undefined` 判断）。这里统一归一：选文件返回空数组、存文件返回空串。
 *    业务侧不必再逐个判 `undefined`。
 * 2. **后缀过滤串的拼法**：平台要求 `'描述|.ext'` 形式（`@ohos.file.picker.d.ts:451`），描述写错
 *    或漏写竖线在真机上表现为「过滤器静默失效、所有文件都能选」。这里只收扩展名数组，描述由本文件
 *    统一生成。
 * 3. **构造重载**：`DocumentViewPicker` 有三个构造重载（无参 / `context` / `context + window`，
 *    `@ohos.file.picker.d.ts:646-687`），无参构造在部分版本取不到正确的窗口上下文，弹框会挂到
 *    后台任务上。这里一律用带 `context` 的那个。
 * 4. **错误归一**：平台抛 `BusinessError`（`code` 是数字），业务侧此前各写各的提示。这里统一抛
 *    `PlatformPickerError`，带 `code` 与中文 `message`。
 *
 * ## 没做的
 * `picker` 还有 `AudioSaveOptions`、`MergeTypeMode`、`DocumentPickerMode`、`allowsMulFolderSelection`
 * 等能力，本地零消费点（`grep -rn "AudioSaveOptions\|MergeTypeMode\|DocumentPickerMode"` = 0），
 * 按「上游没有的不加」不预先开口子；真有消费方时再按需补。
 */
import { picker } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';

/** 选文件/选目录的收窄选项。 */
export interface PlatformFilePickOptions {
  /** 只允许的扩展名，带点，例如 `['.json', '.txt']`；空数组表示不限制。 */
  suffixes?: string[];
  /** 是否允许多选，默认 false。 */
  multiple?: boolean;
  /** 多选上限，默认 1；`multiple` 为 false 时忽略。 */
  maxCount?: number;
  /** 选目录而不是选文件（对齐 `DocumentSelectMode.FOLDER`）。 */
  folder?: boolean;
  /** 打开时的起始位置（平台要求是 `file://` 形式的 URI）。 */
  defaultPath?: string;
}

/** 存文件的收窄选项。 */
export interface PlatformFileSaveOptions {
  /** 默认文件名，含扩展名。 */
  fileName: string;
  /** 后缀候选，只写扩展名，例如 `['.json']`；空数组表示不限制。 */
  suffixes?: string[];
  /** 打开时的起始位置（`file://` URI）。 */
  defaultPath?: string;
  /** 目标文件已存在时是否自动创建空文件，默认 false（与平台默认一致）。 */
  autoCreate?: boolean;
}

/** 选图片/视频的收窄选项。 */
export interface PlatformMediaPickOptions {
  /** `'image'` 只选图片（默认）、`'video'` 只选视频、`'all'` 两者都要。 */
  kind?: string;
  /** 多选上限，默认 1。 */
  maxCount?: number;
}

/** 选音频的收窄选项。 */
export interface PlatformAudioPickOptions {
  /** 多选上限，默认 1。 */
  maxCount?: number;
}

/** 选择器抛出的归一错误。 */
export class PlatformPickerError extends Error {
  /** 平台错误码；本文件自己判定的情形用 0。 */
  readonly code: number;

  constructor(message: string, code: number) {
    super(message);
    this.name = 'PlatformPickerError';
    this.code = code;
  }
}

/** 文件/图片/音频选择器的平台封装。 */
export class PlatformFilePicker {
  /** 后缀列表拼成平台的 `'描述|.ext'` 串；描述统一用扩展名本身，避免各调用点写出不同文案。 */
  private static suffixFilters(suffixes?: string[]): string[] | undefined {
    if (suffixes === undefined || suffixes.length === 0) {
      return undefined;
    }
    const filters: string[] = [];
    for (let index = 0; index < suffixes.length; index++) {
      const suffix = suffixes[index];
      // 平台要求带前导点（`@ohos.file.picker.d.ts:451` 的示例是 `.png`），漏写会让过滤器失效。
      const normalized = suffix.startsWith('.') ? suffix : `.${suffix}`;
      filters.push(`${normalized.slice(1)}|${normalized}`);
    }
    return filters;
  }

  /** 后缀候选串，规则同上。 */
  private static suffixChoices(suffixes?: string[]): string[] | undefined {
    return PlatformFilePicker.suffixFilters(suffixes);
  }

  /**
   * 选文件或目录。返回选中的 URI 列表；用户取消返回**空数组**（不是 null、不抛异常）。
   */
  static async selectDocuments(context: Context, options?: PlatformFilePickOptions): Promise<string[]> {
    const selectOptions = new picker.DocumentSelectOptions();
    const pick = options ?? {};
    const filters = PlatformFilePicker.suffixFilters(pick.suffixes);
    if (filters !== undefined) {
      selectOptions.fileSuffixFilters = filters;
    }
    const multiple = pick.multiple === true;
    selectOptions.maxSelectNumber = multiple ? Math.max(1, pick.maxCount ?? 1) : 1;
    if (pick.folder === true) {
      selectOptions.selectMode = picker.DocumentSelectMode.FOLDER;
    }
    if (pick.defaultPath !== undefined && pick.defaultPath.length > 0) {
      selectOptions.defaultFilePathUri = pick.defaultPath;
    }
    try {
      const uris = await new picker.DocumentViewPicker(context).select(selectOptions);
      return uris;
    } catch (error) {
      throw PlatformFilePicker.normalize(error, '选择文件失败');
    }
  }

  /**
   * 弹保存对话框并返回目标 URI；用户取消返回**空串**。
   *
   * 只负责拿到 URI，写内容仍由调用方用 `fileIo` 做 —— 不同调用点写的编码不同
   * （`DictRuleRepository.ets:169-172` 记了「传字符串比传 Uint8Array 可靠」这个坑），
   * 把写入也吞进平台层会让那个坑重新出现。
   */
  static async saveDocument(context: Context, options: PlatformFileSaveOptions): Promise<string> {
    const saveOptions = new picker.DocumentSaveOptions();
    saveOptions.newFileNames = [options.fileName];
    const choices = PlatformFilePicker.suffixChoices(options.suffixes);
    if (choices !== undefined) {
      saveOptions.fileSuffixChoices = choices;
    }
    if (options.defaultPath !== undefined && options.defaultPath.length > 0) {
      saveOptions.defaultFilePathUri = options.defaultPath;
    }
    saveOptions.autoCreateEmptyFile = options.autoCreate === true;
    try {
      const uris = await new picker.DocumentViewPicker(context).save(saveOptions);
      const uri = uris.length > 0 ? uris[0] : undefined;
      return uri ?? '';
    } catch (error) {
      throw PlatformFilePicker.normalize(error, '保存文件失败');
    }
  }

  /** 选图片或视频。返回 URI 列表；取消返回空数组。 */
  static async selectMedia(context: Context, options?: PlatformMediaPickOptions): Promise<string[]> {
    const selectOptions = new picker.PhotoSelectOptions();
    const pick = options ?? {};
    const kind = pick.kind ?? 'image';
    if (kind === 'video') {
      selectOptions.MIMEType = picker.PhotoViewMIMETypes.VIDEO_TYPE;
    } else if (kind === 'all') {
      selectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_VIDEO_TYPE;
    } else {
      selectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
    }
    selectOptions.maxSelectNumber = Math.max(1, pick.maxCount ?? 1);
    try {
      const result = await new picker.PhotoViewPicker(context).select(selectOptions);
      return result.photoUris;
    } catch (error) {
      throw PlatformFilePicker.normalize(error, '选择图片失败');
    }
  }

  /** 选音频。返回 URI 列表；取消返回空数组。 */
  static async selectAudios(context: Context, options?: PlatformAudioPickOptions): Promise<string[]> {
    const selectOptions = new picker.AudioSelectOptions();
    const pick = options ?? {};
    selectOptions.maxSelectNumber = Math.max(1, pick.maxCount ?? 1);
    try {
      const uris = await new picker.AudioViewPicker(context).select(selectOptions);
      return uris;
    } catch (error) {
      throw PlatformFilePicker.normalize(error, '选择音频失败');
    }
  }

  /**
   * 平台错误归一。
   *
   * 平台在用户取消时返回空数组而不是抛异常，所以走到这里的都是真错误。`BusinessError.code`
   * 是数字（`@ohos.base.d.ts`），拼进 message 便于用户截图反馈；`Error` 走 `message`。
   */
  private static normalize(error: Object, fallback: string): PlatformPickerError {
    const business = error as BusinessError;
    const code = business.code;
    const detail = business.message;
    if (code !== undefined && detail !== undefined && detail.length > 0) {
      return new PlatformPickerError(`${fallback}（${code}：${detail}）`, code);
    }
    if (detail !== undefined && detail.length > 0) {
      return new PlatformPickerError(`${fallback}（${detail}）`, 0);
    }
    return new PlatformPickerError(fallback, 0);
  }
}
