# ZanDBAdmin

基于 **Zan 语言** 与原生 **Zan.Gui / Zan.Gui.DataTable / Zan.Data / Zan.Net / Zan.AppUpdate / Zan.Security / Zan.Keychain / Zan.Diagnostics** 构建的**开源跨引擎多模数据库桌面管理工具**（对标 **Navicat Premium + TablePlus + DataGrip + Sequel Ace** 体验基线），**零 AI 幻觉特性**，专注确定性词法分析、凭据认证加密、三层连接保活与断线透明自愈、全引擎实时性能监测及 GitHub Releases 防篡改自动版本更新。

## 支持的 13 种数据库引擎（与 `Zan.Data` / `Zan.Data.ZanDb` 原生对齐）

| 引擎家族 | 具体支持 | 底层驱动 |
| :--- | :--- | :--- |
| **ZanDB 原生多模引擎** | **ZanDB (本地嵌入式多模库 `.zdb`)**：单库融合 `RecordTable`（`.ztab/.zblob/.zidx/.zwal` 定长槽位与二级索引）、`Collection`（无模式 JSON + BM25 全文倒排索引）、`VectorTable`（`.zvec/.zhnsw` HNSW 浮点/SQ8 量化近邻向量表）、`ZanStore`（LSM 键值引擎 `__zandb_kv__`），原生支持 `.zkey` AES-256 页级透明加密与 `OpenReadOnly` 无锁并发只读诊断<br>**ZanDB Server (远程服务)**：默认 `19740` 端口 TCP 协议、Token 鉴权、请求幂等键与心跳保活 | `Zan.Data.ZanDb` / `Zan.Data.ZanDb.Server` |
| 嵌入式关系库 | SQLite（含内置电商演示库、SQLCipher、原生系统文件选择/新建） | `Zan.Data.Sqlite` |
| MySQL 生态 | MySQL 5.7/8.x/9.x、MariaDB、TiDB、OceanBase（`localhost` IPv4/IPv6 双栈自动回退 + `caching_sha2_password` 自签名 TLS 自动握手） | `MySql8Client` + `Zan.Data.MySql` |
| PostgreSQL 生态 | PostgreSQL、openGauss、Kingbase、Vastbase | `Zan.Data.Postgres` |
| 企业关系库 | SQL Server | `Zan.Data.SqlServer` |
| 内存键值库 | Redis / Valkey（`db0..dbN` 逻辑库按需展开、百万 Key `O(1)` 游标增量 `SCAN`、命名空间聚合、大 Key 有界预览与非阻塞 `UNLINK`） | `Zan.Data.Redis` |
| 专用 / 通用驱动 | Firebird、TDengine（REST）、ODBC（Oracle/DM/ClickHouse/DuckDB） | `Zan.Data.Firebird` / `TDengine` / `Odbc` |

## 核心功能模块

1. **ZanDB 四位一体多模可视化工作台 (`ZanDbConnection` + `MainWindow.ZanDb` + `PerfMonitor.ZanDb`)**
   - **对象树多模自动发现与标签识别**：自动识别并标注 `RecordTable`、`[集合]`（JSON/BM25）、`[向量]`（HNSW）与 `[KV]`（ZanStore LSM），右键支持可视化创建无模式文档集合、创建自定义维度与 Cosine/L2/SQ8 量化 HNSW 向量表，以及一键执行 `ZANDB STATS`、`ZANDB INTEGRITY_CHECK`、`ZANDB CHECKPOINT`、`ZANDB MERGE_SEGMENTS` 与 `ZANDB VACUUM`。
   - **SQL + 多模统一检索 DSL**：支持标准 `SELECT / INSERT / UPDATE / DELETE / CREATE / ALTER / DROP`，同时原生支持 `NEAR '[0.92, 0.18, ...]'` HNSW 向量近邻搜索、`WHERE content MATCH '关键词'` BM25 全文检索、`KV GET / PUT / DEL / SCAN` 与 `EXPLAIN` 索引下推执行计划剖析。
   - **ZanDB 六维实时性能监测**：实时采集 `BlockCache` 块缓存命中率、ZanStore LSM 段数、WAL 体积、全局 Revision 写入速率、各 `RecordTable` 墓碑率（自动提示 `VACUUM`）、各 `VectorTable` HNSW 增量缓冲与整库 `IntegrityCheck` 物理校验。
