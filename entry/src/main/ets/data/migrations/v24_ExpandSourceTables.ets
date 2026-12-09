import { relationalStore } from '@kit.ArkData';
import { RdbMigration } from './RdbMigration';
import { Strings } from '../../lib/Strings';

/**
 * v24：六张「JSON 折叠」表展开成上游 Room 的逐列结构。
 *
 * 背景：批1 之前，本地把 book_sources / rssSources / rssStars / ruleSubs / servers
 * 的绝大部分字段折叠进一列 `sourceJson`（整条条目的 JSON 文本），rssArticles 则把
 * `group` 叫成 `groupName`。这与上游 Room 导出的权威 schema
 * （`legado-with-MD3/app/schemas/io.legado.app.data.AppDatabase/133.json`）不一致：
 * 上游 DAO 的 SQL 大量依赖列级条件（`where enabledExplore = 1`、`trim(exploreUrl) <> ''`、
 * `bookUrlPattern != 'NONE'`），折叠进 JSON 后这些条件无法在 SQL 里表达。
 *
 * 本迁移做两件事：
 * 1. 把旧表的每一行按 `json_extract(sourceJson, '$.列名')` 拆回逐列；
 * 2. 用上游 createSql 重建表（含索引），旧表改名后删除。
 *
 * 建表语句在本文件里再抄一遍而不是引用 `RdbSchema.createXxx`：
 * 迁移必须是「写下去就不再变」的历史快照，否则以后 RdbSchema 再加列，
 * 这条迁移就会跟着变，已经升级过的库与没升级过的库会得到不同结果。
 *
 * 幂等：用「目标表是否已有新列」判断是否已迁移过，已迁移的直接跳过。
 * 整个迁移包在一个事务里，中途失败会回滚，不会留下半张表。
 */
export class RdbMigrationV24 implements RdbMigration {
  readonly toVersion: number = 24;
  readonly description: string = '六张 JSON 折叠表展开成上游逐列结构（json_extract 回填）';

  async run(store: relationalStore.RdbStore): Promise<void> {
    // 逐个判断，避免整段跳过：某张表已经是新结构时其余表仍需要迁移。
    await RdbMigrationV24.rebuildBookSources(store);
    await RdbMigrationV24.rebuildRssSources(store);
    await RdbMigrationV24.rebuildRssStars(store);
    await RdbMigrationV24.rebuildRssArticles(store);
    await RdbMigrationV24.rebuildRuleSubs(store);
    await RdbMigrationV24.rebuildServers(store);
  }

  // ===== book_sources：7 列（含 sourceJson）→ 上游 33 列 =====

