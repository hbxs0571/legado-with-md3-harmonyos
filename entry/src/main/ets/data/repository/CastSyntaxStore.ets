import { preferences } from '@kit.ArkData';
import { CastSyntax, CastSyntaxHolder } from '../../reader/cast/CastSyntax';
import { Strings } from '../../lib/Strings';

/**
 * 「多角色识别」符号配置：读写偏好并把生效语法推给 `CastSyntaxHolder`。
 *
 * 对齐上游 `help/readaloud/cast/CastSyntaxStore.kt`：
 * - 偏好名 `cast_prefs`、四键 `castMarkStart`/`castMarkEnd`/`castPoolStart`/`castPoolEnd` 逐字照抄，
 *   这样 Android 备份里的符号配置能直接读回来；
 * - 阅读器测量/注入链路是热路径（每段都要跑正则），所以带内存缓存：`current()` 只在首次
 *   或 `save()` 之后重读偏好并重建 `CastSyntax`；
 * - 校验是**整组维度**的（空 / 超长 / 互相重复），单看一位无法判断，所以 `save()` 收整组 Config。
 */
export interface CastSyntaxConfig {
  markStart: string;
  markEnd: string;
  poolStart: string;
  poolEnd: string;
}

/** 上游 `CastSyntaxStore.ValidationError`。 */
export type CastSyntaxValidationError = 'none' | 'empty' | 'too_long' | 'duplicated';

/** 上游 `CastSyntaxStore.MAX_SYMBOL_CHARS`：单个符号最长 4 字符，再长只会让标记吃掉正文。 */
export const CAST_MAX_SYMBOL_CHARS: number = 4;

/** 上游 `CastSyntaxStore.Config()`：四个默认符号。 */
export function defaultCastSyntaxConfig(): CastSyntaxConfig {
  return {
    markStart: CastSyntax.DEFAULT_MARK_START,
    markEnd: CastSyntax.DEFAULT_MARK_END,
    poolStart: CastSyntax.DEFAULT_POOL_START,
    poolEnd: CastSyntax.DEFAULT_POOL_END
  };
}

/** 把某一位置换成新值（上游 `Config.with(field, value)` 的等价物，会先 trim）。 */
export function withCastSymbol(config: CastSyntaxConfig, field: string, value: string): CastSyntaxConfig {
  const next: CastSyntaxConfig = {
    markStart: config.markStart,
    markEnd: config.markEnd,
    poolStart: config.poolStart,
    poolEnd: config.poolEnd
  };
  const trimmed = value.trim();
  if (field === 'markStart') {
    next.markStart = trimmed;
  } else if (field === 'markEnd') {
    next.markEnd = trimmed;
  } else if (field === 'poolStart') {
    next.poolStart = trimmed;
  } else if (field === 'poolEnd') {
    next.poolEnd = trimmed;
  }
  return next;
}

export class CastSyntaxStore {
  private static readonly preferenceName: string = 'cast_prefs';
  private static readonly keyMarkStart: string = 'castMarkStart';
  private static readonly keyMarkEnd: string = 'castMarkEnd';
  private static readonly keyPoolStart: string = 'castPoolStart';
  private static readonly keyPoolEnd: string = 'castPoolEnd';
  private static cached: CastSyntax | null = null;

