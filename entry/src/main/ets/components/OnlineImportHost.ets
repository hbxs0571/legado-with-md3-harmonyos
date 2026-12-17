/**
 * 在线导入宿主：对齐上游 `ui/association/OnLineImportActivity.kt:53-98`。
 *
 * 上游是一个透明 Activity：拿到 `legado://import/{path}?src={url}` 后按 path 弹对应的
 * `ImportXxxDialog(finishOnDismiss = true)`，或读字节导入排版配置；`importonline` 与未知
 * path 则走 `determineType` 先判 Content-Type，JSON 再按内容分七类。本地没有 Activity 栈，
 * 由本组件承载同一条链路：Index 解析 scheme 后传一个 request，本组件按 kind 分派；
 * 任一分支结束（确认导入 / 取消 / 弹窗确定）都调 `onClose` 让宿主撤销挂载。
 *
 * 复用已有容器，不复制它们的解析/查重/落库逻辑：
 *   - 六个 Import 容器（订阅源 / 替换规则 / 主题 / 词典 / TXT 目录 / HTTP TTS）共用
 *     `ImportRulesPanel`，与 `SubscriptionSubPages` 已验收的形态一致；
 *   - `OnLineImportViewModel.determineType` 负责 Content-Type 分流与缓存落盘；
 *   - `AssociationDetectViewModel.detect` 负责 JSON 顶层键识别。
 *
 * 与上游的一处形态差异（如实标注）：上游 `finishOnDismiss=true` 在 dialog dismiss 时
 * `activity.finish()`；本地把这一步换成 `onClose()` 回调，效果同为「关掉整个导入层」。
 */
import { Context } from '@kit.AbilityKit';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { AppAlertDialog } from './AppAlertDialog';
import { ImportRulesPanel } from './ImportRulesPanel';
import {
  ImportRulesEffect, ImportRulesEffectKind, ImportRulesIntent, ImportRulesIntentKind,
  ImportRulesUiStateModel
} from '../domain/contract/ImportRulesContract';
import {
  OnLineImportViewModel, OnLineImportEffect, OnLineImportEffectKind
} from '../viewmodel/OnLineImportViewModel';
import { AssociationDetectViewModel } from '../viewmodel/AssociationDetectViewModel';
import { AssociationRuleType } from '../viewmodel/BaseAssociationViewModel';
import { ImportTextSource } from '../data/model/ImportTextSource';
import { ImportRssSourceViewModel } from '../viewmodel/ImportRssSourceViewModel';
import { ImportReplaceRuleViewModel } from '../viewmodel/ImportReplaceRuleViewModel';
import { ImportThemeViewModel } from '../viewmodel/ImportThemeViewModel';
import { ImportDictRuleViewModel } from '../viewmodel/ImportDictRuleViewModel';
import { ImportTxtTocRuleViewModel } from '../viewmodel/ImportTxtTocRuleViewModel';
import { ImportHttpTtsViewModel } from '../viewmodel/ImportHttpTtsViewModel';

/** 上游 `when (uri.path)` 的分支名；`auto` 表示 `determineType`。 */
export interface OnlineImportRequest {
  /** URI 的 path，大小写原样（上游 when 区分大小写）。 */
  path: string;
  /** URI 的 host，仅 `/importonline` 分支用到。 */
  host: string;
  /** 上游 `uri.getQueryParameter("src")`。 */
  url: string;
}

/** 六类导入容器共用的绑定口（ReplaceRule 的入口名不同，单独包一层）。 */
type BoundImportModel = ImportRssSourceViewModel | ImportReplaceRuleViewModel
  | ImportThemeViewModel | ImportDictRuleViewModel | ImportTxtTocRuleViewModel | ImportHttpTtsViewModel;

@Component
export struct OnlineImportHost {
  /** 由 Index 按 scheme 解析后传入；组件按 request 挂载一次、消费一次。 */
  @Prop request: OnlineImportRequest = { path: '', host: '', url: '' };
  /** 上游 `finishOnDismiss=true` 的本地等价：关掉整个导入层。 */
  onClose: () => void = () => {};
  /**
   * 识别为书源文件时的出口。上游 `openComposeBookSourceImport(uri)` 把缓存 URI 交给书源
   * 管理页；本地书源管理页的入口吃原始 URL（`initialImportUrl`），所以这里传 `src`，
   * 由宿主页开管理页并显示保留项对话框（与 WebView 的 bookSource 分流同口径）。
   */
  onImportBookSource: (url: string) => void = (_url: string) => {};

