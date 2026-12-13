# mysql.zig

[![CI](https://github.com/im-ng/mysql.zig/actions/workflows/ci.yml/badge.svg)](https://github.com/im-ng/mysql.zig/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A native Zig driver for MySQL. It speaks the MySQL / MariaDB text protocol over
a socket, with no native client library in the query path. It supports
`mysql_native_password` and `caching_sha2_password`, including RSA full-auth on a
plain socket. TLS is available through the bundled OpenSSL shim.

This is a standalone Zig 0.17.0 module with no external project dependency.

> [!NOTE]
> The driver sources are derived from the MySQL datasource in the `zero`
> framework (`src/datasource/sql/mysql.zig` and `src/datasource/sql/rsa.zig`).
> They were adapted to build and import on their own.

## Quickstart

Requires Zig 0.17.0. Bun is needed only for the documentation site.

```bash [shell]
git clone https://github.com/im-ng/mysql.zig.git
cd mysql.zig
zig build test
zig build test -Doptimize=ReleaseSafe
zig build run
```

`zig build run` builds a demo that creates a pool without connecting, so it
works with no server running.

Add it as a dependency:

```bash [shell]
zig fetch --save https://github.com/im-ng/mysql.zig/archive/refs/heads/main.tar.gz
```

Then import the module and wire the `translate_c` dependency used by the TLS
shim. See `build.zig` in this repo for the exact pattern.

```zig
const mysql = @import("mysql");

var pool = try mysql.MySQL.create(allocator, io, .{
    .host = "127.0.0.1",
    .port = 3306,
    .user = "root",
    .password = "",
    .database = "app",
});
defer pool.deinit();

var session = try mysql.MySQL.createSession(allocator, pool);
defer session.deinit();

const Row = struct { one: i64 };
const rows = try session.queryRows(&init, Row, "SELECT 1 AS one", .{});
defer allocator.free(rows);
```

`&init` is an unused context handle. Pass any value you like; the driver does
not read it.

## Documentation

The canonical documentation hub is [`docs/README.md`](docs/README.md), published as mysql.zig Docs. Start with the [getting-started page](docs/start.md) for a guided tour.

## Examples

[`examples/README.md`](examples/README.md) indexes the runnable mini-apps. Each example is a standalone Zig package with its own build files and configuration template.

```bash [shell]
cd examples/mysql-basic
zig build test
zig build
./zig-out/bin/mysql-basic
```

Set `MYSQL_RUN_QUERY=1` and the connection keys from `configs/.env` to run a
real `SELECT 1 AS one`. Set `MYSQL_TODO=1` instead for a full create/read/update/
delete cycle. No keys are needed for the default, server-free path.

## Configuration

Copy the commented keys in [`configs/.env`](configs/.env) into your environment as needed. Every key is prefixed with `MYSQL_` so it cannot collide with another project's settings.

The driver itself reads no environment variables. The example and your
application map keys to `mysql.Config`.

## Limits

- Placeholders are escaped literals, not binary bind parameters.
- Row structs decode by column order. Nullable columns need optional fields.
- `connect_timeout_ms` is reserved; this backend does not enforce it.
- The default test step is offline. Live-server tests are not part of this port.

## License

MIT. See [LICENSE](LICENSE).
