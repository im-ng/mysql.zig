const std = @import("std");
const mysql = @import("mysql.zig");

// The library root. Consumers import this file as @import("mysql").
pub const MySQL = mysql.MySQL;
pub const Config = mysql.Config;
pub const Connection = mysql.Connection;
pub const SslMode = mysql.MySQL.SslMode;

test "module root re-exports the driver API" {
    try std.testing.expect(@hasDecl(mysql, "MySQL"));
    try std.testing.expect(@hasDecl(mysql, "Config"));
    try std.testing.expect(@hasDecl(mysql, "Connection"));
    try std.testing.expectEqual(@as(usize, 5), @typeInfo(SslMode).@"enum".field_names.len);
}

// Importing the modules with `_ =` makes Zig compile their inline tests. A
// `pub const` re-export alone does not guarantee test discovery.
test {
    _ = @import("mysql.zig");
    _ = @import("rsa.zig");
}