  private static async rebuildBookSources(store: relationalStore.RdbStore): Promise<void> {
    // enabledExplore 是上游 33 列里独有的一列，旧表没有；有它就说明已经迁移过。
    if (await RdbMigrationV24.hasColumn(store, 'book_sources', 'enabledExplore')) {
      return;
    }
    const sql = `CREATE TABLE \`book_sources\` (` +
      `\`bookSourceUrl\` TEXT NOT NULL, ` +
      `\`bookSourceName\` TEXT NOT NULL DEFAULT '', ` +
      `\`bookSourceGroup\` TEXT, ` +
      `\`bookSourceType\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`bookUrlPattern\` TEXT, ` +
      `\`customOrder\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`enabled\` INTEGER NOT NULL DEFAULT 1, ` +
      `\`enabledExplore\` INTEGER NOT NULL DEFAULT 1, ` +
      `\`jsLib\` TEXT, ` +
      `\`enabledCookieJar\` INTEGER, ` +
      `\`concurrentRate\` TEXT, ` +
      `\`header\` TEXT, ` +
      `\`loginUrl\` TEXT, ` +
      `\`loginUi\` TEXT, ` +
      `\`loginCheckJs\` TEXT, ` +
      `\`coverDecodeJs\` TEXT, ` +
      `\`bookSourceComment\` TEXT, ` +
      `\`variableComment\` TEXT, ` +
      `\`lastUpdateTime\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`respondTime\` INTEGER NOT NULL DEFAULT 180000, ` +
      `\`weight\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`exploreUrl\` TEXT, ` +
      `\`exploreScreen\` TEXT, ` +
      `\`ruleExplore\` TEXT, ` +
      `\`searchUrl\` TEXT, ` +
      `\`ruleSearch\` TEXT, ` +
      `\`ruleBookInfo\` TEXT, ` +
      `\`ruleToc\` TEXT, ` +
      `\`ruleContent\` TEXT, ` +
      `\`ruleReview\` TEXT, ` +
      `\`eventListener\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`customButton\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`homepageModules\` TEXT, ` +
      `PRIMARY KEY(\`bookSourceUrl\`))`;
    // 六个标量列旧表本来就有，直接搬；其余 27 列从 JSON 拆。
    // json_extract 遇到非法 JSON 会抛错，所以先 json_valid 兜住（CASE 是短路的）。
    const copy = `INSERT INTO \`book_sources\` (` +
      `\`bookSourceUrl\`, \`bookSourceName\`, \`bookSourceGroup\`, \`bookSourceType\`, ` +
      `\`bookUrlPattern\`, \`customOrder\`, \`enabled\`, \`enabledExplore\`, \`jsLib\`, ` +
      `\`enabledCookieJar\`, \`concurrentRate\`, \`header\`, \`loginUrl\`, \`loginUi\`, ` +
      `\`loginCheckJs\`, \`coverDecodeJs\`, \`bookSourceComment\`, \`variableComment\`, ` +
      `\`lastUpdateTime\`, \`respondTime\`, \`weight\`, \`exploreUrl\`, \`exploreScreen\`, ` +
      `\`ruleExplore\`, \`searchUrl\`, \`ruleSearch\`, \`ruleBookInfo\`, \`ruleToc\`, ` +
      `\`ruleContent\`, \`ruleReview\`, \`eventListener\`, \`customButton\`, \`homepageModules\`) ` +
      `SELECT \`bookSourceUrl\`, \`bookSourceName\`, \`bookSourceGroup\`, \`bookSourceType\`, ` +
      `${RdbMigrationV24.jsonCol('bookUrlPattern', 'NULL')}, \`customOrder\`, \`enabled\`, ` +
      `${RdbMigrationV24.jsonCol('enabledExplore', '1')}, ` +
      `${RdbMigrationV24.jsonCol('jsLib', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('enabledCookieJar', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('concurrentRate', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('header', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('loginUrl', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('loginUi', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('loginCheckJs', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('coverDecodeJs', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('bookSourceComment', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('variableComment', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('lastUpdateTime', '0')}, ` +
      `${RdbMigrationV24.jsonCol('respondTime', '180000')}, ` +
      `${RdbMigrationV24.jsonCol('weight', '0')}, ` +
      `${RdbMigrationV24.jsonCol('exploreUrl', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('exploreScreen', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleExplore', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('searchUrl', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleSearch', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleBookInfo', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleToc', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleContent', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleReview', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('eventListener', '0')}, ` +
      `${RdbMigrationV24.jsonCol('customButton', '0')}, ` +
      `${RdbMigrationV24.jsonCol('homepageModules', 'NULL')} ` +
      `FROM \`book_sources_v23\``;
    const index = `CREATE INDEX IF NOT EXISTS index_book_sources_bookSourceUrl ` +
      `ON \`book_sources\` (\`bookSourceUrl\`)`;
    await RdbMigrationV24.rebuild(store, 'book_sources', sql, copy, [index]);
  }

  // ===== rssSources：6 列（含 sourceJson）→ 上游 45 列 =====

