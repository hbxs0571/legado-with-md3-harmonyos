import zlib from '@ohos.zlib';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import {
  copyReadStyleConfig,
  defaultReadStyleConfig,
  ReadStyleConfig,
} from '../../domain/model/settings/ReadStyleConfig';
import { READ_STYLE_PRESET_COUNT } from '../../domain/model/settings/ReadStyleState';

/** 内置预设的装载来源（对齐上游 `assets/defaultData/readConfig.json`）。 */
const BUILTIN_CONFIG_PATH: string = 'readConfig.json';
/** 排版列表的落盘文件名，对齐上游 `ReadBookConfig.configFileName`。 */
const CONFIG_FILE_NAME: string = 'readConfig.json';
/** 共享排版那一份的落盘文件名，对齐上游 `ReadBookConfig.shareConfigFileName`。 */
const SHARE_CONFIG_FILE_NAME: string = 'shareReadConfig.json';
/** 导入导出暂存目录名。 */
const STAGING_DIR_NAME: string = 'read-style';
/** 单样式包内的配置文件名（与批量包区分：批量包顶层没有它、条目全是 .zip）。 */
const PACKAGE_CONFIG_NAME: string = 'config.json';
/** 背景图目录名。 */
const BACKGROUND_DIR_NAME: string = 'bg';
/** 批量包条目的扩展名。 */
const BUNDLE_ENTRY_SUFFIX: string = '.zip';
/** 背景图默认名与扩展名（对齐上游 `saveBackgroundImage`）。 */
const DEFAULT_BACKGROUND_NAME: string = 'read_bg';
const DEFAULT_BACKGROUND_EXTENSION: string = 'jpg';
/** 单次导入的条目上限，防止畸形包把内存撑爆。 */
const MAX_BUNDLE_ENTRIES: number = 512;

/**
 * 排版配置列表的**唯一所有者**，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ReadStyleConfigStore.kt`（192 行）
 * 与 `ReadStyleRepository.kt` 的合并职责。
 *
 * ## 为什么合成一个类
 *
 * 上游拆成两层：`ReadStyleRepository` 管文件（读/写/导入导出/背景图），
 * `ReadStyleConfigStore` 管内存列表（增删改排序 + 一把锁）。本地 ArkTS 没有
 * `@Synchronized`，也没有协程，两层之间那种「临界区内取快照、临界区外异步落盘」的
 * 交接在单线程事件循环里退化成一次 `await`，再拆两个类只会让调用方多绕一圈。
 * 因此合并为「内存列表 + 文件落盘」一个类，锁由「串行 saveQueue」承担。
 *
 * ## 本类不知道当前选中哪一份
 *
 * 与上游一致：`styleSelect` / `shareLayout` 是阅读设置项，由网关读出来再传进来。
 * 本类只负责「第 N 份是什么」。
 *
 * ## 平台适配（逐条说明，不是简化）
 *
 * 1. **`@Transient` 字段不落盘**：上游 `ReadBookConfig.Config` 里 `id` 与 11 个
 *    `menu*` 字段标了 `@Transient`，Gson 会跳过。本地 `ReadStyleConfig` 已经没有
 *    `menu*`（菜单配置属于 `ReaderSettingsSnapshot`），只剩 `id` 需要在序列化时排除。
 *
 * 2. **原子写用「临时文件 + rename」**：上游 `FileUtils.writeTextAtomic` 也是这个做法。
 *    直接 `TRUNC` 覆盖会留一个「写到一半被杀进程就全丢」的窗口，而两份文件
 *    （列表 + 共享排版）必须彼此自洽。
 *
 * 3. **导入导出用 `@ohos.zlib` 整目录压缩 / 解压**：上游用 `ZipUtils.zipFiles`
 *    逐文件打包，本地没有等价 API；`zlib.compressFile(dir, zip, {})` 会保留目录内
 *    相对层级，与上游产物结构一致（单样式包 = 目录里有 `config.json` + 资产文件；
 *    批量包 = 目录里只有若干 `.zip`）。
 *
 * 4. **字体导入只保留路径**：上游会把字体文件一起打进包并在导入时落到字体目录。
 *    本地字体目录由 `ReaderSettingsRepository.fontFolder` 管，且 `textFont` 存的就是
 *    绝对路径；包内字体按同名落到 `filesDir/fonts/` 并改写 `textFont`。见 `importFont`。
 */
export class ReadBookStyleConfigRepository {
  /** 内存列表；`null` 表示还没装载过。 */
  private configList: ReadStyleConfig[] | undefined = undefined;
  /** 共享排版那一份；未装载时 `undefined`。 */
  private shareConfig: ReadStyleConfig | undefined = undefined;
  /** 串行落盘队列，保证「后一次写覆盖前一次」且不会交叉写坏文件。 */
  private saveQueue: Promise<void> = Promise.resolve();
  /** 待保存快照：与上游 `ReadStyleSaveQueue` 的 CONFLATED 语义一致，只保留最新一份。 */
  private pendingSave: ReadStyleConfig[] | undefined = undefined;
  private pendingShare: ReadStyleConfig | undefined = undefined;
  private saving: boolean = false;

  /** 列表文件路径。 */
  configFilePath(context: Context): string {
    return `${context.filesDir}/${CONFIG_FILE_NAME}`;
  }

  /** 共享排版文件路径。 */
  shareConfigFilePath(context: Context): string {
    return `${context.filesDir}/${SHARE_CONFIG_FILE_NAME}`;
  }

  /** 背景图目录。 */
  backgroundDirectory(context: Context): string {
    return `${context.filesDir}/${BACKGROUND_DIR_NAME}`;
  }

  /**
   * 装载列表与共享配置。
   *
   * 上游分两步（`initConfigs()` / `initShareConfig()`），本地合成一次，
   * 因为调用方总是两个都要。重复调用是安全的（会重新读盘）。
   */
  async load(context: Context): Promise<void> {
    const configs = await this.readConfigs(context);
    this.configList = configs;
    const fallback = configs.length > READ_STYLE_PRESET_COUNT
      ? configs[READ_STYLE_PRESET_COUNT]
      : defaultReadStyleConfig(newId());
    this.shareConfig = this.readShareConfig(context, fallback);
  }

  /** 是否已装载。 */
  isLoaded(): boolean {
    return this.configList !== undefined;
  }

