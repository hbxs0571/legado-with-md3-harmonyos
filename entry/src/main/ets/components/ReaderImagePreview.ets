/*
 * 阅读页图片大图预览。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage）：预览态原本是 ReaderPage 的
 * 11 个 @State/私有字段 + 91 行 build 内联视图，与页面其余部分只有「打开」与
 * 「关闭」两个交互点，抽出后 ReaderPage 只留一个 `imagePreviewVisible` 判定。
 *
 * 上游对应物：`ui/book/read/sheet/PhotoSheet.kt`（长按弹系统分享）+ `PhotoView.kt`
 * 的缩放/平移手势（`:38`/`:501-506` 钳制 1..2.5、`:1204-1235` 双击切换）。
 * 本地把「长按弹分享」换成右下角常驻 SaveButton（SaveButton 安全控件免
 * WRITE_IMAGEVIDEO 权限），理由见下方保存按钮处的注释。
 */

import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { Strings } from '../lib/Strings';
import { LABEL_LARGE, TITLE_MEDIUM } from './typography/TypographyTokens';

/** 大图预览缩放上限：上游 `PhotoView.kt:38`/`:501-506` 钳制在 1..2.5。 */
const IMAGE_PREVIEW_MAX_SCALE: number = 2.5;

@Component
export struct ReaderImagePreview {
  /** 是否显示；由 ReaderPage 控制，关闭时通过 `onClose` 回写。 */
  @Prop visible: boolean = false;
  /**
   * 预览图 uri；空串表示没有图。
   * 换图时复位缩放与位移——不复位的话第二张图会继承上一张的 transform，看着像坏了。
   */
  @Prop @Watch('onUriChanged') uri: string = '';
  /** 保存成功/失败等提示回调，接到 ReaderPage 的 `aiToast` 同一出口。 */
  onNotice: (message: string) => void = (_message: string) => {};
  /** 关闭回调（ReaderPage 侧清理 uri 与缩放态）。 */
  onClose: () => void = () => {};

  /** 缩放倍数。 */
  @State previewScale: number = 1;
  /** 拖动位移（px），与缩放一起组成预览的 transform。 */
  @State previewOffsetX: number = 0;
  @State previewOffsetY: number = 0;
  /** 手势开始时的基准值，供 PinchGesture / PanGesture 叠加。 */
  private baseScale: number = 1;
  private baseOffsetX: number = 0;
  private baseOffsetY: number = 0;

