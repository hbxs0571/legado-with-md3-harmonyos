import { UiSwitchControl } from '../components/UiSwitchControl';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { Book } from '../model/Book';
import { AppGlyph } from '../components/AppGlyph';
import { BookCover } from '../components/BookCover';
import { ReplaceRule, replaceRuleRowKey } from '../model/ReplaceRule';
import { BookContentProcess, ContentProcessDisplayItem, toContentProcessDisplayItem } from '../model/BookContentProcess';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 筛选菜单宽度。 */
const REPLACE_FILTER_MENU_WIDTH: number = 220;

/** 规则行高度（含 7dp 下间距），拖拽换位按这个步长判定。 */
const RULE_ROW_HEIGHT: number = 67;
/**
 * 四档筛选文案，逐字取上游 res/values-zh-rCN/strings.xml 的 replace_filter_* 四值
 * （全部 / 已启用 / 未启用 / 正在生效）。
 */
const READER_REPLACE_FILTERS: string[] = ['全部', '已启用', '未启用', '正在生效'];
/** 默认档位，对应上游 TextProcessingSheet.kt:123 的 ReplaceFilter.Effective。 */
const READER_REPLACE_FILTER_DEFAULT: string = '正在生效';
/** 空态颜文字候选，取上游 EmptyMessage.kt:35-42 的 faces 列表。 */
const EMPTY_MESSAGE_FACES: string[] = [
  '(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)', '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'
];

