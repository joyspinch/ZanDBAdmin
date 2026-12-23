# ZanDBAdmin

基于 **Zan 语言** 与原生 **Zan.Gui / Zan.Gui.DataTable / Zan.Data / Zan.Security / Zan.Keychain / Zan.Commercial / Zan.Diagnostics** 构建的商业级跨引擎桌面数据库管理工具，对标 **Navicat Premium + TablePlus + DataGrip + Sequel Ace** 体验基线，**零 AI 幻觉特性**，专注确定性词法分析、凭据认证加密、后台线程物理连接隔离与实时 Schema 自动补全。

## 支持的数据库引擎（与 `Zan.Data` / `Zan.Data.Orm` 对齐）

| 引擎家族 | 具体支持 | 底层驱动 |
| :--- | :--- | :--- |
| 嵌入式关系库 | SQLite（含内置演示库、SQLCipher、原生系统文件选择/新建） | `Zan.Data.Sqlite` |
| MySQL 生态 | MySQL、MariaDB、TiDB、OceanBase、PolarDB-X | `Zan.Data.MySql`（原生协议 + TLS） |
| PostgreSQL 生态 | PostgreSQL、openGauss、Kingbase、Vastbase | `Zan.Data.Postgres`（原生协议 + 主键探测） |
| 企业关系库 | SQL Server | `Zan.Data.SqlServer`（原生 TDS + TLS + OFFSET 分页） |
| 内存键值库 | Redis（支持 `SCAN`、五类数据结构可视化新建、TTL 过期设置、多 DB 切换与命令补全） | `Zan.Data.Redis`（原生 RESP + TLS） |
| 专用 / 通用驱动 | Firebird、TDengine（REST）、ODBC（Oracle/DM/ClickHouse/DuckDB） | `Zan.Data.Firebird` / `TDengine` / `Odbc` |

## 核心功能模块

1. **凭据加密保险箱、环境颜色护栏与连接 URL 一键导入导出 (`CredentialVault` + `SqlSafetyGuard` + `ConnectionUriParser`)**
   - **AES-256-GCM 零明文落盘与 Keychain 主密钥托管**：彻底根除 `connections.json` 明文密码与磁盘 `.vault.key` 明文主密钥文件，主密钥封存于 `Zan.Keychain`（macOS Keychain / Windows DPAPI / 受保护保险箱），连接密文采用纯 Zan 原生 `AesGcm`（96-bit CSPRNG IV + 128-bit 认证标签 + `profile.id` 绑定 AAD），自动迁移并物理擦除历史遗留明文凭据；所有配置采用临时文件 + 系统级原子重命名落盘，损坏文件自动隔离备份为 `.corrupt.*`。
   - **开发 / 预发 / 生产四级环境护栏**：连接配置支持标记 `本地开发`（绿）、`测试预发`（琥珀）与 `生产环境`（红边高亮），在侧栏连接卡、对象树与查询工具栏同步展示环境警示徽标。
   - **连接串 URL 一键解析与导出**：支持 `mysql://`、`mariadb://`、`postgres://` / `postgresql://`、`opengauss://`、`kingbase://`、`sqlserver://`、`redis://` / `rediss://`、`sqlite://`、`taos://` 一键填入与脱敏复制。
2. **TablePlus 风格多格草稿暂存、防误丢保护、SQL 预览原子提交与外键跳转 (`BrowseTabModel` + `BrowseChangeSet` + `CrudEngine`)**
   - **多格/多行草稿暂存与上下文防丢保护**：双击单元格或使用右侧检视器修改多处字段、标记待删行后实时显示 `● ` 脏标记与待提交横幅；支持 **`预览 SQL`**、**`Cmd/Ctrl+S` 单事务原子提交**（冲突自动整批回滚并完整保留草稿）；在刷新、翻页、切换排序/筛选、关闭标签页、切换数据库或断开连接前自动拦截提醒未提交草稿与未提交事务；对无主键表内置**完全重复行误改/误删安全守卫**。
   - **外键关联一键跳转 (`↗`) 与 JSON 多行展开编辑器**：自动解析 DDL `FOREIGN KEY` 与 `*_id` 关系一键跨表定位关联记录；任意字段支持多行展开编辑器执行 **JSON 语法校验、2 空格美化缩进与单行压缩**。
   - **Navicat 风格多表独立卡片标签页**：跨连接并排打开多张表或视图，独立保留筛选、服务端 `ORDER BY` 排序、列快筛、页码、勾选行与待提交草稿；支持持久化自定义每页行数（`1 ~ 50000`）与一键复制 Markdown / TSV。
