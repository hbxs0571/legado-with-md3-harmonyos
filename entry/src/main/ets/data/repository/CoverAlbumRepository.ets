import { fileIo, picker } from '@kit.CoreFileKit';
import { Context } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { KotlinRandom } from '../model/KotlinRandom';

/**
 * 内置默认封面的占位标识，对齐上游 `CoilBookCover.kt:66 DefaultCoverPath = "use_default_cover"`。
 *
 * 相册里一张图都没有时，上游 `BookCover.kt:70-72` 返回打包在 APK 里的
 * `R.drawable.image_cover_default`；本地对应 `resources/base/media/image_cover_default.png`
 * （与上游同一张图，600×900，sha256 00b7cf58…cbe749）。这里只传标识、不传路径：
 * 渲染端按标识换成 `$r('app.media.image_cover_default')`，因为 resource 不是文件系统路径。
 */
export const BUILTIN_DEFAULT_COVER: string = 'use_default_cover';

/**
 * 默认封面相册的数据层。
 *
 * 上游主体见 legado-with-MD3 的 data/repository/CoverAlbumRepository.kt（508 行）：
 * 根目录 `<externalFilesDir>/cover_albums`（:49-53），索引文件 `albums.json`（:45），
 * formatVersion = 2（:42），图片落在 `<albumId>/<sha256>.<ext>`（:303-342）。
 * 本地没有 getExternalFilesDir，统一用 `context.filesDir/cover_albums`，
 * 这个目录在应用私有目录里，不在备份的 stagingDirectory 下——按 ZIP-COVER 表头
 * 第 6 档「不进备份」，归档收集只收根层 .json/.xml 文件，目录天然进不了 ZIP，
 * 因此这里不写任何额外的备份排除代码。
 *
 * albums.json 里只存文件名（上游 :357-358），读回时再拼绝对路径并过滤掉
 * 已经不存在的图片（:457-466）。上游写入是「先写 albums.json.tmp 再
 * Files.move(ATOMIC_MOVE, REPLACE_EXISTING)」（:349-380）；本地没有 ATOMIC_MOVE，
 * 用「写 tmp → 删旧索引 → renameSync」近似，注释里保留这处差异。
 *
 * 选择键对齐上游 LocalPreferences.kt:61-63 的三个键，读取时按
 * `selected_cover_album_id ?: selected_light_cover_album_id ?: selected_dark_cover_album_id`
 * 的优先链（CoverAlbumRepository.kt:75-81）；新版本只写第一键（:286-292），
 * 另两键只作为旧数据读入。本地用独立 preferences 文件承载，杀进程重进仍保持。
 */
export interface CoverAlbumImageItem {
  /** 文件名，也是 removeImage 用的 id。 */
  id: string;
  /** 存进 albums.json 的名字，与 id 相同。 */
  fileName: string;
  /** 可直接交给 Image() 的 file:// 绝对路径。 */
  path: string;
}

/** UI 用的相册项，对齐上游 CoverAlbumContract.kt:8-13 的 CoverAlbumItemUi。 */
export interface CoverAlbumItem {
  id: string;
  name: string;
  lightImages: CoverAlbumImageItem[];
  darkImages: CoverAlbumImageItem[];
}

/** albums.json 里的单个相册，字段与上游 StoredCoverAlbum（:495-507）一致。 */
interface StoredCoverAlbum {
  id: string;
  name: string;
  lightImages: string[];
  darkImages: string[];
  /** v1 遗留的单列表字段，读回时并入 lightImages。 */
  images?: string[];
}

/** albums.json 的顶层结构，对齐上游 StoredCoverAlbumIndex（:487-493）。 */
interface StoredCoverAlbumIndex {
  formatVersion: number;
  albums: StoredCoverAlbum[];
}

export class CoverAlbumRepository {
  private readonly directoryName: string = 'cover_albums';
  private readonly indexFileName: string = 'albums.json';
  private readonly selectionPreferenceName: string = 'legado_cover_album_selection';
  private readonly formatVersion: number = 2;
  private cachedAlbums: CoverAlbumItem[] = [];
  private cachedSelection: string = '';
  private sequence: number = 0;

