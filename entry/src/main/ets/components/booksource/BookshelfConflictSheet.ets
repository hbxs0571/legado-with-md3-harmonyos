// 加入书架时「疑似重复」的处理面板。
//
// 对齐上游 `ui/widget/components/conflict/BookshelfConflictSheet.kt`（246 行）与
// `domain/model/BookshelfConflict.kt`：
// - 卡片点击 → 打开书架已有作品的详情页；
// - 多个候选时用单选决定「对哪一本」执行操作，默认选中第一本（上游按最近阅读时间倒序排好）；
// - 底部「共存 / 迁移」复用换源的携带数据选项，右上角齿轮单独打开选项面板。
//
// 选项面板直接复用 `ChangeSourceMigrationOptionsSheet`：上游 `BookshelfConflictSheet.kt:182` 调的就是
// 那个公共 composable（`title = bookshelf_conflict_options_title`「要携带的数据」、`showDeleteDownloaded = false`，
// 因为共存场景两本书都留在书架，删缓存没有意义）。
import { Book } from '../../model/Book';
import { ChangeSourceMigrationOptions, defaultMigrationOptions } from '../../domain/usecase/ChangeSourceSearchUseCase';
import { ChangeSourceMigrationOptionsSheet } from './ChangeSourceMigrationOptionsSheet';
import { BookCover } from '../BookCover';
import { AppGlyph } from '../AppGlyph';
import {
  BODY_SMALL,
  LABEL_LARGE,
  LABEL_MEDIUM,
  LABEL_SMALL_EMPHASIZED,
  TITLE_SMALL
} from '../typography/TypographyTokens';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../UiTokens';

// 数据模型已迁到领域层（`domain/model/BookshelfConflict.ets`），这里 import 后再转出：
// `export { X } from ...` 只做转发、不会把 X 引入本文件作用域，本文件自身也要用。
import { BookshelfConflict, ConflictBookSummary } from '../../domain/model/BookshelfConflict';
import { Strings } from '../../lib/Strings';
import { UiStateStore, UiStateValue } from '../../lib/UiStateStore';
export { BookshelfConflict, ConflictBookSummary };

/**
 * 冲突面板界面态的持久化命名空间（批11f）。
 *
 * 上游 `ui/widget/components/conflict/BookshelfConflictSheet.kt` 三条 `rememberSaveable`：
 * `:97 options`（带 `stateKey` + `ChangeSourceMigrationOptionsSaver`）、`:100 showOptions`（无 key）、
 * `:101 selectedBookUrl`（带 `stateKey`）。只有无 key 的 `showOptions` 需要跨重建存活——
 * 另外两条带 key，换一本冲突书就重置，本地每次新挂载本就回默认值，行为一致。
 */
const CONFLICT_UI_NAMESPACE: string = 'bookshelfConflict';

/** 「书架里已有的同作品」卡片，对齐上游 `ConflictBookCard`。 */
@Component
export struct ConflictBookCard {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  /** 面板内卡片底色。上游 `onSheetContent` 派生自 `surface`（`ThemeColorSchemeOverride.kt:78`）。 */
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#F5F6F8';

  @Prop summary: ConflictBookSummary = new ConflictBookSummary();

  onOpenBook: (summary: ConflictBookSummary) => void = () => {};

  /** 上游 `all_chapter_num`「共 %1$d 章」。 */
  private chapterLabel(): string {
    return `共 ${this.summary.totalChapterNum} 章`;
  }

  build() {
    Row() {
      if (this.summary.displayCover().length > 0) {
        Image(this.summary.displayCover())
          .width(52)
          .aspectRatio(5 / 7)
          .borderRadius(4)
          .objectFit(ImageFit.Cover)
          .alt($r('app.media.transparent_pixel'))
      } else {
        Column() {
          AppGlyph({ name: 'book', glyphSize: 20, tint: this.themeColorAccent })
        }
        .width(52)
        .aspectRatio(5 / 7)
        .borderRadius(4)
        .backgroundColor(this.themeColorOnSheetContent)
        .justifyContent(FlexAlign.Center)
      }
      Column() {
        Text(this.summary.name)
          .fontSize(TITLE_SMALL)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.summary.author.length > 0) {
          Text(this.summary.author)
            .fontSize(LABEL_LARGE)
            .fontColor(this.themeColorTextPrimary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 2 })
        }
        Text(this.summary.sourceName)
          .fontSize(LABEL_MEDIUM)
          .fontColor(this.themeColorAccent)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ top: 2 })
        Text(this.chapterLabel())
          .fontSize(LABEL_SMALL_EMPHASIZED)
          .fontColor(this.themeColorTextSecondary)
          .maxLines(1)
          .width('100%')
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: SPACE_12 })
    }
    .width('100%')
    .padding(SPACE_12)
    .backgroundColor(this.themeColorOnSheetContent)
    .borderRadius(12)
    .onClick(() => { this.onOpenBook(this.summary); })
  }
}

