import { preferences } from '@kit.ArkData';
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';
import { HighlightRuleDao } from '../dao/HighlightRuleDao';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface ReaderHighlightRuleImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * Android HighlightRule 本地规则仓储；首次使用返回空集，不自动生成默认规则。
 *
 * 存储：highlightRules 表（对齐上游 HighlightRule 实体）。
 * load() 把整表读进 cachedRules，getAll() 同步读缓存，写操作落库后更新缓存。
 * preferences 只作为搬迁来源，搬迁完成后不再写入。
 *
 * 注意：本表有 15 个 REAL 列（下划线宽/偏移、九宫格边距、字距、行距、边框宽/圆角等），
 * 读取必须走 RdbCodec.real()（内部 getDouble）；用 getLong 不报错，
 * 但会把 0.1 静默读成 0，表现是「规则能存能读，样式全丢」。
 */
/** 上游 `HighlightRuleRepository.MAX_MATCH_SPACING_DP`：命中字距与行距的上限（dp）。 */
const MAX_MATCH_SPACING: number = 40;

export class ReaderHighlightRuleRepository {
  private readonly preferenceName: string = 'legado_reader_highlight_rules';
  private readonly preferenceKey: string = 'rules_v1';
  private saveQueue: Promise<void> = Promise.resolve();
  private cachedRules: ReaderHighlightRule[] = [];