3. **后台工作线程调度、页签级物理连接隔离、高危 SQL/Redis 词法预拦截与实时中断 (`WorkbenchTaskQueue` + `DbSession.Pool` + `SqlSafetyGuard`)**
   - **60Hz UI 无阻塞后台线程与页签物理连接隔离**：基于 `Zan.Gui.Tasks.UiWorkQueue` 将所有数据库 I/O、大文件导入导出与跨库迁移在后台工作线程串行执行，UI 主线程保持丝滑响应；每个查询页签拥有独立物理 `IDbConnection` 与独立事务边界（关闭含未保存 `.sql` 修改或未提交 `BEGIN` 事务的页签时自动提醒保护）。
   - **高危 SQL / Redis 词法预拦截与实时查询中断 (`停止` / `Cmd+.`)**：跳过单双引号、反引号、方括号、PostgreSQL `$tag$...$tag$` 字面量与行/块注释，精准拦截无顶层 `WHERE` 的 `UPDATE` / `DELETE`、`DROP DATABASE`、生产环境下的 `DROP` / `TRUNCATE` / `ALTER ... DROP` / `REPLACE` / `MERGE`，以及 Redis `FLUSHALL` / `FLUSHDB` / `SHUTDOWN` 和生产环境 `KEYS *` / `CONFIG SET`；运行态经独立 `cancelQueue` 实时触发 `sqlite3_interrupt` / `KILL QUERY` / `pg_cancel_backend` 即刻终止慢查询。
   - **原生脚本工作流与光标浮动 `Tab` 补全**：支持 `Cmd/Ctrl+O` 打开、`Cmd/Ctrl+S` 原子保存 `.sql` 脚本、`Cmd/Ctrl+F` 内联查找替换、`Cmd/Ctrl+/` 行注释切换、多语句多结果集子标签页，以及紧贴光标正下方的 8 态 SQL / 表别名 / 前置缩写 `Tab` 自动补全。
4. **分块零碎片 CSV / TSV / JSON 可视化数据导入与导出 (`DataImporter` + `DataExporter` + `ImportDataDialog`)**
   - 全链路采用分块游标切片（Window Chunking，零逐字符堆分配），支持 64 MB 文件体积护栏、后台异步解析预览、引号 `"NULL"` 字符串与未加引号 `NULL`/`\N` 精确区分、自动类型推断建表及跳过/覆盖 (UPSERT)/回滚三级冲突策略。
5. **跨方言可视化表结构设计器、流式跨库迁移/SQL Dump、定时性能监测与商业合规诊断 (`TableDesignerDialog` + `DataMigrator` + `PerfMonitor` + `DbAdminDiagnostics`)**
   - 支持 SQLite / MySQL / MariaDB / PostgreSQL / openGauss / Kingbase / SQL Server 等跨方言建表、索引与迁移 UPSERT，分块流式 SQL Dump；支持 RS256 离线授权校验、签名更新包防篡改验证，以及 `CrashGuard` 堆栈采样与 `--export-diagnostics <out.zip>` 自动脱敏诊断包导出。

## 构建、测试与发布

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 一键运行五阶全量回归门禁（商业合规校验 + --publish 严格空安全检查 + 核心引擎冒烟 + 钥匙串/RS256授权/脱敏诊断回归 + 实窗 UiDriver 后台队列与布局验收）
bash scripts/test.sh

# 导出脱敏崩溃与配置诊断包（自动剔除凭据、路径用户名与本地 .db 数据文件）
./build/ZanDBAdmin --export-diagnostics /tmp/zandbadmin_diag.zip

# 构建 macOS arm64 (.app) 与 Windows x64 (.exe) 单文件精简发布包（--publish -Oz --strip）
bash scripts/publish.sh all
```
