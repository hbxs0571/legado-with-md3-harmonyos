/**
 * 划词动作（复制/分享/浏览器/朗读/书签）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Book } from '../../../model/Book';
import { BookChapter } from '../../../model/Book';
import { SelectionSpeaker } from '../../../readaloud/SelectionSpeaker';
import { Strings } from '../../../lib/Strings';
import { WantLauncher } from '../../../lib/WantLauncher';
import { appContainer } from '../../../di/AppContainer';
import { chapterPosition } from '../navigation/ReaderPageIdentity';
import { pasteboard } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { sharePlainText } from '../../../lib/SystemShare';

/** ReaderSelectionActionController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderSelectionActionHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getReadUrlInBrowser(): boolean;
  getOnAddBookmark(): (chapterPosition: number, pageText: string) => void;
  setOnAddBookmark(next: (chapterPosition: number, pageText: string) => void): void;
  getOnOpenWebPage(): (url: string) => void;
  setOnOpenWebPage(next: (url: string) => void): void;
  getOnReadUrlInBrowserChange(): (enabled: boolean) => void;
  setOnReadUrlInBrowserChange(next: (enabled: boolean) => void): void;
  getOnUnavailableAction(): (message: string) => void;
  setOnUnavailableAction(next: (message: string) => void): void;
  getPendingMarkingStart(): number;
  setPendingMarkingStart(next: number): void;
  getPendingMarkingText(): string;
  setPendingMarkingText(next: string): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  getChapterIndex(): number;
}

/** 划词动作（复制/分享/浏览器/朗读/书签） 逻辑。构造时接管宿主引用。 */
export class ReaderSelectionActionController {
  private host: ReaderSelectionActionHost;

