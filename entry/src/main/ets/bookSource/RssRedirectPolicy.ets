/**
 * RSS 阅读页的重定向策略。
 *
 * 上游：app/src/main/java/io/legado/app/ui/rss/read/RedirectPolicy.kt（27 行，全文照搬）。
 * 六个取值、`fromString` 忽略大小写且兜底 ALLOW_ALL、`title()` 的六个中文标题都逐字对齐。
 */
export type RssRedirectPolicy =
  | 'ALLOW_ALL'
  | 'ASK_ALWAYS'
  | 'ASK_CROSS_ORIGIN'
  | 'BLOCK_CROSS_ORIGIN'
  | 'BLOCK_ALL'
  | 'ASK_SAME_DOMAIN_BLOCK_CROSS';

/** 枚举顺序；上游 `enum class RedirectPolicy` 的 entries 顺序。 */
export const RSS_REDIRECT_POLICIES: RssRedirectPolicy[] = [
  'ALLOW_ALL',
  'ASK_ALWAYS',
  'ASK_CROSS_ORIGIN',
  'BLOCK_CROSS_ORIGIN',
  'BLOCK_ALL',
  'ASK_SAME_DOMAIN_BLOCK_CROSS'
];

/** 上游 `RedirectPolicy.fromString`：忽略大小写匹配，找不到兜底 ALLOW_ALL。 */
export function rssRedirectPolicyFrom(value: string): RssRedirectPolicy {
  const upper = value.trim().toUpperCase();
  for (let index = 0; index < RSS_REDIRECT_POLICIES.length; index++) {
    if (RSS_REDIRECT_POLICIES[index] === upper) {
      return RSS_REDIRECT_POLICIES[index];
    }
  }
  return 'ALLOW_ALL';
}

/** 上游 `RedirectPolicy.title()` 六个中文标题。 */
export function rssRedirectPolicyTitle(policy: RssRedirectPolicy): string {
  if (policy === 'ASK_ALWAYS') { return '总是询问'; }
  if (policy === 'ASK_CROSS_ORIGIN') { return '跨域询问'; }
  if (policy === 'ASK_SAME_DOMAIN_BLOCK_CROSS') { return '同域询问，跨域拦截'; }
  if (policy === 'BLOCK_CROSS_ORIGIN') { return '拦截跨域'; }
  if (policy === 'BLOCK_ALL') { return '拦截所有'; }
  return '允许所有跳转';
}
