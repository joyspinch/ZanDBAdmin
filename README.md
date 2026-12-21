# ZanDBAdmin

基于 **Zan 语言** 与原生 **Zan.Gui / Zan.Gui.DataTable / Zan.Data** 构建的跨引擎桌面数据库管理工具，对标 **Navicat** 完整功能矩阵与 **Sequel Ace** 轻量顺手体验，**零 AI 幻觉特性**，专注确定性词法与实时 Schema 自动补全。

## 支持的数据库引擎（与 `Zan.Data` / `Zan.Data.Orm` 对齐）

| 引擎家族 | 具体支持 | 底层驱动 |
| :--- | :--- | :--- |
| 嵌入式关系库 | SQLite（含内置演示库、SQLCipher） | `Zan.Data.Sqlite` |
| MySQL 生态 | MySQL、MariaDB、TiDB、OceanBase、PolarDB-X | `Zan.Data.MySql`（原生协议 + TLS） |
| PostgreSQL 生态 | PostgreSQL、openGauss、Kingbase、Vastbase | `Zan.Data.Postgres`（原生协议） |
| 企业关系库 | SQL Server | `Zan.Data.SqlServer`（原生 TDS + TLS） |
| 内存键值库 | Redis（支持 `SCAN`、多 DB 切换与命令补全） | `Zan.Data.Redis`（原生 RESP + TLS） |
| 专用 / 通用驱动 | Firebird、TDengine（REST）、ODBC（Oracle/DM/ClickHouse/DuckDB） | `Zan.Data.Firebird` / `TDengine` / `Odbc` |

## 核心功能模块

1. **多库并发管理 (`SessionManager`)**
   - 同时保持多个不同引擎的活跃连接，左侧对象树带活动状态标记，点击已连接项即时切换活动会话不中断其他连接。
   - 支持库内切换数据库/Schema（MySQL/SqlServer `USE`、PostgreSQL `SET search_path`、Redis `SELECT`）与只读保护模式。
2. **数据浏览与强安全行级 CRUD (`CrudEngine` + `RowEditorDialog`)**
   - 基于 `Zan.Gui.DataTable` 虚拟滚动展示表数据，支持 `WHERE` 条件筛选、分页、实时总行数统计及 CSV 导出。
   - 支持弹窗新增行、编辑选中行、删除选中行；全部写入走 `DbParams` 参数化绑定与 `Dialect.QuoteIdentifier`，支持逐列 `NULL` 标记与只读连接拦截。
3. **可视化表结构与 DDL 设计 (`TableDdlBuilder` + `TableDesignerDialog`)**
   - 查看字段定义、索引列表与原始 `CREATE DDL`。
   - 支持可视化新建表（动态加列 + 实时跨方言 DDL 预览）、添加字段、新建索引与删除表。
4. **SQL / Redis 查询与确定性自动补全 (`CompletionEngine`，零 AI)**
   - 词法状态机感知子句上下文（`FROM`/`JOIN` 推表、`SELECT`/`WHERE` 推列），支持**表别名点号补全**（如 `SELECT o.tot` → `o.total_cents`）、多方言函数库与 Redis 命令补全。
   - 内置跨方言 `EXPLAIN` / `EXPLAIN QUERY PLAN` 执行计划分析，以及 CSV / JSON / SQL `INSERT` 导出和执行历史回填。
5. **跨引擎实时性能监测 (`PerfMonitor`)**
   - SQLite：`PRAGMA` 页数/体积/空闲页/日志模式 + 全表实时行数统计。
   - MySQL / MariaDB：`SHOW GLOBAL STATUS`、InnoDB Buffer Pool 命中率、QPS、`SHOW FULL PROCESSLIST`。
   - PostgreSQL：`pg_stat_database` 缓存命中率/提交回滚/死锁、`pg_stat_activity`。
   - SQL Server：`sys.dm_exec_sessions` 用户会话监控。
   - Redis：`INFO` 内存、OPS、Keyspace 命中率与淘汰统计。
   - 内置本地查询延迟剖析器（平均耗时、P95、最大耗时、慢查询日志）。
6. **跨库数据迁移与整库 SQL Dump (`DataMigrator`)**
   - 在任意两个活跃 SQL 连接之间执行跨方言表结构翻译、分批事务写入、二级索引重建与迁移后行数一致性核验。
   - 支持四种策略：建表并迁移、删表重建并迁移、清空目标表后写入、追加写入，以及整库 SQL Dump 导出。
7. **原生 GUI 皮肤系统 (`Zan.Gui` Skins + `ThemeSettings`)**
   - 100% 使用 `var(--*)` 皮肤令牌，顶部工具栏内置全部 12 套官方皮肤直选下拉框（瓷白/曜黑/月藤/星雾/霁蓝/山墨/漆金/液态玻璃/磨砂/石板/朱砂/松烟）及完整外观设置抽屉（色板、密度、壁纸与动态背景效果）。

## 构建与运行

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 运行全链路无头自检（多库连接 + CRUD + DDL + 性能监测 + 跨库迁移 + 自动补全）
./build/ZanDBAdmin --smoke

# 启动原生桌面工作台
./build/ZanDBAdmin
```
