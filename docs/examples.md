# Examples

This page lists complete programs you can build and copy.

## What / Why

An example compiles the public API the way a reader will actually use it. CI
builds the example, so a snippet here cannot quietly drift from the library.

## Core

Every example lives under `examples/<name>-basic/` with its own `build.zig`,
`build.zig.zon`, `configs/.env`, `src/main.zig`, and `readme.md`.

| Example | Shows | Status |
| ------- | ----- | ------ |
| `mysql-basic` | Pool, session, typed queries, transactions, CRUD, env config | ✅ |
| Live-server integration suite | Opt-in tests against a real MySQL server | ⏳ |

## Example first

```bash [shell]
cd examples/mysql-basic
zig build test
zig build
./zig-out/bin/mysql-basic
```

With no database, the program prints:

```text
Client ready. Set MYSQL_RUN_QUERY=1 or MYSQL_TODO=1 to connect.
```

```zig [examples/mysql-basic/src/main.zig]
const std = @import("std");
const mysql = @import("mysql");

pub fn main(init: std.process.Init) !void {
    var pool = try mysql.MySQL.create(init.gpa, init.io, .{
        .host = "127.0.0.1",
        .port = 3306,
        .user = "root",
        .password = "",
        .database = "app",
    });
    defer pool.deinit();

    var session = try mysql.MySQL.createSession(init.gpa, pool);
    defer session.deinit();

    const Row = struct { one: i64 };
    const rows = try session.queryRows(&init, Row, "SELECT 1 AS one", .{});
    defer init.gpa.free(rows);
    std.debug.print("one = {d}\n", .{rows[0].one});
}
```

The example is its own package. It imports `../../src/root.zig` by relative path
and translates `../../src/tls/openssl.h` itself, so it needs no sibling path
dependency.

## Todo CRUD

Set `MYSQL_TODO=1` to run the full create/read/update/delete cycle. The example
creates `demo` and `demo.todos`, writes one row, reads it back, updates it in a
transaction, deletes it and reads again:

```bash [shell]
MYSQL_TODO=1 ./zig-out/bin/mysql-basic
```

```text
created:  [{"id":"todo-1","title":"Write the example","done":false}]
title:    Write the example
updated:  [{"id":"todo-1","title":"Write the example","done":true}]
deleted:  []
```

Todo mode connects without a selected database and uses qualified table names,
so a fresh server works. The row is deleted before insert, so reruns are stable.

## Configuration file

The example reads `configs/.env` at startup, so keys can live in a file instead
of the shell. Uncomment the ones you need and run:

```bash [shell]
cd examples/mysql-basic && zig build run
```

Process environment values win over file values. Set `MYSQL_ENV_FILE` to read
another path; a missing explicit path is an error. The loader skips comments and
handles quoted values. See the example's readme for the exact syntax.

## Trade-offs and limits

Examples are deliberately small. The CRUD path needs a live server and is not
run by CI. The smoke query is a comptime argument, so it cannot be changed from
the environment.

> [!WARNING]
> Set `MYSQL_SSL_MODE` and `MYSQL_SSL_CA` when the server requires TLS. The
> example passes both straight to `mysql.Config`.

## See also

- [Guide](./guide.md)
- [API reference](./api.md)
- [Documentation hub](./README.md)
