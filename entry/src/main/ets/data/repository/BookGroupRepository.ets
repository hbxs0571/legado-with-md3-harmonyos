import { preferences } from '@kit.ArkData';
import { fileIo, picker } from '@kit.CoreFileKit';
import { BookGroup, BookGroupDraft } from '../../model/BookGroup';
import { BookGroupDao } from '../dao/BookGroupDao';
import { RdbCodec } from './RdbCodec';
import { RdbQuery } from './RdbQuery';

interface AndroidBookGroupRecord {
  groupId?: number;
  groupName?: string;
  cover?: string;
  order?: number;
  show?: boolean;
  enableRefresh?: boolean;
  bookSort?: number;
  isPrivate?: boolean;
}

/**
 * 持久化 Android 兼容书架分组，并在 HOS 页面间提供稳定映射。
 *
 * 存储：book_groups 表（对齐上游 BookGroup.kt）。
 * 同步 getter（getAll / getVisibleUserGroups / namesFromMask / maskFromNames）
 * 读内存缓存，缓存由 load() 从 DB 灌入；写操作落库后同步更新缓存。
 * preferences 只作为搬迁来源，搬迁完成后不再写入。
 */
export class BookGroupRepository {
  private readonly preferenceName: string = 'book_group_store';
  private readonly groupsKey: string = 'android_groups_v1';
  /**
   * 「本地未分组」内置分组的 groupId，对齐上游 `BookGroup.kt:35` 的 `IdLocalNone = -5L`。
   *
   * 上游在 `AppDatabase.kt:433` 里插这一行时给的 show 是 0（默认不显示），
   * 用户要在分组管理里手动打开它才出现在页签上。本地此前没有这一行，
   * 只要书架里有未分组的书就无条件显示页签，没有开关可用。
   */
  readonly LOCAL_NONE_GROUP_ID: number = -5;
  /** 「本地未分组」的显示名，与上游 R.string.local_no_group 的中文串一致。 */
  readonly LOCAL_NONE_GROUP_NAME: string = '本地未分组';
  private groups: BookGroup[] = [];
  private loaded: boolean = false;
  private saveQueue: Promise<void> = Promise.resolve();

  getAll(): BookGroup[] {
    return this.groups.map((group: BookGroup) => this.copyGroup(group));
  }

  getVisibleUserGroups(): BookGroup[] {
    return this.groups
      .filter((group: BookGroup) => group.groupId > 0 && group.show)
      .sort((left: BookGroup, right: BookGroup) => left.order - right.order)
      .map((group: BookGroup) => this.copyGroup(group));
  }

  /**
   * 从 DB 读全表进缓存。
   *
   * 读取路径：只读 DB。老 preferences 键 android_groups_v1 已由 RdbCleanup 清掉，
   * 不再作为兜底来源（回退只会读到空表）。
   * 失败态：DB 读失败时整表当空处理并记日志，不抛给界面。
   */
  async load(context: Context): Promise<BookGroup[]> {
    if (this.loaded) { return this.getAll(); }
    let loadedGroups: BookGroup[] = [];
    try {
      loadedGroups = await BookGroupDao.all(context);
    } catch (error) {
      console.error(`书籍分组读取失败：${error instanceof Error ? error.message : String(error)}`);
      loadedGroups = [];
    }
    this.groups = this.normalize(loadedGroups);
    this.loaded = true;
    return this.getAll();
  }

  /**
   * 强制重读全表，绕开 `load()` 的「已加载就返回」短路。
   *
   * 用在直接改 `book_groups` 表的事务之后：标签分组规则可能在同一事务里
   * 自动建了新分组（上游 `applyTagGroupRules` 的 getUnusedId + insert），
   * 缓存不刷新的话 `maskFromNames` 找不到新组，书的分组掩码就算不对。
   */
  async reload(context: Context): Promise<BookGroup[]> {
    this.loaded = false;
    return this.load(context);
  }

