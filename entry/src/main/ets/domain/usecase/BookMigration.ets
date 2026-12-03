/**
 * 换源/加书时的书籍数据迁移（上游 `domain/usecase/BookMigration.kt`，117 行）。
 *
 * 上游把这段抽成两个 `internal fun`，是为了让**换源、批量换源、加入书架三个入口共用同一份实现**，
 * 保证「同一组开关在三个入口下含义一致」。本地此前只把换源那一份写在 `pages/Index.ets` 的
 * `applyChangeSource` 里，加书路径没有等价物、共存分支完全缺失，所以这里按上游抽出来。
 *
 * `migrateInto(source, target, chapters, options)`：
 * 只搬运 `options` 勾选的部分，未勾选的字段由 `target` 自身保持（通常是新源刚解析出来的值）。
 *
 * **与上游签名的一处差异**：上游 `Book.migrateTo` 还要传 `defaultReplaceEnabled` 与
 * `chineseConverterType`，因为它的 `getDisplayTitle(rules, useReplace, type)` 是静态函数、拿不到
 * 全局配置。本地 `replaceRule.applyTitle(book, title)` 自己就会读全局默认开关与简繁类型，
 * 再传一遍等于算两遍，故不收这两个参数。但**判「这本书要不要走替换规则」看的是 `source`（旧书）**，
 * 与上游 `newBook.durChapterTitle = ... getUseReplaceRule(defaultReplaceEnabled) ...` 同口径 ——
 * 此刻 `target` 的 `useReplaceRule` 还是新源的值，用它会问错书。
 * - `totalChapterNum` **无条件**写成 `chapters.length`（目录就是新源的目录）。
 * - `migrateReadingProgress` 且目录非空：用 `getDurChapter` 三档算法重算章节下标并夹到
 *   `[0, chapters.lastIndex]`，标题用 `applyTitle` 重写（替换规则 + 简繁转换），章内位置与
 *   阅读时间沿用旧书；否则回到第 0 章、位置 0、时间取当前。
 * - `canUpdate` / `disableReadRecord` **无条件**搬；`config.fixedType` 时 `type` 也搬；
 *   `wordCount` 只在目标为空时补。
 * - 最后清掉 `updateError` 位（上游 `target.removeType(BookType.updateError)`）——新源刚换过来
 *   不该带着旧源的更新失败标记。
 *
 * `copyMigratableFieldsTo(source, target, options)`：**共存**模式。两本书都留在书架里，所以
 * 搬运只能从已有作品复制到新书、不能反过来改旧书，也**不重算章节数**（新书还没有旧书的目录
 * 对应关系，硬算会得到错的下标）。
 */
import { Book } from '../../model/Book';
import { ChangeSourceMigrationOptions } from './ChangeSourceSearchUseCase';
import { ChapterLike, getDurChapter } from '../../bookSource/ChangeSourceProgress';
import { appContainer } from '../../di/AppContainer';

/** 上游 `Book.totalChapterNum` 在本地是 `chapterCount: string`，这里统一成写字符串。 */
function setChapterCount(target: Book, count: number): void {
  target.chapterCount = String(count);
}

/**
 * 把 `source` 的数据搬进 `target`（换源、批量换源、加入书架共用）。
 *
 * @param chapters 目标书籍的目录（只需 title），用于按章节重算阅读进度
 * @returns 同一个 `target` 引用（上游是原地改），便于链式调用
 */
