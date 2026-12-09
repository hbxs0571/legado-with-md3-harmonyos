import { Book, BookChapter, displayIntroOf } from '../../model/Book';
import {
  AiArtifact, AiMemory, AiToolCall, AiToolDefinition, AiToolResult, AI_ARTIFACT_STATUS_SUCCESS
} from '../../model/AiAssistant';
import { ReadRecordDetail, ReadRecordSummary } from '../../model/ReadRecord';
import { ReaderBookmark } from '../../model/ReaderBookmark';
import { BookRepository } from './BookRepository';
import { BookGroupRepository } from './BookGroupRepository';
import {
  BookKnowledgeRepository, BookCharacterEvent, BookCharacterProfile, BookCharacterRelation,
  BookKnowledgeEntry, BookOutlineNode, BK_STATUS_ACTIVE, BK_SOURCE_AI
} from './BookKnowledgeRepository';
import { ReaderBookmarkRepository } from './ReaderBookmarkRepository';
import { ReadRecordRepository } from './ReadRecordRepository';
import {
  PrivateAccessRepository, isPrivateBook, PRIVATE_STORE_GRANTED_BOOK_KEYS, PRIVATE_STORE_GRANTED_GROUP_IDS
} from './PrivateAccessRepository';
import { AiRepository } from './AiRepository';
import { md5Hex32 } from '../security/BackupCrypto';

/** 需要用户确认才执行的写工具（上游 `confirmationRequiredTools`）。 */
const CONFIRMATION_REQUIRED_TOOLS: string[] = [
  'save_ai_artifact',
  'save_book_character_profile',
  'save_book_character_event',
  'save_book_character_relation',
  'save_book_knowledge_entry',
  'save_book_outline_node',
  'save_memory',
  'delete_memory'
];

/** 模型自产内容写库时的来源标记。 */
const TOOL_SOURCE_AI: string = BK_SOURCE_AI;
/** 工具产出的角色档案置信度默认值（上游写死 0.8f）。 */
const TOOL_DEFAULT_CONFIDENCE: number = 0.8;
/** `save_ai_artifact` 写死的模型档位（上游 `modelProfileId = "tool"`）。 */
const TOOL_ARTIFACT_MODEL: string = 'tool';
/** `save_ai_artifact` 未指定 taskType 时的默认值。 */
const TOOL_ARTIFACT_TASK_TYPE: string = 'ai_note';

/**
 * AI 工具仓储，逐函数对齐上游 `data/repository/AiToolRepository.kt`（1247 行、22 个工具）。
 *
 * 三条上游设计意图，本地照抄，不许简化：
 * 1. 私密守卫只写在 `resolveBook` 一处。上游注释原话：「唯一能吐正文的入口：解析出来的书
 *    必须仍然可读，否则一律按"找不到"处理。这道守卫必须在这里而不是各个工具里——工具是
 *    十来处，漏一个就漏一次正文」。书签与阅读统计只有书名+作者，走 `isReadableByAuthor`
 *    按名作者反查一次再判定。
 * 2. 私密书在未获准时一律当作**不存在**：书名、简介、目录、正文都不交给模型；返回的错误
 *    刻意与「书不存在」完全一致，不泄露「这本书是私密的」。
 * 3. 正文只读本地缓存。上游 `BookHelp.getContent` 对在线书未缓存时返回 null（工具报
 *    "Chapter content is not cached locally"），本地 `BookRepository.readChapter` 会走网络，
 *    所以这里先用 `BookRepository.isChapterCached` 把在线未缓存的章节挡掉。
 *
 * 与上游的两处必然差异（都已在方法注释里标明）：
 * - 上游 `ContentProcessor.get(...).getContent(...)` 与 `BookHelp.getContent` 是两步；本地
 *   `BookRepository.readChapter` 内部已把「取原文 + 内容处理管线」串成一步，所以只调一次。
 * - 上游 `truncated` 由「处理后长度 < 原文长度」判定；本地拿不到原文，改判「处理后长度 >
 *   上限」，两者语义等价。
 */
export class AiToolRepository {
  private readonly privateAccess: PrivateAccessRepository;
  private readonly book: BookRepository;
  private readonly bookGroup: BookGroupRepository;
  private readonly readerBookmark: ReaderBookmarkRepository;
  private readonly readRecord: ReadRecordRepository;
  private readonly ai: AiRepository;
  private readonly bookKnowledge: BookKnowledgeRepository;

  /** 构造注入：依赖由 `di/AppContainer` 装配（对齐上游 Koin `single { XxxRepository(get()) }`）。 */
  constructor(privateAccess: PrivateAccessRepository, book: BookRepository, bookGroup: BookGroupRepository, readerBookmark: ReaderBookmarkRepository, readRecord: ReadRecordRepository, ai: AiRepository, bookKnowledge: BookKnowledgeRepository) {
    this.privateAccess = privateAccess;
    this.book = book;
    this.bookGroup = bookGroup;
    this.readerBookmark = readerBookmark;
    this.readRecord = readRecord;
    this.ai = ai;
    this.bookKnowledge = bookKnowledge;
  }

  // ---------------- 工具清单 ----------------

  /** 上游 `availableTools()`：返回全部 22 个工具定义。 */
  availableTools(): AiToolDefinition[] {
    return this.buildTools();
  }

  /** 上游 `requiresConfirmation(toolName)`：八个写工具需要用户确认。 */
  requiresConfirmation(toolName: string): boolean {
    return CONFIRMATION_REQUIRED_TOOLS.indexOf(toolName) >= 0;
  }

  /**
   * 上游 `execute(call)`：按工具名分派，返回 `AiToolResult`。
   * 上游在 `Dispatchers.IO` 上执行；本地 `execute` 全异步，调用方 await 即可。
   */
  async execute(context: Context, call: AiToolCall): Promise<AiToolResult> {
    const args = this.parseArgs(call.arguments);
    let content: string = '';
    try {
      if (call.name === 'search_books') {
        content = await this.searchBooks(context, args);
      } else if (call.name === 'get_book_detail') {
        content = await this.getBookDetail(context, args);
      } else if (call.name === 'list_book_chapters') {
        content = await this.listBookChapters(context, args);
      } else if (call.name === 'get_chapter_content') {
        content = await this.getChapterContent(context, args);
      } else if (call.name === 'get_chapter_window') {
        content = await this.getChapterWindow(context, args);
      } else if (call.name === 'search_chapter_content') {
        content = await this.searchChapterContent(context, args);
      } else if (call.name === 'search_bookmarks') {
        content = await this.searchBookmarks(context, args);
      } else if (call.name === 'get_reading_stats') {
        content = await this.getReadingStats(context, args);
      } else if (call.name === 'get_ai_artifacts') {
        content = await this.getAiArtifacts(context, args);
      } else if (call.name === 'search_book_characters') {
        content = await this.searchBookCharacters(context, args);
      } else if (call.name === 'get_character_profile') {
        content = await this.getCharacterProfile(context, args);
      } else if (call.name === 'search_book_knowledge') {
        content = await this.searchBookKnowledge(context, args);
      } else if (call.name === 'get_book_outline') {
        content = await this.getBookOutline(context, args);
      } else if (call.name === 'save_ai_artifact') {
        content = await this.saveAiArtifact(context, args);
      } else if (call.name === 'save_book_character_profile') {
        content = await this.saveBookCharacterProfile(context, args);
      } else if (call.name === 'save_book_character_event') {
        content = await this.saveBookCharacterEvent(context, args);
      } else if (call.name === 'save_book_character_relation') {
        content = await this.saveBookCharacterRelation(context, args);
      } else if (call.name === 'save_book_knowledge_entry') {
        content = await this.saveBookKnowledgeEntry(context, args);
      } else if (call.name === 'save_book_outline_node') {
        content = await this.saveBookOutlineNode(context, args);
      } else if (call.name === 'save_memory') {
        content = await this.saveMemory(context, args);
      } else if (call.name === 'recall_memory') {
        content = await this.recallMemory(context, args);
      } else if (call.name === 'delete_memory') {
        content = await this.deleteMemory(context, args);
      } else {
        content = this.errorJson(`Unknown tool: ${call.name}`);
      }
    } catch (error) {
      // 上游没有这层兜底（异常直接抛给调用方）；本地加一层是为了让单个工具失败
      // 不会打断整轮对话，错误格式与工具自身的错误一致。
      content = this.errorJson(`Tool failed: ${this.errorText(error)}`);
    }
    return { callId: call.id, name: call.name, content: content };
  }

  // ---------------- 22 个工具定义 ----------------

