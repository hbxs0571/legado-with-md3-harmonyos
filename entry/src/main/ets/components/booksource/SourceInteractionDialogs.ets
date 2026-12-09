/**
 * 书源脚本的两个交互对话框，对齐上游：
 * - 跳转确认：`ui/association/OpenUrlConfirmDialog.kt`（+ `res/layout/dialog_open_url_confirm.xml`）
 * - 图片验证码：`ui/association/VerificationCodeDialog.kt`（+ `res/layout/dialog_verification_code_view.xml`）
 *
 * 上游这两个都是 `DialogFragment`，由 `JsExtensions.openUrl` / `JsExtensions.getVerificationCode`
 * 在 IO 线程 `startActivity` 拉起，脚本线程 `LockSupport.parkNanos` 自旋等结果。本地没有
 * Activity 栈可用，改成「引擎回传意图 → 宿主弹 `openCustomDialog` → Promise 等到用户操作」，
 * 语义一致（都是阻塞脚本、拿到用户输入再继续）。
 *
 * 两个对话框的按钮文案、标题、正文模板、菜单项都照上游原文，不自行改写。
 */
import image from '@ohos.multimedia.image';
import util from '@ohos.util';
import { BODY_LARGE, BODY_MEDIUM, LABEL_LARGE, TITLE_LARGE } from '../typography/TypographyTokens';
import { Strings } from '../../lib/Strings';

/**
 * 跳转确认对话框，对齐 `OpenUrlConfirmDialog.kt:67-75`：
 * 标题「跳转确认」、副标题书源名、正文「<书源名> 正在请求跳转链接/应用，是否跳转？」、
 * 底部「取消」「确认」两个 TonalButton（`:res/layout/dialog_open_url_confirm.xml`）。
 */
@Component
export struct SourceOpenUrlConfirmDialog {
  @StorageProp('themeColorSurfaceContainerHigh') themeColorSurfaceContainerHigh: string = '#E9EAF0';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DDE1F9';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#141B34';

  /** 上游 `viewModel.sourceName`。 */
  @Prop sourceName: string = '';
  /** 上游 `viewModel.uri`，正文里原样展示，便于用户判断目标。 */
  @Prop url: string = '';

  onCancel: () => void = () => {};
  onConfirm: () => void = () => {};
  /** 上游菜单 `menu_disable_source` / `menu_delete_source`。 */
  onDisableSource: () => void = () => {};
  onDeleteSource: () => void = () => {};

