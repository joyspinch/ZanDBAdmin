# ZanDBAdmin

基于 **Zan 语言** 与原生 **Zan.Gui / Zan.Gui.DataTable / Zan.Data / Zan.Security / Zan.Keychain** 构建的商业级跨引擎桌面数据库管理工具，对标 **Navicat Premium + TablePlus + DataGrip + Sequel Ace** 体验基线，**零 AI 幻觉特性**，专注确定性词法分析、凭据认证加密、物理连接隔离与实时 Schema 自动补全。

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

1. **凭据加密保险箱、环境颜色护栏与连接 URL 一键导入导出 (`CredentialVault` + `SqlSafetyGuard` + `ConnectionUriParser`)**
   - **AES-256-GCM 零明文落盘与 Keychain 桥接**：彻底消除 `connections.json` 明文密码，采用纯 Zan 原生 `AesGcm`（96-bit CSPRNG IV + 128-bit 认证标签 + `profile.id` 绑定 AAD + `0600` 权限 `.vault.key` 主密钥）与 `Zan.Keychain` 隔离保护，并自动将历史明文配置无缝升级为加密密文。
   - **开发 / 预发 / 生产四级环境护栏**：连接配置支持标记 `本地开发`（绿）、`测试预发`（琥珀）与 `生产环境`（红边高亮），在侧栏连接卡、对象树与查询工具栏同步展示环境警示徽标。
   - **连接串 URL 一键解析与导出**：支持 `mysql://`、`mariadb://`、`postgres://` / `postgresql://`、`opengauss://`、`kingbase://`、`sqlserver://`、`redis://` / `rediss://`、`sqlite://`、`taos://` 一键填入与脱敏复制。
2. **TablePlus 风格多格草稿暂存、SQL 预览原子提交、外键跨表跳转与多表标签页 (`BrowseTabModel` + `BrowseChangeSet` + `CrudEngine`)**
   - **多格/多行草稿暂存与单事务原子提交**：双击单元格或使用右侧检视器修改多处字段、标记待删行后实时显示 `● ` 脏标记与底部 `待提交` 计数；支持 **`预览 SQL`** 审查完整事务脚本、**`Cmd/Ctrl+S` 单事务原子提交**（遇唯一键/外键冲突自动整批回滚并**完整保留用户已填草稿**）及一键撤销；对无主键表内置**完全重复行误改/误删安全守卫**。
   - **外键关联一键跳转 (`↗`) 与 JSON 多行展开编辑器**：自动解析 DDL `FOREIGN KEY` 与 `*_id` 关系，在检视器字段头与表格右键菜单提供一键跨表定位关联记录；任意字段支持打开多行展开编辑器执行 **JSON 语法校验、2 空格美化缩进与单行压缩**。
   - **Navicat 风格多表独立卡片标签页**：跨连接并排打开任意多张表或视图，独立保留筛选、服务端 `ORDER BY` 排序、列快筛、页码、勾选行与待提交草稿；支持自定义每页行数（`1 ~ 50000`）与一键复制 Markdown / TSV。
3. **页签级物理连接隔离、高危 SQL 词法预拦截、实时中断 (`停止`) 与光标浮动 `Tab` 补全 (`DbSession.Pool` + `SqlSafetyGuard` + `CompletionEngine`)**
   - **页签独立物理连接槽位与空闲自动重连**：每个查询标签页拥有独立于主浏览/监测连接的物理 `IDbConnection` 与独立事务状态（在查询 1 开启 `BEGIN` 测试写入绝不阻塞或污染数据浏览与其他查询页），主浏览连接支持空闲断线透明单次重连。
   - **高危 SQL 词法预拦截与实时查询中断 (`停止` / `Cmd+.`)**：跳过引号字面量与行/块注释，精准拦截缺少顶层 `WHERE` 的全表 `UPDATE` / `DELETE`、`DROP DATABASE` 以及生产环境下的 `DROP TABLE` / `TRUNCATE`；运行态提供红色 **`停止`** 按钮，经独立取消队列调用 `sqlite3_interrupt` / `KILL QUERY` / `pg_cancel_backend` 即刻终止慢查询。
   - **原生脚本工作流与光标浮动 `Tab` 补全**：支持 `Cmd/Ctrl+O` 打开、`Cmd/Ctrl+S` 保存 `.sql` 脚本、`Cmd/Ctrl+F` 内联查找替换、`Cmd/Ctrl+/` 行注释切换、多语句多结果集子标签页，以及紧贴光标正下方的 8 态 SQL / 表别名 / 前置缩写 `Tab` 自动补全。
4. **CSV / TSV / JSON 可视化数据导入向导 (`DataImporter` + `ImportDataDialog`)**
   - 支持 RFC 4180 CSV、Excel TSV 与 JSON 对象数组（文件选择或剪贴板直贴），内置前 20 行实时预览网格、自动类型推断建表及跳过/覆盖 (UPSERT)/回滚三级冲突策略。
5. **可视化表结构设计器、跨库迁移冲突预检与定时性能监测 (`TableDesignerDialog` + `DataMigrator` + `PerfMonitor`)**
   - 表结构页内置字段类型与复合索引芯片点选及实时 DDL 预览；数据迁移提供源表复选框选择网格与三级主键冲突治理；性能监测支持 `3s/5s/10s` 自动采集与剖析日志一键 `EXPLAIN`，完整适配 12 套 `Zan.Gui` 内置皮肤。

## 构建与运行

```bash
# 编译二进制（自动定位本地 zanc 与 zan-packages-split）
bash scripts/build.sh

# 运行商业级全链路无头自检（AES-256-GCM 凭据保险箱 + 高危 SQL 拦截 + 页签物理连接隔离与并发查询中断 + 草稿预览/原子提交/无主键保护 + 外键跳转 + 导入导出 + 迁移冲突治理 + 自动补全状态机 + ★ 收藏夹历史）
./build/ZanDBAdmin --smoke

# 启动原生桌面工作台
./build/ZanDBAdmin
```
