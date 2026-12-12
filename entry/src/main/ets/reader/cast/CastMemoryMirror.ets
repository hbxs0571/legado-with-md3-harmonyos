/**
 * 本书角色记忆 ↔ 官方人物档案 的两个方向，对应上游
 * `help/readaloud/cast/CastMemoryMirror.kt`（529 行）。
 *
 * 记忆是 AI 每章滚出来的一表「主名｜别名/身份｜关系｜池」（见 `AiCastPresetStore.DEFAULT_CONTRACT`
 * 的 memory 字段约定），人物档案是用户在人物详情页编辑的那一份。本类让两边互读：AI 归并好的别名
 * 进人物页，用户在人物页补的别名回给 AI，否则每一趟分配都要重新猜一遍同一个人。
 *
 * ## 本文件实现了什么（对得上上游的哪一段）
 * - 记忆行的结构与文本往返：`CastMemoryLine` / `parse` / `render` / `replaceLine`
 *   （上游 `:31-88`）—— 人物详情页保存时整行替换记忆里那一条要用它。
 * - 方向二（档案 → 记忆）：`applyProfileToMemory`（上游 `:399-414`）—— 本批 `BookCharacterDetailViewModel.save()`
 *   的第三步就是它。
 * - 来源凭据（ledger）：`identityOwnership` / `saveIdentityOwnership` / `markProfileEdited`
 *   （上游 `AiCastPresetStore.kt:513-530`）—— 上游把它放在 `AiCastPresetStore` 里，本地 `AiCastPresetStore`
 *   还没有（属 AI 分配链路批次），而 `applyProfileToMemory` 第一步就要它，所以先落在本类。
 *
 * ## 本文件未实现的部分（属 AI 分配链路批次，挂号不删项）
 * 上游同文件里下面这些方法的唯一调用方都是 AI 分配链路（`AiCastAssignUseCase` / `AiCastPresetStore` /
 * `AiCastDialogSheet` / `BookCastStore` / `CastAssignmentStore`），本地这些调用方都还没建，
 * 因此这一批不引入无调用方的实现，逐条挂在这里：
 * - `splitAliases` / `aliasWords`（上游 `:56-74`）：只在 `applyMemoryToProfiles` / `pruneStaleProfiles` 里用；
 * - `replaceLinePool` / `renameLinePool` / `syncCharacterRow`（上游 `:97-173`）：配音页与正文胶囊改角色行时用；
 * - `reconcilePoolsWithCast`（上游 `:182-191`）：`AiCastPresetStore.setMemory` 写记忆前刷池栏；
 * - `applyMemoryToProfiles` / `mergeIdentity` / `untouchedProfile` / `IdentityOwnership` 的 aiAliases/aiSummary
 *   语义（上游 `:197-291`）：方向一（记忆 → 档案）；
 * - `diffUserEdits` / `applyUserEdits`（上游 `:294-388`）：记忆编辑器保存时回写；
 * - `isThrowawayExtra` / `dropThrowawayExtras`（上游 `:423-449`）：群杂行过滤；
 * - `pruneStaleProfiles`（上游 `:463-514`）：一趟分配跑完清理没再出场的人物。
 *
 * ## 本地化处理（与上游的三处差异，均非简化）
 * 1. **串行化**：上游用 `AiCastPresetStore.memoryMutex.withLock`。ArkTS 没有 Mutex，本地用一条模块级
 *    Promise 尾链（与 `lib/BackupRestoreLock.ets` 同一写法）把「读凭据 → 改 → 写回」串起来。
 * 2. **preferences 是异步的**：上游 `identityOwnership` 是同步读 `SharedPreferences`，本地
 *    `preferences.getPreferences` / `get` 都是 Promise，所以这一组方法全部 async。
 * 3. **`AppLog.put` 不在此处调用**：本类实现的方法里没有一条会写日志（写日志的是 `pruneStaleProfiles`，
 *    未实现）。
 */

import { Context } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { BookCharacterProfile } from '../../data/repository/BookKnowledgeRepository';
import { BookCastMemoryDao } from '../../data/dao/BookCastMemoryDao';
import { BookCastMemory } from '../../data/entities/BookCastMemory';
import { jsonArrayToList } from '../../data/model/KnowledgeContract';
import { VoicePoolStore } from './VoicePoolStore';