  private buildTools(): AiToolDefinition[] {
    const tools: AiToolDefinition[] = [];

    const searchBooksProps: Record<string, Object> = {};
    searchBooksProps['query'] = this.stringSchema(
      'Search keyword. Leave empty to list recently read books.');
    searchBooksProps['limit'] = this.intSchema('Maximum number of books to return.');
    tools.push(this.def('search_books',
      'Search the local bookshelf by book title, author, or source name.',
      this.objectSchema(searchBooksProps)));

    const bookDetailProps: Record<string, Object> = {};
    bookDetailProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    bookDetailProps['bookName'] = this.stringSchema('Book title.');
    bookDetailProps['bookAuthor'] = this.stringSchema('Book author.');
    tools.push(this.def('get_book_detail',
      'Get metadata and reading progress for one book. If no identifier is given, use the last read book.',
      this.objectSchema(bookDetailProps)));

    const listChaptersProps: Record<string, Object> = {};
    listChaptersProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    listChaptersProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    listChaptersProps['bookAuthor'] = this.stringSchema('Book author.');
    listChaptersProps['query'] = this.stringSchema('Optional chapter title keyword.');
    listChaptersProps['start'] = this.intSchema('Zero-based offset for returned chapters.');
    listChaptersProps['limit'] = this.intSchema('Maximum number of chapters to return.');
    tools.push(this.def('list_book_chapters',
      'List chapter metadata for a local bookshelf book.',
      this.objectSchema(listChaptersProps)));

    const chapterContentProps: Record<string, Object> = {};
    chapterContentProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    chapterContentProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    chapterContentProps['bookAuthor'] = this.stringSchema('Book author.');
    chapterContentProps['chapterIndex'] = this.intSchema(
      'Zero-based chapter index. Defaults to current reading chapter.');
    chapterContentProps['maxChars'] = this.intSchema(
      'Maximum characters to return, capped by the app.');
    tools.push(this.def('get_chapter_content',
      'Read cached text content for a chapter. This never downloads network content.',
      this.objectSchema(chapterContentProps)));

    const chapterWindowProps: Record<string, Object> = {};
    chapterWindowProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    chapterWindowProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    chapterWindowProps['bookAuthor'] = this.stringSchema('Book author.');
    chapterWindowProps['chapterIndex'] = this.intSchema(
      'Zero-based center chapter index. Defaults to current reading chapter.');
    chapterWindowProps['before'] = this.intSchema(
      'How many previous chapters to include, capped by the app.');
    chapterWindowProps['after'] = this.intSchema(
      'How many following chapters to include, capped by the app.');
    chapterWindowProps['maxCharsPerChapter'] = this.intSchema(
      'Maximum characters to return per chapter, capped by the app.');
    tools.push(this.def('get_chapter_window',
      'Read cached text for a chapter and its neighboring chapters in one call. ' +
        'Useful for continuity checks before rewriting or summarizing. ' +
        'This never downloads network content.',
      this.objectSchema(chapterWindowProps)));

    const searchContentProps: Record<string, Object> = {};
    searchContentProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    searchContentProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    searchContentProps['bookAuthor'] = this.stringSchema('Book author.');
    searchContentProps['query'] = this.stringSchema(
      'Character name, plot keyword, place, or phrase to search in cached chapter text.');
    searchContentProps['aroundChapterIndex'] = this.intSchema(
      'Prefer matches closest to this zero-based chapter index. Defaults to current reading chapter.');
    searchContentProps['limit'] = this.intSchema(
      'Maximum number of matching chapters to return.');
    searchContentProps['maxChars'] = this.intSchema(
      'Maximum excerpt characters per match, capped by the app.');
    tools.push(this.def('search_chapter_content',
      'Search cached chapter text in a local bookshelf book by character name, plot keyword, place, or phrase. ' +
        'This never downloads network content.',
      this.objectSchema(searchContentProps)));

    const bookmarksProps: Record<string, Object> = {};
    bookmarksProps['query'] = this.stringSchema(
      'Keyword for bookmark text, note, book, or chapter.');
    bookmarksProps['bookName'] = this.stringSchema('Optional book title filter.');
    bookmarksProps['bookAuthor'] = this.stringSchema('Optional book author filter.');
    bookmarksProps['limit'] = this.intSchema('Maximum number of bookmarks to return.');
    tools.push(this.def('search_bookmarks',
      'Search local bookmarks and notes across the bookshelf or within one book.',
      this.objectSchema(bookmarksProps)));

    const statsProps: Record<string, Object> = {};
    statsProps['query'] = this.stringSchema('Optional book title or author filter.');
    statsProps['date'] = this.stringSchema(
      'Optional date filter for daily records, format YYYY-MM-DD.');
    statsProps['limit'] = this.intSchema('Maximum number of records to return.');
    tools.push(this.def('get_reading_stats',
      'Get local reading statistics, recent read books, and daily read records.',
      this.objectSchema(statsProps)));

    const artifactsProps: Record<string, Object> = {};
    artifactsProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    artifactsProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    artifactsProps['bookAuthor'] = this.stringSchema('Book author.');
    artifactsProps['chapterIndex'] = this.intSchema('Optional zero-based chapter index.');
    artifactsProps['taskType'] = this.stringSchema(
      'Optional artifact task type, such as summarize_chapter.');
    artifactsProps['limit'] = this.intSchema('Maximum number of artifacts to return.');
    tools.push(this.def('get_ai_artifacts',
      'Read existing AI artifacts such as chapter summaries for a book or chapter.',
      this.objectSchema(artifactsProps)));

    const searchCharactersProps: Record<string, Object> = {};
    searchCharactersProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    searchCharactersProps['bookName'] = this.stringSchema(
      'Book title, used when bookUrl is unavailable.');
    searchCharactersProps['bookAuthor'] = this.stringSchema('Book author.');
    searchCharactersProps['query'] = this.stringSchema(
      'Character name, alias, or profile keyword. Leave empty to list recently updated profiles.');
    searchCharactersProps['limit'] = this.intSchema(
      'Maximum number of character profiles to return.');
    tools.push(this.def('search_book_characters',
      'Search saved character profiles for a local book. Use this to find character names, aliases, ' +
        'personality, and profile ids.',
      this.objectSchema(searchCharactersProps)));

    const characterProfileProps: Record<string, Object> = {};
    characterProfileProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    characterProfileProps['bookName'] = this.stringSchema(
      'Book title, used when bookUrl is unavailable.');
    characterProfileProps['bookAuthor'] = this.stringSchema('Book author.');
    characterProfileProps['characterId'] = this.stringSchema('Character profile id.');
    characterProfileProps['characterName'] = this.stringSchema(
      'Character name or alias when id is unavailable.');
    characterProfileProps['maxChapterIndex'] = this.intSchema(
      'Only include events at or before this zero-based chapter index.');
    characterProfileProps['chapterIndex'] = this.intSchema('Alias for maxChapterIndex.');
    characterProfileProps['limit'] = this.intSchema(
      'Maximum number of events and relations to return.');
    tools.push(this.def('get_character_profile',
      'Get one saved character profile with events and relationship notes. Events can be limited to ' +
        'chapters up to a specified index to avoid future spoilers.',
      this.objectSchema(characterProfileProps)));

    const knowledgeProps: Record<string, Object> = {};
    knowledgeProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    knowledgeProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    knowledgeProps['bookAuthor'] = this.stringSchema('Book author.');
    knowledgeProps['query'] = this.stringSchema(
      'Keyword for title, keywords, or content. Leave empty to list high-priority entries.');
    knowledgeProps['type'] = this.stringSchema(
      'Optional entry type, e.g. world_rule, location, faction, object, terminology, timeline, style, theme.');
    knowledgeProps['chapterIndex'] = this.intSchema(
      'Only include entries whose chapter scope contains this zero-based chapter index.');
    knowledgeProps['limit'] = this.intSchema('Maximum number of entries to return.');
    tools.push(this.def('search_book_knowledge',
      'Search saved world-book knowledge entries such as world rules, locations, factions, objects, ' +
        'terminology, timeline, style, or theme.',
      this.objectSchema(knowledgeProps)));

    const outlineProps: Record<string, Object> = {};
    outlineProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    outlineProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    outlineProps['bookAuthor'] = this.stringSchema('Book author.');
    outlineProps['chapterIndex'] = this.intSchema(
      'Optional zero-based chapter index; returns outline nodes covering this chapter.');
    outlineProps['nodeType'] = this.stringSchema(
      'Optional node type, e.g. book, volume, arc, chapter, scene.');
    outlineProps['limit'] = this.intSchema('Maximum number of outline nodes to return.');
    tools.push(this.def('get_book_outline',
      'Read saved outline nodes for a book, volume, arc, chapter, or scene. Can be scoped to the current chapter.',
      this.objectSchema(outlineProps)));

    const saveArtifactProps: Record<string, Object> = {};
    saveArtifactProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    saveArtifactProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    saveArtifactProps['bookAuthor'] = this.stringSchema('Book author.');
    saveArtifactProps['chapterIndex'] = this.intSchema('Optional zero-based chapter index.');
    saveArtifactProps['taskType'] = this.stringSchema(
      'Artifact task type, such as ai_note or summarize_chapter.');
    saveArtifactProps['output'] = this.stringSchema('The note or summary content to save.');
    tools.push(this.def('save_ai_artifact',
      'Save a user-approved AI note or summary into local AI artifacts. ' +
        'Use only when the user explicitly asks to save content.',
      this.objectSchema(saveArtifactProps)));

    const saveProfileProps: Record<string, Object> = {};
    saveProfileProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    saveProfileProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    saveProfileProps['bookAuthor'] = this.stringSchema('Book author.');
    saveProfileProps['id'] = this.stringSchema('Optional existing character id.');
    saveProfileProps['name'] = this.stringSchema('Character name.');
    saveProfileProps['aliasesJson'] = this.stringSchema(
      'JSON string representing an array of aliases, e.g. ["别名1","别名2"]. Must be a string, not an array.');
    saveProfileProps['avatarUri'] = this.stringSchema('Optional avatar uri or local path.');
    saveProfileProps['tagsJson'] = this.stringSchema(
      'JSON string representing an array of simple tags, e.g. ["修仙者","白衣","年轻"]. ' +
        'Must be a string, not an array.');
    saveProfileProps['role'] = this.stringSchema(
      'Character role: one of "male_lead", "female_lead", "male_supporting", "female_supporting", or empty.');
    saveProfileProps['personality'] = this.stringSchema('Personality description.');
    saveProfileProps['summary'] = this.stringSchema('Concise character summary.');
    saveProfileProps['confidence'] = this.floatSchema('Confidence from 0 to 1.');
    tools.push(this.def('save_book_character_profile',
      'Save or update a user-approved character profile for a local book. Requires user confirmation.',
      this.objectSchema(saveProfileProps)));

    const saveEventProps: Record<string, Object> = {};
    saveEventProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    saveEventProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    saveEventProps['bookAuthor'] = this.stringSchema('Book author.');
    saveEventProps['characterId'] = this.stringSchema('Character profile id.');
    saveEventProps['characterName'] = this.stringSchema(
      'Character name when id is unavailable.');
    saveEventProps['chapterIndex'] = this.intSchema(
      'Zero-based chapter index where the event appears.');
    saveEventProps['chapterTitle'] = this.stringSchema('Chapter title.');
    saveEventProps['eventTimeText'] = this.stringSchema('In-story time label if known.');
    saveEventProps['content'] = this.stringSchema('Event content.');
    saveEventProps['importance'] = this.intSchema('Importance score.');
    saveEventProps['sourceTextHash'] = this.stringSchema('Optional hash of source excerpt.');
    saveEventProps['evidenceJson'] = this.stringSchema(
      'JSON array of evidence excerpts or references.');
    saveEventProps['confidence'] = this.floatSchema('Confidence from 0 to 1.');
    tools.push(this.def('save_book_character_event',
      'Save a user-approved character event or timeline item for a local book. Requires user confirmation.',
      this.objectSchema(saveEventProps)));

    const saveRelationProps: Record<string, Object> = {};
    saveRelationProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    saveRelationProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    saveRelationProps['bookAuthor'] = this.stringSchema('Book author.');
    saveRelationProps['fromCharacterId'] = this.stringSchema('Source character id.');
    saveRelationProps['fromCharacterName'] = this.stringSchema(
      'Source character name when id is unavailable.');
    saveRelationProps['toCharacterId'] = this.stringSchema('Target character id.');
    saveRelationProps['toCharacterName'] = this.stringSchema(
      'Target character name when id is unavailable.');
    saveRelationProps['relationType'] = this.stringSchema(
      'Relation type. Use a concise Chinese label describing the relationship, ' +
        'e.g. 恋人, 夫妻, 师徒, 同门, 兄弟, 姐妹, 主仆, 盟友, 敌对, 上下级, 知己, 情敌, 仇人, 亲属, 朋友.');
    saveRelationProps['summary'] = this.stringSchema('Relation summary.');
    saveRelationProps['attitude'] = this.stringSchema(
      "Source character's attitude toward target, e.g. 信任, 敌视, 尊敬, 嫉妒, 爱慕, 怀戒备, 利用.");
    saveRelationProps['chapterIndex'] = this.intSchema(
      'Chapter index where the relation is established or updated.');
    saveRelationProps['evidenceJson'] = this.stringSchema(
      'JSON array of evidence excerpts or references.');
    saveRelationProps['confidence'] = this.floatSchema('Confidence from 0 to 1.');
    tools.push(this.def('save_book_character_relation',
      'Save a user-approved directed relation between two character profiles. Requires user confirmation.',
      this.objectSchema(saveRelationProps)));

    const saveEntryProps: Record<string, Object> = {};
    saveEntryProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    saveEntryProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    saveEntryProps['bookAuthor'] = this.stringSchema('Book author.');
    saveEntryProps['type'] = this.stringSchema(
      'Entry type, e.g. world_rule, location, faction, object, terminology, timeline, style, theme.');
    saveEntryProps['title'] = this.stringSchema('Entry title.');
    saveEntryProps['keywordsJson'] = this.stringSchema('JSON array of trigger keywords.');
    saveEntryProps['content'] = this.stringSchema('Entry content.');
    saveEntryProps['scopeStartChapter'] = this.intSchema(
      'Optional first chapter index where this entry applies.');
    saveEntryProps['scopeEndChapter'] = this.intSchema(
      'Optional last chapter index where this entry applies.');
    saveEntryProps['priority'] = this.intSchema(
      'Higher priority entries are returned first.');
    saveEntryProps['evidenceJson'] = this.stringSchema(
      'JSON array of evidence excerpts or references.');
    saveEntryProps['confidence'] = this.floatSchema('Confidence from 0 to 1.');
    tools.push(this.def('save_book_knowledge_entry',
      'Save a user-approved world-book knowledge entry for a local book. Requires user confirmation.',
      this.objectSchema(saveEntryProps)));

    const saveOutlineProps: Record<string, Object> = {};
    saveOutlineProps['bookUrl'] = this.stringSchema('Exact book URL/id from search_books.');
    saveOutlineProps['bookName'] = this.stringSchema('Book title, used when bookUrl is unavailable.');
    saveOutlineProps['bookAuthor'] = this.stringSchema('Book author.');
    saveOutlineProps['id'] = this.stringSchema('Optional existing outline node id.');
    saveOutlineProps['parentId'] = this.stringSchema('Optional parent outline node id.');
    saveOutlineProps['nodeType'] = this.stringSchema(
      'Node type, e.g. book, volume, arc, chapter, scene.');
    saveOutlineProps['title'] = this.stringSchema('Outline node title.');
    saveOutlineProps['summary'] = this.stringSchema('Outline node summary.');
    saveOutlineProps['startChapterIndex'] = this.intSchema(
      'Optional first chapter index covered by this node.');
    saveOutlineProps['endChapterIndex'] = this.intSchema(
      'Optional last chapter index covered by this node.');
    saveOutlineProps['order'] = this.intSchema('Sort order among siblings.');
    saveOutlineProps['confidence'] = this.floatSchema('Confidence from 0 to 1.');
    tools.push(this.def('save_book_outline_node',
      'Save a user-approved outline node for a book, volume, arc, chapter, or scene. ' +
        'Requires user confirmation.',
      this.objectSchema(saveOutlineProps)));

    const saveMemoryProps: Record<string, Object> = {};
    saveMemoryProps['key'] = this.stringSchema(
      "Short label for the memory, e.g. 'favorite_genre', 'reading_goal'.");
    saveMemoryProps['value'] = this.stringSchema('The fact or preference to remember.');
    saveMemoryProps['conversationId'] = this.stringSchema(
      'Leave empty for global memory across all conversations, or pass current conversation id ' +
        'for scoped memory.');
    tools.push(this.def('save_memory',
      'Save a fact or preference about the user to long-term memory. Use when the user shares a ' +
        'preference, fact, or instruction you should remember for future conversations.',
      this.objectSchema(saveMemoryProps)));

    const recallMemoryProps: Record<string, Object> = {};
    recallMemoryProps['conversationId'] = this.stringSchema(
      'Leave empty to recall global memories, or pass current conversation id for scoped memories.');
    tools.push(this.def('recall_memory', 'Recall saved memories about the user.',
      this.objectSchema(recallMemoryProps)));

    const deleteMemoryProps: Record<string, Object> = {};
    deleteMemoryProps['key'] = this.stringSchema('The memory key to delete.');
    deleteMemoryProps['conversationId'] = this.stringSchema(
      'Leave empty for global scope, or pass conversation id for scoped memory.');
    tools.push(this.def('delete_memory', 'Delete a saved memory entry.',
      this.objectSchema(deleteMemoryProps)));

    return tools;
  }

