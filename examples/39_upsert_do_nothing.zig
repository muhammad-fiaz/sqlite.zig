//! UPSERT DO NOTHING keeps existing rows on conflict.
const std = @import("std");
const sqlite = @import("sqlite");

const Item = sqlite.table("upsert_items", struct { id: i64, label: []const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_39.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Item, .{ .overWrite = true, .primaryKey = Item.id });
    try db.truncate(io, Item);
    var original = try db.from(Item).insert(io, .{ .id = 1, .label = "original" });
    original.deinit();
    var result = try db.exec(io, "INSERT INTO upsert_items VALUES (1, 'duplicate'), (2, 'accepted') ON CONFLICT(id) DO NOTHING;");
    defer result.deinit();
    if (result.changes != 1) return error.UpsertDoNothingVerificationFailed;
    std.debug.print("39 UPSERT DO NOTHING: conflict target and accepted row verified\n", .{});
}
