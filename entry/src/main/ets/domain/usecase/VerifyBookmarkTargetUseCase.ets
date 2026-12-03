/**
 * 书签/笔记跳转前的定位校验（上游 `domain/usecase/VerifyBookmarkTargetUseCase.kt`，49 行）。
 *
 * 上游语义逐条对齐：
 * - 判别联合 `BookmarkTargetVerdict` 三态：`Match` / `SourceChanged(storedBookUrl)` / `TitleMismatch`。
 * - `verify(currentBookUrl, targetChapterTitle: String?, storedBookUrl, storedChapterName)`：
 *   ①`storedBookUrl` 非空且 ≠ `currentBookUrl` → `SourceChanged`；
 *   ②`targetChapterTitle != null && storedChapterName` 非空且 ≠ 目标标题 → `TitleMismatch`；
 *   ③否则 `Match`。
 *
 * 换源后 `bookUrl` 会变、目录会重排，书签/笔记里的 `chapterIndex`/`chapterPos` 是创建时
 * 那个源的坐标，直接跳会落到别的章。**源校验优先于标题校验**：源都换了，标题对不对上
 * 已经不重要，提示语也该说「这本书换过源」而不是「章节名对不上」。
 */
export const BOOKMARK_VERDICT_MATCH: string = 'match';
export const BOOKMARK_VERDICT_SOURCE_CHANGED: string = 'sourceChanged';
export const BOOKMARK_VERDICT_TITLE_MISMATCH: string = 'titleMismatch';

/** 校验结果（上游 `BookmarkTargetVerdict` 判别联合）。 */
export interface BookmarkTargetVerdict {
  /** `match` / `sourceChanged` / `titleMismatch`，对应上面三个常量。 */
  kind: string;
  /** 仅 `sourceChanged` 时有值：创建时的源指纹，用于提示文案。 */
  storedBookUrl: string;
}

export function bookmarkTargetMatch(): BookmarkTargetVerdict {
  return { kind: BOOKMARK_VERDICT_MATCH, storedBookUrl: '' };
}

export function bookmarkTargetSourceChanged(storedBookUrl: string): BookmarkTargetVerdict {
  return { kind: BOOKMARK_VERDICT_SOURCE_CHANGED, storedBookUrl: storedBookUrl };
}

export function bookmarkTargetTitleMismatch(): BookmarkTargetVerdict {
  return { kind: BOOKMARK_VERDICT_TITLE_MISMATCH, storedBookUrl: '' };
}

export class VerifyBookmarkTargetUseCase {

  /**
   * @param currentBookUrl 当前书源（当前书行 url）
   * @param targetChapterTitle 当前目录里目标章节的标题；拿不到（index 越界/目录未加载）传 undefined 跳过标题校验
   * @param storedBookUrl 创建时的源指纹；旧数据为空串 → 跳过源校验
   * @param storedChapterName 创建时的章节标题；为空串 → 跳过标题校验
   */
  verify(currentBookUrl: string, targetChapterTitle: string | undefined,
    storedBookUrl: string, storedChapterName: string): BookmarkTargetVerdict {
    if (storedBookUrl.trim().length > 0 && storedBookUrl !== currentBookUrl) {
      return bookmarkTargetSourceChanged(storedBookUrl);
    }
    if (targetChapterTitle !== undefined &&
      storedChapterName.trim().length > 0 &&
      storedChapterName !== targetChapterTitle) {
      return bookmarkTargetTitleMismatch();
    }
    return bookmarkTargetMatch();
  }
}
