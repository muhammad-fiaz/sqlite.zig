//! Raw WITH materialization plus a typed table read over the same CTE shape.
const std = @import("std");
const sqlite = @import("sqlite");

const UserRow = struct { id: i64, name: []const u8, active: i64 };
const User = sqlite.table("cte_users", UserRow);
const Active = sqlite.table("active_cte", UserRow);

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_24.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, User, .{ .overWrite = true, .primaryKey = User.id });
    try db.truncate(io, User);
    var one = try db.from(User).insert(io, .{ .id = 1, .name = "Alice", .active = 1 });
    one.deinit();
    var two = try db.from(User).insert(io, .{ .id = 2, .name = "Bob", .active = 0 });
    two.deinit();

    var raw = try db.exec(io, "WITH active_cte AS (SELECT id, name, active FROM cte_users WHERE active = 1) SELECT * FROM active_cte;");
    defer raw.deinit();
    try db.createView(io, "active_cte", "SELECT id, name, active FROM cte_users WHERE active = 1");
    defer db.dropView(io, "active_cte") catch {};
    var typed = try db.from(Active).selectAll().fetch(io);
    defer typed.deinit();
    if (raw.count() != 1 or typed.count() != 1 or typed.at(0).id != 1) return error.CteVerificationFailed;
    std.debug.print("24 CTE: raw materialization and typed read verified\n", .{});
}
