/**
 * 「朗读胶囊 ↔ 听书播放页」形变几何的单元测试。
 *
 * 被测对象 `readaloud/PlayerMorphFrames.ets` 是纯数值计算（不碰 UI、不碰 SDK），
 * 逐函数对齐上游 `ui/book/readaloud/morph/PlayerMorphFrames.kt`，
 * 因此可以在这里直接 import 主模块源码跑断言。
 *
 * 覆盖点（每条都对应上游一处刻意设计，回归时能立刻看出被改坏的是哪一条）：
 * 1. 面板几何走单一线性 t，封面走 e1/e2 两段曲线 —— 两者必须不同；
 * 2. 圆角上限钳在短边一半；
 * 3. 旋转角折到 (-180, 180] 且在 MORPH_ROTATION_SETTLE 前归零；
 * 4. 内容遮罩窗口 0.20..0.65；
 * 5. 面板材质交接 0..0.15；
 * 6. 端点退化（起点或终点为空矩形）返回 undefined；
 * 7. 结算速度钳制与预测返回进度。
 */
import { describe, it, expect } from '@ohos/hypium';
import {
  computePanelMorphFrame,
  computeCoverMorphFrame,
  computeMorphVeil,
  computeMorphFaceBlend,
  computeMorphPanelAlpha,
  computeCapsuleCoverAlpha,
  computeMorphFlyingCoverAlpha,
  computeMorphSettleVelocity,
  computePredictiveMorphProgress,
  normalizeMorphRotationDeg,
  morphPositionEase,
  morphSizeEase,
  smoothstep,
  morphRectIsEmpty,
  allCornerRadii,
  EMPTY_MORPH_RECT,
  MORPH_VEIL_START,
  MORPH_VEIL_END,
  MORPH_ROTATION_SETTLE,
  MorphRect,
} from '../../../main/ets/readaloud/PlayerMorphFrames';

/** 胶囊矩形（起点）：56×56 圆角 28。 */
const CAPSULE: MorphRect = { left: 100, top: 2000, right: 156, bottom: 2056 };
/** 播放页全屏矩形（终点）：1280×2832。 */
const SCREEN: MorphRect = { left: 0, top: 0, right: 1280, bottom: 2832 };
const CAPSULE_RADIUS: number = 28;
const SCREEN_RADIUS: number = 0;

