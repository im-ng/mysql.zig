const std = @import("std");

// The runnable entry point delegates to the example so `zig build run` from the
// repository root behaves the same as running the example package. The build
// script sets the working directory to the example so configs/.env resolves.
pub fn main(init: std.process.Init) !void {
    return @import("../examples/mysql-basic/src/main.zig").main(init);
}
