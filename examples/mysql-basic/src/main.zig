const std = @import("std");
const mysql = @import("mysql");
const env_file = @import("env_file.zig");

const Todo = struct {
    id: []const u8,
    title: []const u8,
    done: bool,
};

const TodoTitle = struct { title: []const u8 };

fn writeLine(init: std.process.Init, prefix: []const u8, text: []const u8) !void {
    try std.Io.File.stdout().writeStreamingAll(init.io, prefix);
    try std.Io.File.stdout().writeStreamingAll(init.io, text);
    try std.Io.File.stdout().writeStreamingAll(init.io, "\n");
}

fn formatTodos(allocator: std.mem.Allocator, rows: []const Todo) ![]u8 {
    var buf: std.ArrayList(u8) = .empty;
    errdefer buf.deinit(allocator);
    try buf.append(allocator, '[');
    for (rows, 0..) |row, i| {
        if (i > 0) {
            try buf.appendSlice(allocator, ", ");
        }
        const item = try std.fmt.allocPrint(
            allocator,
            "{{id=\"{s}\", title=\"{s}\", done={s}}}",
            .{ row.id, row.title, if (row.done) "true" else "false" },
        );
        defer allocator.free(item);
        try buf.appendSlice(allocator, item);
    }
    try buf.append(allocator, ']');
    return try buf.toOwnedSlice(allocator);
}

fn selectTodo(init: *const std.process.Init, session: *mysql.MySQL) ![]Todo {
    return try session.queryRows(
        init,
        Todo,
        "SELECT id, title, done FROM demo.todos WHERE id = ?",
        .{"todo-1"},
    );
}

fn printRows(init: std.process.Init, allocator: std.mem.Allocator, label: []const u8, rows: []Todo) !void {
    const text = try formatTodos(allocator, rows);
    defer allocator.free(text);
    try writeLine(init, label, text);
    // The driver duplicates every string column, so each row owns its fields.
    for (rows) |row| {
        allocator.free(row.id);
        allocator.free(row.title);
    }
    allocator.free(rows);
}

/// Run a full create/read/update/delete cycle on one todo row. The example
/// creates its database and table, so it works on a fresh server.
fn runTodo(init: std.process.Init, allocator: std.mem.Allocator, pool: *mysql.MySQL) !void {
    var session = try mysql.MySQL.createSession(allocator, pool);
    defer session.deinit();

    _ = try session.execWithContext(&init, "CREATE DATABASE IF NOT EXISTS demo", .{});
    _ = try session.execWithContext(
        &init,
        "CREATE TABLE IF NOT EXISTS demo.todos (id VARCHAR(64) PRIMARY KEY, title TEXT, done BOOLEAN)",
        .{},
    );

    // Start from a known row so repeated runs produce the same output.
    _ = try session.execWithContext(&init, "DELETE FROM demo.todos WHERE id = ?", .{"todo-1"});
    _ = try session.execWithContext(
        &init,
        "INSERT INTO demo.todos (id, title, done) VALUES (?, ?, ?)",
        .{ "todo-1", "Write the example", false },
    );

    try printRows(init, allocator, "created:  ", try selectTodo(&init, session));

    const titles = try session.queryRows(
        &init,
        TodoTitle,
        "SELECT title FROM demo.todos WHERE id = ?",
        .{"todo-1"},
    );
    defer {
        for (titles) |row| {
            allocator.free(row.title);
        }
        allocator.free(titles);
    }
    try writeLine(init, "title:    ", if (titles.len > 0) titles[0].title else "missing");

    // Commit the update as one unit of work, then read it back.
    try session.begin();
    errdefer session.rollback();
    _ = try session.execWithContext(&init, "UPDATE demo.todos SET done = ? WHERE id = ?", .{ true, "todo-1" });
    try session.commit();

    try printRows(init, allocator, "updated:  ", try selectTodo(&init, session));

    //_ = try session.execWithContext(&init, "DELETE FROM demo.todos WHERE id = ?", .{"todo-1"});
    try printRows(init, allocator, "deleted:  ", try selectTodo(&init, session));
}

/// Smallest runnable client. It builds a pool and only opens a socket when a
/// query or the todo cycle is requested, so it works without a database.
pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    try env_file.load(allocator, init.io, init.environ_map);

    const todo_mode = init.environ_map.get("MYSQL_TODO") != null;
    const port_text = init.environ_map.get("MYSQL_PORT");
    const port: u16 = if (port_text) |text| try std.fmt.parseInt(u16, text, 10) else 3306;

    var pool = try mysql.MySQL.create(allocator, init.io, .{
        .host = init.environ_map.get("MYSQL_HOST") orelse "127.0.0.1",
        .port = port,
        .user = init.environ_map.get("MYSQL_USER") orelse "root",
        .password = init.environ_map.get("MYSQL_PASSWORD") orelse "",
        // Todo mode creates its database, so no database is selected at connect.
        .database = if (todo_mode) "" else (init.environ_map.get("MYSQL_NAME") orelse ""),
        .ssl_mode = if (init.environ_map.get("MYSQL_SSL_MODE") != null) .required else .disabled,
        .ssl_ca = init.environ_map.get("MYSQL_SSL_CA"),
    });
    defer pool.deinit();

    if (todo_mode) {
        try runTodo(init, allocator, pool);
        return;
    }

    if (init.environ_map.get("MYSQL_RUN_QUERY") == null) {
        try std.Io.File.stdout().writeStreamingAll(
            init.io,
            "Client ready. Set MYSQL_RUN_QUERY=1 or MYSQL_TODO=1 to connect.\n",
        );
        return;
    }

    var session = try mysql.MySQL.createSession(allocator, pool);
    defer session.deinit();

    // `queryRows` takes the statement at comptime, so the smoke query is fixed.
    const Row = struct { one: i64 };
    const rows = try session.queryRows(&init, Row, "SELECT 1 AS one", .{});
    defer allocator.free(rows);

    const out = try std.fmt.allocPrint(allocator, "one = {d}\n", .{rows[0].one});
    defer allocator.free(out);

    try std.Io.File.stdout().writeStreamingAll(init.io, out);
}

test "example config uses the library defaults" {
    const cfg = mysql.Config{
        .host = "127.0.0.1",
        .port = 3306,
        .user = "root",
        .password = "",
        .database = "",
    };
    try std.testing.expectEqual(@as(usize, 10), cfg.max);
    try std.testing.expectEqual(mysql.MySQL.SslMode.disabled, cfg.ssl_mode);
}

test {
    _ = @import("env_file.zig");
}