  private def(name: string, description: string,
    inputSchema: Record<string, Object>): AiToolDefinition {
    return { name: name, description: description, inputSchema: inputSchema };
  }

  /** 上游 `objectSchema(vararg properties)`。 */
  private objectSchema(properties: Record<string, Object>): Record<string, Object> {
    const schema: Record<string, Object> = {};
    schema['type'] = 'object';
    schema['properties'] = properties;
    schema['additionalProperties'] = false;
    return schema;
  }

  private stringSchema(description: string): Record<string, Object> {
    const schema: Record<string, Object> = {};
    schema['type'] = 'string';
    schema['description'] = description;
    return schema;
  }

  private intSchema(description: string): Record<string, Object> {
    const schema: Record<string, Object> = {};
    schema['type'] = 'integer';
    schema['description'] = description;
    return schema;
  }

  private floatSchema(description: string): Record<string, Object> {
    const schema: Record<string, Object> = {};
    schema['type'] = 'number';
    schema['description'] = description;
    return schema;
  }

  // ---------------- 私密守卫（上游 `isReadable` 三条） ----------------

  /**
   * 上游 `isReadable(bookUrl)`：私密书在未获准时当作不存在。
   *
   * 上游实现是 `!facts.isPrivate || privateAccessGateway.isGrantedNow(bookUrl, facts.groupMask)`，
   * 而 `isGrantedNow` 展开成 `PrivateAccessState.isTargetGranted`：
   * `!isEnabled || isUnlocked || bookUrl in grantedBookUrls || (group and granted) != 0`。
   * 本地逐项对应：`settings.enabled` / `settings.unlocked` /
   * `PrivateAccessRepository.isGranted(bookKey, groupId)`（该函数内部同时查已授权书与已授权分组）。
   */
  private isReadable(book: Book): boolean {
    const privateGroupIds = this.privateGroupIds();
    if (!isPrivateBook(book, privateGroupIds)) {
      return true;
    }
    const settings = this.privateAccess.get();
    if (!settings.enabled) {
      return true;
    }
    if (settings.unlocked) {
      return true;
    }
    const bookKey = this.book.bookUrlOf(book);
    return this.privateAccess.isGranted(bookKey, this.privateGroupIdOf(book, privateGroupIds));
  }

