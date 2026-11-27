/**
 * 一颗胶囊的显示样式。数值全部用百分比表达，正文字号怎么变，比例关系都不变。
 *
 * 对齐上游 `feature/reader/core/cast/CastCapsuleStyle.kt`。
 * 圆角/头像圆角：100 = 现行那颗胶囊与圆形头像，0 = 矩形/直角。
 * 头像大小：100 = 现行那格（胶囊高 × 0.66），拉大撑满胶囊高，拉小只剩一个点。
 * 位移以「胶囊高」为单位，所以字号变大时头像位移同步变大，不会在小字号下跑出胶囊。
 */
export class CastCapsuleStyle {
  /** 胶囊底板圆角百分比：100 = 高的一半（正圆两端）。 */
  cornerRadius: number = CastCapsuleStyle.FULL;
  /** 底色，0 = 跟随主题（沿用正文反色派生的那层淡底）。 */
  bgColor: number = 0;
  bgColorNight: number = 0;
  bgImage: string = '';
  bgImageNight: string = '';
  /** 头像圆角百分比：100 = 圆，0 = 直角方块。 */
  avatarRadius: number = CastCapsuleStyle.FULL;
  /** 头像直径相对现行那格（胶囊高 × avatarRatio）的百分比。 */
  avatarScale: number = CastCapsuleStyle.FULL;
  avatarDx: number = 0;
  avatarDy: number = 0;
  /** 以下三个开关只作用于角色胶囊：关掉的那一栏连宽度一起省掉，不是画了再藏。 */
  showAvatar: boolean = true;
  showName: boolean = true;
  showPool: boolean = true;

  static readonly FULL: number = 100;
  static readonly SHIFT_FULL: number = 50;
  /** 头像大小可调区间：拉满是刚好填满胶囊高，拉小只剩一个点。 */
  static readonly AVATAR_SCALE_MIN: number = 30;
  static readonly AVATAR_SCALE_MAX: number = 150;

  /** 胶囊底板的圆角半径：100 时正好是高的一半（现在的样子）。 */
  cornerPx(height: number): number {
    return height / 2 * (CastCapsuleStyle.clamp(this.cornerRadius, 0, CastCapsuleStyle.FULL) /
      CastCapsuleStyle.FULL);
  }

  /** 头像的圆角半径：100 = 圆，0 = 直角方块。 */
  avatarCornerPx(diameter: number): number {
    return diameter / 2 * (CastCapsuleStyle.clamp(this.avatarRadius, 0, CastCapsuleStyle.FULL) /
      CastCapsuleStyle.FULL);
  }

  /** 头像直径：唯一取法，测量侧与绘制侧都从这里拿，否则宽度会量得和画的不一样。 */
  avatarDiameter(height: number): number {
    // CastCapsuleGeometry.avatarRatio 与这里必须同源，避免循环依赖时用字面量兜底。
    return height * CastCapsuleStyle.AVATAR_RATIO *
      (CastCapsuleStyle.clamp(this.avatarScale, CastCapsuleStyle.AVATAR_SCALE_MIN,
        CastCapsuleStyle.AVATAR_SCALE_MAX) / CastCapsuleStyle.FULL);
  }

  /**
   * 头像左沿相对胶囊左沿的偏移，夹到「头像右沿不出胶囊」。
   *
   * 角色那颗只有一种落点：按整格垂直居中的那条线，与 showName / showPool 无关——
   * 胶囊是行内元素、左沿不动，头像必须一直在同一个位置。
   * 共用这一口径的三处：测量侧 CastCapsuleGeometry.widthOf、绘制侧画布、预览侧。
   */
  avatarLeft(height: number): number {
    const diameter = this.avatarDiameter(height);
    const shifted = (height - diameter) / 2 + height * this.avatarDx / CastCapsuleStyle.SHIFT_FULL;
    return CastCapsuleStyle.clamp(shifted, 0, Math.max(0, height - diameter));
  }

  /**
   * 头像中心相对垂直中心的偏移。
   *
   * 角色那颗与未分配占位那颗共用 avatarLeft：两颗都是正方形底板，
   * 图标必须落在同一格中心，各走一套落点就会一高一低。
   */
  avatarCenterOffset(height: number): number {
    const room = (height - this.avatarDiameter(height)) / 2;
    return CastCapsuleStyle.clamp(height * this.avatarDy / CastCapsuleStyle.SHIFT_FULL, -room, room);
  }

  /** 深浅模式各自的底色与底图（0 / 空串 = 跟随主题、无底图）。 */
  backgroundColor(isNight: boolean): number {
    if (isNight) {
      return this.bgColorNight !== 0 ? this.bgColorNight : this.bgColor;
    }
    return this.bgColor;
  }

  backgroundImage(isNight: boolean): string {
    if (isNight) {
      return this.bgImageNight.length > 0 ? this.bgImageNight : this.bgImage;
    }
    return this.bgImage;
  }

  /** 这一份跟「从没设过」完全一致：走默认绘制路径。 */
  isDefault(): boolean {
    return this.equals(CastCapsuleStyle.defaultStyle());
  }

  equals(other: CastCapsuleStyle): boolean {
    return this.cornerRadius === other.cornerRadius &&
      this.bgColor === other.bgColor &&
      this.bgColorNight === other.bgColorNight &&
      this.bgImage === other.bgImage &&
      this.bgImageNight === other.bgImageNight &&
      this.avatarRadius === other.avatarRadius &&
      this.avatarScale === other.avatarScale &&
      this.avatarDx === other.avatarDx &&
      this.avatarDy === other.avatarDy &&
      this.showAvatar === other.showAvatar &&
      this.showName === other.showName &&
      this.showPool === other.showPool;
  }

  copyFrom(other: CastCapsuleStyle): void {
    this.cornerRadius = other.cornerRadius;
    this.bgColor = other.bgColor;
    this.bgColorNight = other.bgColorNight;
    this.bgImage = other.bgImage;
    this.bgImageNight = other.bgImageNight;
    this.avatarRadius = other.avatarRadius;
    this.avatarScale = other.avatarScale;
    this.avatarDx = other.avatarDx;
    this.avatarDy = other.avatarDy;
    this.showAvatar = other.showAvatar;
    this.showName = other.showName;
    this.showPool = other.showPool;
  }

  /** 头像直径相对胶囊高的基准比例，与 CastCapsuleGeometry.avatarRatio 同值。 */
  private static readonly AVATAR_RATIO: number = 0.66;

  static defaultStyle(): CastCapsuleStyle {
    return new CastCapsuleStyle();
  }

  /** 空值兜底：上游 CastCapsuleStyle.safe(style) = style ?: Default。 */
  static safe(style: CastCapsuleStyle | undefined): CastCapsuleStyle {
    return style !== undefined ? style : CastCapsuleStyle.defaultStyle();
  }

  private static clamp(value: number, min: number, max: number): number {
    if (value < min) {
      return min;
    }
    return value > max ? max : value;
  }
}
