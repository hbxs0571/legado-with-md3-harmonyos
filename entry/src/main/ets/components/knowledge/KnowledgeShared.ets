/**
 * 知识库七页共享的展示组件，逐项对齐上游 `ui/book/knowledge/KnowledgeSharedComponents.kt`（240 行）：
 * - `KnowledgeEditFieldCard`（:33-88）—— 只读卡片，点开弹对话框编辑
 * - `KnowledgeFlowTagEditor`（:90-176）—— 标签流式编辑器
 * - `TagChip`（:178-207）—— 标签胶囊
 *
 * 上游这三个组件都建在 `GlassCard` 上；本地没有 GlassCard，用
 * `themeColorSurfaceContainerLow` + 16 圆角就地拼装（`GlassCard.kt:54`
 * 的 `cornerRadius = MiuixCardDefaults.CornerRadius`，miuix 0.9.4 该值是 16.dp，
 * 与 `ThemeSettings.kt:28-29 baseCardCornerRadius: Float = 16f` 互相印证）。
 */
import { AppAlertDialog } from '../AppAlertDialog';
import { BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, LABEL_SMALL_EMPHASIZED, TITLE_MEDIUM } from '../typography/TypographyTokens';
import { Strings } from '../../lib/Strings';

/** 卡片圆角（上游 `GlassCard` 默认 `MiuixCardDefaults.CornerRadius` = 16.dp）。 */
export const KNOWLEDGE_CARD_RADIUS: number = 16;
/** 卡片内边距（上游 `KnowledgeEditFieldCard` 的 `padding(16.dp)`）。 */
export const KNOWLEDGE_CARD_PADDING: number = 16;
/** 列表内容底部留白（上游列表页 `bottom = 120.dp`，给 FAB 让位）。 */
export const KNOWLEDGE_LIST_BOTTOM: number = 120;
/** 空态上边距（上游 `padding(top = 64.dp)`）。 */
export const KNOWLEDGE_EMPTY_TOP: number = 64;
/** 标签胶囊内边距（上游 `padding(start = 10.dp, end = 10.dp, top = 6.dp, bottom = 6.dp)`）。 */
export const TAG_CHIP_PADDING_H: number = 10;
export const TAG_CHIP_PADDING_V: number = 6;
/** 标签之间的间距（上游 `FlowRow(spacedBy 6.dp)`）。 */
export const TAG_CHIP_GAP: number = 6;
/** 标签删除图标尺寸（上游 `AppIcon(Close, size = 12.dp)`）。 */
export const TAG_CHIP_CLOSE_SIZE: number = 12;

/**
 * 空态笑脸池，逐字照抄上游 `ui/widget/components/EmptyMessage.kt:40-43` 的默认 `faces`。
 * 与 `pages/DiscoverPage.ets:125` 的 `EMPTY_FACES` 同一份。
 */
const EMPTY_FACES: string[] = [
  '(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)',
  '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'
];
/** 上游 `faceTextSize: TextUnit = 32.sp`。 */
const EMPTY_FACE_SIZE: number = 32;

/**
 * 上游 `KnowledgeEditFieldCard`（:33-88）。
 *
 * 结构：`GlassCard(containerColor = surfaceContainerLow){ Column(padding 16, spacedBy 4){
 * AppText(label, labelMedium, onSurfaceVariant) + AnimatedTextLine(value.ifBlank{"—"}, bodyMedium,
 * color = if (value.isBlank()) onSurfaceVariant else onSurface) } }`；
 * 点开 `AppAlertDialog(title = label, confirmText = apply, content = AppTextField(...))`，
 * 确认时把对话框里的草稿回写。
 */
@Component
export struct KnowledgeEditFieldCard {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#E9EBF0';

  @Prop label: string = '';
  @Prop value: string = '';
  /** 上游 `multiline`：true 时对话框里 minLines 4 / maxLines 12，否则单行。 */
  @Prop multiline: boolean = false;

  @State private showDialog: boolean = false;
  @State private dialogValue: string = '';

  onValueChange: (value: string) => void = () => {};

  /** 打开对话框时把当前值灌进草稿（上游 `dialogValue` 用 `remember(value)` 随外部值重置）。 */
  private openDialog(): void {
    this.dialogValue = this.value;
    this.showDialog = true;
  }

  private displayText(): string {
    return this.value.length > 0 ? this.value : '—';
  }