  /**
   * 从 DB 读全表进缓存。
   *
   * 读取路径：只读 DB。老 preferences 键 rules_v1 已由 RdbCleanup 清掉，
   * 不再作为兜底来源。
   */
  async load(context: Context): Promise<ReaderHighlightRule[]> {
    let rules: ReaderHighlightRule[] = [];
    try {
      rules = await HighlightRuleDao.getAll(context);
    } catch (error) {
      console.error(`划线规则读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    this.cachedRules =
      rules.map((rule: ReaderHighlightRule, index: number) => this.sanitizeRule(rule, index));
    return this.copyRules(this.cachedRules);
  }

  /** 读 preferences 老键；仅供 load 兜底与搬迁使用。 */
  private async loadFromPreferences(context: Context): Promise<ReaderHighlightRule[]> {
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      const raw = await store.get(this.preferenceKey, '[]');
      if (typeof raw !== 'string') { return []; }
      const parsed: ReaderHighlightRule[] = JSON.parse(raw);
      return parsed
        .filter((rule: ReaderHighlightRule) => this.isRule(rule))
        .map((rule: ReaderHighlightRule, index: number) => this.sanitizeRule(rule, index));
    } catch (_) {
      return [];
    }
  }

  /**
   * 把 preferences 老数据搬进 DB，由 RdbMigration 在事务里调用。
   * 不开事务、不写标记：事务与标记都由 RdbMigration 统一管。
   */
  async migrateFromPreferences(context: Context): Promise<void> {
    const legacy = await this.loadFromPreferences(context);
    if (legacy.length === 0) { return; }
    // 事务由 RdbMigration 统一管；DAO 内部再开事务会并入外层事务，不会重复提交。
    await HighlightRuleDao.deleteAll(context);
    await HighlightRuleDao.insertAll(context, legacy);
    this.cachedRules = this.copyRules(legacy);
  }

  /**
   * 取当前缓存里的规则快照，供备份与界面同步读取。
   * 缓存只在 load() 之后才非空，备份链路必须先 await load()。
   */
  getAll(): ReaderHighlightRule[] {
    return this.copyRules(this.cachedRules);
  }

  /**
   * 导出为与上游 highlightRule.json 一致的 JSON 数组。
   * 字段名逐字对齐 Android HighlightRule 实体，不含本地独有的运行时字段，
   * 因此 Android 端可直接读回；borderColor/borderWidth/borderRadius
   * 三个边框字段本地已建模并随备份往返。
   */
  exportRules(rules: ReaderHighlightRule[]): string {
    const ordered: ReaderHighlightRule[] = rules.map((rule: ReaderHighlightRule, index: number) => {
      const copy = this.copyRule(rule);
      copy.position = index;
      return copy;
    });
    return JSON.stringify(ordered, null, 2);
  }

  /**
   * 合并导入：同 id 或同 pattern 视为同一条，保留已有 id 与位置，用导入内容覆盖其余字段；
   * 其余新增。与上游 replaceAll 的全量替换不同，本地独有的规则会保留下来，
   * 避免「恢复一份旧备份就把新规则删光」的数据丢失。
   */
  async importRules(context: Context, incoming: ReaderHighlightRule[]):
    Promise<ReaderHighlightRuleImportOutcome> {
    const next: ReaderHighlightRule[] = this.copyRules(this.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: ReaderHighlightRule) => {
      if (!this.isRule(rule)) {
        skipped += 1;
        return;
      }
      const pattern = typeof rule.pattern === 'string' ? rule.pattern.trim() : '';
      // 空正则会命中每个字符位置，等于给整本书刷一层样式，按无效规则跳过。
      if (pattern.length === 0 || !this.isValidRegex(pattern)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: ReaderHighlightRule) => item.id === rule.id ||
        (typeof item.pattern === 'string' && item.pattern.trim() === pattern));
      if (existingIndex >= 0) {
        const merged = this.sanitizeRule(rule, next[existingIndex].position);
        merged.id = next[existingIndex].id;
        next[existingIndex] = merged;
        updated += 1;
      } else {
        next.push(this.sanitizeRule(rule, next.length));
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: added, updated: updated, skipped: skipped };
    }
    await this.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 正则在本机能否编译；编译失败说明这条规则无法执行，导入时按无效跳过。 */
  private isValidRegex(pattern: string): boolean {
    try {
      new RegExp(pattern, 'gu');
      return true;
    } catch (_) {
      return false;
    }
  }

  /**
   * 整表写回 DB。
   *
   * 写入顺序：串行队列内先 DELETE 全表、再逐行 INSERT OR REPLACE，
   * 整体包在一个事务里，中途失败回滚，库里保持写入前的状态。
   * 失败态：写库失败时抛错给调用方，cachedRules 不更新（保持旧值）。
   */
  save(context: Context, rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> {
    const operation = this.saveQueue.then(async (): Promise<ReaderHighlightRule[]> => {
      const ordered = rules.map((rule: ReaderHighlightRule, index: number) =>
        this.sanitizeRule(rule, index));
      try {
        await HighlightRuleDao.deleteAll(context);
        await HighlightRuleDao.insertAll(context, ordered);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`划线规则写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      this.cachedRules = ordered;
      return this.copyRules(ordered);
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  private copyRule(rule: ReaderHighlightRule): ReaderHighlightRule {
    return {
      id: rule.id,
      name: rule.name,
      pattern: rule.pattern,
      sampleText: rule.sampleText,
      targetScope: rule.targetScope,
      enabled: rule.enabled,
      position: rule.position,
      textColor: rule.textColor,
      bgColor: rule.bgColor,
      underlineMode: rule.underlineMode,
      underlineColor: rule.underlineColor,
      underlineWidth: rule.underlineWidth,
      underlineOffset: rule.underlineOffset,
      underlineSvgPath: rule.underlineSvgPath,
      bgImage: rule.bgImage,
      bgImageFit: rule.bgImageFit,
      bgImageScale: rule.bgImageScale,
      configName: rule.configName,
      fontPath: rule.fontPath,
      fontWeight: rule.fontWeight,
      isItalic: rule.isItalic,
      fontSizeOffset: rule.fontSizeOffset,
      npLeft: rule.npLeft,
      npRight: rule.npRight,
      npTop: rule.npTop,
      npBottom: rule.npBottom,
      manualNineSlice: rule.manualNineSlice,
      letterSpacingBefore: rule.letterSpacingBefore,
      letterSpacingAfter: rule.letterSpacingAfter,
      lineSpacingTop: rule.lineSpacingTop,
      lineSpacingBottom: rule.lineSpacingBottom,
      bgLengthOffsetLeft: rule.bgLengthOffsetLeft,
      bgLengthOffsetRight: rule.bgLengthOffsetRight,
      borderColor: rule.borderColor,
      borderWidth: rule.borderWidth,
      borderRadius: rule.borderRadius
    };
  }

  private copyRules(rules: ReaderHighlightRule[]): ReaderHighlightRule[] {
    return rules.map((rule: ReaderHighlightRule) => this.copyRule(rule));
  }

  /**
   * 对齐上游 `HighlightRuleRepository.kt:146-208 sanitizeRule`。
   *
   * 上游在整体 `rule.copy(...)` 上逐字段收敛：每个数值字段都有默认值与夹紧区间，
   * 正文里拿到越界值（比如滑杆拖到头、导入文件写了 999）会直接失真或抛错。
   * 这里按同一张表收敛，顺序与上游一致。
   *
   * 注意：不能逐字段重建对象（上游注释明说会丢命中字距 / 行距 / 九宫格偏移），
   * 所以这里仍然先 `copyRule` 拷一份完整对象再改字段。
   */
  private sanitizeRule(rule: ReaderHighlightRule, position: number): ReaderHighlightRule {
    const copy = this.copyRule(rule);
    const name = typeof rule.name === 'string' ? rule.name : '';
    const pattern = typeof rule.pattern === 'string' ? rule.pattern : '';
    copy.id = typeof rule.id === 'string' && rule.id.length > 0 ? rule.id : `highlight_${Date.now()}_${position}`;
    copy.name = name;
    copy.pattern = pattern;
    copy.sampleText = typeof rule.sampleText === 'string' ? rule.sampleText : '';
    copy.targetScope = [0, 1, 2].includes(rule.targetScope) ? rule.targetScope : 0;
    copy.enabled = typeof rule.enabled === 'boolean' ? rule.enabled : true;
    copy.position = position;
    copy.textColor = rule.textColor ?? null;
    copy.bgColor = rule.bgColor ?? null;
    copy.borderColor = rule.borderColor ?? null;
    copy.underlineColor = rule.underlineColor ?? null;
    copy.underlineSvgPath = typeof rule.underlineSvgPath === 'string' && rule.underlineSvgPath.length > 0
      ? rule.underlineSvgPath : null;
    copy.borderWidth = this.clampNumber(rule.borderWidth, 1, 0.5, 10);
    copy.borderRadius = this.clampNumber(rule.borderRadius, 4, 0, 24);
    copy.underlineMode = this.clampNumber(rule.underlineMode, 0, 0, 7);
    copy.underlineWidth = this.clampNumber(rule.underlineWidth, 1, 0.1, 10);
    copy.underlineOffset = this.clampNumber(rule.underlineOffset, 2, 0, 20);
    copy.bgImage = typeof rule.bgImage === 'string' && rule.bgImage.length > 0 ? rule.bgImage : null;
    copy.bgImageFit = this.clampNumber(rule.bgImageFit, 0, 0, 3);
    copy.bgImageScale = this.clampNumber(rule.bgImageScale, 1, 0.1, 5);
    copy.configName = typeof rule.configName === 'string' && rule.configName.length > 0 ? rule.configName : null;
    copy.fontPath = typeof rule.fontPath === 'string' && rule.fontPath.length > 0 ? rule.fontPath : null;
    copy.fontWeight = this.clampNumber(rule.fontWeight, 400, 300, 700);
    copy.isItalic = typeof rule.isItalic === 'boolean' ? rule.isItalic : false;
    copy.fontSizeOffset = this.clampNumber(rule.fontSizeOffset, 0, -10, 10);
    copy.npLeft = this.clampNumber(rule.npLeft, 0.1, 0, 1);
    copy.npRight = this.clampNumber(rule.npRight, 0.1, 0, 1);
    copy.npTop = this.clampNumber(rule.npTop, 0.1, 0, 1);
    copy.npBottom = this.clampNumber(rule.npBottom, 0.1, 0, 1);
    copy.manualNineSlice = typeof rule.manualNineSlice === 'boolean' ? rule.manualNineSlice : true;
    copy.letterSpacingBefore = this.clampNumber(rule.letterSpacingBefore, 0, 0, MAX_MATCH_SPACING);
    copy.letterSpacingAfter = this.clampNumber(rule.letterSpacingAfter, 0, 0, MAX_MATCH_SPACING);
    copy.lineSpacingTop = this.clampNumber(rule.lineSpacingTop, 0, 0, MAX_MATCH_SPACING);
    copy.lineSpacingBottom = this.clampNumber(rule.lineSpacingBottom, 0, 0, MAX_MATCH_SPACING);
    copy.bgLengthOffsetLeft = this.clampNumber(rule.bgLengthOffsetLeft, 0, -MAX_MATCH_SPACING, MAX_MATCH_SPACING);
    copy.bgLengthOffsetRight = this.clampNumber(rule.bgLengthOffsetRight, 0, -MAX_MATCH_SPACING, MAX_MATCH_SPACING);
    return copy;
  }

  /** 字段缺失、非数值或 NaN 时取默认值，否则夹到 [min, max]。 */
  private clampNumber(value: number | undefined, fallback: number, min: number, max: number): number {
    if (typeof value !== 'number' || !Number.isFinite(value)) {
      return fallback;
    }
    return Math.min(max, Math.max(min, value));
  }

  private isRule(value: ReaderHighlightRule): boolean {
    return value !== null && value !== undefined && typeof value === 'object' &&
      typeof value.name === 'string' && typeof value.pattern === 'string';
  }
}