/** 上游 `AiCastPresetStore.PREFS = "ai_cast"`（`AiCastPresetStore.kt:51`）。 */
const CAST_PREFS_NAME: string = 'ai_cast';
/** 上游 `ledgerKey(bookUrl) = "aiIdentityOwnershipV2|$bookUrl"`（`AiCastPresetStore.kt:698`）。 */
const LEDGER_KEY_PREFIX: string = 'aiIdentityOwnershipV2|';
/** 记忆里一行的字段分隔符：全角竖线与半角竖线都算（上游 `split('｜', '|')`）。 */
const FIELD_SEPARATOR: RegExp = /[｜|]/;
/** 别名栏内部分隔符：顿号、全角逗号、半角逗号（上游 `split('、', '，', ',')`）。 */
const ALIAS_SEPARATOR: RegExp = /[、，,]/;

/**
 * 记忆里的一行。[aliases] 是「别名/身份」那一栏拆出来的名单。
 * 上游 `CastMemoryMirror.Line`（`CastMemoryMirror.kt:31`）。
 */
export interface CastMemoryLine {
  name: string;
  aliases: string[];
  relation: string;
  pool: string;
}

/**
 * 字段来源凭据：哪些别名、哪一句简介是模型填的。
 *
 * 上游 `CastMemoryMirror.IdentityOwnership`（`CastMemoryMirror.kt:239-245`）。字段名是 prefs 的持久化格式，
 * 上游标了 `@SerializedName` 要求混淆后稳定，本地按同名字段原样存取。
 */
export interface CastIdentityOwnership {
  profileId: string;
  aliases: string[];
  summary: string;
  userEdited: boolean;
  aiCreated: boolean;
}

/** 新建一条空的来源凭据（上游 `IdentityOwnership(profileId)` 的默认值）。 */
export function emptyIdentityOwnership(profileId: string): CastIdentityOwnership {
  return { profileId: profileId, aliases: [], summary: '', userEdited: false, aiCreated: false };
}

export class CastMemoryMirror {
  /** 串行链尾：等价上游 `AiCastPresetStore.memoryMutex`（`AiCastPresetStore.kt:49`）。 */
  private static memoryTail: Promise<void> = Promise.resolve();
  /** 缓存的偏好库句柄，避免每次读写都重新开库。 */
  private static prefsStore: preferences.Preferences | undefined = undefined;

  /**
   * 把「读记忆/凭据 → 改 → 写回」整段串行执行，等价上游 `memoryMutex.withLock { ... }`。
   *
   * 为什么必须串行：`applyProfileToMemory` 是「读整表记忆 → 换一行 → 写回整表」，
   * 两次并发保存（用户连点两下、或人物页与配音页同时改）各自读到同一份旧表，
   * 后写的那次会把先写的那一行覆盖掉。
   */
  private static async withMemoryLock<T>(action: () => Promise<T>): Promise<T> {
    const previous: Promise<void> = CastMemoryMirror.memoryTail;
    let release: () => void = () => {};
    CastMemoryMirror.memoryTail = new Promise<void>((resolve: () => void): void => {
      release = resolve;
    });
    await previous;
    try {
      return await action();
    } finally {
      release();
    }
  }

  // ===== 记忆行的结构 =====

  /**
   * 解析整段记忆为行列表。
   *
   * 上游 `parse`（`CastMemoryMirror.kt:33-47`）：逐行 trim、丢掉空行，
   * 按 `｜`/`|` 切字段，别名栏再按 `、，,` 切开，主名为空的行丢弃。
   */
  static parse(memory: string): CastMemoryLine[] {
    const result: CastMemoryLine[] = [];
    const rawLines: string[] = memory.split('\n');
    for (let index = 0; index < rawLines.length; index++) {
      const line = rawLines[index].trim();
      if (line.length === 0) {
        continue;
      }
      const fields: string[] = line.split(FIELD_SEPARATOR).map((item: string): string => item.trim());
      const name: string = fields.length > 0 ? fields[0] : '';
      if (name.length === 0) {
        continue;
      }
      const aliasRaw: string = fields.length > 1 ? fields[1] : '';
      const aliases: string[] = aliasRaw.length === 0 ? [] : aliasRaw.split(ALIAS_SEPARATOR)
        .map((item: string): string => item.trim())
        .filter((item: string): boolean => item.length > 0);
      result.push({
        name: name,
        aliases: aliases,
        relation: fields.length > 2 ? fields[2] : '',
        pool: fields.length > 3 ? fields[3] : '',
      });
    }
    return result;
  }

