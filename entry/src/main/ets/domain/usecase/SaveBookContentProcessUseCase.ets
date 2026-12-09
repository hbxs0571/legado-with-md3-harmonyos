/**
 * 保存「正文处理」记录（上游 `domain/usecase/SaveBookContentProcessUseCase.kt`，71 行）。
 *
 * 上游全文：
 * ```
 * class SaveBookContentProcessUseCase(
 *     private val bookContentProcessGateway: BookContentProcessGateway,
 * ) {
 *     suspend fun saveReplacement(
 *         bookUrl: String, chapterIndex: Int, chapterPosition: Int,
 *         selectedText: String, contextBefore: String, contextAfter: String,
 *         replacementText: String,
 *         kind: String = BookContentProcess.KIND_AI_CLEAN,
 *         source: String = BookContentProcess.SOURCE_AI,
 *         aiArtifactId: String? = null, sourceContentHash: String? = null,
 *     ): Result<BookContentProcess> = withContext(Dispatchers.IO) {
 *         runCatching {
 *             val normalizedSelectedText = BookContentProcessEngine.normalizeProcessText(selectedText)
 *             require(normalizedSelectedText.isNotBlank()) { "Selected text is empty" }
 *             val normalizedReplacement = BookContentProcessEngine.normalizeProcessText(replacementText)
 *             require(normalizedSelectedText != normalizedReplacement) { "Replacement did not change text" }
 *
 *             val anchor = TextProcessAnchor(
 *                 chapterIndex = chapterIndex, chapterPosition = chapterPosition,
 *                 selectedText = normalizedSelectedText,
 *                 contextBefore = contextBefore, contextAfter = contextAfter,
 *                 normalizedTextHash = MD5Utils.md5Encode(normalizedSelectedText),
 *             )
 *             val action = if (normalizedReplacement.isEmpty()) {
 *                 TextProcessAction.delete()
 *             } else {
 *                 TextProcessAction.replace(normalizedReplacement)
 *             }
 *             val now = System.currentTimeMillis()
 *             val process = BookContentProcess(
 *                 id = Uuid.random().toString(), bookUrl = bookUrl, chapterIndex = chapterIndex,
 *                 kind = kind, stage = BookContentProcess.STAGE_CONTENT,
 *                 target = BookContentProcess.TARGET_SELECTION,
 *                 anchorJson = GSON.toJson(anchor), actionJson = GSON.toJson(action),
 *                 source = source, aiArtifactId = aiArtifactId, sourceContentHash = sourceContentHash,
 *                 sortOrder = bookContentProcessGateway.nextOrder(bookUrl),
 *                 createdAt = now, updatedAt = now,
 *             )
 *             bookContentProcessGateway.upsert(process)
 *             process
 *         }
 *     }
 * }
 * ```
 *
 * 关键语义：
 * - 两道 `require`：**归一化后**（去行首行尾空白、合并换行）选中文字不能为空，
 *   且替换后必须真的变了 —— 不变就不落记录，否则表里会堆满「改了等于没改」的条目。
 * - **`normalizedReplacement` 为空串 = 删除**（`TextProcessAction.delete()`），
 *   非空才是 `replace`。AI 清洗把整段删掉是合法结果，不能当成「没改」。
 * - `sortOrder` 取 `nextOrder(bookUrl)`（按书递增），保证同章多条记录的处理顺序稳定。
 */
import { BookContentProcessGateway } from '../gateway/BookContentProcessGateway';
import {
  BookContentProcess, CONTENT_PROCESS_KIND_AI_CLEAN, CONTENT_PROCESS_SOURCE_AI,
  CONTENT_PROCESS_STAGE_CONTENT, CONTENT_PROCESS_STATUS_ACTIVE, CONTENT_PROCESS_TARGET_SELECTION
} from '../../model/BookContentProcess';
import { BookContentProcessEngine } from '../../data/model/BookContentProcessEngine';
import { TextProcessAction, TextProcessAnchor, TEXT_PROCESS_TYPE_DELETE,
  TEXT_PROCESS_TYPE_REPLACE } from '../model/BookContentProcessModels';
import util from '@ohos.util';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import { AppLog } from '../../lib/AppLog';

/** 保存结果（上游 `Result<BookContentProcess>`）。失败时 `process` 为 `undefined`、`error` 带原因。 */
export interface SaveBookContentProcessResult {
  process?: BookContentProcess;
  error?: string;
}

export class SaveBookContentProcessUseCase {

  private readonly gateway: BookContentProcessGateway;

  constructor(bookContentProcessGateway: BookContentProcessGateway) {
    this.gateway = bookContentProcessGateway;
  }

  /**
   * 保存一条「把选中文字替换/删除成别的」的处理记录。
   *
   * @param chapterPosition 选中文字在该章正文里的起始偏移
   * @param replacementText 归一化后为空串表示删除该段
   */
  async saveReplacement(bookUrl: string, chapterIndex: number, chapterPosition: number,
    selectedText: string, contextBefore: string, contextAfter: string, replacementText: string,
    kind: string = CONTENT_PROCESS_KIND_AI_CLEAN,
    source: string = CONTENT_PROCESS_SOURCE_AI,
    aiArtifactId: string | undefined = undefined,
    sourceContentHash: string | undefined = undefined): Promise<SaveBookContentProcessResult> {
    try {
      const normalizedSelectedText: string =
        BookContentProcessEngine.normalizeProcessText(selectedText);
      if (normalizedSelectedText.trim().length === 0) {
        return { error: 'Selected text is empty' };
      }
      const normalizedReplacement: string =
        BookContentProcessEngine.normalizeProcessText(replacementText);
      if (normalizedSelectedText === normalizedReplacement) {
        return { error: 'Replacement did not change text' };
      }

      const anchor: TextProcessAnchor = {
        chapterIndex: chapterIndex,
        chapterPosition: chapterPosition,
        selectedText: normalizedSelectedText,
        contextBefore: contextBefore,
        contextAfter: contextAfter,
        normalizedTextHash: md5Hex32(normalizedSelectedText)
      };
      // 空串 → delete，非空 → replace（上游同口径：AI 把整段删干净是合法结果）。
      const action: TextProcessAction = normalizedReplacement.length === 0
        ? { type: TEXT_PROCESS_TYPE_DELETE, replacement: null, text: null }
        : { type: TEXT_PROCESS_TYPE_REPLACE, replacement: normalizedReplacement, text: null };

      const now: number = Date.now();
      const process: BookContentProcess = {
        id: util.generateRandomUUID(false),
        bookUrl: bookUrl,
        chapterIndex: chapterIndex,
        kind: kind,
        stage: CONTENT_PROCESS_STAGE_CONTENT,
        target: CONTENT_PROCESS_TARGET_SELECTION,
        anchorJson: JSON.stringify(anchor),
        actionJson: JSON.stringify(action),
        styleJson: null,
        source: source,
        aiArtifactId: aiArtifactId ?? null,
        sourceContentHash: sourceContentHash ?? null,
        sortOrder: await this.gateway.nextOrder(bookUrl),
        createdAt: now,
        updatedAt: now,
        enabled: true,
        status: CONTENT_PROCESS_STATUS_ACTIVE,
        schemaVersion: 1
      };
      await this.gateway.upsert(process);
      return { process: process };
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      AppLog.put(`保存正文处理记录失败：${message}`);
      return { error: message };
    }
  }
}
