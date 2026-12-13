# API

## What / Why

The root module re-exports four names: `MySQL`, `Config`, `Connection`, and
`SslMode`.

Most callers use only `MySQL`.

`Connection` is the lower-level API for code that wants one socket without the pool.

## Core

```zig [src/main.zig]
const std = @import("std");
const mysql = @import("mysql");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    var pool = try mysql.MySQL.create(allocator, init.io, .{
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
    std.debug.print("{d}\n", .{rows[0].one});
}
```

### Symbols

| Symbol             | Signature | Purpose                                                              | Status |
| ------------------ | --------- | -------------------------------------------------------------------- | ------ |
| `mysql.MySQL`      | struct    | Pool and per-request session in one type.                            | ✅     |
| `mysql.Config`     | struct    | Connection and pool options for `create`.                            | ✅     |
| `mysql.Connection` | struct    | One socket, optionally TLS.                                          | ✅     |
| `mysql.SslMode`    | enum      | `disabled`, `preferred`, `required`, `verify_ca`, `verify_identity`. | ✅     |

### `Config`

| Field                | Type          | Default     | Meaning                                                                 |
| -------------------- | ------------- | ----------- | ----------------------------------------------------------------------- |
| `host`               | `[]const u8`  | required    | Server host. Also the TLS server name.                                  |
| `port`               | `u16`         | required    | Server port.                                                            |
| `user`               | `[]const u8`  | required    | Login user.                                                             |
| `password`           | `[]const u8`  | required    | Login password.                                                         |
| `database`           | `[]const u8`  | required    | Database selected at handshake.                                         |
| `ssl_mode`           | `SslMode`     | `.disabled` | TLS policy.                                                             |
| `ssl_ca`             | `?[]const u8` | `null`      | CA bundle path for verification.                                        |
| `max`                | `usize`       | `10`        | Maximum pooled connections.                                             |
| `connect_timeout_ms` | `u64`         | `10_000`    | Reserved; this backend does not pass a connect timeout to `std.Io.net`. |

### `MySQL` methods

| Method                        | Signature                                                                                  | Purpose                                       |
| ----------------------------- | ------------------------------------------------------------------------------------------ | --------------------------------------------- |
| `create`                      | `create(allocator, io, cfg) !*MySQL`                                                       | Allocate a pool. Does not connect.            |
| `createSession`               | `createSession(allocator, shared: *MySQL) !*MySQL`                                         | Allocate a session bound to the pool.         |
| `queryRow`                    | `queryRow(ctx: anytype, comptime T, comptime stmt, args) !?T`                              | First typed row, or `null`.                   |
| `queryRows`                   | `queryRows(ctx: anytype, comptime T, comptime stmt, args) ![]T`                            | All typed rows; caller frees the slice.       |
| `queryRowContext`             | same as `queryRow`                                                                         | Alias for callers that pass a context.        |
| `queryRowsContext`            | same as `queryRows`                                                                        | Alias for callers that pass a context.        |
| `selectSlice`                 | `selectSlice(ctx, comptime T, list: *std.array_list.Managed(T), comptime stmt, args) !i64` | Append rows to a managed list.                |
| `execWithContext`             | `execWithContext(ctx: anytype, comptime stmt, args) !i64`                                  | Execute a statement; returns affected rows.   |
| `lastInsertRowID`             | `lastInsertRowID() i64`                                                                    | Last insert id from the pinned connection.    |
| `rowsAffected`                | `rowsAffected() usize`                                                                     | Row count from the last operation.            |
| `begin`                       | `begin() !void`                                                                            | Pin a connection and start a transaction.     |
| `commit`                      | `commit() !void`                                                                           | Commit; fails when no transaction is open.    |
| `rollback`                    | `rollback() void`                                                                          | Roll back; no-op when no transaction is open. |
| `deinit`                      | `deinit() void`                                                                            | Release the session or pool and its storage.  |
| `acquireConn` / `releaseConn` | `acquireConn() !*Connection`, `releaseConn(c: *Connection) void`                           | Low-level pool checkout.                      |

The `ctx` argument is accepted for callers that pass a request context and is
never read. Passing `&init`, a request context, or any other value works.

### `Connection` methods

| Method      | Signature                                         | Purpose                                                 |
| ----------- | ------------------------------------------------- | ------------------------------------------------------- |
| `connect`   | `connect(allocator, io, cfg) !*Connection`        | Open one socket and handshake.                          |
| `queryRows` | `queryRows(comptime T, comptime stmt, args) ![]T` | Typed rows; caller frees the slice.                     |
| `exec`      | `exec(comptime stmt, args) !i64`                  | Execute a statement.                                    |
| `deinit`    | `deinit() void`                                   | Close TLS and socket, then free buffers and the struct. |

### Errors

The public methods use inferred error sets (`!T`), not a named error set. These
are the driver-specific values callers will see:

| Error                  | Meaning                                        |
| ---------------------- | ---------------------------------------------- |
| `MySqlPasswordTooLong` | Password exceeds the protocol limit.           |
| `MySqlProtocol`        | Packet was malformed or shorter than expected. |
| `MySqlAccessDenied`    | Server rejected the credentials.               |
| `MySqlAuthMore`        | Unsupported auth switch or auth-more data.     |
| `MySqlError`           | Server returned an error packet.               |
| `NonNullColumnIsNull`  | `NULL` decoded into a non-optional field.      |
| `MySqlConnectFailed`   | All connect attempts failed.                   |
| `MySqlPoolExhausted`   | No free connection within 30 seconds.          |
| `AlreadyInTransaction` | `begin()` called twice on one session.         |
| `NotInTransaction`     | `commit()` called without `begin()`.           |
| `Timeout`              | Pool acquire timed out.                        |

Standard errors from allocation, parsing, and OpenSSL also propagate.

> [!NOTE]
> Errors are part of the API. Add a new error to this table in the same pass
> that introduces it in code.

## Trade-offs and limits

The module does not own application lifecycle, logging, or config loading. It
writes one diagnostic to stderr when an auth plugin is unsupported. 

Both `create` and `createSession` heap-allocate and must be matched by `deinit`.

## See also

- [Guide](./guide.md)
- [Examples](./examples.md)
- [Architecture](./architecture.md)