  /** 整份快照（调用方不得就地修改）。 */
  configsSnapshot(): ReadStyleConfig[] {
    const list = this.configList ?? [];
    const out: ReadStyleConfig[] = [];
    for (let index = 0; index < list.length; index++) {
      out.push(list[index]);
    }
    return out;
  }

  /** 共享排版快照。 */
  shareConfigSnapshot(): ReadStyleConfig {
    return this.shareConfig ?? defaultReadStyleConfig(newId());
  }

  /**
   * 按下标取用。配置文件缺斤少两时先恢复默认，保证预设始终在。
   *
   * 上游 `configAt(index)`：`if (configList.size < READ_STYLE_PRESET_COUNT) resetAllLocked()`，
   * 然后 `getOrNull(index) ?: configList[0]`。
   */
  configAt(index: number): ReadStyleConfig {
    const list = this.ensurePresets();
    if (index >= 0 && index < list.length) {
      return list[index];
    }
    return list[0];
  }

  /**
   * 整份替换（应用预设 / 导入）。共享排版开着时共享那份跟着换。
   *
   * 保留原 `id`——列表身份不能因为换内容而变，否则删除/排序后选中项会认错。
   */
  replaceConfigAt(index: number, config: ReadStyleConfig, alsoShare: boolean): void {
    const list = this.ensurePresets();
    if (index < 0 || index >= list.length) { return; }
    const replacement = copyReadStyleConfig(config);
    replacement.id = list[index].id;
    list[index] = replacement;
    if (alsoShare) {
      this.shareConfig = copyReadStyleConfig(replacement);
    }
  }

  /** 改**当前样式**那一份的字段（共享排版开着时也只动这一份）。 */
  updateStyleAt(index: number, transform: (config: ReadStyleConfig) => ReadStyleConfig): void {
    const list = this.ensurePresets();
    const target = index >= 0 && index < list.length ? index : 0;
    const next = transform(copyReadStyleConfig(list[target]));
    next.id = list[target].id;
    list[target] = next;
  }

  /** 改**当前生效**那一份：共享排版开着时是共享那份，否则就是当前样式。 */
  updateEffective(index: number, useShare: boolean,
    transform: (config: ReadStyleConfig) => ReadStyleConfig): void {
    if (useShare) {
      const base = this.shareConfig ?? defaultReadStyleConfig(newId());
      const next = transform(copyReadStyleConfig(base));
      next.id = base.id;
      this.shareConfig = next;
      return;
    }
    this.updateStyleAt(index, transform);
  }

  /** 追加一份（新样式），返回下标。 */
  addConfig(config: ReadStyleConfig): number {
    const list = this.ensurePresets();
    const added = copyReadStyleConfig(config);
    added.id = newId();
    list.push(added);
    return list.length - 1;
  }

  /**
   * 按名字导入或覆盖，返回名字。
   *
   * 同名替换保留原 `id`，不同名追加新 `id` —— 与上游
   * `importOrReplaceConfig` 一致。
   */
  importOrReplaceConfig(config: ReadStyleConfig): string {
    const list = this.ensurePresets();
    let target = -1;
    for (let index = 0; index < list.length; index++) {
      if (list[index].name === config.name) {
        target = index;
        break;
      }
    }
    if (target >= 0) {
      const replacement = copyReadStyleConfig(config);
      replacement.id = list[target].id;
      list[target] = replacement;
    } else {
      const added = copyReadStyleConfig(config);
      added.id = newId();
      list.push(added);
    }
    return config.name;
  }

  /** 删除下标处的一份；预设不允许删。 */
  deleteConfigAt(index: number): boolean {
    const list = this.ensurePresets();
    if (list.length <= READ_STYLE_PRESET_COUNT) { return false; }
    if (index < 0 || index >= list.length) { return false; }
    list.splice(index, 1);
    return true;
  }

  /**
   * 在自建样式区内重排（先移除再插入到 `to`，语义同上游 `utils.move`）。
   *
   * 只允许 `from`/`to` 都在自建区：前 `READ_STYLE_PRESET_COUNT` 份是 `applyPreset` 的取值依据，
   * 也是配置缺斤少两时的补齐来源，位置不能变。
   */
  moveStyle(from: number, to: number): boolean {
    const list = this.ensurePresets();
    if (!this.isCustomIndex(from, list.length) || !this.isCustomIndex(to, list.length)) {
      return false;
    }
    if (from === to) { return false; }
    const moving = list.splice(from, 1)[0];
    if (moving === undefined) { return false; }
    list.splice(to, 0, moving);
    return true;
  }

  /** 批量删除自建样式（下标按删除前算）。 */
  deleteStylesAt(indices: number[]): boolean {
    const list = this.ensurePresets();
    const targets: number[] = [];
    for (let index = 0; index < indices.length; index++) {
      const value = indices[index];
      if (this.isCustomIndex(value, list.length) && targets.indexOf(value) < 0) {
        targets.push(value);
      }
    }
    if (targets.length === 0) { return false; }
    targets.sort((left: number, right: number) => right - left);
    for (let index = 0; index < targets.length; index++) {
      list.splice(targets[index], 1);
    }
    return true;
  }

  /** 整块搬到边缘，块内保持原相对次序。 */
  moveStylesToEdge(indices: number[], toTop: boolean): boolean {
    const list = this.ensurePresets();
    const targets: number[] = [];
    for (let index = 0; index < indices.length; index++) {
      const value = indices[index];
      if (this.isCustomIndex(value, list.length) && targets.indexOf(value) < 0) {
        targets.push(value);
      }
    }
    if (targets.length === 0) { return false; }
    targets.sort((left: number, right: number) => left - right);
    const moving: ReadStyleConfig[] = [];
    for (let index = 0; index < targets.length; index++) {
      const config = list[targets[index]];
      if (config !== undefined) { moving.push(config); }
    }
    // 从后往前删，避免下标漂移
    const descending = targets.slice().sort((left: number, right: number) => right - left);
    for (let index = 0; index < descending.length; index++) {
      list.splice(descending[index], 1);
    }
    if (toTop) {
      list.splice(READ_STYLE_PRESET_COUNT, 0, ...moving);
    } else {
      for (let index = 0; index < moving.length; index++) {
        list.push(moving[index]);
      }
    }
    return true;
  }