@Component
export struct ReaderTextProcessingSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  // 批4：页签选中态改走 secondaryContainer，默认值取本地默认配色「草野」夜档真值。
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#404A33';
  // 批3：内层容器字面量改走主题色位，默认值取本地默认配色「草野」夜档真值。
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1B1C22';
  // 上游 CardTabRow.kt 未选中底色 surfaceContainerLow、内容色 onSurfaceVariant，
  // 选中内容色 onSecondaryContainer。
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F7FB';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#44464F';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#1B1B21';
  // 上游 NormalCard(containerColor = onSheetContent) 与 Outlined 描边 outlineVariant。
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#FFFFFF';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C4C6D0';
  // 上游 MediumToggleButton 选中态容器 inverseSurface、内容 inverseOnSurface。
  @StorageProp('themeColorInverseSurface') themeColorInverseSurface: string = '#2F312A';
  @StorageProp('themeColorInverseOnSurface') themeColorInverseOnSurface: string = '#F1F2E6';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop book: Book = {
    id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
  };
  @Prop chapterTitle: string = '';
  @Prop replaceEnabled: boolean = true;
  @Prop replaceUsesDefault: boolean = true;
  @Prop rules: ReplaceRule[] = [];
  @Prop contentProcesses: BookContentProcess[] = [];
  @Prop effectiveRuleIds: number[] = [];
  @State activeTab: number = 0;
  @State replaceQuery: string = '';
  @State contentQuery: string = '';
  /** 正在拖动的规则行下标（-1 表示没在拖）。 */
  @State dragRuleIndex: number = -1;
  /** 拖动已消费的纵向位移，用于「每半行换一次位」复位。 */
  @State dragRuleOffset: number = 0;
  /** 拖拽期间的规则 id 草稿顺序；空数组表示跟随 rules 原顺序。 */
  @State ruleOrderDraft: number[] = [];
  /** 拖拽起点的可见列表下标（-1 表示没在拖），松手时用来判前后。 */
  @State dragRuleStartIndex: number = -1;
  @State replaceFilter: string = READER_REPLACE_FILTER_DEFAULT;
  @State replaceFilterVisible: boolean = false;
  /** 空态颜文字当前那张，点击换下一张（上游 EmptyMessage.kt:44-46）。 */
  @State emptyFace: string = EMPTY_MESSAGE_FACES[0];
  @State viewedProcess: ContentProcessDisplayItem | undefined = undefined;
  @State deleteProcess: ContentProcessDisplayItem | undefined = undefined;
  onClose: () => void = () => {};
  onOpenReplaceRules: () => void = () => {};
  onReplaceEnabledChange: (enabled: boolean) => void = (_enabled: boolean) => {};
  onReplaceResetToDefault: () => void = () => {};
  onRuleEnabledChange: (id: number, enabled: boolean) => void = (_id: number, _enabled: boolean) => {};
  /**
   * 拖拽松手后回传三元组：被拖规则 id、锚点规则 id、是否插到锚点之后。
   * 上游 ReadBookContract.kt:640 MoveReplaceRule(draggedId, anchorId, afterAnchor)。
   */
  onRuleMove: (draggedId: number, anchorId: number, afterAnchor: boolean) => void =
    (_draggedId: number, _anchorId: number, _afterAnchor: boolean) => {};
  onContentProcessToggle: (id: string, enabled: boolean) => void = (_id: string, _enabled: boolean) => {};
  onContentProcessDelete: (id: string) => void = (_id: string) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  aboutToAppear(): void {
    this.activeTab = 0;
    this.replaceQuery = '';
    this.contentQuery = '';
    this.replaceFilter = READER_REPLACE_FILTER_DEFAULT;
  }

  private replaceFilterItems(): UiMenuItem[] {
    return READER_REPLACE_FILTERS.map((filter: string): UiMenuItem => {
      return { key: filter, title: filter, selected: filter === this.replaceFilter };
    });
  }

  @Builder
  private replaceFilterMenu() {
    UiMenuPanel({
      items: this.replaceFilterItems(),
      panelWidth: REPLACE_FILTER_MENU_WIDTH,
      onSelect: (key: string) => {
        this.replaceFilterVisible = false;
        this.replaceFilter = key;
      }
    })
  }

  private openFullReplaceRules(): void {
    this.onClose();
    this.onOpenReplaceRules();
  }

  /** 行标题：分组非空时「名称 (分组)」，与上游 TextProcessingSheet.kt:574-575 一致。 */
  private ruleTitle(rule: ReplaceRule): string {
    const name = rule.name.length > 0 ? rule.name : rule.pattern;
    return rule.group.length > 0 ? `${name} (${rule.group})` : name;
  }

  private getVisibleRules(): ReplaceRule[] {
    // 拖拽期间按草稿顺序渲染，松手落库后才回到 rules 的权威顺序。
    const visible: ReplaceRule[] = this.rules.filter((rule: ReplaceRule) => {
      const query = this.replaceQuery.trim().toLowerCase();
      // 上游 TextProcessingSheet.kt:570-572 的搜索同时匹配分组名。
      const matchesQuery = query.length === 0 || rule.name.toLowerCase().includes(query) ||
        rule.pattern.toLowerCase().includes(query) || rule.replacement.toLowerCase().includes(query) ||
        rule.group.toLowerCase().includes(query);
      // 上游 TextProcessingSheet.kt:238-244：四档各自只看一个条件，
      // Effective 只判是否在本章生效，不再叠书本开关与规则启用态。
      const matchesFilter = this.replaceFilter === '全部' ||
        (this.replaceFilter === '已启用' && rule.isEnabled) ||
        (this.replaceFilter === '未启用' && !rule.isEnabled) ||
        (this.replaceFilter === '正在生效' && this.effectiveRuleIds.includes(rule.id));
      return matchesQuery && matchesFilter;
    });
    if (this.ruleOrderDraft.length === 0) { return visible; }
    const ordered: ReplaceRule[] = [];
    this.ruleOrderDraft.forEach((id: number) => {
      const found = visible.find((rule: ReplaceRule) => rule.id === id);
      if (found !== undefined) { ordered.push(found); }
    });
    visible.forEach((rule: ReplaceRule) => {
      if (!ordered.includes(rule)) { ordered.push(rule); }
    });
    return ordered;
  }

  /** 草稿内换位（拖拽用）：成功返回 true，越界返回 false。 */
  private swapDraftRule(from: number, delta: number): boolean {
    const to: number = from + delta;
    if (from < 0 || from >= this.ruleOrderDraft.length) { return false; }
    if (to < 0 || to >= this.ruleOrderDraft.length) { return false; }
    const next: number[] = this.ruleOrderDraft.slice();
    const moved: number[] = next.splice(from, 1);
    if (moved.length === 0) { return false; }
    next.splice(to, 0, moved[0]);
    this.ruleOrderDraft = next;
    return true;
  }

  private getVisibleContentProcesses(): ContentProcessDisplayItem[] {
    const query = this.contentQuery.trim().toLowerCase();
    const visible: ContentProcessDisplayItem[] = [];
    for (const process of this.contentProcesses) {
      const item = toContentProcessDisplayItem(process);
      if (item === undefined) { continue; }
      if (query.length > 0 && !item.selectedText.toLowerCase().includes(query) &&
        !item.replacementText.toLowerCase().includes(query)) {
        continue;
      }
      visible.push(item);
    }
    return visible;
  }

  /** 上游 TextProcessingSheet.kt:586-602 contentProcessTitle 的 kind 四档。 */
  private processKindTitle(kind: string): string {
    if (kind === 'ai_clean') { return 'AI 净化'; }
    if (kind === 'ai_rewrite') { return 'AI 改写'; }
    if (kind === 'user_underline') { return '划线'; }
    if (kind === 'user_highlight') { return '高亮'; }
    return kind;
  }

  private processActionTitle(item: ContentProcessDisplayItem): string {
    if (item.actionType === 'replace') { return '替换'; }
    if (item.actionType === 'delete') { return '删除'; }
    if (item.actionType === 'insert_before' || item.actionType === 'insert_after') { return '插入'; }
    return item.actionType;
  }
  build() {
    Stack({ alignContent: Alignment.Bottom }) {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: '72%',
      onDismiss: () => this.onClose()
    }) {
        Row() {
          BookCover({ book: this.book, mini: true }).width(44).height(60).margin({ right: 12 })
          Column() {
            Text(this.book.title).fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.chapterTitle).fontSize(LABEL_SMALL).fontColor('#B7B8C1').maxLines(1).margin({ top: 4 })
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Text(this.activeTab === 0 ? '替换净化' : '正文处理')
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary).padding({ left: 10, right: 10, top: 7, bottom: 7 })
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(16)
        }.width('100%').padding({ left: 16, right: 16, bottom: 12 })

        // 上游 CardTabRow.kt：Row 间距 8、圆角 12、选中 secondaryContainer / 未选 surfaceContainerLow，
        // 文字 labelMediumEmphasized + 选中 Bold，颜色切换 tween 200ms；
        // tabEndContent 叠在首个页签右侧，16dp 方块、圆角 6。
        Row({ space: 8 }) {
          Stack({ alignContent: Alignment.End }) {
            Text('替换净化').fontSize(LABEL_MEDIUM_EMPHASIZED)
              .fontWeight(this.activeTab === 0 ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.activeTab === 0 ? this.themeColorOnSecondaryContainer : this.themeColorOnSurfaceVariant)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
              .width('100%').padding({ left: 20, right: 20, top: 8, bottom: 8 })
              .backgroundColor(this.activeTab === 0 ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainerLow)
              .borderRadius(12)
              .animation({ duration: 200, curve: Curve.EaseOut })
              .onClick(() => this.activeTab = 0)
            if (this.activeTab === 0) {
              // 上游 TextProcessingSheet.kt:166 tabEndContent：MenuOpen 图标 16dp、圆角 6，
              // 点击先关面板再发 ReadBookIntent.MenuSettingReplace 直达完整替换规则页。
              Stack({ alignContent: Alignment.Center }) {
                AppGlyph({ name: 'menuOpen', glyphSize: 16, tint: this.themeColorOnSecondaryContainer })
              }.width(16).height(16).borderRadius(6).margin({ right: 4 })
                .onClick(() => this.openFullReplaceRules())
                .accessibilityText(Strings.get('open'))
            }
          }.layoutWeight(1)
          Text(Strings.get('content_processes')).fontSize(LABEL_MEDIUM_EMPHASIZED)
            .fontWeight(this.activeTab === 1 ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.activeTab === 1 ? this.themeColorOnSecondaryContainer : this.themeColorOnSurfaceVariant)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
            .layoutWeight(1).padding({ left: 8, right: 8, top: 8, bottom: 8 })
            .backgroundColor(this.activeTab === 1 ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainerLow)
            .borderRadius(12)
            .animation({ duration: 200, curve: Curve.EaseOut })
            .onClick(() => this.activeTab = 1)
        }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 10 })

        // 上游 TextProcessingSheet.kt:167-180 用 HorizontalPager 承载两页：横向滑动可切页，
        // 点页签走 animateScrollToPage 带动画；overscrollEffect=null 关掉边缘回弹。
        // 本地用 Swiper 承载同样语义（loop(false)、indicator(false)、index 双向同步），
        // 每页外层留 padding start 16 / end 16 / bottom 16，与上游每页 Box 的内边距一致。
        Swiper() {
          this.ReplaceRulesPage()
          this.ContentProcessesPage()
        }
        .index(this.activeTab)
        .loop(false)
        .indicator(false)
        .onChange((index: number) => {
          if (index !== this.activeTab) { this.activeTab = index; }
        })
        .layoutWeight(1)
        .width('100%')

        Row() {
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center).layoutWeight(1)
            .padding({ top: 10, bottom: 10 }).onClick(() => this.onClose())
        }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 16 })

    }
      if (this.viewedProcess !== undefined) {
        Stack({ alignContent: Alignment.Center }) {
          Column().width('100%').height('100%').backgroundColor('#66000000')
            .onClick(() => this.viewedProcess = undefined)
          Column() {
            Text(`${this.processKindTitle(this.viewedProcess.kind)} · ${this.processActionTitle(this.viewedProcess)}`)
              .fontSize(TITLE_MEDIUM).fontColor('#ECECF2').margin({ bottom: 14 })
            Text(Strings.get('ai_text_clean_before')).fontSize(BODY_SMALL).fontColor('#A9ABB4').width('100%')
            Text(this.viewedProcess.selectedText).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
              .width('100%').margin({ top: 4, bottom: 12 })
            Text(Strings.get('ai_text_clean_after')).fontSize(BODY_SMALL).fontColor('#A9ABB4').width('100%')
            Text(this.viewedProcess.actionType === 'delete' ? '删除所选文字' : this.viewedProcess.replacementText)
              .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).width('100%').margin({ top: 4, bottom: 16 })
            Text('关闭').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).alignSelf(ItemAlign.End)
              .onClick(() => this.viewedProcess = undefined)
          }.width('88%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(18).onClick(() => {})
        }.width('100%').height('100%')
      }
      if (this.deleteProcess !== undefined) {
        Stack({ alignContent: Alignment.Center }) {
          Column().width('100%').height('100%').backgroundColor('#66000000')
            .onClick(() => this.deleteProcess = undefined)
          Column() {
            Text(Strings.get('content_process_delete_confirm_simple')).fontSize(BODY_MEDIUM).fontColor('#ECECF2')
            Text(this.deleteProcess.selectedText).fontSize(LABEL_MEDIUM).fontColor('#A9ABB4')
              .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%').margin({ top: 10, bottom: 20 })
            Row() {
              Text('取消').fontSize(LABEL_MEDIUM).fontColor('#C5C7D0').layoutWeight(1).textAlign(TextAlign.Center)
                .onClick(() => this.deleteProcess = undefined)
              Text('删除').fontSize(LABEL_MEDIUM).fontColor('#E7A5AC').layoutWeight(1).textAlign(TextAlign.Center)
                .onClick(() => {
                  const item = this.deleteProcess;
                  if (item !== undefined) {
                    this.onContentProcessDelete(item.id);
                  }
                  this.deleteProcess = undefined;
                })
            }.width('100%')
          }.width('88%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(18).onClick(() => {})
        }.width('100%').height('100%')
      }    }.width('100%').height('100%')
  }

  /**
   * 替换净化页，对应上游 TextProcessingSheet.kt:224-380 ReplaceRulesPage。
   *
   * 一行工具条只有三件东西：CompactTextProcessSearch（weight 1）+ FindReplace 图标钮
   * （开/关本书替换净化）+ FilterList 图标钮（弹四档筛选）。没有文案块、没有开关控件、
   * 没有「使用默认」——上游那个入口根本不存在（全仓 setUseReplaceRule 只有写 true/false 两处）。
   */
  @Builder
  private ReplaceRulesPage() {
    Column() {
      Row({ space: 8 }) {
        // 上游 CompactTextProcessSearch：32dp 高、圆角 10、底色 surfaceContainerLow，
        // 放大镜 14dp + 占位文案 labelSmall。
        Row() {
          AppGlyph({ name: 'search', glyphSize: 14, tint: this.themeColorOnSurfaceVariant }).margin({ right: 6 })
          TextInput({ text: this.replaceQuery, placeholder: '搜索' })
            .fontSize(BODY_SMALL).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorOnSurfaceVariant)
            .backgroundColor(Color.Transparent).layoutWeight(1).padding(0)
            .onChange((value: string) => this.replaceQuery = value)
        }.layoutWeight(1).height(32).padding({ left: 8, right: 8 })
          .backgroundColor(this.themeColorSurfaceContainerLow).borderRadius(10)
        // 上游 CompactTextProcessTool：32dp 方块、圆角 10、图标 16dp，
        // 选中色 secondaryContainer、未选中 surfaceContainerLow。
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({
            name: 'profileFindReplace', glyphSize: 16,
            tint: this.replaceEnabled ? this.themeColorOnSecondaryContainer : this.themeColorOnSurfaceVariant
          })
        }.width(32).height(32).borderRadius(10)
          .backgroundColor(this.replaceEnabled ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainerLow)
          .onClick(() => this.onReplaceEnabledChange(!this.replaceEnabled))
          .accessibilityText(Strings.get('replace_purify'))
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({
            name: 'profileFilterAlt', glyphSize: 16,
            tint: this.replaceFilter !== READER_REPLACE_FILTER_DEFAULT ?
              this.themeColorOnSecondaryContainer : this.themeColorOnSurfaceVariant
          })
        }.width(32).height(32).borderRadius(10)
          .backgroundColor(this.replaceFilter !== READER_REPLACE_FILTER_DEFAULT ?
            this.themeColorSecondaryContainer : this.themeColorSurfaceContainerLow)
          .onClick(() => { this.replaceFilterVisible = !this.replaceFilterVisible; })
          .accessibilityText(Strings.get('replace_filter'))
          .bindPopup(this.replaceFilterVisible, {
            builder: this.replaceFilterMenu,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: REPLACE_FILTER_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => { this.replaceFilterVisible = event.isVisible; }
          })
      }.width('100%').padding({ top: 8, bottom: 8 })

      Scroll() {
        Column() {
          if (this.getVisibleRules().length === 0) {
            // 上游 TextProcessingSheet.kt:311-313 走 EmptyMessage：颜文字脸（可点换一张）+ 一句文案，
            // 外层 fillMaxWidth + padding top 24dp，无按钮。
            Column({ space: 8 }) {
              Text(this.emptyFace).fontSize(32).fontColor(this.themeColorTextSecondary)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  this.emptyFace = EMPTY_MESSAGE_FACES[Math.floor(Math.random() * EMPTY_MESSAGE_FACES.length)];
                })
              Text(Strings.get('replace_filter_empty')).fontSize(LABEL_MEDIUM_EMPHASIZED)
                .fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center)
                .maxLines(2).width('100%').constraintSize({ maxWidth: 240 })
            }.width('100%').padding({ top: 24, bottom: 16 }).alignItems(HorizontalAlign.Center)
          } else {
            ForEach(this.getVisibleRules(), (rule: ReplaceRule, index: number) => {
              Row() {
                // 上游 ReorderableConfigList.kt:239-249 的把手是 32×32，draggableHandle() 直接可拖、
                // 不需要长按；拖动行本身不抬升（:350）。
                Stack({ alignContent: Alignment.Center }) {
                  AppGlyph({ name: 'more', glyphSize: 18, tint: '#A9ABB4' })
                }.width(32).height(32).margin({ right: 6 })
                  .gesture(
                    PanGesture({ direction: PanDirection.Vertical })
                      .onActionStart(() => {
                        this.dragRuleIndex = index;
                        this.dragRuleStartIndex = index;
                        this.dragRuleOffset = 0;
                        this.ruleOrderDraft = this.getVisibleRules().map((item: ReplaceRule) => item.id);
                      })
                      .onActionUpdate((event: GestureEvent) => {
                        const offset: number = event.offsetY;
                        // 每越过半行换一次位；已消费的位移扣掉，避免一次拖动跳多格。
                        while (offset - this.dragRuleOffset > RULE_ROW_HEIGHT / 2) {
                          if (!this.swapDraftRule(this.dragRuleIndex, 1)) { break; }
                          this.dragRuleIndex = this.dragRuleIndex + 1;
                          this.dragRuleOffset = this.dragRuleOffset + RULE_ROW_HEIGHT;
                        }
                        while (offset - this.dragRuleOffset < -RULE_ROW_HEIGHT / 2) {
                          if (!this.swapDraftRule(this.dragRuleIndex, -1)) { break; }
                          this.dragRuleIndex = this.dragRuleIndex - 1;
                          this.dragRuleOffset = this.dragRuleOffset - RULE_ROW_HEIGHT;
                        }
                      })
                      .onActionEnd(() => {
                        // 松手才落库（上游 MoveReplaceRule 在 onDragEnd 才发）。
                        // 上游 TextProcessingSheet.kt:93-103 moveInList 的口径：
                        // 先按草稿顺序算出移动后的列表，再取相邻项作锚点——
                        // 往后拖取「新位置的前一项」且 afterAnchor=true，
                        // 往前拖取「新位置的后一项」且 afterAnchor=false。
                        const from: number = this.dragRuleStartIndex;
                        const to: number = this.dragRuleIndex;
                        const draft: number[] = this.ruleOrderDraft;
                        this.dragRuleIndex = -1;
                        this.dragRuleStartIndex = -1;
                        this.dragRuleOffset = 0;
                        this.ruleOrderDraft = [];
                        if (from < 0 || to < 0 || from === to || draft.length === 0) { return; }
                        if (from >= draft.length || to >= draft.length) { return; }
                        const draggedId: number = draft[to];
                        const anchorIndex: number = to > from ? to - 1 : to + 1;
                        if (anchorIndex < 0 || anchorIndex >= draft.length) { return; }
                        const anchorId: number = draft[anchorIndex];
                        this.onRuleMove(draggedId, anchorId, to > from);
                      })
                  )
                Column() {
                  Text(this.ruleTitle(rule)).fontSize(LABEL_MEDIUM)
                    .fontColor(this.themeColorTextPrimary).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(`${rule.pattern} → ${rule.replacement}`).fontSize(LABEL_SMALL).fontColor('#999BA5')
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 4 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                UiSwitchControl({
                  checked: rule.isEnabled,
                  interactive: false,
                  onChange: (enabled: boolean) => this.onRuleEnabledChange(rule.id, enabled)
                })
              }.width('100%').padding({ left: 2, right: 12, top: 10, bottom: 10 })
                .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(10).margin({ bottom: 7 })
                .onClick(() => this.onRuleEnabledChange(rule.id, !rule.isEnabled))
                // 停用态整行 alpha 0.38（上游 ReorderableConfigList.kt:145 的 entry.enabled 口径）。
                .opacity(rule.isEnabled ? 1 : 0.38)
            }, (rule: ReplaceRule) => replaceRuleRowKey(rule))
          }
        }.width('100%').padding({ bottom: 8 })
      }.edgeEffect(EdgeEffect.None).layoutWeight(1).width('100%').scrollBar(BarState.Off)
    }.width('100%').height('100%').padding({ left: 16, right: 16, bottom: 16 })
  }

  /**
   * 正文处理页，对应上游 TextProcessingSheet.kt:392-500 ContentProcessesPage。
   *
   * 搜索行同样是 CompactTextProcessSearch（32dp / 圆角 10 / surfaceContainerLow / 放大镜 14dp）；
   * 行项是 NormalCard：padding 12、间距 8、标题 labelLargeEmphasized、副文本 labelSmall 两行，
   * 右侧 40dp 可见性钮（Outlined，启用态填 inverseSurface）+ 40dp 删除钮（Tonal，surfaceContainerLow）。
   */
  @Builder
  private ContentProcessesPage() {
    Column() {
      // 上游 CompactTextProcessSearch(fillMaxWidth().padding(vertical = 8.dp))。
      Row() {
        AppGlyph({ name: 'search', glyphSize: 14, tint: this.themeColorOnSurfaceVariant }).margin({ right: 6 })
        TextInput({ text: this.contentQuery, placeholder: '搜索' })
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorOnSurfaceVariant)
          .backgroundColor(Color.Transparent).layoutWeight(1).padding(0)
          .onChange((value: string) => this.contentQuery = value)
      }.width('100%').height(32).padding({ left: 8, right: 8 })
        .backgroundColor(this.themeColorSurfaceContainerLow).borderRadius(10)
        .margin({ top: 8, bottom: 8 })

      Scroll() {
        Column() {
          if (this.getVisibleContentProcesses().length === 0) {
            // 上游 :416-418 走 EmptyMessage(content_process_empty)，文案「当前章节没有正文处理。」。
            Column({ space: 8 }) {
              Text(this.emptyFace).fontSize(32).fontColor(this.themeColorTextSecondary)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  this.emptyFace = EMPTY_MESSAGE_FACES[Math.floor(Math.random() * EMPTY_MESSAGE_FACES.length)];
                })
              Text(Strings.get('content_process_empty')).fontSize(LABEL_MEDIUM_EMPHASIZED)
                .fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center)
                .maxLines(2).width('100%').constraintSize({ maxWidth: 240 })
            }.width('100%').padding({ top: 24, bottom: 16 }).alignItems(HorizontalAlign.Center)
          } else {
            ForEach(this.getVisibleContentProcesses(), (item: ContentProcessDisplayItem) => {
              // 上游 ContentProcessRow：NormalCard(containerColor = onSheetContent)，
              // Row(fillMaxWidth, padding 12, spacedBy 8, CenterVertically)。
              Row({ space: 8 }) {
                Column() {
                  Text(`${this.processKindTitle(item.kind)} · ${this.processActionTitle(item)}`)
                    .fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorTextPrimary).maxLines(1)
                  Text(item.selectedText).fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
                    .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 4 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                // 上游 MediumToggleButton(checked, icon = VisibilityOff, iconChecked = Visibility,
                // contentDescription = enable)：40dp 方块、extraSmallRoundShape（圆角 8），
                // Outlined 态透明底 + outlineVariant 描边，选中态容器 inverseSurface、内容 inverseOnSurface。
                Stack({ alignContent: Alignment.Center }) {
                  AppGlyph({
                    name: item.enabled ? 'visibility' : 'visibilityOff', glyphSize: 20,
                    tint: item.enabled ? this.themeColorInverseOnSurface : this.themeColorTextSecondary
                  })
                }.width(40).height(40).borderRadius(8)
                  .backgroundColor(item.enabled ? this.themeColorInverseSurface : Color.Transparent)
                  .border({ width: 1, color: this.themeColorOutlineVariant })
                  .onClick(() => this.onContentProcessToggle(item.id, !item.enabled))
                  .accessibilityText(Strings.get('enable'))
                // 上游 MediumTonalButton(icon = Delete, contentDescription = delete)：
                // 40dp 方块、圆角 8、底色 surfaceContainerLow、无描边。
                Stack({ alignContent: Alignment.Center }) {
                  AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorTextSecondary })
                }.width(40).height(40).borderRadius(8)
                  .backgroundColor(this.themeColorSurfaceContainerLow)
                  .onClick(() => this.deleteProcess = item)
                  .accessibilityText(Strings.get('delete'))
              }.width('100%').padding(12)
                .backgroundColor(this.themeColorOnSheetContent).borderRadius(10).margin({ bottom: 8 })
                .onClick(() => this.viewedProcess = item)
            }, (item: ContentProcessDisplayItem) => item.id)
          }
        }.width('100%').padding({ bottom: 8 })
      }.edgeEffect(EdgeEffect.None).layoutWeight(1).width('100%').scrollBar(BarState.Off)
    }.width('100%').height('100%').padding({ left: 16, right: 16, bottom: 16 })
  }
}
