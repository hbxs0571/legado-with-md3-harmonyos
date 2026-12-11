/**
 * 朗读角色（选项加载/气泡样式）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { AppLog } from '../../../lib/AppLog';
import { BgmSceneStore } from '../../cast/BgmSceneStore';
import { Book } from '../../../model/Book';
import { CastBubbleStyle, CastProfileEntry, LocalReaderCastOptions } from '../../cast/CastLineLayout';
import { CastCapsuleStyleStore } from '../../cast/CastCapsuleStyleStore';
import { CastMarkers } from '../../cast/CastMarkers';
import { ReadAloudSettingsSnapshot } from '../../../data/repository/ReadAloudSettingsRepository';
import { ReaderHighlightRule } from '../../../model/ReaderHighlightRule';
import { ReaderPaginationController } from '../page/ReaderPaginationController.ets';
import { appContainer } from '../../../di/AppContainer';
import { parseCastBubbleRule } from '../../../data/model/CastBubbleRuleParser';
import { ruleMatchesConfig } from '../../../data/model/ReaderHighlightRuleEngine';
import { settings } from '@kit.BasicServicesKit';

/**
 * 某一章的角色演出取数结果。
 *
 * 上游把这三样并进 `ReaderChapterInput`（`ReaderChapterInput.kt` 的 `castRenderHash`），
 * 每个章输入自带自己的一份；本地没有章输入对象，用一个轻量结构在按章取数时搬运。
 */
class ReaderCastResolution {
  chapterIndex: number = -1;
  labels: Map<number, string> = new Map<number, string>();
  scenes: Map<number, [string, string]> = new Map<number, [string, string]>();
  options: LocalReaderCastOptions = new LocalReaderCastOptions();
}

/** ReaderCastController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderCastHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBgmScenes(): Map<number, [string, string]>;
  setBgmScenes(next: Map<number, [string, string]>): void;
  getBook(): Book;
  getCastLabels(): Map<number, string>;
  setCastLabels(next: Map<number, string>): void;
  getCastOptions(): LocalReaderCastOptions;
  setCastOptions(next: LocalReaderCastOptions): void;
  getCastStyleSignature(): number;
  setCastStyleSignature(next: number): void;
  getCurrentConfigName(): string;
  getReadAloudCapsuleSettings(): ReadAloudSettingsSnapshot;
  getReaderPaginationControllerLogic(): ReaderPaginationController;
  setReaderPaginationControllerLogic(next: ReaderPaginationController): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  getChapterIndex(): number;
}

/** 朗读角色（选项加载/气泡样式） 逻辑。构造时接管宿主引用。 */
export class ReaderCastController {
  private host: ReaderCastHost;

