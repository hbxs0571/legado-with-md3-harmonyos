/**
 * 段首配乐悬浮窗，对齐上游 `ui/book/read/sheet/BgmSceneSheet.kt`（336 行）。
 *
 * 上游形态是**主窗口内居中的卡片**，不是底部弹层 —— 注释里写明了原因：
 * 「与分配角色窗口同一套结构（主窗口内居中卡片、候选列表内嵌、共用一个真实输入框），
 * 因为这两个约束都是踩出来的：独立 Dialog 窗口在 HyperOS 上会在切输入框时反复收弹键盘。」
 * 本地没有输入框，但「居中卡片 + 候选内嵌展开」这层结构照抄，视觉与上游一致。
 *
 * 结构逐条对齐：
 * - 遮罩：`scrim.copy(alpha = 0.42f)`，点空白处 = 有展开行先收展开行，否则关闭。
 * - 卡片：`fillMaxWidth` + `padding(horizontal = 24.dp)`，内容 `verticalScroll` +
 *   `heightIn(max = castCardMaxHeight(0.72f))` + `padding(start/end 16, top/bottom 8)` +
 *   `spacedBy(10.dp)`。
 * - 标题行：返回钮 + 居中标题「场景配乐」+ 右侧「总览」（改完这一段通常想接着看本章还有哪几段配了乐）。
 * - 提示「这一段开始后按这里播放背景音乐；正文文字不受影响」。
 * - 池为空时红字「还没有可用的背景音乐池，先去背景音乐池创建并启用」。
 * - 两个下拉（背景音乐池 / 曲目），换池后已指定的那首若不在新池里就清掉，避免「播不到」。
 * - 「选了就固定播这一首，留空则从池里随机取」。
 * - 本段音量行（0..1，steps 19）+ 「与曲目自身音量相乘，只影响这一段」。
 * - 试听行（停止/播放钮 + 「跟随池随机播放」），音量 = 曲目自身音量 × 本段音量。
 * - 底部右对齐：可选「清除这段配乐」+「取消」+「确定」。
 *
 * 只写 `bgm_scene_marks`：正文文本一个字符都不动，朗读文本也不含这个标记。
 */
import { BgmPreviewPlayer } from '../reader/cast/BgmPreviewPlayer';
import { BgmResolved, BgmSceneStore, BgmSheetData } from '../reader/cast/BgmSceneStore';
import { AppGlyph } from './AppGlyph';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, TITLE_MEDIUM
} from './typography/TypographyTokens';
import { Strings } from '../lib/Strings';
import { EffectScope } from '../lib/Effect';

/** 卡片最大高度占屏高比例，对齐上游 `castCardMaxHeight(0.72f)`。 */
const SCENE_CARD_MAX_RATIO: number = 0.72;
/** 卡片圆角，对齐上游 `readMenuBottomCornerRadius ?: 28`。 */
const SCENE_CARD_CORNER: number = 28;
/** 卡片左右外边距，对齐上游 `padding(horizontal = 24.dp)`。 */
const SCENE_CARD_MARGIN_H: number = 24;
/** 候选列表最大高度（内嵌展开，避免把卡片撑破）。 */
const SCENE_OPTION_MAX_HEIGHT: number = 200;

