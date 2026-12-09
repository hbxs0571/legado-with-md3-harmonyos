import { common } from '@kit.AbilityKit';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { Book } from '../model/Book';
import { BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import {
  FileManageEffect, FileManageUiState, ManagedFileEntry,
  emptyFileManageUiState,
  fileManageIntentUpFiles, fileManageIntentDelete, fileManageIntentEnterDir,
  fileManageIntentBackToParent, fileManageIntentBackToRoot
} from '../domain/contract/FileManageContract';
import { FileManageViewModel } from '../viewmodel/FileManageViewModel';
import { WantLauncher } from '../lib/WantLauncher';
import { Strings } from '../lib/Strings';

interface FileBreadcrumb {
  title: string;
  path: string;
}

/**
 * 文件管理页。目录读写全部收敛到 `FileManageViewModel`（对齐上游 `FileManageActivity.kt`
 * + `FileManageViewModel.kt`），页面只保留搜索框这类纯 UI 状态。
 *
 * 上游交互逐条对应：
 * - `:60` 返回键：`if (lastDir != rootDoc) gotoLastDir() else finish()` → `openParent()`。
 * - `:96` 搜索：`onQueryTextChange { updateFiles() }`，命中条件是 `name == ".." || name.contains(query)`。
 * - `:105` 观察 `filesLiveData` 时**清空搜索框** → `onStateChanged` 里重置 `searchQuery`。
 * - `:129` PathAdapter 的 root 头 → `fileManageIntentBackToRoot()`。
 * - `:141` PathAdapter 点某级 → `subDocs.subList(0, position)` + `upFiles(last)`。
 * - `:186` 文件行点击：`item == lastDir` → `gotoLastDir()`；目录 → `subDocs.add` + `upFiles`；
 *   文件 → `openFileUri`。
 * - `:207` 长按 → PopupMenu（只有 `menu_del`）→ `delFile(file)`；长按 `lastDir` 不出菜单。
 *
 * 本地差异（都留了证据）：
 *   ① 上游用 `FileProvider` + 系统 ACTION_VIEW 打开文件；鸿蒙侧对应
 *      `ohos.want.action.viewData`，走 `lib/WantLauncher.openFile`。
 *   ② 本地书架里已导入的书按 `contentPath` / 文件名直开阅读页（上游没有这一步），
 *      没命中时**仍然回落到系统打开**，不吞掉上游行为。
 */
@Component
export struct FileManagerPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  /** 状态栏高度（vp）：顶栏要让开它，与 `ReaderSearchPage.ets` 同一套做法。 */
  @StorageProp('appTopInset') appTopInset: number = 0;
  @Prop rootPath: string = '';
  @Prop books: Book[] = [];
  onBack: () => void = () => {};
  onOpenBook: (book: Book) => void = (_book: Book) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 容器回灌的目录状态（`files` / `pathStack` / `loading`）。 */
  @State manageState: FileManageUiState = emptyFileManageUiState();
  @State showSearch: boolean = false;
  @State searchQuery: string = '';
  private model: FileManageViewModel | undefined = undefined;

  aboutToAppear(): void {
    if (this.rootPath.length === 0) {
      this.onUnavailableAction('应用文件目录暂不可用');
      return;
    }
    const model = new FileManageViewModel();
    model.bindStateSink((state: FileManageUiState): void => {
      // 上游 `observeLiveBus` 收到新列表时 `searchView.setQuery("", false)`：换目录就清搜索词。
      this.searchQuery = '';
      this.manageState = state;
    });
    model.bindEffectSink((effect: FileManageEffect): void => {
      if (effect.kind === 'Message') {
        this.onUnavailableAction(effect.message);
      }
    });
    this.model = model;
    model.initialize(this.rootPath);
  }

  aboutToDisappear(): void {
    const model = this.model;
    this.model = undefined;
    if (model !== undefined) {
      model.dispose();
    }
  }

  /** 上游 `lastDir get() = subDocs.lastOrNull() ?: rootDoc`。 */
  private lastDir(): string {
    const stack = this.manageState.pathStack;
    return stack.length > 0 ? stack[stack.length - 1] : this.rootPath;
  }

  private sendIntent(kind: 'enter' | 'parent' | 'root' | 'delete' | 'upFiles', entry?: ManagedFileEntry): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    if (kind === 'enter' && entry !== undefined) {
      model.onIntent(fileManageIntentEnterDir(entry.path));
    } else if (kind === 'parent') {
      model.onIntent(fileManageIntentBackToParent());
    } else if (kind === 'root') {
      model.onIntent(fileManageIntentBackToRoot());
    } else if (kind === 'delete' && entry !== undefined) {
      model.onIntent(fileManageIntentDelete(entry));
    } else {
      model.onIntent(fileManageIntentUpFiles(undefined));
    }
  }

  /**
   * 上游 `updateFiles()`：搜索词非空时只保留 `name == ".." || name.contains(query)`。
   * 上游 root 目录不做额外过滤（`rootDoc.listFiles()` 全列），本地照此不再只留 `cache`/`files`。
   */
  private getVisibleEntries(): ManagedFileEntry[] {
    const query = this.searchQuery.trim();
    const all = this.manageState.files;
    if (query.length === 0) {
      return all;
    }
    const matched: ManagedFileEntry[] = [];
    for (let index = 0; index < all.length; index++) {
      const entry = all[index];
      if (entry.name === '..' || entry.name.includes(query)) {
        matched.push(entry);
      }
    }
    return matched;
  }

  /** 上游 `PathAdapter` 的 root 头 + `subDocs` 逐级。 */
  private getBreadcrumbs(): FileBreadcrumb[] {
    const breadcrumbs: FileBreadcrumb[] = [{ title: 'root', path: this.rootPath }];
    const stack = this.manageState.pathStack;
    for (let index = 0; index < stack.length; index++) {
      const path = stack[index];
      const part = path.substring(path.lastIndexOf('/') + 1);
      breadcrumbs.push({ title: part, path: path });
    }
    return breadcrumbs;
  }

  /** 上游 `:141`：点第 `index` 级面包屑 → `subDocs.subList(0, index)` + `upFiles(last)`。 */
  private openCrumb(index: number): void {
    if (index <= 0) {
      this.sendIntent('root');
      return;
    }
    const model = this.model;
    if (model === undefined) {
      return;
    }
    // 逐级回退到目标层：容器只暴露「上一级」，所以连退 `stack.length - index` 次。
    const steps = this.manageState.pathStack.length - index;
    for (let step = 0; step < steps; step++) {
      model.onIntent(fileManageIntentBackToParent());
    }
  }

  /** 上游 `:60`：`lastDir != rootDoc` 退一级，否则关页面。 */
  private openParent(): void {
    if (this.manageState.pathStack.length === 0) {
      this.onBack();
      return;
    }
    this.sendIntent('parent');
  }

  private findImportedBook(entry: ManagedFileEntry): Book | undefined {
    const fileName = entry.name.toLocaleLowerCase();
    const fileId = fileName.endsWith('.txt') ? entry.name.substring(0, entry.name.length - 4) : '';
    return this.books.find((book: Book) => book.contentPath === entry.path || (fileId.length > 0 && book.id === fileId));
  }

  private getDisplayName(entry: ManagedFileEntry): string {
    return this.findImportedBook(entry)?.title ?? entry.name;
  }

  /** 上游 `:186` 文件行点击。 */
  private selectEntry(entry: ManagedFileEntry): void {
    if (entry.isDirectory) {
      this.sendIntent('enter', entry);
      return;
    }
    const matchingBook = this.findImportedBook(entry);
    if (matchingBook !== undefined) {
      this.onOpenBook(matchingBook);
      return;
    }
    // 上游 `openFileUri(FileProvider.getUriForFile(...))`：鸿蒙对应 viewData。
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    WantLauncher.openFile(context, entry.path).then((opened: boolean): void => {
      if (!opened) {
        this.onUnavailableAction('没有可打开该文件的应用');
      }
    });
  }

  /** 上游 `showFileMenu` 的 `menu_del`。 */
  @Builder
  fileMenu(entry: ManagedFileEntry) {
    Menu() {
      MenuItem({ content: '删除' })
        .onChange(() => this.sendIntent('delete', entry))
    }
  }

  private formatSize(size: number): string {
    if (size >= 1024 * 1024) { return `${(size / (1024 * 1024)).toFixed(1)} MB`; }
    if (size >= 1024) { return `${(size / 1024).toFixed(1)} KB`; }
    return `${size} B`;
  }

  build() {
    Column() {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
        }.width(40).height(40).onClick(() => this.openParent())
        Text('筛选 • 文件管理').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1).margin({ left: 8 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          AppGlyph({ name: 'search', glyphSize: 20, tint: this.themeColorTextSecondary })
        }.width(40).height(40).onClick(() => {
          this.showSearch = !this.showSearch;
          if (!this.showSearch) { this.searchQuery = ''; }
        })
      }.width('100%').height(48 + this.appTopInset).padding({ left: 11, right: 12, top: this.appTopInset })

      if (this.showSearch) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: '筛选 • 文件管理', text: this.searchQuery })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_file_manager_search')
            .onAppear(() => focusControl.requestFocus('my_file_manager_search'))
            .onChange((value: string) => this.searchQuery = value)
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 4, bottom: 4 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(24)
      }

      Scroll() {
        Column() {
          Scroll() {
            Row() {
              ForEach(this.getBreadcrumbs(), (crumb: FileBreadcrumb, index: number) => {
                Row() {
                  Text(crumb.title).fontSize(LABEL_MEDIUM).fontColor(index === this.getBreadcrumbs().length - 1 ? this.themeColorTextPrimary : this.themeColorAccent)
                    .onClick(() => this.openCrumb(index))
                  Image($r('app.media.file_picker_arrow')).width(16).height(16)
                    .margin({ left: 5, right: 5 })
                }
              })
            }.height(24).padding({ left: 10, right: 10 })
          }.edgeEffect(EdgeEffect.None).height(24).scrollBar(BarState.Off)

          if (this.manageState.loading) {
            FileManagerEmpty({ icon: 'folder', title: '正在读取目录', detail: '' }).layoutWeight(1)
          } else if (this.getVisibleEntries().length === 0) {
            Text(this.searchQuery.length > 0 ? '没有匹配的文件' : Strings.get('empty'))
              .fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary).textAlign(TextAlign.Center).width('100%')
              .layoutWeight(1).alignSelf(ItemAlign.Center).padding(16)
          } else {
            Column() {
              ForEach(this.getVisibleEntries(), (entry: ManagedFileEntry) => {
                if (entry.path === this.lastDir() && this.manageState.pathStack.length > 0) {
                  // 容器在非根目录时头插了父目录自身，界面把它画成「上一级目录」（上游 `convert` 的
                  // `item == lastDir` 分支），且长按不出菜单（上游 `:208` 直接 return true）。
                  ManagedFileRow({ name: '..', detail: '上一级目录', icon: 'updir', onSelect: () => this.openParent() })
                } else {
                  ManagedFileRow({
                    name: this.getDisplayName(entry),
                    detail: entry.isDirectory ? '文件夹' : this.formatSize(entry.size),
                    icon: this.getIcon(entry),
                    onSelect: () => this.selectEntry(entry)
                  })
                    .bindContextMenu(this.fileMenu(entry), ResponseType.LongPress)
                }
              }, (entry: ManagedFileEntry) => entry.path)
            }.width('100%').padding({ left: 16, right: 16, bottom: 20 })
          }
        }.width('100%').height('100%')
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }

  private getIcon(entry: ManagedFileEntry): 'folder' | 'file' {
    return entry.isDirectory ? 'folder' : 'file';
  }
}

