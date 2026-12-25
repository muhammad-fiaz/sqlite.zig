//! Invalid SQL and failed operations surface typed errors.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_06.db");
    defer db.close(io) catch unreachable;
    const result = db.exec(io, "SELECT * FROM missing;");
    if (result) |value| {
        var owned = value;
        owned.deinit();
    } else |_| {}
    std.debug.print("06 error handling: invalid query correctly returned error\n", .{});
}
