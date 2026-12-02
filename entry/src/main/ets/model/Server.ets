/**
 * 与上游 Server 实体逐字段对齐的服务器配置。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/Server.kt
 * `@Entity(tableName = "servers")`，主键 `id: Long = System.currentTimeMillis()`，5 列。
 *
 * 结构对齐说明（批1）：
 * ① `type` 上游是 `enum class TYPE { WEBDAV }`，Room 内置枚举转换器把枚举**按名字**存成 TEXT，
 *    所以 Room 导出的 schema 里是 `type TEXT NOT NULL`，取值是字符串 `"WEBDAV"`，
 *    不是整数。本地此前存 INTEGER，与上游库不兼容，改回 string。
 * ② 本地此前多一列 `sourceJson`，上游没有；`config` 才是上游存 WebDavConfig JSON 的列。
 */
export interface Server {
  /** 主键；上游 @PrimaryKey var id: Long = System.currentTimeMillis()。 */
  id: number;
  /** 上游 var name: String = ""。 */
  name: string;
  /** 上游 var type: TYPE = TYPE.WEBDAV，Room 按枚举名存 TEXT，取值 "WEBDAV"。 */
  type: string;
  /** 上游 var config: String? = null，内容是 WebDavConfig 的 JSON。 */
  config?: string | null;
  /** 上游 var sortNumber: Int = 0。 */
  sortNumber: number;
}

/**
 * Server.config 那段 JSON 的形状（上游 Server.kt 内嵌的 `data class WebDavConfig`）。
 * 只在需要取 url/username/password 时解析；写回走 config 列，不反向拼。
 */
export interface WebDavConfig {
  url: string;
  username: string;
  password: string;
}
