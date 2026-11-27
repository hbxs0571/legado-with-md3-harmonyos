import { CastCapsuleStyle } from './CastCapsuleStyle';

/**
 * 角色胶囊的行内几何（测量侧与绘制侧共用同一组比例，保证宽度不溢出）。
 * 全部以「正文字号 fontSizePx」为基准 → 胶囊随字号设置自动缩放。
 *
 * 对齐上游 `feature/reader/core/cast/CastCapsuleGeometry.kt`。
 */
export class CastCapsuleGeometry {
  /** 胶囊高 = 字号 × 1.35（略高于字身，行内垂直居中）。 */
  static readonly HEIGHT_RATIO: number = 1.35;
  /** 标签字号 = 字号 × 0.8。 */
  static readonly TEXT_SCALE: number = 0.8;
  /** 头像直径 = 胶囊高 × 0.66（缩小避免顶出圆角带）；样式里的 avatarScale 再乘一次。 */
  static readonly AVATAR_RATIO: number = 0.66;
  /** 头像与标签间距 = 胶囊高 × 0.14。 */
  static readonly GAP_RATIO: number = 0.14;
  /** 左右内边距 = 胶囊高 × 0.24。 */
  static readonly PAD_RATIO: number = 0.24;
  /** 池标签（名字后小字，无括号）字号 = 标签字号 × 0.75。 */
  static readonly POOL_SCALE: number = 0.75;
  /** 名字与池小字间距 = 胶囊高 × 0.08。 */
  static readonly POOL_GAP_RATIO: number = 0.08;
  /** 占位胶囊尾部呼吸 = 胶囊高 × 0.16。 */
  static readonly TAIL_RATIO: number = 0.16;
  /** 变声器标记（均衡器小竖条）宽 = 胶囊高 × 0.34。 */
  static readonly EFFECT_RATIO: number = 0.34;
  /** 池小字/名字与变声器标记的间隙 = 胶囊高 × 0.1。 */
  static readonly EFFECT_GAP_RATIO: number = 0.1;
  /** 配乐胶囊文案前缀。 */
  static readonly BGM_NOTE: string = '♪';

  static heightPx(fontSizePx: number): number {
    return fontSizePx * CastCapsuleGeometry.HEIGHT_RATIO;
  }

  /** 头像块之后文字该从哪儿起（头像大小与那个横向位移都会把文字顶过去；头像关掉时直接是内边距）。 */
  static textLeftPx(heightPx: number, style: CastCapsuleStyle): number {
    if (!style.showAvatar) {
      return heightPx * CastCapsuleGeometry.PAD_RATIO;
    }
    return Math.max(
      heightPx * CastCapsuleGeometry.PAD_RATIO,
      style.avatarLeft(heightPx) + style.avatarDiameter(heightPx) +
        heightPx * CastCapsuleGeometry.GAP_RATIO,
    );
  }

  /** 名字之后池小字该从哪儿起（名字关掉时小字就顶到名字那个位置）。 */
  static poolLeftPx(heightPx: number, style: CastCapsuleStyle, nameWidthPx: number): number {
    const base = CastCapsuleGeometry.textLeftPx(heightPx, style);
    if (!style.showName) {
      return base;
    }
    return base + nameWidthPx + heightPx * CastCapsuleGeometry.POOL_GAP_RATIO;
  }

  /**
   * 配乐胶囊文案：`♪ 声音池名`。池名就是场景（不另设场景预设），胶囊上必须看得见
   * 当前段用的是哪个池；池名为空时只留 ♪。
   */
  static bgmLabel(poolName: string): string {
    if (poolName.trim().length === 0) {
      return CastCapsuleGeometry.BGM_NOTE;
    }
    return `${CastCapsuleGeometry.BGM_NOTE} ${poolName}`;
  }

  /** 配乐胶囊宽：与角色胶囊同款（无头像、无池小字），只是文案带 ♪ 前缀。 */
  static bgmWidthPx(fontSizePx: number, labelWidthPx: number): number {
    return CastCapsuleGeometry.widthOf(fontSizePx, labelWidthPx, 0, false);
  }

  /**
   * 只剩头像：名字与池小字都不显示（池小字还要真的有内容），也没有变声器标记。
   *
   * 测量侧与绘制侧共用这一条判定，否则宽度按正方形量、头像按有文字排，两边就错开了。
   */
  static isAvatarOnly(style: CastCapsuleStyle, hasPoolText: boolean, withEffect: boolean): boolean {
    return style.showAvatar && !style.showName &&
      !(style.showPool && hasPoolText) && !withEffect;
  }

  /**
   * 胶囊总宽 = 2×内边距 +（可选头像+间隙）+ 名字宽 +（可选池小字宽）+（可选变声器标记）+ 占位尾部。
   * labelWidthPx 只算名字文本宽，池小字走 poolWidthPx；样式里关掉的那一栏按 0 计入——
   * 量出来的宽度必须就是画出来的宽度。
   */
  static widthOf(fontSizePx: number, labelWidthPx: number, poolWidthPx: number,
    withAvatar: boolean, withEffect: boolean = false,
    style: CastCapsuleStyle = CastCapsuleStyle.defaultStyle()): number {
    const h = CastCapsuleGeometry.heightPx(fontSizePx);
    const hasAvatar = withAvatar && style.showAvatar;
    // 全部关掉只剩头像时，这颗胶囊就是一块正方形：圆角 0 是正方形，拉满是圆，中间是圆角矩形。
    if (hasAvatar && CastCapsuleGeometry.isAvatarOnly(style, poolWidthPx > 0, withEffect)) {
      return h;
    }
    const lead = hasAvatar ? CastCapsuleGeometry.textLeftPx(h, style) - h * CastCapsuleGeometry.PAD_RATIO : 0;
    const name = style.showName ? labelWidthPx : 0;
    const pool = style.showPool && poolWidthPx > 0
      ? h * CastCapsuleGeometry.POOL_GAP_RATIO + poolWidthPx
      : 0;
    const tail = withAvatar ? 0 : h * CastCapsuleGeometry.TAIL_RATIO;
    const badge = withEffect ? h * (CastCapsuleGeometry.EFFECT_RATIO + CastCapsuleGeometry.EFFECT_GAP_RATIO) : 0;
    return h * CastCapsuleGeometry.PAD_RATIO * 2 + lead + name + pool + badge + tail;
  }

  /**
   * 未分配占位胶囊宽：里面只有一个人形图标，没有任何文字（点它就是给这句分配角色）。
   *
   * 与「只显头像」的角色那颗同一条规则：宽 = 高，所以底板圆角 0 是正方形、拉满是正圆。
   * 图标落点由 CastCapsuleStyle.avatarLeft 夹在 [0, h - 图标直径] 内，
   * 头像位移拉满也不会把图标挤出这颗胶囊。
   */
  static placeholderWidthPx(fontSizePx: number,
    style: CastCapsuleStyle = CastCapsuleStyle.defaultStyle()): number {
    return CastCapsuleGeometry.heightPx(fontSizePx);
  }
}
