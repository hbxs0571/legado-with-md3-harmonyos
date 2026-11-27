import { CastCapsuleGeometry } from './CastCapsuleGeometry';
import { CastCapsuleStyle } from './CastCapsuleStyle';
import { CastMarkers, CastQuoteTracker } from './CastMarkers';

/**
 * 一个角色的气泡样式（对齐上游 `ReaderCharacterStyle` 里气泡实际会用到的那几栏，
 * `feature/reader/core/style/ReaderCharacterStyle.kt:8-25`）。
 *
 * 上游把 `CastCharacter.bubbleRuleJson` 解析成一条只填了气泡栏的 `HighlightRule`，
 * 再经 `LegacyReaderStyleRangeMapper.styleOf()` 换成 `ReaderCharacterStyle` 送进排版层
 * （`help/readaloud/cast/CastRenderOptions.kt:88-94`）。本地没有 `ReaderCharacterStyle`
 * 这个类型，用这个类承载同一批字段；换算成画布区间在 `ReaderPage` 里做。
 */
export class CastBubbleStyle {
  /** 气泡底色（ARGB，0 = 不覆盖）。 */
  backgroundArgb: number = 0;
  /** 气泡底图（图片源串，空 = 不覆盖）。 */
  backgroundImage: string = '';
  backgroundImageFit: number = 0;
  backgroundImageScale: number = 1;
  /** 九宫格四条切线（比例 0..1）。 */
  ninePatchLeft: number = 0.1;
  ninePatchRight: number = 0.1;
  ninePatchTop: number = 0.1;
  ninePatchBottom: number = 0.1;
  /** 底图左右两端的长度偏移（px）。 */
  lengthOffsetLeftPx: number = 0;
  lengthOffsetRightPx: number = 0;
  /** 字色（0 = 不覆盖）。 */
  colorArgb: number = 0;
  borderColorArgb: number = 0;
  borderWidthPx: number = 0;
  borderRadiusPx: number = 0;
  /** 下划线模式（0 = 不覆盖）与其颜色/粗细/偏移。 */
  underlineMode: number = 0;
  underlineColorArgb: number = 0;
  underlineWidthVp: number = 0;
  underlineOffsetVp: number = 0;
  /** 字体替换与字形覆盖。 */
  fontPath: string = '';
  /** 字重：400 表示「没设」（上游把 View 读者的持久化默认值当不覆盖）。 */
  fontWeight: number = 400;
  /** 斜体三态：0 不覆盖 / 1 强制斜 / -1 强制不斜（上游 `italic: Boolean?`，null 不覆盖）。 */
  italicOverride: number = 0;
  fontSizeOffsetPx: number = 0;
  /** 命中首/末字的额外字距（px）。 */
  matchSpacingBeforePx: number = 0;
  matchSpacingAfterPx: number = 0;
  linePadTopPx: number = 0;
  linePadBottomPx: number = 0;
}

/**
 * 角色演出的渲染配置（对齐上游 `ReaderCastProfile` / `ReaderCastOptions`，
 * `feature/reader/core/layout/ReaderPaginator.kt:101-134`）。
 *
 * 头像地址、按引号序号的变声标记、按角色名的变声标记、按角色名的气泡样式四类。
 */
export class CastProfileEntry {
  characterId: string = '';
  avatarUri: string = '';

  constructor(characterId: string, avatarUri: string) {
    this.characterId = characterId;
    this.avatarUri = avatarUri;
  }
}

export class LocalReaderCastOptions {
  enabled: boolean = false;
  profiles: Map<string, CastProfileEntry> = new Map<string, CastProfileEntry>();
  chapterEffects: Map<number, string> = new Map<number, string>();
  characterEffects: Map<string, string> = new Map<string, string>();
  /**
   * 角色名 → 气泡样式（上游 `ReaderCastOptions.bubbles`，`ReaderPaginator.kt:125`）。
   * 空 Map = 没有角色配气泡，与上游 `emptyMap()` 默认值等价。
   */
  bubbles: Map<string, CastBubbleStyle> = new Map<string, CastBubbleStyle>();

  /** 该句是否挂变声标记（上游 `ReaderCastOptions.hasVoiceEffect`）。 */
  hasVoiceEffect(characterName: string, quoteOrdinal: number): boolean {
    const chapterEffect = this.chapterEffects.get(quoteOrdinal);
    if (chapterEffect !== undefined && chapterEffect.length > 0) {
      return true;
    }
    if (characterName.length === 0) {
      return false;
    }
    const characterEffect = this.characterEffects.get(characterName);
    return characterEffect !== undefined && characterEffect.length > 0;
  }

  avatarOf(characterName: string): string {
    const profile = this.profiles.get(characterName);
    return profile !== undefined ? profile.avatarUri : '';
  }

