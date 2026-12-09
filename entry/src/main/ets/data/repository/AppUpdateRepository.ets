import { bundleManager } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { SourceHttp } from '../../bookSource/SourceHttp';
import { AppLog } from '../../lib/AppLog';

/**
 * 应用更新检查。对齐上游三份文件：
 *   - `help/update/AppUpdate.kt`（25 行）：`UpdateInfo` 与检查接口；
 *   - `help/update/AppReleaseInfo.kt`（110 行）：`AppReleaseInfo` / `AppVariant` /
 *     `GithubRelease` / `Asset` 与 ABI 兼容性选择；
 *   - `help/update/AppUpdateGitHub.kt`（305 行）：清单优先、API 兜底的检查流程，
 *     SemVer 比较、限流文案、tag 精确查询。
 *
 * 两处**平台差异**（上游没有、本地必须有，都在调用点注明依据）：
 *   ① 检查目标仓库。上游写死 `HapeLee/legado-with-MD3`（Android 版），其 release 资产是
 *      APK；鸿蒙侧装不了 APK，装的是 HAP，所以目标仓库改成鸿蒙移植仓
 *      `hbxs0571/legado-with-md3-harmonyos`（`git remote -v` 实证）。
 *   ② 资产有效判定。上游只认 `contentType == "application/vnd.android.package-archive"`
 *      且 `state == "uploaded"`；鸿蒙 release 上传的是 `.hap`，GitHub 给它的
 *      contentType 是 `application/octet-stream`，所以判定改成「Android APK 类型，
 *      或文件名以 `.hap` 结尾」，两种都认（同一仓库里两种资产并存时不漏）。
 *
 * 其余（清单优先 2.5s 超时、API 兜底、SemVer 预发布比较、403/429 限流文案、
 * `versionCompare > 0` 才认为有新版本、超时 10s）逐行照抄上游。
 */

/** 上游 `AppUpdate.UpdateInfo`。 */
export interface UpdateInfo {
  tagName: string;
  updateLog: string;
  downloadUrl: string;
  fileName: string;
}

/** 上游 `AppVariant`。 */
export enum AppVariant {
  OFFICIAL = 'OFFICIAL',
  BETA_RELEASE = 'BETA_RELEASE',
  ALL = 'ALL',
  UNKNOWN = 'UNKNOWN'
}

/** 上游 `AppReleaseInfo`。 */
export interface AppReleaseInfo {
  appVariant: AppVariant;
  createdAt: number;
  note: string;
  name: string;
  downloadUrl: string;
  assetUrl: string;
  versionName: string;
}

/** 上游 `Asset`。 */
interface GithubAsset {
  apkUrl: string;
  contentType: string;
  createdAt: string;
  downloadCount: number;
  id: number;
  name: string;
  state: string;
  url: string;
}

/** 上游 `GithubRelease`。 */
interface GithubRelease {
  assets: GithubAsset[];
  body: string;
  isPreRelease: boolean;
  tagName: string;
  name: string;
  createdAt: string;
}

/** 上游 `repoPath`：换成鸿蒙移植仓（见文件头平台差异①）。 */
const REPO_PATH: string = 'hbxs0571/legado-with-md3-harmonyos';
const GITHUB_API_BASE_URL: string = `https://api.github.com/repos/${REPO_PATH}/releases`;
const UPDATE_MANIFEST_BASE_URL: string = `https://raw.githubusercontent.com/${REPO_PATH}/update-manifests`;
/** 上游 `manifestTimeoutMillis`。 */
const MANIFEST_TIMEOUT_MILLIS: number = 2500;
/** 上游 `check` 的 `.timeout(10000)`。 */
const CHECK_TIMEOUT_MILLIS: number = 10000;
/** 上游 `releaseAbis`（顺序即优先级）。 */
const RELEASE_ABIS: string[] = ['arm64-v8a', 'armeabi-v7a', 'x86_64', 'armeabi', 'x86'];
/** 上游 `Asset.isValid` 的 contentType。 */
const ANDROID_PACKAGE_CONTENT_TYPE: string = 'application/vnd.android.package-archive';
/** 鸿蒙安装包后缀（见文件头平台差异②）。 */
const HARMONY_PACKAGE_SUFFIX: string = '.hap';
/** 上游 `"获取新版本出错"`。 */
const FETCH_RELEASE_FAILED: string = '获取新版本出错';
/** 上游 `"已是最新版本"`。 */
const ALREADY_LATEST: string = '已是最新版本';