  build() {
    Column() {
      Row() {
        Text('图片预览').fontSize(TITLE_MEDIUM).fontColor('#ECEEF2').layoutWeight(1)
        Image($r('app.media.profile_close')).width(22).height(22).fillColor('#ECEEF2')
          .padding(8).onClick(() => this.close())
      }.width('100%').height(48).padding({ left: 16, right: 16 })
      Stack({ alignContent: Alignment.Center }) {
        // 点击空白处关闭（保留现有行为）
        Column()
          .width('100%')
          .height('100%')
          .onClick(() => this.close())
        Image(this.uri)
          .objectFit(ImageFit.Contain)
          .width('100%')
          .height('100%')
          .scale({ x: this.previewScale, y: this.previewScale })
          .translate({ x: this.previewOffsetX, y: this.previewOffsetY })
          // 双指缩放：fingers 默认 2，钳制下限 1、上限 2.5（PhotoView.kt:501-506）。
          .gesture(
            PinchGesture({ fingers: 2 })
              .onActionStart(() => {
                this.baseScale = this.previewScale;
              })
              .onActionUpdate((event: GestureEvent) => {
                const next = Math.max(1, Math.min(IMAGE_PREVIEW_MAX_SCALE, this.baseScale * event.scale));
                this.previewScale = next;
                // 缩回 1 时位移必须归零，否则图会停在屏幕外。
                if (next <= 1) {
                  this.previewOffsetX = 0;
                  this.previewOffsetY = 0;
                }
              })
          )
          // 放大后单指拖动平移；缩放为 1 时不响应，交给上层点击关闭。
          .gesture(
            PanGesture()
              .onActionStart(() => {
                this.baseOffsetX = this.previewOffsetX;
                this.baseOffsetY = this.previewOffsetY;
              })
              .onActionUpdate((event: GestureEvent) => {
                if (this.previewScale <= 1) { return; }
                this.previewOffsetX = this.baseOffsetX + event.offsetX;
                this.previewOffsetY = this.baseOffsetY + event.offsetY;
              })
          )
          // 双击：放大到 2.5 与回正之间切换（PhotoView.kt:1204-1235）。
          .gesture(
            TapGesture({ count: 2 })
              .onAction(() => {
                if (this.previewScale > 1) {
                  this.previewScale = 1;
                  this.previewOffsetX = 0;
                  this.previewOffsetY = 0;
                } else {
                  this.previewScale = IMAGE_PREVIEW_MAX_SCALE;
                }
              })
          )
      }
      .layoutWeight(1)
      .width('100%')
      // 长按保存：SaveButton 安全控件（免 WRITE_IMAGEVIDEO 权限）。
      // 上游是长按弹系统分享面板（PhotoSheet.kt:82-97），本地改成右下角常驻按钮，
      // 因为 ArkUI 的 LongPressGesture 与 PanGesture 在同一节点上容易互相吞掉。
      Row() {
        SaveButton({
          icon: SaveIconStyle.FULL_FILLED,
          text: SaveDescription.SAVE_IMAGE,
          buttonType: ButtonType.Capsule
        })
          .onClick(async (event: ClickEvent, result: SaveButtonOnClickResult) => {
            if (result === SaveButtonOnClickResult.SUCCESS) {
              await this.saveToGallery();
            } else {
              this.onNotice('未获得保存授权');
            }
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .padding({ right: 16, bottom: 12 })
    }
    .width('100%').height('100%')
    .padding({ top: 28, bottom: 20 })
    .backgroundColor('#FF000000')
    .onClick(() => {})
    .zIndex(1000)
  }

  /** 关闭：复位缩放态，由 `onClose` 通知 ReaderPage 撤掉挂载。 */
  private close(): void {
    this.previewScale = 1;
    this.previewOffsetX = 0;
    this.previewOffsetY = 0;
    this.baseScale = 1;
    this.baseOffsetX = 0;
    this.baseOffsetY = 0;
    this.onClose();
  }

  /** 换图即复位缩放与位移。 */
  onUriChanged(): void {
    this.resetTransform();
  }

  /** 重新打开时复位。 */
  private resetTransform(): void {
    this.previewScale = 1;
    this.previewOffsetX = 0;
    this.previewOffsetY = 0;
    this.baseScale = 1;
    this.baseOffsetX = 0;
    this.baseOffsetY = 0;
  }

  /**
   * 把当前预览的图存进相册。SaveButton 已给临时媒体库授权，
   * 走 createAsset + fileIo 写入，不需要 WRITE_IMAGEVIDEO 常规权限。
   * 转 JPEG 字节沿用 EpubExporter.packAsJpeg 的成熟写法。
   */
  private async saveToGallery(): Promise<void> {
    const current = this.uri;
    if (current.length === 0) { return; }
    let source: image.ImageSource | undefined;
    let pixelMap: image.PixelMap | undefined;
    let packer: image.ImagePacker | undefined;
    try {
      source = image.createImageSource(current);
      if (source === undefined) { this.onNotice('保存失败：无法读取图片'); return; }
      pixelMap = await source.createPixelMap();
      if (pixelMap === undefined) { this.onNotice('保存失败：无法解码图片'); return; }
      packer = image.createImagePacker();
      const options: image.PackingOption = { format: 'image/jpeg', quality: 100 };
      const packed = await packer.packToData(pixelMap, options);
      if (packed === undefined) { this.onNotice('保存失败：无法编码图片'); return; }
      const bytes = new Uint8Array(packed);
      const helper = photoAccessHelper.getPhotoAccessHelper(getContext(this));
      const title = 'IMG_' + Date.now();
      const assetUri = await helper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg', { title: title });
      const file = fileIo.openSync(assetUri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(file.fd, bytes.buffer);
      } finally {
        fileIo.closeSync(file);
      }
      this.onNotice(Strings.get('saved_to_album'));
    } catch (error) {
      this.onNotice('保存失败：' + JSON.stringify(error));
    } finally {
      if (packer !== undefined) { await packer.release(); }
      if (pixelMap !== undefined) { await pixelMap.release(); }
      if (source !== undefined) { source.release(); }
    }
  }
}