  build() {
    Stack() {
      Column({ space: 4 }) {
        Text(this.label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%').textAlign(TextAlign.Start)
        Text(this.displayText()).fontSize(BODY_MEDIUM)
          .fontColor(this.value.length > 0 ? this.themeColorTextPrimary : this.themeColorOnSurfaceVariant)
          .width('100%').textAlign(TextAlign.Start)
      }
      .width('100%')
      .padding(KNOWLEDGE_CARD_PADDING)
      .borderRadius(KNOWLEDGE_CARD_RADIUS)
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(HorizontalAlign.Start)
      .onClick(() => this.openDialog())

      if (this.showDialog) {
        AppAlertDialog({
          title: this.label,
          confirmText: Strings.get('apply'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => {
            this.showDialog = false;
            this.onValueChange(this.dialogValue);
          },
          onDismiss: () => { this.showDialog = false; }
        }) {
          this.dialogInput()
        }
      }
    }
    .width('100%')
  }

  @Builder
  dialogInput() {
    if (this.multiline) {
      TextArea({ text: this.dialogValue, placeholder: this.label })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(this.themeColorOnSheetContent)
        .borderRadius(8).width('100%')
        .constraintSize({ minHeight: 96, maxHeight: 96 + 11 * 22 })
        .onChange((value: string) => { this.dialogValue = value; })
    } else {
      TextInput({ text: this.dialogValue, placeholder: this.label })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(this.themeColorOnSheetContent)
        .borderRadius(8).width('100%').height(48)
        .onChange((value: string) => { this.dialogValue = value; })
    }
  }
}

/**
 * 上游 `TagChip`（:178-207）：`GlassCard(containerColor = secondaryContainer){ Row(padding 10/10/6/6){
 * AnimatedTextLine(text, labelSmall, onSecondaryContainer); if (showCloseIcon) { Spacer(2); AppIcon(Close, 12) } } }`。
 */
@Component
export struct KnowledgeTagChip {
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E1EC';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#1B1B21';

  @Prop text: string = '';
  @Prop showCloseIcon: boolean = false;

  /**
   * 点按回调。**不能叫 `onClick`**：`CustomComponent` 已把 `onClick` 声明成属性方法，
   * 同名自定义属性会报 10505001（`Type '() => void' is not assignable to …`）。
   */
  onTap: () => void = () => {};

  build() {
    Row({ space: 2 }) {
      Text(this.text).fontSize(LABEL_SMALL).fontColor(this.themeColorOnSecondaryContainer)
      if (this.showCloseIcon) {
        Text('✕').fontSize(TAG_CHIP_CLOSE_SIZE).fontColor(this.themeColorOnSecondaryContainer)
      }
    }
    .padding({
      left: TAG_CHIP_PADDING_H, right: TAG_CHIP_PADDING_H,
      top: TAG_CHIP_PADDING_V, bottom: TAG_CHIP_PADDING_V
    })
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSecondaryContainer)
    .onClick(() => this.onTap())
  }
}

/**
 * 上游 `KnowledgeFlowTagEditor`（:90-176）：
 * 标题（titleMedium）+ `FlowRow(spacedBy 6.dp)` 里逐个 `TagChip` + 末尾加号卡片；
 * 新增与删除各弹一个 `AppAlertDialog`。
 *
 * `showCloseIcon = true` 时点标签是「删除」（先弹确认框），false 时直接回调 `onRemoveTag`。
 */
@Component
export struct KnowledgeFlowTagEditor {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#E9EBF0';

  @Prop title: string = '';
  @Prop tags: string[] = [];
  @Prop showCloseIcon: boolean = true;

  @State private showAddDialog: boolean = false;
  @State private showRemoveDialog: boolean = false;
  @State private newTagValue: string = '';
  @State private removeTagIndex: number = -1;
  @State private removeTagName: string = '';

  onAddTag: (tag: string) => void = () => {};
  onRemoveTag: (index: number) => void = () => {};

  private onChipClick(index: number): void {
    if (!this.showCloseIcon) {
      this.onRemoveTag(index);
      return;
    }
    this.removeTagIndex = index;
    this.removeTagName = this.tags[index];
    this.showRemoveDialog = true;
  }