  private static async rebuildRssSources(store: relationalStore.RdbStore): Promise<void> {
    // sourceIcon 是上游 45 列里旧表没有的一列。
    if (await RdbMigrationV24.hasColumn(store, 'rssSources', 'sourceIcon')) {
      return;
    }
    const sql = `CREATE TABLE \`rssSources\` (` +
      `\`sourceUrl\` TEXT NOT NULL, ` +
      `\`sourceName\` TEXT NOT NULL DEFAULT '', ` +
      `\`sourceIcon\` TEXT NOT NULL DEFAULT '', ` +
      `\`sourceGroup\` TEXT, ` +
      `\`sourceComment\` TEXT, ` +
      `\`enabled\` INTEGER NOT NULL DEFAULT 1, ` +
      `\`variableComment\` TEXT, ` +
      `\`jsLib\` TEXT, ` +
      `\`enabledCookieJar\` INTEGER, ` +
      `\`concurrentRate\` TEXT, ` +
      `\`header\` TEXT, ` +
      `\`loginUrl\` TEXT, ` +
      `\`loginUi\` TEXT, ` +
      `\`loginCheckJs\` TEXT, ` +
      `\`coverDecodeJs\` TEXT, ` +
      `\`sortUrl\` TEXT, ` +
      `\`singleUrl\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`articleStyle\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`ruleArticles\` TEXT, ` +
      `\`ruleNextPage\` TEXT, ` +
      `\`ruleTitle\` TEXT, ` +
      `\`rulePubDate\` TEXT, ` +
      `\`ruleDescription\` TEXT, ` +
      `\`ruleImage\` TEXT, ` +
      `\`ruleLink\` TEXT, ` +
      `\`ruleContent\` TEXT, ` +
      `\`contentWhitelist\` TEXT, ` +
      `\`contentBlacklist\` TEXT, ` +
      `\`shouldOverrideUrlLoading\` TEXT, ` +
      `\`style\` TEXT, ` +
      `\`enableJs\` INTEGER NOT NULL DEFAULT 1, ` +
      `\`loadWithBaseUrl\` INTEGER NOT NULL DEFAULT 1, ` +
      `\`injectJs\` TEXT, ` +
      `\`preloadJs\` TEXT, ` +
      `\`startHtml\` TEXT, ` +
      `\`startStyle\` TEXT, ` +
      `\`startJs\` TEXT, ` +
      `\`showWebLog\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`lastUpdateTime\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`customOrder\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`type\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`preload\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`cacheFirst\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`searchUrl\` TEXT, ` +
      `\`redirectPolicy\` TEXT NOT NULL DEFAULT 'ASK_CROSS_ORIGIN', ` +
      `PRIMARY KEY(\`sourceUrl\`))`;
    const copy = `INSERT INTO \`rssSources\` (` +
      `\`sourceUrl\`, \`sourceName\`, \`sourceIcon\`, \`sourceGroup\`, \`sourceComment\`, ` +
      `\`enabled\`, \`variableComment\`, \`jsLib\`, \`enabledCookieJar\`, \`concurrentRate\`, ` +
      `\`header\`, \`loginUrl\`, \`loginUi\`, \`loginCheckJs\`, \`coverDecodeJs\`, ` +
      `\`sortUrl\`, \`singleUrl\`, \`articleStyle\`, \`ruleArticles\`, \`ruleNextPage\`, ` +
      `\`ruleTitle\`, \`rulePubDate\`, \`ruleDescription\`, \`ruleImage\`, \`ruleLink\`, ` +
      `\`ruleContent\`, \`contentWhitelist\`, \`contentBlacklist\`, \`shouldOverrideUrlLoading\`, ` +
      `\`style\`, \`enableJs\`, \`loadWithBaseUrl\`, \`injectJs\`, \`preloadJs\`, ` +
      `\`startHtml\`, \`startStyle\`, \`startJs\`, \`showWebLog\`, \`lastUpdateTime\`, ` +
      `\`customOrder\`, \`type\`, \`preload\`, \`cacheFirst\`, \`searchUrl\`, \`redirectPolicy\`) ` +
      `SELECT \`sourceUrl\`, \`sourceName\`, ${RdbMigrationV24.jsonCol('sourceIcon', "''")}, ` +
      `\`sourceGroup\`, ${RdbMigrationV24.jsonCol('sourceComment', 'NULL')}, ` +
      `\`enabled\`, ${RdbMigrationV24.jsonCol('variableComment', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('jsLib', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('enabledCookieJar', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('concurrentRate', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('header', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('loginUrl', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('loginUi', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('loginCheckJs', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('coverDecodeJs', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('sortUrl', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('singleUrl', '0')}, ` +
      `${RdbMigrationV24.jsonCol('articleStyle', '0')}, ` +
      `${RdbMigrationV24.jsonCol('ruleArticles', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleNextPage', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleTitle', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('rulePubDate', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleDescription', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleImage', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleLink', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('ruleContent', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('contentWhitelist', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('contentBlacklist', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('shouldOverrideUrlLoading', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('style', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('enableJs', '1')}, ` +
      `${RdbMigrationV24.jsonCol('loadWithBaseUrl', '1')}, ` +
      `${RdbMigrationV24.jsonCol('injectJs', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('preloadJs', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('startHtml', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('startStyle', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('startJs', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('showWebLog', '0')}, ` +
      `${RdbMigrationV24.jsonCol('lastUpdateTime', '0')}, ` +
      `\`customOrder\`, ${RdbMigrationV24.jsonCol('type', '0')}, ` +
      `${RdbMigrationV24.jsonCol('preload', '0')}, ` +
      `${RdbMigrationV24.jsonCol('cacheFirst', '0')}, ` +
      `${RdbMigrationV24.jsonCol('searchUrl', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('redirectPolicy', "'ASK_CROSS_ORIGIN'")} ` +
      `FROM \`rssSources_v23\``;
    const index = `CREATE INDEX IF NOT EXISTS index_rssSources_sourceUrl ` +
      `ON \`rssSources\` (\`sourceUrl\`)`;
    await RdbMigrationV24.rebuild(store, 'rssSources', sql, copy, [index]);
  }