  constructor(host: ReaderSelectionActionHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get readUrlInBrowser(): boolean {
    return this.host.getReadUrlInBrowser();
  }

  get onAddBookmark(): (chapterPosition: number, pageText: string) => void {
    return this.host.getOnAddBookmark();
  }

  set onAddBookmark(next: (chapterPosition: number, pageText: string) => void) {
    this.host.setOnAddBookmark(next);
  }

  get onOpenWebPage(): (url: string) => void {
    return this.host.getOnOpenWebPage();
  }

  set onOpenWebPage(next: (url: string) => void) {
    this.host.setOnOpenWebPage(next);
  }

  get onReadUrlInBrowserChange(): (enabled: boolean) => void {
    return this.host.getOnReadUrlInBrowserChange();
  }

  set onReadUrlInBrowserChange(next: (enabled: boolean) => void) {
    this.host.setOnReadUrlInBrowserChange(next);
  }

  get onUnavailableAction(): (message: string) => void {
    return this.host.getOnUnavailableAction();
  }

  set onUnavailableAction(next: (message: string) => void) {
    this.host.setOnUnavailableAction(next);
  }

  get pendingMarkingStart(): number {
    return this.host.getPendingMarkingStart();
  }

  set pendingMarkingStart(next: number) {
    this.host.setPendingMarkingStart(next);
  }

  get pendingMarkingText(): string {
    return this.host.getPendingMarkingText();
  }

  set pendingMarkingText(next: string) {
    this.host.setPendingMarkingText(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /** 当前选中的正文文本；与 copyCurrentSelection 同源，取不到就是空串。 */
  selectedText(): string {
    return this.pendingMarkingText;
  }

  /**
   * :214 划词分享。对齐上游 `utils/ContextExtensions.kt:298-308` 的 `Context.share(text, title)`：
   * `ACTION_SEND` + `EXTRA_SUBJECT(标题)` + `EXTRA_TEXT(正文)` + `type="text/plain"`，外面包
   * `Intent.createChooser`。**`createChooser` 的语义是「让用户从系统枚举出的接收方里挑一个」**，
   * 鸿蒙的对等物是 Share Kit 的 `systemShare.ShareController.show()`（面板内容由系统枚举，
   * 不是应用内固定表），见 `lib/SystemShare.ets`。
   * 面板弹不出来时才降级复制到剪贴板，并明确告知（不静默失败）。
   */
  shareSelection(): void {
    const text = this.selectedText();
    if (text.length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
    if (context !== undefined) {
      sharePlainText(context, text, Strings.get('share')).then((shown: boolean) => {
        if (!shown) {
          this.copySelectionFallback(text);
        }
      });
      return;
    }
    this.copySelectionFallback(text);
  }

  /** 划词分享降级：写剪贴板并明确告知。 */
  copySelectionFallback(text: string): void {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      this.onUnavailableAction('已复制选中文字');
    }).catch(() => {
      this.onUnavailableAction('分享失败，剪贴板不可用');
    });
  }

  /**
   * 上游 `ReadBookViewModel.kt:2533-2561` 的 `openChapterUrl`：点章名打开当前章的源网页。
   * 本地在线书的 `BookChapter.url` 已经是绝对地址（`WebBookService.ets:239` 经
   * `BookUrlResolver.resolve` 解析），取不到就退回目录页 / 正文地址 / 书源地址。
   * `readUrlInBrowser` 为真走系统浏览器（`context.openUrl`），为假交上层内置 WebView
   * （上游 `ReadBookEffect.OpenWebView` → `MainRouteWebView`，本地对应 `SourceWebPage`）。
   */
  openChapterUrl(): void {
    // 上游第一句就是 `if (ReadBook.isLocalBook) return`：本地书没有源网页。
    if (this.book.isLocal) {
      return;
    }
    const chapters = appContainer().book.cachedChapters(this.book);
    const index = this.getChapterIndex();
    let target = index >= 0 && index < chapters.length ? chapters[index].url : '';
    if (!WantLauncher.isHttpUrl(target)) {
      const candidates: string[] = [this.book.tocUrl ?? '', this.book.contentPath ?? '',
        this.book.origin ?? ''];
      target = '';
      for (const candidate of candidates) {
        if (WantLauncher.isHttpUrl(candidate)) {
          target = candidate;
          break;
        }
      }
    }
    if (target.length === 0) {
      this.onUnavailableAction('这本书没有可打开的源网页');
      return;
    }
    if (this.readUrlInBrowser) {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
      WantLauncher.openUrl(context, target).then((opened: boolean) => {
        if (!opened) {
          this.onUnavailableAction('没有应用可以打开该链接');
        }
      });
      return;
    }
    this.onOpenWebPage(target);
  }

  /** 上游 `ReadBookViewModel.kt:2579-2593` 的 `toggleReadUrlInBrowser`：长按章名切换打开方式。 */
  toggleReadUrlInBrowser(): void {
    const next = !this.readUrlInBrowser;
    this.onReadUrlInBrowserChange(next);
    this.onUnavailableAction(next ? '已切换为浏览器打开' : Strings.get('open_by_webview'));
  }

  openSelectionInBrowser(): void {
    const text = this.selectedText().trim();
    if (text.length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
    // 上游 ReadBookController.kt:2270-2285 是二分支：选中文本本身是绝对 URL
    // （`selectedText.isAbsUrl()`，大小写不敏感）就 ACTION_VIEW 打开它；
    // 否则一律 ACTION_WEB_SEARCH + SearchManager.QUERY 交给系统搜索器。
    // 注意上游判的是「整段选中文本是不是 URL」，不是「文本里有没有链接」。
    if (WantLauncher.isHttpUrl(text)) {
      WantLauncher.openUrl(context, text).then((opened: boolean) => {
        if (!opened) {
          this.onUnavailableAction('没有应用可以打开该链接');
        }
      });
      return;
    }
    WantLauncher.openSearch(context, text).then((opened: boolean) => {
      if (opened) {
        return;
      }
      // 系统没有声明 ohos.want.action.search 的接收方时退回搜索引擎网页，
      // 保证点击一定有可感知结果（上游此时会 toast 系统异常信息）。
      WantLauncher.openUrl(context, `https://www.bing.com/search?q=${encodeURIComponent(text)}`)
        .then((fallback: boolean) => {
          if (!fallback) {
            this.onUnavailableAction('没有应用可以打开该链接');
          }
        });
    });
  }

  /**
   * :111 划词「朗读」：只念选中的文字，不动朗读状态机。
   *
   * 上游链路：`ReadBookController.kt:2036-2042` 发 `TextActionAloud(selectedText, composeSelection?.bodyStart)`
   * → `ReadBookViewModel.kt:1496-1506` 按 `readAloudSettingsRepository.currentSettings.contentSelectSpeakMode`
   * 分支：该值为 1 且 chapterPosition 非空才走「从位置起念整章」，否则一律走
   * `ReadBookEffect.TextActionSpeak(选中文本)`。
   *
   * 该键上游恒为 0：默认值在 `ReadAloudSettings.kt:105 val contentSelectSpeakMode: Int = 0`，
   * 全仓除 `ReadConfig.kt:103` 的只读 getter 与 `ReadBookViewModel.kt:1497` 的消费外，
   * 没有任何设置 UI 写入 `PreferKey.contentSelectSpeakMod`（`constant/PreferKey.kt:291`），
   * 所以实际行为永远是「只念选中文字」——由独立的 `help/TTS.kt` 实例播报，
   * 不点亮朗读胶囊、不上报朗读区间、不进朗读状态机。
   *
   * 本地照此实现：走 `SelectionSpeaker`（对齐 `help/TTS.kt`），不调 `onReadAloudFromPosition`。
   */
  readAloudFromSelection(): void {
    if (this.selectedText().length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    // 再点一次即停止（上游 TTS 是同一实例，QUEUE_FLUSH 会顶掉上一次的队列）。
    if (SelectionSpeaker.getInstance().isSpeaking()) {
      SelectionSpeaker.getInstance().stop();
      return;
    }
    SelectionSpeaker.getInstance().speak(this.selectedText());
  }

  /** 复制当前选区。对齐上游 R.id.menu_copy：直接写系统剪贴板。 */
  async copyCurrentSelection(): Promise<void> {
    const text = this.pendingMarkingText;
    if (text.length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.onUnavailableAction('已复制');
    } catch (error) {
      console.error(`[ReaderPage] 写入剪贴板失败: ${error}`);
      this.onUnavailableAction('复制失败，请重试');
    }
  }

  /**
   * 用当前选区加书签。
   * 对齐上游 ReadBookController.kt:2046-2051 R.id.menu_bookmark：以选区起点为 chapterPos、
   * 选区文字为 bookText 新建书签，随后打开书签编辑面板（上游同样走 TextActionBookmark → openEditor）。
   */
  bookmarkCurrentSelection(): void {
    const start = this.pendingMarkingStart;
    const text = this.pendingMarkingText;
    if (start < 0 || text.length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    this.onAddBookmark(start, text);
  }
}