export function migrateInto(source: Book, target: Book, chapters: ChapterLike[],
  options: ChangeSourceMigrationOptions): Book {
  setChapterCount(target, chapters.length);

  if (options.migrateProgress && chapters.length > 0) {
    const oldCount: number = Number.parseInt(source.chapterCount ?? '', 10) || chapters.length;
    const oldIndex: number = source.chapterIndex ?? 0;
    const computed: number = getDurChapter(oldIndex, source.lastChapter, chapters, oldCount);
    const safeIndex: number = Math.max(0, Math.min(chapters.length - 1, computed));
    target.chapterIndex = safeIndex;
    // 上游 `getDisplayTitle(...)`：替换规则 + 简繁转换都在 `replaceRule.applyTitle` 里。
    // 传 `source` 而不是 `target` —— 判「这本要不要走替换规则」要看旧书的设置（见函数头）。
    target.lastChapter = appContainer().replaceRule.applyTitle(source, chapters[safeIndex].title);
    target.chapterProgress = source.chapterProgress ?? 0;
    target.androidCharacterPosition = source.androidCharacterPosition;
    target.durChapterTime = source.durChapterTime;
  } else {
    target.chapterIndex = 0;
    target.lastChapter = chapters.length > 0
      ? appContainer().replaceRule.applyTitle(source, chapters[0].title) : '';
    target.chapterProgress = 0;
    target.androidCharacterPosition = 0;
    target.durChapterTime = Date.now();
  }

  if (options.migrateGroup) {
    target.groupNames = source.groupNames !== undefined ? source.groupNames.slice(0) : undefined;
    target.groupName = source.groupName;
    target.order = source.order;
  }
  if (options.migrateCover) {
    target.customCoverUri = source.customCoverUri;
  }
  if (options.migrateCategory) {
    target.customTag = source.customTag;
  }
  if (options.migrateRemark) {
    target.customIntro = source.customIntro;
    target.remark = source.remark;
  }
  if (options.migrateAuthor) {
    target.author = source.author;
  }
  // 这三项上游无条件搬运（`BookMigration.kt:65-76`）。
  target.canUpdate = source.canUpdate;
  target.disableReadRecord = source.disableReadRecord;
  // 上游 `if (config.fixedType) target.type = type`：固定类型是「用户在书详情里手动锁死类型」，
  // 锁死后换源也不让新源改掉。
  if (target.fixedType === true) {
    target.type = source.type;
  }
  if (options.migrateReadConfig) {
    target.imageStyle = source.imageStyle;
    target.pageAnim = source.pageAnim;
    target.readSimulating = source.readSimulating;
    target.startDate = source.startDate;
    target.startChapter = source.startChapter;
    target.dailyChapters = source.dailyChapters;
    target.reSegment = source.reSegment;
    target.splitLongChapter = source.splitLongChapter;
    target.delTag = source.delTag;
    target.useReplaceRule = source.useReplaceRule;
    target.reverseToc = source.reverseToc;
    target.charset = source.charset;
    target.mangaScrollMode = source.mangaScrollMode;
    target.webtoonSidePaddingDp = source.webtoonSidePaddingDp;
  }
  if (target.wordCount === undefined || target.wordCount.length === 0) {
    target.wordCount = source.wordCount;
  }
  // 上游 `target.removeType(BookType.updateError)`。
  target.upError = false;
  return target;
}

/**
 * 把 `source` 的可迁移字段复制到 `target`（**共存**模式：两本书都留在书架里）。
 *
 * 与 `migrateInto` 的差别：不重算章节数、不重算阅读进度下标 —— 直接把旧书的进度值抄过去，
 * 因为新书此刻还没有可与旧目录对应的目录。
 */
export function copyMigratableFieldsTo(source: Book, target: Book,
  options: ChangeSourceMigrationOptions): Book {
  if (options.migrateGroup) {
    target.groupNames = source.groupNames !== undefined ? source.groupNames.slice(0) : undefined;
    target.groupName = source.groupName;
  }
  if (options.migrateCover) {
    target.customCoverUri = source.customCoverUri;
  }
  if (options.migrateCategory) {
    target.customTag = source.customTag;
  }
  if (options.migrateRemark) {
    target.customIntro = source.customIntro;
    target.remark = source.remark;
  }
  if (options.migrateAuthor) {
    target.author = source.author;
  }
  if (options.migrateReadConfig) {
    target.imageStyle = source.imageStyle;
    target.pageAnim = source.pageAnim;
    target.readSimulating = source.readSimulating;
    target.startDate = source.startDate;
    target.startChapter = source.startChapter;
    target.dailyChapters = source.dailyChapters;
    target.reSegment = source.reSegment;
    target.splitLongChapter = source.splitLongChapter;
    target.delTag = source.delTag;
    target.useReplaceRule = source.useReplaceRule;
    target.reverseToc = source.reverseToc;
    target.charset = source.charset;
    target.mangaScrollMode = source.mangaScrollMode;
    target.webtoonSidePaddingDp = source.webtoonSidePaddingDp;
  }
  if (options.migrateProgress) {
    target.chapterIndex = source.chapterIndex;
    target.lastChapter = source.lastChapter;
    target.chapterProgress = source.chapterProgress;
    target.androidCharacterPosition = source.androidCharacterPosition;
    target.durChapterTime = source.durChapterTime;
  }
  if (target.wordCount === undefined || target.wordCount.length === 0) {
    target.wordCount = source.wordCount;
  }
  return target;
}