  // ===== rssStars：9 列（groupName + sourceJson）→ 上游 13 列（group） =====

  private static async rebuildRssStars(store: relationalStore.RdbStore): Promise<void> {
    // pubDate 是上游 13 列里旧表没有的一列。
    if (await RdbMigrationV24.hasColumn(store, 'rssStars', 'pubDate')) {
      return;
    }
    const sql = `CREATE TABLE \`rssStars\` (` +
      `\`origin\` TEXT NOT NULL, ` +
      `\`sort\` TEXT NOT NULL, ` +
      `\`title\` TEXT NOT NULL, ` +
      `\`starTime\` INTEGER NOT NULL, ` +
      `\`link\` TEXT NOT NULL, ` +
      `\`pubDate\` TEXT, ` +
      `\`description\` TEXT, ` +
      `\`content\` TEXT, ` +
      `\`image\` TEXT, ` +
      // 列默认值是 schema 的一部分，不是界面文案：上游 `RssStar.kt:25` 写的是
      // `@ColumnInfo(defaultValue = "默认分组")`，建表语句里就是这串字面量。
      // 不能换成 `Strings.get(...)` —— 那会被当成 SQL 文本原样执行，建表直接语法错。
      `\`group\` TEXT NOT NULL DEFAULT '默认分组', ` +
      `\`variable\` TEXT, ` +
      `\`type\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`durPos\` INTEGER NOT NULL DEFAULT 0, ` +
      `PRIMARY KEY(\`origin\`, \`link\`))`;
    // 旧的 groupName 就是上游的 `group`（本地当年只是改了列名），直接搬，不再从 JSON 猜。
    const copy = `INSERT INTO \`rssStars\` (` +
      `\`origin\`, \`sort\`, \`title\`, \`starTime\`, \`link\`, \`pubDate\`, ` +
      `\`description\`, \`content\`, \`image\`, \`group\`, \`variable\`, \`type\`, \`durPos\`) ` +
      `SELECT \`origin\`, \`sort\`, \`title\`, \`starTime\`, \`link\`, ` +
      `${RdbMigrationV24.jsonCol('pubDate', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('description', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('content', 'NULL')}, ` +
      `${RdbMigrationV24.jsonCol('image', 'NULL')}, ` +
      `\`groupName\`, ${RdbMigrationV24.jsonCol('variable', 'NULL')}, \`type\`, \`durPos\` ` +
      `FROM \`rssStars_v23\``;
    await RdbMigrationV24.rebuild(store, 'rssStars', sql, copy, []);
  }

  // ===== rssArticles：14 列（groupName）→ 上游 14 列（group） =====

