# ZanDBAdmin 隐私与数据处理政策（Privacy Policy）

**生效日期**：2026-12-22

ZanDBAdmin 坚持**客户端直连、密码零明文落盘、零查询遥测**的隐私安全架构。

## 1. 数据库直连与本地优先（Zero Cloud Relay）
- 所有数据库连接（PostgreSQL、MySQL、SQLite、Redis、SQL Server、Firebird、TDengine、ODBC）均由您的本机客户端直接与目标数据库端点建立原生协议通信，不经过任何第三方云端中转服务器。
- 您的 SQL 脚本、查询结果集、表结构元数据与导出文件 100% 留存在您的本机内存与指定磁盘路径中。

## 2. 数据库连接密码加密存储（`Zan.Keychain`）
- 数据库连接密码、SSH 隧道密钥与商业授权会话统一由 `Zan.Keychain` 托管至操作系统原生凭据保险库（macOS Keychain / Windows Credential Manager）或设备绑定的 AES-256-GCM 认证加密保险库，本地连接配置文件（JSON）绝不保存任何明文数据库密码。

## 3. 崩溃诊断与连接串脱敏（默认关闭）
- **默认关闭**：`telemetryOptIn` 默认设为 `false`。异常退出时，`CrashGuard`（`Zan.Diagnostics`）仅在本地用户目录 `crashes/` 下保存崩溃摘要，绝不自动上传。
- **PII 与 DSN 严格脱敏**：所有崩溃堆栈与诊断包在落盘前均自动遮蔽数据库连接串密码、本机用户名目录、电子邮箱及 Bearer Token / API Key。

## 4. 自动更新与您的控制权
- 自动更新（`Zan.AppUpdate`）仅通过 HTTPS 拉取经 RSA 数字签名与 SHA-256 校验的版本清单，不携带任何库名、表名或查询记录。您可随时在连接管理器中移除保存的钥匙串凭据或清空本地配置目录。
