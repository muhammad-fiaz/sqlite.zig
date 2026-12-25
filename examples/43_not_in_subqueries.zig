//! NOT IN anti-subquery filtering in raw and typed form.
const std = @import("std");
const sqlite = @import("sqlite");

const User = sqlite.table("not_in_users", struct { id: i64 });
const Blocked = sqlite.table("not_in_blocked", struct { user_id: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_43.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, User, .{ .overWrite = true });
    try db.createTable(io, Blocked, .{ .overWrite = true });
    try db.truncate(io, User);
    try db.truncate(io, Blocked);
    var a = try db.from(User).insert(io, .{ .id = 1 });
    a.deinit();
    var b = try db.from(User).insert(io, .{ .id = 2 });
    b.deinit();
    var blocked = try db.from(Blocked).insert(io, .{ .user_id = 2 });
    blocked.deinit();
    var rows = try db.from(User).whereNotInQuery(User.id, Blocked, Blocked.user_id).fetch(io);
    defer rows.deinit();
    if (rows.count() != 1 or rows.at(0).id != 1) return error.NotInVerificationFailed;
    std.debug.print("43 NOT IN: raw-compatible anti-subquery DSL verified\n", .{});
}
