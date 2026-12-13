# Guide 

## What / Why

The module exposes values, not a singleton. You create a pool, create a session
from it, call methods on the session, and free what you get back. That makes the
same code work in an application, a test, and an example.

> [!IMPORTANT]
> Initialization is explicit. No socket opens until a query needs one.

## Core

1. **Add the module** to `build.zig.zon` / `build.zig`, or import
   `src/root.zig` directly as this repo's example does.
2. **Construct** a pool with `mysql.MySQL.create(allocator, io, cfg)`.
3. **Create a session** with `mysql.MySQL.createSession(allocator, pool)`.
4. **Call** a query method and handle both the ok value and the errors.
5. **Release** rows, session, and pool in that order.

See [api](./api.md) for the exact signatures and error values.

## Example first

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

    const User = struct { id: i64, name: []const u8 };
    const rows = try session.queryRows(&init, User, "SELECT id, name FROM users", .{});
    defer allocator.free(rows);
    for (rows) |row| {
        std.debug.print("{d}: {s}\n", .{ row.id, row.name });
    }
}
```

The first argument after `self` is a context handle. The driver ignores it, so
`&init` works; callers can pass any value in that position.

Run the repository's no-server demo with:

```bash [shell]
zig build run
```

## Trade-offs and limits

| Area | Status |
| ---- | ------ |
| Pool + sessions | ✅ |
| Typed rows and placeholders | ✅ |
| Transactions and TLS | ✅ |
| Live-server integration suite | ⏳ |

Rows are structs decoded by column order, not by field name. Supported field
types are integers, floats, `bool`, `[]const u8`, and optionals of those. A
`NULL` column landing in a non-optional field returns `error.NonNullColumnIsNull`.

> [!WARNING]
> The `?` placeholders are replaced with escaped literals, not sent as binary
> bind parameters. Escape handling assumes `NO_BACKSLASH_ESCAPES`, which the
> driver sets on connect.

## See also

- [API reference](./api.md)
- [Examples](./examples.md)
- [Documentation hub](./README.md)