  /** 备份要把排版引用到的背景图一起带走（`bgType == 2` 的那些路径）。 */
  allBackgroundImagePaths(): string[] {
    const configs = this.configsSnapshot();
    const paths: string[] = [];
    for (let index = 0; index < configs.length; index++) {
      const config = configs[index];
      if (config.bgType === 2 && config.bgStr.length > 0) { pushUnique(paths, config.bgStr); }
      if (config.bgTypeNight === 2 && config.bgStrNight.length > 0) { pushUnique(paths, config.bgStrNight); }
      if (config.bgTypeEInk === 2 && config.bgStrEInk.length > 0) { pushUnique(paths, config.bgStrEInk); }
    }
    return paths;
  }

  /** 清掉没有任何排版引用的背景图，以及导入导出留下的缓存目录。 */
  clearUnusedBackgrounds(context: Context): void {
    const keep = this.allBackgroundImagePaths();
    const directory = this.backgroundDirectory(context);
    if (fileIo.accessSync(directory)) {
      const names = fileIo.listFileSync(directory);
      for (let index = 0; index < names.length; index++) {
        const full = `${directory}/${names[index]}`;
        if (keep.indexOf(full) >= 0) { continue; }
        try {
          fileIo.unlinkSync(full);
        } catch (error) {
          console.warn(`[ReadStyle] 删除未引用背景图失败 ${full}: ${String(error)}`);
        }
      }
    }
    const staging = `${context.filesDir}/${STAGING_DIR_NAME}`;
    removeDirectory(staging);
  }

