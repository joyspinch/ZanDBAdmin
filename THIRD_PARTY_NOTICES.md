# Third-Party Notices

ZanDBAdmin incorporates or depends on the following permissive open-source packages, embedded storage engine, vector icons, and database wire protocol specifications. All runtime dependencies are distributed under permissive or public-domain licenses (MIT / BSD / Public Domain). No GPL, AGPL, SSPL, or LGPL copyleft client libraries are linked or incorporated into this product.

## 1. Zan Language Standard Library & SDK Packages
- **Components**: `Zan.Account`, `Zan.AppUpdate`, `Zan.Commercial`, `Zan.Data`, `Zan.Data.Firebird`, `Zan.Data.MySql`, `Zan.Data.Odbc`, `Zan.Data.Orm`, `Zan.Data.Postgres`, `Zan.Data.Redis`, `Zan.Data.SqlServer`, `Zan.Data.Sqlite`, `Zan.Data.TDengine`, `Zan.Diagnostics`, `Zan.Gui`, `Zan.Gui.DataTable`, `Zan.Gui.Dialogs`, `Zan.Gui.Tasks`, `Zan.Gui.Testing`, `Zan.Gui.Theme`, `Zan.Json`, `Zan.Keychain`, `Zan.Security`
- **License**: MIT License

## 2. SQLite Embedded Database Engine
- **Component**: `libsqlite3` (`libsqlite3.dylib` / `libsqlite3-0.dll`)
- **License**: Public Domain

## 3. Tabler Icons
- **Component**: Embedded vector icon set (`Zan.Gui/src/Zan/Gui/icons/tabler.json`)
- **License**: MIT License

## 4. Clean-Room Wire Protocol Specifications Referenced
- **PostgreSQL Frontend/Backend Protocol v3.0**: Native Zan wire protocol implementation
- **MySQL Client/Server Protocol & MariaDB Wire Compatibility**: Native Zan wire protocol implementation
- **Redis Serialization Protocol (RESP2 / RESP3) & MS-TDS**: Native Zan wire protocol implementations
