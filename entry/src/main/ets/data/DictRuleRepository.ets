import { relationalStore } from '@kit.ArkData';
import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { DictRule } from '../model/DictRule';
import { RdbCodec } from './RdbCodec';
import { RdbStore } from './RdbStore';
import { RdbSchema } from './RdbSchema';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface DictRuleImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * 字典规则仓储，对齐上游 `dictRules` 表（Room 实体 DictRule.kt）。
 * 首次使用返回空集，不自动生成默认数据；load() 把整表读进缓存，
 * getAll() 同步读缓存，写操作落库后更新缓存。
 * 采用合并导入语义：同主键覆盖、其余新增，本地独有条目保留，
 * 避免「恢复一份旧备份就把新数据删光」。
 */
export class DictRuleRepository {
  private static readonly selectAll: string =
    'SELECT `name`, `urlRule`, `showRule`, `enabled`, `sortNumber` ' +
    'FROM `dictRules` ORDER BY `sortNumber` ASC';
  private static readonly insertSql: string =
    'INSERT OR REPLACE INTO `dictRules` ' +
    '(`name`, `urlRule`, `showRule`, `enabled`, `sortNumber`) ' +
    'VALUES (?, ?, ?, ?, ?)';
  private static saveQueue: Promise<void> = Promise.resolve();
  private static cachedRules: DictRule[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  static async load(context: Context): Promise<DictRule[]> {
    let rules: DictRule[] = [];
    try {
      const store = await RdbStore.getStore(context);
      await RdbSchema.ensure(store);
      const resultSet = await store.querySql(DictRuleRepository.selectAll);
      try {
        rules = DictRuleRepository.readAll(resultSet);
      } finally {
        resultSet.close();
      }
    } catch (error) {
      console.error(`字典规则读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    DictRuleRepository.cachedRules = DictRuleRepository.copyRules(rules);
    return DictRuleRepository.copyRules(DictRuleRepository.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  static getAll(): DictRule[] {
    return DictRuleRepository.copyRules(DictRuleRepository.cachedRules);
  }

  /**
   * 按主键取一条，对齐上游 `DictRuleRepository.findById(id) = dao.getByName(id)`。
   * 本地缓存可能是旧快照，这里先整表重读再查，避免「界面刚改完、别处又读旧值」。
   */
  static async findById(context: Context, name: string): Promise<DictRule | undefined> {
    const rules = await DictRuleRepository.load(context);
    return rules.find((rule: DictRule) => rule.name === name);
  }

  /** 按主键批量取，对齐上游 `getByNames(names)`：空入参直接返回空集，不查库。 */
  static async getByNames(context: Context, names: string[]): Promise<DictRule[]> {
    if (names.length === 0) {
      return [];
    }
    const rules = await DictRuleRepository.load(context);
    const wanted: Set<string> = new Set<string>(names);
    return rules.filter((rule: DictRule) => wanted.has(rule.name));
  }

  /** 单条新增或覆盖，对齐上游 `insert` + `update` 的合并语义。 */
  static async upsert(context: Context, rule: DictRule): Promise<DictRule[]> {
    const rules = await DictRuleRepository.load(context);
    const index = rules.findIndex((item: DictRule) => item.name === rule.name);
    if (index >= 0) {
      rules[index] = DictRuleRepository.copyRule(rule);
    } else {
      rules.push(DictRuleRepository.copyRule(rule));
    }
    return DictRuleRepository.save(context, rules);
  }

  /**
   * 批量启停，对齐上游 `enableByIds` / `disableByIds`：
   * 空入参早退不写库；命中项改 enabled，其余保持原样。
   */
  static async setEnabledByIds(context: Context, names: string[], enabled: boolean): Promise<DictRule[]> {
    if (names.length === 0) {
      return DictRuleRepository.getAll();
    }
    const rules = await DictRuleRepository.load(context);
    const wanted: Set<string> = new Set<string>(names);
    const next: DictRule[] = rules.map((rule: DictRule) => {
      if (!wanted.has(rule.name)) {
        return rule;
      }
      const changed = DictRuleRepository.copyRule(rule);
      changed.enabled = enabled;
      return changed;
    });
    return DictRuleRepository.save(context, next);
  }

  /** 批量删除，对齐上游 `deleteByIds`：空入参早退。 */
  static async deleteByIds(context: Context, names: string[]): Promise<DictRule[]> {
    if (names.length === 0) {
      return DictRuleRepository.getAll();
    }
    const rules = await DictRuleRepository.load(context);
    const wanted: Set<string> = new Set<string>(names);
    const next: DictRule[] = rules.filter((rule: DictRule) => !wanted.has(rule.name));
    return DictRuleRepository.save(context, next);
  }

  /**
   * 按给定顺序重排，对齐上游 `moveOrder`：sortNumber 从 1 起连续编号，
   * 上游是 `mapIndexed { index, rule -> rule.copy(sortNumber = index + 1) }`。
   */
  static async moveOrder(context: Context, rules: DictRule[]): Promise<DictRule[]> {
    const next: DictRule[] = rules.map((rule: DictRule, index: number) => {
      const moved = DictRuleRepository.copyRule(rule);
      moved.sortNumber = index + 1;
      return moved;
    });
    return DictRuleRepository.save(context, next);
  }

  /**
   * 改名，对齐上游 `@Transaction replacePrimaryKey(oldName, rule)`：
   * 先按旧主键删、再按新主键插，顺序与上游一致（同名时等价于覆盖）。
   */
  static async replacePrimaryKey(context: Context, oldName: string, rule: DictRule): Promise<DictRule[]> {
    const rules = await DictRuleRepository.load(context);
    const next: DictRule[] = rules.filter((item: DictRule) => item.name !== oldName);
    const index = next.findIndex((item: DictRule) => item.name === rule.name);
    if (index >= 0) {
      next[index] = DictRuleRepository.copyRule(rule);
    } else {
      next.push(DictRuleRepository.copyRule(rule));
    }
    return DictRuleRepository.save(context, next);
  }

    /** 导入文件上限 8 MB：规则文本通常只有几十 KB，超限说明选错了文件。 */
  private static readonly maximumImportBytes: number = 8 * 1024 * 1024;

  /**
   * 弹出文件选择器读取字典规则文本，对齐上游 `DictRuleScreen.kt` 的 `importDoc.launch(types)`。
   * 用户取消时返回空字符串，由调用方区分「取消」与「读取失败」。
   * 选择器返回的是 docs:// 授权 URI，必须先 openSync 拿到 fd 再读。
   */
  static async pickImportFile(context: Context): Promise<string> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['字典规则|.json', '文本规则|.txt'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined) {
      return '';
    }
    const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const size = fileIo.statSync(source.fd).size;
      if (size <= 0) {
        throw new Error('规则文件为空');
      }
      if (size > DictRuleRepository.maximumImportBytes) {
        throw new Error('规则文件超过 8 MB');
      }
      const buffer = new ArrayBuffer(size);
      const read = fileIo.readSync(source.fd, buffer);
      const decoder = util.TextDecoder.create('utf-8');
      return decoder.decodeToString(new Uint8Array(buffer.slice(0, read)));
    } finally {
      fileIo.closeSync(source);
    }
  }

  /**
   * 弹出保存对话框写入导出文本，对齐上游 `exportDoc.launch("exportDictRule.json")`。
   * 内容直接传字符串，不能先 encodeInto 成 Uint8Array（模拟器会写出 0 字节）。
   * @returns 是否真的写入了文件；用户取消返回 false。
   */
  static async saveExportFile(context: Context, content: string): Promise<boolean> {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [`exportDictRule-${Date.now()}.json`];
    options.fileSuffixChoices = ['JSON 规则|.json'];
    const uris = await new picker.DocumentViewPicker(context).save(options);
    const uri = uris[0];
    if (uri === undefined) {
      return false;
    }
    const target = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(target.fd, content);
    } finally {
      fileIo.closeSync(target);
    }
    return true;
  }

/** 导出为与上游同名的 JSON 数组；字段名逐字对齐实体，不含本地扩展字段。 */
  static exportRules(rules: DictRule[]): string {
    return JSON.stringify(rules, null, 2);
  }

  /** 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。 */
  static async importRules(context: Context, incoming: DictRule[]): Promise<DictRuleImportOutcome> {
    const next: DictRule[] = DictRuleRepository.copyRules(DictRuleRepository.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: DictRule) => {
      if (!DictRuleRepository.isRule(rule)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: DictRule) => item.name === rule.name);
      if (existingIndex >= 0) {
        next[existingIndex] = rule;
        updated += 1;
      } else {
        next.push(rule);
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: added, updated: updated, skipped: skipped };
    }
    await DictRuleRepository.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  static save(context: Context, rules: DictRule[]): Promise<DictRule[]> {
    const operation = DictRuleRepository.saveQueue.then(async (): Promise<DictRule[]> => {
      const store = await RdbStore.getStore(context);
      await RdbSchema.ensure(store);
      store.beginTransaction();
      try {
        await DictRuleRepository.replaceAll(store, rules);
        store.commit();
      } catch (error) {
        store.rollBack();
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`字典规则写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      DictRuleRepository.cachedRules = DictRuleRepository.copyRules(rules);
      return DictRuleRepository.copyRules(rules);
    });
    DictRuleRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 在调用方给定的事务里整表重写；不 commit、不回滚。 */
  private static async replaceAll(store: relationalStore.RdbStore, rules: DictRule[]): Promise<void> {
    await store.executeSql('DELETE FROM `dictRules`');
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule === undefined) { continue; }
      await store.executeSql(DictRuleRepository.insertSql, [
        rule.name,
        rule.urlRule,
        rule.showRule,
        rule.enabled ? 1 : 0,
        rule.sortNumber
      ]);
    }
  }