  /** 保存一份背景图，返回落盘后的绝对路径。 */
  saveBackgroundImage(context: Context, bytes: Uint8Array, displayName: string | undefined): string {
    const directory = this.backgroundDirectory(context);
    ensureDirectory(directory);
    const rawName = displayName === undefined ? '' : displayName.trim();
    const baseName = rawName.length > 0 ? stripExtension(rawName) : DEFAULT_BACKGROUND_NAME;
    const extension = rawName.length > 0 ? fileExtension(rawName, DEFAULT_BACKGROUND_EXTENSION)
      : DEFAULT_BACKGROUND_EXTENSION;
    const safeBase = baseName.replace(/[\\/:*?"<>|\s]/g, '_');
    const target = `${directory}/${safeBase}_${Date.now()}.${extension}`;
    const file = fileIo.openSync(target,
      fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, bytes.buffer.slice(bytes.byteOffset,
        bytes.byteOffset + bytes.byteLength) as ArrayBuffer);
    } finally {
      fileIo.closeSync(file);
    }
    return target;
  }

  /**
   * 导出一份样式为单样式包（zip 字节）。
   *
   * 对齐上游 `ReadStyleRepository.export(config)`：包内是 `config.json` +
   * 三份背景图（`bgType == 2` 时）+ 字体文件（存在且可读时）。
   */
  async exportConfig(context: Context, config: ReadStyleConfig): Promise<Uint8Array> {
    const staging = this.stagingDirectory(context, 'export');
    removeDirectory(staging);
    ensureDirectory(staging);
    try {
      const exported = copyReadStyleConfig(config);
      await this.addBackgroundFile(exported, 0, staging, 'bg-day');
      await this.addBackgroundFile(exported, 1, staging, 'bg-night');
      await this.addBackgroundFile(exported, 2, staging, 'bg-eink');
      await this.addFontFile(exported, 'textFont', staging);
      await this.addFontFile(exported, 'titleFont', staging);
      writeTextFile(`${staging}/${PACKAGE_CONFIG_NAME}`, serializeConfig(exported));
      const zipPath = `${staging}.zip`;
      if (fileIo.accessSync(zipPath)) { fileIo.unlinkSync(zipPath); }
      await zlib.compressFile(staging, zipPath, {});
      const bytes = readFileBytes(zipPath);
      fileIo.unlinkSync(zipPath);
      return bytes;
    } finally {
      removeDirectory(staging);
    }
  }

  /**
   * 批量导出：外层 zip 套若干「单样式包」。
   *
   * 上游 `exportStyles` 是串行逐份 `export(config)` 再打进外层 zip（因为 `export`
   * 的临时路径固定，并发会互相踩）。这里同样串行。
   */
  async exportConfigs(context: Context, configs: ReadStyleConfig[]): Promise<Uint8Array> {
    const staging = this.stagingDirectory(context, 'export-bundle');
    removeDirectory(staging);
    ensureDirectory(staging);
    const usedNames: string[] = [];
    try {
      for (let index = 0; index < configs.length; index++) {
        const bytes = await this.exportConfig(context, configs[index]);
        const entryName = bundleEntryName(configs[index].name, usedNames);
        usedNames.push(entryName);
        writeFileBytes(`${staging}/${entryName}`, bytes);
      }
      const zipPath = `${staging}.zip`;
      if (fileIo.accessSync(zipPath)) { fileIo.unlinkSync(zipPath); }
      await zlib.compressFile(staging, zipPath, {});
      const bytes = readFileBytes(zipPath);
      fileIo.unlinkSync(zipPath);
      return bytes;
    } finally {
      removeDirectory(staging);
    }
  }

  /**
   * 导入一份样式包。
   *
   * 批量包（顶层没有 `config.json`、条目全是 `.zip`）返回每份的名字列表；
   * 单份包返回空数组，调用方用 `importConfig` 的返回值。
   *
   * 对齐上游 `importStylesIfBundle` + `import`。
   */
  async importConfigs(context: Context, bytes: Uint8Array): Promise<ReadStyleConfig[]> {
    const staging = this.stagingDirectory(context, 'import');
    removeDirectory(staging);
    ensureDirectory(staging);
    const zipPath = `${staging}.zip`;
    writeFileBytes(zipPath, bytes);
    const unpacked = `${staging}/unpacked`;
    ensureDirectory(unpacked);
    try {
      await zlib.decompressFile(zipPath, unpacked);
      const topLevel = listTopLevel(unpacked);
      if (topLevel.indexOf(PACKAGE_CONFIG_NAME) >= 0) {
        return [await this.importOne(context, unpacked)];
      }
      const entries: string[] = [];
      for (let index = 0; index < topLevel.length; index++) {
        const name = topLevel[index];
        if (!name.toLowerCase().endsWith(BUNDLE_ENTRY_SUFFIX)) { continue; }
        if (entries.length >= MAX_BUNDLE_ENTRIES) { break; }
        entries.push(name);
      }
      if (entries.length === 0) {
        throw new Error('导入包格式不正确：既不是单样式包也不是批量包');
      }
      entries.sort();
      const imported: ReadStyleConfig[] = [];
      for (let index = 0; index < entries.length; index++) {
        const innerZip = `${unpacked}/${entries[index]}`;
        const innerDir = `${staging}/inner-${index}`;
        removeDirectory(innerDir);
        ensureDirectory(innerDir);
        await zlib.decompressFile(innerZip, innerDir);
        imported.push(await this.importOne(context, innerDir));
        removeDirectory(innerDir);
      }
      return imported;
    } finally {
      if (fileIo.accessSync(zipPath)) { fileIo.unlinkSync(zipPath); }
      removeDirectory(staging);
    }
  }

  /** 读 `config.json` + 资产，落到本地目录，返回解析出的配置。 */
  private async importOne(context: Context, directory: string): Promise<ReadStyleConfig> {
    const configPath = `${directory}/${PACKAGE_CONFIG_NAME}`;
    if (!fileIo.accessSync(configPath)) {
      throw new Error('导入包缺少 config.json');
    }
    const config = parseConfig(fileIo.readTextSync(configPath));
    config.id = newId();
    await this.importBackground(config, directory, 0);
    await this.importBackground(config, directory, 1);
    await this.importBackground(config, directory, 2);
    await this.importFont(config, directory, 'textFont');
    await this.importFont(config, directory, 'titleFont');
    return config;
  }

  /**
   * 背景图导入：`bgType != 2` 时若是颜色则校验可解析；`bgType == 2` 时把包内同名文件
   * 复制到背景目录并改写为绝对路径。
   */
  private async importBackground(config: ReadStyleConfig, directory: string, index: number): Promise<void> {
    const bgType = index === 0 ? config.bgType : (index === 1 ? config.bgTypeNight : config.bgTypeEInk);
    const bgStr = index === 0 ? config.bgStr : (index === 1 ? config.bgStrNight : config.bgStrEInk);
    if (bgType !== 2) {
      if (bgType === 0 && !isParsableColor(bgStr)) {
        throw new Error(`背景色无法解析：${bgStr}`);
      }
      return;
    }
    if (bgStr.length === 0) { return; }
    const source = `${directory}/${baseNameOf(bgStr)}`;
    if (!fileIo.accessSync(source)) {
      // 包内没带这张图：保持原样交回给读取方（可能是共享资产或历史路径）
      return;
    }
    const target = this.relocatedBackgroundPath(source);
    if (index === 0) {
      config.bgStr = target;
    } else if (index === 1) {
      config.bgStrNight = target;
    } else {
      config.bgStrEInk = target;
    }
  }

  /** 字体导入：包内带了同名字体就落到字体目录并改写路径。 */
  private async importFont(config: ReadStyleConfig, directory: string, key: string): Promise<void> {
    const value = key === 'textFont' ? config.textFont : config.titleFont;
    if (value.length === 0) { return; }
    const source = `${directory}/${baseNameOf(value)}`;
    if (!fileIo.accessSync(source)) { return; }
    const fontDirectory = `${directory}/../fonts`;
    ensureDirectory(fontDirectory);
    const target = `${fontDirectory}/${baseNameOf(value)}`;
    if (!fileIo.accessSync(target)) {
      fileIo.copyFileSync(source, target);
    }
    if (key === 'textFont') {
      config.textFont = target;
    } else {
      config.titleFont = target;
    }
  }

  /** 把包内背景图复制到本地背景目录（已存在则复用），返回目标路径。 */
  private relocatedBackgroundPath(source: string): string {
    const name = baseNameOf(source);
    const target = `${source.substring(0, source.lastIndexOf('/'))}/../${BACKGROUND_DIR_NAME}/${name}`;
    const normalized = normalizePath(target);
    ensureDirectory(normalizePath(`${source.substring(0, source.lastIndexOf('/'))}/../${BACKGROUND_DIR_NAME}`));
    if (!fileIo.accessSync(normalized)) {
      fileIo.copyFileSync(source, normalized);
    }
    return normalized;
  }

  /** 背景路径解析（对齐上游 `ReadStyleResolver.backgroundPath`）。 */
  resolveBackgroundPath(context: Context, config: ReadStyleConfig, index: number): string | undefined {
    const bgType = index === 0 ? config.bgType : (index === 1 ? config.bgTypeNight : config.bgTypeEInk);
    const bgStr = index === 0 ? config.bgStr : (index === 1 ? config.bgStrNight : config.bgStrEInk);
    if (bgType !== 2 || bgStr.length === 0) { return undefined; }
    if (bgStr.indexOf('/') < 0) {
      return `${this.backgroundDirectory(context)}/${bgStr}`;
    }
    return bgStr;
  }

  /**
   * 提交一次落盘。
   *
   * 与上游 `ReadStyleSaveQueue` 的 CONFLATED 语义一致：只保留最新一份待保存值，
   * 单次写失败只丢该次快照，不终止后续保存。
   */
  submitSave(context: Context): void {
    this.pendingSave = this.configsSnapshot();
    this.pendingShare = this.shareConfigSnapshot();
    if (this.saving) { return; }
    this.saving = true;
    this.saveQueue = this.saveQueue.then(() => this.drainSave(context)).catch((error: Error) => {
      console.error(`[ReadStyle] 保存排版配置失败：${error.message}`);
      this.saving = false;
    });
  }

  /** 立即落盘并等待完成（`save()` 的同步等待版，供网关的 `save()` 使用）。 */
  async flush(context: Context): Promise<void> {
    this.pendingSave = this.configsSnapshot();
    this.pendingShare = this.shareConfigSnapshot();
    await this.drainSave(context);
  }

  private async drainSave(context: Context): Promise<void> {
    while (this.pendingSave !== undefined) {
      const configs = this.pendingSave;
      const share = this.pendingShare ?? this.shareConfigSnapshot();
      this.pendingSave = undefined;
      this.pendingShare = undefined;
      try {
        writeTextFileAtomic(this.configFilePath(context), serializeConfigs(configs));
        writeTextFileAtomic(this.shareConfigFilePath(context), serializeConfig(share));
      } catch (error) {
        console.error(`[ReadStyle] 写排版配置失败：${String(error)}`);
      }
    }
    this.saving = false;
  }

  /** 读列表；文件缺失或坏掉时用内置预设。 */
  private async readConfigs(context: Context): Promise<ReadStyleConfig[]> {
    const path = this.configFilePath(context);
    if (fileIo.accessSync(path)) {
      try {
        const parsed = parseConfigs(fileIo.readTextSync(path));
        if (parsed.length > 0) { return parsed; }
      } catch (error) {
        console.warn(`[ReadStyle] 读取排版配置文件失败：${String(error)}`);
      }
    }
    return await this.builtinConfigs(context);
  }

  /** 读共享排版；失败回落 `fallback`。 */
  private readShareConfig(context: Context, fallback: ReadStyleConfig): ReadStyleConfig {
    const path = this.shareConfigFilePath(context);
    if (!fileIo.accessSync(path)) { return copyReadStyleConfig(fallback); }
    try {
      return parseConfig(fileIo.readTextSync(path));
    } catch (error) {
      console.warn(`[ReadStyle] 读取共享排版失败：${String(error)}`);
      return copyReadStyleConfig(fallback);
    }
  }

  /**
   * 装载内置预设（`resources/rawfile/readConfig.json`，逐字节复制自上游
   * `assets/defaultData/readConfig.json`）。
   *
   * 不硬编码的理由：上游那 6 份里只有第 0 份带 `textSize`/`lineSpacingExtra`/页边距等
   * 显式值，其余字段走 `Config()` 构造默认；硬编码 6×118 项既容易抄错，也会在
   * 上游默认值变化后静默漂移。
   */
  private async builtinConfigs(context: Context): Promise<ReadStyleConfig[]> {
    try {
      const bytes = context.resourceManager.getRawFileContentSync(BUILTIN_CONFIG_PATH);
      const text = new util.TextDecoder().decodeToString(bytes);
      const parsed = parseConfigs(text);
      if (parsed.length >= READ_STYLE_PRESET_COUNT) { return parsed; }
      console.warn(`[ReadStyle] 内置排版配置只有 ${parsed.length} 条，少于预设数`);
      return parsed;
    } catch (error) {
      console.error(`[ReadStyle] 读取内置排版配置失败：${String(error)}`);
      return [];
    }
  }

  /** 列表条数不足预设数时用内置预设补齐（上游 `resetAllLocked` 的等价动作）。 */
  private ensurePresets(): ReadStyleConfig[] {
    if (this.configList === undefined) {
      this.configList = [];
    }
    const list = this.configList;
    if (list.length >= READ_STYLE_PRESET_COUNT) {
      return list;
    }
    // 同步路径拿不到 rawfile，用模型里的构造默认值补齐：只保证「够数」，
    // 真实预设由 load() 装好。这里发生的概率极低（load 前就写）。
    while (list.length < READ_STYLE_PRESET_COUNT) {
      const preset = defaultReadStyleConfig(newId());
      preset.name = `预设${list.length + 1}`;
      list.push(preset);
    }
    return list;
  }

  private isCustomIndex(index: number, size: number): boolean {
    return index >= READ_STYLE_PRESET_COUNT && index < size;
  }

  private stagingDirectory(context: Context, purpose: string): string {
    const root = `${context.filesDir}/${STAGING_DIR_NAME}`;
    ensureDirectory(root);
    return `${root}/${purpose}-${Date.now()}`;
  }

  /** 把某一份背景图（`bgType == 2`）复制进导出目录并改写成文件名。 */
  private async addBackgroundFile(config: ReadStyleConfig, index: number,
    directory: string, prefix: string): Promise<void> {
    const bgType = index === 0 ? config.bgType : (index === 1 ? config.bgTypeNight : config.bgTypeEInk);
    const bgStr = index === 0 ? config.bgStr : (index === 1 ? config.bgStrNight : config.bgStrEInk);
    if (bgType !== 2 || bgStr.length === 0) { return; }
    if (!fileIo.accessSync(bgStr)) { return; }
    const extension = fileExtension(bgStr, 'jpg');
    const name = `${prefix}.${extension}`;
    fileIo.copyFileSync(bgStr, `${directory}/${name}`);
    if (index === 0) {
      config.bgStr = name;
    } else if (index === 1) {
      config.bgStrNight = name;
    } else {
      config.bgStrEInk = name;
    }
  }

  /** 把字体文件复制进导出目录并改写成文件名。 */
  private async addFontFile(config: ReadStyleConfig, key: string, directory: string): Promise<void> {
    const value = key === 'textFont' ? config.textFont : config.titleFont;
    if (value.length === 0 || !fileIo.accessSync(value)) { return; }
    const name = baseNameOf(value);
    fileIo.copyFileSync(value, `${directory}/${name}`);
    if (key === 'textFont') {
      config.textFont = name;
    } else {
      config.titleFont = name;
    }
  }
}

/** 生成新的列表身份。 */
function newId(): string {
  return util.generateRandomUUID(false);
}

/** 序列化整份列表（排除 `id`，对齐上游 `@Transient`）。 */
function serializeConfigs(configs: ReadStyleConfig[]): string {
  const rows: string[] = [];
  for (let index = 0; index < configs.length; index++) {
    rows.push(serializeConfig(configs[index]));
  }
  return `[${rows.join(',')}]`;
}

/**
 * 序列化单份配置（排除 `id`）。
 *
 * 不用 `JSON.stringify(value, replacer)` 剔字段：ArkTS 里 replacer 返回
 * `undefined` 的语义与 JS 不同，实测会抛类型错误。改为先复制再显式置空，
 * 序列化时用逐字段拼装的对象。
 */
function serializeConfig(config: ReadStyleConfig): string {
  const copy = copyReadStyleConfig(config);
  return JSON.stringify(toJsonRow(copy));
}

/** 把配置转成可序列化的普通对象（不含 `id`，对齐上游 `@Transient`）。 */
function toJsonRow(config: ReadStyleConfig): Record<string, Object> {
  const row: Record<string, Object> = {};
  row['name'] = config.name;
  row['bgStr'] = config.bgStr;
  row['bgStrNight'] = config.bgStrNight;
  row['bgStrEInk'] = config.bgStrEInk;
  row['bgAlpha'] = config.bgAlpha;
  row['bgType'] = config.bgType;
  row['bgTypeNight'] = config.bgTypeNight;
  row['bgTypeEInk'] = config.bgTypeEInk;
  row['darkStatusIcon'] = config.darkStatusIcon;
  row['darkStatusIconNight'] = config.darkStatusIconNight;
  row['darkStatusIconEInk'] = config.darkStatusIconEInk;
  row['textColor'] = config.textColor;
  row['textColorNight'] = config.textColorNight;
  row['textColorEInk'] = config.textColorEInk;
  row['textAccentColor'] = config.textAccentColor;
  row['textAccentColorNight'] = config.textAccentColorNight;
  row['textAccentColorEInk'] = config.textAccentColorEInk;
  row['pageAnim'] = config.pageAnim;
  row['pageAnimEInk'] = config.pageAnimEInk;
  row['pageAnimSpeed'] = config.pageAnimSpeed;
  row['textFont'] = config.textFont;
  row['titleFont'] = config.titleFont;
  row['headerFont'] = config.headerFont;
  row['footerFont'] = config.footerFont;
  row['headerFontSize'] = config.headerFontSize;
  row['footerFontSize'] = config.footerFontSize;
  row['applyHeaderStyle'] = config.applyHeaderStyle;
  row['textBold'] = config.textBold;
  row['textSize'] = config.textSize;
  row['textItalic'] = config.textItalic;
  row['textShadow'] = config.textShadow;
  row['shadowRadius'] = config.shadowRadius;
  row['shadowDx'] = config.shadowDx;
  row['shadowDy'] = config.shadowDy;
  row['shadowColor'] = config.shadowColor;
  row['shadowColorN'] = config.shadowColorN;
  row['letterSpacing'] = config.letterSpacing;
  row['lineSpacingExtra'] = config.lineSpacingExtra;
  row['paragraphSpacing'] = config.paragraphSpacing;
  row['titleMode'] = config.titleMode;
  row['titleSize'] = config.titleSize;
  row['titleSizeRelative'] = config.titleSizeRelative;
  row['titleSizeRelativeExplicit'] = config.titleSizeRelativeExplicit;
  row['titleTopSpacing'] = config.titleTopSpacing;
  row['titleBottomSpacing'] = config.titleBottomSpacing;
  row['titleColor'] = config.titleColor;
  row['titleColorNight'] = config.titleColorNight;
  row['titleBold'] = config.titleBold;
  row['titleLineSpacingExtra'] = config.titleLineSpacingExtra;
  row['titleLineSpacingSub'] = config.titleLineSpacingSub;
  row['titleSegType'] = config.titleSegType;
  row['titleSegScaling'] = config.titleSegScaling;
  row['titleSegDistance'] = config.titleSegDistance;
  row['titleSegFlag'] = config.titleSegFlag;
  row['paragraphIndent'] = config.paragraphIndent;
  row['underline'] = config.underline;
  row['underlinePadding'] = config.underlinePadding;
  row['underlineHeight'] = config.underlineHeight;
  row['underlineExtend'] = config.underlineExtend;
  row['underlineColor'] = config.underlineColor;
  row['underlineColorNight'] = config.underlineColorNight;
  row['dottedLine'] = config.dottedLine;
  row['dottedBase'] = config.dottedBase;
  row['dottedRatio'] = config.dottedRatio;
  row['paddingBottom'] = config.paddingBottom;
  row['paddingLeft'] = config.paddingLeft;
  row['paddingRight'] = config.paddingRight;
  row['paddingTop'] = config.paddingTop;
  row['headerPaddingBottom'] = config.headerPaddingBottom;
  row['headerPaddingLeft'] = config.headerPaddingLeft;
  row['headerPaddingRight'] = config.headerPaddingRight;
  row['headerPaddingTop'] = config.headerPaddingTop;
  row['footerPaddingBottom'] = config.footerPaddingBottom;
  row['footerPaddingLeft'] = config.footerPaddingLeft;
  row['footerPaddingRight'] = config.footerPaddingRight;
  row['footerPaddingTop'] = config.footerPaddingTop;
  row['showHeaderLine'] = config.showHeaderLine;
  row['showFooterLine'] = config.showFooterLine;
  row['tipHeaderLeft'] = config.tipHeaderLeft;
  row['tipHeaderMiddle'] = config.tipHeaderMiddle;
  row['tipHeaderRight'] = config.tipHeaderRight;
  row['tipFooterLeft'] = config.tipFooterLeft;
  row['tipFooterMiddle'] = config.tipFooterMiddle;
  row['tipFooterRight'] = config.tipFooterRight;
  row['customTipHeaderLeft'] = config.customTipHeaderLeft;
  row['customTipHeaderMiddle'] = config.customTipHeaderMiddle;
  row['customTipHeaderRight'] = config.customTipHeaderRight;
  row['customTipFooterLeft'] = config.customTipFooterLeft;
  row['customTipFooterMiddle'] = config.customTipFooterMiddle;
  row['customTipFooterRight'] = config.customTipFooterRight;
  row['tipHeaderColor'] = config.tipHeaderColor;
  row['tipHeaderColorNight'] = config.tipHeaderColorNight;
  row['tipFooterColor'] = config.tipFooterColor;
  row['tipFooterColorNight'] = config.tipFooterColorNight;
  row['tipDividerColor'] = config.tipDividerColor;
  row['headerMode'] = config.headerMode;
  row['footerMode'] = config.footerMode;
  return row;
}

/** 解析整份列表。 */
function parseConfigs(raw: string): ReadStyleConfig[] {
  const trimmed = raw.trim();
  if (trimmed.length === 0) { return []; }
  let rows: Object[];
  try {
    const value = JSON.parse(trimmed) as Object[];
    if (!Array.isArray(value)) { return []; }
    rows = value;
  } catch (_) {
    return [];
  }
  const out: ReadStyleConfig[] = [];
  for (let index = 0; index < rows.length; index++) {
    const row = rows[index];
    if (row === null || row === undefined) { continue; }
    out.push(mergeConfig(row as Record<string, Object>));
  }
  return out;
}

/** 解析单份配置。 */
function parseConfig(raw: string): ReadStyleConfig {
  const list = parseConfigs(`[${raw}]`);
  if (list.length === 0) {
    throw new Error('config.json 无法解析');
  }
  return list[0];
}

/**
 * 把 JSON 对象合并到构造默认值上。
 *
 * 上游走 Gson，缺字段自动取 `Config()` 构造默认值；本地逐字段读，
 * 缺字段同样回落默认值，语义一致。
 */
function mergeConfig(row: Record<string, Object>): ReadStyleConfig {
  const base = defaultReadStyleConfig(newId());
  const readString = (key: string, fallback: string): string => {
    const value = row[key];
    return typeof value === 'string' ? value : fallback;
  };
  const readNumber = (key: string, fallback: number): number => {
    const value = row[key];
    return typeof value === 'number' && Number.isFinite(value) ? value : fallback;
  };
  const readBoolean = (key: string, fallback: boolean): boolean => {
    const value = row[key];
    return typeof value === 'boolean' ? value : fallback;
  };
  return {
    id: base.id,
    name: readString('name', base.name),
    bgStr: readString('bgStr', base.bgStr),
    bgStrNight: readString('bgStrNight', base.bgStrNight),
    bgStrEInk: readString('bgStrEInk', base.bgStrEInk),
    bgAlpha: readNumber('bgAlpha', base.bgAlpha),
    bgType: readNumber('bgType', base.bgType),
    bgTypeNight: readNumber('bgTypeNight', base.bgTypeNight),
    bgTypeEInk: readNumber('bgTypeEInk', base.bgTypeEInk),
    darkStatusIcon: readBoolean('darkStatusIcon', base.darkStatusIcon),
    darkStatusIconNight: readBoolean('darkStatusIconNight', base.darkStatusIconNight),
    darkStatusIconEInk: readBoolean('darkStatusIconEInk', base.darkStatusIconEInk),
    textColor: readString('textColor', base.textColor),
    textColorNight: readString('textColorNight', base.textColorNight),
    textColorEInk: readString('textColorEInk', base.textColorEInk),
    textAccentColor: readString('textAccentColor', base.textAccentColor),
    textAccentColorNight: readString('textAccentColorNight', base.textAccentColorNight),
    textAccentColorEInk: readString('textAccentColorEInk', base.textAccentColorEInk),
    pageAnim: readNumber('pageAnim', base.pageAnim),
    pageAnimEInk: readNumber('pageAnimEInk', base.pageAnimEInk),
    pageAnimSpeed: readNumber('pageAnimSpeed', base.pageAnimSpeed),
    textFont: readString('textFont', base.textFont),
    titleFont: readString('titleFont', base.titleFont),
    headerFont: readString('headerFont', base.headerFont),
    footerFont: readString('footerFont', base.footerFont),
    headerFontSize: readNumber('headerFontSize', base.headerFontSize),
    footerFontSize: readNumber('footerFontSize', base.footerFontSize),
    applyHeaderStyle: readBoolean('applyHeaderStyle', base.applyHeaderStyle),
    textBold: readNumber('textBold', base.textBold),
    textSize: readNumber('textSize', base.textSize),
    textItalic: readBoolean('textItalic', base.textItalic),
    textShadow: readBoolean('textShadow', base.textShadow),
    shadowRadius: readNumber('shadowRadius', base.shadowRadius),
    shadowDx: readNumber('shadowDx', base.shadowDx),
    shadowDy: readNumber('shadowDy', base.shadowDy),
    shadowColor: readString('shadowColor', base.shadowColor),
    shadowColorN: readString('shadowColorN', base.shadowColorN),
    letterSpacing: readNumber('letterSpacing', base.letterSpacing),
    lineSpacingExtra: readNumber('lineSpacingExtra', base.lineSpacingExtra),
    paragraphSpacing: readNumber('paragraphSpacing', base.paragraphSpacing),
    titleMode: readNumber('titleMode', base.titleMode),
    titleSize: readNumber('titleSize', base.titleSize),
    titleSizeRelative: readBoolean('titleSizeRelative', base.titleSizeRelative),
    titleSizeRelativeExplicit: readBoolean('titleSizeRelativeExplicit', base.titleSizeRelativeExplicit),
    titleTopSpacing: readNumber('titleTopSpacing', base.titleTopSpacing),
    titleBottomSpacing: readNumber('titleBottomSpacing', base.titleBottomSpacing),
    titleColor: readString('titleColor', base.titleColor),
    titleColorNight: readString('titleColorNight', base.titleColorNight),
    titleBold: readNumber('titleBold', base.titleBold),
    titleLineSpacingExtra: readNumber('titleLineSpacingExtra', base.titleLineSpacingExtra),
    titleLineSpacingSub: readNumber('titleLineSpacingSub', base.titleLineSpacingSub),
    titleSegType: readNumber('titleSegType', base.titleSegType),
    titleSegScaling: readNumber('titleSegScaling', base.titleSegScaling),
    titleSegDistance: readNumber('titleSegDistance', base.titleSegDistance),
    titleSegFlag: readString('titleSegFlag', base.titleSegFlag),
    paragraphIndent: readString('paragraphIndent', base.paragraphIndent),
    underline: readBoolean('underline', base.underline),
    underlinePadding: readNumber('underlinePadding', base.underlinePadding),
    underlineHeight: readNumber('underlineHeight', base.underlineHeight),
    underlineExtend: readBoolean('underlineExtend', base.underlineExtend),
    underlineColor: readString('underlineColor', base.underlineColor),
    underlineColorNight: readString('underlineColorNight', base.underlineColorNight),
    dottedLine: readBoolean('dottedLine', base.dottedLine),
    dottedBase: readNumber('dottedBase', base.dottedBase),
    dottedRatio: readNumber('dottedRatio', base.dottedRatio),
    paddingBottom: readNumber('paddingBottom', base.paddingBottom),
    paddingLeft: readNumber('paddingLeft', base.paddingLeft),
    paddingRight: readNumber('paddingRight', base.paddingRight),
    paddingTop: readNumber('paddingTop', base.paddingTop),
    headerPaddingBottom: readNumber('headerPaddingBottom', base.headerPaddingBottom),
    headerPaddingLeft: readNumber('headerPaddingLeft', base.headerPaddingLeft),
    headerPaddingRight: readNumber('headerPaddingRight', base.headerPaddingRight),
    headerPaddingTop: readNumber('headerPaddingTop', base.headerPaddingTop),
    footerPaddingBottom: readNumber('footerPaddingBottom', base.footerPaddingBottom),
    footerPaddingLeft: readNumber('footerPaddingLeft', base.footerPaddingLeft),
    footerPaddingRight: readNumber('footerPaddingRight', base.footerPaddingRight),
    footerPaddingTop: readNumber('footerPaddingTop', base.footerPaddingTop),
    showHeaderLine: readBoolean('showHeaderLine', base.showHeaderLine),
    showFooterLine: readBoolean('showFooterLine', base.showFooterLine),
    tipHeaderLeft: readNumber('tipHeaderLeft', base.tipHeaderLeft),
    tipHeaderMiddle: readNumber('tipHeaderMiddle', base.tipHeaderMiddle),
    tipHeaderRight: readNumber('tipHeaderRight', base.tipHeaderRight),
    tipFooterLeft: readNumber('tipFooterLeft', base.tipFooterLeft),
    tipFooterMiddle: readNumber('tipFooterMiddle', base.tipFooterMiddle),
    tipFooterRight: readNumber('tipFooterRight', base.tipFooterRight),
    customTipHeaderLeft: readString('customTipHeaderLeft', base.customTipHeaderLeft),
    customTipHeaderMiddle: readString('customTipHeaderMiddle', base.customTipHeaderMiddle),
    customTipHeaderRight: readString('customTipHeaderRight', base.customTipHeaderRight),
    customTipFooterLeft: readString('customTipFooterLeft', base.customTipFooterLeft),
    customTipFooterMiddle: readString('customTipFooterMiddle', base.customTipFooterMiddle),
    customTipFooterRight: readString('customTipFooterRight', base.customTipFooterRight),
    tipHeaderColor: readString('tipHeaderColor', base.tipHeaderColor),
    tipHeaderColorNight: readString('tipHeaderColorNight', base.tipHeaderColorNight),
    tipFooterColor: readString('tipFooterColor', base.tipFooterColor),
    tipFooterColorNight: readString('tipFooterColorNight', base.tipFooterColorNight),
    tipDividerColor: readString('tipDividerColor', base.tipDividerColor),
    headerMode: readNumber('headerMode', base.headerMode),
    footerMode: readNumber('footerMode', base.footerMode)
  };
}

/** 背景色字符串是否可解析（`#RGB` / `#RRGGBB` / `#AARRGGBB`）。 */
function isParsableColor(value: string): boolean {
  const text = value.trim();
  if (text.length < 4) { return false; }
  if (text.charAt(0) !== '#') { return false; }
  const body = text.substring(1);
  if (body.length !== 3 && body.length !== 6 && body.length !== 8) { return false; }
  return /^[0-9a-fA-F]+$/.test(body);
}

/** 取路径最后一段。 */
function baseNameOf(path: string): string {
  const index = path.lastIndexOf('/');
  return index < 0 ? path : path.substring(index + 1);
}

/** 去掉扩展名。 */
function stripExtension(name: string): string {
  const dot = name.lastIndexOf('.');
  if (dot <= 0) { return name; }
  return name.substring(0, dot);
}

/** 取扩展名（不带点，小写）；没有时用 fallback。 */
function fileExtension(path: string, fallback: string): string {
  const dot = path.lastIndexOf('.');
  if (dot < 0 || dot < path.lastIndexOf('/')) { return fallback; }
  const suffix = path.substring(dot + 1).toLowerCase();
  if (suffix.length === 0 || suffix.length > 6) { return fallback; }
  return suffix;
}

/** 批量包条目名：清洗非法字符、去首尾点、空则 `style`、重名追加序号。 */
function bundleEntryName(name: string, used: string[]): string {
  let base = name.trim().replace(/[\\/:*?"<>|]/g, '_');
  base = base.replace(/^\.+|\.+$/g, '');
  if (base.length === 0) { base = 'style'; }
  let candidate = `${base}${BUNDLE_ENTRY_SUFFIX}`;
  let suffix = 2;
  while (used.indexOf(candidate) >= 0) {
    candidate = `${base}-${suffix}${BUNDLE_ENTRY_SUFFIX}`;
    suffix += 1;
  }
  return candidate;
}

/** 归一化路径里的 `..` 段。 */
function normalizePath(path: string): string {
  const parts = path.split('/');
  const stack: string[] = [];
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part === '.' || part.length === 0 && index > 0) { continue; }
    if (part === '..') {
      if (stack.length > 0) { stack.pop(); }
      continue;
    }
    stack.push(part);
  }
  return stack.join('/');
}

/** 数组去重追加。 */
function pushUnique(target: string[], value: string): void {
  if (target.indexOf(value) < 0) { target.push(value); }
}

/** 确保目录存在。 */
function ensureDirectory(path: string): void {
  if (!fileIo.accessSync(path)) {
    fileIo.mkdirSync(path, true);
  }
}

/** 递归删除目录（不存在时静默）。 */
function removeDirectory(path: string): void {
  if (!fileIo.accessSync(path)) { return; }
  const stat = fileIo.statSync(path);
  if (!stat.isDirectory()) {
    fileIo.unlinkSync(path);
    return;
  }
  const names = fileIo.listFileSync(path);
  for (let index = 0; index < names.length; index++) {
    removeDirectory(`${path}/${names[index]}`);
  }
  fileIo.rmdirSync(path);
}

/** 列目录顶层条目名。 */
function listTopLevel(directory: string): string[] {
  if (!fileIo.accessSync(directory)) { return []; }
  return fileIo.listFileSync(directory);
}

/** 写文本文件（覆盖）。 */
function writeTextFile(path: string, content: string): void {
  const file = fileIo.openSync(path,
    fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
  try {
    fileIo.writeSync(file.fd, content);
  } finally {
    fileIo.closeSync(file);
  }
}

/**
 * 原子写文本：先写 `*.tmp` 再 `rename` 覆盖。
 *
 * 直接 `TRUNC` 覆盖会在写到一半被杀进程时留下半个文件；两份配置（列表 + 共享排版）
 * 必须彼此自洽，所以照上游 `FileUtils.writeTextAtomic` 的做法。
 */
function writeTextFileAtomic(path: string, content: string): void {
  const temporary = `${path}.tmp`;
  writeTextFile(temporary, content);
  if (fileIo.accessSync(path)) {
    fileIo.unlinkSync(path);
  }
  fileIo.renameSync(temporary, path);
}

/** 写二进制文件（覆盖）。 */
function writeFileBytes(path: string, bytes: Uint8Array): void {
  const file = fileIo.openSync(path,
    fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
  try {
    fileIo.writeSync(file.fd, bytes.buffer.slice(bytes.byteOffset,
      bytes.byteOffset + bytes.byteLength) as ArrayBuffer);
  } finally {
    fileIo.closeSync(file);
  }
}

/** 读整个文件的字节。 */
function readFileBytes(path: string): Uint8Array {
  const size = fileIo.statSync(path).size;
  const buffer = new ArrayBuffer(size);
  const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
  try {
    fileIo.readSync(file.fd, buffer);
  } finally {
    fileIo.closeSync(file);
  }
  return new Uint8Array(buffer);
}
