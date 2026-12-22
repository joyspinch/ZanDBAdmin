# ZanDBAdmin

基于 **Zan 语言** 与原生 **Zan.Gui / Zan.Gui.DataTable / Zan.Data** 构建的商业级跨引擎桌面数据库管理工具，对标 **Navicat Premium + TablePlus + DataGrip + Sequel Ace** 体验基线，**零 AI 幻觉特性**，专注确定性词法、标准连接串/CSV/JSON 解析与实时 Schema 自动补全。

## 支持的数据库引擎（与 `Zan.Data` / `Zan.Data.Orm` 对齐）

| 引擎家族 | 具体支持 | 底层驱动 |
| :--- | :--- | :--- |
| 嵌入式关系库 | SQLite（含内置演示库、SQLCipher、原生系统文件选择/新建） | `Zan.Data.Sqlite` |
| MySQL 生态 | MySQL、MariaDB、TiDB、OceanBase、PolarDB-X | `Zan.Data.MySql`（原生协议 + TLS） |
| PostgreSQL 生态 | PostgreSQL、openGauss、Kingbase、Vastbase | `Zan.Data.Postgres`（原生协议） |
| 企业关系库 | SQL Server | `Zan.Data.SqlServer`（原生 TDS + TLS） |
| 内存键值库 | Redis（支持 `SCAN`、五类数据结构可视化新建、TTL 过期设置、多 DB 切换与命令补全） | `Zan.Data.Redis`（原生 RESP + TLS） |
| 专用 / 通用驱动 | Firebird、TDengine（REST）、ODBC（Oracle/DM/ClickHouse/DuckDB） | `Zan.Data.Firebird` / `TDengine` / `Odbc` |

## 核心功能模块

1. **多连接分组管理、URL 一键导入导出与精准目标连接上下文 (`SessionManager` + `ConnectionUriParser` + 36px 固定高度 `ToolStrip`)**
   - **连接串 URL 一键解析与导出**：连接配置弹窗内置确定性 URI 解析栏（支持 `mysql://`、`mariadb://`、`postgres://` / `postgresql://`、`opengauss://`、`kingbase://`、`sqlserver://`、`redis://` / `rediss://`、`sqlite://`、`taos://`，自动解析端口、库名、TLS 与只读参数），支持无密码脱敏复制连接 URL，并为本地文件型数据库提供系统原生 `浏览...` 与 `新建文件...` 面板。
   - **真实分组目录与零截断侧栏**：按 `groupName` 构建可折叠分组目录并展示在线统计，自动剥离重复引擎后缀展示清爽连接名；顶部全局工具条、工作区一级页签与各页 40px 工具条锁定 `flex-shrink: 0` 固定高度，外观切换统一收敛到窗口原生标题栏设置入口。
2. **Navicat 风格多数据表独立标签页、服务端全表排序、选中行批量克隆与双层可收起检视器 (`BrowseTabModel` + `CrudEngine`)**
   - **多数据表独立可关闭卡片标签页**：跨连接并排打开任意多张表或视图（如 `order_items @示例电商库 ×`），独立保留连接、筛选条件、**服务端 `ORDER BY` 排序列与升降序**、列快筛状态、页码、已勾选行与缓存结果集。
   - **智能防裁切列头与主键徽标**：根据列名与主键标记（`id · PK`）动态计算最小表头宽度，消除长数值列名（如 `unit_price_cents`）被挤压成省略号的问题。
   - **选中行批量克隆、自定义每页行数与多格式复制/导出**：`DataTable` 开启复选框多选（`showSelect = true`），`一键克隆` 与 `删除` 严格作用于当前选中的 1 行或多行；底部提供自定义每页行数输入（`1 ~ 50000` 回车生效并持久化）；任意结果网格右键支持一键复制为 **Markdown 表格** 或 **TSV（直贴 Excel / 飞书表格）**，导出 CSV / JSON / SQL 接入系统原生保存面板。
3. **CSV / TSV / JSON 可视化数据导入向导 (`DataImporter` + `ImportDataDialog`)**
   - 支持 RFC 4180 引号/换行转义 CSV（含 UTF-8 BOM 剥离与自动分隔符识别）、Excel 制表符 TSV 与 JSON 对象数组（可通过原生文件选择器浏览或直接**一键粘贴剪贴板**解析），内置**前 20 行实时解析预览表格**，支持按推断字段类型自动新建数据表或按列名映射导入已有表，并提供跳过冲突行 / 覆盖更新 (UPSERT) / 遇错整批事务回滚三级策略。