  build() {
    Column() {
      // 上游 Toolbar：title「跳转确认」（布局里写死），subtitle 运行时设为书源名。
      Text('跳转确认')
        .fontSize(TITLE_LARGE).fontColor(this.themeColorOnSurface)
        .width('100%').textAlign(TextAlign.Start)
      if (this.sourceName.length > 0) {
        Text(this.sourceName)
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%').textAlign(TextAlign.Start).margin({ top: 2 })
      }
      // 上游 `binding.message.text = "${viewModel.sourceName} 正在请求跳转链接/应用，是否跳转？"`。
      Text(this.sourceName + ' 正在请求跳转链接/应用，是否跳转？')
        .fontSize(BODY_LARGE).fontColor(this.themeColorOnSurface)
        .width('100%').textAlign(TextAlign.Start)
        .margin({ top: 16 })
      // 目标地址：上游布局里没有这一行，但没有它用户无从判断要不要跳。
      // 按 AGENTS.md 的「错误处理与空状态文案」属合法新增，且不影响上游行为。
      Text(this.url)
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
        .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
        .copyOption(CopyOptions.LocalDevice)
        .margin({ top: 8 })

      // 上游菜单两项（`R.menu.open_url_confirm`）：禁用源、删除源。
      Row({ space: 8 }) {
        this.menuChip(Strings.get('disable_source'), () => this.onDisableSource())
        this.menuChip(Strings.get('delete_source'), () => this.onDeleteSource())
      }
      .width('100%').margin({ top: 16 })

      // 上游 `FlexboxLayout(justifyContent = flex_end)`：两个 TonalButton 右对齐。
      Row({ space: 8 }) {
        Button('取消')
          .type(ButtonType.Normal).height(40).layoutWeight(1)
          .fontSize(LABEL_LARGE).fontColor(this.themeColorOnSecondaryContainer)
          .backgroundColor(this.themeColorSecondaryContainer).borderRadius(20)
          .onClick(() => { this.onCancel(); })
        Button('确认')
          .type(ButtonType.Normal).height(40).layoutWeight(1)
          .fontSize(LABEL_LARGE).fontColor(this.themeColorOnPrimary)
          .backgroundColor(this.themeColorAccent).borderRadius(20)
          .onClick(() => { this.onConfirm(); })
      }
      .width('100%').margin({ top: 24 })
    }
    .width(312).padding(24)
    .backgroundColor(this.themeColorSurfaceContainerHigh)
    .borderRadius(28)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  menuChip(label: string, action: () => void) {
    Text(label)
      .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .borderRadius(8)
      .onClick(() => { action(); })
  }
}

/**
 * 图片验证码对话框，对齐 `VerificationCodeDialog.kt` + `dialog_verification_code_view.xml`：
 * 标题「输入验证码」、副标题书源名、图片 100dp 高 fitCenter、输入框 hint「验证码」、
 * 菜单「确认」「禁用源」「删除源」。
 *
 * 图片既可能是 `data:image/svg+xml;base64,...`（哔哩哔哩源就是），也可能是网络地址：
 * 前者直接解 base64 交给 `image.createImageSource(bytes)`，后者先按书源 Cookie 下载。
 */
@Component
export struct SourceVerificationCodeDialog {
  @StorageProp('themeColorSurfaceContainerHigh') themeColorSurfaceContainerHigh: string = '#E9EAF0';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#F1F2F6';

  @Prop sourceName: string = '';
  /** 上游 `imageUrl`：data URI 或 http(s) 地址。 */
  @Prop imageUrl: string = '';
  /** 书源 URL，用于给图片请求带上该书源的 Cookie（上游 `OkHttpModelLoader.sourceOriginOption`）。 */
  @Prop sourceUrl: string = '';

  onCancel: () => void = () => {};
  onConfirm: (code: string) => void = (_code: string) => {};
  onDisableSource: () => void = () => {};
  onDeleteSource: () => void = () => {};

  @State private code: string = '';
  @State private pixelMap: image.PixelMap | undefined = undefined;
  @State private loadError: string = '';
  private loading: boolean = false;

  aboutToAppear(): void {
    this.loadImage();
  }

  /**
   * 拉验证码图。
   *
   * 上游 `VerificationCodeDialog.kt:86-107 loadImage` 走 Coil + `OkHttpModelLoader.sourceOriginOption`，
   * 本地没有 Coil：data URI 直接解 base64，网络地址用引擎的 `HttpClient.executeBinary`
   * （它按 `cookieSource` 自动带书源 Cookie）。
   */
  private async loadImage(): Promise<void> {
    if (this.loading) {
      return;
    }
    this.loading = true;
    this.loadError = '';
    let bytes: Uint8Array | undefined = undefined;
    try {
      if (this.imageUrl.startsWith('data:')) {
        const comma = this.imageUrl.indexOf(',');
        if (comma < 0) {
          this.loadError = '验证码图片地址无效';
          return;
        }
        bytes = new util.Base64Helper().decodeSync(this.imageUrl.substring(comma + 1));
      } else {
        // ArkTS 禁解构声明（arkts-no-destruct-decls），动态导入后按命名空间取。
        const engine = await import('@legado/sourceengine');
        const response = await new engine.HttpClient().executeBinary({
          url: this.imageUrl,
          method: 'GET',
          headers: {},
          cookieSource: this.sourceUrl
        });
        // `HttpBinaryResponse` 的字节字段是 `data`（不是 body），见 HttpClient.ts:80-88。
        if (!response.success) {
          this.loadError = '验证码图片加载失败：' + (response.error ?? `HTTP ${response.statusCode}`);
          return;
        }
        bytes = response.data;
      }
      if (bytes === undefined || bytes.byteLength === 0) {
        this.loadError = '验证码图片为空';
        return;
      }
      const source: image.ImageSource | undefined = image.createImageSource(bytes.buffer as ArrayBuffer);
      if (source === undefined) {
        this.loadError = '无法解析验证码图片';
        return;
      }
      try {
        const decoded: image.PixelMap | undefined = await source.createPixelMap();
        if (decoded === undefined) {
          this.loadError = '无法解码验证码图片';
          return;
        }
        this.pixelMap = decoded;
      } finally {
        await source.release();
      }
    } catch (error) {
      this.loadError = '验证码图片加载失败：' + (error instanceof Error ? error.message : String(error));
    } finally {
      this.loading = false;
    }
  }