  /** 从结果集读出全部规则；列顺序与 selectAll 一致。 */
  private static readAll(resultSet: relationalStore.ResultSet): DictRule[] {
    const nameIndex = RdbCodec.column(resultSet, 'name');
    const urlRuleIndex = RdbCodec.column(resultSet, 'urlRule');
    const showRuleIndex = RdbCodec.column(resultSet, 'showRule');
    const enabledIndex = RdbCodec.column(resultSet, 'enabled');
    const sortNumberIndex = RdbCodec.column(resultSet, 'sortNumber');
    const rules: DictRule[] = [];
    while (resultSet.goToNextRow()) {
      const rule: DictRule = {
        name: RdbCodec.text(resultSet, nameIndex),
        urlRule: RdbCodec.text(resultSet, urlRuleIndex),
        showRule: RdbCodec.text(resultSet, showRuleIndex),
        enabled: RdbCodec.boolean(resultSet, enabledIndex, true),
        sortNumber: RdbCodec.integer(resultSet, sortNumberIndex)
      };
      rules.push(rule);
    }
    return rules;
  }

  private static copyRule(rule: DictRule): DictRule {
    return {
      name: rule.name,
      urlRule: rule.urlRule,
      showRule: rule.showRule,
      enabled: rule.enabled,
      sortNumber: rule.sortNumber
    };
  }

  private static copyRules(rules: DictRule[]): DictRule[] {
    return rules.map((rule: DictRule) => DictRuleRepository.copyRule(rule));
  }

  private static isRule(value: DictRule): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.name === 'string' && value.name.length > 0;
  }
}
