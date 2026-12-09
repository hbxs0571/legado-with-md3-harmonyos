import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { BgmSceneMark, BgmSceneRepository } from '../../data/repository/CastRepository';
import { BgmPoolStore } from './BgmPoolStore';
import { BgmTrack } from '../../data/repository/BgmPoolRepository';
import { Book } from '../../model/Book';
import { BookRepository } from '../../data/repository/BookRepository';
import { appContainer } from '../../di/AppContainer';

/**
 * 正文背景音乐场景标记的读写出口，逐条对齐上游
 * `help/readaloud/cast/BgmSceneStore.kt`（260 行）。
 *
 * 上游注释里写明的两条约束，本地同样成立：
 * - 界面与朗读服务都只经这里，不直连 `BgmSceneRepository` —— 因为 `version` 版本号
 *   必须跟着每次写入自增，直连 DAO 改完版本不变，朗读中的配乐轨和总览弹层就会
 *   一直拿着旧数据，表现为「改了对场景没作用」。
 * - 除 CRUD 外还负责「这段该放哪首」：指定了单首就用它，否则在池内启用的配乐里
 *   随机取一首（副本文件已被删的跳过），这样朗读时只需问一个问题就能开播。
 */

/** 总览行里的正文提示长度：够认出一段，又不会把卡片撑满。 */
const PREVIEW_CHARS: number = 48;

/** 上游 `BgmSceneStore.SheetData`：弹层初始值。 */
export interface BgmSheetData {
  pools: string[];
  tracks: string[];
  pool: string;
  track: string;
  /** 本段音量（0..1），没有标记时 1。 */
  volume: number;
  assigned: boolean;
}

/** 上游 `BgmSceneStore.OverviewRow`：总览的一行。 */
export interface BgmOverviewRow {
  ordinal: number;
  /** 本区间结束于哪一段（不含），即下一条标记的起点。 */
  endOrdinal: number;
  poolName: string;
  trackName: string;
  volume: number;
  /** 起点段落正文前几十字，用来认这是哪一段。 */
  preview: string;
}

/** 上游 `BgmSceneStore.Resolved`：播哪个文件 + 这条配乐自己的音量。 */
export interface BgmResolved {
  path: string;
  trackVolume: number;
}

export class BgmSceneStore {
  /**
   * 分配表版本号：每次写入自增。
   * 朗读中的配乐轨与总览弹层靠它发现「用户刚改过这一段」。
   */
  static version: number = 0;

  /**
   * 正文段落序号 = 非空段落的编号，从 0 开始（-1 = 空白行，不算一段）。
   *
   * 胶囊渲染、AI 分配场景、朗读取乐三处必须用同一个编号，否则点开的段和实际播的
   * 不是同一段。标题段由 `readChapter`（不含标题）事先排除。
   */
  static ordinals(paragraphs: string[]): number[] {
    let count = 0;
    const result: number[] = [];
    for (let index = 0; index < paragraphs.length; index++) {
      const text = paragraphs[index] ?? '';
      if (text.trim().length === 0) {
        result.push(-1);
      } else {
        result.push(count);
        count += 1;
      }
    }
    return result;
  }

  /**
   * 语义文本 → 每个正文段的 (起始位置, 段序号)。
   *
   * 朗读服务手里只有章节字符坐标，胶囊与 AI 手里只有段落序号，两边靠这张表对上；
   * 空白段不编号，规则与 `ordinals` 一致。
   */
  static positionsToOrdinals(semanticContent: string): Map<number, number> {
    const result: Map<number, number> = new Map<number, number>();
    let position = 0;
    let count = 0;
    const lines = semanticContent.split('\n');
    for (let index = 0; index < lines.length; index++) {
      const line = lines[index] ?? '';
      if (line.trim().length > 0) {
        result.set(position, count);
        count += 1;
      }
      position += line.length + 1;
    }
    return result;
  }

