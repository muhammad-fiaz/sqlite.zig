//! Create indexes and verify indexed query results.
const std = @import("std");
const sqlite = @import("sqlite");

const CustomerRow = struct { id: i64, email: []const u8, name: []const u8 };
const Customer = sqlite.table("indexed_customers", CustomerRow);

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_21.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Customer, .{ .overWrite = true, .primaryKey = Customer.id });
    try db.truncate(io, Customer);
    db.dropIndex(io, "indexed_customers_email") catch {};
    db.dropIndex(io, "indexed_customers_name") catch {};
    var first = try db.from(Customer).insert(io, .{ .id = 1, .email = "one@example.test", .name = "One" });
    first.deinit();

    try db.createIndex(io, Customer, "indexed_customers_email", &.{Customer.email}, true);
    try std.testing.expectError(error.ConstraintViolation, db.from(Customer).insert(io, .{ .id = 2, .email = "one@example.test", .name = "Duplicate" }));

    var rawIndex = try db.exec(io, "CREATE INDEX indexed_customers_name ON indexed_customers (name);");
    rawIndex.deinit();
    var rows = try db.from(Customer).select(&.{ Customer.id, Customer.email }).fetch(io);
    defer rows.deinit();
    if (rows.count() != 1) return error.IndexedQueryVerificationFailed;
    std.debug.print("21 indexes: typed unique and raw non-unique indexes verified\n", .{});
}
