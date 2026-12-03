/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ReadStyleGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ReadStyleState } from '../model/settings/ReadStyleState';

import { ReadStyleMutation } from './ReadStyleMutation';

export interface ReadStyleGateway {
  readonly currentState: ReadStyleState;
  readonly state: Promise<ReadStyleState>;
  refresh(): void;
  save(): void;
  /**
   * 日夜 / 墨水屏模式切换后调用。
   * 排版值本身没变，但**解析后的生效值**变了（`curTextColor()`/`curUnderlineColor()`/
   * `curTextShadowColor()` 等都按当前模式取值），订阅方必须重新派生快照。
   */
  notifyModeChanged(): void;
  updateCurrentStyle(mutation: ReadStyleMutation): void;
  /**
   * 排版时发现当前字体文件已不存在——清空字体设置并落盘，下次排版回落到系统字体。
   */
  clearMissingTextFont(): void;
  applyPreset(index: number): boolean;
  addStyle(): number;
  deleteCurrentStyle(): boolean;
  /**
   * 在自建样式区（内置预设那几份之外）内重排；返回是否真的移动了。
   */
  moveStyle(from: number, to: number): boolean;
  /**
   * 批量删除自建样式（下标按删除前算）；返回是否真的删了。
   */
  deleteStylesAt(indices: number[]): boolean;
  /**
   * 把选中样式整块搬到边缘：置顶 = 紧跟预设之后，置底 = 列表末尾；块内保持原相对次序。
   */
  moveStylesToEdge(indices: number[], toTop: boolean): boolean;
  /**
   * 以下六个导入导出方法与上游签名不同：上游是同步返回 `ByteArray`，本地返回 `Promise`。
   *
   * 成因：包里是 zip，而 HarmonyOS 的 `@ohos.zlib` 只提供异步的 `compressFile` /
   * `decompressFile`，**没有同步的 deflate/inflate**（`@ohos.zlib.d.ts` 里只有
   * `inflateSync`/`inflateSyncPoint`，那是流式 API 的同步点，不是整块解压）。
   * 上游 `ReadStyleRepository` 能同步返回，是因为 JVM 侧 `ZipOutputStream` 是同步的。
   * 这是平台能力差异，不是简化：产物格式、条目名、判定规则都照上游。
   */
  importCurrentStyle(bytes: Uint8Array): Promise<void>;
  importOrReplaceStyle(bytes: Uint8Array): Promise<string>;
  /**
   * 导入为**新增**样式：全部追加到列表末尾，绝不碰任何已有主题（也不改当前选中）。
   * @return 单份导入时返回新样式的下标（调用方据此"立刻应用"）；
   * 批量包返回 null —— 批量必须保持静默，不切换正在使用的主题。
   */
  importStylesAsNew(bytes: Uint8Array): Promise<number | undefined>;
  exportCurrentStyle(): Promise<Uint8Array>;
  /**
   * 批量导出：外层 zip 套若干「单样式包」。按各样式本来的样子导
   * （不混入共享排版的字体项——那套合并语义只属于单份 exportCurrentStyle）。
   */
  exportStyles(indices: number[]): Promise<Uint8Array>;
  /**
   * 单份导出指定下标的那份样式（产物 = 批量包里对应那一个小包，格式完全一致）。
   * 下标无效返回 null。用于"只选中 1 个时直接分享单份"。
   */
  exportStyleAt(index: number): Promise<Uint8Array | undefined>;
  saveBackgroundImage(inputStream: Uint8Array, displayName: string | undefined): Promise<string>;
  setCurrentBackgroundImage(path: string): void;
  setCurrentBackgroundImageForMode(path: string, isNight: boolean): void;
  exportConfigsJson(): string;
  exportShareConfigJson(): string;
  /**
   * 备份要把所有排版引用到的背景图一起带走。
   */
  allBackgroundImagePaths(): string[];
  /**
   * 清掉没有任何排版引用的背景图，以及导入导出留下的缓存。
   */
  clearUnusedBackgrounds(): void;
}