2. **三层连接保活与空闲断线透明自愈 (`DbSession.KeepAlive` + `SessionKeepAliveTimer`)**
   - **逻辑会话与物理套接字解耦**：服务端因 `wait_timeout`、云 SLB/NAT 网关空闲老化或笔记本休眠唤醒断开底层连接时，左侧展开的对象树与已打开的数据表/查询页签保持原位不坍塌。
   - **可配置协议级空闲心跳**：每个连接支持配置 `30s / 60s（默认）/ 120s / 300s / 关闭` 空闲保活探针（MySQL 原生 `COM_PING`、Redis `PING`、ZanDB Server `PingAsync`、其余引擎轻量探针），同时覆盖主浏览连接与所有独立查询页签槽位。
   - **非事务操作无感重连与上下文还原**：遭遇半开断连时自动重建物理连接、恢复当前活动库（`USE` / `SET search_path` / Redis `SELECT dbN`）并透明重试一次；若正处于未提交显式 `BEGIN` 事务则严格拒绝伪造重连并给出明确回滚诊断。
3. **凭据加密保险箱、环境颜色护栏与连接 URL 一键导入导出 (`CredentialVault` + `SqlSafetyGuard` + `ConnectionUriParser`)**
   - **AES-256-GCM 零明文落盘与 Keychain 主密钥托管**：主密钥封存于 `Zan.Keychain`，连接密文采用 `AesGcm` + `profile.id` AAD 认证加密；支持 `zandb://`、`zandb-server://`、`mysql://`、`mariadb://`、`postgres://`、`opengauss://`、`kingbase://`、`sqlserver://`、`redis://`、`sqlite://`、`taos://` 一键解析与脱敏导出。
4. **TablePlus 风格多格草稿原子提交、Cmd/Ctrl+K 全局快速跳转与 13 引擎实时性能监测**
   - 支持多格修改与待删行草稿暂存、`预览 SQL`、单事务原子提交、无主键重复行误改拦截、跨引擎表结构与批量数据迁移（含 SQLite/MySQL/PG 与 ZanDB 互迁），以及 6 大视图实时性能巡检与 Markdown 报告导出。
5. **开源 GitHub Releases 监测、CI/CD 自动发版与客户端防篡改自动自更新 (`GitHubUpdater` + `UpdateDialog`)**
   - **GitHub Releases 自动监测与一键自更新**：启动后台静默检查（可在更新中心随时开关）及顶部工具栏 **`检查更新`** 入口，监控 `joyspinch/ZanDBAdmin` 最新 Release，基于 SemVer 2.0 比对版本，跟随 302 下载对应平台包并强制执行 **`SHA256SUMS.txt` SHA-256 防篡改核验**（不匹配即刻销毁），备份旧版后由分离式 `--zan-apply-update` 更新进程原子替换 `.app` / `.exe` 并自动重启，支持一键回滚上一版本。
   - **GitHub Actions CI 与 Tag 自动发版**：内置 `.github/workflows/ci.yml`（开源合规、1200 行预算、代码卫生与编译冒烟门禁）与 `.github/workflows/release.yml`（推送 `v*.*.*` 标签或手动触发自动构建双端精简包、生成 `SHA256SUMS.txt` 并发布到 GitHub Releases）。

## 构建、测试与发布

```bash
# 编译二进制（自动定位本地 zanc 与扩展包）
bash scripts/build.sh

# 一键运行五阶全量回归门禁（开源合规与代码卫生 + --publish 严格空安全检查 + 13 引擎/保活/ZanDB 多模核心冒烟 + Keychain/GitHub 自动更新闭环/脱敏诊断回归 + 实窗 UiDriver 验收）
bash scripts/test.sh

# 导出脱敏崩溃与配置诊断包（自动剔除凭据、路径用户名与本地数据库文件）
./build/ZanDBAdmin --export-diagnostics /tmp/zandbadmin_diag.zip

# 构建 macOS arm64 (ZanDBAdmin.app) 与 Windows x64 (ZanDBAdmin.exe) 零外部动态库单文件精简发布包（--link-mode static -Oz --codegen-units 1 --strip）并生成 dist/SHA256SUMS.txt
bash scripts/publish.sh all
```
