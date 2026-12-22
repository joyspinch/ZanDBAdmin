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

1. **真实多连接分组管理与精准目标连接上下文 (`SessionManager` + `ToolStrip` + 三级扁平对象树)**
   - **真实分组目录与展开态记忆**：按连接的 `groupName`（如 `本地示例`、`测试环境`、`生产环境`、`迁移目标`）自动构建可折叠分组目录并展示在线统计（如 `1/2 在线`），连接展开后直接扁平展示数据表（含实时行数徽标 `orders (5)`）与视图，省去冗余中间目录点击。
   - **精准选中连接绑定**：顶部 `连接属性 / 刷新 / 断开` 与左上连接状态卡始终绑定左侧对象树**当前选中的目标连接**（即使该连接尚未打开或连接失败也可一键点“立即连接”或“连接属性”修正配置，绝不死绑首个连接）。
   - **全层级右键快捷操作**：分组右键支持“在此分组新建连接”、“连接/断开本组全部数据库”、“重命名分组”；连接右键支持“克隆连接配置”、“移动到其他分组”；数据表右键支持“快速新增一行”、“插入表名到当前 SQL”、“导出整表为 CSV”等高频动作。
2. **Sequel Ace 风格数据浏览、原地直改与快速复制/新增行 (`CrudEngine` + `DbResultRowSource`)**
   - **可视化条件筛选条**：支持按字段选择 `= / != / 包含 / 开头为 / 结尾为 / > / < / IN / IS NULL / IS NOT NULL` 或自定义 `WHERE`（回车即筛），以及一键开启 `DataTable` 表头每列即时快筛行。
   - **快速新增行与克隆新增行**：支持 `+ 新增行`（`Cmd/Ctrl+N`）、`复制行新增`（`Cmd/Ctrl+D`，自动将整型自增主键置空并在右侧检视器或弹窗预填全部其余字段）与 `一键克隆`（直接复制入库，遇唯一索引冲突自动回退到预填编辑框微调）。
   - **双击单元格原地直改与右侧行详情检视器**：网格内双击单元格直接改值落库；右侧可折叠检视器同时支持单行编辑与无弹窗内联新增/克隆草稿录入。
3. **可视化表结构与跨方言 DDL 设计 (`TableDdlBuilder` + `TableDesignerDialog`)**
   - 二级标签页独立展示字段定义、索引列表与原始 `CREATE DDL`。
   - 支持可视化新建表（动态增删列 + 实时跨方言 DDL 预览）、添加字段、新建索引与安全删表。
4. **多标签页 SQL / Redis 查询与连续点击零错乱智能补全 (`CompletionEngine` + `SqlFormatter`，零 AI)**
   - 查询工具栏内置**执行连接直选切换框**、一键复制与清空按钮，支持多标签页并行编辑（`Cmd/Ctrl+T`）、光标单句执行（`Cmd/Ctrl+Enter`）、全部执行（`Cmd/Ctrl+Shift+Enter`）、SQL 格式化（`Cmd/Ctrl+Shift+F`）与 `EXPLAIN`（`Cmd/Ctrl+E`）。
   - **8 态 SQL 子句与谓词补全状态机**：引入 `$0` 精确光标落点（如 `SELECT *\nFROM $0\nLIMIT 100;`）、编辑器点击/方向键实时光标同步与自动词边界空格；严格限制整句模板仅在空编辑器或新行句首出现，连续点击候选词 `1~10` 次（`模板 -> 表名 -> WHERE -> 列名 -> = -> 条件值 -> AND -> 下一列`）均生成语法合法的可执行 SQL，彻底杜绝乱拼错位。
   - 支持**表别名点号补全**（`o.tot` → `total_cents`）与 Redis 多类型键值/TTL 智能检视。
5. **跨库数据迁移、冲突预检与三级冲突处理 (`DataMigrator`)**
   - **迁移前冲突预检 (`冲突预检`)**：正式写入前自动扫描目标库同名表存在性、已有行数、破坏性覆盖风险与缺失列结构阻断，生成结构化预检清单。
   - **交互式冲突提醒与跨方言策略**：支持 `跳过冲突行 (INSERT OR IGNORE / INSERT IGNORE / ON CONFLICT DO NOTHING)`、`覆盖冲突行 (REPLACE / ON CONFLICT DO UPDATE)` 与 `遇冲突中止回滚` 三种主键冲突策略；检测到冲突时自动弹出确认框供一键选择跳过、覆盖或删表重建，迁移报告完整统计写入行数与跳过冲突行数。
6. **全功能执行历史管理 (`ConnectionStore`)**
   - 支持按关键词实时搜索历史 SQL / Redis 命令、末尾分号归一化去重、单条 `立即运行 / 编辑 / 复制 / 删除` 以及带二次确认的 `清空全部历史` 持久化清理。
7. **跨引擎实时性能监测与原生 GUI 皮肤体系 (`PerfMonitor` + `Zan.Gui` Skins)**
   - `2×3` 等宽 KPI 指标卡 + 服务端核心指标、活跃会话/表统计与本地查询剖析日志（均值、P95、慢查询计数）。
   - 100% 绑定 `Zan.Gui` 标准语义令牌（`--bg-primary` / `--bg-secondary` / `--text-primary` / `--divider` 等），默认采用 `obsidian` 深色皮肤并完整适配 `porcelain` 等全部 12 套官方皮肤。

## 构建与运行

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 运行全链路无头自检（多库连接 + CRUD/克隆增行 + 迁移冲突预检/跳过/覆盖 + 连续自动补全状态机 + 历史清理）
./build/ZanDBAdmin --smoke

# 启动原生桌面工作台
./build/ZanDBAdmin
```