/** 上游 `SemVer`（含预发布段的逐段比较）。 */
class SemVer {
  major: number;
  minor: number;
  patch: number;
  preRelease: string | undefined;

  constructor(major: number, minor: number, patch: number, preRelease: string | undefined) {
    this.major = major;
    this.minor = minor;
    this.patch = patch;
    this.preRelease = preRelease;
  }

  static parse(version: string): SemVer {
    const match = new RegExp('(\\d+)\\.(\\d+)\\.(\\d+)(?:[-_]([\\w.]+))?').exec(version);
    if (match === null) {
      throw new Error(`Invalid version: ${version}`);
    }
    const pre = match[4];
    return new SemVer(Number.parseInt(match[1], 10), Number.parseInt(match[2], 10),
      Number.parseInt(match[3], 10), pre !== undefined && pre.length > 0 ? pre : undefined);
  }

  /** 上游 `compareTo`：主次补直接比，再比预发布段（无预发布 > 有预发布）。 */
  compareTo(other: SemVer): number {
    if (this.major !== other.major) { return this.major - other.major; }
    if (this.minor !== other.minor) { return this.minor - other.minor; }
    if (this.patch !== other.patch) { return this.patch - other.patch; }
    const left = this.preRelease;
    const right = other.preRelease;
    if (left === undefined && right !== undefined) { return 1; }
    if (left !== undefined && right === undefined) { return -1; }
    if (left === undefined && right === undefined) { return 0; }
    const leftParts = (left as string).split('.');
    const rightParts = (right as string).split('.');
    const maxLength = Math.max(leftParts.length, rightParts.length);
    for (let index = 0; index < maxLength; index++) {
      const a = index < leftParts.length ? leftParts[index] : undefined;
      const b = index < rightParts.length ? rightParts[index] : undefined;
      if (a === undefined) { return -1; }
      if (b === undefined) { return 1; }
      const aIsNumber = /^\d+$/.test(a);
      const bIsNumber = /^\d+$/.test(b);
      if (aIsNumber && bIsNumber) {
        const diff = Number.parseInt(a, 10) - Number.parseInt(b, 10);
        if (diff !== 0) { return diff; }
      } else {
        const cmp = a < b ? -1 : (a > b ? 1 : 0);
        if (cmp !== 0) { return cmp; }
      }
    }
    return 0;
  }
}

/** 上游 `String.versionCompare(other)`。 */
export function versionCompare(version: string, other: string): number {
  return SemVer.parse(version).compareTo(SemVer.parse(other));
}

/** 上游 `Asset.releaseAbi`：名字里第一个命中的 ABI。 */
function releaseAbiOf(asset: GithubAsset): string | undefined {
  const lower = asset.name.toLowerCase();
  for (const abi of RELEASE_ABIS) {
    if (lower.includes(abi.toLowerCase())) { return abi; }
  }
  return undefined;
}

/** 上游 `Asset.isValid`（含平台差异②）。 */
function isAssetValid(asset: GithubAsset): boolean {
  if (asset.state !== 'uploaded') { return false; }
  if (asset.contentType === ANDROID_PACKAGE_CONTENT_TYPE) { return true; }
  return asset.name.toLowerCase().endsWith(HARMONY_PACKAGE_SUFFIX);
}

/** 上游 `selectCompatibleAssets`：按设备 ABI 优先匹配，最后回落到无 ABI 标记的资产。 */
export function selectCompatibleAssets(assets: GithubAsset[], supportedAbis: string[]): GithubAsset[] {
  const validAssets = assets.filter((asset: GithubAsset): boolean => isAssetValid(asset));
  for (const supportedAbi of supportedAbis) {
    const matching = validAssets.filter((asset: GithubAsset): boolean => {
      const abi = releaseAbiOf(asset);
      return abi !== undefined && abi.toLowerCase() === supportedAbi.toLowerCase();
    });
    if (matching.length > 0) { return matching; }
  }
  return validAssets.filter((asset: GithubAsset): boolean => releaseAbiOf(asset) === undefined);
}

