import { HttpTts } from '../model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_HTTP } from '../model/ReadAloudVoice';
import { RdbQuery } from './RdbQuery';
import { HttpTTSDao } from './dao/HttpTTSDao';
import { ReadAloudVoiceDao } from './dao/ReadAloudVoiceDao';

import { HttpTtsCatalogDraft } from './HttpTtsImporter';
import { HttpTtsCatalogSync } from './HttpTtsCatalogSync';

/** 批量导入结果，供恢复结果如实反馈新增与覆盖的条数。 */
export interface HttpTtsImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/** 恢复时的一条「源 + 它自带的目录草稿」，对应上游 `Pair<HttpTTS, HttpTtsCatalogDraft>`。 */
export interface HttpTtsCatalogEntry {
  source: HttpTts;
  draft: HttpTtsCatalogDraft;
}

/**
 * 在线朗读源仓储，对齐上游 `httpTTS` 表（Room 实体 HttpTTS.kt）。
 * 首次使用返回空集，不自动生成内置默认源；load() 把整表读进缓存，
 * getAll() 同步读缓存，写操作落库后更新缓存。
 * 采用合并导入语义：同 id 覆盖、其余新增，本地独有条目保留，
 * 避免「恢复一份旧备份就把新数据删光」。
 */
export class HttpTtsRepository {
  private static saveQueue: Promise<void> = Promise.resolve();
  private static cachedSources: HttpTts[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  static async load(context: Context): Promise<HttpTts[]> {
    let sources: HttpTts[] = [];
    try {
      sources = await HttpTTSDao.getAllSources(context);
    } catch (error) {
      console.error(`在线朗读源读取失败：${error instanceof Error ? error.message : String(error)}`);
      sources = [];
    }
    HttpTtsRepository.cachedSources = HttpTtsRepository.copySources(sources);
    return HttpTtsRepository.copySources(HttpTtsRepository.cachedSources);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  static getAll(): HttpTts[] {
    return HttpTtsRepository.copySources(HttpTtsRepository.cachedSources);
  }

  /**
   * 导出为与上游同名的 JSON 数组；字段名逐字对齐实体，不含本地扩展字段。
   * textParam/speedParam/toneParam 是本地扩展列，上游实体没有，绝不写进 httpTTS.json
   * （否则上游读到未知字段可能报错）；用显式字段构造，可选扩展字段不赋值，
   * JSON.stringify 会跳过 undefined 值。
   */
  static exportSources(sources: HttpTts[]): string {
    const exported: HttpTts[] = sources.map((source: HttpTts): HttpTts => ({
      id: source.id,
      name: source.name,
      url: source.url,
      contentType: source.contentType,
      concurrentRate: source.concurrentRate,
      loginUrl: source.loginUrl,
      loginUi: source.loginUi,
      header: source.header,
      jsLib: source.jsLib,
      enabledCookieJar: source.enabledCookieJar,
      loginCheckJs: source.loginCheckJs,
      speed: source.speed,
      synthesisThreadCount: source.synthesisThreadCount,
      lastUpdateTime: source.lastUpdateTime
    }));
    return JSON.stringify(exported, null, 2);
  }

  /** 合并导入：同 id 覆盖、其余新增，非法主键计 skipped 后跳过。 */
  static async importSources(context: Context, incoming: HttpTts[]): Promise<HttpTtsImportOutcome> {
    const next: HttpTts[] = HttpTtsRepository.copySources(HttpTtsRepository.cachedSources);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((source: HttpTts) => {
      if (!HttpTtsRepository.isSource(source)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: HttpTts) => item.id === source.id);
      if (existingIndex >= 0) {
        next[existingIndex] = source;
        updated += 1;
      } else {
        next.push(source);
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: added, updated: updated, skipped: skipped };
    }
    await HttpTtsRepository.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  static save(context: Context, sources: HttpTts[]): Promise<HttpTts[]> {
    const operation = HttpTtsRepository.saveQueue.then(async (): Promise<HttpTts[]> => {
      try {
        await RdbQuery.inTransaction(context, async (): Promise<void> => {
          await HttpTTSDao.deleteAll(context);
          await HttpTTSDao.insert(context, sources);
        });
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`在线朗读源写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      HttpTtsRepository.cachedSources = HttpTtsRepository.copySources(sources);
      return HttpTtsRepository.copySources(sources);
    });
    HttpTtsRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 恢复 httpTTS：源与它自带的目录在同一个事务里落库，音色快照随后覆盖，最后清孤儿。
   *
   * 对应上游 `HttpTtsRepository.kt:79-94 restore`：
   *  - `importWithCatalogs` 逐条写源并同步目录（`SyncHttpTtsCatalogUseCase`）；
   *  - `voices` 非 null 时，先把这些引擎下的音色整批删掉再写备份里的行（备份是本机状态的权威副本）；
   *  - 末尾 `deleteOrphanedHttpVoices` 清掉 engineId 已不在 httpTTS 表里的孤儿。
   *
   * `voices` 传 undefined 表示「旧备份没保存音色」：此时不动音色表，只靠目录同步结果
   * （上游 `Restore.kt:583-586` 用 `voicesFile.exists()` 区分这两种情况）。
   */
  static restoreWithCatalogs(context: Context, entries: HttpTtsCatalogEntry[],
    voices: ReadAloudVoice[] | undefined): Promise<HttpTts[]> {
    const operation = HttpTtsRepository.saveQueue.then(async (): Promise<HttpTts[]> => {
      const merged: HttpTts[] = HttpTtsRepository.copySources(HttpTtsRepository.cachedSources);
      try {
        await RdbQuery.inTransaction(context, async (): Promise<void> => {
          for (let index = 0; index < entries.length; index++) {
            const entry = entries[index];
            if (entry === undefined) { continue; }
            const source = entry.source;
            if (!HttpTtsRepository.isSource(source)) { continue; }
            await HttpTTSDao.insert(context, [source]);
            // 目录与源同一事务：中途失败整体回滚，不会留下「源在、目录半截」的状态
            await HttpTtsCatalogSync.syncCatalog(context, String(source.id), entry.draft, source.lastUpdateTime);
            let replaced = false;
            for (let cursor = 0; cursor < merged.length; cursor++) {
              if (merged[cursor].id === source.id) {
                merged[cursor] = source;
                replaced = true;
                break;
              }
            }
            if (!replaced) {
              merged.push(source);
            }
          }
          if (voices !== undefined) {
            for (let index = 0; index < entries.length; index++) {
              const entry = entries[index];
              if (entry === undefined) { continue; }
              await ReadAloudVoiceDao.deleteHttpVoices(context, String(entry.source.id));
            }
            for (let index = 0; index < voices.length; index++) {
              const voice = voices[index];
              if (voice === undefined) { continue; }
              if (voice.engineType !== READ_ALOUD_VOICE_ENGINE_HTTP) { continue; }
              await ReadAloudVoiceDao.upsertVoice(context, voice);
            }
          }
          await ReadAloudVoiceDao.deleteOrphanedHttpVoices(context);
        });
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`在线朗读源恢复失败：${error instanceof Error ? error.message : String(error)}`);
      }
      HttpTtsRepository.cachedSources = HttpTtsRepository.copySources(merged);
      return HttpTtsRepository.copySources(merged);
    });
    HttpTtsRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  private static copySource(source: HttpTts): HttpTts {
    return {
      id: source.id,
      name: source.name,
      url: source.url,
      contentType: source.contentType,
      concurrentRate: source.concurrentRate,
      loginUrl: source.loginUrl,
      loginUi: source.loginUi,
      header: source.header,
      jsLib: source.jsLib,
      enabledCookieJar: source.enabledCookieJar,
      loginCheckJs: source.loginCheckJs,
      speed: source.speed,
      synthesisThreadCount: source.synthesisThreadCount,
      lastUpdateTime: source.lastUpdateTime,
      textParam: source.textParam,
      speedParam: source.speedParam,
      toneParam: source.toneParam
    };
  }

  private static copySources(sources: HttpTts[]): HttpTts[] {
    return sources.map((source: HttpTts) => HttpTtsRepository.copySource(source));
  }

  private static isSource(value: HttpTts): boolean {
    return value !== null && value !== undefined && typeof value === 'object' &&
      typeof value.id === 'number' && value.id !== 0 &&
      typeof value.name === 'string' && value.name.length > 0;
  }
}