  /**
   * 上游 `isReadable(name, author)`：书签、阅读统计只有书名+作者，按名作者反查一次再判定。
   * 查不到就当与私密无关（上游注释原话：「查不到就当与私密无关」）。
   */
  private isReadableByAuthor(name: string, author: string, books: Book[]): boolean {
    if (name.length === 0 || author.length === 0) {
      return true;
    }
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      if (book === undefined) {
        continue;
      }
      if (book.title === name && book.author === author) {
        return this.isReadable(book);
      }
    }
    return true;
  }

  private privateGroupIds(): number[] {
    const ids: number[] = [];
    const groups = this.bookGroup.getAll();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.isPrivate === true && group.groupId > 0) {
        ids.push(group.groupId);
      }
    }
    return ids;
  }

  /** 该书命中的第一个私密分组 id，无则 0（对齐 `Index.readerGateGroupId`）。 */
  private privateGroupIdOf(book: Book, privateGroupIds: number[]): number {
    if (privateGroupIds.length === 0) {
      return 0;
    }
    const names = book.groupNames ?? [];
    const groups = this.bookGroup.getAll();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      if (privateGroupIds.indexOf(group.groupId) >= 0 && names.indexOf(group.groupName) >= 0) {
        return group.groupId;
      }
    }
    return 0;
  }

  // ---------------- 书解析（上游 `resolveBook` 两个函数） ----------------

  /**
   * 唯一能吐正文的入口：解析出来的书必须仍然可读，否则一律按「找不到」处理。
   * 这道守卫必须在这里而不是各个工具里——工具是十来处，漏一个就漏一次正文。
   */
  private async resolveBook(context: Context, args: Record<string, Object>): Promise<Book | undefined> {
    const book = await this.resolveBookIgnoringPrivacy(context, args);
    if (book === undefined) {
      return undefined;
    }
    return this.isReadable(book) ? book : undefined;
  }

  /** 上游 `resolveBookIgnoringPrivacy`：bookUrl → 书名+作者 → 书名 → 最近阅读。 */
  private async resolveBookIgnoringPrivacy(context: Context,
    args: Record<string, Object>): Promise<Book | undefined> {
    const bookUrl = this.argString(args, 'bookUrl').trim();
    if (bookUrl.length > 0) {
      const byUrl = await this.book.getBookByUrl(context, bookUrl);
      if (byUrl !== undefined) {
        return byUrl;
      }
    }
    const name = this.argString(args, 'bookName').trim();
    const author = this.argString(args, 'bookAuthor').trim();
    const books = await this.book.loadImportedBooks(context);
    if (name.length > 0 && author.length > 0) {
      for (let index = 0; index < books.length; index++) {
        const book = books[index];
        if (book !== undefined && book.title === name && book.author === author) {
          return book;
        }
      }
    }
    if (name.length > 0) {
      for (let index = 0; index < books.length; index++) {
        const book = books[index];
        if (book !== undefined && book.title === name) {
          return book;
        }
      }
      return undefined;
    }
    // 上游 `bookDao.lastReadBook`：本地 books 表按 durChapterTime 降序读出，首条即最近阅读。
    return books.length > 0 ? books[0] : undefined;
  }

  // ---------------- 工具实现 ----------------

  /** 上游 `searchBooks`。 */
  private async searchBooks(context: Context, args: Record<string, Object>): Promise<string> {
    const query = this.argString(args, 'query').trim();
    const limit = this.clamp(this.argInt(args, 'limit', 8), 1, 20);
    const books = await this.book.loadImportedBooks(context);
    const lowered = query.toLowerCase();
    const rows: Object[] = [];
    for (let index = 0; index < books.length && rows.length < limit; index++) {
      const book = books[index];
      if (book === undefined) {
        continue;
      }
      if (!this.isReadable(book)) {
        continue;
      }
      if (lowered.length > 0) {
        const title = book.title.toLowerCase();
        const author = (book.author ?? '').toLowerCase();
        const origin = (book.originName ?? '').toLowerCase();
        if (title.indexOf(lowered) < 0 && author.indexOf(lowered) < 0 && origin.indexOf(lowered) < 0) {
          continue;
        }
      }
      rows.push(this.bookSummaryMap(book));
    }
    const out: Record<string, Object> = {};
    out['books'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `getBookDetail`。 */
  private async getBookDetail(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const out: Record<string, Object> = this.bookSummaryMap(book);
    out['bookUrl'] = this.book.bookUrlOf(book);
    out['kind'] = book.kind ?? '';
    out['intro'] = displayIntroOf(book);
    out['remark'] = book.remark ?? '';
    out['latestChapterTitle'] = book.latestChapterTitle ?? '';
    out['lastCheckCount'] = book.lastCheckCount ?? 0;
    out['canUpdate'] = book.canUpdate === true;
    return JSON.stringify(out);
  }

  /** 上游 `listBookChapters`。 */
  private async listBookChapters(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const query = this.argString(args, 'query').trim();
    const start = Math.max(0, this.argInt(args, 'start', 0));
    const limit = this.clamp(this.argInt(args, 'limit', 20), 1, 80);
    const bookUrl = this.book.bookUrlOf(book);
    const all = await this.book.getChapterList(context, bookUrl);
    let picked: BookChapter[] = [];
    if (query.length === 0) {
      // 上游 `bookChapterDao.getChapterList(bookUrl, start, start + limit - 1)` 按 index 区间取。
      for (let index = 0; index < all.length; index++) {
        const chapter = all[index];
        if (chapter === undefined) {
          continue;
        }
        if (chapter.index >= start && chapter.index <= start + limit - 1) {
          picked.push(chapter);
        }
      }
    } else {
      // 上游 `bookChapterDao.search(bookUrl, query)` 按标题模糊匹配，再 drop(start).take(limit)。
      const lowered = query.toLowerCase();
      const matched: BookChapter[] = [];
      for (let index = 0; index < all.length; index++) {
        const chapter = all[index];
        if (chapter !== undefined && chapter.title.toLowerCase().indexOf(lowered) >= 0) {
          matched.push(chapter);
        }
      }
      picked = matched.slice(start, start + limit);
    }
    const chapters: Object[] = [];
    for (let index = 0; index < picked.length; index++) {
      const chapter = picked[index];
      if (chapter === undefined) {
        continue;
      }
      const row: Record<string, Object> = {};
      row['index'] = chapter.index;
      row['title'] = chapter.title;
      row['isVolume'] = chapter.isVolume;
      row['wordCount'] = chapter.wordCount ?? 0;
      // 本地 BookChapter 没有 tag 字段（上游 chapters 表有），输出空串保持字段齐全。
      row['tag'] = '';
      chapters.push(row);
    }
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['chapters'] = chapters;
    return JSON.stringify(out);
  }

  /** 上游 `getChapterContent`。 */
  private async getChapterContent(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const currentChapter = book.chapterIndex ?? 0;
    const chapterIndex = Math.max(0, this.argInt(args, 'chapterIndex', currentChapter));
    const maxChars = this.clamp(this.argInt(args, 'maxChars', 6000), 500, 12000);
    const bookUrl = this.book.bookUrlOf(book);
    const chapters = await this.book.getChapterList(context, bookUrl);
    const chapter = this.findChapter(chapters, chapterIndex);
    if (chapter === undefined) {
      return this.errorJson('Chapter not found');
    }
    // 上游 `BookHelp.getContent` 对在线书未缓存时返回 null；本地 readChapter 会走网络下载，
    // 所以先挡掉「在线书未缓存」，保证本工具不触发联网。
    if (this.book.isOnlineBook(book) && !this.book.isChapterCached(book, chapter)) {
      return this.errorJson('Chapter content is not cached locally');
    }
    const processed = await this.book.readChapter(book, chapter.title, chapter.index);
    if (processed.length === 0) {
      return this.errorJson('Chapter content is not cached locally');
    }
    // 上游 truncated = 处理后长度 < 原文长度（内容处理把正文改短了）；
    // 本地拿不到原文，改判「处理结果超过上限被截断」，语义等价。
    const truncated = processed.length > maxChars;
    const chapterRow: Record<string, Object> = {};
    chapterRow['index'] = chapter.index;
    chapterRow['title'] = chapter.title;
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['chapter'] = chapterRow;
    out['truncated'] = truncated;
    out['content'] = processed.slice(0, maxChars);
    return JSON.stringify(out);
  }

  /** 上游 `getChapterWindow`。 */
  private async getChapterWindow(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const currentChapter = book.chapterIndex ?? 0;
    const centerChapterIndex = Math.max(0, this.argInt(args, 'chapterIndex', currentChapter));
    const before = this.clamp(this.argInt(args, 'before', 1), 0, 5);
    const after = this.clamp(this.argInt(args, 'after', 1), 0, 5);
    const maxCharsPerChapter =
      this.clamp(this.argInt(args, 'maxCharsPerChapter', 2500), 300, 6000);
    const start = Math.max(0, centerChapterIndex - before);
    const end = centerChapterIndex + after;
    const bookUrl = this.book.bookUrlOf(book);
    const all = await this.book.getChapterList(context, bookUrl);
    const window: BookChapter[] = [];
    for (let index = 0; index < all.length; index++) {
      const chapter = all[index];
      if (chapter === undefined) {
        continue;
      }
      if (chapter.index >= start && chapter.index <= end) {
        window.push(chapter);
      }
    }
    const rows: Object[] = [];
    for (let index = 0; index < window.length; index++) {
      const chapter = window[index];
      if (chapter === undefined) {
        continue;
      }
      let content = '';
      let isCached = false;
      const online = this.book.isOnlineBook(book);
      if (!online || this.book.isChapterCached(book, chapter)) {
        content = await this.book.readChapter(book, chapter.title, chapter.index);
        isCached = content.length > 0;
      }
      const row: Record<string, Object> = {};
      row['index'] = chapter.index;
      row['title'] = chapter.title;
      row['isCenter'] = chapter.index === centerChapterIndex;
      row['isCached'] = isCached;
      row['truncated'] = content.length > maxCharsPerChapter;
      row['content'] = content.slice(0, maxCharsPerChapter);
      rows.push(row);
    }
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['centerChapterIndex'] = centerChapterIndex;
    out['chapters'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `searchChapterContent`。 */
  private async searchChapterContent(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const query = this.argString(args, 'query').trim();
    if (query.length === 0) {
      return this.errorJson('query is required');
    }
    const currentChapter = book.chapterIndex ?? 0;
    const aroundChapterIndex = this.argInt(args, 'aroundChapterIndex', currentChapter);
    const limit = this.clamp(this.argInt(args, 'limit', 6), 1, 20);
    const maxChars = this.clamp(this.argInt(args, 'maxChars', 800), 200, 2000);
    const bookUrl = this.book.bookUrlOf(book);
    const all = await this.book.getChapterList(context, bookUrl);
    // 上游按 |index - around| 升序、再按 index 升序。
    const sorted = all.slice();
    sorted.sort((left: BookChapter, right: BookChapter) => {
      const leftDistance = Math.abs(left.index - aroundChapterIndex);
      const rightDistance = Math.abs(right.index - aroundChapterIndex);
      if (leftDistance !== rightDistance) {
        return leftDistance - rightDistance;
      }
      return left.index - right.index;
    });
    const lowered = query.toLowerCase();
    const matches: Object[] = [];
    const online = this.book.isOnlineBook(book);
    for (let index = 0; index < sorted.length; index++) {
      if (matches.length >= limit) {
        break;
      }
      const chapter = sorted[index];
      if (chapter === undefined) {
        continue;
      }
      if (online && !this.book.isChapterCached(book, chapter)) {
        continue;
      }
      const content = await this.book.readChapter(book, chapter.title, chapter.index);
      if (content.length === 0) {
        continue;
      }
      const titleMatch = chapter.title.toLowerCase().indexOf(lowered) >= 0;
      const contentIndex = content.toLowerCase().indexOf(lowered);
      if (!titleMatch && contentIndex < 0) {
        continue;
      }
      const excerpt = contentIndex >= 0
        ? this.excerptAround(content, contentIndex, maxChars)
        : content.slice(0, maxChars);
      const row: Record<string, Object> = {};
      row['index'] = chapter.index;
      row['title'] = chapter.title;
      row['matchedTitle'] = titleMatch;
      row['excerpt'] = excerpt;
      row['truncated'] = excerpt.length < content.length;
      matches.push(row);
    }
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['query'] = query;
    out['aroundChapterIndex'] = aroundChapterIndex;
    out['matches'] = matches;
    return JSON.stringify(out);
  }

  /** 上游 `searchBookmarks`。 */
  private async searchBookmarks(context: Context, args: Record<string, Object>): Promise<string> {
    const query = this.argString(args, 'query').trim();
    const bookName = this.argString(args, 'bookName').trim();
    const bookAuthor = this.argString(args, 'bookAuthor').trim();
    const limit = this.clamp(this.argInt(args, 'limit', 10), 1, 30);
    const books = await this.book.loadImportedBooks(context);
    const bookmarks = await this.readerBookmark.load(context);
    const lowered = query.toLowerCase();
    const picked: ReaderBookmark[] = [];
    for (let index = 0; index < bookmarks.length; index++) {
      const bookmark = bookmarks[index];
      if (bookmark === undefined) {
        continue;
      }
      if (!this.isReadableByAuthor(bookmark.bookName, bookmark.bookAuthor, books)) {
        continue;
      }
      // 上游用 `equals(bookName, ignoreCase = true)` 比较书名/作者，不是严格相等。
      if (bookName.length > 0 && bookmark.bookName.toLowerCase() !== bookName.toLowerCase()) {
        continue;
      }
      if (bookAuthor.length > 0 && bookmark.bookAuthor.toLowerCase() !== bookAuthor.toLowerCase()) {
        continue;
      }
      if (lowered.length > 0) {
        const hit = bookmark.bookName.toLowerCase().indexOf(lowered) >= 0 ||
          bookmark.bookAuthor.toLowerCase().indexOf(lowered) >= 0 ||
          bookmark.chapterName.toLowerCase().indexOf(lowered) >= 0 ||
          bookmark.content.toLowerCase().indexOf(lowered) >= 0 ||
          bookmark.bookText.toLowerCase().indexOf(lowered) >= 0;
        if (!hit) {
          continue;
        }
      }
      picked.push(bookmark);
    }
    // 上游 sortedWith(compareBy({ bookName }, { chapterIndex }, { chapterPos }))；仓储已按同一口径排序。
    picked.sort((left: ReaderBookmark, right: ReaderBookmark) => {
      if (left.bookName !== right.bookName) {
        return left.bookName < right.bookName ? -1 : 1;
      }
      if (left.chapterIndex !== right.chapterIndex) {
        return left.chapterIndex - right.chapterIndex;
      }
      return left.chapterPosition - right.chapterPosition;
    });
    const rows: Object[] = [];
    for (let index = 0; index < picked.length && rows.length < limit; index++) {
      const bookmark = picked[index];
      if (bookmark === undefined) {
        continue;
      }
      const row: Record<string, Object> = {};
      row['bookName'] = bookmark.bookName;
      row['bookAuthor'] = bookmark.bookAuthor;
      row['chapterIndex'] = bookmark.chapterIndex;
      row['chapterName'] = bookmark.chapterName;
      row['chapterPos'] = bookmark.chapterPosition;
      row['note'] = bookmark.content;
      row['text'] = bookmark.bookText.slice(0, 500);
      row['time'] = bookmark.createdAt;
      rows.push(row);
    }
    const out: Record<string, Object> = {};
    out['bookmarks'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `getReadingStats`。 */
  private async getReadingStats(context: Context, args: Record<string, Object>): Promise<string> {
    const query = this.argString(args, 'query').trim();
    const date = this.argString(args, 'date').trim();
    const limit = this.clamp(this.argInt(args, 'limit', 10), 1, 30);
    const books = await this.book.loadImportedBooks(context);
    const summaries = await this.readRecord.loadSummaries(context);
    const details = await this.readRecord.loadDetails(context);
    const lowered = query.toLowerCase();
    let totalReadTimeMillis = 0;
    for (let index = 0; index < summaries.length; index++) {
      const summary = summaries[index];
      if (summary !== undefined) {
        totalReadTimeMillis += summary.readTime;
      }
    }
    const filtered: ReadRecordSummary[] = [];
    for (let index = 0; index < summaries.length; index++) {
      const summary = summaries[index];
      if (summary === undefined) {
        continue;
      }
      if (!this.isReadableByAuthor(summary.bookName, summary.bookAuthor, books)) {
        continue;
      }
      if (lowered.length > 0) {
        const hit = summary.bookName.toLowerCase().indexOf(lowered) >= 0 ||
          summary.bookAuthor.toLowerCase().indexOf(lowered) >= 0;
        if (!hit) {
          continue;
        }
      }
      filtered.push(summary);
    }
    filtered.sort((left: ReadRecordSummary, right: ReadRecordSummary) => right.lastRead - left.lastRead);
    const records: Object[] = [];
    for (let index = 0; index < filtered.length && records.length < limit; index++) {
      const summary = filtered[index];
      if (summary === undefined) {
        continue;
      }
      const row: Record<string, Object> = {};
      row['bookName'] = summary.bookName;
      row['bookAuthor'] = summary.bookAuthor;
      row['readTimeMillis'] = summary.readTime;
      row['lastReadTime'] = summary.lastRead;
      records.push(row);
    }
    const pickedDetails: ReadRecordDetail[] = [];
    for (let index = 0; index < details.length; index++) {
      const detail = details[index];
      if (detail === undefined) {
        continue;
      }
      if (date.length > 0 && detail.date !== date) {
        continue;
      }
      if (!this.isReadableByAuthor(detail.bookName, detail.bookAuthor, books)) {
        continue;
      }
      if (lowered.length > 0) {
        const hit = detail.bookName.toLowerCase().indexOf(lowered) >= 0 ||
          detail.bookAuthor.toLowerCase().indexOf(lowered) >= 0;
        if (!hit) {
          continue;
        }
      }
      pickedDetails.push(detail);
    }
    pickedDetails.sort((left: ReadRecordDetail, right: ReadRecordDetail) => {
      if (left.date !== right.date) {
        return left.date < right.date ? 1 : -1;
      }
      return right.lastReadTime - left.lastReadTime;
    });
    const dailyRows: Object[] = [];
    for (let index = 0; index < pickedDetails.length && dailyRows.length < limit; index++) {
      const detail = pickedDetails[index];
      if (detail === undefined) {
        continue;
      }
      const row: Record<string, Object> = {};
      row['date'] = detail.date;
      row['bookName'] = detail.bookName;
      row['bookAuthor'] = detail.bookAuthor;
      row['readTimeMillis'] = detail.readTime;
      row['readWords'] = detail.readWords;
      row['firstReadTime'] = detail.firstReadTime;
      row['lastReadTime'] = detail.lastReadTime;
      dailyRows.push(row);
    }
    const out: Record<string, Object> = {};
    out['totalReadTimeMillis'] = totalReadTimeMillis;
    out['recentRecords'] = records;
    out['dailyDetails'] = dailyRows;
    return JSON.stringify(out);
  }

  /** 上游 `getAiArtifacts`：书可以为空（不按书过滤）。 */
  private async getAiArtifacts(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    const taskType = this.argString(args, 'taskType').trim();
    const chapterIndex = this.argInt(args, 'chapterIndex', -1);
    const limit = this.clamp(this.argInt(args, 'limit', 8), 1, 30);
    const bookUrl = book === undefined ? undefined : this.book.bookUrlOf(book);
    const artifacts = await this.ai.queryArtifacts(context, bookUrl,
      taskType.length > 0 ? taskType : undefined,
      chapterIndex >= 0 ? chapterIndex : undefined, limit);
    const rows: Object[] = [];
    for (let index = 0; index < artifacts.length; index++) {
      const artifact = artifacts[index];
      if (artifact === undefined) {
        continue;
      }
      const output = artifact.output ?? '';
      const row: Record<string, Object> = {};
      row['id'] = artifact.id;
      row['bookUrl'] = artifact.bookUrl;
      row['chapterIndex'] = artifact.chapterIndex ?? -1;
      row['taskType'] = artifact.taskType;
      row['status'] = artifact.status;
      row['modelProfileId'] = artifact.modelProfileId;
      row['updatedAt'] = artifact.updatedAt;
      row['output'] = output.slice(0, 4000);
      row['errorMessage'] = artifact.errorMessage ?? '';
      row['truncated'] = output.length > 4000;
      rows.push(row);
    }
    const out: Record<string, Object> = {};
    out['book'] = book === undefined ? ({} as Record<string, Object>) : this.bookIdentityMap(book);
    out['artifacts'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `searchBookCharacters`。 */
  private async searchBookCharacters(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const query = this.argString(args, 'query').trim();
    const limit = this.clamp(this.argInt(args, 'limit', 8), 1, 30);
    const profiles = await this.bookKnowledge.searchCharacterProfiles(
      context, this.book.bookUrlOf(book), query, limit);
    const rows: Object[] = [];
    for (let index = 0; index < profiles.length; index++) {
      const profile = profiles[index];
      if (profile !== undefined) {
        rows.push(this.characterProfileMap(profile));
      }
    }
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['query'] = query;
    out['characters'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `getCharacterProfile`。 */
  private async getCharacterProfile(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    let idOrName = this.argString(args, 'characterId');
    if (idOrName.length === 0) {
      idOrName = this.argString(args, 'characterName');
    }
    if (idOrName.length === 0) {
      return this.errorJson('characterId or characterName is required');
    }
    const bookUrl = this.book.bookUrlOf(book);
    const profile = await this.bookKnowledge.getCharacterProfile(context, bookUrl, idOrName.trim());
    if (profile === undefined) {
      return this.errorJson('Character not found');
    }
    let maxChapterIndex = this.argInt(args, 'maxChapterIndex', -1);
    if (maxChapterIndex < 0) {
      maxChapterIndex = this.argInt(args, 'chapterIndex', -1);
    }
    const limit = this.clamp(this.argInt(args, 'limit', 20), 1, 60);
    const events = await this.bookKnowledge.getCharacterEvents(context, bookUrl, profile.id,
      maxChapterIndex >= 0 ? maxChapterIndex : undefined, limit);
    const relations = await this.bookKnowledge.getCharacterRelations(context, bookUrl, profile.id, limit);
    const eventRows: Object[] = [];
    for (let index = 0; index < events.length; index++) {
      const event = events[index];
      if (event !== undefined) {
        eventRows.push(this.characterEventMap(event));
      }
    }
    const relationRows: Object[] = [];
    for (let index = 0; index < relations.length; index++) {
      const relation = relations[index];
      if (relation !== undefined) {
        relationRows.push(this.characterRelationMap(relation));
      }
    }
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['character'] = this.characterProfileMap(profile);
    out['maxChapterIndex'] = maxChapterIndex >= 0 ? maxChapterIndex : -1;
    out['events'] = eventRows;
    out['relations'] = relationRows;
    return JSON.stringify(out);
  }

  /** 上游 `searchBookKnowledge`。 */
  private async searchBookKnowledge(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const query = this.argString(args, 'query').trim();
    const type = this.argString(args, 'type').trim();
    const chapterIndex = this.argInt(args, 'chapterIndex', -1);
    const limit = this.clamp(this.argInt(args, 'limit', 12), 1, 50);
    const entries = await this.bookKnowledge.searchKnowledgeEntries(context,
      this.book.bookUrlOf(book), query, type.length > 0 ? type : undefined,
      chapterIndex >= 0 ? chapterIndex : undefined, limit);
    const rows: Object[] = [];
    for (let index = 0; index < entries.length; index++) {
      const entry = entries[index];
      if (entry !== undefined) {
        rows.push(this.knowledgeEntryMap(entry));
      }
    }
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['query'] = query;
    out['type'] = type;
    out['chapterIndex'] = chapterIndex >= 0 ? chapterIndex : -1;
    out['entries'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `getBookOutline`。 */
  private async getBookOutline(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const chapterIndex = this.argInt(args, 'chapterIndex', -1);
    const nodeType = this.argString(args, 'nodeType').trim();
    const limit = this.clamp(this.argInt(args, 'limit', 20), 1, 80);
    const nodes = await this.bookKnowledge.getOutlineNodes(context,
      this.book.bookUrlOf(book), chapterIndex >= 0 ? chapterIndex : undefined,
      nodeType.length > 0 ? nodeType : undefined, limit);
    const rows: Object[] = [];
    for (let index = 0; index < nodes.length; index++) {
      const node = nodes[index];
      if (node !== undefined) {
        rows.push(this.outlineNodeMap(node));
      }
    }
    const out: Record<string, Object> = {};
    out['book'] = this.bookIdentityMap(book);
    out['chapterIndex'] = chapterIndex >= 0 ? chapterIndex : -1;
    out['nodeType'] = nodeType;
    out['outline'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `saveAiArtifact`。 */
  private async saveAiArtifact(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const output = this.argString(args, 'output').trim();
    if (output.length === 0) {
      return this.errorJson('output is required');
    }
    const taskTypeRaw = this.argString(args, 'taskType').trim();
    const taskType = taskTypeRaw.length > 0 ? taskTypeRaw : TOOL_ARTIFACT_TASK_TYPE;
    const chapterIndex = this.argInt(args, 'chapterIndex', -1);
    const now = Date.now();
    const contentHash = md5Hex32(output);
    const promptHash = md5Hex32(`tool:save_ai_artifact:${taskType}`);
    const bookUrl = this.book.bookUrlOf(book);
    const artifact: AiArtifact = {
      id: `tool_${bookUrl}_${chapterIndex >= 0 ? chapterIndex.toString() : 'book'}_${taskType}_${contentHash}`,
      taskType: taskType,
      bookUrl: bookUrl,
      chapterIndex: chapterIndex >= 0 ? chapterIndex : undefined,
      contentHash: contentHash,
      promptHash: promptHash,
      modelProfileId: TOOL_ARTIFACT_MODEL,
      status: AI_ARTIFACT_STATUS_SUCCESS,
      output: output,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await this.ai.saveArtifact(context, artifact);
    const out: Record<string, Object> = {};
    out['saved'] = true;
    out['artifactId'] = artifact.id;
    out['book'] = this.bookIdentityMap(book);
    out['taskType'] = taskType;
    out['chapterIndex'] = chapterIndex >= 0 ? chapterIndex : -1;
    out['updatedAt'] = now;
    return JSON.stringify(out);
  }

  /** 上游 `saveBookCharacterProfile`。 */
  private async saveBookCharacterProfile(context: Context,
    args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const name = this.argString(args, 'name').trim();
    if (name.length === 0) {
      return this.errorJson('name is required');
    }
    const now = Date.now();
    const bookUrl = this.book.bookUrlOf(book);
    const existing = await this.bookKnowledge.getCharacterProfile(context, bookUrl, name);
    let id = this.argString(args, 'id').trim();
    if (id.length === 0 && existing !== undefined) {
      id = existing.id;
    }
    if (id.length === 0) {
      id = `character_${md5Hex32(`${bookUrl}:${name}`)}`;
    }
    const aliasesJsonRaw = this.argString(args, 'aliasesJson');
    const aliasesJson = aliasesJsonRaw.length > 0
      ? aliasesJsonRaw
      : (existing !== undefined ? existing.aliasesJson : '[]');
    const tagsJsonRaw = this.argString(args, 'tagsJson');
    const tagsJson = tagsJsonRaw.length > 0
      ? tagsJsonRaw
      : (existing !== undefined ? existing.tagsJson : '[]');
    const avatarUriRaw = this.argString(args, 'avatarUri');
    const avatarUri = avatarUriRaw.length > 0
      ? avatarUriRaw
      : (existing !== undefined ? existing.avatarUri : undefined);
    const roleRaw = this.argString(args, 'role');
    const role = roleRaw.length > 0 ? roleRaw : (existing !== undefined ? existing.role : '');
    const personalityRaw = this.argString(args, 'personality');
    const personality = personalityRaw.length > 0
      ? personalityRaw
      : (existing !== undefined ? existing.personality : '');
    const summaryRaw = this.argString(args, 'summary');
    const summary = summaryRaw.length > 0 ? summaryRaw : (existing !== undefined ? existing.summary : '');
    const confidence = this.argFloat(args, 'confidence',
      existing !== undefined ? existing.confidence : TOOL_DEFAULT_CONFIDENCE);
    const profile: BookCharacterProfile = {
      id: id,
      bookUrl: bookUrl,
      name: name,
      aliasesJson: aliasesJson,
      avatarUri: avatarUri,
      tagsJson: tagsJson,
      role: role,
      voiceGender: existing !== undefined ? existing.voiceGender : 'unknown',
      voiceAgeBand: existing !== undefined ? existing.voiceAgeBand : 'unknown',
      personality: personality,
      summary: summary,
      status: existing !== undefined ? existing.status : BK_STATUS_ACTIVE,
      source: TOOL_SOURCE_AI,
      confidence: confidence,
      schemaVersion: existing !== undefined ? existing.schemaVersion : 1,
      createdAt: existing !== undefined ? existing.createdAt : now,
      updatedAt: now
    };
    await this.bookKnowledge.upsertCharacterProfile(context, profile);
    const out: Record<string, Object> = {};
    out['saved'] = true;
    out['book'] = this.bookIdentityMap(book);
    out['character'] = this.characterProfileMap(profile);
    return JSON.stringify(out);
  }

  /** 上游 `saveBookCharacterEvent`。 */
  private async saveBookCharacterEvent(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const bookUrl = this.book.bookUrlOf(book);
    const character = await this.resolveCharacter(context, bookUrl, args);
    if (character === undefined) {
      return this.errorJson('Character not found');
    }
    const content = this.argString(args, 'content').trim();
    if (content.length === 0) {
      return this.errorJson('content is required');
    }
    const now = Date.now();
    let id = this.argString(args, 'id').trim();
    if (id.length === 0) {
      id = this.newId();
    }
    const chapterIndex = this.argInt(args, 'chapterIndex', -1);
    const sourceTextHashRaw = this.argString(args, 'sourceTextHash').trim();
    const evidenceJsonRaw = this.argString(args, 'evidenceJson');
    const event: BookCharacterEvent = {
      id: id,
      bookUrl: bookUrl,
      characterId: character.id,
      chapterIndex: chapterIndex >= 0 ? chapterIndex : undefined,
      chapterTitle: this.argString(args, 'chapterTitle'),
      eventTimeText: this.argString(args, 'eventTimeText'),
      content: content,
      importance: this.argInt(args, 'importance', 0),
      sourceTextHash: sourceTextHashRaw.length > 0 ? sourceTextHashRaw : undefined,
      evidenceJson: evidenceJsonRaw.length > 0 ? evidenceJsonRaw : '[]',
      source: TOOL_SOURCE_AI,
      confidence: this.argFloat(args, 'confidence', TOOL_DEFAULT_CONFIDENCE),
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await this.bookKnowledge.upsertCharacterEvent(context, event);
    const out: Record<string, Object> = {};
    out['saved'] = true;
    out['book'] = this.bookIdentityMap(book);
    out['event'] = this.characterEventMap(event);
    return JSON.stringify(out);
  }

  /** 上游 `saveBookCharacterRelation`。 */
  private async saveBookCharacterRelation(context: Context,
    args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const bookUrl = this.book.bookUrlOf(book);
    const from = await this.resolveCharacterSide(context, bookUrl, args, 'from');
    if (from === undefined) {
      return this.errorJson('fromCharacterId or fromCharacterName is required');
    }
    const to = await this.resolveCharacterSide(context, bookUrl, args, 'to');
    if (to === undefined) {
      return this.errorJson('toCharacterId or toCharacterName is required');
    }
    const relationType = this.argString(args, 'relationType').trim();
    if (relationType.length === 0) {
      return this.errorJson('relationType is required');
    }
    const now = Date.now();
    let id = this.argString(args, 'id').trim();
    if (id.length === 0) {
      id = `relation_${md5Hex32(`${bookUrl}:${from.id}:${to.id}`)}`;
    }
    const chapterIndex = this.argInt(args, 'chapterIndex', -1);
    const evidenceJsonRaw = this.argString(args, 'evidenceJson');
    const relation: BookCharacterRelation = {
      id: id,
      bookUrl: bookUrl,
      fromCharacterId: from.id,
      toCharacterId: to.id,
      relationType: relationType,
      summary: this.argString(args, 'summary'),
      attitude: this.argString(args, 'attitude'),
      evidenceJson: evidenceJsonRaw.length > 0 ? evidenceJsonRaw : '[]',
      chapterIndex: chapterIndex >= 0 ? chapterIndex : undefined,
      status: BK_STATUS_ACTIVE,
      source: TOOL_SOURCE_AI,
      confidence: this.argFloat(args, 'confidence', TOOL_DEFAULT_CONFIDENCE),
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await this.bookKnowledge.upsertCharacterRelation(context, relation);
    const out: Record<string, Object> = {};
    out['saved'] = true;
    out['book'] = this.bookIdentityMap(book);
    out['relation'] = this.characterRelationMap(relation);
    return JSON.stringify(out);
  }

  /** 上游 `saveBookKnowledgeEntry`。 */
  private async saveBookKnowledgeEntry(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const type = this.argString(args, 'type').trim();
    if (type.length === 0) {
      return this.errorJson('type is required');
    }
    const title = this.argString(args, 'title').trim();
    if (title.length === 0) {
      return this.errorJson('title is required');
    }
    const content = this.argString(args, 'content').trim();
    if (content.length === 0) {
      return this.errorJson('content is required');
    }
    const now = Date.now();
    let id = this.argString(args, 'id').trim();
    if (id.length === 0) {
      id = this.newId();
    }
    const keywordsJsonRaw = this.argString(args, 'keywordsJson');
    const evidenceJsonRaw = this.argString(args, 'evidenceJson');
    const scopeStart = this.argInt(args, 'scopeStartChapter', -1);
    const scopeEnd = this.argInt(args, 'scopeEndChapter', -1);
    const entry: BookKnowledgeEntry = {
      id: id,
      bookUrl: this.book.bookUrlOf(book),
      type: type,
      title: title,
      keywordsJson: keywordsJsonRaw.length > 0 ? keywordsJsonRaw : '[]',
      content: content,
      scopeStartChapter: scopeStart >= 0 ? scopeStart : undefined,
      scopeEndChapter: scopeEnd >= 0 ? scopeEnd : undefined,
      priority: this.argInt(args, 'priority', 0),
      source: TOOL_SOURCE_AI,
      confidence: this.argFloat(args, 'confidence', TOOL_DEFAULT_CONFIDENCE),
      evidenceJson: evidenceJsonRaw.length > 0 ? evidenceJsonRaw : '[]',
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await this.bookKnowledge.upsertKnowledgeEntry(context, entry);
    const out: Record<string, Object> = {};
    out['saved'] = true;
    out['book'] = this.bookIdentityMap(book);
    out['entry'] = this.knowledgeEntryMap(entry);
    return JSON.stringify(out);
  }

  /** 上游 `saveBookOutlineNode`。 */
  private async saveBookOutlineNode(context: Context, args: Record<string, Object>): Promise<string> {
    const book = await this.resolveBook(context, args);
    if (book === undefined) {
      return this.errorJson('Book not found');
    }
    const nodeType = this.argString(args, 'nodeType').trim();
    if (nodeType.length === 0) {
      return this.errorJson('nodeType is required');
    }
    const title = this.argString(args, 'title').trim();
    if (title.length === 0) {
      return this.errorJson('title is required');
    }
    const summary = this.argString(args, 'summary').trim();
    if (summary.length === 0) {
      return this.errorJson('summary is required');
    }
    const now = Date.now();
    let id = this.argString(args, 'id').trim();
    if (id.length === 0) {
      id = this.newId();
    }
    const parentIdRaw = this.argString(args, 'parentId').trim();
    const startChapter = this.argInt(args, 'startChapterIndex', -1);
    const endChapter = this.argInt(args, 'endChapterIndex', -1);
    const node: BookOutlineNode = {
      id: id,
      bookUrl: this.book.bookUrlOf(book),
      parentId: parentIdRaw.length > 0 ? parentIdRaw : undefined,
      nodeType: nodeType,
      title: title,
      summary: summary,
      startChapterIndex: startChapter >= 0 ? startChapter : undefined,
      endChapterIndex: endChapter >= 0 ? endChapter : undefined,
      order: this.argInt(args, 'order', 0),
      source: TOOL_SOURCE_AI,
      confidence: this.argFloat(args, 'confidence', TOOL_DEFAULT_CONFIDENCE),
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await this.bookKnowledge.upsertOutlineNode(context, node);
    const out: Record<string, Object> = {};
    out['saved'] = true;
    out['book'] = this.bookIdentityMap(book);
    out['outlineNode'] = this.outlineNodeMap(node);
    return JSON.stringify(out);
  }

  /** 上游 `saveMemory`。 */
  private async saveMemory(context: Context, args: Record<string, Object>): Promise<string> {
    const key = this.argString(args, 'key').trim();
    if (key.length === 0) {
      return this.errorJson('key is required');
    }
    const value = this.argString(args, 'value').trim();
    if (value.length === 0) {
      return this.errorJson('value is required');
    }
    const conversationId = this.argString(args, 'conversationId').trim();
    const memory: AiMemory = {
      conversationId: conversationId,
      key: key,
      value: value,
      updatedAt: Date.now()
    };
    await this.ai.upsertMemory(context, memory);
    const out: Record<string, Object> = {};
    out['saved'] = true;
    out['key'] = key;
    out['scope'] = conversationId.length === 0 ? 'global' : 'conversation';
    return JSON.stringify(out);
  }

  /**
   * 上游 `recallMemory`：`getForPrompt(conversationId)` = 全局记忆 + 该会话记忆。
   * 见上游 `AiMemoryRepository.kt:25-34`（`global + scoped`，`conversationId` 为空时只取全局）。
   */
  private async recallMemory(context: Context, args: Record<string, Object>): Promise<string> {
    const conversationId = this.argString(args, 'conversationId').trim();
    const global = await this.ai.loadGlobalMemory(context);
    const scoped = conversationId.length > 0
      ? await this.ai.loadMemory(context, conversationId)
      : [];
    const rows: Object[] = [];
    for (let index = 0; index < global.length; index++) {
      const memory = global[index];
      if (memory !== undefined) {
        rows.push(this.memoryMap(memory));
      }
    }
    for (let index = 0; index < scoped.length; index++) {
      const memory = scoped[index];
      if (memory !== undefined) {
        rows.push(this.memoryMap(memory));
      }
    }
    const out: Record<string, Object> = {};
    out['memories'] = rows;
    return JSON.stringify(out);
  }

  /** 上游 `deleteMemory`。 */
  private async deleteMemory(context: Context, args: Record<string, Object>): Promise<string> {
    const key = this.argString(args, 'key').trim();
    if (key.length === 0) {
      return this.errorJson('key is required');
    }
    const conversationId = this.argString(args, 'conversationId').trim();
    await this.ai.deleteMemory(context, conversationId, key);
    const out: Record<string, Object> = {};
    out['deleted'] = true;
    out['key'] = key;
    return JSON.stringify(out);
  }

  // ---------------- 角色解析（上游 `resolveCharacterForKnowledgeTool`） ----------------

  private async resolveCharacter(context: Context, bookUrl: string,
    args: Record<string, Object>): Promise<BookCharacterProfile | undefined> {
    const id = this.argString(args, 'characterId').trim();
    if (id.length > 0) {
      return await this.bookKnowledge.getCharacterProfile(context, bookUrl, id);
    }
    const name = this.argString(args, 'characterName').trim();
    if (name.length > 0) {
      return await this.bookKnowledge.getCharacterProfile(context, bookUrl, name);
    }
    return undefined;
  }

  /** 关系两端：先试 `<side>CharacterId`，再试 `<side>CharacterName`。 */
  private async resolveCharacterSide(context: Context, bookUrl: string,
    args: Record<string, Object>, side: string): Promise<BookCharacterProfile | undefined> {
    const idKey = `${side}CharacterId`;
    const nameKey = `${side}CharacterName`;
    const id = this.argString(args, idKey).trim();
    if (id.length > 0) {
      return await this.bookKnowledge.getCharacterProfile(context, bookUrl, id);
    }
    const name = this.argString(args, nameKey).trim();
    if (name.length > 0) {
      return await this.bookKnowledge.getCharacterProfile(context, bookUrl, name);
    }
    return undefined;
  }

  // ---------------- 映射（上游五个 toToolMap + Book 两个） ----------------

  private bookIdentityMap(book: Book): Record<string, Object> {
    const map: Record<string, Object> = {};
    map['bookUrl'] = this.book.bookUrlOf(book);
    map['name'] = book.title;
    map['author'] = book.author;
    return map;
  }

  private bookSummaryMap(book: Book): Record<string, Object> {
    const map: Record<string, Object> = this.bookIdentityMap(book);
    map['originName'] = book.originName ?? '';
    map['currentChapterIndex'] = book.chapterIndex ?? 0;
    map['currentChapterTitle'] = book.lastChapter;
    // 本地 chapterCount 是字符串（上游 totalChapterNum 是 Int），能解析就转数字。
    const parsedCount = Number.parseInt(book.chapterCount ?? '', 10);
    map['totalChapterNum'] = Number.isNaN(parsedCount) ? 0 : parsedCount;
    map['wordCount'] = book.wordCount ?? 0;
    map['lastReadTime'] = book.durChapterTime ?? 0;
    return map;
  }

  private characterProfileMap(profile: BookCharacterProfile): Record<string, Object> {
    const map: Record<string, Object> = {};
    map['id'] = profile.id;
    map['bookUrl'] = profile.bookUrl;
    map['name'] = profile.name;
    map['aliasesJson'] = profile.aliasesJson;
    map['avatarUri'] = profile.avatarUri ?? '';
    map['tagsJson'] = profile.tagsJson;
    map['role'] = profile.role;
    map['voiceGender'] = profile.voiceGender;
    map['voiceAgeBand'] = profile.voiceAgeBand;
    map['personality'] = profile.personality;
    map['summary'] = profile.summary;
    map['status'] = profile.status;
    map['source'] = profile.source;
    map['confidence'] = profile.confidence;
    map['updatedAt'] = profile.updatedAt;
    return map;
  }

  private characterEventMap(event: BookCharacterEvent): Record<string, Object> {
    const map: Record<string, Object> = {};
    map['id'] = event.id;
    map['characterId'] = event.characterId;
    map['chapterIndex'] = event.chapterIndex ?? -1;
    map['chapterTitle'] = event.chapterTitle;
    map['eventTimeText'] = event.eventTimeText;
    map['content'] = event.content;
    map['importance'] = event.importance;
    map['sourceTextHash'] = event.sourceTextHash ?? '';
    map['evidenceJson'] = event.evidenceJson;
    map['source'] = event.source;
    map['confidence'] = event.confidence;
    map['updatedAt'] = event.updatedAt;
    return map;
  }

  private characterRelationMap(relation: BookCharacterRelation): Record<string, Object> {
    const map: Record<string, Object> = {};
    map['id'] = relation.id;
    map['fromCharacterId'] = relation.fromCharacterId;
    map['toCharacterId'] = relation.toCharacterId;
    map['relationType'] = relation.relationType;
    map['summary'] = relation.summary;
    map['attitude'] = relation.attitude;
    map['evidenceJson'] = relation.evidenceJson;
    map['chapterIndex'] = relation.chapterIndex ?? -1;
    map['status'] = relation.status;
    map['source'] = relation.source;
    map['confidence'] = relation.confidence;
    map['updatedAt'] = relation.updatedAt;
    return map;
  }

  private knowledgeEntryMap(entry: BookKnowledgeEntry): Record<string, Object> {
    const map: Record<string, Object> = {};
    map['id'] = entry.id;
    map['type'] = entry.type;
    map['title'] = entry.title;
    map['keywordsJson'] = entry.keywordsJson;
    map['content'] = entry.content;
    map['scopeStartChapter'] = entry.scopeStartChapter ?? -1;
    map['scopeEndChapter'] = entry.scopeEndChapter ?? -1;
    map['priority'] = entry.priority;
    map['source'] = entry.source;
    map['confidence'] = entry.confidence;
    map['evidenceJson'] = entry.evidenceJson;
    map['updatedAt'] = entry.updatedAt;
    return map;
  }

  private outlineNodeMap(node: BookOutlineNode): Record<string, Object> {
    const map: Record<string, Object> = {};
    map['id'] = node.id;
    map['parentId'] = node.parentId ?? '';
    map['nodeType'] = node.nodeType;
    map['title'] = node.title;
    map['summary'] = node.summary;
    map['startChapterIndex'] = node.startChapterIndex ?? -1;
    map['endChapterIndex'] = node.endChapterIndex ?? -1;
    map['order'] = node.order;
    map['source'] = node.source;
    map['confidence'] = node.confidence;
    map['updatedAt'] = node.updatedAt;
    return map;
  }

  private memoryMap(memory: AiMemory): Record<string, Object> {
    const map: Record<string, Object> = {};
    map['key'] = memory.key;
    map['value'] = memory.value;
    map['scope'] = memory.conversationId.length === 0 ? 'global' : 'conversation';
    return map;
  }

  // ---------------- 参数与文本辅助 ----------------

  /** 上游 `String.toJsonObject()`：解析失败当空对象（参数全部取默认值）。 */
  private parseArgs(raw: string): Record<string, Object> {
    if (raw.trim().length === 0) {
      return {};
    }
    try {
      return JSON.parse(raw) as Record<string, Object>;
    } catch (error) {
      return {};
    }
  }

  /** 上游 `JsonObject.string(name)`：非字符串一律当空串。 */
  private argString(args: Record<string, Object>, name: string): string {
    const value = args[name];
    return typeof value === 'string' ? value : '';
  }

  /**
   * 上游 `JsonObject.int(name, default)`：`runCatching { asInt }.getOrNull() ?: default`。
   * 数字字符串也接受（模型常把整数写成 "12"），与上游 `asInt` 的宽松解析一致。
   */
  private argInt(args: Record<string, Object>, name: string, fallback: number): number {
    const value = args[name];
    if (typeof value === 'number' && Number.isFinite(value)) {
      return Math.trunc(value);
    }
    if (typeof value === 'string') {
      const parsed = Number.parseInt(value, 10);
      return Number.isNaN(parsed) ? fallback : parsed;
    }
    return fallback;
  }

  private argFloat(args: Record<string, Object>, name: string, fallback: number): number {
    const value = args[name];
    if (typeof value === 'number' && Number.isFinite(value)) {
      return value;
    }
    if (typeof value === 'string') {
      const parsed = Number.parseFloat(value);
      return Number.isNaN(parsed) ? fallback : parsed;
    }
    return fallback;
  }

  /** 上游 `coerceIn(min, max)`。 */
  private clamp(value: number, min: number, max: number): number {
    if (value < min) {
      return min;
    }
    if (value > max) {
      return max;
    }
    return value;
  }

  /** 上游 `String.excerptAround(index, maxChars)`。 */
  private excerptAround(content: string, index: number, maxChars: number): string {
    if (content.length <= maxChars) {
      return content.trim();
    }
    const start = Math.max(0, index - Math.floor(maxChars / 2));
    const end = Math.min(content.length, start + maxChars);
    return content.slice(start, end).trim();
  }

  private findChapter(chapters: BookChapter[], index: number): BookChapter | undefined {
    for (let cursor = 0; cursor < chapters.length; cursor++) {
      const chapter = chapters[cursor];
      if (chapter !== undefined && chapter.index === index) {
        return chapter;
      }
    }
    return undefined;
  }

  /** 上游 `Uuid.random()` 的本地对应物（与 `BookKnowledgeRepository.newBkId` 同式）。 */
  private newId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
  }

  /** 上游 `"""{"error":"..."}"""`：固定格式的错误体。 */
  private errorJson(message: string): string {
    const out: Record<string, Object> = {};
    out['error'] = message;
    return JSON.stringify(out);
  }

  private errorText(error: Object): string {
    return error instanceof Error ? error.message : String(error);
  }
}