/** 上游 `Asset.assetToAppReleaseInfo`。 */
function assetToAppReleaseInfo(asset: GithubAsset, preRelease: boolean, note: string,
  version: string): AppReleaseInfo {
  let createdAt = 0;
  const parsed = Date.parse(asset.createdAt);
  if (!Number.isNaN(parsed)) { createdAt = parsed; }
  return {
    appVariant: preRelease ? AppVariant.BETA_RELEASE : AppVariant.OFFICIAL,
    createdAt: createdAt,
    note: note,
    name: asset.name,
    downloadUrl: asset.apkUrl,
    assetUrl: asset.url,
    versionName: version
  };
}

/** 上游 `GithubRelease.gitReleaseToAppReleaseInfo`。 */
function gitReleaseToAppReleaseInfo(release: GithubRelease,
  supportedAbis: string[]): AppReleaseInfo[] {
  const assets = release.assets;
  if (assets.length === 0) {
    throw new Error(FETCH_RELEASE_FAILED);
  }
  return selectCompatibleAssets(assets, supportedAbis).map((asset: GithubAsset): AppReleaseInfo => {
    return assetToAppReleaseInfo(asset, release.isPreRelease, release.body, release.tagName);
  });
}

/** 大小写不敏感取响应头（上游 `headers["X-RateLimit-Remaining"]`）。 */
function headerOf(headers: Record<string, string>, name: string): string | undefined {
  const target = name.toLowerCase();
  const keys = Object.keys(headers);
  for (const key of keys) {
    if (key.toLowerCase() === target) { return headers[key]; }
  }
  return undefined;
}