  @State private importTitle: string = '';
  @State private importState: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  @State private panelVisible: boolean = false;
  @State private finalVisible: boolean = false;
  @State private finalTitle: string = '';
  @State private finalMessage: string = '';

  private importKind: string = '';
  private rssModel: ImportRssSourceViewModel | undefined = undefined;
  private replaceModel: ImportReplaceRuleViewModel | undefined = undefined;
  private themeModel: ImportThemeViewModel | undefined = undefined;
  private dictModel: ImportDictRuleViewModel | undefined = undefined;
  private txtTocModel: ImportTxtTocRuleViewModel | undefined = undefined;
  private httpTtsModel: ImportHttpTtsViewModel | undefined = undefined;
  private onlineModel: OnLineImportViewModel | undefined = undefined;
  private detectModel: AssociationDetectViewModel | undefined = undefined;

  aboutToAppear(): void {
    // bindSheet 只在绑定值 false→true 时弹出。组件首帧就带 request 挂载，若同步派发会让
    // panelVisible 首帧即为 true 而不弹（SourceLoginSheet 注释记录过同一坑），延后一帧。
    setTimeout(() => { this.dispatchRequest(); }, 0);
  }

  aboutToDisappear(): void {
    this.rssModel?.dispose();
    this.replaceModel?.dispose();
    this.themeModel?.dispose();
    this.dictModel?.dispose();
    this.txtTocModel?.dispose();
    this.httpTtsModel?.dispose();
    this.onlineModel?.dispose();
  }

  private context(): Context | undefined {
    return this.getUIContext().getHostContext();
  }