  /** 同步读缓存：设置页 aboutToAppear 用，避免异步未回来时空白。 */
  getAlbums(): CoverAlbumItem[] {
    return this.cachedAlbums;
  }

  getSelection(): string {
    return this.cachedSelection;
  }

  /** 选择 sheet / 管理页卡片的预览图：白天优先，白天没有才用夜间（上游 :75-76、:240-241）。 */
  previewPath(album: CoverAlbumItem): string {
    if (album.lightImages.length > 0) { return album.lightImages[0].path; }
    if (album.darkImages.length > 0) { return album.darkImages[0].path; }
    return '';
  }

  /**
   * 当前选中相册里按 seed 选中的那张默认封面路径。
   *
   * 对齐上游 `model/BookCover.kt:80-88 getRandomDefaultPath(seed, isNight)`：
   * 相册没有可用图时返回空串（上游返回 null），调用方据此走「书本图标 + 书名」占位；
   * 有图时用 `Random(seed.hashCode())` 选一张，seed 由调用方传书名/作者，
   * 保证同一本书每次落到同一张（`CoilBookCover.kt:144-150` 就是这么传的）。
   *
   * 注意：上游 CoilBookCover 走的是这条路径，它**不画**打包里的
   * `R.drawable.image_cover_default`——那张内置图只出现在 `BookCover.defaultDrawable`
   * 的消费方（web 服务 /cover、PhotoSheet、PhotoDialog 的 error 兜底）。
   * 本地同理：`BUILTIN_DEFAULT_COVER` 只给大图预览的加载失败兜底用，不在这里返回。
   */
  defaultCoverPath(isNight: boolean, seed: string = ''): string {
    const paths = this.selectedImagePaths(isNight);
    if (paths.length === 0) { return ''; }
    return paths[KotlinRandom.forSeed(seed).nextIntUntil(paths.length)];
  }

  /**
   * 选中相册某一套图的全部路径，对齐上游 `selectedImagePaths(isDark)`（`:90-96`）。
   *
   * 上游只取一套（isDark 决定 light 还是 dark），为空就是空，不回落另一套——
   * 回落逻辑在上游是调用方按 `defaultCover`/`defaultCoverDark` 两个键各取一次实现的，
   * 本地沿用同一口径：不在这里混两套，混了会让夜间档拿到白天图。
   */
  selectedImagePaths(isNight: boolean): string[] {
    const selected = this.cachedSelection;
    if (selected.length === 0) { return []; }
    const album = this.cachedAlbums.find((item: CoverAlbumItem) => item.id === selected);
    if (album === undefined) { return []; }
    const preferred = isNight ? album.darkImages : album.lightImages;
    return preferred.map((item: CoverAlbumImageItem) => item.path);
  }

  private rootDir(context: Context): string {
    return `${context.filesDir}/${this.directoryName}`;
  }

  private ensureDir(path: string): void {
    try { fileIo.mkdirSync(path, true); }
    catch (error) {
      try { if (fileIo.lstatSync(path).isDirectory()) { return; } } catch (_) {}
      if (error instanceof Error) { throw error; }
      throw new Error('无法创建封面相册目录');
    }
  }

  /** 读原始 JSON 并补齐缺字段；文件不存在或损坏都返回空列表，不让设置页打不开。 */
  private readStored(context: Context): StoredCoverAlbum[] {
    const index = `${this.rootDir(context)}/${this.indexFileName}`;
    if (!fileIo.accessSync(index)) { return []; }
    try {
      const parsed = JSON.parse(fileIo.readTextSync(index)) as StoredCoverAlbumIndex;
      const raw: StoredCoverAlbum[] = Array.isArray(parsed.albums) ? parsed.albums : [];
      return raw.map((album: StoredCoverAlbum): StoredCoverAlbum => ({
        id: typeof album.id === 'string' ? album.id : '',
        name: typeof album.name === 'string' ? album.name : '',
        lightImages: Array.isArray(album.lightImages) ? album.lightImages : [],
        darkImages: Array.isArray(album.darkImages) ? album.darkImages : [],
        images: Array.isArray(album.images) ? album.images : undefined
      }));
    } catch (error) {
      console.error(`[CoverAlbumRepository] 读取 albums.json 失败: ${error}`);
      return [];
    }
  }

