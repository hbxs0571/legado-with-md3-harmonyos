import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';

/**
 * 变声器预设的 JSON 导入导出：只负责「跟系统文件选择器打交道」，
 * 序列化与合并语义留在 `VoiceEffectStore.exportText` / `importText`。
 *
 * 对应上游 `VoiceEffectViewModel` 里的两处：
 * - `VoiceEffectEffect.OpenImporter` → 系统文件选择器 → 读文本 → `VoiceEffectStore.importText`
 * - `VoiceEffectEffect.SaveExporter("voice_effect_<ts>.json")` → 写文件
 *
 * 上游用 SAF（`ActivityResultContracts.OpenDocument` / `CreateDocument`），
 * 本地对应物是 `@ohos.file.picker` 的 `DocumentViewPicker`：
 * `select` 选已有文件、`save` 落新文件，都是返回 uri 数组。
 */

/** 选一个 JSON 文件并读出文本。用户取消或读取失败返回 undefined。 */
export async function pickJsonText(context: Context): Promise<string | undefined> {
  const options = new picker.DocumentSelectOptions();
  options.fileSuffixFilters = ['变声器预设|.json', 'JSON 文件|.json'];
  options.maxSelectNumber = 1;
  let uri: string | undefined = undefined;
  try {
    const uris = await new picker.DocumentViewPicker(context).select(options);
    uri = uris[0];
  } catch (error) {
    console.error(`[VoiceEffectTransfer] 选择文件失败: ${error}`);
    return undefined;
  }
  if (uri === undefined) {
    return undefined;
  }
  try {
    const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const size = fileIo.statSync(file.fd).size;
      if (size <= 0) {
        return undefined;
      }
      const buffer = new ArrayBuffer(size);
      const read = fileIo.readSync(file.fd, buffer);
      const bytes = new Uint8Array(buffer.slice(0, read));
      return new util.TextDecoder('utf-8').decodeToString(bytes);
    } finally {
      fileIo.closeSync(file);
    }
  } catch (error) {
    console.error(`[VoiceEffectTransfer] 读取文件失败: ${error}`);
    return undefined;
  }
}

/** 让用户选位置保存一个 JSON 文件。保存成功返回 true，取消或失败返回 false。 */
export async function saveJsonText(context: Context, fileName: string, text: string): Promise<boolean> {
  const options = new picker.DocumentSaveOptions();
  options.newFileNames = [fileName];
  options.fileSuffixChoices = ['变声器预设|.json'];
  let uri: string | undefined = undefined;
  try {
    const uris = await new picker.DocumentViewPicker(context).save(options);
    uri = uris[0];
  } catch (error) {
    console.error(`[VoiceEffectTransfer] 选择保存位置失败: ${error}`);
    return false;
  }
  if (uri === undefined) {
    return false;
  }
  try {
    const file = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, text);
    } finally {
      fileIo.closeSync(file);
    }
    return true;
  } catch (error) {
    console.error(`[VoiceEffectTransfer] 写文件失败: ${error}`);
    return false;
  }
}
