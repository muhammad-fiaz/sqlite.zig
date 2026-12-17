//! Create views and read them through the typed DSL.
const std = @import("std");
const sqlite = @import("sqlite");

const UserRow = struct { id: i64, name: []const u8, active: i64 };
const User = sqlite.table("view_users", UserRow);
const ActiveUser = sqlite.table("active_users", struct { id: i64, name: []const u8, active: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_22.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, User, .{ .overWrite = true, .primaryKey = User.id });
    try db.truncate(io, User);
    db.dropView(io, "active_users") catch {};
    var first = try db.from(User).insert(io, .{ .id = 1, .name = "Alice", .active = 1 });
    first.deinit();
    var second = try db.from(User).insert(io, .{ .id = 2, .name = "Bob", .active = 0 });
    second.deinit();
    var create = try db.exec(io, "CREATE VIEW active_users AS SELECT id, name, active FROM view_users WHERE active = 1;");
    create.deinit();

    var typed = try db.from(ActiveUser).selectAll().fetch(io);
    defer typed.deinit();
    if (typed.count() != 1 or typed.at(0).id != 1) return error.ViewVerificationFailed;
    var raw = try db.exec(io, "SELECT * FROM active_users;");
    defer raw.deinit();
    if (raw.count() != typed.count()) return error.ViewInteropVerificationFailed;
    var reopened = try sqlite.open(std.heap.page_allocator, io, "example_22.db");
    defer reopened.close(io) catch unreachable;
    var persisted = try reopened.from(ActiveUser).selectAll().fetch(io);
    defer persisted.deinit();
    if (persisted.count() != 1) return error.ViewPersistenceVerificationFailed;
    std.debug.print("22 views: raw and typed view reads verified\n", .{});
}
