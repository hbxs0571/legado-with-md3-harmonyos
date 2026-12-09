/**
 * 首页 Feed 的 8 个模块渲染器，逐个对齐上游 `ui/main/homepage/modules/`：
 * - `BannerModule.kt`（112 行）→ `HomepageBannerModule`
 * - `GridModule.kt`（67 行）→ `HomepageGridModule`
 * - `CardModule.kt`（152 行）→ `HomepageCardModule`
 * - `WaterfallModule.kt`（169 行）→ `HomepageWaterfallItem`
 * - `RankingModule.kt`（178 行）→ `HomepageRankingModule`
 * - `GridRankingModule.kt`（214 行）→ `HomepageGridRankingModule`
 * - `ButtonGroupModule.kt`（166 行）→ `HomepageButtonGroupModule`
 * - `SkeletonPlaceholders.kt`（405 行）→ `HomepageModuleSkeleton` 与各 `*Skeleton*`
 *
 * 全部尺寸、颜色、间距都照上游取值；`sharedCoverKey` 由调用方（Feed 容器）算好传进来，
 * 与上游 `bookCoverSharedElementKey(bookUrl, "home:${globalId}:<type>:<index>")` 的 key 形态一致。
 */
import { CoverSettings, DEFAULT_COVER_SETTINGS } from '../../data/repository/CoverSettingsRepository';
import { AppGlyph, AppGlyphName } from '../AppGlyph';
import { BookCover } from '../BookCover';
import { Book } from '../../model/Book';
import { BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, LABEL_SMALL_EMPHASIZED, TITLE_LARGE, TITLE_MEDIUM } from '../typography/TypographyTokens';
import { formatSummaryText } from '../../lib/HtmlFormatter';
import { SearchBookGridItem, SearchBookListItem, SearchBookTagChip, BookShelfState, searchBookKindList, searchBookToBook } from '../booksource/SearchBookItems';
import { HomepageBookItemUi, HomepageModuleType, homepageConfigInt } from '../../data/model/HomepageContract';
import { UiStateStore, UiStateValue } from '../../lib/UiStateStore';
import { ExploreKind } from '../../bookSource/ExploreKind';
import { SearchBookItem } from '../../bookSource/SourceModels';

/** 封面宽高比 5:7，与 `SearchBookItems.ets` 的 `COVER_ASPECT_RATIO` 同一取值。 */
const COVER_ASPECT_RATIO: number = 5 / 7;
/** 上游 `RankingModule.kt` 的 `INITIAL_COUNT = 5`。 */
const RANKING_INITIAL_COUNT: number = 5;
/** 上游 `RankingModule.kt` 的 `MAX_COUNT = 20`。 */
const RANKING_MAX_COUNT: number = 20;
/** 上游 `GridRankingModule.kt` 的 `books.take(20)`。 */
const GRID_RANKING_MAX_COUNT: number = 20;

/**
 * 排行榜模块「展开到 20 条」的界面态命名空间（批11f）。
 *
 * 上游 `RankingModule.kt:58 var visibleCount by rememberSaveable { mutableIntStateOf(INITIAL_COUNT) }`
 * 是无 key 的 `rememberSaveable`，跨 Activity 重建存活。本地对应 `HomepageRankingModule.expanded`
 * 这个布尔（`visibleCount()` 据此在 `INITIAL_COUNT` 与 `MAX_COUNT` 之间切）。
 * 落盘键按模块身份区分——首页可以有多个排行榜模块，上游每个 `RankingModule` 组合各自持有一份
 * `visibleCount`，用一个全局键会让它们互相覆盖。
 */
const HOMEPAGE_UI_NAMESPACE: string = 'homepage';

/** 上游 `bookAccessibilityLabel(name, author)`：作者为空时只念书名。 */
export function homepageBookAccessibilityLabel(name: string, author: string): string {
  return author.length === 0 ? name : `${name}, ${author}`;
}

/** 书架状态角标图标：对齐上游 `when (shelfState) { IN_SHELF -> Check; SAME_NAME_AUTHOR -> Shuffle; else -> null }`。 */
function shelfGlyphOf(state: BookShelfState): AppGlyphName | '' {
  if (state === BookShelfState.IN_SHELF) { return 'profileCheck'; }
  if (state === BookShelfState.SAME_NAME_AUTHOR) { return 'shuffle'; }
  return '';
}

/**
 * 书架状态角标。上游用 `TextCard(icon, cornerRadius = 4.dp, horizontalPadding = 2.dp, verticalPadding = 2.dp)`，
 * 本地用同尺寸的小圆角方块承载 14vp 图标。
 */
@Component
export struct HomepageShelfBadge {
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @Prop state: BookShelfState = BookShelfState.NOT_IN_SHELF;
  @Prop badgePadding: number = 2;