  /** 本章全部标记（按段落序号升序）。 */
  static async marks(context: Context, bookUrl: string, chapterIndex: number): Promise<BgmSceneMark[]> {
    return appContainer().bgmScene.getChapter(context, bookUrl, chapterIndex);
  }

  /**
   * 渲染侧整章读取：段落序号 → (池名, 指定曲目)。
   * 池名为空的行不产出胶囊（没有池就没有可播的东西，留着只会让人点了又改）。
   */
  static async labelsForChapter(context: Context, bookUrl: string,
    chapterIndex: number): Promise<Map<number, [string, string]>> {
    const marks = await appContainer().bgmScene.getChapter(context, bookUrl, chapterIndex);
    const result: Map<number, [string, string]> = new Map<number, [string, string]>();
    for (let index = 0; index < marks.length; index++) {
      const mark = marks[index];
      if (mark === undefined || !mark.enabled || mark.poolName.trim().length === 0) {
        continue;
      }
      result.set(mark.paragraphOrdinal, [mark.poolName, mark.trackName]);
    }
    return result;
  }

  /** 段前胶囊要显示的当前值（没有标记给 undefined）。 */
  static async markAt(context: Context, bookUrl: string, chapterIndex: number,
    ordinal: number): Promise<BgmSceneMark | undefined> {
    const marks = await appContainer().bgmScene.getChapter(context, bookUrl, chapterIndex);
    for (let index = 0; index < marks.length; index++) {
      const mark = marks[index];
      if (mark !== undefined && mark.paragraphOrdinal === ordinal) {
        return mark;
      }
    }
    return undefined;
  }

  /**
   * 本章配乐总览：一行 = 一个配乐区间（从这条标记起，到下一条标记前）。
   *
   * 朗读时区间内一直播同一首，所以只报起点没意义，必须连区间一起给，否则看不出
   * 「这段音乐铺了多远」。正文只用来认段落（取前几十字），章节内容读不到时 preview
   * 为空，池/曲目/音量照样能看能改。
   */
  static async overview(context: Context, book: Book, chapterIndex: number,
    chapterTitle: string): Promise<BgmOverviewRow[]> {
    const all = await appContainer().bgmScene.getChapter(context, book.id, chapterIndex);
    const marked: BgmSceneMark[] = [];
    for (let index = 0; index < all.length; index++) {
      const mark = all[index];
      if (mark === undefined || !mark.enabled) {
        continue;
      }
      if (mark.poolName.trim().length === 0 && mark.trackName.trim().length === 0) {
        continue;
      }
      marked.push(mark);
    }
    if (marked.length === 0) {
      return [];
    }
    const previews = await BgmSceneStore.paragraphPreviews(context, book, chapterIndex, chapterTitle);
    // 区间终点：下一条标记的起点；最后一条铺到本章段尾（正文读不到就至少铺一段）
    let maxKey = -1;
    previews.forEach((_value: string, key: number) => {
      if (key > maxKey) {
        maxKey = key;
      }
    });
    const lastOrdinal = marked[marked.length - 1]?.paragraphOrdinal ?? 0;
    const chapterTail = (maxKey >= 0 ? maxKey : lastOrdinal) + 1;
    const rows: BgmOverviewRow[] = [];
    for (let index = 0; index < marked.length; index++) {
      const mark = marked[index];
      if (mark === undefined) {
        continue;
      }
      const next = index + 1 < marked.length ? marked[index + 1]?.paragraphOrdinal : undefined;
      const endOrdinal = Math.max(mark.paragraphOrdinal + 1, next ?? chapterTail);
      const preview = (previews.get(mark.paragraphOrdinal) ?? '').trim();
      rows.push({
        ordinal: mark.paragraphOrdinal,
        endOrdinal: endOrdinal,
        poolName: mark.poolName,
        trackName: mark.trackName,
        volume: BgmSceneStore.clamp01(mark.volume),
        preview: preview.substring(0, PREVIEW_CHARS)
      });
    }
    return rows;
  }

