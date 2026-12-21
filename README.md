# ZanDBAdmin

使用纯 Zan (`Zan.Data` + `Zan.Gui` + `Zan.Gui.DataTable` + `Zan.Json`) 开发的原生跨引擎数据库管理工具（对标 Navicat 与 Sequel Ace 体验，**不含任何 AI 幻觉功能**，专注确定性上下文自动补全与非阻塞桌面交互）。

## 支持的数据库引擎（与 `Zan.Data` 对齐）

| 引擎 | 驱动来源 | 协议/能力 |
|---|---|---|
| SQLite | `Zan.Data.Sqlite` | 原生嵌入式（支持本地文件与 `:memory:`） |
| MySQL / MariaDB | `Zan.Data.MySql` | 原生线协议 + TLS（兼容 TiDB / OceanBase / PolarDB-X） |
| PostgreSQL / openGauss / Kingbase | `Zan.Data.Postgres` | 原生 PG 线协议 |
| SQL Server | `Zan.Data.SqlServer` | 原生 TDS 协议 + TLS |
| Redis | `Zan.Data.Redis` | 原生 RESP 协议 + TLS + 命令控制台 + Key 扫描 |
| Firebird | `Zan.Data.Firebird` | 原生线协议 + SRP 认证 |
| TDengine | `Zan.Data.TDengine` | taosAdapter REST API |
| ODBC (Oracle / 达梦 DM / ClickHouse / DuckDB) | `Zan.Data.Odbc` | 安装 unixODBC 后以 `-D ENABLE_ODBC` 编译启用 |

## 构建与运行

```bash
# 编译原生可执行文件
bash scripts/build.sh

# 运行无头自检（示例 SQLite 库 + 元数据探测 + 自动补全 + 导出 + 只读拦截 + 持久化）
./build/ZanDBAdmin --smoke

# 启动图形界面工作台（首次启动自动创建内置电商示例 SQLite 库）
./build/ZanDBAdmin
```