  private toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (_) {
      // 宿主已销毁时 toast 失败是正常收尾，不影响导入本身。
    }
  }

  /**
   * 上游 `OnLineImportActivity.onCreate` 的 `when (it.path)` + `finallyDialog(error, …)`：
   * src 为空直接 finish；其余按 path 分派。大小写与上游一致（path 原样比较）。
   */
  private dispatchRequest(): void {
    const url = this.request.url.trim();
    if (url.length === 0) {
      this.onClose();
      return;
    }
    const context = this.context();
    if (context === undefined) {
      this.showFinal(Strings.get('error'), '无法访问应用上下文');
      return;
    }
    const path = this.request.path;
    const host = this.request.host.toLowerCase();
    if (path === '/bookSource') {
      this.onImportBookSource(url);
      this.onClose();
      return;
    }
    if (path === '/addToBookshelf') {
      // 该分支由 Index 直接复用 AddBookUseCase；组件这里只做防御性收尾。
      this.onClose();
      return;
    }
    if (path === '/rssSource') {
      this.startImport(context, 'rss', Strings.get('import_rss_source'), url);
    } else if (path === '/replaceRule') {
      this.startImport(context, 'replace', Strings.get('import_replace_rule'), url);
    } else if (path === '/textTocRule') {
      this.startImport(context, 'txtToc', Strings.get('import_txt_toc_rule'), url);
    } else if (path === '/httpTTS') {
      this.startImport(context, 'httpTts', Strings.get('import_tts'), url);
    } else if (path === '/dictRule') {
      this.startImport(context, 'dict', Strings.get('import_dict_rule'), url);
    } else if (path === '/theme') {
      this.startImport(context, 'theme', Strings.get('import_theme'), url);
    } else if (path === '/readConfig') {
      this.startReadConfig(url);
    } else if (path === '/importonline') {
      // 上游 `:85-96`：按 host 快速分流三种，其余 determineType。
      if (host === 'booksource') {
        this.onImportBookSource(url);
        this.onClose();
      } else if (host === 'rsssource') {
        this.startImport(context, 'rss', Strings.get('import_rss_source'), url);
      } else if (host === 'replace') {
        this.startImport(context, 'replace', Strings.get('import_replace_rule'), url);
      } else {
        this.startAutoImport(context, url);
      }
    } else {
      this.startAutoImport(context, url);
    }
  }

  /** 上游 `/readConfig`：`getBytes(url) { importReadConfig(bytes, finallyDialog) }`。 */
  private async startReadConfig(url: string): Promise<void> {
    const model = this.ensureOnlineModel();
    try {
      const bytes = await model.getBytes(url);
      await model.importReadConfig(bytes);
    } catch (error) {
      this.showFinal(Strings.get('error'), error instanceof Error ? error.message : String(error));
    }
  }

  /** 上游 `determineType(url, finallyDialog)`。 */
  private async startAutoImport(context: Context, url: string): Promise<void> {
    await this.ensureOnlineModel().determineType(context, url);
  }

  private ensureOnlineModel(): OnLineImportViewModel {
    if (this.onlineModel === undefined) {
      const model = new OnLineImportViewModel(appContainer().readStyleGateway);
      model.bindEffectSink((effect: OnLineImportEffect): void => this.onOnlineEffect(effect));
      this.onlineModel = model;
    }
    return this.onlineModel;
  }

  private onOnlineEffect(effect: OnLineImportEffect): void {
    if (effect.kind === OnLineImportEffectKind.Failed) {
      this.showFinal(Strings.get('error'), effect.message);
      return;
    }
    if (effect.kind === OnLineImportEffectKind.ReadConfigImported) {
      // 上游 `importReadConfig`：toast(success) + alert(import_read_config_success)。
      this.toast(Strings.get('success'));
      // 本地 string.json 尚无 import_read_config_success（VM 内已有同文案常量），传 fallback 兜底。
      this.showFinal(Strings.get('success'), Strings.get('import_read_config_success', '导入排版成功'));
      return;
    }
    this.dispatchDetectedJson(effect.message);
  }

  /** 上游 `BaseAssociationViewModel.importJson(uri)` 的七类分派。 */
  private dispatchDetectedJson(uri: string): void {
    if (this.detectModel === undefined) {
      this.detectModel = new AssociationDetectViewModel();
    }
    let text = '';
    try {
      text = ImportTextSource.readUriText(uri);
    } catch (error) {
      this.showFinal(Strings.get('error'), error instanceof Error ? error.message : String(error));
      return;
    }
    const result = this.detectModel.detect(text);
    if (result.type === AssociationRuleType.NONE) {
      this.showFinal(Strings.get('error'), Strings.get('wrong_format'));
      return;
    }
    const context = this.context();
    if (context === undefined) {
      return;
    }
    if (result.type === AssociationRuleType.BOOK_SOURCE) {
      // 上游 `openComposeBookSourceImport(cacheUri)` 读缓存文本进书源管理页。本地书源管理页
      // 的入口吃原始 URL（`initialImportUrl`）并自带保留项对话框，所以传 src 让它按同一链路
      // 拉取；相比上游多一次网络请求，但不绕过保留项确认，用户可见流程一致。
      this.onImportBookSource(this.request.url);
      this.onClose();
      return;
    }
    if (result.type === AssociationRuleType.RSS_SOURCE) {
      this.startImport(context, 'rss', Strings.get('import_rss_source'), uri);
    } else if (result.type === AssociationRuleType.REPLACE_RULE) {
      this.startImport(context, 'replace', Strings.get('import_replace_rule'), uri);
    } else if (result.type === AssociationRuleType.THEME) {
      this.startImport(context, 'theme', Strings.get('import_theme'), uri);
    } else if (result.type === AssociationRuleType.DICT_RULE) {
      this.startImport(context, 'dict', Strings.get('import_dict_rule'), uri);
    } else if (result.type === AssociationRuleType.TXT_RULE) {
      this.startImport(context, 'txtToc', Strings.get('import_txt_toc_rule'), uri);
    } else if (result.type === AssociationRuleType.HTTP_TTS) {
      this.startImport(context, 'httpTts', Strings.get('import_tts'), uri);
    } else {
      this.showFinal(Strings.get('error'), Strings.get('wrong_format'));
    }
  }

  /** 上游 `showDialogFragment(ImportXxxDialog(source, true))`。 */
  private startImport(context: Context, kind: string, title: string, source: string): void {
    this.importKind = kind;
    this.importTitle = title;
    this.panelVisible = true;
    let model: BoundImportModel | undefined = undefined;
    if (kind === 'rss') {
      if (this.rssModel === undefined) {
        const created = new ImportRssSourceViewModel(appContainer().rssSource);
        this.bindImportModel(created);
        this.rssModel = created;
      }
      model = this.rssModel;
    } else if (kind === 'replace') {
      if (this.replaceModel === undefined) {
        const created = new ImportReplaceRuleViewModel(appContainer().replaceRule);
        this.bindImportModel(created);
        this.replaceModel = created;
      }
      model = this.replaceModel;
    } else if (kind === 'theme') {
      if (this.themeModel === undefined) {
        const created = new ImportThemeViewModel();
        this.bindImportModel(created);
        this.themeModel = created;
      }
      model = this.themeModel;
    } else if (kind === 'dict') {
      if (this.dictModel === undefined) {
        const created = new ImportDictRuleViewModel(appContainer().dictRule);
        this.bindImportModel(created);
        this.dictModel = created;
      }
      model = this.dictModel;
    } else if (kind === 'txtToc') {
      if (this.txtTocModel === undefined) {
        const created = new ImportTxtTocRuleViewModel(appContainer().txtTocRule);
        this.bindImportModel(created);
        this.txtTocModel = created;
      }
      model = this.txtTocModel;
    } else if (kind === 'httpTts') {
      if (this.httpTtsModel === undefined) {
        const created = new ImportHttpTtsViewModel(appContainer().httpTts);
        this.bindImportModel(created);
        this.httpTtsModel = created;
      }
      model = this.httpTtsModel;
    }
    if (model === undefined) {
      return;
    }
    if (model instanceof ImportReplaceRuleViewModel) {
      void model.import(context, source);
    } else {
      void (model as ImportRssSourceViewModel | ImportThemeViewModel | ImportDictRuleViewModel
        | ImportTxtTocRuleViewModel | ImportHttpTtsViewModel).importSource(context, source);
    }
  }

  private bindImportModel(model: BoundImportModel): void {
    model.bindStateSink((state: ImportRulesUiStateModel): void => {
      this.importState = state.clone();
    });
    model.bindEffectSink((effect: ImportRulesEffect): void => this.onImportEffect(effect));
  }

  private onImportEffect(effect: ImportRulesEffect): void {
    if (effect.kind === ImportRulesEffectKind.Failed) {
      this.showFinal(Strings.get('error'), effect.message);
      return;
    }
    // 上游 importSelect 的 onFinally 只 dismiss dialog；finishOnDismiss=true 再 finish Activity。
    this.panelVisible = false;
    this.onClose();
  }

  private onPanelIntent(intent: ImportRulesIntent): void {
    let model: BoundImportModel | undefined = undefined;
    if (this.importKind === 'rss') {
      model = this.rssModel;
    } else if (this.importKind === 'replace') {
      model = this.replaceModel;
    } else if (this.importKind === 'theme') {
      model = this.themeModel;
    } else if (this.importKind === 'dict') {
      model = this.dictModel;
    } else if (this.importKind === 'txtToc') {
      model = this.txtTocModel;
    } else if (this.importKind === 'httpTts') {
      model = this.httpTtsModel;
    }
    if (model !== undefined) {
      model.onIntent(intent);
    }
    if (intent.kind === ImportRulesIntentKind.Cancel) {
      this.panelVisible = false;
      this.onClose();
    }
  }

  /** 上游 `finallyDialog(title, msg)`：只有一个「确定」，确定后 finish。 */
  private showFinal(title: string, message: string): void {
    this.panelVisible = false;
    this.finalTitle = title;
    this.finalMessage = message;
    this.finalVisible = true;
  }

  @Builder
  private finalDialogContent() {
    AppAlertDialog({
      title: this.finalTitle,
      text: this.finalMessage,
      showDismiss: false,
      onConfirm: () => {
        this.finalVisible = false;
        this.onClose();
      }
    })
  }

  build() {
    Stack() {
      // 六类导入的勾选面板，与 RuleSub/ReadAloud 两页同型（SheetSize.LARGE≈上游 0.8 屏高）。
      Column() {
      }.width(1).height(1)
      .bindSheet(this.panelVisible, this.importPanel(), {
        height: SheetSize.LARGE,
        dragBar: true,
        showClose: false,
        onDisappear: () => {
          if (this.panelVisible) {
            this.panelVisible = false;
            this.onClose();
          }
        }
      })
      // 错误 / 排版成功提示：上游 alert + okButton + onDismiss finish。
      Column() {
      }.width(1).height(1)
      .bindContentCover(this.finalVisible, this.finalDialogContent(), {
        modalTransition: ModalTransition.DEFAULT
      })
    }
    .width('100%').height('100%')
    .hitTestBehavior(HitTestMode.Transparent)
  }

  @Builder
  private importPanel() {
    ImportRulesPanel({
      title: this.importTitle,
      state: this.importState,
      onIntent: (intent: ImportRulesIntent): void => { this.onPanelIntent(intent); }
    })
  }
}
