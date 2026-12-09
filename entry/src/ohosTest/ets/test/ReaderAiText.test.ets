import { describe, beforeAll, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { setAppContext } from '../../../main/ets/di/AppContext';
import {
  AI_REWRITE_REFERENCE_EXCERPT_CHARS,
  AI_REWRITE_REFERENCE_MAX_EXCERPTS,
  AiReferenceChapter,
  aiErrorMessage,
  buildAiRewriteDefaultPresets,
  buildAiRewriteInstruction,
  buildAiRewriteReferenceContext,
  buildSelectionContext,
  extractAiRewriteReferenceExcerpt,
  extractAiRewriteReferenceTerms,
  findClosestOccurrence,
  normalizeAiReplacementText,
  trimAiRewriteReferenceExcerpt
} from '../../../main/ets/ai/ReadAiTextSupport';
import { parseCleanReplacement } from '../../../main/ets/domain/usecase/CleanSelectedTextUseCase';

/**
 * F-57 划词净化 / 划词改写的纯函数单测。
 *
 * 被测函数大部分是「字符串进、字符串出」的纯逻辑，不碰 RDB、不碰 UI、不碰 Context，
 * 所以能在 ohosTest 里直接跑。每条断言的期望值都对着上游
 * `ui/book/read/ReadAiDelegate.kt` 与 `domain/usecase/CleanSelectedTextUseCase.kt` 算过，
 * 注释里写了上游出处。
 *
 * 例外是改写预设那组：批11b 把三条默认预设从模块级常量改成了函数
 * （常量在 import 期求值会早于 `setAppContext`，取资源直接抛「AppContext 尚未初始化」），
 * 现在调用 `buildAiRewriteDefaultPresets()` 时才读 `Strings`，所以那组要先备好上下文。
 */
export default function readerAiTextTest(): void {
  describe('ReadAiTextSupport 选区上下文', () => {
    it('命中点前后各取 1000 字', 0, () => {
      // 上游 buildSelectionContext：content.substring((start - AI_TEXT_CONTEXT_CHARS).coerceAtLeast(0), start)
      const content = '前'.repeat(1500) + '命中' + '后'.repeat(1500);
      const result = buildSelectionContext(content, '命中', 1500);
      expect(result.contextBefore.length).assertEqual(1000);
      expect(result.contextAfter.length).assertEqual(1000);
      expect(result.contextBefore).assertEqual('前'.repeat(1000));
      expect(result.contextAfter).assertEqual('后'.repeat(1000));
    });

    it('选区靠近正文开头时上下文不满 1000 字也不越界', 0, () => {
      const content = '开头命中后文';
      const result = buildSelectionContext(content, '命中', 2);
      expect(result.contextBefore).assertEqual('开头');
      expect(result.contextAfter).assertEqual('后文');
    });

    it('正文里找不到选区时给空串对', 0, () => {
      // 上游 `if (start < 0) return "" to ""`：宁可不带上下文，也不带错的上下文。
      const result = buildSelectionContext('这是正文', '不存在的词', 0);
      expect(result.contextBefore).assertEqual('');
      expect(result.contextAfter).assertEqual('');
    });

    it('全空白正文当作没有上下文', 0, () => {
      // 上游 `if (content.isBlank()) return "" to ""`
      const result = buildSelectionContext('   ', '任何', 0);
      expect(result.contextBefore).assertEqual('');
      expect(result.contextAfter).assertEqual('');
    });

    it('多次出现时取离近似位置最近的那次', 0, () => {
      // '甲命中乙命中丙命中丁'：三次出现分别在下标 1、4、7
      const content = '甲命中乙命中丙命中丁';
      expect(findClosestOccurrence(content, '命中', 7)).assertEqual(7);
      expect(findClosestOccurrence(content, '命中', 4)).assertEqual(4);
      expect(findClosestOccurrence(content, '命中', 0)).assertEqual(1);
    });

    it('等距时取先出现的那次', 0, () => {
      // '命中xxxx命中'：两次出现在下标 0 与 6，近似位置 3 时距离都是 3。
      // 上游用严格小于 `<` 比较距离，等距保留先出现的。
      const content = '命中xxxx命中';
      expect(findClosestOccurrence(content, '命中', 3)).assertEqual(0);
    });

    it('一次都找不到返回 -1', 0, () => {
      expect(findClosestOccurrence('无关正文', '目标', 0)).assertEqual(-1);
    });
  });

  describe('ReadAiTextSupport 正文归一化', () => {
    it('逐行去掉段首缩进再 trim，最后整体 trim', 0, () => {
      // 上游 normalizeAiReplacementText：lines().joinToString("\n") { it.removePrefix(indent).trim() }.trim()
      const text = '　　第一段  \n　　第二段\n\n　　第三段';
      expect(normalizeAiReplacementText(text, '　　')).assertEqual('第一段\n第二段\n\n第三段');
    });

    it('缩进为空串时只做 trim，不误删正文空格', 0, () => {
      const text = '  保留内部空格  \n  第二行  ';
      expect(normalizeAiReplacementText(text, '')).assertEqual('保留内部空格\n第二行');
    });

    it('CRLF 换行同样按行归一化', 0, () => {
      const text = '　　甲\r\n　　乙';
      expect(normalizeAiReplacementText(text, '　　')).assertEqual('甲\n乙');
    });

    it('缩进被 trim 一并吃掉，不残留全角空格', 0, () => {
      // removePrefix 只去一次，剩下的全角空格由 trim 收尾 —— 上游 Kotlin 的
      // `Char.isWhitespace()` 对 U+3000 同样返回 true，行为一致。
      const text = '　　　　双层';
      expect(normalizeAiReplacementText(text, '　　')).assertEqual('双层');
    });
  });

  describe('ReadAiTextSupport 改写要求拼接', () => {
    it('临时要求为空时原样返回预设要求', 0, () => {
      expect(buildAiRewriteInstruction('润色', '   ')).assertEqual('润色');
      expect(buildAiRewriteInstruction('润色', '')).assertEqual('润色');
    });

    it('临时要求非空时追加到预设之后并带一句说明', 0, () => {
      // 上游拼的是 "\n\nTemporary instruction for this rewrite only:\n"
      const result = buildAiRewriteInstruction('润色', '更口语');
      expect(result).assertEqual('润色\n\nTemporary instruction for this rewrite only:\n更口语');
    });
  });

  describe('ReadAiTextSupport 参考词提取', () => {
    it('从说话动作里抽人名', 0, () => {
      // 上游正则 ([\u4e00-\u9fa5]{2,4})(?:说|问|道|喊|叫|笑|答|叹|想|看|望|皱眉|点头|摇头)
      // 贪婪量词先试 4 字再回溯，所以「张三说道」命中的 group(1) 是「张三说」而不是「张三」——
      // Kotlin 的 Regex 与 JS 的回溯顺序一致，这里刻意锁住这个行为。
      const terms = extractAiRewriteReferenceTerms('张三说道：走吧。');
      expect(terms.length > 0).assertTrue();
      expect(terms[0]).assertEqual('张三说');
    });

    it('抽拉丁专名', 0, () => {
      // 上游正则 \b[A-Z][A-Za-z]{2,}\b
      const terms = extractAiRewriteReferenceTerms('他遇见了 Alice。');
      expect(terms.includes('Alice')).assertTrue();
    });

    it('停用词被过滤', 0, () => {
      // 「自己」「突然」都在上游 stopWords 里，不能当成参考词
      const terms = extractAiRewriteReferenceTerms('自己突然说道');
      expect(terms.includes('自己')).assertFalse();
      expect(terms.includes('突然')).assertFalse();
    });

    it('单字不进入候选', 0, () => {
      const terms = extractAiRewriteReferenceTerms('王说道');
      expect(terms.includes('王')).assertFalse();
    });

    it('按出现次数降序，次数相同按词升序', 0, () => {
      // 「李四说道」→ 李四说、「王五问道」→ 王五问、「李四又道」→ 李四又；
      // 「李四」的两个变体各 1 次，次数打平时按词条升序，李四又 < 李四说 < 王五问。
      const terms = extractAiRewriteReferenceTerms('李四说道。王五问道。李四又道。');
      expect(terms.length).assertEqual(3);
      expect(terms[0]).assertEqual('李四又');
      expect(terms[1]).assertEqual('李四说');
      expect(terms[2]).assertEqual('王五问');
    });

    it('最多返回 6 个词', 0, () => {
      const text = '甲甲说道。乙乙说道。丙丙说道。丁丁说道。戊戊说道。己己说道。庚庚说道。辛辛说道。';
      const terms = extractAiRewriteReferenceTerms(text);
      expect(terms.length <= 6).assertTrue();
    });

    it('没有可抽的词时返回空数组', 0, () => {
      expect(extractAiRewriteReferenceTerms('   ').length).assertEqual(0);
    });
  });

  describe('ReadAiTextSupport 参考摘录', () => {
    it('取命中段前后各一段', 0, () => {
      // 上游：start = (paragraphIndex - 1).coerceAtLeast(0)、end = (paragraphIndex + 2)
      const content = '第一段\n第二段\n第三段命中\n第四段\n第五段';
      const excerpt = extractAiRewriteReferenceExcerpt(content, '第三段');
      expect(excerpt).assertEqual('第二段\n第三段命中\n第四段');
    });

    it('命中在首段时不越界', 0, () => {
      const content = '首段命中\n第二段';
      expect(extractAiRewriteReferenceExcerpt(content, '首段')).assertEqual('首段命中\n第二段');
    });

    it('空行被丢弃后再拼', 0, () => {
      const content = '第一段\n\n\n第二段命中\n\n第三段';
      expect(extractAiRewriteReferenceExcerpt(content, '第二段')).assertEqual('第一段\n第二段命中\n第三段');
    });

    it('超长时以命中点为心取 600 字', 0, () => {
      const content = '甲'.repeat(1000) + '命中' + '乙'.repeat(1000);
      const trimmed = trimAiRewriteReferenceExcerpt(content, '命中');
      expect(trimmed.length <= AI_REWRITE_REFERENCE_EXCERPT_CHARS).assertTrue();
      expect(trimmed.includes('命中')).assertTrue();
    });

    it('找不到命中词时当作命中在开头', 0, () => {
      // 上游 `text.indexOf(term).takeIf { it >= 0 } ?: 0`
      const content = '甲'.repeat(1000);
      const trimmed = trimAiRewriteReferenceExcerpt(content, '不存在');
      expect(trimmed.length).assertEqual(AI_REWRITE_REFERENCE_EXCERPT_CHARS);
    });

    it('短文本原样返回并 trim', 0, () => {
      expect(trimAiRewriteReferenceExcerpt('  短文  ', '文')).assertEqual('短文');
    });
  });

  describe('ReadAiTextSupport 参考章节召回', () => {
    it('按章距由近到远取，凑够 6 段就停', 0, () => {
      const chapters: AiReferenceChapter[] = [
        { chapterIndex: 5, chapterTitle: '第五章', content: '张三说道。' },
        { chapterIndex: 1, chapterTitle: '第一章', content: '张三说道。' },
        { chapterIndex: 3, chapterTitle: '第三章', content: '张三说道。' }
      ];
      // 当前在第 2 章：章距 1(第1章)、1(第3章)、3(第5章)
      const result = buildAiRewriteReferenceContext('张三说道', 2, chapters);
      expect(result.count).assertEqual(3);
      // 章距相同按章号升序 → 第1章在前
      expect(result.text.indexOf('Chapter 2')).assertEqual(0);
    });

    it('排除当前章', 0, () => {
      const chapters: AiReferenceChapter[] = [
        { chapterIndex: 2, chapterTitle: '本章', content: '张三说道。' },
        { chapterIndex: 3, chapterTitle: '下一章', content: '张三说道。' }
      ];
      const result = buildAiRewriteReferenceContext('张三说道', 2, chapters);
      expect(result.count).assertEqual(1);
      // 上游拼的是 "Chapter " + (chapter.index + 1)：章号 3 显示成 Chapter 4（1 基）。
      expect(result.text.includes('Chapter 4')).assertTrue();
      expect(result.text.includes('Chapter 3')).assertFalse();
    });

    it('正文里没有命中词时返回空', 0, () => {
      const chapters: AiReferenceChapter[] = [
        { chapterIndex: 1, chapterTitle: '第一章', content: '完全无关的内容。' }
      ];
      const result = buildAiRewriteReferenceContext('张三说道', 2, chapters);
      expect(result.count).assertEqual(0);
      expect(result.text).assertEqual('');
    });

    it('抽不出词时直接返回空，不扫章节', 0, () => {
      const chapters: AiReferenceChapter[] = [
        { chapterIndex: 1, chapterTitle: '第一章', content: '任意内容' }
      ];
      const result = buildAiRewriteReferenceContext('   ', 2, chapters);
      expect(result.count).assertEqual(0);
    });

    it('摘录之间用 --- 分隔', 0, () => {
      const chapters: AiReferenceChapter[] = [
        { chapterIndex: 1, chapterTitle: '第一章', content: '张三说道。' },
        { chapterIndex: 3, chapterTitle: '第三章', content: '张三说道。' }
      ];
      const result = buildAiRewriteReferenceContext('张三说道', 2, chapters);
      expect(result.text.includes('\n\n---\n\n')).assertTrue();
    });

    it('段数上限是 6', 0, () => {
      const chapters: AiReferenceChapter[] = [];
      for (let index = 1; index <= 12; index++) {
        chapters.push({ chapterIndex: index, chapterTitle: '第' + index + '章', content: '张三说道。' });
      }
      const result = buildAiRewriteReferenceContext('张三说道', 0, chapters);
      expect(result.count).assertEqual(AI_REWRITE_REFERENCE_MAX_EXCERPTS);
    });
  });

  describe('ReadAiTextSupport 改写预设与错误文案', () => {
    beforeAll(async () => {
      // 批11b 后三条默认预设改由函数取值，`Strings.get` 需要应用上下文。
      // 正常运行时 EntryAbility.onCreate 已经设过；测试进程里补一次，不依赖启动顺序。
      const delegator = abilityDelegatorRegistry.getAbilityDelegator();
      await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
      await new Promise<void>((resolve: () => void): void => {
        setTimeout(resolve, 3000);
      });
      const ability = await delegator.getCurrentTopAbility();
      setAppContext(ability.context as Context);
    });

    it('三条内置默认预设的 id 与名称照抄上游', 0, () => {
      // 上游 values-zh-rCN/strings.xml:2333-2338
      const presets = buildAiRewriteDefaultPresets();
      expect(presets.length).assertEqual(3);
      expect(presets[0].id).assertEqual('default_polish');
      expect(presets[0].name).assertEqual('润色文风');
      expect(presets[1].id).assertEqual('default_concise');
      expect(presets[1].name).assertEqual('精简段落');
      expect(presets[2].id).assertEqual('default_dialogue');
      expect(presets[2].name).assertEqual('口语自然');
    });

    it('未配置模型错误翻成中文提示', 0, () => {
      // 上游 aiErrorMessage：message 含 "No AI model configured"（忽略大小写）→ ai_model_not_configured
      expect(aiErrorMessage(new Error('No AI model configured for task'))).assertEqual('未配置模型');
      expect(aiErrorMessage(new Error('no ai model configured'))).assertEqual('未配置模型');
    });

    it('其它错误原样透出', 0, () => {
      expect(aiErrorMessage(new Error('网络超时'))).assertEqual('网络超时');
    });
  });

  describe('CleanSelectedTextUseCase 结果解析', () => {
    it('取 replacement 字段', 0, () => {
      expect(parseCleanReplacement('{"replacement":"净化后的文字"}')).assertEqual('净化后的文字');
    });

    it('去掉 ``` 围栏', 0, () => {
      // 上游：先去 ```json 那行，再截到最后一个 ``` 之前
      const raw = '```json\n{"replacement":"围栏内"}\n```';
      expect(parseCleanReplacement(raw)).assertEqual('围栏内');
    });

    it('前后有闲话时取第一个 { 到最后一个 }', 0, () => {
      const raw = '好的，结果如下：{"replacement":"夹在中间"} 以上。';
      expect(parseCleanReplacement(raw)).assertEqual('夹在中间');
    });

    it('replacement 不是字符串时抛错', 0, () => {
      // 上游 require(isJsonPrimitive && isString) { "AI returned an invalid replacement" }
      let message = '';
      try {
        parseCleanReplacement('{"replacement":123}');
      } catch (error) {
        message = (error as Error).message;
      }
      expect(message).assertEqual('AI returned an invalid replacement');
    });

    it('没有 JSON 对象时抛错', 0, () => {
      let message = '';
      try {
        parseCleanReplacement('纯文本没有大括号');
      } catch (error) {
        message = (error as Error).message;
      }
      expect(message).assertEqual('AI returned an invalid replacement');
    });

    it('replacement 为空串时返回空串（调用方据此判删除）', 0, () => {
      // 上游 saveReplacement 里空 replacement 走 TextProcessAction.delete()
      expect(parseCleanReplacement('{"replacement":""}')).assertEqual('');
    });
  });
}
