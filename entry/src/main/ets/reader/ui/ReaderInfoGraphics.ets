/**
 * 页眉页脚图形与电量字形（从 ReaderPage 抽出的全局 @Builder）。
 *
 * 搬出理由：批 12 判据③ 要求 `pages/ReaderPage.ets` ≤3000 行，而 `@Builder`
 * 只能随 `struct` 一起放在页面内。ArkUI 的全局 `@Builder`（顶格 `@Builder function`）
 * 可以跨文件 `export` / `import` 后直接调用，因此无 `this.` 依赖的 Builder 可以整族搬走，
 * 不必改成子组件、也不引入新的 `@Prop`。逐字照抄上游 `ReaderCanvasSurface.kt:3540-3790`。
 */

/**
 * 电池图形本体（上游 drawBatteryGlyph，ReaderCanvasSurface.kt:3696-3746）。
 * 尺寸 28×12dp：外框 24×12 + 电极 2×5；内填充 x=4.2、宽=17*百分比/100、高=8；
 * drawNumberInside 时数字 8dp 粗体居中于 x=12.8dp。
 */
@Builder
export function readerInfoBatteryGlyph(percent: number, tint: string, drawNumberInside: boolean, fillInner: boolean) {
  Row() {
    Stack({ alignContent: Alignment.TopStart }) {
      Row().width(24).height(12).border({ width: 1, color: tint, radius: 2 }).opacity(0.76)
      if (fillInner) {
        Row()
          .width(17 * Math.max(0, Math.min(100, percent)) / 100)
          .height(8)
          .margin({ left: 4.2, top: 2 })
          .backgroundColor(tint)
          .borderRadius(1)
          .opacity(0.76)
      }
      if (drawNumberInside) {
        Text(`${Math.max(0, Math.min(100, percent))}`)
          .fontSize(8).fontWeight(FontWeight.Bold).fontColor(tint)
          .width(25.6).textAlign(TextAlign.Center).maxLines(1).opacity(0.76)
      }
    }.width(24).height(12)
    Column().width(2).height(5).backgroundColor(tint).borderRadius(1).margin({ left: 1 }).opacity(0.76)
  }.height(12).width(28).justifyContent(FlexAlign.Start)
}