  /**
   * 装载并推送当前语法；已缓存时零成本。所有读取标记的入口先调它。
   *
   * 上游用 `synchronized` + `@Volatile` 保证并发安全；ArkTS 的 UI 线程是单线程事件循环，
   * 这里用「先查缓存再重建」的等价写法，避免同一帧内重复读偏好。
   */
  static async current(context: Context): Promise<CastSyntax> {
    const cached = CastSyntaxStore.cached;
    if (cached !== null) {
      return cached;
    }
    let config: CastSyntaxConfig = defaultCastSyntaxConfig();
    try {
      const store = await preferences.getPreferences(context, CastSyntaxStore.preferenceName);
      config = {
        markStart: await store.get(CastSyntaxStore.keyMarkStart, CastSyntax.DEFAULT_MARK_START) as string,
        markEnd: await store.get(CastSyntaxStore.keyMarkEnd, CastSyntax.DEFAULT_MARK_END) as string,
        poolStart: await store.get(CastSyntaxStore.keyPoolStart, CastSyntax.DEFAULT_POOL_START) as string,
        poolEnd: await store.get(CastSyntaxStore.keyPoolEnd, CastSyntax.DEFAULT_POOL_END) as string
      };
    } catch (error) {
      console.error(`多角色符号读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    const syntax = new CastSyntax(config.markStart, config.markEnd, config.poolStart, config.poolEnd);
    CastSyntaxStore.cached = syntax;
    CastSyntaxHolder.current = syntax;
    return syntax;
  }

  /** 页面展示用的当前配置。 */
  static async config(context: Context): Promise<CastSyntaxConfig> {
    const syntax = await CastSyntaxStore.current(context);
    return {
      markStart: syntax.markStart,
      markEnd: syntax.markEnd,
      poolStart: syntax.poolStart,
      poolEnd: syntax.poolEnd
    };
  }

  /** 预览：按给定符号生成一个示例标记（不落库）。名字非法时返回空串。 */
  static preview(config: CastSyntaxConfig): string {
    const syntax = new CastSyntax(config.markStart, config.markEnd, config.poolStart, config.poolEnd);
    const marker = syntax.markerText('张三', '男青年');
    return marker === undefined ? '' : marker;
  }

  /**
   * 整组校验。上游 `validate` 的四条判据逐条照搬：
   * ① 任一为空；② 任一超过 4 字符；③ 池分隔与包裹符号相同（`>>` 作分隔会让正则第二分支先吃掉收尾符号）；
   * ④ 四个符号里有重复。
   */
  static validate(config: CastSyntaxConfig): CastSyntaxValidationError {
    const values: string[] = [config.markStart, config.markEnd, config.poolStart, config.poolEnd];
    for (let index = 0; index < values.length; index++) {
      const value = values[index];
      if (value === undefined || value.trim().length === 0) {
        return 'empty';
      }
    }
    for (let index = 0; index < values.length; index++) {
      const value = values[index];
      if (value !== undefined && value.length > CAST_MAX_SYMBOL_CHARS) {
        return 'too_long';
      }
    }
    if (config.poolStart === config.markStart || config.poolStart === config.markEnd ||
      config.poolEnd === config.markStart || config.poolEnd === config.markEnd) {
      return 'duplicated';
    }
    const distinct: Set<string> = new Set<string>();
    for (let index = 0; index < values.length; index++) {
      const value = values[index];
      if (value !== undefined) {
        distinct.add(value);
      }
    }
    if (distinct.size < values.length) {
      return 'duplicated';
    }
    return 'none';
  }

  /** 校验通过才落库并让缓存失效；非法返回错误码（与上游一致，非法时不写盘）。 */
  static async save(context: Context, config: CastSyntaxConfig): Promise<CastSyntaxValidationError> {
    const error = CastSyntaxStore.validate(config);
    if (error !== 'none') {
      return error;
    }
    try {
      const store = await preferences.getPreferences(context, CastSyntaxStore.preferenceName);
      await store.put(CastSyntaxStore.keyMarkStart, config.markStart);
      await store.put(CastSyntaxStore.keyMarkEnd, config.markEnd);
      await store.put(CastSyntaxStore.keyPoolStart, config.poolStart);
      await store.put(CastSyntaxStore.keyPoolEnd, config.poolEnd);
      await store.flush();
    } catch (failure) {
      console.error(`多角色符号写入失败：${failure instanceof Error ? failure.message : String(failure)}`);
      return error;
    }
    CastSyntaxStore.cached = null;
    await CastSyntaxStore.current(context);
    return 'none';
  }

  /** 校验错误对应的提示文案（上游 `ValidationError.stringRes()` 的中文串）。 */
  static errorText(error: CastSyntaxValidationError): string {
    if (error === 'empty') {
      return Strings.get('cast_symbol_empty');
    }
    if (error === 'too_long') {
      return `单个符号最多 ${CAST_MAX_SYMBOL_CHARS} 个字符`;
    }
    if (error === 'duplicated') {
      return '符号之间不能重复，池分隔也不能与包裹符号相同';
    }
    return '';
  }
}