  /** 段落序号 → 正文（空白段不编号，与 `ordinals` 同一套计数）。 */
  private static async paragraphPreviews(context: Context, book: Book, chapterIndex: number,
    chapterTitle: string): Promise<Map<number, string>> {
    const result: Map<number, string> = new Map<number, string>();
    let content = '';
    try {
      content = await appContainer().book.readChapter(book, chapterTitle, chapterIndex);
    } catch (error) {
      // 章节正文读不到时 preview 留空，池/曲目/音量照样能看能改（上游 `?: return emptyMap()`）。
      return result;
    }
    if (content.length === 0) {
      return result;
    }
    // `readChapter` 已做过逐行 trim 去空行（对齐上游 `ContentProcessor.kt:247-259`），
    // 所以按换行切出来的就是上游 `textList`。
    const paragraphs = content.split('\n');
    const ordinals = BgmSceneStore.ordinals(paragraphs);
    for (let index = 0; index < paragraphs.length; index++) {
      const ordinal = ordinals[index];
      if (ordinal === undefined || ordinal < 0) {
        continue;
      }
      result.set(ordinal, paragraphs[index] ?? '');
    }
    return result;
  }

  /**
   * 保存/更新一段的分配；池名与曲名都为空等于「这段起不要背景音乐」。
   *
   * `volume` 传 undefined = 保留这一段原有的音量（AI 重新分配场景时不该把用户
   * 手调过的音量抹掉）。
   */
  static async put(context: Context, bookUrl: string, chapterIndex: number, ordinal: number,
    poolName: string, trackName: string, volume?: number): Promise<void> {
    const existing = await BgmSceneStore.markAt(context, bookUrl, chapterIndex, ordinal);
    const level = volume !== undefined ? volume : (existing !== undefined ? existing.volume : 1);
    const now = Date.now();
    const mark: BgmSceneMark = {
      bookUrl: bookUrl,
      chapterIndex: chapterIndex,
      paragraphOrdinal: ordinal,
      poolName: poolName.trim(),
      trackName: trackName.trim(),
      enabled: true,
      volume: BgmSceneStore.clamp01(level),
      createdAt: existing !== undefined ? existing.createdAt : now,
      updatedAt: now
    };
    await appContainer().bgmScene.put(context, mark);
    BgmSceneStore.version += 1;
  }

  static async clear(context: Context, bookUrl: string, chapterIndex: number,
    ordinal: number): Promise<void> {
    await appContainer().bgmScene.delete(context, bookUrl, chapterIndex, ordinal);
    BgmSceneStore.version += 1;
  }

