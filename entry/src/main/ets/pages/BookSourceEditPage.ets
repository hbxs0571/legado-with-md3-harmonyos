// 书源编辑页（P5）。对齐上游 BookSourceEditScreen / BookSourceEditViewModel 的
// 六 tab + 68 字段槽；编辑对象是整条 BookSource（批1 起为上游 33 列，不再有 sourceJson 折叠列），
// 进页面时用 BookSourceCodec.stringify 投影成上游形状的 JSON 供编辑，保存时 BookSourceCodec.parse 拆回 33 列。
// path 是点路径（ruleSearch.bookList），读写走 readPath / writePath 两个辅助函数。

import { pasteboard } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import curves from '@ohos.curves';
import { BookSource } from '../model/BookSource';
import { BookSourceCodec } from '../data/codec/BookSourceCodec';
import { AppTopBar, TopBarBackButton, TopBarButton, TOP_BAR_COLLAPSED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT } from '../components/TopBar';
import { AppGlyph } from '../components/AppGlyph';
import { AppFab } from '../components/booksource/AppFab';
import { MarkdownIntro } from '../components/MarkdownIntro';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { BODY_LARGE, BODY_LARGE_LINE_HEIGHT, BODY_MEDIUM, BODY_SMALL, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { AppLog, AppLogEntry } from '../lib/AppLog';

/** 一个字段槽：path 为点路径，label 为中文标签，multi 决定用 TextArea 还是 TextInput。 */
interface FieldSpec {
  path: string;
  label: string;
  multi: boolean;
}

/** 六个选项卡的静态字段表，合计 68 项（与上游 FIELD_SPECS 一致）。 */
const TAB_NAMES: string[] = ['基本', '搜索', '发现', '详情', '目录', '正文'];

const FIELDS_BASE: FieldSpec[] = [
  { path: 'bookSourceUrl', label: '源 URL', multi: false },
  { path: 'bookSourceName', label: '源名称', multi: false },
  { path: 'bookSourceGroup', label: '源分组', multi: false },
  { path: 'bookSourceComment', label: '源注释', multi: true },
  { path: 'loginUrl', label: '登录 URL', multi: false },
  { path: 'loginUi', label: '登录 UI', multi: true },
  { path: 'loginCheckJs', label: '登录检查 JS', multi: true },
  { path: 'coverDecodeJs', label: '封面解密', multi: true },
  { path: 'bookUrlPattern', label: '书籍 URL 正则', multi: false },
  { path: 'header', label: '请求头', multi: true },
  { path: 'variableComment', label: '变量说明', multi: true },
  { path: 'concurrentRate', label: '并发率', multi: false },
  { path: 'jsLib', label: 'jsLib', multi: true }
];

const FIELDS_SEARCH: FieldSpec[] = [
  { path: 'searchUrl', label: '搜索地址', multi: true },
  { path: 'ruleSearch.checkKeyWord', label: '校验关键字', multi: false },
  { path: 'ruleSearch.bookList', label: '书籍列表规则', multi: false },
  { path: 'ruleSearch.name', label: '书名规则', multi: false },
  { path: 'ruleSearch.author', label: '作者规则', multi: false },
  { path: 'ruleSearch.kind', label: '分类规则', multi: false },
  { path: 'ruleSearch.wordCount', label: '字数规则', multi: false },
  { path: 'ruleSearch.lastChapter', label: '最新章节规则', multi: false },
  { path: 'ruleSearch.intro', label: '简介规则', multi: false },
  { path: 'ruleSearch.coverUrl', label: '封面规则', multi: false },
  { path: 'ruleSearch.bookUrl', label: '详情页 URL 规则', multi: false }
];

const FIELDS_EXPLORE: FieldSpec[] = [
  { path: 'exploreUrl', label: '发现地址规则', multi: true },
  { path: 'ruleExplore.bookList', label: '书籍列表规则', multi: false },
  { path: 'ruleExplore.name', label: '书名规则', multi: false },
  { path: 'ruleExplore.author', label: '作者规则', multi: false },
  { path: 'ruleExplore.kind', label: '分类规则', multi: false },
  { path: 'ruleExplore.wordCount', label: '字数规则', multi: false },
  { path: 'ruleExplore.lastChapter', label: '最新章节规则', multi: false },
  { path: 'ruleExplore.intro', label: '简介规则', multi: false },
  { path: 'ruleExplore.coverUrl', label: '封面规则', multi: false },
  { path: 'ruleExplore.bookUrl', label: '详情页 URL 规则', multi: false },
  { path: 'homepageModules', label: '首页模块 (JSON)', multi: true }
];

const FIELDS_INFO: FieldSpec[] = [
  { path: 'ruleBookInfo.init', label: '预处理规则', multi: true },
  { path: 'ruleBookInfo.name', label: '书名规则', multi: false },
  { path: 'ruleBookInfo.author', label: '作者规则', multi: false },
  { path: 'ruleBookInfo.kind', label: '分类规则', multi: false },
  { path: 'ruleBookInfo.wordCount', label: '字数规则', multi: false },
  { path: 'ruleBookInfo.lastChapter', label: '最新章节规则', multi: false },
  { path: 'ruleBookInfo.intro', label: '简介规则', multi: false },
  { path: 'ruleBookInfo.coverUrl', label: '封面规则', multi: false },
  { path: 'ruleBookInfo.tocUrl', label: '目录 URL 规则', multi: false },
  { path: 'ruleBookInfo.canReName', label: '允许修改书名作者', multi: false },
  { path: 'ruleBookInfo.downloadUrls', label: '下载 URL 规则', multi: true },
  { path: 'ruleBookInfo.relatedBooks', label: '关联书籍', multi: true }
];

const FIELDS_TOC: FieldSpec[] = [
  { path: 'ruleToc.preUpdateJs', label: '更新之前 JS', multi: true },
  { path: 'ruleToc.chapterList', label: '目录列表规则', multi: false },
  { path: 'ruleToc.chapterName', label: '章节名称规则', multi: false },
  { path: 'ruleToc.chapterUrl', label: '章节 URL 规则', multi: false },
  { path: 'ruleToc.formatJs', label: '格式化规则', multi: true },
  { path: 'ruleToc.isVolume', label: 'Volume 标识', multi: false },
  { path: 'ruleToc.updateTime', label: '更新时间', multi: false },
  { path: 'ruleToc.isVip', label: 'VIP 标识', multi: false },
  { path: 'ruleToc.isPay', label: '购买标识', multi: false },
  { path: 'ruleToc.nextTocUrl', label: '目录下一页规则', multi: false }
];

const FIELDS_CONTENT: FieldSpec[] = [
  { path: 'ruleContent.content', label: '正文规则', multi: true },
  { path: 'ruleContent.subContent', label: '副文规则', multi: true },
  { path: 'ruleContent.title', label: '章节名称规则', multi: false },
  { path: 'ruleContent.nextContentUrl', label: '正文下一页 URL 规则', multi: false },
  { path: 'ruleContent.webJs', label: 'WebView JS', multi: true },
  { path: 'ruleContent.sourceRegex', label: '资源正则', multi: true },
  { path: 'ruleContent.replaceRegex', label: '替换规则', multi: true },
  { path: 'ruleContent.imageStyle', label: '图片样式', multi: false },
  { path: 'ruleContent.imageDecode', label: '图片解密', multi: true },
  { path: 'ruleContent.payAction', label: '购买操作', multi: true },
  { path: 'ruleContent.callBackJs', label: 'callBackJs', multi: true }
];

/** 类型下拉四档，对齐上游 book_type 数组。 */
const SOURCE_TYPES: string[] = ['文本', '音频', '图片', '文件'];

// 十项顺序与文案照上游 BookSourceEditScreen.kt:383-413 的 RoundDropdownMenuItem：
// login 登录 / search 搜索 / cookie 清除 Cookie / auto_complete 自动补全（带勾）/
// copy_source 拷贝源 / paste_source 粘贴源 / set_source_variable 设置源变量 /
// str_share 字符串分享 / log 日志 / help 帮助。
// 直接用 UiMenuItem（而不是另立同形 interface）：ArkTS 不支持结构类型互传。
const MORE_ITEMS: UiMenuItem[] = [
  { key: 'login', title: '登录' },
  { key: 'search', title: '搜索' },
  { key: 'clear_cookie', title: '清除 Cookie' },
  { key: 'autocomplete', title: '自动补全' },
  { key: 'copy', title: '拷贝源' },
  { key: 'paste', title: '粘贴源' },
  { key: 'variables', title: '设置源变量' },
  { key: 'share', title: '字符串分享' },
  { key: 'log', title: '日志' },
  { key: 'help', title: '帮助' }
];

@Entry
@Component
export struct BookSourceEditPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 进入时携带的书源；undefined 表示新建。 */
  @Prop @Watch('onSourceChanged') editingSource?: BookSource = undefined;
  onBack: () => void = () => {};
  onSaveSource: (source: BookSource, exitAfter: boolean) => void =
    (_source: BookSource, _exitAfter: boolean) => {};
  onOpenSourceSearch: (keyword: string, sourceUrl: string) => void = (_keyword: string, _sourceUrl: string) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** P9 登录/清 Cookie/源变量回调，由 Index 接线。 */
  onOpenSourceLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  onClearSourceCookie: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 打开书源调试页（P10，溢出菜单「日志」）。 */
  onOpenSourceDebug: (sourceUrl: string) => void = (_sourceUrl: string) => {};

  @State private activeTab: number = 0;
  @State private rootObj: Record<string, Object> = {};
  @State private rev: number = 0;
  @State private sourceTypeIndex: number = 0;
  @State private autoComplete: boolean = true;
  @State private moreMenuVisible: boolean = false;
  /** 类型选项卡的下拉菜单（对齐上游 SourceEditOptionCard type 的 RoundDropdownMenu）。 */
  @State private sourceTypeMenuVisible: boolean = false;
  @State private variablePanelVisible: boolean = false;
  @State private variableDraft: string = '';
  /** 字段编辑底部 sheet：对齐上游 editingFieldPath / SourceEditFieldSheet。 */
  @State private fieldSheetVisible: boolean = false;
  @State private editingFieldPath: string = '';
  @State private editingFieldLabel: string = '';
  @State private editingFieldDraft: string = '';
  /** 帮助弹层：对齐上游 BookSourceEditSheet.Help(content) + MarkdownSheet(R.string.help)。 */
  @State private helpSheetVisible: boolean = false;
  @State private helpText: string = '';
  /**
   * 日志弹层：对齐上游 BookSourceEditScreen.kt:180-183 `AppLogSheet(show = activeSheet is Log)`，
   * 由溢出菜单的 ShowLog（BookSourceEditViewModel.kt:96）打开——**不是**调试页；
   * 调试页走顶栏 BugReport（SaveAndDebug）。
   */
  @State private logSheetVisible: boolean = false;
  @State private logLines: AppLogEntry[] = [];
  @State private logDetail: string = '';
  /**
   * 日志详情的对话框 id：上游 LogDetailSheet.kt:23-43 用 AppAlertDialog（**居中对话框**，
   * 不是底部半模态），确认键为系统 ok。ArkUI 的 bindSheet 只能做半模态，形态对不上，
   * 所以改用 openCustomDialog 承载一个 M3 AlertDialog 形态的 builder。
   */
  private logDetailDialogId: number = -1;
  /** openCustomDialog 的 builder 需要存成成员（@Builder 方法不能直接传给 SDK）。 */
  private logDetailBuilder: (() => void) | undefined = undefined;
  /** 顶栏随内容滚动折叠。上游是随滚动连续插值（collapsedFraction），本地同向实现。 */
  @State private collapsedHeader: boolean = false;
  /**
   * 连续折叠进度 0..1，等价 M3 `TopAppBarState.collapsedFraction = heightOffset / heightOffsetLimit`。
   * 上游 heightOffsetLimit 由下行（展开标题区）实测高度决定（AppBar.kt:2927-2933），
   * 本地下行高度是固定的「展开高 - 收起高」，所以分母直接用这个差值。
   */
  @State private headerCollapseFraction: number = 0;
  /** 六个 tab 各自独立的 Scroller，供顶栏折叠判定读取 yOffset。 */
  private tabScrollers: Scroller[] = [
    new Scroller(), new Scroller(), new Scroller(), new Scroller(), new Scroller(), new Scroller()
  ];

  aboutToAppear(): void {
    this.loadIntoRoot();
  }

  private onSourceChanged(): void {
    this.loadIntoRoot();
  }

  /**
   * 把 editingSource 还原成上游形状的可编辑 JSON；新建给空对象。
   *
   * 上游编辑页编辑的就是整条 `BookSource` 实体（`BookSourceEditViewModel.kt`），
   * 序列化成 JSON 与 `BookSourceCodec.stringify` 的输出一致（键序照 `BookSource.kt`、
   * null 不输出、rule 列解析回对象），所以这里用它做实体→JSON 的投影，
   * 编辑完成后由 `save()` 再 `BookSourceCodec.parse` 回 33 列。
   */
  private loadIntoRoot(): void {
    let obj: Record<string, Object> = {};
    if (this.editingSource !== undefined) {
      try {
        obj = JSON.parse(BookSourceCodec.stringify(this.editingSource)) as Record<string, Object>;
      } catch (_) {
        obj = {};
      }
    }
    this.rootObj = obj;
    this.sourceTypeIndex = this.editingSource?.bookSourceType ?? 0;
    this.rev++;
  }

  /** 读点路径（只认 string 值；布尔/数字由开关单独管理）。 */
  private readPath(path: string): string {
    const parts = path.split('.');
    let cur: Object | undefined = this.rootObj;
    for (let i = 0; i < parts.length; i++) {
      if (cur === undefined || cur === null || typeof cur !== 'object') { return ''; }
      cur = (cur as Record<string, Object>)[parts[i]];
    }
    return typeof cur === 'string' ? cur : '';
  }

  /** 写点路径，缺的中间段自动建空对象。 */
  private writePath(path: string, value: string): void {
    const parts = path.split('.');
    let cur: Record<string, Object> = this.rootObj;
    for (let i = 0; i < parts.length - 1; i++) {
      let next = cur[parts[i]];
      if (next === undefined || next === null || typeof next !== 'object') {
        const created: Record<string, Object> = {};
        cur[parts[i]] = created;
        next = created;
      }
      cur = next as Record<string, Object>;
    }
    cur[parts[parts.length - 1]] = value;
  }

  /** 读布尔开关（缺省用定义值）。 */
  private readBool(key: string, def: boolean): boolean {
    const value = this.rootObj[key];
    return typeof value === 'boolean' ? value : def;
  }

  private writeBool(key: string, value: boolean): void {
    this.rootObj[key] = value;
  }

  private fieldsForTab(): FieldSpec[] {
    if (this.activeTab === 0) { return FIELDS_BASE; }
    if (this.activeTab === 1) { return FIELDS_SEARCH; }
    if (this.activeTab === 2) { return FIELDS_EXPLORE; }
    if (this.activeTab === 3) { return FIELDS_INFO; }
    if (this.activeTab === 4) { return FIELDS_TOC; }
    return FIELDS_CONTENT;
  }

  /**
   * 保存整条 sourceJson，并从 JSON 重建 5 个派生列（与 BookSourceImporter.toRule 同口径）。
   * exitAfter 对齐上游：Save（FAB）→ save(Finish) 保存后退出编辑页；
   * SaveAndLogin/Search/Debug/Variable → save(OpenXxx) **只保存不退出**（BookSourceEditViewModel.kt:67-99）。
   */
  private save(exitAfter: boolean = true): void {
    const url = this.readPath('bookSourceUrl').trim();
    if (url.length === 0) {
      this.onUnavailableAction('源 URL 不能为空');
      return;
    }
    // 把「类型」写回 JSON（bookSourceType 既是 JSON 字段也是派生列）。
    this.rootObj['bookSourceType'] = this.sourceTypeIndex;
    let json = '';
    try {
      json = JSON.stringify(this.rootObj);
    } catch (_) {
      this.onUnavailableAction('书源 JSON 序列化失败');
      return;
    }
    const parsed = BookSourceCodec.parse(json);
    if (parsed === null) {
      this.onUnavailableAction('书源内容不合法，无法保存');
      return;
    }
    // customOrder 不在编辑页暴露（上游同样如此），沿用原值。
    parsed.customOrder = this.editingSource?.customOrder ?? 0;
    this.onSaveSource(parsed, exitAfter);
  }

  /** 溢出菜单的动作列表；「自动补全」带当前勾选态（上游 isSelected = state.autoComplete）。 */
  private moreMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let i = 0; i < MORE_ITEMS.length; i++) {
      const item = MORE_ITEMS[i];
      items.push({
        key: item.key,
        title: item.title,
        selected: item.key === 'autocomplete' ? this.autoComplete : false
      });
    }
    return items;
  }

  /**
   * 溢出菜单动作。对齐上游 BookSourceEditViewModel.kt:66-99：
   * login/search/variables/log 都是 `save { 打开对应界面 }`，即**先保存再动作**，
   * 所以这里也先落一次 save()，不再要求用户手动点保存。
   */
  private async onMoreAction(key: string): Promise<void> {
    this.moreMenuVisible = false;
    const url = this.readPath('bookSourceUrl').trim();
    // 需要源 URL 的项：先保存再执行（上游 save 内部也会校验源 URL 非空）。
    const needUrl = key === 'login' || key === 'clear_cookie' || key === 'log' ||
      key === 'search' || key === 'variables';
    if (needUrl && url.length === 0) {
      this.onUnavailableAction('源 URL 不能为空');
      return;
    }
    if (needUrl) {
      // 上游 SaveAndXxx 是 save(OpenXxx)：只保存、留在编辑页，再执行动作。
      this.save(false);
    }
    if (key === 'copy') {
      try {
        await pasteboard.getSystemPasteboard()
          .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, JSON.stringify(this.rootObj, null, 2)));
        this.onUnavailableAction('书源 JSON 已复制到剪贴板');
      } catch (_) {
        this.onUnavailableAction('复制失败');
      }
    } else if (key === 'paste') {
      try {
        const data = await pasteboard.getSystemPasteboard().getData();
        const text = data?.getPrimaryText() ?? '';
        if (text.length === 0) { this.onUnavailableAction('剪贴板没有文本'); return; }
        const obj = JSON.parse(text) as Record<string, Object>;
        this.rootObj = obj;
        this.sourceTypeIndex = typeof obj['bookSourceType'] === 'number' ? obj['bookSourceType'] as number : 0;
        this.rev++;
        this.onUnavailableAction('已从剪贴板粘贴书源');
      } catch (_) {
        this.onUnavailableAction('粘贴失败：剪贴板不是合法书源 JSON');
      }
    } else if (key === 'share') {
      try {
        await pasteboard.getSystemPasteboard()
          .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, JSON.stringify(this.rootObj, null, 2)));
        this.onUnavailableAction('书源 JSON 已复制，可粘贴分享');
      } catch (_) {
        this.onUnavailableAction('分享失败');
      }
    } else if (key === 'search') {
      this.onOpenSourceSearch(this.readPath('bookSourceName'), url);
    } else if (key === 'autocomplete') {
      this.autoComplete = !this.autoComplete;
      this.onUnavailableAction(this.autoComplete ? '已开启自动补全' : '已关闭自动补全');
    } else if (key === 'login') {
      this.onOpenSourceLogin(url);
    } else if (key === 'clear_cookie') {
      this.onClearSourceCookie(url);
    } else if (key === 'variables') {
      this.variableDraft = this.readPath('variable');
      this.variablePanelVisible = true;
    } else if (key === 'log') {
      // 上游 ShowLog 打开 AppLogSheet（BookSourceEditViewModel.kt:96 + EditScreen.kt:180-183），
      // 调试页是顶栏 BugReport 的 SaveAndDebug，两者不是同一个入口。
      this.logLines = AppLog.getAll();
      this.logSheetVisible = true;
    } else if (key === 'help') {
      this.openHelp();
    }
  }

  /**
   * 打开帮助：对齐上游 BookSourceEditViewModel.kt:123-129 showHelp()，
   * 读 assets/web/help/md/ruleHelp.md 后塞进 Help sheet（MarkdownSheet + MarkdownBlock）。
   * 本地同一个文件放在 rawfile/web/help/md/ruleHelp.md，读取方式照 OpenSourceLicensePage.ets:44。
   */
  private openHelp(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('无法读取随应用提供的书源帮助');
      return;
    }
    try {
      const data = context.resourceManager.getRawFileContentSync('web/help/md/ruleHelp.md');
      this.helpText = util.TextDecoder.create('utf-8').decodeToString(data);
      this.helpSheetVisible = true;
    } catch (_) {
      this.onUnavailableAction('书源帮助读取失败');
    }
  }

  /**
   * 字段卡片：对齐上游 SourceEditFieldCard（BookSourceEditScreen.kt:193-218）。
   * label 用 titleSmall，值摘要用 bodyMedium/onSurfaceVariant、空值「—」、maxLines4 省略；
   * 点击整卡打开底部 sheet 编辑。字段 path 映射一行不改（只经 readPath 读摘要）。
   */
  @Builder FieldCard(spec: FieldSpec) {
    Column() {
      // 上游 titleSmall = 14.sp Bold（Typography.kt:30），调用点须显式加 Bold。
      Text(spec.label).fontSize(TITLE_SMALL).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary).width('100%')
      Text(this.readPath(spec.path).length > 0 ? this.readPath(spec.path) : '—')
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
        .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').margin({ top: 4 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 12, bottom: 12 })
    // 上游 SourceEditFieldCard（BookSourceEditScreen.kt:193-218）用 GlassCard 壳：
    // containerColor 默认 surfaceContainer（= themeColorSurfaceTertiary，ThemePalette.ets 发布位），
    // cornerRadius 默认 themeSettings.baseCardCornerRadius=16f（GlassCard.kt:79 + ThemeSettings.kt:29）。
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(16)
    .onClick(() => this.openFieldSheet(spec))
  }

  /** 打开字段编辑 sheet：把当前值灌进草稿，确认时按同一 path 写回。 */
  private openFieldSheet(spec: FieldSpec): void {
    this.editingFieldPath = spec.path;
    this.editingFieldLabel = spec.label;
    this.editingFieldDraft = this.readPath(spec.path);
    this.fieldSheetVisible = true;
  }

  /**
   * 选项卡片：对齐上游 SourceEditOptionCard（BookSourceEditScreen.kt:321-370）——
   * GlassCard 壳 + labelSmall(11sp) 单行标题 + 可选 subtitle TextCard + 选中时 16dp Check。
   */
  @Builder OptionCard(title: string, subtitle: string, checked: boolean, onClick: () => void) {
    Row() {
      Text(title)
        .fontSize(LABEL_SMALL).fontColor(this.themeColorTextPrimary)
        // 上游 .basicMarquee()：单行超长时跑马灯滚动，本地对应 TextOverflow.MARQUEE。
        .maxLines(1).textOverflow({ overflow: TextOverflow.MARQUEE })
        .layoutWeight(1).padding({ top: 8, bottom: 8 })
      if (subtitle.length > 0) {
        // 上游 TextCard(backgroundColor = colorScheme.surface, cornerRadius = 16.dp)。
        Text(subtitle)
          .fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          .borderRadius(16).backgroundColor(this.themeColorSurfacePrimary)
      }
      if (checked) {
        // 上游 AppIcon(Check, size 16, padding end 8, tint = primary)。
        AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
          .margin({ left: 4, right: 8 })
      }
    }
    .width('100%')
    .padding({ left: 12, right: 4 })
    .justifyContent(FlexAlign.SpaceBetween).alignItems(VerticalAlign.Center)
    // 上游同样用 GlassCard 壳：surfaceContainer + baseCardCornerRadius(16f)。
    .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(16)
    .onClick(onClick)
  }

  /** 类型下拉菜单项：对齐上游 RoundDropdownMenu 的四档，选中项打勾。 */
  private sourceTypeMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let i = 0; i < SOURCE_TYPES.length; i++) {
      items.push({ key: String(i), title: SOURCE_TYPES[i], selected: this.sourceTypeIndex === i });
    }
    return items;
  }

  /** 选项区：对齐上游 BookSourceOptions（BookSourceEditScreen.kt:254-319）两行三列网格。 */
  @Builder OptionsGrid() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Stack({ alignContent: Alignment.End }) {
          this.OptionCard(SOURCE_TYPES[this.sourceTypeIndex], SOURCE_TYPES[this.sourceTypeIndex], false, () => {
            this.sourceTypeMenuVisible = true;
          })
        }.layoutWeight(1)
        // @Builder 调用返回 void，不能链式挂属性；bindPopup 挂在外层 Stack 上。
        .bindPopup(this.sourceTypeMenuVisible, {
          builder: () => { this.TypeMenuBuilder(); },
          placement: Placement.Bottom,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (event: PopupStateChangeParam) => {
            if (!event.isVisible) { this.sourceTypeMenuVisible = false; }
          }
        })
        Stack() {
          this.OptionCard('启用', '', this.readBool('enabled', true), () => {
            this.writeBool('enabled', !this.readBool('enabled', true)); this.rev++;
          })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('发现', '', this.readBool('enabledExplore', true), () => {
            this.writeBool('enabledExplore', !this.readBool('enabledExplore', true)); this.rev++;
          })
        }.layoutWeight(1)
      }.width('100%')
      Row({ space: 8 }) {
        Stack() {
          this.OptionCard('CookieJar', '', this.readBool('enabledCookieJar', true), () => {
            this.writeBool('enabledCookieJar', !this.readBool('enabledCookieJar', true)); this.rev++;
          })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('EventListener', '', this.readBool('eventListener', false), () => {
            this.writeBool('eventListener', !this.readBool('eventListener', false)); this.rev++;
          })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('自定义按钮', '', this.readBool('customButton', false), () => {
            this.writeBool('customButton', !this.readBool('customButton', false)); this.rev++;
          })
        }.layoutWeight(1)
      }.width('100%')
    }.width('100%')
  }

  @Builder TypeMenuBuilder() {
    UiMenuPanel({
      items: this.sourceTypeMenuItems(),
      panelWidth: 160,
      onSelect: (key: string) => {
        this.sourceTypeIndex = Number(key);
        this.sourceTypeMenuVisible = false;
      }
    })
  }

  // @BuilderParam 槽位须传 @Builder 方法引用；内联 lambda 直接实例化 struct 会
  // 在运行时变成裸构造函数调用（class constructor cannot called without 'new'）。
  @Builder editNavSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder editActionsSlot() {
    // 上游 :101-110 顺序：BugReport（保存并调试）在前、MoreVert（更多）在后。
    // 图标已按上游 ic_bug_report.xml 补齐为 bugReport，不再用近似；
    // accessibility 文案按上游 contentDescription：debug_source = 「调试源」、more_menu = 「更多菜单」
    // （values-zh-rCN/strings.xml:654 / :942），此前只写在注释里、没真传给按钮，读屏读不到。
    TopBarButton({
      icon: 'bugReport', showDivider: false, accessibilityLabel: '调试源',
      onSelect: () => this.saveAndDebug()
    })
    // 「更多」是下拉菜单不是底部弹层：上游 BookSourceEditScreen.kt:382 用 RoundDropdownMenu。
    // @Builder 调用不能链式挂属性，故用 Stack 承载 bindPopup（项目内 UiMenu 的既有用法）。
    Stack() {
      TopBarButton({
        icon: 'more', showDivider: false, accessibilityLabel: '更多菜单',
        onSelect: () => { this.moreMenuVisible = true; }
      })
    }
    .bindPopup(this.moreMenuVisible, {
      builder: () => { this.MoreMenuPanel(); },
      placement: Placement.Bottom,
      enableArrow: false,
      autoCancel: true,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible) { this.moreMenuVisible = false; }
      }
    })
  }

  /** 保存并调试：沿用现有保存，成功后把该源送到调试页。 */
  private saveAndDebug(): void {
    const url = this.readPath('bookSourceUrl').trim();
    if (url.length === 0) {
      this.onUnavailableAction('源 URL 不能为空');
      return;
    }
    // 上游 SaveAndDebug = save(OpenDebug)：保存后留在编辑页，调试页盖在其上。
    this.save(false);
    this.onOpenSourceDebug(url);
  }

  /**
   * 顶栏折叠：按滚动偏移算连续进度，对齐 M3 `collapsedFraction = heightOffset / heightOffsetLimit`
   * （androidx AppBar.kt:2106-2110）。上游由 nestedScroll 直接驱动 heightOffset，
   * 这里拿 ArkUI 的 Scroll 偏移折算：滚过下行（展开标题区）的全部高度即视为完全收起。
   * 不挂 animateTo —— 上游随手指连续变化，加动画反而滞后。
   */
  private updateHeaderOffset(scroller: Scroller): void {
    const offset = scroller.currentOffset().yOffset;
    // 下行高度 = 展开高 - 收起高（112/136 - 64），与 AppBar.kt:2920 的 height 实参同义。
    const limit = this.collapsedHeaderLimit();
    const next = limit > 0 ? Math.min(1, Math.max(0, offset / limit)) : (offset > 0 ? 1 : 0);
    if (Math.abs(next - this.headerCollapseFraction) > 0.001) {
      this.headerCollapseFraction = next;
    }
    // 布尔折叠仍保留：其它依赖 collapsed 的判定（无障碍、点击区）继续可用。
    const shouldCollapse = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  /** 折叠分母：展开高与收起高的差。副标题存在时展开高是 136，否则 112。 */
  private collapsedHeaderLimit(): number {
    const expanded = TOP_BAR_EXPANDED_HEIGHT;
    return expanded - TOP_BAR_COLLAPSED_HEIGHT;
  }

  build() {
    Column() {
      AppTopBar({
        title: this.editingSource === undefined ? '新建书源' : '编辑书源',
        hasNavigation: true,
        collapsed: this.collapsedHeader,
        collapseFraction: this.headerCollapseFraction,
        navigationIcon: () => { this.editNavSlot() },
        actions: () => { this.editActionsSlot() }
      })

      Stack({ alignContent: Alignment.BottomEnd }) {
        Tabs({ barPosition: BarPosition.Start, index: this.activeTab }) {
          ForEach(TAB_NAMES, (name: string, index: number) => {
            TabContent() {
              Scroll(this.tabScrollers[index]) {
                Column({ space: 12 }) {
                  if (index === 0) {
                    this.OptionsGrid()
                  }
                  ForEach(this.fieldsForTab(), (spec: FieldSpec) => { this.FieldCard(spec) })
                }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 96 })
              }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
                .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
                .onScroll(() => { this.updateHeaderOffset(this.tabScrollers[index]); })
            }.tabBar(this.tabCard(name, index))
          }, (name: string) => name)
        }
        .onChange((index: number) => { this.activeTab = index; })
        .width('100%').height('100%')
        .barMode(BarMode.Scrollable)

        // 右下保存 FAB：复用批3新建的 AppFab（批4调试页复用同一组件）。
        AppFab({
          icon: 'profileSave',
          fabAccessibilityText: '保存',
          onFabClick: () => this.save()
        })
        .margin({ right: 16, bottom: 16 })

        // 源变量面板：必须放在 Stack 内条件渲染。原先用 `.overlay(this.VariablePanelBuilder())`，
        // 而 overlay 即便 Builder 内容为空也会生成一个覆盖全屏的 overlay 节点，把整页点击全部吃掉
        // （表现为字段卡片、tab、按钮全部点不动）。
        if (this.variablePanelVisible) {
          this.VariablePanelBuilder()
        }

        // 日志弹层（底部半模态）的承载点：1x1 占位 Stack，
        // 避免与上面的 helpSheet、下面的 fieldSheet 挤在同一个组件上（一个组件只能绑一个半模态）。
        // 日志**详情**不再是半模态：上游 LogDetailSheet.kt:23 是 AppAlertDialog（居中对话框），
        // 已改由 openCustomDialog 承载（见 openLogDetailDialog）。
        Stack() {
        }
        .width(1).height(1)
        .bindSheet($$this.logSheetVisible, this.LogSheetBuilder(), {
          backgroundColor: this.themeColorSurfaceTertiary,
          height: SheetSize.FIT_CONTENT,
          // 上游 AppLogSheet 走 AppModalBottomSheet，M3 分支无右上关闭按钮。
          showClose: false,
          enableOutsideInteractive: true
        })
      }
      .layoutWeight(1)
      // ArkUI 一个组件只能绑定一个半模态：原先 fieldSheet 与 helpSheet 都挂在最外层 Column 上，
      // 后一个会覆盖前一个，导致两个 sheet 都弹不出来（表现为点字段卡片、点「帮助」全无反应）。
      // 这里把 helpSheet 移到内层 Stack，两个 sheet 各归一个组件。
      .bindSheet($$this.helpSheetVisible, this.HelpSheetBuilder(), {
        backgroundColor: this.themeColorSurfaceTertiary,
        height: SheetSize.FIT_CONTENT,
        // 上游 MarkdownSheet 走 AppModalBottomSheet，M3 分支（AppModalBottomSheet.kt:145-153）
        // 只画 DragHandle、无右上关闭按钮；bindSheet 的 showClose 默认 true 会多画一个 ×。
        showClose: false,
        enableOutsideInteractive: true
      })
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? this.themeAppBackground : this.themeColorSurfacePrimary)
    // 上游 AppModalBottomSheet 默认 enableOutsideInteractive=true、sheetGesturesEnabled=true：
    // 点遮罩或下滑都能关闭。字段 sheet 按上游去掉了「取消/确认」按钮（SourceEditFieldSheet.kt:220-252），
    // 因此这里必须保留遮罩可点，否则 sheet 打开后无任何关闭途径，整页看起来无法交互。
    .bindSheet($$this.fieldSheetVisible, this.FieldSheetBuilder(), {
      backgroundColor: this.themeColorSurfaceTertiary,
      height: SheetSize.FIT_CONTENT,
      // 同上：上游 AppModalBottomSheet 的 M3 分支没有右上关闭按钮。
      showClose: false,
      enableOutsideInteractive: true
    })
  }

  /**
   * M3 分段 tab（AppTabRow.kt:40-56 的 PrimaryScrollableTabRow）：
   * 透明底、无分隔线、选中字用 primary、未选用 onSurfaceVariant、指示条在选中段下方。
   */
  @Builder tabCard(label: string, index: number) {
    Column() {
      Text(label)
        .fontSize(LABEL_LARGE)
        .fontWeight(this.activeTab === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.activeTab === index ? this.themeColorAccent : this.themeColorTextSecondary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
      Row()
        .width(this.activeTab === index ? 24 : 0)
        .height(3)
        .borderRadius(2)
        .backgroundColor(this.themeColorAccent)
        .margin({ top: 4 })
    }
    .justifyContent(FlexAlign.Center)
    .padding({ left: 8, right: 8, top: 8, bottom: 4 })
    .constraintSize({ minWidth: 0 })
  }

  /**
   * 字段编辑 sheet：对齐上游 SourceEditFieldSheet（:220-252）——
   * 单一 AppTextField（minLines4/maxLines24），按字段 label 作标题，实时回写、无确认/取消按钮。
   * 本地用 TextArea 承载多行，constraintSize 近似 minLines/maxLines 的动态高度；
   * onChange 直接 writePath（上游 onValueChange 实时回写），关闭即完成。
   */
  @Builder FieldSheetBuilder() {
    Column() {
      Text(this.editingFieldLabel).fontSize(TITLE_LARGE).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 20, right: 20, top: 16, bottom: 8 })
      TextArea({ placeholder: this.editingFieldLabel, text: this.editingFieldDraft })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
        .constraintSize({ minHeight: 96, maxHeight: 320 })
        .margin({ left: 20, right: 20, bottom: 20 })
        .onChange((value: string) => {
          this.editingFieldDraft = value;
          this.writePath(this.editingFieldPath, value);
        })
    }
    .width('100%').backgroundColor(this.themeColorSurfacePrimary)
  }

  /** P9 源变量编辑面板：直接改 sourceJson 的 variable 键，保存时随整条写回。 */
  @Builder VariablePanelBuilder() {
    if (this.variablePanelVisible) {
      Column() {
        Row() {
          Text('设置源变量').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          Blank()
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
            .onClick(() => { this.variablePanelVisible = false; })
        }.width('100%').padding({ left: 20, right: 20, top: 16, bottom: 8 })
        Text('变量名=值，每行一个。供书源 JS 通过 source.getVariable 读取。')
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).padding({ left: 20, right: 20, bottom: 8 })
        TextArea({ placeholder: 'key=value', text: this.variableDraft })
          .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
          .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8).height(160)
          .margin({ left: 20, right: 20 })
          .onChange((value: string) => { this.variableDraft = value; })
        Button('保存变量').width('calc(100% - 40vp)').margin({ left: 20, right: 20, top: 12, bottom: 20 })
          .onClick(() => {
            this.writePath('variable', this.variableDraft);
            this.variablePanelVisible = false;
            this.onUnavailableAction('源变量已写入，点「保存」生效');
          })
      }
      .width('100%').backgroundColor(this.themeColorSurfacePrimary)
      .padding({ bottom: 16 })
    }
  }

  /** 下拉菜单面板：Reuse UiMenuPanel（对齐 RoundDropdownMenu 的两层卡片结构）。 */
  @Builder MoreMenuPanel() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: 220,
      onSelect: (key: string) => { this.onMoreAction(key); }
    })
  }

  /**
   * 帮助弹层：对齐上游 BookSourceEditScreen.kt:184-190 的
   * `MarkdownSheet(title = R.string.help, content = helpSheet.content)`。
   */
  @Builder HelpSheetBuilder() {
    Column() {
      Text('帮助')
        .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Center)
        .padding({ left: 56, right: 56, bottom: 16 })
      Scroll() {
        Column() {
          MarkdownIntro({
            source: this.helpText,
            textColor: this.themeColorTextPrimary,
            bodySize: BODY_LARGE,
            bodyLineHeight: BODY_LARGE_LINE_HEIGHT
          })
          Row().height(16)
        }.width('100%')
      }
      .width('100%').constraintSize({ maxHeight: '80%' })
      .scrollBar(BarState.Off)
      .align(Alignment.TopStart)
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  /**
   * 日志弹层：对齐上游 ui/widget/components/log/AppLogSheet.kt:47-76。
   * 标题 log「日志」+ endAction MediumTonalButton(DeleteSweep, contentDescription=clear「清除」)；
   * 空态 EmptyMessage(message=no_logs「暂无日志」)；列表项 = 时间(labelMedium/outline) + 内容(bodyMedium/onSurface, maxLines 2)。
   */
  @Builder LogSheetBuilder() {
    Column() {
      Stack() {
        Text('日志')
          .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .maxLines(1).width('100%').textAlign(TextAlign.Center)
          .padding({ left: 56, right: 56 })
        Row() {
          // 上游 AppLogSheet.kt:52 的 endAction 用 `Icons.Default.DeleteSweep`。
          AppGlyph({ name: 'deleteSweep', glyphSize: 22, tint: this.themeColorAccent })
        }
        .width(40).height(40)
        .borderRadius(20)
        .justifyContent(FlexAlign.Center)
        .position({ x: '100%', y: 0 })
        .markAnchor({ x: 40, y: 0 })
        .accessibilityText('清除')
        .onClick(() => {
          AppLog.clear();
          this.logLines = [];
        })
      }
      .width('100%').height(40).margin({ bottom: 16 })
      if (this.logLines.length === 0) {
        // 上游 :62-63 EmptyMessage(fillMaxWidth, message=no_logs)。
        Text('暂无日志')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').textAlign(TextAlign.Center)
          .padding({ top: 24, bottom: 24 })
      } else {
        List() {
          ForEach(this.logLines, (entry: AppLogEntry) => {
            ListItem() {
              Column() {
                // 上游 AppLogSheet.kt:121-127：时间行 labelMedium/outline、正文 bodyMedium/onSurface。
                Text(AppLog.formatTime(entry.timestamp))
                  .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                  .maxLines(1).width('100%')
                Text(entry.content())
                  .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%').margin({ top: 4 })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding(16)
              .onClick(() => { this.openLogDetailDialog(entry.content()); })
            }
          }, (entry: AppLogEntry) => `${entry.timestamp}:${entry.message.length}`)
        }
        .width('100%')
        // 上游 LazyColumn contentPadding bottom 16。
        .contentEndOffset(16)
        .constraintSize({ maxHeight: '60%' })
        .scrollBar(BarState.Auto)
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  /**
   * 日志详情：上游 LogDetailSheet.kt:23-43 是 **AppAlertDialog**（居中对话框），不是底部半模态：
   * `AppAlertDialog(show, onDismissRequest, title = "Log", content = { SelectionContainer {
   *   Column(heightIn(max = 400.dp).verticalScroll(...)) { AppText(content, bodySmall) } } },
   *   confirmText = stringResource(android.R.string.ok), onConfirm = onDismissRequest)`。
   * AppAlertDialog 的 M3 分支（AppAlertDialog.kt:100-151）= Material3 AlertDialog：
   * containerColor=surfaceContainer、titleContentColor=onSurface、textContentColor=onSurfaceVariant、
   * 确认按钮 PrimaryButton(filled, labelLarge)。
   * 这里用 openCustomDialog 承载，容器/标题/按钮重排成 M3 Dialog 形态（与 PromptDialogContent 同口径）。
   */
  @Builder LogDetailBuilder() {
    Column() {
      // M3 AlertDialog 标题：headlineSmall 档，左对齐、与内容间距 16。
      Text('Log')
        .fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextPrimary)
        .maxLines(1).width('100%').textAlign(TextAlign.Start)
      // M3 AlertDialog 的 text 区：textContentColor=onSurfaceVariant、正文 bodySmall、
      // 最高 400dp（LogDetailSheet.kt:29-37）。这里直接给 Text 限高而不是包 Scroll：
      // Column 内的 Scroll 没有确定高度，内容撑不起时高度塌成 0，正文会整段消失。
      Text(this.logDetail)
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
        .width('100%').copyOption(CopyOptions.LocalDevice)
        .constraintSize({ maxHeight: 400 })
        .margin({ top: 16 })
      // 确认按钮：M3 AlertDialog 的 confirmButton = PrimaryButton（filled，文字 labelLarge）。
      Row() {
        Button('确定')
          .type(ButtonType.Normal)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorOnPrimary)
          .backgroundColor(this.themeColorAccent)
          .borderRadius(20)
          .onClick(() => { this.closeLogDetailDialog(); })
      }
      .width('100%').justifyContent(FlexAlign.End).margin({ top: 24 })
    }
    // M3 AlertDialog：minWidth 280vp、padding 24、圆角 28、底色 surfaceContainer。
    .width(312)
    .padding(24)
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(28)
  }

  /** 打开日志详情对话框（居中，对齐上游 AppAlertDialog）。 */
  private openLogDetailDialog(line: string): void {
    this.logDetail = line;
    this.logDetailBuilder = (): void => { this.LogDetailBuilder(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.logDetailBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.logDetailDialogId = -1; this.logDetail = ''; }
    }).then((dialogId: number) => {
      this.logDetailDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开日志详情对话框失败:', error);
    });
  }

  /** 关闭日志详情对话框；重复关闭是安全调用。 */
  private closeLogDetailDialog(): void {
    if (this.logDetailDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.logDetailDialogId);
      this.logDetailDialogId = -1;
    }
    this.logDetail = '';
  }
}