  constructor(host: ReaderCastHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get bgmScenes(): Map<number, [string, string]> {
    return this.host.getBgmScenes();
  }

  set bgmScenes(next: Map<number, [string, string]>) {
    this.host.setBgmScenes(next);
  }

  get book(): Book {
    return this.host.getBook();
  }

  get castLabels(): Map<number, string> {
    return this.host.getCastLabels();
  }

  set castLabels(next: Map<number, string>) {
    this.host.setCastLabels(next);
  }

  get castOptions(): LocalReaderCastOptions {
    return this.host.getCastOptions();
  }

  set castOptions(next: LocalReaderCastOptions) {
    this.host.setCastOptions(next);
  }

  get castStyleSignature(): number {
    return this.host.getCastStyleSignature();
  }

  set castStyleSignature(next: number) {
    this.host.setCastStyleSignature(next);
  }

  get currentConfigName(): string {
    return this.host.getCurrentConfigName();
  }

  get readAloudCapsuleSettings(): ReadAloudSettingsSnapshot {
    return this.host.getReadAloudCapsuleSettings();
  }

  get readerPaginationControllerLogic(): ReaderPaginationController {
    return this.host.getReaderPaginationControllerLogic();
  }

  set readerPaginationControllerLogic(next: ReaderPaginationController) {
    this.host.setReaderPaginationControllerLogic(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 取某一章的引号标签、配乐标记与角色配置。
   *
   * 抽成按章参数化是为了邻章页也用同一份口径：上游 `ReaderChapterInputWindow`
   * 的 previous/current/next 三章各自带自己的 `castLabels`（`ReadBook.kt:529`
   * 在 `parse` 之前就按章取好），邻章页因此也带胶囊；本地若只给当前章取，
   * 换章替换页表时胶囊会整屏消失一帧。
   */
  async fetchReaderCastOptions(chapterIndex: number, multiRoleCast: boolean,
    bgmAssign: boolean): Promise<ReaderCastResolution | undefined> {
    const context = this.getUIContext().getHostContext();
    const bookUrl = this.book.contentPath ?? '';
    if (context === undefined || bookUrl.length === 0) { return undefined; }
    const labels = new Map<number, string>();
    const scenes = new Map<number, [string, string]>();
    const options = new LocalReaderCastOptions();
    // 上游把「整条胶囊通道」的开关放在 `ReaderCastOptions.enabled`，bgm 与角色共用它
    // （`LegacyReaderChapterPaginator.kt:176` 用 enabled 决定 castTracker，bgm 宽度独立算）。
    options.enabled = multiRoleCast || bgmAssign;
    if (multiRoleCast) {
      try {
        await CastCapsuleStyleStore.load(context);
        const rows = await appContainer().chapterRoleAssignment.getForChapter(context, bookUrl, chapterIndex);
        for (let index = 0; index < rows.length; index++) {
          const row = rows[index];
          if (row === undefined || row.characterId.length === 0 || row.characterName.length === 0) {
            continue;
          }
          const marker = CastMarkers.markerText(row.characterName, row.voicePoolLabel);
          if (marker !== undefined) { labels.set(row.quoteOrdinal, marker); }
        }
        const characters = await appContainer().castCharacter.getByBook(context, bookUrl);
        for (let index = 0; index < characters.length; index++) {
          const character = characters[index];
          if (character === undefined) { continue; }
          if (character.voiceEffect.length > 0) {
            options.characterEffects.set(character.name, character.voiceEffect);
          }
          // 角色气泡：上游 `CastRenderOptions.kt:88-94` 把 `bubbleRuleJson` 解成一条只填了
          // 气泡栏的 HighlightRule，再按当前排版名过滤（`appliesToCurrentConfig()`），
          // 最后经 `LegacyReaderStyleRangeMapper.styleOf()` 换算成渲染样式。
          if (character.bubbleRuleJson.length > 0) {
            const rule = parseCastBubbleRule(character.bubbleRuleJson);
            if (rule !== undefined && ruleMatchesConfig(rule, this.currentConfigName)) {
              const bubble = this.buildCastBubbleStyle(rule);
              if (bubble !== undefined) {
                options.bubbles.set(character.name, bubble);
              }
            }
          }
        }
        const profiles = await appContainer().bookKnowledge.getCharacterProfiles(context, bookUrl, 500);
        for (let index = 0; index < profiles.length; index++) {
          const profile = profiles[index];
          if (profile === undefined) { continue; }
          options.profiles.set(profile.name, new CastProfileEntry(profile.id, profile.avatarUri ?? ''));
        }
      } catch (error) {
        AppLog.put(`读取角色演出配置失败：${error}`);
      }
    }
    if (bgmAssign) {
      try {
        const marks = await appContainer().bgmScene.getChapter(context, bookUrl, chapterIndex);
        for (let index = 0; index < marks.length; index++) {
          const mark = marks[index];
          if (mark === undefined || !mark.enabled || mark.poolName.length === 0) { continue; }
          scenes.set(mark.paragraphOrdinal, [mark.poolName, mark.trackName]);
        }
      } catch (error) {
        AppLog.put(`读取配乐标记失败：${error}`);
      }
    }
    const resolved = new ReaderCastResolution();
    resolved.chapterIndex = chapterIndex;
    resolved.labels = labels;
    resolved.scenes = scenes;
    resolved.options = options;
    return resolved;
  }

  /**
   * 角色演出：读出本章的引号标签、配乐标记、头像与变声配置。
   *
   * 三个来源逐一对齐上游：
   * - `CastAssignmentStore.labelsForChapter`（`CastAssignmentStore.kt:31-43`）：
   *   只取 `characterId` / `characterName` 都非空的行，用 `CastMarkers.markerText`
   *   拼成注入文本，键是章内引号序号；
   * - `BgmSceneStore.labelsForChapter`（`BgmSceneStore.kt:96-108`）：
   *   只取 `enabled` 且池名非空的行，键是正文段落序号；
   * - `CastRenderOptions.load`（`CastRenderOptions.kt:46-80`）：
   *   角色头像取知识库人物档案的 `avatarUri`，变声标记取 `cast_characters.voiceEffect`。
   *
   * 开关是朗读设置的 `multiRoleCast` / `bgmAssign`（上游 `ReadConfig.kt:109-110`）。
   */
  async loadReaderCastOptions(): Promise<void> {
    const settings = this.readAloudCapsuleSettings;
    const multiRoleCast = settings.multiRoleCast === true;
    const bgmAssign = settings.bgmAssign === true;
    if (!multiRoleCast && !bgmAssign) {
      this.castLabels = new Map<number, string>();
      this.bgmScenes = new Map<number, [string, string]>();
      this.castOptions = new LocalReaderCastOptions();
      return;
    }
    const resolved = await this.fetchReaderCastOptions(this.getChapterIndex(), multiRoleCast, bgmAssign);
    if (resolved === undefined) { return; }
    // 取数是异步的，返回时可能已经换章：章号变了就丢掉，别把上一章的标签贴到新章上。
    if (resolved.chapterIndex !== this.getChapterIndex()) { return; }
    const castChanged = this.castOptions.enabled !== resolved.options.enabled ||
      this.castLabels.size !== resolved.labels.size || this.bgmScenes.size !== resolved.scenes.size;
    this.castLabels = resolved.labels;
    this.bgmScenes = resolved.scenes;
    this.castOptions = resolved.options;
    this.castStyleSignature = CastCapsuleStyleStore.signature;
    // 标签到位时首屏往往已经按「没有胶囊」排完了：规模一变就得重排一次，
    // 否则开关刚打开时要等到下一次换章才看得见胶囊（上游取标签在 parse 之前，
    // 本地是异步取，只能靠这一次补排）。
    if (castChanged) { this.readerPaginationControllerLogic.rebuildReaderPages(); }
  }

  /**
   * 把一条气泡规则换算成排版/绘制用的样式。
   *
   * 对齐上游 `LegacyReaderStyleRangeMapper.styleOf()`（`:214-217`）→
   * `HighlightRule.toReaderStyle()`（`:332-380`）：dp→px 的换算在平台层做，
   * core 层只吃换算好的值。返回 undefined 表示这条规则什么都没配（画出来也没区别）。
   */
  buildCastBubbleStyle(rule: ReaderHighlightRule): CastBubbleStyle | undefined {
    const uiContext = this.getUIContext();
    const vpScale = uiContext.vp2px(1);
    const spScale = uiContext.fp2px(1);
    const bubble = new CastBubbleStyle();
    bubble.backgroundArgb = rule.bgColor ?? 0;
    bubble.backgroundImage = rule.bgImage ?? '';
    bubble.backgroundImageFit = rule.bgImageFit ?? 0;
    bubble.backgroundImageScale = rule.bgImageScale ?? 1;
    bubble.ninePatchLeft = rule.npLeft ?? 0.1;
    bubble.ninePatchRight = rule.npRight ?? 0.1;
    bubble.ninePatchTop = rule.npTop ?? 0.1;
    bubble.ninePatchBottom = rule.npBottom ?? 0.1;
    bubble.lengthOffsetLeftPx = (rule.bgLengthOffsetLeft ?? 0) * vpScale;
    bubble.lengthOffsetRightPx = (rule.bgLengthOffsetRight ?? 0) * vpScale;
    bubble.colorArgb = rule.textColor ?? 0;
    // 边框三件套是一个整体：颜色没给，粗细与圆角就不单独存在。
    bubble.borderColorArgb = rule.borderColor ?? 0;
    if (bubble.borderColorArgb !== 0) {
      bubble.borderWidthPx = (rule.borderWidth ?? 1) * vpScale;
      bubble.borderRadiusPx = (rule.borderRadius ?? 4) * vpScale;
    }
    bubble.underlineMode = rule.underlineMode ?? 0;
    bubble.underlineColorArgb = rule.underlineColor ?? rule.textColor ?? 0;
    bubble.underlineWidthVp = rule.underlineWidth ?? 0;
    bubble.underlineOffsetVp = rule.underlineOffset ?? 0;
    bubble.fontPath = rule.fontPath ?? '';
    // 上游把 400 当「不覆盖」：它是 View 读者的持久化默认值。
    bubble.fontWeight = rule.fontWeight ?? 400;
    // 斜体三态：上游是 `italic: Boolean?`，null 表示不覆盖；本地用 0/1/-1 承载。
    if (rule.isItalic === true) {
      bubble.italicOverride = 1;
    } else if (rule.isItalic === false) {
      bubble.italicOverride = -1;
    } else {
      bubble.italicOverride = 0;
    }
    bubble.fontSizeOffsetPx = Math.round((rule.fontSizeOffset ?? 0) * spScale);
    bubble.matchSpacingBeforePx = Math.max(0, rule.letterSpacingBefore ?? 0) * vpScale;
    bubble.matchSpacingAfterPx = Math.max(0, rule.letterSpacingAfter ?? 0) * vpScale;
    bubble.linePadTopPx = Math.max(0, rule.lineSpacingTop ?? 0) * vpScale;
    bubble.linePadBottomPx = Math.max(0, rule.lineSpacingBottom ?? 0) * vpScale;
    const hasPaint = bubble.backgroundArgb !== 0 || bubble.backgroundImage.length > 0 ||
      bubble.colorArgb !== 0 || bubble.borderColorArgb !== 0 || bubble.underlineMode !== 0;
    const hasMetrics = bubble.matchSpacingBeforePx > 0 || bubble.matchSpacingAfterPx > 0 ||
      bubble.linePadTopPx > 0 || bubble.linePadBottomPx > 0 || bubble.fontSizeOffsetPx !== 0;
    if (!hasPaint && !hasMetrics) {
      return undefined;
    }
    return bubble;
  }
}