  /**
   * 把一行渲染回记忆文本。
   *
   * 上游 `render`（`CastMemoryMirror.kt:49-54`）：`主名｜别名（顿号连接）｜关系`，池非空时再追加一栏。
   * 池为空就不写第四栏 —— 写了空栏会在表里显示一个空字段。
   */
  static render(line: CastMemoryLine): string {
    let text: string = `${line.name}｜${line.aliases.join('、')}｜${line.relation}`;
    if (line.pool.trim().length > 0) {
      text += `｜${line.pool}`;
    }
    return text;
  }

  /**
   * 把 [memory] 里主名等于 [line.name] 的那一行**原地**换成 [line]；没有就追加到末尾。
   *
   * 上游 `replaceLine`（`CastMemoryMirror.kt:82-88`）。原地而不是删了再加：这一表的顺序就是用户在悬浮窗里
   * 看到的顺序，每次在人物页改个人就把他挪到最底下，等于改一次乱一次。
   */
  static replaceLine(memory: string, line: CastMemoryLine): string {
    const rendered: string = CastMemoryMirror.render(line);
    const lines: string[] = memory.split('\n')
      .map((item: string): string => item.trim())
      .filter((item: string): boolean => item.length > 0);
    let at: number = -1;
    for (let index = 0; index < lines.length; index++) {
      const first: string = lines[index].split(FIELD_SEPARATOR)[0].trim();
      if (first === line.name) {
        at = index;
        break;
      }
    }
    if (at >= 0) {
      lines[at] = rendered;
    } else {
      lines.push(rendered);
    }
    return lines.join('\n');
  }

  // ===== 方向二：档案 → 记忆 =====

  /**
   * 档案 → 记忆：用户在人物详情页存过的内容就是这一行的最终口径，整行替换。
   *
   * 上游 `applyProfileToMemory`（`CastMemoryMirror.kt:399-414`）四步：
   * ① 主名或书为空直接返回（空主名写进去等于往表里加一行空行）；
   * ② 先在凭据里记一笔「这条档案被用户改过」，并把 AI 曾经写过的别名/简介清空
   * （否则下一趟分配会把用户改掉的旧值当成 AI 的成果又写回来）；
   * ③ 这本书没有记忆行就到此为止 —— 没有记忆表可改，等 AI 下一趟自己建；
   * ④ 整行替换，内容没变就不写库。
   */
  static async applyProfileToMemory(
    context: Context, bookUrl: string, profile: BookCharacterProfile): Promise<void> {
    await CastMemoryMirror.withMemoryLock(async (): Promise<void> => {
      if (bookUrl.length === 0 || profile.name.trim().length === 0) {
        return;
      }
      await CastMemoryMirror.markProfileEdited(context, bookUrl, profile.id, true);
      const row: BookCastMemory | undefined = await BookCastMemoryDao.get(context, bookUrl);
      if (row === undefined) {
        return;
      }
      const aliases: string[] = jsonArrayToList(profile.aliasesJson)
        .map((item: string): string => item.trim());
      const pool: string = VoicePoolStore.poolNameOrEmpty(profile.voiceAgeBand);
      const next: string = CastMemoryMirror.replaceLine(row.memory, {
        name: profile.name.trim(),
        aliases: aliases,
        relation: profile.summary,
        pool: pool,
      });
      if (next === row.memory) {
        return;
      }
      await BookCastMemoryDao.upsert(context, {
        bookUrl: bookUrl,
        memory: next,
        updatedAt: Date.now(),
      });
    });
  }

  // ===== 来源凭据（ledger） =====

