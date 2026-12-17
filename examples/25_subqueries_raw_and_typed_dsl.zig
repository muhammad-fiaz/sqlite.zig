//! Subqueries: raw IN SELECT and typed whereInQuery.
const std = @import("std");
const sqlite = @import("sqlite");

const UserRow = struct { id: i64, name: []const u8 };
const OrderRow = struct { id: i64, user_id: i64 };
const User = sqlite.table("subquery_users", UserRow);
const Order = sqlite.table("subquery_orders", OrderRow);

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_25.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, User, .{ .overWrite = true, .primaryKey = User.id });
    try db.createTable(io, Order, .{ .overWrite = true, .primaryKey = Order.id });
    try db.truncate(io, User);
    try db.truncate(io, Order);
    var alice = try db.from(User).insert(io, .{ .id = 1, .name = "Alice" });
    alice.deinit();
    var bob = try db.from(User).insert(io, .{ .id = 2, .name = "Bob" });
    bob.deinit();
    var order = try db.from(Order).insert(io, .{ .id = 10, .user_id = 1 });
    order.deinit();

    var raw = try db.exec(io, "SELECT id, name FROM subquery_users WHERE id IN (SELECT user_id FROM subquery_orders);");
    defer raw.deinit();
    var typed = try db.from(User).whereInQuery(User.id, Order, Order.user_id).select(&.{ User.id, User.name }).fetch(io);
    defer typed.deinit();
    if (raw.count() != 1 or typed.count() != 1 or typed.at(0)[0].integer != 1) return error.SubqueryVerificationFailed;
    std.debug.print("25 subqueries: raw IN SELECT and typed whereInQuery verified\n", .{});
}
