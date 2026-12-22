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

1. **真实多连接分组管理与精准目标连接上下文 (`SessionManager` + 36px 固定高度 `ToolStrip` + 三级扁平对象树)**
   - **真实分组目录与展开态记忆**：按连接的 `groupName`（如 `本地示例`、`测试环境`、`生产环境`、`迁移目标`）自动构建可折叠分组目录并展示在线统计（如 `1/2 在线`），连接展开后直接扁平展示数据表（含实时行数徽标 `orders (5)`）与视图。
   - **精准选中连接绑定与零重复按钮**：顶部 `连接属性 / 刷新 / 断开` 与左上连接状态卡始终绑定左侧对象树**当前选中的目标连接**；外观皮肤切换统一收敛到窗口原生标题栏设置入口，工具栏不放置重复的皮肤按钮，且全局工具条、页签栏与各工作区 40px 工具条均锁定 `flex-shrink: 0` 固定高度，切换任意页签或增减连接零跳动。
   - **全层级右键快捷操作**：分组右键支持“在此分组新建连接”、“连接/断开本组全部数据库”、“重命名分组”；连接右键支持“克隆连接配置”、“移动到其他分组”；数据表右键支持“在标签页中打开数据表”、“快速新增一行”、“插入表名到当前 SQL”、“导出整表为 CSV”。
2. **Navicat 风格多数据表独立标签页、选中行批量克隆与双层可收起检视器 (`BrowseTabModel` + `CrudEngine` + `DbResultRowSource`)**
   - **多数据表独立可关闭卡片标签页**：点击任意多张表或视图（支持跨不同数据库连接）时，在顶部 32px 卡片标签栏并排打开独立页签（如 `order_items @示例库 ×`、`products @示例库 ×`），每个页签独立保留所属连接、可视化筛选条件、列快筛状态、当前页码、已勾选行与缓存结果集，支持 `Cmd/Ctrl+W`、`关闭其他` 与 `全部关闭`。
   - **基于真实选中行的一键克隆与批量操作**：开启 `DataTable` 行勾选框（`showSelect = true`），`一键克隆` 与 `删除` 严格作用于**当前选中/勾选的 1 行或多行**（多选时自动显示 `一键克隆 (N)` / `删除 (N)`，右键菜单不清空已有多选），同时保留 `+ 新增`（`Cmd/Ctrl+N`）与 `复制新增`（`Cmd/Ctrl+D`，自动将整型自增主键置空预填）。
   - **自定义每页行数输入**：底部分页区提供可直接编辑的自定义每页行数输入框（`每页 [ 100 ] 行`，支持任意 `1 ~ 50000` 正整数回车即生效并自动持久化）。
   - **双层防截断行详情检视器与显式收起开关**：右侧检视面板第 1 行提供标题与显式 `收起 ×` 按钮，第 2 行独立铺开 `+ 新增 / 克隆行 / 复制 JSON / 保存修改`（全员 `flex-shrink: 0` 零截断），与工具条 `检视器 ✓` 按钮及 `Cmd/Ctrl+I` 实时双向同步。
3. **可视化表结构与跨方言 DDL 设计 (`TableDdlBuilder` + `TableDesignerDialog`)**
   - 二级标签页独立展示字段定义、索引列表与原始 `CREATE DDL`。
   - 支持可视化新建表（等宽对齐列头 + 动态增删列 + 实时跨方言 DDL 预览）、添加字段、新建索引与安全删表。
4. **多标签页 SQL / Redis 查询与代码编辑器式光标浮动 `Tab` 补全 (`SqlCodeTextArea` + `CompletionEngine` + `SqlFormatter`，零 AI)**
   - **代码编辑器式光标跟随浮动候选框**：彻底摒弃静态按钮条，在输入标识符或点号（`.`）时于光标正下方弹出非抢焦浮动候选列表（`CompletionPopupPanel`），支持 `↑ / ↓` 切换候选、`Tab` 或 `Enter` 上屏补全（自动定位 `$0` 光标落点且绝不泄漏多余制表符/换行）、`Esc` 关闭、`Ctrl+Space` 手动唤起及鼠标点击上屏。
   - **8 态 SQL 子句状态机与前置表缩写点号解析**：支持已声明表别名点号补全（`o.tot` → `total_cents`），以及尚未书写 `FROM` 子句时的表名首字母缩写/前缀点号补全（`SELECT u.` → `users` 列、`SELECT oi.` → `order_items` 列）与 Redis 命令/Key 补全。
   - 查询工具栏常驻**执行连接直选框**，支持多查询卡片标签页（`Cmd/Ctrl+T`）、光标单句执行（`Cmd/Ctrl+Enter`）、全部执行（`Cmd/Ctrl+Shift+Enter`）、SQL 格式化（`Cmd/Ctrl+Shift+F`）与 `EXPLAIN`（`Cmd/Ctrl+E`）。
5. **跨库数据迁移、冲突预检与三级冲突处理 (`DataMigrator`)**
   - 采用 `Grid.Of(2)` + 双列对齐 `FormGroup` 规整编排源库/目标库与迁移策略表单。
   - **迁移前冲突预检 (`冲突预检`) 与三级冲突策略**：正式写入前自动扫描目标库同名表存在性、已有行数与缺失列阻断；支持 `跳过冲突行`、`覆盖冲突行` 与 `遇冲突中止回滚` 三种主键冲突策略，检测到冲突自动弹窗确认并在迁移报告中精确统计写入与跳过行数。
6. **全功能执行历史管理 (`ConnectionStore`)**
   - 支持按关键词实时搜索历史 SQL / Redis 命令、末尾分号归一化去重、单条 `立即运行 / 编辑 / 复制 / 删除` 以及带二次确认的 `清空全部历史` 持久化清理。
7. **跨引擎实时性能监测与原生 GUI 皮肤体系 (`PerfMonitor` + `Grid.Of(3)` + `Zan.Gui` Skins)**
   - 采用 `Grid.Of(3)` 数学等宽三列网格编排 6 张 KPI 指标卡（上下两排卡片左右边缘像素级严格对齐），配合服务端核心指标、活跃会话/表统计与本地查询剖析日志（均值、P95、慢查询计数）。
   - 100% 绑定 `Zan.Gui` 标准语义令牌（`--bg-primary` / `--bg-secondary` / `--text-primary` / `--divider` 等），完整适配 `obsidian`（深色）、`porcelain`（浅色）等全部 12 套内置皮肤。

## 构建与运行

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 运行全链路无头自检（多库连接 + 多表标签模型 + CRUD/克隆增行 + 迁移冲突预检/跳过/覆盖 + 自动补全状态机 + 历史清理）
./build/ZanDBAdmin --smoke

# 启动原生桌面工作台
./build/ZanDBAdmin
```