  characterIdOf(characterName: string): string {
    const profile = this.profiles.get(characterName);
    return profile !== undefined ? profile.characterId : '';
  }

  static disabled(): LocalReaderCastOptions {
    return new LocalReaderCastOptions();
  }
}

/**
 * 一个文本片段切出来的排版单元。
 *
 * `text` 单元照旧进断行引擎；`roleCast` / `bgmScene` 是**不可断的原子胶囊**，
 * 由调用方直接塞进当前行的 items（对齐上游 `ReaderMeasuredInlineItem.RoleCast` /
 * `BgmScene`：它们有 `widthPx`/`heightPx`，与图片同一条通道）。
 */
export class CastLinePiece {
  kind: 'text' | 'roleCast' | 'bgmScene' = 'text';
  /** text：片段内容；roleCast：角色名；bgmScene：音乐池名。 */
  text: string = '';
  voicePoolLabel: string = '';
  quoteOrdinal: number = -1;
  voiceEffectMark: boolean = false;
  characterId: string = '';
  avatarUri: string = '';
  /** 胶囊宽度（vp）；text 单元为 0（宽度由断行引擎给）。 */
  widthVp: number = 0;
  /** bgmScene 专用。 */
  trackName: string = '';
  paragraphOrdinal: number = -1;
  /** text 单元在原文片段里的起止偏移，供调用方回填字符坐标。 */
  startOffset: number = 0;
  endOffset: number = 0;
}

/**
 * 分页期把语义层的文本片段切成「文字 + 胶囊」所需的全部输入。
 *
 * 对齐上游 `ReaderChapterBlockMeasurer` 构造形参里那六个注入面
 * （`castTracker` / `castCapsuleWidthPx` / `castCapsuleHeightPx` /
 * `castPlaceholderWidthPx` / `castHasVoiceEffect` / `bgmCapsuleWidthPx`），
 * 本地把它们收成一个可选对象：不传即「没有角色演出」，与老调用逐字节等价。
 */
export class LocalReaderCastLayout {
  options: LocalReaderCastOptions = new LocalReaderCastOptions();
  /** 章级引号跟踪器：一章一个，跨段落累加序号。 */
  tracker: CastQuoteTracker = new CastQuoteTracker();
  /** 按胶囊字号测宽（vp）。 */
  measureLabel: (value: string) => number = (value: string): number => 0;
  /** 正文字号（vp）。 */
  fontSizeVp: number = 0;
  roleStyle: CastCapsuleStyle = CastCapsuleStyle.defaultStyle();
  placeholderStyle: CastCapsuleStyle = CastCapsuleStyle.defaultStyle();
}

/**
 * 把语义层的文本片段切成「文字 / 角色胶囊 / 配乐胶囊」三类。
 *
 * 对齐上游 `ReaderChapterBlockMeasurer.splitCastPieces()`（`:618-630`）与逐 cluster
 * 展开逻辑（`:400-433`）：标记文本本身不参与排版（它是注入的 `<<名字（池）>>`），
 * 由等宽胶囊顶替；**未命中分配的锚点**（开引号出现了但没有对应 label）就地合成
 * 「未分配」占位胶囊，不占语义坐标。
 */
export class CastLineLayout {
  /**
   * @param text 已注入标记的文本片段
   * @param tracker 章级引号跟踪器（与语义层同规则，独立实例）
   * @param options 角色演出配置
   * @param measureLabel 按胶囊字号测宽的回调（vp）
   * @param fontSizeVp 正文字号（vp）
   * @param roleStyle 已分配角色的胶囊样式
   * @param placeholderStyle 未分配占位的胶囊样式
   */
  static splitText(text: string, tracker: CastQuoteTracker, options: LocalReaderCastOptions,
    measureLabel: (value: string) => number, fontSizeVp: number,
    roleStyle: CastCapsuleStyle, placeholderStyle: CastCapsuleStyle): CastLinePiece[] {
    const pieces: CastLinePiece[] = [];
    const markers = CastMarkers.findMarkers(text);
    if (markers.length === 0) {
      const single = new CastLinePiece();
      single.kind = 'text';
      single.text = text;
      single.startOffset = 0;
      single.endOffset = text.length;
      pieces.push(single);
      // 没有标记也要喂引号，否则后续段的序号全错（上游同口径：逐 cluster feed）。
      CastLineLayout.feedAnchors(text, tracker, options, measureLabel, fontSizeVp,
        placeholderStyle, pieces, false);
      return pieces;
    }
    let cursor = 0;
    for (let index = 0; index < markers.length; index++) {
      const marker = markers[index];
      if (marker === undefined) {
        continue;
      }
      if (marker.start > cursor) {
        const segment = text.substring(cursor, marker.start);
        const piece = new CastLinePiece();
        piece.kind = 'text';
        piece.text = segment;
        piece.startOffset = cursor;
        piece.endOffset = marker.start;
        pieces.push(piece);
        // 紧跟着就是已分配标记：段末那个锚点不再补占位
        // （上游 `offset == pieceEnd && pieceMarker != null` 跳过）。
        CastLineLayout.feedAnchors(segment, tracker, options, measureLabel, fontSizeVp,
          placeholderStyle, pieces, true);
      }
      // 已分配角色：用胶囊顶替标记文本本身。
      const capsule = CastLineLayout.buildRoleCast(marker.name, marker.voicePoolLabel,
        tracker.lastCastOrdinal, options, measureLabel, fontSizeVp, roleStyle);
      pieces.push(capsule);
      cursor = marker.end;
    }
    if (cursor < text.length) {
      const segment = text.substring(cursor);
      const piece = new CastLinePiece();
      piece.kind = 'text';
      piece.text = segment;
      piece.startOffset = cursor;
      piece.endOffset = text.length;
      pieces.push(piece);
      CastLineLayout.feedAnchors(segment, tracker, options, measureLabel, fontSizeVp,
        placeholderStyle, pieces, false);
    }
    return pieces;
  }

