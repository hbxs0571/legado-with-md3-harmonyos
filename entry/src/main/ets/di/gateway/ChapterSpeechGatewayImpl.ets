/**
 * `ChapterSpeechGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/domain/gateway/ChapterSpeechGateway.kt`。
 *
 * 六个方法与本地 `data/ChapterSpeechRepository.ets` 逐个同名，唯一的形状差异是
 * **Context**：本地仓储方法首参是 `Context`，接口照上游不带，这里统一传 `appContext()`。
 *
 * 另外一处返回口径：上游 `getAnalysis` 返回 `ChapterSpeechAnalysisEntity?`，
 * 本地仓储把 DAO 的 `undefined` 换成了 `null`（见 `ChapterSpeechRepository.ets:42`
 * 的注释，既有调用方按 `null` 判空）。接口声明的是 `| undefined`，这里把 `null` 归一成
 * `undefined`，两种判空在调用方等价。
 */
import { ChapterSpeechAnalysis, ChapterSpeechSegment } from '../../model/readaloud/ReadAloudSpeechModels';
import { ChapterSpeechGateway } from '../../domain/gateway/ChapterSpeechGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class ChapterSpeechGatewayImpl implements ChapterSpeechGateway {
  async getAnalysis(bookUrl: string, chapterIndex: number, contentHash: string,
    resolverVersion: string): Promise<ChapterSpeechAnalysis | undefined> {
    const analysis: ChapterSpeechAnalysis | null = await appContainer().chapterSpeech.getAnalysis(
      appContext(), bookUrl, chapterIndex, contentHash, resolverVersion);
    return analysis === null ? undefined : analysis;
  }

  async upsertAnalysis(analysis: ChapterSpeechAnalysis): Promise<void> {
    await appContainer().chapterSpeech.upsertAnalysis(appContext(), analysis);
  }

  async saveAnalysis(analysis: ChapterSpeechAnalysis,
    segments: ChapterSpeechSegment[]): Promise<void> {
    await appContainer().chapterSpeech.saveAnalysis(appContext(), analysis, segments);
  }

  async getSegments(analysisId: string): Promise<ChapterSpeechSegment[]> {
    return await appContainer().chapterSpeech.getSegments(appContext(), analysisId);
  }

  async replaceSegments(analysisId: string,
    segments: ChapterSpeechSegment[]): Promise<void> {
    await appContainer().chapterSpeech.replaceSegments(appContext(), analysisId, segments);
  }

  async deleteChapter(bookUrl: string, chapterIndex: number): Promise<void> {
    await appContainer().chapterSpeech.deleteChapter(appContext(), bookUrl, chapterIndex);
  }
}
