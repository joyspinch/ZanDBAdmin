# ZanDBAdmin

基于 **Zan 语言** 与原生 **Zan.Gui / Zan.Gui.DataTable / Zan.Data** 构建的商业级跨引擎桌面数据库管理工具，对标 **Navicat Premium + TablePlus + DataGrip + Sequel Ace** 体验基线，**零 AI 幻觉特性**，专注确定性词法、标准连接串解析与实时 Schema 自动补全。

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

1. **多连接分组管理、URL 一键导入导出与精准目标连接上下文 (`SessionManager` + `ConnectionUriParser` + 36px 固定高度 `ToolStrip`)**
   - **连接串 URL 一键解析与导出**：连接配置弹窗内置确定性 URI 解析栏（支持 `mysql://`、`mariadb://`、`postgres://` / `postgresql://`、`opengauss://`、`kingbase://`、`sqlserver://`、`redis://` / `rediss://`、`sqlite://`、`taos://`，自动解析端口、库名、TLS 与只读参数），并支持无密码脱敏复制连接 URL。
   - **真实分组目录与零截断侧栏**：按 `groupName` 构建可折叠分组目录并展示在线统计，自动剥离重复引擎后缀展示清爽连接名；顶部全局工具条、工作区一级页签与各页 40px 工具条锁定 `flex-shrink: 0` 固定高度，外观切换统一收敛到窗口原生标题栏设置入口。
2. **Navicat 风格多数据表独立标签页、服务端全表排序、选中行批量克隆与双层可收起检视器 (`BrowseTabModel` + `CrudEngine`)**
   - **多数据表独立可关闭卡片标签页**：跨连接并排打开任意多张表或视图（如 `order_items @示例电商库 ×`），独立保留连接、筛选条件、**服务端 `ORDER BY` 排序列与升降序**、列快筛状态、页码、已勾选行与缓存结果集。
   - **智能防裁切列头与主键徽标**：根据列名与主键标记（`id · PK`）动态计算最小表头宽度，消除长数值列名（如 `unit_price_cents`）被挤压成省略号的问题。
   - **选中行批量克隆与自定义每页行数**：`DataTable` 开启复选框多选（`showSelect = true`），`一键克隆` 与 `删除` 严格作用于当前选中的 1 行或多行；底部提供自定义每页行数输入（`1 ~ 50000` 回车生效并持久化）；右侧双层行详情检视器带显式 `收起 ×` 开关且按钮零截断。
3. **可视化表结构管理、字段/索引交互与 SQL 模板生成 (`TableDdlBuilder` + `TableDesignerDialog`)**
   - 切换至“表结构”自动加载默认表元数据（准确标记主键 `NOT NULL`），二级标签页独立展示字段定义、索引列表与原始 `CREATE DDL`。
   - 支持可视化新建表、重命名数据表、添加字段、**右键重命名字段**、新建索引、**右键删除索引 (`DROP INDEX`)** 以及一键生成全字段 `SELECT / INSERT / UPDATE` 标准模板到新查询标签页。
4. **多标签页查询编辑器：选区执行、多语句多结果集、显式事务控制与光标浮动 `Tab` 补全 (`SqlCodeTextArea` + `CompletionEngine`，零 AI)**
   - **选区执行、多结果集标签页与显式事务控制**：划选局部 SQL 时自动切换为 `运行选中`；`运行全部`（或多语句选区）按分号词法切分顺序执行，多条 `SELECT` 自动生成独立结果集切换子标签页与执行汇总表；工具条提供显式 **开启事务 / 提交 (`COMMIT`) / 回滚 (`ROLLBACK`)** 控制及实时未提交事务与 `行 L, 列 C` 指示，支持一键保存 `.sql` 脚本与单查询页签独立绑定连接。
   - **代码编辑器式光标浮动 `Tab` 补全**：紧贴光标正下方弹出非抢焦候选框，支持 `↑ / ↓` 选词、`Tab` / `Enter` 补全、`Esc` 收起与 `Ctrl+Space` 唤起，内置 8 态 SQL 子句状态机、表别名点号补全与前置表缩写点号推导（`SELECT u.` → `users` 列、`SELECT oi.` → `order_items` 列），连接 MySQL / PostgreSQL 时单次批量预热全库字段供即时补全。
5. **跨库数据迁移、源表复选框选择器与三级冲突预检处理 (`DataMigrator`)**
   - 采用 `Grid.Of(2)` + 水平对齐双列 `FormGroup` 编排迁移配置，下方直接挂载**源库数据表复选框选择网格**（展示源表行数、字段数、主键与目标库同名表对照状态，支持全选/按需勾选子集表）。
   - **迁移前冲突预检与三级冲突策略**：支持 `跳过冲突行`、`覆盖冲突行` 与 `遇冲突中止回滚`，预检命中冲突时弹窗引导一键切换策略并在迁移报告中精确统计写入与跳过行数。
6. **结构化执行历史与 ★ SQL 收藏夹 (`ConnectionStore` + `HistoryEntry`)**
   - 每条记录完整展示引擎标识、连接名、返回/影响行数、耗时(ms)与相对时间；支持 **★ 一键收藏置顶**（全部记录 / 收藏夹切换，`清理未收藏` 时完整保留所有收藏语句）。
7. **跨引擎实时性能监测与原生 GUI 皮肤体系 (`PerfMonitor` + `Grid.Of(3)` + `Zan.Gui` Skins)**
   - 采用 `Grid.Of(3)` 等宽三列网格编排 6 张 KPI 指标卡，配合服务端核心指标、活跃会话/表统计与本地查询剖析日志（均值、P95、慢查询计数），完整适配 12 套内置皮肤。

## 构建与运行

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 运行全链路无头自检（连接 URL 解析 + 多库会话 + 服务端排序/显式事务回滚/多结果集 + CRUD/克隆增行 + 表/列重命名与删索引 + 迁移冲突预检/跳过/覆盖 + 自动补全状态机 + ★ 收藏夹历史）
./build/ZanDBAdmin --smoke

# 启动原生桌面工作台
./build/ZanDBAdmin
```