  /**
   * 逐字符喂引号跟踪器；命中的锚点在当处插入「未分配」占位胶囊。
   *
   * [suppressAnchorAtEnd] 为真表示这段之后紧跟一个已分配标记：此时段末字符上的锚点
   * 由那个标记顶替，不再额外补占位（上游 `offset == pieceEnd && pieceMarker != null`）。
   */
  private static feedAnchors(segment: string, tracker: CastQuoteTracker,
    options: LocalReaderCastOptions, measureLabel: (value: string) => number, fontSizeVp: number,
    placeholderStyle: CastCapsuleStyle, pieces: CastLinePiece[],
    suppressAnchorAtEnd: boolean): void {
    for (let index = 0; index < segment.length; index++) {
      const anchor = tracker.feed(segment.charAt(index));
      if (!anchor) {
        continue;
      }
      if (suppressAnchorAtEnd && index === segment.length - 1) {
        continue;
      }
      const placeholder = CastLineLayout.buildRoleCast('', '', tracker.lastCastOrdinal,
        options, measureLabel, fontSizeVp, placeholderStyle);
      pieces.push(placeholder);
    }
  }

  private static buildRoleCast(name: string, voicePoolLabel: string, quoteOrdinal: number,
    options: LocalReaderCastOptions, measureLabel: (value: string) => number, fontSizeVp: number,
    style: CastCapsuleStyle): CastLinePiece {
    const piece = new CastLinePiece();
    piece.kind = 'roleCast';
    piece.text = name;
    piece.voicePoolLabel = voicePoolLabel;
    piece.quoteOrdinal = quoteOrdinal;
    piece.voiceEffectMark = name.length > 0 && options.hasVoiceEffect(name, quoteOrdinal);
    piece.characterId = name.length > 0 ? options.characterIdOf(name) : '';
    piece.avatarUri = name.length > 0 ? options.avatarOf(name) : '';
    const nameWidth = name.length > 0 ? measureLabel(name) : 0;
    const poolWidth = voicePoolLabel.length > 0 ? measureLabel(voicePoolLabel) : 0;
    if (name.length === 0) {
      piece.widthVp = CastCapsuleGeometry.placeholderWidthPx(fontSizeVp, style);
    } else {
      piece.widthVp = CastCapsuleGeometry.widthOf(fontSizeVp, nameWidth, poolWidth,
        style.showAvatar, piece.voiceEffectMark, style);
    }
    return piece;
  }

  /** 配乐胶囊（上游 `BgmScene`：池名 + 曲目名，只显示 `♪ 池名`）。 */
  static buildBgmScene(poolName: string, trackName: string, paragraphOrdinal: number,
    measureLabel: (value: string) => number, fontSizeVp: number): CastLinePiece {
    const piece = new CastLinePiece();
    piece.kind = 'bgmScene';
    piece.text = poolName;
    piece.trackName = trackName;
    piece.paragraphOrdinal = paragraphOrdinal;
    const label = CastCapsuleGeometry.bgmLabel(poolName);
    piece.widthVp = CastCapsuleGeometry.bgmWidthPx(fontSizeVp, measureLabel(label));
    return piece;
  }

  /** 胶囊高度（vp），与正文行高取大值的那一步由调用方做。 */
  static capsuleHeight(fontSizeVp: number): number {
    return CastCapsuleGeometry.heightPx(fontSizeVp);
  }
}
