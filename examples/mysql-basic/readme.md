# mysql-basic

The smallest runnable app in mysql.zig. It constructs a real connection pool
from the library source and connects only when asked to.

## Run

From the repository root:

```bash [shell]
cd examples/mysql-basic
zig build
./zig-out/bin/mysql-basic
```

`zig build run` builds and runs in one step. With no database the output is:

```text
Client ready. Set MYSQL_RUN_QUERY=1 or MYSQL_TODO=1 to connect.
```

## Configuration file

The example reads `configs/.env` on startup. `zig build run` sets the working
directory to this package, so the path resolves from anywhere. Uncomment keys in
the file instead of exporting them by hand.

Values already in the process environment win over the file. Point
`MYSQL_ENV_FILE` at another path to use a different file:

```bash [shell]
MYSQL_ENV_FILE=./configs/.todo.env MYSQL_TODO=1 zig build run
```

Blank lines, `#` comments and `export ` prefixes are ignored. Quoted values are
supported; double quotes decode `\n`, `\r`, `\t` and escapes. The file is capped
at 1 MiB.

## Smoke query

```bash [shell]
MYSQL_RUN_QUERY=1 ./zig-out/bin/mysql-basic
```

This runs `SELECT 1 AS one` and prints `one = 1`. The statement is a comptime
argument to the driver, so this mode does not accept a query from the
environment.

## Todo CRUD

Set `MYSQL_TODO=1` to run a full create/read/update/delete cycle:

```bash [shell]
MYSQL_TODO=1 ./zig-out/bin/mysql-basic
```

The app creates the `demo` database and `demo.todos` table, inserts one row,
reads it back, reads just the title, updates the row inside a transaction,
deletes it and reads again. Each step prints a line:

```text
created:  [{"id":"todo-1","title":"Write the example","done":false}]
title:    Write the example
updated:  [{"id":"todo-1","title":"Write the example","done":true}]
deleted:  []
```

Todo mode connects without selecting a database and uses the fully qualified
`demo.todos` table, so a fresh server works. It deletes any existing `todo-1`
row before inserting, so repeated runs produce the same output. TLS settings
still apply.

## Native TLS

Set `MYSQL_SSL_MODE=required` for an encrypted connection and `MYSQL_SSL_CA`
when the server certificate needs verification. The values are passed straight
to `mysql.Config`.

## Build layout

This is its own Zig package with `build.zig`, `build.zig.zon`, `configs/.env`,
`src/main.zig` and `src/env_file.zig`. Its zon pins `translate_c`; `build.zig`
imports the library source and the OpenSSL header directly, so no sibling path
dependency is needed. `zig build test` runs the config and dotenv unit tests.

> [!NOTE]
> The CRUD path needs a live MySQL server. CI only builds and tests the example;
> it does not set `MYSQL_TODO`.
