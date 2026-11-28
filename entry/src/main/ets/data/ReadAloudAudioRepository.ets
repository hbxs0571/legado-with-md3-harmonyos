/**
 * 听书音频下载区的数据层，逐条对齐上游
 * `help/readaloud/playback/ReadAloudAudioStore.kt`（157 行）与
 * `data/entities/ReadAloudAudioDownload.kt` 的 Room 实体。
 *
 * 音频文件按书放在 `filesDir/readAloudAudio/<bookUrl 的 md5>/`，文件名沿用朗读缓存那一套
 * （引擎 + 语速 + 句子文本的 md5，`.mp3`）。正因为名字一致，朗读侧只要在这两个目录里
 * 找到同名文件就直接播，不用再联网——「下载过的章节点朗读就是播下载好的」。
 *
 * 为什么不共用 cacheDir：那一个是**缓存**，退出朗读会按设置清、系统存储紧张也会回收，
 * 下载的东西不能被清掉；而且删除要能精确到章，所以文件名清单记在
 * `read_aloud_audio_downloads` 表里（文件名是内容哈希，反推不出属于哪一章）。
 */
import { relationalStore } from '@kit.ArkData';
import { fileIo as fs } from '@kit.CoreFileKit';
import type { Context } from '@kit.AbilityKit';
import { RdbSchema } from './RdbSchema';
import { RdbStore } from './RdbStore';
import { BookRepository } from './BookRepository';

/** 一章的听书音频下载记录（上游 `ReadAloudAudioDownload`）。 */
export interface ReadAloudAudioDownload {
  /** 书标识。本地 `Book` 没有 bookUrl 字段，这里存的是 `Book.id`（同 CastCharacter.bookUrl）。 */
  bookUrl: string;
  chapterIndex: number;
  /** 章节标题，列表里显示用。 */
  title: string;
  /** 这一章下载到的音频文件名，逗号分隔。 */
  files: string;
  createTime: number;
}

/** 下载进度（上游 `ReadAloudAudioStore.Progress`）：章节和句子两条，界面要同时显示。 */
export interface ReadAloudAudioProgress {
  running: boolean;
  bookUrl: string;
  chapterTotal: number;
  chapterDone: number;
  currentChapter: string;
  sentenceTotal: number;
  sentenceDone: number;
  failed: number;
}

/**
 * 无声占位音频的大小：上游合成失败时落的那份 `R.raw.silent_sound`，字节数和资源完全一致。
 * 认不出它就会被它骗：一句合成失败留下 2160 字节的空壳，之后朗读在缓存或下载区认到同名
 * 文件，当成「已经有音频了」不再重新合成，这一句永远只有 0.1 秒空白。
 */
const SILENT_SOUND_BYTES: number = 2160;

/** 下载区目录名（相对 `filesDir`），对齐上游 `"readAloudAudio"`。 */
const AUDIO_DOWNLOAD_DIR: string = 'readAloudAudio';

/** 进度初值（上游 `MutableStateFlow(Progress())`）。 */
function emptyProgress(): ReadAloudAudioProgress {
  return {
    running: false, bookUrl: '', chapterTotal: 0, chapterDone: 0,
    currentChapter: '', sentenceTotal: 0, sentenceDone: 0, failed: 0
  };
}

export class ReadAloudAudioRepository {
  /** 进度状态（上游 `_progress: MutableStateFlow<Progress>`），内存单例。 */
  private static progressValue: ReadAloudAudioProgress = emptyProgress();
  /** 进度变化回调（上游 `progress: StateFlow<Progress>` 的订阅面）。 */
  private static progressListener: ((progress: ReadAloudAudioProgress) => void) | null = null;

  /** 当前进度快照。 */
  static progress(): ReadAloudAudioProgress {
    return ReadAloudAudioRepository.progressValue;
  }

  /** 订阅进度；同一时刻只有一个订阅者（界面上只有一处下载面板）。 */
  static observeProgress(listener: ((progress: ReadAloudAudioProgress) => void) | null): void {
    ReadAloudAudioRepository.progressListener = listener;
  }