/** 上游 `formatRateLimitReset`：epoch 秒 → `yyyy-MM-dd HH:mm`（本地时区）。 */
export function formatRateLimitReset(value: string | undefined): string | undefined {
  if (value === undefined || value.length === 0) { return undefined; }
  const seconds = Number.parseInt(value, 10);
  if (Number.isNaN(seconds)) { return undefined; }
  const date = new Date(seconds * 1000);
  const pad = (input: number): string => input < 10 ? `0${input}` : `${input}`;
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ` +
    `${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

/** 上游 `githubApiException`：403/429 的限流文案与其它错误码的 `message` 提取。 */
export function githubApiException(code: number, headers: Record<string, string>,
  body: string): Error {
  if (code === 403 || code === 429) {
    const retryAfter = headerOf(headers, 'Retry-After');
    if (retryAfter !== undefined && /^\d+$/.test(retryAfter)) {
      return new Error(`GitHub API 请求受限，请在 ${retryAfter} 秒后重试`);
    }
    if (headerOf(headers, 'X-RateLimit-Remaining') === '0') {
      const resetAt = formatRateLimitReset(headerOf(headers, 'X-RateLimit-Reset'));
      return new Error(resetAt !== undefined
        ? `GitHub API 请求额度已用完，请在 ${resetAt} 后重试`
        : 'GitHub API 请求额度已用完，请稍后重试');
    }
    return new Error('GitHub API 暂时限制请求，请稍后重试');
  }
  let detail: string | undefined = undefined;
  try {
    const parsed = JSON.parse(body) as Record<string, Object>;
    const message = parsed['message'];
    if (typeof message === 'string' && message.length > 0) { detail = message; }
  } catch (_) {
    detail = undefined;
  }
  return new Error(detail !== undefined ? `获取新版本出错(${code}): ${detail}` : `获取新版本出错(${code})`);
}

/** 把 JSON 解析成 `GithubRelease`；字段名按 GitHub 的 snake_case。 */
function parseRelease(raw: Record<string, Object>): GithubRelease {
  const assetsRaw = raw['assets'];
  const assets: GithubAsset[] = [];
  if (Array.isArray(assetsRaw)) {
    for (const item of assetsRaw as Record<string, Object>[]) {
      assets.push({
        apkUrl: stringField(item, 'browser_download_url'),
        contentType: stringField(item, 'content_type'),
        createdAt: stringField(item, 'created_at'),
        downloadCount: numberField(item, 'download_count'),
        id: numberField(item, 'id'),
        name: stringField(item, 'name'),
        state: stringField(item, 'state'),
        url: stringField(item, 'url')
      });
    }
  }
  return {
    assets: assets,
    body: stringField(raw, 'body'),
    isPreRelease: raw['prerelease'] === true,
    tagName: stringField(raw, 'tag_name'),
    name: stringField(raw, 'name'),
    createdAt: stringField(raw, 'created_at')
  };
}

function stringField(source: Record<string, Object>, key: string): string {
  const value = source[key];
  return typeof value === 'string' ? value as string : '';
}

function numberField(source: Record<string, Object>, key: string): number {
  const value = source[key];
  return typeof value === 'number' ? value as number : 0;
}

/** 上游 `withTimeoutOrNull` 的等价物：超时返回 undefined。 */
function withTimeout<T>(task: Promise<T>, millis: number): Promise<T | undefined> {
  return new Promise<T | undefined>((resolve: (value: T | undefined) => void): void => {
    let settled = false;
    const timer = setTimeout((): void => {
      if (settled) { return; }
      settled = true;
      resolve(undefined);
    }, millis);
    task.then((value: T): void => {
      if (settled) { return; }
      settled = true;
      clearTimeout(timer);
      resolve(value);
    }).catch((): void => {
      if (settled) { return; }
      settled = true;
      clearTimeout(timer);
      resolve(undefined);
    });
  });
}

export class AppUpdateRepository {
  /** 上游 `checkVariant`：偏好值 → 渠道枚举。 */
  static checkVariant(updateToVariant: string): AppVariant {
    if (updateToVariant === 'official_version') { return AppVariant.OFFICIAL; }
    if (updateToVariant === 'beta_release_version') { return AppVariant.BETA_RELEASE; }
    if (updateToVariant === 'all_version') { return AppVariant.ALL; }
    return AppVariant.OFFICIAL;
  }

  /** 当前安装包版本名（上游 `AppConst.appInfo.versionName`）。 */
  static versionName(): string {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
      return info.versionName;
    } catch (error) {
      AppLog.put(`读取版本名失败：${error instanceof Error ? error.message : String(error)}`);
      return '';
    }
  }

  /** 设备支持的 ABI 列表（上游 `Build.SUPPORTED_ABIS`）。 */
  static supportedAbis(): string[] {
    const raw = deviceInfo.abiList;
    if (raw === undefined || raw.length === 0) { return []; }
    return raw.split(',').map((item: string): string => item.trim())
      .filter((item: string): boolean => item.length > 0);
  }

  /**
   * 上游 `check(scope)`：清单优先、API 兜底，取第一个比当前版本新的 release。
   * 没有更新时抛「已是最新版本」（上游 `NoStackTraceException`）。
   */
  static async check(updateToVariant: string): Promise<UpdateInfo> {
    const currentVersion = AppUpdateRepository.versionName();
    const variant = AppUpdateRepository.checkVariant(updateToVariant);
    const releases = await AppUpdateRepository.getLatestRelease(variant);
    const filtered = variant === AppVariant.ALL
      ? releases
      : releases.filter((item: AppReleaseInfo): boolean => item.appVariant === variant);
    for (const release of filtered) {
      let newer = false;
      try {
        newer = versionCompare(release.versionName, currentVersion) > 0;
      } catch (_) {
        newer = false;
      }
      if (newer) {
        return {
          tagName: release.versionName,
          updateLog: release.note,
          downloadUrl: release.downloadUrl,
          fileName: release.name
        };
      }
    }
    throw new Error(ALREADY_LATEST);
  }

  /** 上游 `getLatestRelease`。 */
  private static async getLatestRelease(variant: AppVariant): Promise<AppReleaseInfo[]> {
    const manifestReleases = await AppUpdateRepository.getManifestReleases(variant);
    const releases = manifestReleases !== undefined
      ? manifestReleases
      : await AppUpdateRepository.getApiReleases(variant);
    const abis = AppUpdateRepository.supportedAbis();
    const flattened: AppReleaseInfo[] = [];
    for (const release of releases) {
      for (const info of gitReleaseToAppReleaseInfo(release, abis)) {
        flattened.push(info);
      }
    }
    flattened.sort((left: AppReleaseInfo, right: AppReleaseInfo): number => {
      return right.createdAt - left.createdAt;
    });
    return flattened;
  }

  /** 上游 `getManifestReleases`：数量对不上视为清单不可用，回落 API。 */
  private static async getManifestReleases(variant: AppVariant): Promise<GithubRelease[] | undefined> {
    const releases: GithubRelease[] = [];
    if (variant === AppVariant.OFFICIAL) {
      const release = await AppUpdateRepository.getManifestRelease(AppVariant.OFFICIAL);
      if (release !== undefined) { releases.push(release); }
    } else if (variant === AppVariant.BETA_RELEASE) {
      const release = await AppUpdateRepository.getManifestRelease(AppVariant.BETA_RELEASE);
      if (release !== undefined) { releases.push(release); }
    } else if (variant === AppVariant.ALL) {
      const official = await AppUpdateRepository.getManifestRelease(AppVariant.OFFICIAL);
      if (official !== undefined) { releases.push(official); }
      const beta = await AppUpdateRepository.getManifestRelease(AppVariant.BETA_RELEASE);
      if (beta !== undefined) { releases.push(beta); }
    } else {
      return [];
    }
    const expectedCount = variant === AppVariant.ALL ? 2 : 1;
    return releases.length === expectedCount ? releases : undefined;
  }

  /** 上游 `getManifestRelease`：2.5s 超时，预发布标志与资产有效性都要对上。 */
  private static async getManifestRelease(variant: AppVariant): Promise<GithubRelease | undefined> {
    let channel = '';
    if (variant === AppVariant.OFFICIAL) {
      channel = 'official';
    } else if (variant === AppVariant.BETA_RELEASE) {
      channel = 'beta';
    } else {
      return undefined;
    }
    const task = AppUpdateRepository.fetchText(`${UPDATE_MANIFEST_BASE_URL}/${channel}.json`, false);
    const body = await withTimeout<string>(task, MANIFEST_TIMEOUT_MILLIS);
    if (body === undefined || body.length === 0) { return undefined; }
    let release: GithubRelease | undefined = undefined;
    try {
      release = parseRelease(JSON.parse(body) as Record<string, Object>);
    } catch (_) {
      return undefined;
    }
    const expectedPreRelease = variant === AppVariant.BETA_RELEASE;
    if (release.isPreRelease !== expectedPreRelease) { return undefined; }
    if (!release.assets.some((asset: GithubAsset): boolean => isAssetValid(asset))) { return undefined; }
    return release;
  }

  /** 上游 `getApiReleases`。 */
  private static async getApiReleases(variant: AppVariant): Promise<GithubRelease[]> {
    if (variant === AppVariant.ALL) {
      const listBody = await AppUpdateRepository.getGithubApiBody(GITHUB_API_BASE_URL);
      const releases = AppUpdateRepository.parseReleaseList(listBody);
      let latestOfficial: GithubRelease | undefined = undefined;
      try {
        const body = await AppUpdateRepository.getGithubApiBody(`${GITHUB_API_BASE_URL}/latest`);
        latestOfficial = parseRelease(JSON.parse(body) as Record<string, Object>);
      } catch (error) {
        AppLog.put(`读取 latest release 失败：${error instanceof Error ? error.message : String(error)}`);
        latestOfficial = undefined;
      }
      const merged: GithubRelease[] = [];
      const seenTags: Set<string> = new Set<string>();
      if (latestOfficial !== undefined) {
        merged.push(latestOfficial);
        seenTags.add(latestOfficial.tagName);
      }
      for (const release of releases) {
        if (seenTags.has(release.tagName)) { continue; }
        seenTags.add(release.tagName);
        merged.push(release);
      }
      return merged;
    }
    const url = variant === AppVariant.OFFICIAL ? `${GITHUB_API_BASE_URL}/latest` : GITHUB_API_BASE_URL;
    const body = await AppUpdateRepository.getGithubApiBody(url);
    if (variant === AppVariant.OFFICIAL) {
      let release: GithubRelease | undefined = undefined;
      try {
        release = parseRelease(JSON.parse(body) as Record<string, Object>);
      } catch (error) {
        throw new Error(`解析失败 ${error instanceof Error ? error.message : String(error)}`);
      }
      return [release];
    }
    if (variant === AppVariant.BETA_RELEASE) {
      return AppUpdateRepository.parseReleaseList(body)
        .filter((item: GithubRelease): boolean => item.isPreRelease);
    }
    return [];
  }

  /** 上游 `parseReleaseList`。 */
  private static parseReleaseList(body: string): GithubRelease[] {
    let parsed: Object = [];
    try {
      parsed = JSON.parse(body) as Object;
    } catch (error) {
      throw new Error(`解析失败 ${error instanceof Error ? error.message : String(error)}`);
    }
    if (!Array.isArray(parsed)) {
      throw new Error('解析失败 响应不是数组');
    }
    const list: GithubRelease[] = [];
    for (const item of parsed as Record<string, Object>[]) {
      list.push(parseRelease(item));
    }
    return list;
  }

  /** 上游 `getReleaseByTag`（按 tag 精确查，清单优先）。 */
  static async getReleaseByTag(tag: string): Promise<UpdateInfo | undefined> {
    const manifestRelease = await AppUpdateRepository.findManifestRelease(tag);
    const release = manifestRelease !== undefined
      ? manifestRelease
      : await AppUpdateRepository.getApiReleaseByTag(tag);
    if (release === undefined) { return undefined; }
    const infos = gitReleaseToAppReleaseInfo(release, AppUpdateRepository.supportedAbis());
    if (infos.length === 0) { return undefined; }
    const info = infos[0];
    return {
      tagName: info.versionName,
      updateLog: info.note,
      downloadUrl: info.downloadUrl,
      fileName: info.name
    };
  }

  /** 上游 `findManifestRelease`：tag 含 beta 时先查 beta 渠道。 */
  private static async findManifestRelease(tag: string): Promise<GithubRelease | undefined> {
    const variants = tag.toLowerCase().includes('beta')
      ? [AppVariant.BETA_RELEASE, AppVariant.OFFICIAL]
      : [AppVariant.OFFICIAL, AppVariant.BETA_RELEASE];
    for (const variant of variants) {
      const release = await AppUpdateRepository.getManifestRelease(variant);
      if (release !== undefined && release.tagName === tag) { return release; }
    }
    return undefined;
  }

  /** 上游 `getApiReleaseByTag`：404 视为没有该 tag。 */
  private static async getApiReleaseByTag(tag: string): Promise<GithubRelease | undefined> {
    const response = await AppUpdateRepository.request(`${GITHUB_API_BASE_URL}/tags/${tag}`, true);
    if (response.statusCode === 404) { return undefined; }
    if (!response.success || response.statusCode < 200 || response.statusCode >= 300) {
      throw githubApiException(response.statusCode, response.headers, response.body);
    }
    try {
      return parseRelease(JSON.parse(response.body) as Record<string, Object>);
    } catch (_) {
      return undefined;
    }
  }

  /** 上游 `getGithubApiBody`。 */
  private static async getGithubApiBody(url: string): Promise<string> {
    const response = await AppUpdateRepository.request(url, true);
    if (!response.success || response.statusCode < 200 || response.statusCode >= 300) {
      throw githubApiException(response.statusCode, response.headers, response.body);
    }
    if (response.body.trim().length === 0) {
      throw new Error(FETCH_RELEASE_FAILED);
    }
    return response.body;
  }

  /** 上游 `addGithubApiHeaders`（仅 API 请求带，清单走 raw.githubusercontent 不带）。 */
  private static async fetchText(url: string, githubApi: boolean): Promise<string> {
    const response = await AppUpdateRepository.request(url, githubApi);
    if (!response.success || response.statusCode < 200 || response.statusCode >= 300) {
      throw new Error(`HTTP ${response.statusCode}`);
    }
    return response.body;
  }

  private static async request(url: string, githubApi: boolean): Promise<HttpCallResult> {
    const headers: Record<string, string> = {};
    if (githubApi) {
      headers['Accept'] = 'application/vnd.github+json';
      headers['X-GitHub-Api-Version'] = '2026-03-10';
    }
    const response = await SourceHttp.getClient().execute({
      url: url,
      method: 'GET',
      headers: headers,
      useCookieJar: false
    });
    return {
      statusCode: response.statusCode,
      headers: response.headers,
      body: response.body,
      success: response.success
    };
  }
}

/** `SourceHttp` 响应里检查更新需要的四项。 */
interface HttpCallResult {
  statusCode: number;
  headers: Record<string, string>;
  body: string;
  success: boolean;
}
