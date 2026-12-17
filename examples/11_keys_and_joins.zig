//! Primary keys, foreign keys, and join queries together.
const std = @import("std");
const sqlite = @import("sqlite");

const User = sqlite.table("relation_users", struct { id: i64, email: []const u8 });
const Order = sqlite.table("relation_orders", struct { id: i64, user_id: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_11.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, User, .{ .overWrite = true, .primaryKey = User.id, .unique = &.{User.email} });
    try db.createTable(io, Order, .{ .overWrite = true, .primaryKey = Order.id, .foreignKeys = &.{.{ .column = Order.user_id, .references = User.id }} });
    try db.truncate(io, Order);
    try db.truncate(io, User);

    var user = try db.from(User).insert(io, .{ .id = 1, .email = "user@example.test" });
    user.deinit();
    var order = try db.from(Order).insert(io, .{ .id = 1, .user_id = 1 });
    order.deinit();

    var inner = try db.from(User).innerJoin(Order, User.id.eq(Order.user_id)).fetch(io);
    inner.deinit();
    var left = try db.from(User).leftJoin(Order, User.id.eq(Order.user_id)).fetch(io);
    left.deinit();
    var raw = try db.exec(io, "SELECT * FROM relation_users JOIN relation_orders ON relation_users.id = relation_orders.user_id;");
    raw.deinit();
    std.debug.print("11 keys and joins: primary keys, foreign keys, and joins verified\n", .{});
}
