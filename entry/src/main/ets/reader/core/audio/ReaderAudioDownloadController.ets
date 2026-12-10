/**
 * 音频下载（面板/行刷新/开始/取消/删除）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { AudioDownloadRow } from '../../../components/ReaderAudioDownloadSheet';
import { AudioDownloadService } from '../../../readaloud/AudioDownloadService';
import { Book } from '../../../model/Book';
import { ReadAloudAudioProgress } from '../../../data/repository/ReadAloudAudioRepository';
import { Strings } from '../../../lib/Strings';
import { appContainer } from '../../../di/AppContainer';

/** ReaderAudioDownloadController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderAudioDownloadHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getAudioDownloadProgress(): ReadAloudAudioProgress;
  setAudioDownloadProgress(next: ReadAloudAudioProgress): void;
  getAudioDownloadRows(): AudioDownloadRow[];
  setAudioDownloadRows(next: AudioDownloadRow[]): void;
  getAudioDownloadVisible(): boolean;
  setAudioDownloadVisible(next: boolean): void;
  getBook(): Book;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  aiToast(message: string): void;
}

/** 音频下载（面板/行刷新/开始/取消/删除） 逻辑。构造时接管宿主引用。 */
export class ReaderAudioDownloadController {
  private host: ReaderAudioDownloadHost;

  constructor(host: ReaderAudioDownloadHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get audioDownloadProgress(): ReadAloudAudioProgress {
    return this.host.getAudioDownloadProgress();
  }

  set audioDownloadProgress(next: ReadAloudAudioProgress) {
    this.host.setAudioDownloadProgress(next);
  }

  get audioDownloadRows(): AudioDownloadRow[] {
    return this.host.getAudioDownloadRows();
  }

  set audioDownloadRows(next: AudioDownloadRow[]) {
    this.host.setAudioDownloadRows(next);
  }

  get audioDownloadVisible(): boolean {
    return this.host.getAudioDownloadVisible();
  }

  set audioDownloadVisible(next: boolean) {
    this.host.setAudioDownloadVisible(next);
  }

  get book(): Book {
    return this.host.getBook();
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  aiToast(message: string): void {
    this.host.aiToast(message);
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 打开听书下载面板（上游 `ReadBookIntent.ShowSheet(ReadBookSheet.AudioDownload)`）。
   * 先把仓储里已有的下载记录读成面板行，再订阅进度——面板是唯一显示进度的地方，
   * 关掉就退订，避免阅读页长期挂一个监听。
   */
  openAudioDownload(): void {
    this.audioDownloadVisible = true;
    this.audioDownloadProgress = appContainer().readAloudAudio.progress();
    appContainer().readAloudAudio.observeProgress((progress: ReadAloudAudioProgress): void => {
      this.audioDownloadProgress = progress;
      // 章一下载完列表就多一行，跟着刷新一次；整批停下时再刷一次，
      // 让最后那一章的句数落到界面上（只判章数会漏掉「同章句数变了」）。
      if (progress.chapterDone !== this.audioDownloadRows.length || !progress.running) {
        this.refreshAudioDownloadRows();
      }
    });
    this.refreshAudioDownloadRows();
  }

  /** 关面板：退订进度，对齐上游 `onDismissRequest`。 */
  closeAudioDownload(): void {
    appContainer().readAloudAudio.observeProgress(null);
    this.audioDownloadVisible = false;
  }

  /** 本书的下载区路径（本地用 `contentPath`，与朗读侧取书标识的口径一致）。 */
  audioDownloadBookUrl(): string {
    return this.book.contentPath ?? '';
  }

  /** 把仓储记录读成面板行（当前章那一行由面板自己按 chapterIndex 找）。 */
  refreshAudioDownloadRows(): void {
    const context = this.getUIContext().getHostContext();
    const bookUrl = this.audioDownloadBookUrl();
    if (context === undefined || bookUrl.length === 0) {
      this.audioDownloadRows = [];
      return;
    }
    appContainer().readAloudAudio.list(context, bookUrl).then((rows): void => {
      const mapped: AudioDownloadRow[] = rows.map((row): AudioDownloadRow => {
        return {
          chapterIndex: row.chapterIndex,
          title: row.title,
          sentenceCount: appContainer().readAloudAudio.sentenceCountOf(row.files)
        };
      });
      this.audioDownloadRows = mapped;
    }).catch((error: Error): void => {
      console.warn(`[AudioDownload] 读下载记录失败：${error.message}`);
      this.audioDownloadRows = [];
    });
  }

  /** 「开始下载」：交给下载服务跑 `start`..`end` 章（0-based 闭区间）。 */
  startAudioDownload(start: number, end: number): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.aiToast('无法访问下载存储');
      return;
    }
    AudioDownloadService.start(context, this.book, start, end,
      (message: string): void => { this.aiToast(message); })
      .then((): void => { this.refreshAudioDownloadRows(); })
      .catch((error: Error): void => {
        this.aiToast(`听书下载失败：${error.message}`);
      });
  }

  /** 「取消下载」：已合成的那句自然结束，之后的句子不再发起。 */
  cancelAudioDownload(): void {
    AudioDownloadService.cancel();
    this.aiToast(Strings.get('read_aloud_audio_download_cancel_hint'));
  }

  /** 删一章的下载音频，对齐上游 `ReadAloudAudioStore.delete` + toast。 */
  deleteAudioDownloadChapter(chapterIndex: number): void {
    const context = this.getUIContext().getHostContext();
    const bookUrl = this.audioDownloadBookUrl();
    if (context === undefined || bookUrl.length === 0) {
      return;
    }
    appContainer().readAloudAudio.delete(context, bookUrl, chapterIndex).then((deleted: number): void => {
      this.aiToast(`已删除 ${deleted} 句音频`);
      this.refreshAudioDownloadRows();
    }).catch((error: Error): void => {
      this.aiToast(`删除失败：${error.message}`);
    });
  }
}