@Component
struct FileManagerEmpty {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @Prop icon: AppGlyphName = 'folder';
  @Prop title: string = '';
  @Prop detail: string = '';
  build() {
    Column() {
      AppGlyph({ name: this.icon, glyphSize: 34, tint: this.themeColorAccent }).margin({ bottom: 14 })
      Text(this.title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary)
      Text(this.detail).fontSize(BODY_SMALL).fontColor('#858792').textAlign(TextAlign.Center)
        .margin({ left: 34, right: 34, top: 8 })
    }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
  }
}
@Component
struct ManagedFileRow {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @Prop name: string = '';
  @Prop detail: string = '';
  @Prop icon: 'folder' | 'file' | 'updir' = 'folder';
  onSelect: () => void = () => {};
  build() {
    Row() {
      if (this.icon === 'folder') {
        Image($r('app.media.file_picker_folder')).width(24).height(24)
      } else if (this.icon === 'updir') {
        Image($r('app.media.file_picker_updir')).width(24).height(24)
      } else {
        Image($r('app.media.file_picker_file')).width(24).height(24)
      }
      Text(this.name).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary).maxLines(1).layoutWeight(1).margin({ left: 8 })
    }.width('100%').height(42).padding({ left: 8, right: 8 })
      .border({ width: { bottom: 1 }, color: '#26272D' })
      .onClick(() => this.onSelect())
  }
}
