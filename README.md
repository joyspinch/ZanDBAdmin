# ZanDBAdmin

基于 **Zan 语言** 与原生 **Zan.Gui / Zan.Gui.DataTable / Zan.Data** 构建的商业级跨引擎桌面数据库管理工具，对标 **Navicat Premium + TablePlus + Sequel Ace** 体验基线，**零 AI 幻觉特性**，专注确定性词法与实时 Schema 自动补全。

## 支持的数据库引擎（与 `Zan.Data` / `Zan.Data.Orm` 对齐）

| 引擎家族 | 具体支持 | 底层驱动 |
| :--- | :--- | :--- |
| 嵌入式关系库 | SQLite（含内置演示库、SQLCipher） | `Zan.Data.Sqlite` |
| MySQL 生态 | MySQL、MariaDB、TiDB、OceanBase、PolarDB-X | `Zan.Data.MySql`（原生协议 + TLS） |
| PostgreSQL 生态 | PostgreSQL、openGauss、Kingbase、Vastbase | `Zan.Data.Postgres`（原生协议） |
| 企业关系库 | SQL Server | `Zan.Data.SqlServer`（原生 TDS + TLS） |
| 内存键值库 | Redis（支持 `SCAN`、多类型键值/TTL 智能检视、多 DB 切换与命令补全） | `Zan.Data.Redis`（原生 RESP + TLS） |
| 专用 / 通用驱动 | Firebird、TDengine（REST）、ODBC（Oracle/DM/ClickHouse/DuckDB） | `Zan.Data.Firebird` / `TDengine` / `Odbc` |

## 核心功能模块

1. **多库并发工作台与对象浏览器 (`SessionManager` + `ToolStrip` + 右键上下文菜单)**
   - 顶部原生 `ToolStrip` 工具栏，左侧内聚连接状态卡（含库/Schema 切换器与只读徽标）及语义图标对象树（自动展示表预估行数，如 `orders (5)`）。
   - 对象浏览器支持完整右键菜单：连接激活/编辑/断开/删除，数据表浏览/查看结构/生成 `SELECT TOP 100` / `COUNT`、添加字段/索引、清空表与删除表，以及 Redis Key 类型检视与删除。
2. **Sequel Ace 风格数据浏览、原地直改与右侧行详情检视器 (`CrudEngine` + `DbResultRowSource`)**
   - **可视化条件筛选条**：支持按字段选择 `= / != / 包含 / 开头为 / 结尾为 / > / < / IN / IS NULL / IS NOT NULL` 或自定义 `WHERE`（回车即筛），以及一键开启 `DataTable` 表头每列即时快筛行。
   - **双击单元格原地内联直改**：在网格中直接双击改值回车落库（数值列自动识别右对齐），底部配备标准 `Pagination`（支持 `50/100/200/500` 页大小切换）。
   - **右侧可折叠行详情检视器 (Record Detail Inspector)**：单击任意行即时在右侧纵向展开全部字段名、类型/主键标记、`NULL` 勾选框与编辑框，无需弹窗即可检视或保存宽表/长文本行，并支持一键复制单行 JSON。
   - **表格单元格右键菜单**：一键“按此格值筛选”、“排除此格值”、“复制单元格”、“复制整行为 JSON”、“复制整行为 INSERT SQL”、“将此格设为 NULL”及高危二次确认删除。
3. **可视化表结构与跨方言 DDL 设计 (`TableDdlBuilder` + `TableDesignerDialog`)**
   - 二级标签页独立展示字段定义、索引列表与原始 `CREATE DDL`。
   - 支持可视化新建表（动态增删列 + 实时跨方言 DDL 预览）、添加字段、新建索引与安全删表。
4. **多标签页 SQL / Redis 查询与零噪音确定性补全 (`CompletionEngine` + `SqlFormatter`，零 AI)**
   - 支持多查询标签页并行编辑（`Cmd/Ctrl+T` 新建）、光标所在单句执行（`Cmd/Ctrl+Enter`）、全部执行（`Cmd/Ctrl+Shift+Enter`）、SQL 格式化（`Cmd/Ctrl+Shift+F`）与跨方言 `EXPLAIN`（`Cmd/Ctrl+E`）。
   - 词法状态机感知子句上下文（`FROM`/`JOIN` 推表、`SELECT`/`WHERE` 推列、空光标优先推高频模板与当前库表，绝不刷屏冷僻关键字），支持**表别名点号补全**（`o.tot` → `total_cents`）与 `Tab` 首项高亮一键采纳。
   - Redis 智能检视器自动识别 `TYPE` 与 `TTL`，按 `string / hash / list / set / zset` 分派 `GET / HGETALL / LRANGE / SMEMBERS / ZRANGE WITHSCORES` 结构化展示。
5. **跨引擎实时性能监测 (`PerfMonitor`)**
   - 顶部 `2×3` 等宽 KPI 指标卡 + 服务端核心指标、活跃会话/表统计、本地查询剖析日志（均值、P95、慢查询统计）。
   - 覆盖 SQLite `PRAGMA`、MySQL `SHOW GLOBAL STATUS` / `PROCESSLIST`、PostgreSQL `pg_stat_database` / `pg_stat_activity`、SQL Server `dm_exec_sessions` 与 Redis `INFO`。
6. **跨库数据迁移与整库 SQL Dump (`DataMigrator`)**
   - 在任意两个活跃 SQL 连接间自动跨方言翻译表结构、分批事务写入、重建二级索引并核验目标行数一致性，支持整库 SQL Dump 导出。
7. **原生 GUI 皮肤体系与偏好持久化 (`Zan.Gui` Skins + `UiPrefsStore`)**
   - 100% 绑定 `Zan.Gui` 标准语义令牌（`--bg-primary` / `--bg-secondary` / `--text-primary` / `--divider` 等），默认采用高对比度商业深色 `obsidian` 皮肤，完整适配 `porcelain` 等全部 12 套官方皮肤，并自动持久化用户皮肤、检视器开关与分页大小偏好。

## 构建与运行

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 运行全链路无头自检（多库连接 + CRUD + 原地单格直改 + 可视化筛选 + DDL + 性能监测 + 跨库迁移 + 自动补全 + 偏好持久化）
./build/ZanDBAdmin --smoke

# 启动原生桌面工作台
./build/ZanDBAdmin
```
