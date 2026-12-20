/**
 * 订阅源图标，逐项对齐上游 `ui/widget/components/image/sourceIcon/SourceIcon.kt`（131 行）。
 *
 * 上游形态：
 * - `path` 为空 → `placeholderIcon`（`Icons.Default.RssFeed`，tint = outlineVariant，
 *   `fillMaxSize(0.7f)`）；
 * - `path` 非空 → `AsyncImage(crossfade, extras[SourceOrigin] = sourceOrigin,
 *   extras[LoadOnlyWifi] = loadOnlyWifi)`，`onSuccess` 才显示、`onError` 退回占位；
 * - 外层 `Box(clip(shapes.medium), Center)`，尺寸由 `modifier.size` 决定。
 *
 * 本地降级（平台差异，非近似实现）：
 * - ArkTS 没有 Coil，也没有 `AsyncImage` 的 `extras[SourceOrigin]` 拦截链，用原生
 *   `Image` + `onError` 兜底实现「有图显示、失败退回占位」的等价行为；
 * - 上游 `CoverInterceptor.kt:166-184` 用 `sourceOrigin` 经 `SourceHelp.getSource` →
 *   `AnalyzeUrl` 解析出书源 headers（Cookie / UserAgent）再加载图标，本地 `Image`
 *   组件无按书源注入 headers 的能力，带鉴权的图标可能无法加载并退回占位。这是
 *   SDK 能力差异，不是本地漏做：参数 `sourceOrigin` 仍保留，供后续拦截链接入。
 */
import { AppGlyph } from './AppGlyph';
import { normalizeCoverUri } from '../model/Book';

@Component
export struct SourceIcon {
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C5C7D0';
  /** 上游 `path: Any?`，本地 `RssSource.sourceIcon` 是字符串。 */
  @Prop path: string = '';
  /** 上游 `sourceOrigin`，本地保留供拦截链接入（见文件头平台差异说明）。 */
  @Prop sourceOrigin: string = '';
  /** 上游 `modifier.size(32.dp)`，订阅网格里上游传 48.dp。注意 size 是 CommonAttribute 保留名，改名 iconSize。 */
  @Prop iconSize: number = 48;
  @State private imageFailed: boolean = false;

  /** 上游 `path` 为空走占位；本地把本地绝对路径补 `file://`（与 BookCover 同口径）。 */
  private effectiveUri(): string {
    const trimmed = this.path.trim();
    if (trimmed.length === 0) { return ''; }
    return normalizeCoverUri(trimmed);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.effectiveUri().length > 0 && !this.imageFailed) {
        Image(this.effectiveUri())
          .width('100%').height('100%')
          .objectFit(ImageFit.Contain)
          .onError(() => { this.imageFailed = true; })
      } else {
        // 上游 placeholderIcon = Icons.Default.RssFeed，fillMaxSize(0.7f)，tint outlineVariant。
        // 本地 navRss 即 RSS Feed 语义图标，按 0.7 比例缩放。
        AppGlyph({ name: 'navRss', glyphSize: this.iconSize * 0.7, tint: this.themeColorOutlineVariant })
      }
    }
    .width(this.iconSize).height(this.iconSize)
    .borderRadius(4)
    .accessibilityText('')
    .accessibilityLevel('no')
  }
}