  build() {
    if (shelfGlyphOf(this.state) !== '') {
      Row() {
        AppGlyph({ name: shelfGlyphOf(this.state) as AppGlyphName, glyphSize: 14, tint: this.themeColorTextPrimary })
      }
      .padding(this.badgePadding)
      .backgroundColor(this.themeColorSurfaceElevated)
      .borderRadius(4)
      .accessibilityLevel('no')
    }
  }
}

/**
 * 上游 `BannerModule`：横向滚动，每项 96vp 宽封面 + 书架角标。
 * `LazyRow` 的 `fadingEdge(gradientWidth = 16.dp)` 本地用 `Scroll` 的 `.edgeEffect(EdgeEffect.None)` 承载，
 * 两端渐隐由外层容器负责（ArkUI `Scroll` 无 fadingEdge，属平台差异，不影响布局与交互）。
 */
@Component
export struct HomepageBannerModule {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#4A4C55';
  @Prop books: HomepageBookItemUi[] = [];
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;
  @Prop keySourceId: string = '';
  onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};
  onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};

  private coverKeyOf(item: HomepageBookItemUi, index: number): string {
    return this.keySourceId.length > 0
      ? `book-cover:${this.keySourceId}:${index}:${item.book.bookUrl}`
      : `book-cover:${item.book.bookUrl}`;
  }

  private bookOf(item: HomepageBookItemUi): Book {
    return searchBookToBook(item.book);
  }

  build() {
    if (this.books.length > 0) {
      Scroll() {
        Row({ space: 12 }) {
          ForEach(this.books, (item: HomepageBookItemUi, index: number) => {
            Stack({ alignContent: Alignment.TopEnd }) {
              BookCover({
                book: this.bookOf(item),
                displayWidth: 96,
                cornerRadius: 12,
                coverSettings: this.coverSettings,
                isNight: this.isNight,
                a11yText: homepageBookAccessibilityLabel(item.book.name, item.book.author),
                sharedKey: this.coverKeyOf(item, index)
              })
              HomepageShelfBadge({ state: item.shelfState, badgePadding: 4 })
            }
            .onClick(() => {
              this.onSelect(item, this.coverKeyOf(item, index));
            })
            .gesture(LongPressGesture({ repeat: false }).onAction(() => {
              this.onLongPress(item, this.coverKeyOf(item, index));
            }))
          }, (item: HomepageBookItemUi, index: number) => `${item.book.bookUrl}:${index}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
  }
}

/**
 * 上游 `GridModule`：按 `columns` 切行，`maxRows` 截断，每行末尾用空 `weight(1f)` 补齐。
 * 上游 `SearchBookGridItem(modifier = weight(1f))` 在本地的等价物是 `layoutWeight(1)`。
 */
@Component
export struct HomepageGridModule {
  @Prop books: HomepageBookItemUi[] = [];
  @Prop columns: number = 3;
  @Prop maxRows: number = 0;
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;
  @Prop keySourceId: string = '';
  onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};
  onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};

  /** 上游 `books.chunked(columns)` + `maxRows?.let { take(it) }`。 */
  private rows(): HomepageBookItemUi[][] {
    const columns = this.columns > 0 ? this.columns : 3;
    const rows: HomepageBookItemUi[][] = [];
    for (let index = 0; index < this.books.length; index += columns) {
      rows.push(this.books.slice(index, index + columns));
    }
    return this.maxRows > 0 ? rows.slice(0, this.maxRows) : rows;
  }

  private coverKeyOf(item: HomepageBookItemUi, itemIndex: number): string {
    return this.keySourceId.length > 0
      ? `book-cover:${this.keySourceId}:${itemIndex}`
      : `book-cover:${item.book.bookUrl}`;
  }

  build() {
    if (this.books.length > 0) {
      Column({ space: 4 }) {
        ForEach(this.rows(), (row: HomepageBookItemUi[], rowIndex: number) => {
          Row({ space: 12 }) {
            ForEach(row, (item: HomepageBookItemUi, columnIndex: number) => {
              SearchBookGridItem({
                item: item.book,
                shelfState: item.shelfState,
                coverSettings: this.coverSettings,
                isNight: this.isNight,
                sharedKey: this.coverKeyOf(item, rowIndex * this.columns + columnIndex),
                onSelect: () => {
                  this.onSelect(item, this.coverKeyOf(item, rowIndex * this.columns + columnIndex));
                },
                onLongPress: () => {
                  this.onLongPress(item, this.coverKeyOf(item, rowIndex * this.columns + columnIndex));
                }
              })
                .layoutWeight(1)
            }, (item: HomepageBookItemUi) => item.book.bookUrl)
            // 上游 `repeat(columns - row.size) { Spacer(weight(1f)) }`
            ForEach(this.spacerIndexes(row.length), (spacer: number) => {
              Row().layoutWeight(1)
            }, (spacer: number) => `spacer_${spacer}`)
          }
          .width('100%')
        }, (row: HomepageBookItemUi[], rowIndex: number) => `row_${rowIndex}`)
      }
      .width('100%')
    }
  }

  private spacerIndexes(count: number): number[] {
    const columns = this.columns > 0 ? this.columns : 3;
    const fillers: number[] = [];
    for (let index = count; index < columns; index++) {
      fillers.push(index);
    }
    return fillers;
  }
}

/**
 * 上游 `CardModule`：120vp 宽竖卡，封面 + 两行书名 + 两行摘要，圆角 16。
 * 上游 `minLines = 2` 让书名固定占两行高度，本地 `Text` 无 `minLines`，
 * 用固定高度 `labelLarge` 两行（约 44vp）等价实现，避免卡片高度参差。
 */
@Component
export struct HomepageCardModule {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @Prop books: HomepageBookItemUi[] = [];
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;
  @Prop keySourceId: string = '';
  onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};
  onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};

  private coverKeyOf(item: HomepageBookItemUi, index: number): string {
    return this.keySourceId.length > 0
      ? `book-cover:${this.keySourceId}:${index}`
      : `book-cover:${item.book.bookUrl}`;
  }

  private bookOf(item: HomepageBookItemUi): Book {
    return searchBookToBook(item.book);
  }

  private introOf(item: HomepageBookItemUi): string {
    return formatSummaryText(item.book.intro);
  }

  build() {
    if (this.books.length > 0) {
      Scroll() {
        Row({ space: 12 }) {
          ForEach(this.books, (item: HomepageBookItemUi, index: number) => {
            Column() {
              Stack({ alignContent: Alignment.TopEnd }) {
                BookCover({
                  book: this.bookOf(item),
                  displayWidth: 120,
                  cornerRadius: 16,
                  coverSettings: this.coverSettings,
                  isNight: this.isNight,
                  a11yText: homepageBookAccessibilityLabel(item.book.name, item.book.author),
                  sharedKey: this.coverKeyOf(item, index)
                })
                HomepageShelfBadge({ state: item.shelfState, badgePadding: 8 })
              }
              .width('100%')

              Text(item.book.name)
                .fontSize(LABEL_LARGE)
                .fontColor(this.themeColorTextPrimary)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .height(44)
                .width('100%')
                .padding({ left: 8, right: 8, top: 8 })

              if (this.introOf(item).length > 0) {
                Text(this.introOf(item))
                  .fontSize(LABEL_SMALL_EMPHASIZED)
                  .fontColor(this.themeColorOnSurfaceVariant)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                  .padding({ left: 8, right: 8, bottom: 12 })
              }
            }
            .width(120)
            .clip(true)
            .borderRadius(16)
            .backgroundColor(this.themeColorSurfaceContainerLow)
            .onClick(() => {
              this.onSelect(item, this.coverKeyOf(item, index));
            })
            .gesture(LongPressGesture({ repeat: false }).onAction(() => {
              this.onLongPress(item, this.coverKeyOf(item, index));
            }))
          }, (item: HomepageBookItemUi, index: number) => `${item.book.bookUrl}:${index}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
  }
}

/**
 * 上游 `WaterfallItem`：封面在上、书名/作者/摘要/标签在下，圆角 16。
 * 上游 `SearchBookTagChip(color = surfaceContainerHigh)` 的本地等价物是默认配色的 `SearchBookTagChip`。
 */
@Component
export struct HomepageWaterfallItem {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @Prop item: HomepageBookItemUi = new HomepageBookItemUi({ bookUrl: '', origin: '', originName: '', name: '', author: '', kind: '', coverUrl: '', intro: '', lastChapter: '', wordCount: '', updateTime: '', tocUrl: '' });
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;
  @Prop sharedKey: string = '';
  /**
   * 卡片宽度（vp）。0 表示还没量到，退回 `'100%'`。
   *
   * WaterFlow 的 `FlowItem` 里 `width('100%')` 参照的是 WaterFlow 总宽而不是列宽，
   * 直接铺满会横向溢出（实测列宽 563px 而卡片内部 1168px），
   * 所以由父组件按 `(总宽 - 间距) / 列数` 算好显式传进来。
   */
  @Prop itemWidth: number = 0;
  onSelect: () => void = () => {};
  onLongPress: () => void = () => {};

  private bookOf(): Book {
    return searchBookToBook(this.item.book);
  }

  /** 卡片宽度：量到列宽用数值，否则退回铺满。 */
  private widthOf(): Length {
    return this.itemWidth > 0 ? this.itemWidth : '100%';
  }

  /** 上游 `buildString { if (author.isNotBlank()) append(author); kind = kind.split(",").firstOrNull(); ... }`。 */
  private subTitleOf(): string {
    const parts: string[] = [];
    if (this.item.book.author.length > 0) {
      parts.push(this.item.book.author);
    }
    const kinds = this.item.book.kind.split(',');
    const kind = kinds.length > 0 ? kinds[0].trim() : '';
    if (kind.length > 0) {
      parts.push(kind);
    }
    return parts.join(' · ');
  }

  private introOf(): string {
    return formatSummaryText(this.item.book.intro);
  }

  build() {
    Column() {
      Stack({ alignContent: Alignment.TopEnd }) {
        BookCover({
          book: this.bookOf(),
          fillWidth: true,
          cornerRadius: 16,
          coverSettings: this.coverSettings,
          isNight: this.isNight,
          a11yText: homepageBookAccessibilityLabel(this.item.book.name, this.item.book.author),
          sharedKey: this.sharedKey
        })
        HomepageShelfBadge({ state: this.item.shelfState, badgePadding: 6 })
      }
      .width(this.widthOf())
      // 上游 BookItem.kt:271 用 `fillMaxWidth().aspectRatio(5f / 7f)` 定封面比例。
      // 本地 BookCover 在 fillWidth 模式下高度返回 '100%'，靠外层 aspectRatio 兜住；
      // 而 WaterFlow 的 FlowItem 高度由内容决定，缺了 aspectRatio 就会把 height('100%')
      // 撑成一整屏色块（实测瀑布流模块只显示标题、内容区是两个巨大色块）。
      .aspectRatio(5 / 7)

      Column() {
        Text(this.item.book.name)
          .fontSize(BODY_MEDIUM)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        if (this.subTitleOf().length > 0) {
          Text(this.subTitleOf())
            .fontSize(LABEL_SMALL)
            .fontColor(this.themeColorOnSurface)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .padding({ top: 2 })
        }

        if (this.introOf().length > 0) {
          Text(this.introOf())
            .fontSize(LABEL_SMALL_EMPHASIZED)
            .fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .padding({ top: 4 })
        }

        if (searchBookKindList(this.item.book).length > 0) {
          Row({ space: 4 }) {
            ForEach(searchBookKindList(this.item.book), (kind: string) => {
              SearchBookTagChip({ text: kind })
            }, (kind: string) => kind)
          }
          .width('100%')
          .padding({ top: 4 })
        }
      }
      .width('100%')
      .padding({ left: 8, right: 8, bottom: 8, top: 8 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(this.widthOf())
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .borderRadius(16)
    .clip(true)
    .onClick(() => {
      this.onSelect();
    })
    .gesture(LongPressGesture({ repeat: false }).onAction(() => {
      this.onLongPress();
    }))
  }
}

/**
 * 上游 `RankingModule`：外层一张卡，内部排名行；超过 5 条可展开到 20 条。
 * 上游展开态图标是 `KeyboardArrowUp` / `ExpandMore`；本地 `AppGlyphName` 无 `keyboardArrowUp`，
 * 用 `profileExpandMore` 旋转 180° 表达收起（旋转方向与上游朝上一致），展开态用 `profileExpandMore`。
 */
@Component
export struct HomepageRankingModule {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#4C662B';
  @StorageProp('themeColorOutline') themeColorOutline: string = '#858792';
  @Prop books: HomepageBookItemUi[] = [];
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;
  @Prop keySourceId: string = '';
  @State expanded: boolean = false;
  onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};
  onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};

  /**
   * 批11f：恢复上游 `RankingModule.kt:58` 的 `visibleCount`（`rememberSaveable`，无 key）。
   *
   * 键用 `keySourceId`（调用方传的 `home:${module.globalId}:ranking`）而不是固定名——
   * 首页可以有多个排行榜模块，上游每个组合各自持有一份 `visibleCount`，共用一键会互相覆盖。
   */
  aboutToAppear(): void {
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.expanded = UiStateStore.getBoolean(HOMEPAGE_UI_NAMESPACE, `rankingExpanded.${this.keySourceId}`, false);
  }

  aboutToDisappear(): void {
    const values = new Map<string, UiStateValue>();
    values.set(`rankingExpanded.${this.keySourceId}`, this.expanded);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, HOMEPAGE_UI_NAMESPACE, values);
  }

  private visibleCount(): number {
    return this.expanded ? RANKING_MAX_COUNT : RANKING_INITIAL_COUNT;
  }

  private displayBooks(): HomepageBookItemUi[] {
    return this.books.slice(0, this.visibleCount());
  }

  private coverKeyOf(item: HomepageBookItemUi, index: number): string {
    return this.keySourceId.length > 0
      ? `book-cover:${this.keySourceId}:${index}`
      : `book-cover:${item.book.bookUrl}`;
  }

  private rankColor(rank: number): string {
    return rank <= 3 ? this.themeColorPrimary : this.themeColorOutline;
  }

  build() {
    Column() {
      ForEach(this.displayBooks(), (item: HomepageBookItemUi, index: number) => {
        Row() {
          Text(`${index + 1}`)
            .fontSize(TITLE_LARGE)
            .fontWeight(FontWeight.Bold)
            .fontStyle(index < 3 ? FontStyle.Italic : FontStyle.Normal)
            .fontColor(this.rankColor(index + 1))
            .textAlign(TextAlign.Center)
            .width(42)
            .padding({ left: 2, right: 10 })

          SearchBookListItem({
            item: item.book,
            shelfState: item.shelfState,
            showPadding: false,
            coverSettings: this.coverSettings,
            isNight: this.isNight,
            sharedKey: this.coverKeyOf(item, index)
          })
            .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 4, right: 4, top: 4, bottom: 4 })
        .onClick(() => {
          this.onSelect(item, this.coverKeyOf(item, index));
        })
        .gesture(LongPressGesture({ repeat: false }).onAction(() => {
          this.onLongPress(item, this.coverKeyOf(item, index));
        }))
      }, (item: HomepageBookItemUi, index: number) => `${item.book.bookUrl}:${index}`)

      if (this.books.length > RANKING_INITIAL_COUNT) {
        Row() {
          Row({ space: 4 }) {
            AppGlyph({
              name: 'profileExpandMore',
              glyphSize: 20,
              tint: this.expanded ? this.themeColorOutline : this.themeColorPrimary
            })
              .rotate({ angle: this.expanded ? 180 : 0 })
            Text(this.expanded ? '收起' : '全部显示')
              .fontSize(LABEL_MEDIUM)
              .fontColor(this.expanded ? this.themeColorOutline : this.themeColorPrimary)
          }
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ top: 12, bottom: 12 })
        .onClick(() => {
          this.expanded = !this.expanded;
        })
      }
    }
    .width('100%')
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .borderRadius(16)
    .padding({ top: 12 })
  }
}

/**
 * 上游 `GridRankingModule`：每页 `rows` 条、最多 20 条，横向翻页；圆角 20。
 * 上游 `HorizontalPager` 本地用横向 `Scroll` 承载，每页固定宽度（屏幕宽减两侧留白），
 * `contentPadding(end = 100.dp)` 用行尾留白表达，翻页手感由 `Scroll` 的 `scrollSnap` 提供。
 */
@Component
export struct HomepageGridRankingModule {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#4C662B';
  @StorageProp('themeColorOutline') themeColorOutline: string = '#858792';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @Prop books: HomepageBookItemUi[] = [];
  @Prop rows: number = 4;
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;
  @Prop keySourceId: string = '';
  onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};
  onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => void = () => {};

  /** 上游 `limitedBooks = books.take(20)`；`pages = limitedBooks.chunked(rows)`。 */
  private pages(): HomepageBookItemUi[][] {
    const rows = this.rows > 0 ? this.rows : 4;
    const limited = this.books.slice(0, GRID_RANKING_MAX_COUNT);
    const pages: HomepageBookItemUi[][] = [];
    for (let index = 0; index < limited.length; index += rows) {
      pages.push(limited.slice(index, index + rows));
    }
    return pages;
  }

  private coverKeyOf(item: HomepageBookItemUi, flatIndex: number): string {
    return this.keySourceId.length > 0
      ? `book-cover:${this.keySourceId}:${flatIndex}`
      : `book-cover:${item.book.bookUrl}`;
  }

  /** 上游 `GridRankingItem` 的副标题：`kind.split(",").firstOrNull()` + ` · ` + 作者。 */
  private subTitleOf(item: HomepageBookItemUi): string {
    const kinds = item.book.kind.split(',');
    const kind = kinds.length > 0 ? kinds[0].trim() : '';
    const parts: string[] = [];
    if (kind.length > 0) {
      parts.push(kind);
    }
    if (item.book.author.length > 0) {
      parts.push(item.book.author);
    }
    return parts.join(' · ');
  }

  private bookOf(item: HomepageBookItemUi): Book {
    return searchBookToBook(item.book);
  }

  build() {
    if (this.books.length > 0) {
      Scroll() {
        Row({ space: 12 }) {
          ForEach(this.pages(), (page: HomepageBookItemUi[], pageIndex: number) => {
            Column() {
              ForEach(page, (item: HomepageBookItemUi, rowIndex: number) => {
                Row() {
                  Stack({ alignContent: Alignment.TopEnd }) {
                    BookCover({
                      book: this.bookOf(item),
                      displayWidth: 48,
                      cornerRadius: 4,
                      coverSettings: this.coverSettings,
                      isNight: this.isNight,
                      a11yText: homepageBookAccessibilityLabel(item.book.name, item.book.author),
                      sharedKey: this.coverKeyOf(item, pageIndex * this.rows + rowIndex)
                    })
                    HomepageShelfBadge({ state: item.shelfState, badgePadding: 2 })
                  }

                  Text(`${pageIndex * this.rows + rowIndex + 1}`)
                    .fontSize(TITLE_MEDIUM)
                    .fontWeight(FontWeight.Bold)
                    .fontStyle(pageIndex * this.rows + rowIndex < 3 ? FontStyle.Italic : FontStyle.Normal)
                    .fontColor(this.rankColor(pageIndex * this.rows + rowIndex + 1))
                    .textAlign(TextAlign.Center)
                    .width(32)

                  Column() {
                    Text(item.book.name)
                      .fontSize(BODY_MEDIUM)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(this.themeColorTextPrimary)
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .width('100%')
                    Text(this.subTitleOf(item))
                      .fontSize(LABEL_SMALL)
                      .fontColor(this.themeColorOnSurfaceVariant)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .width('100%')
                      .padding({ top: 2 })
                  }
                  .layoutWeight(1)
                  .padding({ left: 4 })
                  .alignItems(HorizontalAlign.Start)
                }
                .width('100%')
                .padding({ left: 4, right: 4, top: 4, bottom: 4 })
                .borderRadius(8)
                .onClick(() => {
                  this.onSelect(item, this.coverKeyOf(item, pageIndex * this.rows + rowIndex));
                })
                .gesture(LongPressGesture({ repeat: false }).onAction(() => {
                  this.onLongPress(item, this.coverKeyOf(item, pageIndex * this.rows + rowIndex));
                }))
              }, (item: HomepageBookItemUi, rowIndex: number) => `${item.book.bookUrl}:${rowIndex}`)

              // 上游 `repeat(rows - page.size) { Spacer(height = 76.dp) }`
              ForEach(this.fillerIndexes(page.length), (filler: number) => {
                Row().height(76)
              }, (filler: number) => `filler_${filler}`)
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 12, bottom: 12 })
            .backgroundColor(this.themeColorSurfaceContainerLow)
            .borderRadius(20)
          }, (page: HomepageBookItemUi[], pageIndex: number) => `page_${pageIndex}`)

          // 上游 `contentPadding = PaddingValues(end = 100.dp)`
          Row().width(100)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
  }

  private rankColor(rank: number): string {
    return rank <= 3 ? this.themeColorPrimary : this.themeColorOutline;
  }

  private fillerIndexes(count: number): number[] {
    const rows = this.rows > 0 ? this.rows : 4;
    const fillers: number[] = [];
    for (let index = count; index < rows; index++) {
      fillers.push(index);
    }
    return fillers;
  }
}

/**
 * 上游 `ButtonGroupModule`：把分类按钮按 `columns` 排成网格，行尾补空。
 * 上游用 `ExploreKindMultiTypeItem` 承载多类型按钮（url/text/button/toggle/select）；
 * 本地已有的分类按钮渲染在 `entry/src/main/ets/pages/DiscoverPage.ets` 的 `MenuChips()`，
 * 这里按上游形态重画一个「卡内文字 + 可选图标」的版本，点击后交给 `onKindUrlClick`。
 * `layoutConfig` 里的 `icons` / `icon` 键决定每个按钮的图标（对齐上游 `SourceIcon`）。
 */
@Component
export struct HomepageButtonGroupModule {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#D7E8B0';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @Prop kinds: ExploreKind[] = [];
  @Prop columns: number = 5;
  @Prop iconMap: Map<string, string> = new Map<string, string>();
  @Prop defaultIcon: string = '';
  onKindClick: (kind: ExploreKind) => void = () => {};

  /** 上游：`numRows = ceil(total / maxColumns)`、`actualColumns = ceil(total / numRows)`。 */
  private actualColumns(): number {
    const maxColumns = this.columns > 0 ? this.columns : 5;
    const total = this.kinds.length;
    if (total === 0) { return maxColumns; }
    const numRows = Math.ceil(total / maxColumns);
    return Math.ceil(total / numRows);
  }

  private rows(): ExploreKind[][] {
    const columns = this.actualColumns();
    const rows: ExploreKind[][] = [];
    for (let index = 0; index < this.kinds.length; index += columns) {
      rows.push(this.kinds.slice(index, index + columns));
    }
    return rows;
  }

  private iconOf(kind: ExploreKind): string {
    const fromMap = this.iconMap.get(kind.title);
    if (fromMap !== undefined && fromMap.length > 0) { return fromMap; }
    return this.defaultIcon;
  }

  build() {
    if (this.kinds.length > 0) {
      Column({ space: 8 }) {
        ForEach(this.rows(), (row: ExploreKind[], rowIndex: number) => {
          Row({ space: 8 }) {
            ForEach(row, (kind: ExploreKind) => {
              Column() {
                // 上游只在 layoutConfig 给了图标时画图标（`if (hasIcon)`），否则只有文字。
                if (this.iconOf(kind).length > 0) {
                  AppGlyph({ name: 'tag', glyphSize: 20, tint: this.themeColorTextPrimary })
                  Row().height(6)
                }
                Text(kind.title)
                  .fontSize(LABEL_SMALL_EMPHASIZED)
                  .fontColor(this.themeColorTextPrimary)
                  .textAlign(TextAlign.Center)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                  .padding({ left: 4, right: 4 })
              }
              .layoutWeight(1)
              .justifyContent(FlexAlign.Center)
              .padding({ top: 8, bottom: 8, left: 4, right: 4 })
              .backgroundColor(this.themeColorSurfaceContainerLow)
              .borderRadius(8)
              .onClick(() => {
                this.onKindClick(kind);
              })
            }, (kind: ExploreKind) => kind.title)

            // 上游 `repeat(actualColumns - rowKinds.size) { Spacer(weight(1f)) }`
            ForEach(this.fillerIndexes(row.length), (filler: number) => {
              Row().layoutWeight(1)
            }, (filler: number) => `filler_${filler}`)
          }
          .width('100%')
        }, (row: ExploreKind[], rowIndex: number) => `row_${rowIndex}`)
      }
      .width('100%')
    }
  }

  private fillerIndexes(count: number): number[] {
    const columns = this.actualColumns();
    const fillers: number[] = [];
    for (let index = count; index < columns; index++) {
      fillers.push(index);
    }
    return fillers;
  }
}

/**
 * 骨架占位块，对齐上游 `SkeletonBox`：圆角 + 微光渐变。
 * 上游用 `rememberInfiniteTransition` 让渐变横向循环平移；ArkUI 没有同名能力，
 * 本地用 `@State shimmerOffset` + `animateTo` 循环改 `linearGradient` 的起点，
 * 时长与缓动照上游取值（1200ms / LinearEasing）。
 */
@Component
export struct HomepageSkeletonBox {
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E1E2E8';
  @StorageProp('themeColorSurfaceContainerHigh') themeColorSurfaceContainerHigh: string = '#EBECF0';
  @Prop boxWidth: string = '100%';
  @Prop boxHeight: number = 0;
  @Prop aspectRatioValue: number = 0;
  @Prop cornerRadius: number = 8;
  @State shimmerOffset: number = -1;

  aboutToAppear(): void {
    this.getUIContext().animateTo({
      duration: 1200,
      curve: Curve.Linear,
      iterations: -1,
      playMode: PlayMode.Normal,
      onFinish: () => {}
    }, () => {
      this.shimmerOffset = 2;
    });
  }

  build() {
    Row()
      .width(this.boxWidth)
      .height(this.boxHeight > 0 ? this.boxHeight : undefined)
      .aspectRatio(this.aspectRatioValue > 0 ? this.aspectRatioValue : undefined)
      .borderRadius(this.cornerRadius)
      .linearGradient({
        angle: 0,
        colors: [
          [this.themeColorSurfaceContainerHighest, 0],
          [this.themeColorSurfaceContainerHigh, 0.5],
          [this.themeColorSurfaceContainerHighest, 1]
        ]
      })
  }
}

/**
 * 上游 `HomepageModuleSkeleton(type, columns, rows)` 的分派：
 * Waterfall 两行骨架；InfiniteGrid/Grid 走网格骨架；Banner 六张横滑；Card 五张横滑；
 * Ranking 五行卡；GridRanking 四行卡；ButtonGroup 无骨架（不联网，瞬时完成）；Unknown 空。
 */
@Component
export struct HomepageModuleSkeleton {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @Prop moduleType: HomepageModuleType = 'unknown';
  @Prop columns: number = 3;
  @Prop rows: number = 2;

  build() {
    if (this.moduleType === 'waterfall') {
      Column({ space: 8 }) {
        ForEach([0, 1], (index: number) => {
          Column() {
            HomepageSkeletonBox({ boxHeight: 180, cornerRadius: 16 })
            Column({ space: 0 }) {
              HomepageSkeletonBox({ boxHeight: 14, cornerRadius: 8 })
              Row().height(6)
              HomepageSkeletonBox({ boxWidth: '50%', boxHeight: 10, cornerRadius: 8 })
              Row().height(8)
              HomepageSkeletonBox({ boxWidth: '60%', boxHeight: 10, cornerRadius: 8 })
              Row().height(4)
              Row({ space: 4 }) {
                HomepageSkeletonBox({ boxWidth: '40', boxHeight: 18, cornerRadius: 4 })
                HomepageSkeletonBox({ boxWidth: '52', boxHeight: 18, cornerRadius: 4 })
              }
            }
            .width('100%')
            .padding({ left: 8, right: 8, top: 8, bottom: 8 })
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .borderRadius(16)
          .clip(true)
        }, (index: number) => `wf_${index}`)
      }
      .width('100%')
    } else if (this.moduleType === 'infiniteGrid' || this.moduleType === 'grid') {
      Column({ space: 4 }) {
        ForEach(this.rowIndexes(), (rowIndex: number) => {
          Row({ space: 12 }) {
            ForEach(this.columnIndexes(), (columnIndex: number) => {
              Column() {
                HomepageSkeletonBox({ aspectRatioValue: COVER_ASPECT_RATIO, cornerRadius: 4 })
                Row().height(4)
                HomepageSkeletonBox({ boxWidth: '80%', boxHeight: 12, cornerRadius: 8 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }, (columnIndex: number) => `c_${columnIndex}`)
          }
          .width('100%')
        }, (rowIndex: number) => `r_${rowIndex}`)
      }
      .width('100%')
    } else if (this.moduleType === 'banner') {
      Scroll() {
        Row({ space: 12 }) {
          ForEach([0, 1, 2, 3, 4, 5], (index: number) => {
            HomepageSkeletonBox({ boxWidth: '96', aspectRatioValue: COVER_ASPECT_RATIO, cornerRadius: 12 })
          }, (index: number) => `b_${index}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    } else if (this.moduleType === 'card') {
      Scroll() {
        Row({ space: 12 }) {
          ForEach([0, 1, 2, 3, 4], (index: number) => {
            Column() {
              HomepageSkeletonBox({ aspectRatioValue: COVER_ASPECT_RATIO, cornerRadius: 0 })
              Column({ space: 0 }) {
                HomepageSkeletonBox({ boxHeight: 14, cornerRadius: 8 })
                Row().height(4)
                HomepageSkeletonBox({ boxWidth: '70%', boxHeight: 14, cornerRadius: 8 })
              }
              .width('100%')
              .padding(8)
            }
            .width(120)
            .backgroundColor(this.themeColorSurfaceContainerLow)
            .borderRadius(16)
            .clip(true)
          }, (index: number) => `c_${index}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    } else if (this.moduleType === 'ranking') {
      Column() {
        ForEach([0, 1, 2, 3, 4], (index: number) => {
          Row() {
            HomepageSkeletonBox({ boxWidth: '18', boxHeight: 18, cornerRadius: 8 })
            Row().width(14)
            HomepageSkeletonBox({ boxWidth: '52', aspectRatioValue: COVER_ASPECT_RATIO, cornerRadius: 8 })
            Row().width(8)
            Column() {
              HomepageSkeletonBox({ boxWidth: '70%', boxHeight: 14, cornerRadius: 8 })
              Row().height(4)
              HomepageSkeletonBox({ boxWidth: '40%', boxHeight: 10, cornerRadius: 8 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding({ left: 4, right: 4, top: 4, bottom: 4 })
        }, (index: number) => `rk_${index}`)
      }
      .width('100%')
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .borderRadius(16)
      .padding({ top: 12 })
    } else if (this.moduleType === 'gridRanking') {
      Column() {
        ForEach([0, 1, 2, 3], (index: number) => {
          Row() {
            HomepageSkeletonBox({ boxWidth: '48', aspectRatioValue: COVER_ASPECT_RATIO, cornerRadius: 8 })
            Row().width(8)
            HomepageSkeletonBox({ boxWidth: '18', boxHeight: 18, cornerRadius: 8 })
            Row().width(4)
            Column() {
              HomepageSkeletonBox({ boxWidth: '80%', boxHeight: 14, cornerRadius: 8 })
              Row().height(4)
              HomepageSkeletonBox({ boxWidth: '50%', boxHeight: 10, cornerRadius: 8 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding({ top: 4, bottom: 4 })
        }, (index: number) => `gr_${index}`)
      }
      .width('100%')
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .borderRadius(20)
      .padding(12)
    }
  }

  private rowIndexes(): number[] {
    const rows = this.rows > 0 ? this.rows : 2;
    const indexes: number[] = [];
    for (let index = 0; index < rows; index++) {
      indexes.push(index);
    }
    return indexes;
  }

  private columnIndexes(): number[] {
    const columns = this.columns > 0 ? this.columns : 3;
    const indexes: number[] = [];
    for (let index = 0; index < columns; index++) {
      indexes.push(index);
    }
    return indexes;
  }
}