  build() {
    Column() {
      Text(Strings.get('input_verification_code'))
        .fontSize(TITLE_LARGE).fontColor(this.themeColorOnSurface)
        .width('100%').textAlign(TextAlign.Start)
      if (this.sourceName.length > 0) {
        Text(this.sourceName)
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%').textAlign(TextAlign.Start).margin({ top: 2 })
      }
      // 上游 `AppCompatImageView` 高 100dp、`scaleType=fitCenter`；点图放大在本地改为重新拉图。
      Stack() {
        if (this.pixelMap !== undefined) {
          Image(this.pixelMap)
            .height(100).width('100%').objectFit(ImageFit.Contain)
            .onClick(() => { this.loadImage(); })
        } else if (this.loadError.length > 0) {
          Text(this.loadError)
            .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
            .width('100%').textAlign(TextAlign.Center)
            .onClick(() => { this.loadImage(); })
        } else {
          LoadingProgress().width(32).height(32).color(this.themeColorAccent)
        }
      }
      .height(100).width('100%').margin({ top: 16 })

      // 上游 `TextInputLayout` + `TextInputEditText(hint = R.string.verification_code)`。
      TextInput({ text: this.code, placeholder: Strings.get('verification_code') })
        .height(48).width('100%')
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
        .backgroundColor(this.themeColorSurfaceSecondary)
        .borderRadius(8).margin({ top: 16 })
        .onChange((value: string) => { this.code = value; })
        .onSubmit(() => { this.onConfirm(this.code.trim()); })

      Row({ space: 8 }) {
        this.menuChip(Strings.get('disable_source'), () => this.onDisableSource())
        this.menuChip(Strings.get('delete_source'), () => this.onDeleteSource())
      }
      .width('100%').margin({ top: 12 })

      Row({ space: 8 }) {
        Button('取消')
          .type(ButtonType.Normal).height(40).layoutWeight(1)
          .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .backgroundColor(Color.Transparent)
          .borderRadius(20).border({ width: 1.5, color: this.themeColorAccent })
          .onClick(() => { this.onCancel(); })
        Button('确认')
          .type(ButtonType.Normal).height(40).layoutWeight(1)
          .fontSize(LABEL_LARGE).fontColor(this.themeColorOnPrimary)
          .backgroundColor(this.themeColorAccent).borderRadius(20)
          .enabled(this.code.trim().length > 0)
          .opacity(this.code.trim().length > 0 ? 1 : 0.38)
          .onClick(() => { this.onConfirm(this.code.trim()); })
      }
      .width('100%').margin({ top: 16 })
    }
    .width(312).padding(24)
    .backgroundColor(this.themeColorSurfaceContainerHigh)
    .borderRadius(28)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  menuChip(label: string, action: () => void) {
    Text(label)
      .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .borderRadius(8)
      .onClick(() => { action(); })
  }
}