export default function playerMorphFramesTest(): void {
  describe('听书形变几何', () => {
    it('面板几何走线性 t，封面走 e1/e2 两段曲线', 0, () => {
      // 面板：进度 0.5 时四边正好是中点（线性）。
      const mid: number[] = [0, 0.25, 0.5, 0.75, 1];
      for (const p of mid) {
        const panelAt = computePanelMorphFrame(p, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
        expect(panelAt !== undefined).assertTrue();
        const left: number = 100 + (0 - 100) * p;
        expect(Math.abs(panelAt!.bounds.left - left) < 0.0001).assertTrue();
      }

      // 封面：位置分量用 e1（先快），尺寸分量用 e2（先慢）。
      const cover = computeCoverMorphFrame(0.5, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
      expect(cover !== undefined).assertTrue();
      // e1(0.5) = 1 - 0.25 = 0.75 → 中心 X 走完 75%
      const startCx: number = (CAPSULE.left + CAPSULE.right) / 2;
      const endCx: number = (SCREEN.left + SCREEN.right) / 2;
      const expectCx: number = startCx + (endCx - startCx) * 0.75;
      expect(Math.abs((cover!.bounds.left + cover!.bounds.right) / 2 - expectCx) < 0.0001)
        .assertTrue();
      // e2(0.5) = 0.25 → 宽度只走完 25%
      const startW: number = CAPSULE.right - CAPSULE.left;
      const endW: number = SCREEN.right - SCREEN.left;
      const expectW: number = startW + (endW - startW) * 0.25;
      expect(Math.abs((cover!.bounds.right - cover!.bounds.left) - expectW) < 0.0001).assertTrue();
      // 两条曲线在 0.5 处必须不同，否则「板子匀速、封面先慢后快」的层次就没了。
      const panelHalf = computePanelMorphFrame(0.5, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
      const panelW: number = panelHalf!.bounds.right - panelHalf!.bounds.left;
      expect(Math.abs(panelW - expectW) > 1).assertTrue();
    });

    it('面板与封面在两端精确落到起点与终点', 0, () => {
      const p0 = computePanelMorphFrame(0, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
      const p1 = computePanelMorphFrame(1, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
      expect(p0!.bounds.left === CAPSULE.left).assertTrue();
      expect(p0!.bounds.top === CAPSULE.top).assertTrue();
      expect(p0!.cornerRadiusPx === CAPSULE_RADIUS).assertTrue();
      expect(p1!.bounds.right === SCREEN.right).assertTrue();
      expect(p1!.bounds.bottom === SCREEN.bottom).assertTrue();
      expect(p1!.shadowAlpha === 0).assertTrue();

      const c0 = computeCoverMorphFrame(0, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
      const c1 = computeCoverMorphFrame(1, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
      expect(c0!.bounds.left === CAPSULE.left).assertTrue();
      expect(c1!.bounds.right === SCREEN.right).assertTrue();
      // 页面封面不缩放，终点必须逐像素一致。
      expect(c1!.imageScale === 1).assertTrue();
    });

    it('圆角上限钳在短边一半', 0, () => {
      // 胶囊 56×56 圆角 28 = 短边一半，正好不钳。
      const f = computePanelMorphFrame(0, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS);
      expect(f!.cornerRadiusPx === 28).assertTrue();
      // 传一个夸张的起点圆角：逐角 cornerRadii 必须被钳到短边一半（28）。
      // 注意统一值 cornerRadiusPx 在 t=0 时按上游公式直接等于起点值、不做钳制，
      // 两者用途不同（统一值给不支持逐角的绘制路径），本地照抄上游行为。
      const big = computePanelMorphFrame(0, CAPSULE, SCREEN, 999, SCREEN_RADIUS);
      expect(big!.cornerRadii.topLeft === 28).assertTrue();
      expect(big!.cornerRadii.topRight === 28).assertTrue();
      expect(big!.cornerRadii.bottomRight === 28).assertTrue();
      expect(big!.cornerRadii.bottomLeft === 28).assertTrue();
      // 中途也要钳住：进度 0.5 时短边已到 (56+1280)/2=668 的一半 = 334，
      // 起点 999 插值后仍超上限，必须被钳。
      const mid = computePanelMorphFrame(0.5, CAPSULE, SCREEN, 999, SCREEN_RADIUS);
      const halfShort: number = Math.min(
        mid!.bounds.right - mid!.bounds.left, mid!.bounds.bottom - mid!.bounds.top) / 2;
      expect(mid!.cornerRadii.topLeft <= halfShort + 0.0001).assertTrue();
    });

    it('旋转角折到半圈以内并在 0.20 前归零', 0, () => {
      // 累加到 3000 度（播放很久之后），归一化后必须落在 (-180, 180]。
      const normalized: number = normalizeMorphRotationDeg(3000);
      expect(normalized > -180 && normalized <= 180).assertTrue();
      // 3600 度是整十圈，归一化后为 0。
      expect(normalizeMorphRotationDeg(3600) === 0).assertTrue();
      expect(normalizeMorphRotationDeg(540) === 180).assertTrue();
      expect(normalizeMorphRotationDeg(-540) === 180).assertTrue();
      // 非有限值兜底为 0。
      expect(normalizeMorphRotationDeg(NaN) === 0).assertTrue();

      // 到 MORPH_ROTATION_SETTLE 时旋转必须已完全归零（早于内容淡入）。
      const settled = computeCoverMorphFrame(
        MORPH_ROTATION_SETTLE, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS, 90);
      expect(Math.abs(settled!.imageRotationDeg) < 0.0001).assertTrue();
      // 起点处旋转保留（未归一化前的角度）。
      const start = computeCoverMorphFrame(0, CAPSULE, SCREEN, CAPSULE_RADIUS, SCREEN_RADIUS, 90);
      expect(Math.abs(start!.imageRotationDeg - 90) < 0.0001).assertTrue();
    });

    it('内容遮罩窗口 0.20..0.65 且两端平台', 0, () => {
      expect(computeMorphVeil(0) === 0).assertTrue();
      expect(computeMorphVeil(MORPH_VEIL_START) === 0).assertTrue();
      expect(computeMorphVeil(MORPH_VEIL_END) === 1).assertTrue();
      expect(computeMorphVeil(1) === 1).assertTrue();
      // 窗口内单调递增。
      const mid: number = computeMorphVeil(0.425);
      expect(mid > 0 && mid < 1).assertTrue();
      expect(Math.abs(mid - 0.5) < 0.001).assertTrue();
      // 收起方向对称可用（进度越小越透明）。
      expect(computeMorphVeil(0.1) < computeMorphVeil(0.5)).assertTrue();
    });

    it('面板材质交接 0..0.15，胶囊封面与之互补', 0, () => {
      expect(computeMorphFaceBlend(0) === 0).assertTrue();
      expect(computeMorphFaceBlend(0.15) === 1).assertTrue();
      expect(computeMorphFaceBlend(1) === 1).assertTrue();
      // 面板 alpha 与胶囊封面 alpha 相加恒为 1（同一曲线互补，交接连续）。
      for (const p of [0, 0.05, 0.1, 0.2, 0.5, 1]) {
        const sum: number = computeMorphPanelAlpha(p) + computeCapsuleCoverAlpha(p);
        expect(Math.abs(sum - 1) < 0.0001).assertTrue();
      }
      // 飞行封面：两端不画，中间画。
      expect(computeMorphFlyingCoverAlpha(0, true) === 0).assertTrue();
      expect(computeMorphFlyingCoverAlpha(1, true) === 0).assertTrue();
      expect(computeMorphFlyingCoverAlpha(0.5, true) === 1).assertTrue();
      expect(computeMorphFlyingCoverAlpha(0.5, false) < 1).assertTrue();
    });

    it('端点未测量时返回 undefined，不虚构坐标', 0, () => {
      expect(morphRectIsEmpty(EMPTY_MORPH_RECT)).assertTrue();
      expect(computePanelMorphFrame(0.5, EMPTY_MORPH_RECT, SCREEN, 0, 0) === undefined).assertTrue();
      expect(computePanelMorphFrame(0.5, CAPSULE, EMPTY_MORPH_RECT, 0, 0) === undefined).assertTrue();
      expect(computeCoverMorphFrame(0.5, EMPTY_MORPH_RECT, SCREEN, 0, 0) === undefined).assertTrue();
      // 退化矩形（宽或高为 0）同样算空。
      const flat: MorphRect = { left: 10, top: 10, right: 10, bottom: 100 };
      expect(morphRectIsEmpty(flat)).assertTrue();
    });

    it('结算速度钳制与预测返回进度', 0, () => {
      // 距离越近允许的速度越小，避免甩动越过端点后切换封面。
      const far: number = computeMorphSettleVelocity(0, 1, 100);
      const near: number = computeMorphSettleVelocity(0.99, 1, 100);
      expect(far > near).assertTrue();
      // 上限 3。
      expect(computeMorphSettleVelocity(0, 1, 100) === 3).assertTrue();
      // 负向对称。
      expect(computeMorphSettleVelocity(1, 0, -100) === -3).assertTrue();

      // 预测返回只预览部分收起（最多 45%），确认后才走完剩余。
      expect(computePredictiveMorphProgress(1, 0) === 1).assertTrue();
      expect(Math.abs(computePredictiveMorphProgress(1, 1) - 0.55) < 0.0001).assertTrue();
      expect(computePredictiveMorphProgress(0.5, 1) > 0).assertTrue();
      // 越界输入被钳制。
      expect(computePredictiveMorphProgress(2, 2) === 0.55).assertTrue();
      expect(computePredictiveMorphProgress(-1, 0) === 0).assertTrue();
    });

    it('两条缓动曲线与 smoothstep 的形状符合设计', 0, () => {
      // 位置曲线先快后慢：0.5 处已走完 0.75。
      expect(Math.abs(morphPositionEase(0.5) - 0.75) < 0.0001).assertTrue();
      // 尺寸曲线先慢后快：0.5 处只走完 0.25。
      expect(Math.abs(morphSizeEase(0.5) - 0.25) < 0.0001).assertTrue();
      // 两端导数为零。
      expect(smoothstep(0) === 0).assertTrue();
      expect(smoothstep(1) === 1).assertTrue();
      expect(Math.abs(smoothstep(0.5) - 0.5) < 0.0001).assertTrue();
      // 越界钳制。
      expect(smoothstep(-1) === 0).assertTrue();
      expect(smoothstep(2) === 1).assertTrue();
      // 四角同值构造。
      const r = allCornerRadii(12);
      expect(r.topLeft === 12 && r.bottomLeft === 12).assertTrue();
    });
  });
}