  /**
   * 开一批下载：只写内存状态，界面点下按钮立刻就能看到「进行中」。
   * 对齐上游 `beginDownload(bookUrl, chapterTotal)`。
   */
  static beginDownload(bookUrl: string, chapterTotal: number): void {
    ReadAloudAudioRepository.progressValue = {
      running: true,
      bookUrl: bookUrl,
      chapterTotal: Math.max(1, chapterTotal),
      chapterDone: 0,
      currentChapter: '',
      sentenceTotal: 0,
      sentenceDone: 0,
      failed: 0
    };
    ReadAloudAudioRepository.notify();
  }

  /**
   * 进度改写。上游用 `_progress.update(transform)` 做原子改写——章级（一章开始/结束）
   * 与句级（每合成完一句）更新来自不同协程，「读 value 再 copy 回去」会互相覆盖。
   * 本地下载是单协程串行推进，但接口保留 transform 形态，调用点写法与上游一致。
   */
  static updateProgress(transform: (progress: ReadAloudAudioProgress) => ReadAloudAudioProgress): void {
    ReadAloudAudioRepository.progressValue = transform(ReadAloudAudioRepository.progressValue);
    ReadAloudAudioRepository.notify();
  }

  /** 收尾：只把 running 置回 false，进度数字留着给界面显示「上次下到哪」。 */
  static finishProgress(): void {
    ReadAloudAudioRepository.updateProgress((progress: ReadAloudAudioProgress): ReadAloudAudioProgress => {
      const next: ReadAloudAudioProgress = {
        running: false, bookUrl: progress.bookUrl, chapterTotal: progress.chapterTotal,
        chapterDone: progress.chapterDone, currentChapter: progress.currentChapter,
        sentenceTotal: progress.sentenceTotal, sentenceDone: progress.sentenceDone,
        failed: progress.failed
      };
      return next;
    });
  }

  private static notify(): void {
    const listener = ReadAloudAudioRepository.progressListener;
    if (listener !== null) {
      listener(ReadAloudAudioRepository.progressValue);
    }
  }

  /** 这一本书的下载目录：`filesDir/readAloudAudio/<md5Encode16(bookUrl)>`。 */
  static dirOf(context: Context, bookUrl: string): string {
    return `${context.filesDir}/${AUDIO_DOWNLOAD_DIR}/${BookRepository.md5Encode16(bookUrl)}`;
  }

  /**
   * 写一份无声占位到指定路径。对上上游 `createSilentSound(fileName)`：
   * 拷 `R.raw.silent_sound` 进缓存目录，字节数必须恰好等于 `SILENT_SOUND_BYTES`，
   * 否则 `isSilentPlaceholder` 认不出来、被当成真音频命中，那一句永远只有空白。
   */
  static writeSilentPlaceholder(path: string): void {
    if (path.length === 0) { return; }
    const buffer: ArrayBuffer = new ArrayBuffer(SILENT_SOUND_BYTES);
    const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
    try {
      fs.writeSync(file.fd, buffer);
    } finally {
      fs.closeSync(file);
    }
  }

  /** 这份文件是不是无声占位（不是真音频）。对齐上游 `isSilentPlaceholder`。 */
  static isSilentPlaceholder(path: string): boolean {
    try {
      if (!fs.accessSync(path)) { return false; }
      return fs.statSync(path).size === SILENT_SOUND_BYTES;
    } catch (error) {
      return false;
    }
  }

  /**
   * 这一句已经下载好的音频路径；没有、半截文件、无声占位都返回空串。
   * 对齐上游 `downloadedFile(bookUrl, fileName): File?`。
   */
  static downloadedFile(context: Context, bookUrl: string, fileName: string): string {
    if (bookUrl.length === 0 || fileName.length === 0) { return ''; }
    const path = `${ReadAloudAudioRepository.dirOf(context, bookUrl)}/${fileName}.mp3`;
    try {
      if (!fs.accessSync(path)) { return ''; }
      if (fs.statSync(path).size <= 0) { return ''; }
    } catch (error) {
      return '';
    }
    if (ReadAloudAudioRepository.isSilentPlaceholder(path)) { return ''; }
    return path;
  }