  private static async rebuildRssArticles(store: relationalStore.RdbStore): Promise<void> {
    // 旧表只有 groupName，新表只有 group；有 group 就说明已经迁移过。
    if (await RdbMigrationV24.hasColumn(store, 'rssArticles', 'group')) {
      return;
    }
    const sql = `CREATE TABLE \`rssArticles\` (` +
      `\`origin\` TEXT NOT NULL, ` +
      `\`sort\` TEXT NOT NULL, ` +
      `\`title\` TEXT NOT NULL, ` +
      `\`order\` INTEGER NOT NULL, ` +
      `\`link\` TEXT NOT NULL, ` +
      `\`pubDate\` TEXT, ` +
      `\`description\` TEXT, ` +
      `\`content\` TEXT, ` +
      `\`image\` TEXT, ` +
      // 同 rssStars：上游 `RssArticle.kt:24` 的 `@ColumnInfo(defaultValue = "默认分组")`。
      `\`group\` TEXT NOT NULL DEFAULT '默认分组', ` +
      `\`read\` INTEGER NOT NULL, ` +
      `\`variable\` TEXT, ` +
      `\`type\` INTEGER NOT NULL DEFAULT 0, ` +
      `\`durPos\` INTEGER NOT NULL DEFAULT 0, ` +
      `PRIMARY KEY(\`origin\`, \`link\`, \`sort\`))`;
    // 这张表旧版没有 sourceJson 折叠，全部列都在，只是 groupName 要改名成 group。
    const copy = `INSERT INTO \`rssArticles\` (` +
      `\`origin\`, \`sort\`, \`title\`, \`order\`, \`link\`, \`pubDate\`, ` +
      `\`description\`, \`content\`, \`image\`, \`group\`, \`read\`, \`variable\`, \`type\`, \`durPos\`) ` +
      `SELECT \`origin\`, \`sort\`, \`title\`, \`order\`, \`link\`, \`pubDate\`, ` +
      `\`description\`, \`content\`, \`image\`, \`groupName\`, \`read\`, \`variable\`, \`type\`, \`durPos\` ` +
      `FROM \`rssArticles_v23\``;
    await RdbMigrationV24.rebuild(store, 'rssArticles', sql, copy, []);
  }

  // ===== ruleSubs：7 列（sourceJson）→ 上游 7 列（update） =====

  private static async rebuildRuleSubs(store: relationalStore.RdbStore): Promise<void> {
    // 上游末列叫 `update`，旧表叫 sourceJson；有 update 就说明已经迁移过。
    if (await RdbMigrationV24.hasColumn(store, 'ruleSubs', 'update')) {
      return;
    }
    const sql = `CREATE TABLE \`ruleSubs\` (` +
      `\`id\` INTEGER NOT NULL, ` +
      `\`name\` TEXT NOT NULL, ` +
      `\`url\` TEXT NOT NULL, ` +
      `\`type\` INTEGER NOT NULL, ` +
      `\`customOrder\` INTEGER NOT NULL, ` +
      `\`autoUpdate\` INTEGER NOT NULL, ` +
      `\`update\` INTEGER NOT NULL, ` +
      `PRIMARY KEY(\`id\`))`;
    const copy = `INSERT INTO \`ruleSubs\` (` +
      `\`id\`, \`name\`, \`url\`, \`type\`, \`customOrder\`, \`autoUpdate\`, \`update\`) ` +
      `SELECT \`id\`, \`name\`, \`url\`, \`type\`, \`customOrder\`, \`autoUpdate\`, ` +
      `${RdbMigrationV24.jsonCol('update', '0')} ` +
      `FROM \`ruleSubs_v23\``;
    await RdbMigrationV24.rebuild(store, 'ruleSubs', sql, copy, []);
  }

  // ===== servers：6 列（sourceJson）→ 上游 5 列（type 是 TEXT） =====