  /**
   * 读一本书的来源凭据，按 `profileId` 索引。
   *
   * 上游 `AiCastPresetStore.identityOwnership`（`AiCastPresetStore.kt:513-515`）：把 prefs 里的 JSON 数组
   * 解析成 `profileId -> 凭据`。按稳定档案 id 记来源，改名不会丢掉用户编辑记录。
   * 解析失败按「没有凭据」处理：凭据丢了只影响 AI 是否覆盖别名，不该让保存整条失败。
   */
  static async identityOwnership(
    context: Context, bookUrl: string): Promise<Map<string, CastIdentityOwnership>> {
    const result: Map<string, CastIdentityOwnership> = new Map<string, CastIdentityOwnership>();
    if (bookUrl.length === 0) {
      return result;
    }
    const store: preferences.Preferences = await CastMemoryMirror.prefs(context);
    const raw: string = await store.get(`${LEDGER_KEY_PREFIX}${bookUrl}`, '') as string;
    if (raw.length === 0) {
      return result;
    }
    let parsed: Object;
    try {
      parsed = JSON.parse(raw) as Object;
    } catch (error) {
      console.error(`角色记忆凭据解析失败：${error instanceof Error ? error.message : String(error)}`);
      return result;
    }
    if (!Array.isArray(parsed)) {
      return result;
    }
    const items: Object[] = parsed as Object[];
    for (let index = 0; index < items.length; index++) {
      const record: Record<string, Object> = items[index] as Record<string, Object>;
      const profileId: string = CastMemoryMirror.textOf(record['profileId']);
      if (profileId.length === 0) {
        continue;
      }
      const aliases: string[] = [];
      const aliasRaw: Object = record['aliases'];
      if (Array.isArray(aliasRaw)) {
        const aliasItems: Object[] = aliasRaw as Object[];
        for (let aliasIndex = 0; aliasIndex < aliasItems.length; aliasIndex++) {
          const alias: string = CastMemoryMirror.textOf(aliasItems[aliasIndex]);
          if (alias.length > 0) {
            aliases.push(alias);
          }
        }
      }
      result.set(profileId, {
        profileId: profileId,
        aliases: aliases,
        summary: CastMemoryMirror.textOf(record['summary']),
        userEdited: record['userEdited'] === true,
        aiCreated: record['aiCreated'] === true,
      });
    }
    return result;
  }

  /** 写回一本书的来源凭据。上游 `AiCastPresetStore.saveIdentityOwnership`（`AiCastPresetStore.kt:517-519`）。 */
  static async saveIdentityOwnership(
    context: Context, bookUrl: string, ledger: Map<string, CastIdentityOwnership>): Promise<void> {
    if (bookUrl.length === 0) {
      return;
    }
    const list: CastIdentityOwnership[] = [];
    ledger.forEach((value: CastIdentityOwnership): void => {
      list.push(value);
    });
    const store: preferences.Preferences = await CastMemoryMirror.prefs(context);
    await store.put(`${LEDGER_KEY_PREFIX}${bookUrl}`, JSON.stringify(list));
    await store.flush();
  }

  /**
   * 记一笔「这条档案被用户改过」。
   *
   * 上游 `AiCastPresetStore.markProfileEdited`（`AiCastPresetStore.kt:521-530`）：
   * - `identityEdited = true`（用户在人物页改过别名或简介）→ 把 AI 写过的别名与简介清空，
   *   下一趟分配就不会拿旧值覆盖用户的改动；
   * - `identityEdited = false`（只改了名字或池）→ 保留 AI 写过的别名与简介；
   * - 两种情况都置 `userEdited = true`，`aiCreated` 沿用原值（AI 创建资格只由创建入口授予）。
   */
  static async markProfileEdited(
    context: Context, bookUrl: string, profileId: string, identityEdited: boolean): Promise<void> {
    const ledger: Map<string, CastIdentityOwnership> = await CastMemoryMirror.identityOwnership(context, bookUrl);
    const previous: CastIdentityOwnership = ledger.get(profileId) ?? emptyIdentityOwnership(profileId);
    ledger.set(profileId, {
      profileId: profileId,
      aliases: identityEdited ? [] : previous.aliases,
      summary: identityEdited ? '' : previous.summary,
      userEdited: true,
      aiCreated: previous.aiCreated,
    });
    await CastMemoryMirror.saveIdentityOwnership(context, bookUrl, ledger);
  }

  // ===== 内部工具 =====

  /** 缓存偏好库句柄；首次调用时打开 `ai_cast` 库（上游 `prefs()` 的本地形态）。 */
  private static async prefs(context: Context): Promise<preferences.Preferences> {
    const cached: preferences.Preferences | undefined = CastMemoryMirror.prefsStore;
    if (cached !== undefined) {
      return cached;
    }
    const store: preferences.Preferences = await preferences.getPreferences(context, CAST_PREFS_NAME);
    CastMemoryMirror.prefsStore = store;
    return store;
  }

  /** JSON 值取字符串：非字符串（undefined / 数字 / 对象）一律当空串。 */
  private static textOf(value: Object | undefined): string {
    return typeof value === 'string' ? value as string : '';
  }
}
