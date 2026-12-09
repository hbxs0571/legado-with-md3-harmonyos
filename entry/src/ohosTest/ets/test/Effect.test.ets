/**
 * `EffectScope` 的语义用例。
 *
 * 被测算的是上游 `LaunchedEffect` / `DisposableEffect` 的两条核心语义：
 * 1. key 驱动重跑——任一 key 变化则先执行上一次的清理函数、再跑一次 body；
 * 2. 离开组合自动取消——`dispose()` 执行全部清理函数且幂等。
 *
 * 另外覆盖本地特有的时序约定：`declare` 只登记、`sync` 才执行，
 * 以及「本帧没声明的槽按分支退出清理」。
 */
import { describe, expect, it } from '@ohos/hypium';
import { EffectScope } from '../../../main/ets/lib/Effect';

/** 记录调用顺序的探针，用来断言「先清理、后重跑」的顺序。 */
class Trace {
  readonly steps: string[] = [];

  push(step: string): void {
    this.steps.push(step);
  }

  text(): string {
    return this.steps.join(',');
  }
}

export default function effectTest(): void {
  describe('EffectScope', () => {
    it('declareAloneDoesNotRunBody', 0, () => {
      const trace: Trace = new Trace();
      const scope: EffectScope = new EffectScope();
      scope.declare('a', [1], () => {
        trace.push('body');
        return undefined;
      });
      // 只登记不执行：对齐「LaunchedEffect 的 body 在组合应用之后启动」。
      expect(trace.text()).assertEqual('');
      expect(scope.size()).assertEqual(0);
      scope.sync();
      expect(trace.text()).assertEqual('body');
      expect(scope.size()).assertEqual(1);
      expect(scope.has('a')).assertTrue();
    });

    it('sameKeyDoesNotRerun', 0, () => {
      const trace: Trace = new Trace();
      const scope: EffectScope = new EffectScope();
      let runs: number = 0;
      const declare = (): void => {
        scope.declare('a', [7], () => {
          runs += 1;
          trace.push('body');
          return undefined;
        });
      };
      declare();
      scope.sync();
      declare();
      scope.sync();
      declare();
      scope.sync();
      // key 没变：只跑过一次，这是「不会每帧重跑」的保证。
      expect(runs).assertEqual(1);
      expect(trace.text()).assertEqual('body');
    });

    it('changedKeyCleansUpThenReruns', 0, () => {
      const trace: Trace = new Trace();
      const scope: EffectScope = new EffectScope();
      scope.declare('a', [1], () => {
        trace.push('body1');
        return () => {
          trace.push('cleanup1');
        };
      });
      scope.sync();
      scope.declare('a', [2], () => {
        trace.push('body2');
        return () => {
          trace.push('cleanup2');
        };
      });
      scope.sync();
      // 顺序必须是「先清理旧的、再跑新的」——对齐 Compose 取消上一次协程后才重跑。
      expect(trace.text()).assertEqual('body1,cleanup1,body2');
      expect(scope.keyOf('a')).assertEqual('[2]');
    });

    it('anyKeyChangeTriggersRerun', 0, () => {
      const scope: EffectScope = new EffectScope();
      let runs: number = 0;
      const declare = (first: number, second: string): void => {
        scope.declare('multi', [first, second], () => {
          runs += 1;
          return undefined;
        });
      };
      declare(1, 'x');
      scope.sync();
      declare(1, 'x');
      scope.sync();
      expect(runs).assertEqual(1);
      declare(1, 'y');
      scope.sync();
      expect(runs).assertEqual(2);
      declare(2, 'y');
      scope.sync();
      expect(runs).assertEqual(3);
    });

    it('keySerializationDoesNotCollide', 0, () => {
      const scope: EffectScope = new EffectScope();
      let runs: number = 0;
      const declare = (keys: number[]): void => {
        scope.declare('k', keys, () => {
          runs += 1;
          return undefined;
        });
      };
      declare([1, 23]);
      scope.sync();
      // `String(k)` 拼接会把 [1,23] 与 [12,3] 都拼成 "123"；JSON 序列化能区分。
      declare([12, 3]);
      scope.sync();
      expect(runs).assertEqual(2);
    });

    it('emptyKeysBehaveLikeUnit', 0, () => {
      const scope: EffectScope = new EffectScope();
      let runs: number = 0;
      const declare = (): void => {
        scope.declare('unit', [], () => {
          runs += 1;
          return undefined;
        });
      };
      declare();
      scope.sync();
      declare();
      scope.sync();
      declare();
      scope.sync();
      // 空 key 对齐 `LaunchedEffect(Unit)`：只在首次进入时跑一次。
      expect(runs).assertEqual(1);
      expect(scope.keyOf('unit')).assertEqual('');
    });

    it('undeclaredSlotIsCleanedUp', 0, () => {
      const trace: Trace = new Trace();
      const scope: EffectScope = new EffectScope();
      scope.declare('branch', [true], () => {
        trace.push('body');
        return () => {
          trace.push('cleanup');
        };
      });
      scope.sync();
      // 这一帧没有 declare('branch')——等价于 `if (show) { LaunchedEffect(...) }` 的 else 分支。
      scope.sync();
      expect(trace.text()).assertEqual('body,cleanup');
      expect(scope.has('branch')).assertFalse();
      expect(scope.size()).assertEqual(0);
    });

    it('disposeRunsAllCleanupsOnce', 0, () => {
      const trace: Trace = new Trace();
      const scope: EffectScope = new EffectScope();
      scope.declare('a', [1], () => {
        return () => {
          trace.push('cleanupA');
        };
      });
      scope.declare('b', [1], () => {
        return () => {
          trace.push('cleanupB');
        };
      });
      scope.sync();
      scope.dispose();
      expect(trace.text()).assertEqual('cleanupA,cleanupB');
      // 幂等：再调一次不重复执行。
      scope.dispose();
      expect(trace.text()).assertEqual('cleanupA,cleanupB');
      expect(scope.size()).assertEqual(0);
    });

    it('declareAfterDisposeIsIgnored', 0, () => {
      const scope: EffectScope = new EffectScope();
      scope.dispose();
      let runs: number = 0;
      scope.declare('late', [1], () => {
        runs += 1;
        return undefined;
      });
      scope.sync();
      expect(runs).assertEqual(0);
      expect(scope.size()).assertEqual(0);
    });

    it('bodyThrowDoesNotBlockOtherSlots', 0, () => {
      const trace: Trace = new Trace();
      const scope: EffectScope = new EffectScope();
      scope.declare('boom', [1], () => {
        throw new Error('body failed');
      });
      scope.declare('ok', [1], () => {
        trace.push('okBody');
        return undefined;
      });
      scope.sync();
      // 一个副作用炸掉不该拖垮其余槽。
      expect(trace.text()).assertEqual('okBody');
      expect(scope.has('ok')).assertTrue();
      // 失败的槽没有清理函数，但仍算已声明（key 未变不重跑）。
      expect(scope.has('boom')).assertTrue();
    });

    it('cleanupThrowDoesNotBlockDispose', 0, () => {
      const trace: Trace = new Trace();
      const scope: EffectScope = new EffectScope();
      scope.declare('boom', [1], () => {
        return () => {
          throw new Error('cleanup failed');
        };
      });
      scope.declare('ok', [1], () => {
        return () => {
          trace.push('okCleanup');
        };
      });
      scope.sync();
      scope.dispose();
      expect(trace.text()).assertEqual('okCleanup');
    });

    it('bodyReturningNoCleanupIsFine', 0, () => {
      const scope: EffectScope = new EffectScope();
      let runs: number = 0;
      scope.declare('plain', [1], () => {
        runs += 1;
        return undefined;
      });
      scope.sync();
      scope.dispose();
      // 没有清理函数也能正常 dispose，不抛错。
      expect(runs).assertEqual(1);
      expect(scope.size()).assertEqual(0);
    });
  });
}