  private static async rebuildServers(store: relationalStore.RdbStore): Promise<void> {
    // 新表没有 sourceJson，旧表一定有；用它的存在与否判断。
    if (!(await RdbMigrationV24.hasColumn(store, 'servers', 'sourceJson'))) {
      return;
    }
    const sql = `CREATE TABLE \`servers\` (` +
      `\`id\` INTEGER NOT NULL, ` +
      `\`name\` TEXT NOT NULL, ` +
      `\`type\` TEXT NOT NULL, ` +
      `\`config\` TEXT, ` +
      `\`sortNumber\` INTEGER NOT NULL, ` +
      `PRIMARY KEY(\`id\`))`;
    // 上游 `type` 是枚举名（本地只有 WEBDAV）。旧库这一列恒为 0，
    // 若 JSON 里存的是字符串就沿用，否则按 WEBDAV 归一。
    const typeExpr = `CASE WHEN json_valid(\`sourceJson\`) AND ` +
      `typeof(json_extract(\`sourceJson\`, '$.type')) = 'text' ` +
      `THEN json_extract(\`sourceJson\`, '$.type') ELSE 'WEBDAV' END`;
    const copy = `INSERT INTO \`servers\` (\`id\`, \`name\`, \`type\`, \`config\`, \`sortNumber\`) ` +
      `SELECT \`id\`, \`name\`, ${typeExpr}, \`config\`, \`sortNumber\` ` +
      `FROM \`servers_v23\``;
    const index = `CREATE INDEX IF NOT EXISTS \`index_servers_sortNumber\` ` +
      `ON \`servers\` (\`sortNumber\`)`;
    await RdbMigrationV24.rebuild(store, 'servers', sql, copy, [index]);
  }

  // ===== 公共步骤 =====

  /**
   * 重建一张表：旧表改名 → 建新表 → 搬数据 → 删旧表 → 建索引。
   *
   * 顺序不能换：先删旧表再建索引，是因为旧表上的同名索引会跟着改名后的表留下来，
   * `CREATE INDEX IF NOT EXISTS` 会误以为索引已存在而跳过，随后 DROP 旧表又把索引带走，
   * 结果新表没有索引。
   *
   * 整段包在事务里：中途失败回滚，库还停在旧结构，下次启动可以重试。
   */
  private static async rebuild(
    store: relationalStore.RdbStore,
    table: string,
    createSql: string,
    copySql: string,
    indexSqls: string[]
  ): Promise<void> {
    const backup = `${table}_v23`;
    store.beginTransaction();
    try {
      // 上次迁移中断可能留下备份表，先清掉，避免 RENAME 撞名。
      await store.executeSql(`DROP TABLE IF EXISTS \`${backup}\``);
      await store.executeSql(`ALTER TABLE \`${table}\` RENAME TO \`${backup}\``);
      await store.executeSql(createSql);
      await store.executeSql(copySql);
      await store.executeSql(`DROP TABLE \`${backup}\``);
      for (let i = 0; i < indexSqls.length; i++) {
        const indexSql = indexSqls[i];
        if (indexSql === undefined) { continue; }
        await store.executeSql(indexSql);
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  /**
   * 从旧表的 `sourceJson` 列取一个字段，取不到用 fallback。
   *
   * 用 CASE 包住 json_valid：SQLite 的 json_extract 遇到非法 JSON 会直接抛错，
   * 一条脏数据就能让整个迁移失败；CASE 是短路的，非法时根本不执行 json_extract。
   * 另外空字符串 `''` 不是合法 JSON，也走 fallback。
   */
  private static jsonCol(column: string, fallback: string): string {
    return `CASE WHEN json_valid(\`sourceJson\`) THEN ` +
      `COALESCE(json_extract(\`sourceJson\`, '$.${column}'), ${fallback}) ELSE ${fallback} END`;
  }

  /** 表里有没有这一列；表不存在时返回 false。 */
  private static async hasColumn(
    store: relationalStore.RdbStore,
    table: string,
    column: string
  ): Promise<boolean> {
    const resultSet = await store.querySql(`PRAGMA table_info(\`${table}\`)`);
    try {
      const nameIndex = resultSet.getColumnIndex('name');
      while (resultSet.goToNextRow()) {
        if (resultSet.getString(nameIndex) === column) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      resultSet.close();
    }
  }
}