  build() {
    Stack() {
      Column({ space: 8 }) {
        Text(this.title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
          .width('100%').textAlign(TextAlign.Start)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start, alignItems: ItemAlign.Center }) {
          ForEach(this.tags, (tag: string, index: number) => {
            Row() {
              KnowledgeTagChip({
                text: tag,
                showCloseIcon: this.showCloseIcon,
                onTap: () => this.onChipClick(index)
              })
            }.margin({ right: TAG_CHIP_GAP, bottom: TAG_CHIP_GAP })
          }, (tag: string, index: number) => `${index}:${tag}`)
          Row() {
            Text('＋').fontSize(14).fontColor(this.themeColorOnSurfaceVariant)
          }
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .margin({ bottom: TAG_CHIP_GAP })
          .onClick(() => {
            this.newTagValue = '';
            this.showAddDialog = true;
          })
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      if (this.showAddDialog) {
        AppAlertDialog({
          title: this.title,
          confirmText: Strings.get('apply'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => {
            const tag: string = this.newTagValue.trim();
            this.showAddDialog = false;
            if (tag.length > 0) { this.onAddTag(tag); }
          },
          onDismiss: () => { this.showAddDialog = false; }
        }) {
          TextInput({ text: this.newTagValue, placeholder: this.title })
            .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
            .placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(this.themeColorOnSheetContent)
            .borderRadius(8).width('100%').height(48)
            .onChange((value: string) => { this.newTagValue = value; })
        }
      }

      if (this.showRemoveDialog) {
        AppAlertDialog({
          title: this.title,
          text: this.removeTagName,
          confirmText: Strings.get('delete'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => {
            const index: number = this.removeTagIndex;
            this.showRemoveDialog = false;
            this.onRemoveTag(index);
          },
          onDismiss: () => { this.showRemoveDialog = false; }
        })
      }
    }
    .width('100%')
  }
}

/**
 * 上游 `InfoCard`（`BookCharacterDetailScreen.kt:520-540`）：
 * `GlassCard(containerColor = surfaceContainerLow){ Column(padding 12, spacedBy 4){
 * title.ifBlank{character_unknown} (bodyMedium) + body.ifBlank{character_no_summary} (bodySmall, maxLines 4) } }`。
 */
@Component
export struct KnowledgeInfoCard {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';

  @Prop title: string = '';
  @Prop body: string = '';

  build() {
    Column({ space: 4 }) {
      // 上游 `AnimatedTextLine(title, bodyMedium, overflow = Ellipsis)` 没给 `maxLines`，
      // 取默认 `Int.MAX_VALUE`（不限行），这里同样不设。
      Text(this.title.length > 0 ? this.title : Strings.get('character_unknown'))
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').textAlign(TextAlign.Start)
      // 上游 `bodySmall`（12），不是 `labelSmall`（11）。
      Text(this.body.length > 0 ? this.body : Strings.get('character_no_summary'))
        .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').textAlign(TextAlign.Start)
    }
    .width('100%')
    .padding(12)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 上游 `CharacterReadonlySection` 的空态：`GlassCard{ Box(padding vertical 16, Center){ EmptyMessage(text) } }`。
 *
 * 内层 `EmptyMessage`（`ui/widget/components/EmptyMessage.kt:33-94`）不是一个纯文案，而是
 * `Column(wrapContentSize, padding 16, CenterHorizontally, spacedBy 8)`：
 * 32sp 笑脸（点一下换一张）+ `labelMediumEmphasized` 文案（居中、最多 2 行、最宽 240dp）。
 * 这里逐项照搬，笑脸池与 `pages/DiscoverPage.ets:125` 的 `EMPTY_FACES` 同源。
 */
@Component
export struct KnowledgeEmptyCard {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';

  @Prop text: string = '';

  /** 上游 `var currentFace by remember { mutableStateOf(faces.random()) }`。 */
  @State private faceIndex: number = Math.floor(Math.random() * EMPTY_FACES.length);

  private currentFace(): string {
    const index = Math.floor(this.faceIndex) % EMPTY_FACES.length;
    return EMPTY_FACES[index < 0 ? 0 : index];
  }

  build() {
    Row() {
      Column({ space: 8 }) {
        Text(this.currentFace())
          .fontSize(EMPTY_FACE_SIZE).fontColor(this.themeColorTextPrimary)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            // 上游 `currentFace = faces.random()`：点一下换一张脸。
            this.faceIndex = (this.faceIndex + 1) % EMPTY_FACES.length;
          })
        Text(this.text)
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextSecondary)
          .textAlign(TextAlign.Center)
          .maxLines(2)
          .constraintSize({ maxWidth: 240 })
      }
      .padding(16)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding({ top: 16, bottom: 16 })
    .justifyContent(FlexAlign.Center)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
  }
}

/**
 * 列表页 / 详情页里的只读小卡片（上游 `TextCard`，`TextCard.kt:27-89`）：
 * 无参调用走上游全部默认——`surfaceContainer` 底 + `onSurface` 文字 +
 * `labelSmallEmphasized` 字号 + 左右 8 / 上下 4 内边距 + 8 圆角，文字最多两行省略。
 */
@Component
export struct KnowledgeTextCard {
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';

  @Prop text: string = '';

  build() {
    Text(this.text).fontSize(LABEL_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
      .fontColor(this.themeColorOnSurface)
      .maxLines(2)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .borderRadius(8)
      .backgroundColor(this.themeColorSurfaceContainer)
  }
}

/** 列表页的空态（上游 `padding(top = 64.dp)` 居中 `AnimatedTextLine(空态文案, bodyMedium, onSurfaceVariant)`）。 */
@Component
export struct KnowledgeEmptyHint {
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';

  @Prop text: string = '';

  build() {
    Row() {
      Text(this.text).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
    }
    .width('100%')
    .padding({ top: KNOWLEDGE_EMPTY_TOP })
    .justifyContent(FlexAlign.Center)
  }
}