  /**
   * 把 preferences 老数据搬进 DB，由 RdbMigration 在事务里调用。
   *
   * 不开事务、不写标记：事务与标记都由 RdbMigration 统一管，
   * 这里只负责把行写进传进来的 store。
   */
  async migrateFromPreferences(context: Context): Promise<void> {
    const legacy = await this.loadLegacy(context);
    if (legacy.length === 0) { return; }
    const ordered = this.normalize(legacy)
      .map((group: BookGroup, index: number) =>
        group.groupId > 0 ? this.withOrder(group, index) : this.copyGroup(group));
    await BookGroupDao.deleteAll(context);
    await BookGroupDao.insert(context, ordered);
    this.groups = ordered;
    this.loaded = true;
  }

  /** 读 preferences 老键，再回退读 Android 备份目录。仅供搬迁使用。 */
  private async loadLegacy(context: Context): Promise<BookGroup[]> {
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      const saved = await store.get(this.groupsKey, '');
      if (typeof saved === 'string' && saved.length > 0) {
        return this.parseStoredGroups(saved);
      }
    } catch (_) {
      // preferences 不可用时继续走备份目录兜底。
    }
    return this.readPreservedAndroidGroups(context);
  }

  /** 导入 Android 分组定义；同 ID 的定义以本次恢复内容为准。 */
  async importAndroidFile(context: Context, path: string): Promise<BookGroup[]> {
    if (!fileIo.accessSync(path)) { return this.getAll(); }
    let imported: BookGroup[] = [];
    try {
      const parsed: AndroidBookGroupRecord[] = JSON.parse(fileIo.readTextSync(path));
      imported = parsed.filter((group: AndroidBookGroupRecord) =>
        typeof group.groupId === 'number' && Number.isSafeInteger(group.groupId) && typeof group.groupName === 'string')
        .map((group: AndroidBookGroupRecord, index: number) => this.fromAndroidRecord(group, index));
    } catch (_) {
      throw new Error('Android 分组文件格式不正确');
    }
    const merged = this.groups.filter((current: BookGroup) =>
      !imported.some((incoming: BookGroup) => incoming.groupId === current.groupId)).concat(imported);
    await this.persist(context, merged);
    return this.getAll();
  }

  async add(context: Context, name: string): Promise<BookGroup> {
    return this.addWithDraft(context, {
      groupName: name, enableRefresh: true, bookSort: -1, isPrivate: false
    });
  }

  /** 按完整草稿新建分组，对应上游 GroupViewModel.addGroup。 */
  async addWithDraft(context: Context, draft: BookGroupDraft): Promise<BookGroup> {
    const normalized = draft.groupName.trim();
    if (normalized.length === 0) { throw new Error('分组名称不能为空'); }
    if (this.groups.some((group: BookGroup) => group.groupId > 0 && group.groupName === normalized)) {
      throw new Error('分组名称已存在');
    }
    // 上游 getUnusedId 从 1 开始逐位左移找空位，这里保持同一分配方式。
    let groupId: number = 1;
    while (this.groups.some((group: BookGroup) => group.groupId === groupId)) {
      groupId *= 2;
      if (groupId > Number.MAX_SAFE_INTEGER / 2) { throw new Error('Android 分组 ID 已用尽'); }
    }
    const group: BookGroup = {
      groupId: groupId,
      groupName: normalized,
      order: this.groups.filter((item: BookGroup) => item.groupId > 0).length,
      show: true,
      enableRefresh: draft.enableRefresh,
      bookSort: Number.isInteger(draft.bookSort) ? draft.bookSort : -1,
      isPrivate: draft.isPrivate,
      cover: draft.cover
    };
    await this.persist(context, [...this.groups, group]);
    return this.copyGroup(group);
  }

  /** 保存编辑后的分组属性，对应上游 GroupViewModel.saveGroup。 */
  async updateSettings(context: Context, groupId: number, draft: BookGroupDraft): Promise<void> {
    const normalized = draft.groupName.trim();
    if (normalized.length === 0) { throw new Error('分组名称不能为空'); }
    const current = this.groups.find((group: BookGroup) => group.groupId === groupId);
    if (current === undefined || groupId <= 0) { throw new Error('只能编辑自定义分组'); }
    if (this.groups.some((group: BookGroup) =>
      group.groupId > 0 && group.groupId !== groupId && group.groupName === normalized)) {
      throw new Error('分组名称已存在');
    }
    const updated: BookGroup = {
      groupId: current.groupId,
      groupName: normalized,
      order: current.order,
      show: current.show,
      enableRefresh: draft.enableRefresh,
      bookSort: Number.isInteger(draft.bookSort) ? draft.bookSort : -1,
      isPrivate: draft.isPrivate,
      cover: draft.cover
    };
    await this.persist(context, this.groups.map((group: BookGroup) =>
      group.groupId === groupId ? updated : this.copyGroup(group)));
  }

  /** 记录分组封面路径；传 undefined 表示清空。 */
  async setCover(context: Context, groupId: number, cover: string | undefined): Promise<void> {
    const current = this.groups.find((group: BookGroup) => group.groupId === groupId);
    if (current === undefined || groupId <= 0) { throw new Error('只能设置自定义分组的封面'); }
    const updated: BookGroup = {
      groupId: current.groupId,
      groupName: current.groupName,
      order: current.order,
      show: current.show,
      enableRefresh: current.enableRefresh,
      bookSort: current.bookSort,
      isPrivate: current.isPrivate,
      cover: cover
    };
    await this.persist(context, this.groups.map((group: BookGroup) =>
      group.groupId === groupId ? updated : this.copyGroup(group)));
  }

  /**
   * 弹出系统文件选择器挑一张图片，复制进应用私有目录后记录为分组封面。
   *
   * 复制副本而不是直接存 URI：系统选择器给的 URI 只是临时授权，
   * 应用重启后通常失效，与 BookRepository.chooseCustomCover 的做法保持一致。
   */
  async chooseCover(context: Context, groupId: number): Promise<BookGroup | undefined> {
    const current = this.groups.find((group: BookGroup) => group.groupId === groupId);
    if (current === undefined || groupId <= 0) { throw new Error('只能设置自定义分组的封面'); }
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp', '图片|.bmp'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined) { return undefined; }
    const coversDirectory = `${context.filesDir}/group-covers`;
    this.ensureDirectory(coversDirectory);
    const targetPath = `${coversDirectory}/group-${groupId}-${Date.now()}.img`;
    const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      fileIo.copyFileSync(source.fd, targetPath);
      if (fileIo.statSync(targetPath).size <= 0) { throw new Error('所选封面文件为空'); }
    } catch (error) {
      if (fileIo.accessSync(targetPath)) { fileIo.unlinkSync(targetPath); }
      if (error instanceof Error) { throw error; }
      throw new Error('保存分组封面失败');
    } finally {
      fileIo.closeSync(source);
    }
    await this.setCover(context, groupId, `file://${targetPath}`);
    return this.groups.find((group: BookGroup) => group.groupId === groupId);
  }

  /**
   * 选一张图片复制进私有目录，返回 file:// 路径但不写分组表。
   *
   * 上游 `GroupEditSheet.kt:121-140` 的 coverPath 是草稿态：选图后只更新面板里的
   * coverPath，点保存才随 group 一起落库。本地此前要求「先保存分组再设封面」，
   * 与上游不一致；这里补一个不落库的入口，文件名用 draft- 前缀便于识别。
   */
  async chooseCoverDraft(context: Context): Promise<string> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp', '图片|.bmp'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined) { return ''; }
    const coversDirectory = `${context.filesDir}/group-covers`;
    this.ensureDirectory(coversDirectory);
    const targetPath = `${coversDirectory}/draft-${Date.now()}.img`;
    const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      fileIo.copyFileSync(source.fd, targetPath);
      if (fileIo.statSync(targetPath).size <= 0) { throw new Error('所选封面文件为空'); }
    } catch (error) {
      if (fileIo.accessSync(targetPath)) { fileIo.unlinkSync(targetPath); }
      if (error instanceof Error) { throw error; }
      throw new Error('保存分组封面失败');
    } finally {
      fileIo.closeSync(source);
    }
    return `file://${targetPath}`;
  }

  /** 删除封面副本并清空记录，对应上游 GroupResetCoverAction。 */
  async clearCover(context: Context, groupId: number): Promise<void> {
    const current = this.groups.find((group: BookGroup) => group.groupId === groupId);
    if (current === undefined) { return; }
    const previous = current.cover;
    await this.setCover(context, groupId, undefined);
    if (previous !== undefined && previous.length > 0) {
      const path = previous.startsWith('file://') ? previous.substring('file://'.length) : previous;
      try {
        if (fileIo.accessSync(path)) { fileIo.unlinkSync(path); }
      } catch (_) {
        // 副本可能已被系统清理，删不掉不影响已经清空的记录。
      }
    }
  }

  /**
   * 把分组移动到指定位置，对应上游 GroupManageSheet 拖拽后 upGroup(order = index)。
   *
   * 只重排自定义分组（groupId > 0），内置分组不参与顺序。
   */
  async move(context: Context, fromId: number, toId: number): Promise<void> {
    const userGroups = this.groups
      .filter((group: BookGroup) => group.groupId > 0)
      .sort((left: BookGroup, right: BookGroup) => left.order - right.order);
    const fromIndex = userGroups.findIndex((group: BookGroup) => group.groupId === fromId);
    const toIndex = userGroups.findIndex((group: BookGroup) => group.groupId === toId);
    if (fromIndex < 0 || toIndex < 0 || fromIndex === toIndex) { return; }
    const reordered = userGroups.slice();
    const moved = reordered.splice(fromIndex, 1)[0];
    reordered.splice(toIndex, 0, moved);
    const others = this.groups.filter((group: BookGroup) => group.groupId <= 0);
    await this.persist(context, others.concat(reordered));
  }

  async rename(context: Context, groupId: number, name: string): Promise<void> {
    const normalized = name.trim();
    if (normalized.length === 0) { throw new Error('分组名称不能为空'); }
    const current = this.groups.find((group: BookGroup) => group.groupId === groupId);
    if (current === undefined || groupId <= 0) { throw new Error('只能重命名自定义分组'); }
    if (this.groups.some((group: BookGroup) =>
      group.groupId > 0 && group.groupId !== groupId && group.groupName === normalized)) {
      throw new Error('分组名称已存在');
    }
    await this.persist(context, this.groups.map((group: BookGroup) =>
      group.groupId === groupId ? this.withName(group, normalized) : this.copyGroup(group)));
  }

  async setVisible(context: Context, groupId: number, visible: boolean): Promise<void> {
    // 内置分组「本地未分组」（groupId -5）同样可切显隐，对齐上游 GroupManageSheet
    // 对内置行也能改 show 的行为；其余内置行仍不可写。
    const writable = groupId > 0 || groupId === this.LOCAL_NONE_GROUP_ID;
    await this.persist(context, this.groups.map((group: BookGroup) =>
      group.groupId === groupId && writable ? this.withVisibility(group, visible) :
        this.copyGroup(group)));
  }

  async remove(context: Context, groupId: number): Promise<void> {
    if (groupId <= 0 || !this.groups.some((group: BookGroup) => group.groupId === groupId)) {
      throw new Error('只能删除自定义分组');
    }
    const remaining = this.groups
      .filter((group: BookGroup) => group.groupId !== groupId)
      .map((group: BookGroup, index: number) => group.groupId > 0
        ? this.withOrder(group, index) : this.copyGroup(group));
    await this.persist(context, remaining);
  }

  /**
   * 上游 `BookGroupRepository.kt:21 update(vararg bookGroup)`：按主键整行 UPDATE，不增不删。
   *
   * 用于 `GroupViewModel.upGroup(vararg)`（分组拖拽后整批改 order/show 等字段）。
   * 上游走 `bookGroupDao.update(*bookGroup)`，本地 `BookGroupDao.update` 逐行 UPDATE，
   * 语义一致；这里写后同步刷新内存缓存，避免 `maskFromNames` 读到旧值。
   * 与 `persist()` 的区别：`persist` 是「整表重写」，会补内置行、重编 order，用于增删；
   * 本方法只改传入的那些行，不动其余行，也不做 normalize —— 上游 `update` 就是这个语义。
   */
  async update(context: Context, groups: BookGroup[]): Promise<void> {
    if (groups.length === 0) {
      return;
    }
    const rows = groups.map((group: BookGroup) => this.copyGroup(group));
    const operation = this.saveQueue.then(async (): Promise<void> => {
      try {
        await BookGroupDao.update(context, rows);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`分组更新失败：${error instanceof Error ? error.message : String(error)}`);
      }
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    await operation;
    const merged: BookGroup[] = this.groups.map((group: BookGroup) => {
      const hit = rows.find((row: BookGroup) => row.groupId === group.groupId);
      return hit !== undefined ? this.copyGroup(hit) : this.copyGroup(group);
    });
    rows.forEach((row: BookGroup) => {
      if (!merged.some((group: BookGroup) => group.groupId === row.groupId)) {
        merged.push(this.copyGroup(row));
      }
    });
    this.groups = merged.sort((left: BookGroup, right: BookGroup) => left.order - right.order);
    this.loaded = true;
  }

  namesFromMask(mask: number): string[] {
    if (!Number.isSafeInteger(mask) || mask <= 0) { return []; }
    return this.groups
      .filter((group: BookGroup) => group.groupId > 0 && Math.floor(mask / group.groupId) % 2 === 1)
      .sort((left: BookGroup, right: BookGroup) => left.order - right.order)
      .map((group: BookGroup) => group.groupName);
  }

  maskFromNames(names: string[]): number {
    let mask: number = 0;
    names.forEach((name: string) => {
      const group = this.groups.find((item: BookGroup) => item.groupId > 0 && item.groupName === name);
      if (group !== undefined) { mask += group.groupId; }
    });
    return mask;
  }

  exportAndroidGroups(): string {
    const ordered = this.groups.slice()
      .sort((left: BookGroup, right: BookGroup) => left.order - right.order);
    return JSON.stringify(ordered.map((group: BookGroup) => this.toAndroidRecord(group)), null, 2);
  }

  /** 递归创建目录；已存在时 mkdirSync 会抛错，用 lstat 兜底确认。 */
  private ensureDirectory(path: string): void {
    try {
      fileIo.mkdirSync(path, true);
    } catch (error) {
      try {
        if (fileIo.lstatSync(path).isDirectory()) { return; }
      } catch (_) {
        // 目录不存在且创建失败，把原始错误抛给调用方。
      }
      throw error instanceof Error ? error : new Error('创建分组封面目录失败');
    }
  }

  private copyGroup(group: BookGroup): BookGroup {
    const copy: BookGroup = {
      groupId: group.groupId, groupName: group.groupName, order: group.order, show: group.show,
      enableRefresh: group.enableRefresh, bookSort: group.bookSort, isPrivate: group.isPrivate,
      cover: group.cover
    };
    return copy;
  }

  private withName(group: BookGroup, name: string): BookGroup {
    const copy: BookGroup = {
      groupId: group.groupId, groupName: name, order: group.order, show: group.show,
      enableRefresh: group.enableRefresh, bookSort: group.bookSort, isPrivate: group.isPrivate,
      cover: group.cover
    };
    return copy;
  }

  private withVisibility(group: BookGroup, visible: boolean): BookGroup {
    const copy: BookGroup = {
      groupId: group.groupId, groupName: group.groupName, order: group.order, show: visible,
      enableRefresh: group.enableRefresh, bookSort: group.bookSort, isPrivate: group.isPrivate,
      cover: group.cover
    };
    return copy;
  }

  private withOrder(group: BookGroup, order: number): BookGroup {
    const copy: BookGroup = {
      groupId: group.groupId, groupName: group.groupName, order: order, show: group.show,
      enableRefresh: group.enableRefresh, bookSort: group.bookSort, isPrivate: group.isPrivate,
      cover: group.cover
    };
    return copy;
  }

  private fromAndroidRecord(record: AndroidBookGroupRecord, fallbackOrder: number): BookGroup {
    const group: BookGroup = {
      groupId: record.groupId ?? 0,
      groupName: (record.groupName ?? '').trim(),
      order: typeof record.order === 'number' ? record.order : fallbackOrder,
      show: record.show !== false,
      enableRefresh: record.enableRefresh !== false,
      bookSort: typeof record.bookSort === 'number' ? record.bookSort : -1,
      isPrivate: record.isPrivate === true,
      cover: typeof record.cover === 'string' && record.cover.length > 0 ? record.cover : undefined
    };
    return group;
  }

  private toAndroidRecord(group: BookGroup): AndroidBookGroupRecord {
    const record: AndroidBookGroupRecord = {
      groupId: group.groupId, groupName: group.groupName, order: group.order, show: group.show,
      enableRefresh: group.enableRefresh, bookSort: group.bookSort, isPrivate: group.isPrivate,
      cover: group.cover
    };
    return record;
  }

  private readPreservedAndroidGroups(context: Context): BookGroup[] {
    const path = `${context.filesDir}/android-backup-entries/bookGroup.json`;
    if (!fileIo.accessSync(path)) { return []; }
    try {
      const parsed: AndroidBookGroupRecord[] = JSON.parse(fileIo.readTextSync(path));
      return parsed.filter((group: AndroidBookGroupRecord) =>
        typeof group.groupId === 'number' && Number.isSafeInteger(group.groupId) && typeof group.groupName === 'string')
        .map((group: AndroidBookGroupRecord, index: number) => this.fromAndroidRecord(group, index));
    } catch (_) {
      return [];
    }
  }

  private parseStoredGroups(text: string): BookGroup[] {
    try {
      const parsed: BookGroup[] = JSON.parse(text);
      return this.normalize(parsed);
    } catch (_) {
      return [];
    }
  }

  private normalize(groups: BookGroup[]): BookGroup[] {
    const normalized: BookGroup[] = [];
    groups.forEach((group: BookGroup) => {
      if (!Number.isSafeInteger(group.groupId) || typeof group.groupName !== 'string' ||
        group.groupName.trim().length === 0 || normalized.some((item: BookGroup) => item.groupId === group.groupId)) {
        return;
      }
      normalized.push({
        groupId: group.groupId,
        groupName: group.groupName.trim(),
        order: Number.isInteger(group.order) ? group.order : normalized.length,
        show: group.show !== false,
        enableRefresh: group.enableRefresh !== false,
        bookSort: Number.isInteger(group.bookSort) ? group.bookSort : -1,
        isPrivate: group.isPrivate === true,
        // 封面必须在 normalize 里透传，否则 setCover 刚写入的路径
        // 会在 persist → normalize 重建对象时被抹掉。
        cover: group.cover
      });
    });
    // 「本地未分组」是上游 AppDatabase.kt:433 预置的内置行，show 默认 0。
    // 老库与导入数据里都没有这一行，这里补齐，保证分组管理里始终有它可开可关。
    if (!normalized.some((group: BookGroup) => group.groupId === this.LOCAL_NONE_GROUP_ID)) {
      normalized.push({
        groupId: this.LOCAL_NONE_GROUP_ID,
        groupName: this.LOCAL_NONE_GROUP_NAME,
        // 上游给的 order 是 -6（排在「网络未分组」-7 之后、「导入失败」-1 之前）。
        order: -6,
        show: false,
        enableRefresh: false,
        bookSort: -1,
        isPrivate: false,
        cover: undefined
      });
    }
    return normalized.sort((left: BookGroup, right: BookGroup) => left.order - right.order);
  }

  /**
   * 把整份分组列表写回 DB。
   *
   * 写入顺序：串行队列内先 DELETE 全表、再逐行 INSERT OR REPLACE，
   * 整体包在一个事务里，中途失败回滚，库里保持写入前的状态。
   * 失败态：写库失败时抛错给调用方，内存缓存不更新（保持旧值），
   * 界面看到的是「操作没生效」而不是「显示成功但重启丢失」。
   */
  private async persist(context: Context, groups: BookGroup[]): Promise<void> {
    const normalized = this.normalize(groups);
    const ordered = normalized.map((group: BookGroup, index: number) =>
      group.groupId > 0 ? this.withOrder(group, index) : this.copyGroup(group));
    const operation = this.saveQueue.then(async (): Promise<void> => {
      try {
        await BookGroupDao.deleteAll(context);
        await BookGroupDao.insert(context, ordered);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`分组写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    await operation;
    this.groups = ordered;
    this.loaded = true;
  }
}