  /** 写索引：tmp + renameSync 近似上游的 ATOMIC_MOVE，崩溃窗口内可能丢索引但图片文件仍在。 */
  private persist(context: Context, albums: StoredCoverAlbum[]): void {
    const root = this.rootDir(context);
    this.ensureDir(root);
    const index = `${root}/${this.indexFileName}`;
    const tmp = `${root}/${this.indexFileName}.tmp`;
    const payload = JSON.stringify({
      formatVersion: this.formatVersion,
      albums: albums
    } as StoredCoverAlbumIndex);
    const file = fileIo.openSync(tmp,
      fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, payload);
    } finally {
      fileIo.closeSync(file);
    }
    if (fileIo.accessSync(index)) { fileIo.unlinkSync(index); }
    fileIo.renameSync(tmp, index);
  }

  /** 把存的文件名拼成带 path 的 UI 项，并过滤掉磁盘上已不存在的图片。 */
  private toItem(context: Context, album: StoredCoverAlbum): CoverAlbumItem {
    const dir = `${this.rootDir(context)}/${album.id}`;
    const legacy: string[] = Array.isArray(album.images) ? album.images : [];
    const lightNames: string[] = album.lightImages.concat(legacy);
    const toImages = (names: string[]): CoverAlbumImageItem[] => {
      const items: CoverAlbumImageItem[] = [];
      for (const name of names) {
        const absolute = `${dir}/${name}`;
        if (!fileIo.accessSync(absolute)) { continue; }
        if (items.some((item: CoverAlbumImageItem) => item.id === name)) { continue; }
        items.push({ id: name, fileName: name, path: `file://${absolute}` });
      }
      return items;
    };
    return {
      id: album.id,
      name: album.name,
      lightImages: toImages(lightNames),
      darkImages: toImages(album.darkImages)
    };
  }

  /** 从磁盘重建缓存；每个 CRUD 之后都调一次，保证 UI 拿到的是整份新数组。 */
  async load(context: Context): Promise<CoverAlbumItem[]> {
    const stored = this.readStored(context);
    const items: CoverAlbumItem[] = [];
    for (const album of stored) {
      items.push(this.toItem(context, album));
    }
    this.cachedAlbums = items;
    return items;
  }

  /** 三键优先链；本地 preferences 用空串表示「未选择」，对应上游 selectAlbum(null)。 */
  async loadSelection(context: Context): Promise<string> {
    let selected = '';
    try {
      const store = await preferences.getPreferences(
        context, this.selectionPreferenceName);
      const primary = await store.get('selected_cover_album_id', '');
      const light = await store.get('selected_light_cover_album_id', '');
      const dark = await store.get('selected_dark_cover_album_id', '');
      const p = typeof primary === 'string' ? primary : '';
      const l = typeof light === 'string' ? light : '';
      const d = typeof dark === 'string' ? dark : '';
      selected = p.length > 0 ? p : (l.length > 0 ? l : d);
    } catch (error) {
      console.error(`[CoverAlbumRepository] 读取相册选择失败: ${error}`);
    }
    this.cachedSelection = selected;
    return selected;
  }

  /** 只写第一键（上游 persistSelection :286-292）；空串等于上游的 null。 */
  async setSelection(context: Context, albumId: string): Promise<void> {
    const store = await preferences.getPreferences(
      context, this.selectionPreferenceName);
    await store.put('selected_cover_album_id', albumId);
    await store.flush();
    this.cachedSelection = albumId;
  }

  /** 新建相册（上游 createAlbum :98 用 UUID；本地无 UUID 能力，用时间戳+序号，F9）。 */
  async createAlbum(context: Context, name: string): Promise<string> {
    const albums = this.readStored(context);
    const id = `album-${Date.now()}-${this.sequence++}`;
    albums.push({ id: id, name: name, lightImages: [], darkImages: [] });
    this.persist(context, albums);
    this.ensureDir(`${this.rootDir(context)}/${id}`);
    await this.load(context);
    return id;
  }

  /** 改名（上游 renameAlbum :135）；与新建共用同一个名字输入框的保存动作。 */
  async renameAlbum(context: Context, albumId: string, name: string): Promise<void> {
    const albums = this.readStored(context);
    const album = albums.find((item: StoredCoverAlbum) => item.id === albumId);
    if (album === undefined) { return; }
    album.name = name;
    this.persist(context, albums);
    await this.load(context);
  }

  /** 删相册（上游 deleteAlbum :148）：删目录、删图片，若它是当前选中则清空选择。 */
  async deleteAlbum(context: Context, albumId: string): Promise<void> {
    const albums = this.readStored(context)
      .filter((item: StoredCoverAlbum) => item.id !== albumId);
    this.persist(context, albums);
    const dir = `${this.rootDir(context)}/${albumId}`;
    if (fileIo.accessSync(dir)) {
      for (const name of fileIo.listFileSync(dir)) {
        const path = `${dir}/${name}`;
        if (fileIo.accessSync(path)) { fileIo.unlinkSync(path); }
      }
      fileIo.rmdirSync(dir);
    }
    if (this.cachedSelection === albumId) {
      await this.setSelection(context, '');
    }
    await this.load(context);
  }

  /** 图片扩展名：取 URI 最后一段，非法字符回落 img（上游 :303-342 的正则口径）。 */
  private extensionOf(uri: string): string {
    const clean = uri.split('?')[0];
    const dot = clean.lastIndexOf('.');
    if (dot < 0) { return 'img'; }
    const ext = clean.substring(dot + 1).toLowerCase();
    return /^[a-z0-9]{1,8}$/.test(ext) ? ext : 'img';
  }

  /** 内容哈希作文件名：与上游 SHA-256 hex（:303-342）一致，同图加两次只留一份。 */
  private hashFile(path: string): string {
    const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    try {
      const size = fileIo.statSync(path).size;
      const buffer = new ArrayBuffer(size);
      if (size > 0) { fileIo.readSync(file.fd, buffer); }
      const md = cryptoFramework.createMd('SHA256');
      md.updateSync({ data: new Uint8Array(buffer) });
      const digest = md.digestSync();
      let hex = '';
      for (let index = 0; index < digest.data.length; index++) {
        hex += (digest.data[index] as number).toString(16).padStart(2, '0');
      }
      return hex;
    } catch (error) {
      // 该设备不支持 SHA256 时退回唯一串，避免整个添加流程崩掉；此时幂等性不成立，但文件名仍唯一。
      console.error(`[CoverAlbumRepository] 计算图片摘要失败: ${error}`);
      return `file-${Date.now()}-${this.sequence++}`;
    } finally {
      fileIo.closeSync(file);
    }
  }

  /**
   * 把一批来源 URI 复制进 `<albumId>/`，按内容哈希命名去重，返回落定的文件名。
   *
   * 上游 `copyImages(albumId, images)`（CoverAlbumRepository.kt:303-342）就是这段：
   * 逐张复制 → 算摘要 → 同名已存在就丢弃临时文件。抽出来是因为两条入口都要用：
   * `addImages`（picker 多选，UI 直接调）与 `importImages`（网关传入的来源列表）。
   */
  private copyImages(context: Context, albumId: string, uris: string[]): string[] {
    if (uris.length === 0) { return []; }
    const dir = `${this.rootDir(context)}/${albumId}`;
    this.ensureDir(dir);
    const names: string[] = [];
    for (const uri of uris) {
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        const ext = this.extensionOf(uri);
        const tmp = `${dir}/.${Date.now()}-${this.sequence++}.tmp`;
        fileIo.copyFileSync(source.fd, tmp);
        const fileName = `${this.hashFile(tmp)}.${ext}`;
        const target = `${dir}/${fileName}`;
        if (fileIo.accessSync(target)) {
          fileIo.unlinkSync(tmp);
        } else {
          fileIo.renameSync(tmp, target);
        }
        if (!names.includes(fileName)) { names.push(fileName); }
      } finally {
        fileIo.closeSync(source);
      }
    }
    return names;
  }

  /**
   * 添加图片（上游 addImages :160）：picker 多选 → 复制进 `<albumId>/` → 内容哈希命名
   * → 追加到当前页签那一套（isDark 决定）。返回实际新增的文件数。
   */
  async addImages(context: Context, albumId: string, isDark: boolean): Promise<number> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp', '图片|.bmp'];
    options.maxSelectNumber = 9;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    if (uris.length === 0) { return 0; }
    const names = this.copyImages(context, albumId, uris);
    return await this.appendImageNames(context, albumId, isDark, names);
  }

  /**
   * 按给定来源 URI 导入图片，等价上游 `addImages(albumId, isDark, images)`。
   *
   * 与 `addImages` 的区别只是来源不由本方法弹 picker 决定——网关/主题包导入时来源已知。
   * 复制、去重、落索引的行为完全一致（共用 `copyImages`）。
   */
  async importImages(
    context: Context, albumId: string, isDark: boolean, uris: string[]
  ): Promise<number> {
    if (uris.length === 0) { return 0; }
    const names = this.copyImages(context, albumId, uris);
    return await this.appendImageNames(context, albumId, isDark, names);
  }

  /** 把已复制的文件名追加进索引（两套图各自去重），返回实际新增数。 */
  private async appendImageNames(
    context: Context, albumId: string, isDark: boolean, names: string[]
  ): Promise<number> {
    const albums = this.readStored(context);
    const album = albums.find((item: StoredCoverAlbum) => item.id === albumId);
    if (album === undefined) { return 0; }
    const target = isDark ? album.darkImages : album.lightImages;
    let added = 0;
    for (const name of names) {
      if (!target.includes(name)) { target.push(name); added++; }
    }
    this.persist(context, albums);
    await this.load(context);
    return added;
  }

  /**
   * 一次性建相册并导入两套图，等价上游 `importAlbum(name, lightImages, darkImages)`（:111-134）。
   *
   * 上游失败时会 `File(rootDir, albumId).deleteRecursively()` 清掉半成品目录；本地同样处理，
   * 否则会留下一个索引里没有、磁盘上占空间的孤儿目录。
   */
  async importAlbum(
    context: Context, name: string, lightUris: string[], darkUris: string[]
  ): Promise<string> {
    const id = `album-${Date.now()}-${this.sequence++}`;
    const lightNames = this.copyImages(context, id, lightUris);
    const darkNames = this.copyImages(context, id, darkUris);
    const albums = this.readStored(context);
    albums.push({ id: id, name: name, lightImages: lightNames, darkImages: darkNames });
    try {
      this.persist(context, albums);
    } catch (error) {
      const dir = `${this.rootDir(context)}/${id}`;
      try {
        if (fileIo.accessSync(dir)) {
          for (const entry of fileIo.listFileSync(dir)) {
            const path = `${dir}/${entry}`;
            if (fileIo.accessSync(path)) { fileIo.unlinkSync(path); }
          }
          fileIo.rmdirSync(dir);
        }
      } catch (_) {
        // 清理失败不掩盖原始错误：抛出去的仍是 persist 的那一条。
      }
      // ArkTS 只允许 throw Error 实例（arkts-limited-throw），所以重新包一层并保留原消息。
      throw new Error(error instanceof Error ? error.message : String(error));
    }
    this.ensureDir(`${this.rootDir(context)}/${id}`);
    await this.load(context);
    return id;
  }

  /** 删除单图（上游 removeImage :189）：不弹确认，直接删索引里的项与磁盘文件。 */
  async removeImage(
    context: Context, albumId: string, isDark: boolean, imageId: string
  ): Promise<void> {
    const albums = this.readStored(context);
    const album = albums.find((item: StoredCoverAlbum) => item.id === albumId);
    if (album === undefined) { return; }
    if (isDark) {
      album.darkImages = album.darkImages.filter((name: string) => name !== imageId);
    } else {
      album.lightImages = album.lightImages.filter((name: string) => name !== imageId);
    }
    this.persist(context, albums);
    const path = `${this.rootDir(context)}/${albumId}/${imageId}`;
    if (fileIo.accessSync(path)) { fileIo.unlinkSync(path); }
    await this.load(context);
  }
}