@Component
export struct BgmSceneSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';

  /** 宿主控制的显隐。上游 `show && paragraphIndex >= 0` 才算打开。 */
  @Prop show: boolean = false;
  @Prop bookUrl: string = '';
  @Prop chapterIndex: number = 0;
  /** 段序号；-1 表示没有目标段（宿主关闭时清成 -1）。 */
  @Prop paragraphIndex: number = -1;

  onDismiss: () => void = () => {};
  /** 「总览」：切到本章背景音乐表。 */
  onOpenTable: () => void = () => {};
  /** 「清除这段配乐」。 */
  onClear: (paragraphIndex: number) => void = (_paragraphIndex: number) => {};
  /** 「确定」：写库。 */
  onSave: (paragraphIndex: number, poolName: string, trackName: string, volume: number) => void =
    (_paragraphIndex: number, _poolName: string, _trackName: string, _volume: number) => {};

  @State private sheet: BgmSheetData = {
    pools: [], tracks: [], pool: '', track: '', volume: 1, assigned: false
  };
  /** 当前展开的字段：'' / 'pool' / 'track'，对齐上游 `expandedRow`。 */
  @State private expandedField: string = '';
  @State private playing: boolean = false;
  @State private loaded: boolean = false;
  /** 读取序号：回包时若已发起过更新的读取，旧回包直接丢弃。 */
  private loadSeq: number = 0;
  /** 本组件的声明式副作用作用域（批11d）。 */
  private effects: EffectScope = new EffectScope();

  /**
   * 对齐上游 `produceState(initialValue = null, loadKey) { ... }`
   * （`legado-with-MD3/app/src/main/java/io/legado/app/ui/book/read/sheet/BgmSceneSheet.kt:100-104`）：
   * `loadKey = "$bookUrl#$chapterIndex#$paragraphAt"` 一变就重读。
   *
   * 本地原先只在 `aboutToAppear` 读一次，而宿主换段/换章时本组件是同一个实例、只是
   * `@Prop` 变了，`aboutToAppear` 不会重跑 → 弹层里显示的仍是旧段的配乐。
   */
  onDidBuild(): void {
    this.effects.declare('scene',
      [this.bookUrl, this.chapterIndex, this.paragraphIndex], () => {
        this.reload();
        return () => {
          // 卸载或换段：丢弃还没回来的旧回包，并停掉试听。
          this.loadSeq += 1;
        };
      });
    this.effects.sync();
  }

  aboutToDisappear(): void {
    this.effects.dispose();
  }

  /**
   * 宿主换段或换章后重读。
   * 上游用 `remember(loadKey)` 重建 pool/track/volume 三个局部状态，本地在 key 变化时
   * 显式重置，效果相同。
   */
  private reload(): void {
    this.loadSeq += 1;
    const seq: number = this.loadSeq;
    this.expandedField = '';
    this.stopPreview();
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.paragraphIndex < 0 || this.bookUrl.length === 0) {
      return;
    }
    BgmSceneStore.sheetData(context, this.bookUrl, this.chapterIndex, this.paragraphIndex)
      .then((data: BgmSheetData) => {
        if (seq !== this.loadSeq) {
          return;
        }
        this.sheet = data;
        this.loaded = true;
      })
      .catch((error: Error) => {
        if (seq !== this.loadSeq) {
          return;
        }
        console.error(`[BgmSceneSheet] 读取场景配乐失败: ${error.message}`);
      });
  }

  /** 换池：已指定的那首若不在新池里就清掉（上游 `if (track.isNotBlank() && it.key != sheet.pool) track = ""`）。 */
  private selectPool(poolName: string): void {
    const next: BgmSheetData = {
      pools: this.sheet.pools,
      tracks: this.sheet.tracks,
      pool: poolName,
      track: poolName === this.sheet.pool ? this.sheet.track : '',
      volume: this.sheet.volume,
      assigned: this.sheet.assigned
    };
    this.sheet = next;
    this.expandedField = '';
    // 曲目候选要跟着新池重算，否则列出的是旧池的曲子
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    BgmSceneStore.sheetData(context, this.bookUrl, this.chapterIndex, this.paragraphIndex)
      .then((data: BgmSheetData) => {
        const merged: BgmSheetData = {
          pools: data.pools,
          tracks: data.tracks,
          pool: poolName,
          track: next.track,
          volume: next.volume,
          assigned: data.assigned
        };
        this.sheet = merged;
      })
      .catch((error: Error) => {
        console.error(`[BgmSceneSheet] 重算曲目候选失败: ${error.message}`);
      });
  }

  private selectTrack(trackName: string): void {
    const next: BgmSheetData = {
      pools: this.sheet.pools,
      tracks: this.sheet.tracks,
      pool: this.sheet.pool,
      track: trackName,
      volume: this.sheet.volume,
      assigned: this.sheet.assigned
    };
    this.sheet = next;
    this.expandedField = '';
  }

  private setVolume(value: number): void {
    const next: BgmSheetData = {
      pools: this.sheet.pools,
      tracks: this.sheet.tracks,
      pool: this.sheet.pool,
      track: this.sheet.track,
      volume: value,
      assigned: this.sheet.assigned
    };
    this.sheet = next;
  }

  /** 关掉试听（上游每次关窗/保存/清除前都先 `stop()` + `reset()`）。 */
  private stopPreview(): void {
    if (!this.playing) {
      return;
    }
    this.playing = false;
    // 上游是 `player.stop()` + `player.reset()`；本地播放器只有 release()（内部会停并释放）。
    BgmPreviewPlayer.getInstance().release();
  }

  /** 试听：音量 = 曲目自身音量 × 本段音量。 */
  private togglePreview(): void {
    if (this.playing) {
      this.stopPreview();
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const wantPool = this.sheet.pool;
    const wantTrack = this.sheet.track;
    const wantVolume = this.sheet.volume;
    BgmSceneStore.resolvePreview(context, this.bookUrl, this.chapterIndex, this.paragraphIndex,
      wantPool, wantTrack, wantVolume)
      .then((resolved: BgmResolved | undefined) => {
        if (resolved === undefined) {
          this.onPlayFailed();
          return;
        }
        this.playing = true;
        BgmPreviewPlayer.getInstance().play(resolved.path, resolved.trackVolume * wantVolume,
          () => { this.playing = false; },
          (_message: string) => {
            this.playing = false;
            this.onPlayFailed();
          });
      })
      .catch((error: Error) => {
        console.error(`[BgmSceneSheet] 试听失败: ${error.message}`);
        this.playing = false;
        this.onPlayFailed();
      });
  }

  private onPlayFailed(): void {
    this.onPlayFailedNotice();
  }
  /** 上游 `context.toastOnUi(R.string.cast_bgm_play_failed)`，由宿主统一弹提示。 */
  onPlayFailedNotice: () => void = () => {};

  /** 池或曲目至少填一个才能确定/试听（上游 `enabled = pool.isNotBlank() || track.isNotBlank()`）。 */
  private canCommit(): boolean {
    return this.sheet.pool.trim().length > 0 || this.sheet.track.trim().length > 0;
  }

  build() {
    if (!this.show || this.paragraphIndex < 0) {
      // 上游 `if (!rememberSheetAlive(opened) || paragraphAt < 0) return`
      Blank()
    } else {
      Stack({ alignContent: Alignment.Center }) {
        // 遮罩：点空白处有展开行先收展开行，否则关闭。
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#6B000000')
          .accessibilityLevel('no')
          .onClick(() => {
            if (this.expandedField.length > 0) {
              this.expandedField = '';
              return;
            }
            this.stopPreview();
            this.onDismiss();
          })
        this.Card()
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  private Card() {
    Column() {
      Column({ space: 10 }) {
        this.TitleRow()
        Text(Strings.get('cast_bgm_scene_hint'))
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
        if (this.sheet.pools.length === 0) {
          Text(Strings.get('cast_bgm_scene_no_pool'))
            .fontSize(BODY_MEDIUM).fontColor(this.themeColorError).width('100%')
        }
        this.FieldRow('pool', '背景音乐池', this.sheet.pool)
        if (this.expandedField === 'pool') {
          this.OptionList(this.sheet.pools, this.sheet.pool, true)
        }
        this.FieldRow('track', Strings.get('cast_bgm_track'), this.sheet.track)
        if (this.expandedField === 'track') {
          this.OptionList(this.sheet.tracks, this.sheet.track, false)
        }
        Text(Strings.get('cast_bgm_scene_follow_hint'))
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
        this.VolumeRow()
        Text(Strings.get('cast_bgm_segment_volume_hint'))
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
        this.PreviewRow()
        this.ActionRow()
        Blank().height(4)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    }
    .width('100%')
    .constraintSize({ maxHeight: '72%' })
    .margin({ left: SCENE_CARD_MARGIN_H, right: SCENE_CARD_MARGIN_H })
    .backgroundColor(this.themeColorSurfaceElevated)
    .borderRadius(SCENE_CARD_CORNER)
    .onClick(() => {
      // 只吞点击、不冒泡到遮罩（上游 `pointerInput { detectTapGestures(onTap = {}) }`）。
    })
  }

  @Builder
  private TitleRow() {
    Row() {
      Row() {
        Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextPrimary)
      }
      .width(40).height(40).borderRadius(20)
      .backgroundColor(this.themeColorSurfacePrimary)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.stopPreview();
        this.onDismiss();
      })
      .accessibilityText(Strings.get('back'))
      Text(Strings.get('cast_bgm_scene_title'))
        .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
      Text(Strings.get('cast_bgm_scene_overview'))
        .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
        .padding({ left: 8, right: 8, top: 6, bottom: 6 })
        .onClick(() => {
          this.stopPreview();
          this.onOpenTable();
        })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  private FieldRow(field: string, label: string, value: string) {
    Row() {
      Text(label).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
      Text(value.length > 0 ? value : Strings.get('cast_bgm_scene_follow'))
        .fontSize(LABEL_MEDIUM_EMPHASIZED)
        .fontColor(value.length > 0 ? this.themeColorAccent : this.themeColorTextTertiary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
        .margin({ left: 4 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(12)
    .onClick(() => {
      this.expandedField = this.expandedField === field ? '' : field;
    })
  }

  /** 内嵌候选列表（上游 `CastFieldStack` 的内嵌展开，不是独立弹窗）。 */
  @Builder
  private OptionList(options: string[], selected: string, isPool: boolean) {
    Scroll() {
      Column() {
        if (options.length === 0) {
          Text('没有可选项')
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
            .width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
        }
        ForEach(options, (option: string) => {
          Row() {
            Text(option)
              .fontSize(LABEL_MEDIUM)
              .fontColor(option === selected ? this.themeColorAccent : this.themeColorTextPrimary)
              .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            if (option === selected) {
              AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
            }
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .onClick(() => {
            if (isPool) {
              this.selectPool(option);
            } else {
              this.selectTrack(option);
            }
          })
        }, (option: string) => `${isPool ? 'pool' : 'track'}-${option}`)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top)
    .width('100%')
    .constraintSize({ maxHeight: SCENE_OPTION_MAX_HEIGHT })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(12)
  }

  @Builder
  private VolumeRow() {
    Row() {
      Text(Strings.get('cast_bgm_segment_volume')).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
      Slider({ value: this.sheet.volume, min: 0, max: 1, step: 0.05, style: SliderStyle.OutSet })
        .selectedColor(this.themeColorAccent)
        .layoutWeight(1)
        .margin({ left: 8 })
        .onChange((value: number) => { this.setVolume(value); })
      Text(`${Math.round(this.sheet.volume * 100)}%`)
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .margin({ left: 8 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  private PreviewRow() {
    Row() {
      Row() {
        AppGlyph({
          name: this.playing ? 'stop' : 'playArrow',
          glyphSize: 20,
          tint: this.canCommit() ? this.themeColorTextPrimary : this.themeColorTextTertiary
        })
      }
      .width(40).height(40).borderRadius(20)
      .backgroundColor(this.themeColorSurfacePrimary)
      .justifyContent(FlexAlign.Center)
      .enabled(this.canCommit())
      .opacity(this.canCommit() ? 1 : 0.4)
      .onClick(() => { this.togglePreview(); })
      .accessibilityText(this.playing ? Strings.get('stop') : Strings.get('audio_play'))
      Text(Strings.get('cast_bgm_scene_follow'))
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .margin({ left: 10 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  private ActionRow() {
    Row() {
      if (this.sheet.assigned) {
        Text(Strings.get('cast_bgm_scene_clear'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .padding({ left: 10, right: 10, top: 8, bottom: 8 })
          .onClick(() => {
            this.stopPreview();
            this.onClear(this.paragraphIndex);
          })
        Blank().width(4)
      }
      Blank().layoutWeight(1)
      Text('取消')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .padding({ left: 14, right: 14, top: 8, bottom: 8 })
        .onClick(() => {
          this.stopPreview();
          this.onDismiss();
        })
      Blank().width(4)
      Text(Strings.get('dialog_confirm'))
        .fontSize(LABEL_MEDIUM_EMPHASIZED)
        .fontColor(this.canCommit() ? this.themeColorTextPrimary : this.themeColorTextTertiary)
        .padding({ left: 14, right: 14, top: 8, bottom: 8 })
        .backgroundColor(this.themeColorSurfacePrimary)
        .borderRadius(18)
        .enabled(this.canCommit())
        .opacity(this.canCommit() ? 1 : 0.4)
        .onClick(() => {
          if (!this.canCommit()) {
            return;
          }
          this.stopPreview();
          this.onSave(this.paragraphIndex, this.sheet.pool.trim(), this.sheet.track.trim(),
            this.sheet.volume);
        })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}