  /**
   * 把合成在缓存目录里的那份复制进下载区（缓存会被清，下载区不会）。
   * 对齐上游 `saveFrom(bookUrl, fileName, source): File?`：
   * - 目标存在且是无声占位 → 先删，让新合成的那份覆盖它；
   * - 目标已存在且长度 > 0 → 直接返回（视为命中，不重复合成）；
   * - 源不存在或为空 → 返回空串。
   */
  static saveFrom(context: Context, bookUrl: string, fileName: string, source: string): string {
    const dir = ReadAloudAudioRepository.dirOf(context, bookUrl);
    try {
      // 上游 `File.mkdirs()` 递归建目录：`filesDir/readAloudAudio/<md5>` 的第一级
      // 在第一次下载时并不存在，非递归 mkdir 会直接失败。
      if (!fs.accessSync(dir)) { fs.mkdirSync(dir, true); }
    } catch (error) {
      return '';
    }
    const target = `${dir}/${fileName}.mp3`;
    if (ReadAloudAudioRepository.isSilentPlaceholder(target)) {
      try { fs.unlinkSync(target); } catch (error) { }
    } else {
      try {
        if (fs.accessSync(target) && fs.statSync(target).size > 0) { return target; }
      } catch (error) { }
    }
    try {
      if (!fs.accessSync(source) || fs.statSync(source).size <= 0) { return ''; }
    } catch (error) {
      return '';
    }
    try {
      fs.copyFileSync(source, target);
      return target;
    } catch (error) {
      return '';
    }
  }

  /** 已下载的章节行（按章号升序），对齐上游 `list(bookUrl)`。 */
  static async list(context: Context, bookUrl: string): Promise<ReadAloudAudioDownload[]> {
    if (bookUrl.length === 0) { return []; }
    const store = await ReadAloudAudioRepository.store(context);
    const predicates = new relationalStore.RdbPredicates('read_aloud_audio_downloads');
    predicates.equalTo('bookUrl', bookUrl);
    predicates.orderByAsc('chapterIndex');
    const rows = await store.query(predicates);
    const result: ReadAloudAudioDownload[] = [];
    while (rows.goToNextRow()) {
      result.push(ReadAloudAudioRepository.readRow(rows));
    }
    rows.close();
    return result;
  }

  /** 已下载的章号集合，对齐上游 `downloadedChapters(bookUrl): Set<Int>`。 */
  static async downloadedChapters(context: Context, bookUrl: string): Promise<number[]> {
    const rows = await ReadAloudAudioRepository.list(context, bookUrl);
    return rows.map((row: ReadAloudAudioDownload): number => row.chapterIndex);
  }

  /** 单章下载记录，对齐上游 `readAloudAudioDownloadDao.getOne`。 */
  static async getOne(context: Context, bookUrl: string, chapterIndex: number):
    Promise<ReadAloudAudioDownload | undefined> {
    if (bookUrl.length === 0) { return undefined; }
    const store = await ReadAloudAudioRepository.store(context);
    const predicates = new relationalStore.RdbPredicates('read_aloud_audio_downloads');
    predicates.equalTo('bookUrl', bookUrl);
    predicates.and();
    predicates.equalTo('chapterIndex', chapterIndex);
    const rows = await store.query(predicates);
    let result: ReadAloudAudioDownload | undefined = undefined;
    if (rows.goToNextRow()) {
      result = ReadAloudAudioRepository.readRow(rows);
    }
    rows.close();
    return result;
  }

  /**
   * 记一章的下载结果（upsert），对齐上游 `record(bookUrl, chapterIndex, title, files)`。
   * `files` 只收非空文件名；空清单也照写一行（上游同样无条件 upsert），
   * 界面据此显示「本章已下载 0 句」而不是「还没下载过」。
   */
  static async record(context: Context, bookUrl: string, chapterIndex: number,
    title: string, files: string[]): Promise<void> {
    if (bookUrl.length === 0) { return; }
    const store = await ReadAloudAudioRepository.store(context);
    const names: string[] = files.filter((name: string): boolean => name.length > 0);
    const value: relationalStore.ValuesBucket = {
      'bookUrl': bookUrl,
      'chapterIndex': chapterIndex,
      'title': title,
      'files': names.join(','),
      'createTime': Date.now()
    };
    const existing = await ReadAloudAudioRepository.getOne(context, bookUrl, chapterIndex);
    if (existing === undefined) {
      await store.insert('read_aloud_audio_downloads', value);
    } else {
      const predicates = new relationalStore.RdbPredicates('read_aloud_audio_downloads');
      predicates.equalTo('bookUrl', bookUrl);
      predicates.and();
      predicates.equalTo('chapterIndex', chapterIndex);
      await store.update(value, predicates);
    }
  }

