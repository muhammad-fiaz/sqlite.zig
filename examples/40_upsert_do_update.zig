//! UPSERT DO UPDATE replaces conflicting row values.
const std = @import("std");
const sqlite = @import("sqlite");

const Item = sqlite.table("upsert_update_items", struct { id: i64, label: []const u8, amount: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_40.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Item, .{ .overWrite = true, .primaryKey = Item.id });
    try db.truncate(io, Item);
    var original = try db.from(Item).insert(io, .{ .id = 1, .label = "original", .amount = 10 });
    original.deinit();
    var result = try db.exec(io, "INSERT INTO upsert_update_items VALUES (1, 'updated', 99) ON CONFLICT(id) DO UPDATE SET label = excluded.label, amount = excluded.amount + 1;");
    defer result.deinit();
    var rows = try db.from(Item).selectAll().fetch(io);
    defer rows.deinit();
    if (rows.count() != 1 or !std.mem.eql(u8, rows.at(0).label, "updated") or rows.at(0).amount != 100) return error.UpsertUpdateVerificationFailed;
    std.debug.print("40 UPSERT DO UPDATE: conflicting row updated and verified\n", .{});
}
