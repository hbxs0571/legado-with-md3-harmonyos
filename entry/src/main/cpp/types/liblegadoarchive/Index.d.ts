/**
 * 归档解压 native 模块（liblegadoarchive.so）的类型面。
 *
 * 底层静态链接自编译的 libarchive 3.7.7，读取端覆盖 zip / tar / tar.gz / rar / rar5 / 7z。
 * 系统自带的 liboharchive.so 读取端是裁剪实现（实测只认 zip），故不使用。
 *
 * 返回值约定：
 *   0   成功
 *   正数 libarchive 错误码（ARCHIVE_WARN = -20、ARCHIVE_FATAL = -30 等按 int32 传出）
 *   -1  打不开归档文件
 *   -2  参数不合法
 *   -3  条目数超过上限
 *   -4  解压后总字节超过上限
 *   -5  条目路径越界（zip-slip）
 *
 * native 侧用 napi_define_properties 把两个函数挂到 exports 上，所以这里用具名声明，
 * 调用方 `import { probe, extract } from 'liblegadoarchive.so'` 拿到的就是强类型函数。
 */

/** 试开容器并读一条 header，返回 0 表示这个格式认得并能解析。 */
export declare function probe(archivePath: string): number;

/**
 * 解全部条目到 outDir（递归建目录、拒绝绝对路径与上跳），返回 0 表示成功。
 * maxEntries / maxExpandedBytes 传 0 表示不限。
 */
export declare function extract(archivePath: string, outDir: string, maxEntries: number,
  maxExpandedBytes: number): number;