/** 单选圆点（本地没有 `AppRadioButton`，按 M3 单选钮的尺寸自绘：外圈 20、内点 10）。 */
@Component
struct ConflictRadio {
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';

  @Prop selected: boolean = false;

  onPick: () => void = () => {};

  build() {
    Column() {
      if (this.selected) {
        Column()
          .width(10)
          .height(10)
          .borderRadius(5)
          .backgroundColor(this.themeColorAccent)
      }
    }
    .width(20)
    .height(20)
    .borderRadius(10)
    .border({ width: 2, color: this.selected ? this.themeColorAccent : this.themeColorOutlineVariant })
    .justifyContent(FlexAlign.Center)
    .accessibilityText(this.selected ? Strings.get('a11y_selected') : Strings.get('a11y_not_selected'))
    .onClick(() => { this.onPick(); })
  }
}

@Component
export struct BookshelfConflictSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';

  /** 空对象表示没有冲突（面板不出现）。 */
  @Prop conflict: BookshelfConflict = new BookshelfConflict();
  @Prop isResolving: boolean = false;

  onDismissRequest: () => void = () => {};
  onOpenExistingBook: (summary: ConflictBookSummary) => void = () => {};
  onCoexist: (existingBookUrl: string, options: ChangeSourceMigrationOptions) => void =
    (_url: string, _options: ChangeSourceMigrationOptions) => {};
  onMigrate: (existingBookUrl: string, options: ChangeSourceMigrationOptions) => void =
    (_url: string, _options: ChangeSourceMigrationOptions) => {};

  @State private options: ChangeSourceMigrationOptions = defaultMigrationOptions();
  @State private showOptions: boolean = false;
  @State private selectedBookUrl: string = '';

  /**
   * 批11f：恢复上游 `BookshelfConflictSheet.kt:100` 的 `showOptions`（`rememberSaveable`，无 key）。
   *
   * 上游同文件还有两条：`:97 options`（带 `stateKey` + 自定义 Saver）与 `:101 selectedBookUrl`
   * （带 `stateKey`）——都随「换了一本冲突书」重置，属面板内重置语义，本地 `:161` / `:163`
   * 也在每次新挂载时回默认值，行为一致，故不落盘。
   * 本组件是 `if (bookshelfConflict !== undefined)` 条件挂载的（`SearchPage.ets:2288`、
   * `ExploreShowPage.ets:1445`），所以 `aboutToAppear` / `aboutToDisappear` 恰好成对。
   */
  aboutToAppear(): void {
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.showOptions = UiStateStore.getBoolean(CONFLICT_UI_NAMESPACE, 'showOptions', false);
  }

  aboutToDisappear(): void {
    const values = new Map<string, UiStateValue>();
    values.set('showOptions', this.showOptions);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, CONFLICT_UI_NAMESPACE, values);
  }

  /** 上游 `target = candidates.firstOrNull { it.bookUrl == selectedBookUrl } ?: candidates.first()`。 */
  private target(): ConflictBookSummary {
    const candidates = this.conflict.candidates;
    if (candidates.length === 0) { return new ConflictBookSummary(); }
    for (const candidate of candidates) {
      if (candidate.bookUrl === this.selectedBookUrl) { return candidate; }
    }
    return candidates[0];
  }

  private hasConflict(): boolean {
    return this.conflict.candidates.length > 0;
  }

  /**
   * 选项面板。
   *
   * 对齐上游 `BookshelfConflictSheet.kt:182-188`：
   * `ChangeSourceMigrationOptionsSheet(show = showOptions && conflict != null,
   *   title = stringResource(R.string.bookshelf_conflict_options_title),
   *   initialOptions = options, showDeleteDownloaded = false, onConfirm = { options = it; showOptions = false })`。
   * `showDeleteDownloaded = false` 的理由见上游注释：「共存场景两本书都留在书架，删缓存没有意义」。
   */
  @Builder
  OptionsPanel() {
    ChangeSourceMigrationOptionsSheet({
      title: Strings.get('bookshelf_conflict_options_title'),
      subtitle: '',
      showDeleteDownloaded: false,
      initialOptions: this.options,
      onDismissRequest: () => { this.showOptions = false; },
      onConfirm: (options: ChangeSourceMigrationOptions) => {
        this.options = options;
        this.showOptions = false;
      }
    })
  }

  build() {
    Column() {
      Row() {
        Text(Strings.get('bookshelf_conflict_title'))
          .fontSize(TITLE_SMALL)
          .fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Row() {
          AppGlyph({ name: 'settings', glyphSize: 20, tint: this.themeColorTextSecondary })
        }
        .padding({ left: SPACE_12, right: SPACE_4 })
        .accessibilityText(Strings.get('setting'))
        .onClick(() => { this.showOptions = true; })
      }
      .width('100%')
      .margin({ bottom: SPACE_8 })

      if (this.hasConflict()) {
        Text(Strings.get('bookshelf_conflict_existing_title'))
          .fontSize(TITLE_SMALL)
          .fontColor(this.themeColorTextPrimary)
          .width('100%')
        Text(Strings.get('bookshelf_conflict_open_hint'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
          .width('100%')

        List() {
          ForEach(this.conflict.candidates, (candidate: ConflictBookSummary) => {
            ListItem() {
              Row() {
                if (this.conflict.candidates.length > 1) {
                  ConflictRadio({
                    selected: candidate.bookUrl === this.target().bookUrl,
                    onPick: () => { this.selectedBookUrl = candidate.bookUrl; }
                  })
                  .margin({ right: SPACE_4 })
                }
                Column() {
                  ConflictBookCard({
                    summary: candidate,
                    onOpenBook: (summary: ConflictBookSummary) => {
                      this.onOpenExistingBook(summary);
                    }
                  })
                }
                .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              .margin({ bottom: SPACE_8 })
            }
          }, (candidate: ConflictBookSummary) => candidate.bookUrl)
        }
        .width('100%')
        .constraintSize({ maxHeight: 320 })
        .scrollBar(BarState.Off)
        .margin({ top: SPACE_8 })

        Text(Strings.get('bookshelf_conflict_actions_hint'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
          .width('100%')
          .margin({ top: SPACE_12 })

        if (this.isResolving) {
          Row() {
            LoadingProgress().width(28).height(28).color(this.themeColorAccent)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ top: SPACE_8 })
        } else {
          Row() {
            Text(Strings.get('bookshelf_conflict_coexist'))
              .fontSize(LABEL_LARGE)
              .fontColor(this.themeColorTextPrimary)
              .textAlign(TextAlign.Center)
              .constraintSize({ minWidth: 88 })
              .padding({ left: SPACE_16, right: SPACE_16, top: 10, bottom: 10 })
              .backgroundColor(this.themeColorSurfaceTertiary)
              .borderRadius(10)
              .onClick(() => { this.onCoexist(this.target().bookUrl, this.options); })
            Text(Strings.get('bookshelf_conflict_migrate'))
              .fontSize(LABEL_LARGE)
              .fontColor(this.themeColorOnPrimary)
              .textAlign(TextAlign.Center)
              .constraintSize({ minWidth: 88 })
              .padding({ left: SPACE_16, right: SPACE_16, top: 10, bottom: 10 })
              .backgroundColor(this.themeColorAccent)
              .borderRadius(10)
              .margin({ left: SPACE_12 })
              .onClick(() => { this.onMigrate(this.target().bookUrl, this.options); })
          }
          .width('100%')
          .justifyContent(FlexAlign.End)
          .margin({ top: SPACE_8 })
        }
      }
    }
    .width('100%')
    .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_16, bottom: SPACE_12 })
    .alignItems(HorizontalAlign.Start)
    .bindSheet(this.showOptions && this.hasConflict(), this.OptionsPanel(), {
      backgroundColor: this.themeColorSurfaceTertiary,
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      onDisappear: () => { this.showOptions = false; }
    })
  }
}
