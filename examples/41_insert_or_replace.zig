//! INSERT OR REPLACE overwrites the conflicting row.
const std = @import("std");
const sqlite = @import("sqlite");

const Item = sqlite.table("replace_items", struct { id: i64, label: []const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_41.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Item, .{ .overWrite = true, .primaryKey = Item.id });
    try db.truncate(io, Item);
    var original = try db.from(Item).insert(io, .{ .id = 1, .label = "original" });
    original.deinit();
    var result = try db.exec(io, "INSERT OR REPLACE INTO replace_items VALUES (1, 'replacement');");
    defer result.deinit();
    var rows = try db.from(Item).selectAll().fetch(io);
    defer rows.deinit();
    if (rows.count() != 1 or !std.mem.eql(u8, rows.at(0).label, "replacement")) return error.InsertOrReplaceVerificationFailed;
    std.debug.print("41 INSERT OR REPLACE: conflicting row replaced and verified\n", .{});
}