  /**
   * 清空整章的场景标记。
   * 必须走这里而不是直接 `BgmSceneRepository.deleteChapter`：正在朗读的配乐轨和总览
   * 弹层都靠 `version` 判断「手上的还是不是新的」。
   */
  static async clearChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    await appContainer().bgmScene.deleteChapter(context, bookUrl, chapterIndex);
    BgmSceneStore.version += 1;
  }

  /** 悬浮窗一次性读取：本段当前值 + 两个候选列表（曲名按已选池筛，未选池给整库）。 */
  static async sheetData(context: Context, bookUrl: string, chapterIndex: number,
    ordinal: number): Promise<BgmSheetData> {
    const mark = await BgmSceneStore.markAt(context, bookUrl, chapterIndex, ordinal);
    const pools = await BgmPoolStore.enabledPoolNames(context);
    const pool = mark !== undefined ? mark.poolName : '';
    const pinned = mark !== undefined ? mark.trackName : '';
    const playable = await BgmPoolStore.playableTracksOfPool(context, pool);
    const tracks: string[] = [];
    for (let index = 0; index < playable.length; index++) {
      const name = playable[index]?.name ?? '';
      if (name.length > 0 && !tracks.includes(name)) {
        tracks.push(name);
      }
    }
    // 已指定的那首若不在任何可用池里，也要列出来，否则用户看不到「已选的不可用」。
    if (pinned.trim().length > 0 && !pools.includes(pinned) && !tracks.includes(pinned)) {
      tracks.push(pinned);
    }
    return {
      pools: pools,
      tracks: tracks,
      pool: pool,
      track: pinned,
      volume: mark !== undefined ? BgmSceneStore.clamp01(mark.volume) : 1,
      assigned: mark !== undefined
    };
  }

  /**
   * 这段实际要播的文件与**曲目自身音量**。
   *
   * 顺序：指定单首 → 池内随机。两处都要「副本文件还在」，否则返回 undefined（不播，
   * 而不是播一条静音/失败的路径）。随机每次问都重掷，同一章反复听不会总是同一首。
   *
   * 这里只给曲目那一半音量，段内音量由调用方（`BgmSceneMark.volume`）再乘一次 ——
   * 播放中用户拖本段滑杆时，播放器要就地改音量而不重新起播，所以两个因子得分开拿。
   */
  static async resolve(context: Context, mark: BgmSceneMark): Promise<BgmResolved | undefined> {
    if (!mark.enabled) {
      return undefined;
    }
    const pinned = mark.trackName.trim();
    if (pinned.length > 0) {
      const tracks = await BgmPoolStore.list(context);
      for (let index = 0; index < tracks.length; index++) {
        const track = tracks[index];
        if (track === undefined || track.name !== pinned || !track.enabled) {
          continue;
        }
        if (!BgmSceneStore.fileExists(track.path)) {
          continue;
        }
        return { path: track.path, trackVolume: BgmSceneStore.clamp01(track.volume) };
      }
    }
    const pool = mark.poolName.trim();
    if (pool.length > 0) {
      const playable = await BgmPoolStore.playableTracksOfPool(context, pool);
      const alive: BgmTrack[] = [];
      for (let index = 0; index < playable.length; index++) {
        const track = playable[index];
        if (track === undefined) {
          continue;
        }
        if (!BgmSceneStore.fileExists(track.path)) {
          continue;
        }
        alive.push(track);
      }
      if (alive.length > 0) {
        const picked = alive[Math.floor(Math.random() * alive.length)];
        if (picked !== undefined) {
          return { path: picked.path, trackVolume: BgmSceneStore.clamp01(picked.volume) };
        }
      }
    }
    return undefined;
  }

  /** 试听：不落库，直接问「这一组池/曲/音量会播什么」。 */
  static async resolvePreview(context: Context, bookUrl: string, chapterIndex: number,
    ordinal: number, poolName: string, trackName: string, volume: number): Promise<BgmResolved | undefined> {
    const now = Date.now();
    const mark: BgmSceneMark = {
      bookUrl: bookUrl,
      chapterIndex: chapterIndex,
      paragraphOrdinal: ordinal,
      poolName: poolName,
      trackName: trackName,
      enabled: true,
      volume: BgmSceneStore.clamp01(volume),
      createdAt: now,
      updatedAt: now
    };
    return BgmSceneStore.resolve(context, mark);
  }

  /** 朗读时用当前段落序号找「最近一个不晚于它的标记」，跨章延续由调用方负责。 */
  static async activeMark(context: Context, bookUrl: string, chapterIndex: number,
    ordinal: number): Promise<BgmSceneMark | undefined> {
    const marks = await appContainer().bgmScene.getChapter(context, bookUrl, chapterIndex);
    let found: BgmSceneMark | undefined = undefined;
    for (let index = 0; index < marks.length; index++) {
      const mark = marks[index];
      if (mark !== undefined && mark.paragraphOrdinal <= ordinal) {
        found = mark;
      }
    }
    return found;
  }

  /** 上游 `coerceIn(0f, 1f)`。 */
  private static clamp01(value: number): number {
    if (!Number.isFinite(value)) {
      return 1;
    }
    return Math.min(1, Math.max(0, value));
  }

  /** 上游 `File(path).exists()`：配乐副本可能已被用户在文件管理器里删掉。 */
  private static fileExists(path: string): boolean {
    if (path.length === 0) {
      return false;
    }
    try {
      return fileIo.accessSync(path);
    } catch (error) {
      return false;
    }
  }
}
