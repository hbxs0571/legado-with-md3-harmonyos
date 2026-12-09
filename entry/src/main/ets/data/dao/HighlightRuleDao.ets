/**
 * 上游 `data/dao/HighlightRuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';

export class HighlightRuleDao {
  /**
   * 上游 `@Query("SELECT * FROM highlightRules ORDER BY position ASC")`
   * `fun getAll(): List<HighlightRule>`
   */
  static async getAll(context: Context): Promise<ReaderHighlightRule[]> {
    const sql: string = 'SELECT * FROM highlightRules ORDER BY position ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReaderHighlightRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HighlightRuleDao.readReaderHighlightRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM highlightRules WHERE enabled = 1 AND pattern != '' ORDER BY position ASC")`
   * `fun getEnabled(): List<HighlightRule>`
   */
  static async getEnabled(context: Context): Promise<ReaderHighlightRule[]> {
    const sql: string = 'SELECT * FROM highlightRules WHERE enabled = 1 AND pattern != \'\' ORDER BY position ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReaderHighlightRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HighlightRuleDao.readReaderHighlightRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM highlightRules")`
   * `fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM highlightRules';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("DELETE FROM highlightRules WHERE configName IS NULL")`
   * `fun deleteGlobal()`
   */
  static async deleteGlobal(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM highlightRules WHERE configName IS NULL';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM highlightRules")`
   * `fun count(): Int`
   */
  static async count(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM highlightRules';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertAll(rules: List<HighlightRule>)`
   */
  static async insertAll(context: Context, rules: ReaderHighlightRule[]): Promise<void> {
    const sql: string = 'insert or replace into `highlightRules` (`id`, `name`, `pattern`, `sampleText`, `targetScope`, `enabled`, `position`, `textColor`, `bgColor`, `underlineMode`, `underlineColor`, `underlineWidth`, `underlineOffset`, `underlineSvgPath`, `bgImage`, `bgImageFit`, `bgImageScale`, `configName`, `fontPath`, `fontWeight`, `isItalic`, `fontSizeOffset`, `npLeft`, `npRight`, `npTop`, `npBottom`, `manualNineSlice`, `letterSpacingBefore`, `letterSpacingAfter`, `lineSpacingTop`, `lineSpacingBottom`, `bgLengthOffsetLeft`, `bgLengthOffsetRight`, `borderColor`, `borderWidth`, `borderRadius`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rules) {
        const args: RdbValue[] = [
          row.id,
          row.name,
          row.pattern,
          row.sampleText === undefined ? '' : row.sampleText,
          row.targetScope,
          row.enabled,
          row.position,
          row.textColor ?? null,
          row.bgColor ?? null,
          row.underlineMode,
          row.underlineColor ?? null,
          row.underlineWidth === undefined ? 1 : row.underlineWidth,
          row.underlineOffset === undefined ? 2 : row.underlineOffset,
          row.underlineSvgPath ?? null,
          row.bgImage ?? null,
          row.bgImageFit === undefined ? 0 : row.bgImageFit,
          row.bgImageScale === undefined ? 1 : row.bgImageScale,
          row.configName ?? null,
          row.fontPath ?? null,
          row.fontWeight === undefined ? 400 : row.fontWeight,
          row.isItalic === undefined ? false : row.isItalic,
          row.fontSizeOffset === undefined ? 0 : row.fontSizeOffset,
          row.npLeft === undefined ? 0.1 : row.npLeft,
          row.npRight === undefined ? 0.1 : row.npRight,
          row.npTop === undefined ? 0.1 : row.npTop,
          row.npBottom === undefined ? 0.1 : row.npBottom,
          row.manualNineSlice === undefined ? true : row.manualNineSlice,
          row.letterSpacingBefore === undefined ? 0 : row.letterSpacingBefore,
          row.letterSpacingAfter === undefined ? 0 : row.letterSpacingAfter,
          row.lineSpacingTop === undefined ? 0 : row.lineSpacingTop,
          row.lineSpacingBottom === undefined ? 0 : row.lineSpacingBottom,
          row.bgLengthOffsetLeft === undefined ? 0 : row.bgLengthOffsetLeft,
          row.bgLengthOffsetRight === undefined ? 0 : row.bgLengthOffsetRight,
          row.borderColor ?? null,
          row.borderWidth === undefined ? 1 : row.borderWidth,
          row.borderRadius === undefined ? 4 : row.borderRadius,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(rule: HighlightRule)`
   */
  static async update(context: Context, rule: ReaderHighlightRule): Promise<void> {
    const sql: string = 'update `highlightRules` set `name` = ?, `pattern` = ?, `sampleText` = ?, `targetScope` = ?, `enabled` = ?, `position` = ?, `textColor` = ?, `bgColor` = ?, `underlineMode` = ?, `underlineColor` = ?, `underlineWidth` = ?, `underlineOffset` = ?, `underlineSvgPath` = ?, `bgImage` = ?, `bgImageFit` = ?, `bgImageScale` = ?, `configName` = ?, `fontPath` = ?, `fontWeight` = ?, `isItalic` = ?, `fontSizeOffset` = ?, `npLeft` = ?, `npRight` = ?, `npTop` = ?, `npBottom` = ?, `manualNineSlice` = ?, `letterSpacingBefore` = ?, `letterSpacingAfter` = ?, `lineSpacingTop` = ?, `lineSpacingBottom` = ?, `bgLengthOffsetLeft` = ?, `bgLengthOffsetRight` = ?, `borderColor` = ?, `borderWidth` = ?, `borderRadius` = ? where `id` = ?';
    const args: RdbValue[] = [
      rule.name,
      rule.pattern,
      rule.sampleText === undefined ? '' : rule.sampleText,
      rule.targetScope,
      rule.enabled,
      rule.position,
      rule.textColor ?? null,
      rule.bgColor ?? null,
      rule.underlineMode,
      rule.underlineColor ?? null,
      rule.underlineWidth === undefined ? 1 : rule.underlineWidth,
      rule.underlineOffset === undefined ? 2 : rule.underlineOffset,
      rule.underlineSvgPath ?? null,
      rule.bgImage ?? null,
      rule.bgImageFit === undefined ? 0 : rule.bgImageFit,
      rule.bgImageScale === undefined ? 1 : rule.bgImageScale,
      rule.configName ?? null,
      rule.fontPath ?? null,
      rule.fontWeight === undefined ? 400 : rule.fontWeight,
      rule.isItalic === undefined ? false : rule.isItalic,
      rule.fontSizeOffset === undefined ? 0 : rule.fontSizeOffset,
      rule.npLeft === undefined ? 0.1 : rule.npLeft,
      rule.npRight === undefined ? 0.1 : rule.npRight,
      rule.npTop === undefined ? 0.1 : rule.npTop,
      rule.npBottom === undefined ? 0.1 : rule.npBottom,
      rule.manualNineSlice === undefined ? true : rule.manualNineSlice,
      rule.letterSpacingBefore === undefined ? 0 : rule.letterSpacingBefore,
      rule.letterSpacingAfter === undefined ? 0 : rule.letterSpacingAfter,
      rule.lineSpacingTop === undefined ? 0 : rule.lineSpacingTop,
      rule.lineSpacingBottom === undefined ? 0 : rule.lineSpacingBottom,
      rule.bgLengthOffsetLeft === undefined ? 0 : rule.bgLengthOffsetLeft,
      rule.bgLengthOffsetRight === undefined ? 0 : rule.bgLengthOffsetRight,
      rule.borderColor ?? null,
      rule.borderWidth === undefined ? 1 : rule.borderWidth,
      rule.borderRadius === undefined ? 4 : rule.borderRadius,
      rule.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun delete(rule: HighlightRule)`
   */
  static async delete(context: Context, rule: ReaderHighlightRule): Promise<void> {
    const sql: string = 'delete from `highlightRules` where `id` = ?';
    const args: RdbValue[] = [rule.id];
    await RdbQuery.execute(context, sql, args);
  }


  /**
   * 上游 `HighlightRuleDao.kt:39-43` `@Transaction fun replaceAll(rules: List<HighlightRule>)`：
   * 清表后整批写回（上游此处不判空，`insertAll` 空列表等价于不写）。
   */
  static async replaceAll(context: Context, rules: ReaderHighlightRule[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await HighlightRuleDao.deleteAll(context);
      await HighlightRuleDao.insertAll(context, rules);
    });
  }

  /**
   * 上游 `HighlightRuleDao.kt:45-49` `@Transaction fun replaceGlobal(rules)`：
   * 只清全局规则（`bookUrl` 为空的行）再整批写回。
   */
  static async replaceGlobal(context: Context, rules: ReaderHighlightRule[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await HighlightRuleDao.deleteGlobal(context);
      await HighlightRuleDao.insertAll(context, rules);
    });
  }

  private static readReaderHighlightRule(resultSet: relationalStore.ResultSet): ReaderHighlightRule {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      pattern: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'pattern')),
      sampleText: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'sampleText')),
      targetScope: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'targetScope')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      position: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'position')),
      textColor: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'textColor')),
      bgColor: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'bgColor')),
      underlineMode: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'underlineMode')),
      underlineColor: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'underlineColor')),
      underlineWidth: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'underlineWidth')),
      underlineOffset: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'underlineOffset')),
      underlineSvgPath: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'underlineSvgPath')),
      bgImage: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bgImage')),
      bgImageFit: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'bgImageFit')),
      bgImageScale: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'bgImageScale')),
      configName: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'configName')),
      fontPath: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'fontPath')),
      fontWeight: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'fontWeight')),
      isItalic: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'isItalic')) === undefined ? undefined : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'isItalic')) !== 0,
      fontSizeOffset: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'fontSizeOffset')),
      npLeft: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'npLeft')),
      npRight: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'npRight')),
      npTop: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'npTop')),
      npBottom: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'npBottom')),
      manualNineSlice: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'manualNineSlice')) === undefined ? undefined : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'manualNineSlice')) !== 0,
      letterSpacingBefore: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'letterSpacingBefore')),
      letterSpacingAfter: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'letterSpacingAfter')),
      lineSpacingTop: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'lineSpacingTop')),
      lineSpacingBottom: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'lineSpacingBottom')),
      bgLengthOffsetLeft: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'bgLengthOffsetLeft')),
      bgLengthOffsetRight: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'bgLengthOffsetRight')),
      borderColor: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'borderColor')),
      borderWidth: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'borderWidth')),
      borderRadius: RdbCodec.optionalReal(resultSet, RdbCodec.column(resultSet, 'borderRadius')),
    };
  }
}