4. **可视化表结构管理、交互式字段/索引芯片与实时 DDL 预览 (`TableDdlBuilder` + `TableDesignerDialog`)**
   - 切换至“表结构”自动加载默认表元数据（准确标记主键 `NOT NULL`），二级标签页独立展示字段定义、索引列表与原始 `CREATE DDL`。
   - 新建表设计器内置默认值列与 `+ 审计时间列` 一键填充；添加字段提供常用数据类型芯片快捷点选与实时 `ALTER TABLE` 预览；新建索引提供当前表字段芯片点选拼装复合索引、自动生成规范索引名与实时 `CREATE INDEX` 预览；支持右键重命名表/列、删除索引 (`DROP INDEX`) 与一键生成全字段 SQL 模板。
5. **多标签页查询编辑器：原生脚本打开/保存、内联查找替换、行注释切换、显式事务与光标浮动 `Tab` 补全 (`SqlCodeTextArea` + `CompletionEngine`，零 AI)**
   - **原生脚本工作流与代码编辑能力**：支持原生 `Cmd/Ctrl+O` 打开外部 `.sql` 脚本、`Cmd/Ctrl+S` 原地保存（`Cmd/Ctrl+Shift+S` 另存为）与未保存 `●` 脏标记；内置可收起 34px **内联查找与替换栏 (`Cmd/Ctrl+F`)** 以及 **`Cmd/Ctrl+/` 单行/选区多行 `--` 注释一键切换**。
   - **选区执行、多结果集标签页与显式事务控制**：划选局部 SQL 时自动切换为 `运行选中`；`运行全部`（或多语句选区）按分号词法切分顺序执行，多条 `SELECT` 自动生成独立结果集切换子标签页与执行汇总表；工具条提供显式 **开启事务 / 提交 (`COMMIT`) / 回滚 (`ROLLBACK`)** 控制及实时未提交事务与 `行 L, 列 C` 指示。
   - **代码编辑器式光标浮动 `Tab` 补全**：紧贴光标正下方弹出非抢焦候选框，支持 `↑ / ↓` 选词、`Tab` / `Enter` 补全、`Esc` 收起与 `Ctrl+Space` 唤起，内置 8 态 SQL 子句状态机、表别名点号补全与前置表缩写点号推导（`SELECT u.` → `users` 列、`SELECT oi.` → `order_items` 列），连接 MySQL / PostgreSQL 时单次批量预热全库字段供即时补全。
6. **跨库数据迁移、源表复选框选择器与三级冲突预检处理 (`DataMigrator`)**
   - 采用 `Grid.Of(2)` + 水平对齐双列 `FormGroup` 编排迁移配置，下方直接挂载**源库数据表复选框选择网格**（展示源表行数、字段数、主键与目标库同名表对照状态，支持全选/按需勾选子集表），支持迁移前冲突预检、三级主键冲突策略与原生保存整库 SQL Dump。
7. **结构化执行历史、★ SQL 收藏夹与定时性能监测剖析 (`ConnectionStore` + `PerfMonitor` + `MonitorAutoTimer`)**
   - 历史记录完整展示引擎标识、连接名、返回/影响行数与耗时，支持 **★ 一键收藏置顶**（`清理未收藏` 时完整保留所有收藏语句）。
   - 性能监测采用 `Grid.Of(3)` 等宽三列网格编排 6 张 KPI 指标卡，内置零空闲开销定时自动轮询（`手动采集 / 自动 3 秒 / 自动 5 秒 / 自动 10 秒`），本地查询剖析日志支持右键一键装入查询编辑器并执行 `EXPLAIN` 分析，完整适配 12 套 `Zan.Gui` 内置皮肤。

## 构建与运行

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 运行全链路无头自检（连接 URL 解析 + 多库会话 + 服务端排序/显式事务回滚/多结果集 + CSV/JSON 导入与多格式导出 + CRUD/克隆增行 + 表/列重命名与删索引 + 迁移冲突预检/跳过/覆盖 + 自动补全状态机 + ★ 收藏夹历史）
./build/ZanDBAdmin --smoke

# 启动原生桌面工作台
./build/ZanDBAdmin
```