  /**
   * 删掉一章的下载音频与记录，返回删掉的句子数（上游 `delete`）。
   * 文件删失败不影响记录删除——留着一条指向不存在文件的记录比删不掉更糟。
   */
  static async delete(context: Context, bookUrl: string, chapterIndex: number): Promise<number> {
    const row = await ReadAloudAudioRepository.getOne(context, bookUrl, chapterIndex);
    if (row === undefined) { return 0; }
    const dir = ReadAloudAudioRepository.dirOf(context, bookUrl);
    const names = ReadAloudAudioRepository.fileNamesOf(row.files);
    for (let i = 0; i < names.length; i++) {
      try { fs.unlinkSync(`${dir}/${names[i]}.mp3`); } catch (error) { }
    }
    const store = await ReadAloudAudioRepository.store(context);
    const predicates = new relationalStore.RdbPredicates('read_aloud_audio_downloads');
    predicates.equalTo('bookUrl', bookUrl);
    predicates.and();
    predicates.equalTo('chapterIndex', chapterIndex);
    await store.delete(predicates);
    return names.length;
  }

  /** 删掉若干章的下载音频，返回删掉的句子数（上游 `deleteChapters`，目录页多选菜单用）。 */
  static async deleteChapters(context: Context, bookUrl: string, chapterIndices: number[]): Promise<number> {
    let total = 0;
    for (let i = 0; i < chapterIndices.length; i++) {
      total += await ReadAloudAudioRepository.delete(context, bookUrl, chapterIndices[i]);
    }
    return total;
  }

  /** 整本书的下载音频全清，返回删掉的句子数（上游 `deleteBook`）。 */
  static async deleteBook(context: Context, bookUrl: string): Promise<number> {
    if (bookUrl.length === 0) { return 0; }
    const rows = await ReadAloudAudioRepository.list(context, bookUrl);
    const dir = ReadAloudAudioRepository.dirOf(context, bookUrl);
    let total = 0;
    for (let i = 0; i < rows.length; i++) {
      const names = ReadAloudAudioRepository.fileNamesOf(rows[i].files);
      for (let n = 0; n < names.length; n++) {
        try { fs.unlinkSync(`${dir}/${names[n]}.mp3`); } catch (error) { }
      }
      total += names.length;
    }
    const store = await ReadAloudAudioRepository.store(context);
    const predicates = new relationalStore.RdbPredicates('read_aloud_audio_downloads');
    predicates.equalTo('bookUrl', bookUrl);
    await store.delete(predicates);
    return total;
  }

  /** `files` 字段按逗号拆成文件名清单（上游 `fileNames`）。 */
  static fileNamesOf(files: string): string[] {
    if (files.length === 0) { return []; }
    return files.split(',').filter((name: string): boolean => name.length > 0);
  }

  /** 一句数（上游 `sentenceCount`）：空清单是 0，否则就是逗号分隔项数。 */
  static sentenceCountOf(files: string): number {
    return ReadAloudAudioRepository.fileNamesOf(files).length;
  }

  private static readRow(rows: relationalStore.ResultSet): ReadAloudAudioDownload {
    return {
      bookUrl: rows.getString(rows.getColumnIndex('bookUrl')),
      chapterIndex: rows.getLong(rows.getColumnIndex('chapterIndex')),
      title: rows.getString(rows.getColumnIndex('title')),
      files: rows.getString(rows.getColumnIndex('files')),
      createTime: rows.getLong(rows.getColumnIndex('createTime'))
    };
  }

  private static async store(context: Context): Promise<relationalStore.RdbStore> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    return store;
  }
}
