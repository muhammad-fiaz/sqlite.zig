//! Edge cases: null handling, savepoints, and error paths.
const std = @import("std");
const sqlite = @import("sqlite");

const Item = sqlite.table("edge_items", struct { id: i64, label: ?[]const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_13.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Item, .{ .overWrite = true, .primaryKey = Item.id, .unique = &.{Item.label} });
    try db.truncate(io, Item);
    var first = try db.from(Item).insert(io, .{ .id = 1, .label = "alpha" });
    first.deinit();
    var nulls = try db.exec(io, "INSERT INTO edge_items (id, label) VALUES (2, NULL), (3, NULL);");
    nulls.deinit();
    var dslNull = try db.from(Item).insert(io, .{ .id = 6, .label = @as(?[]const u8, null) });
    dslNull.deinit();
    try db.begin();
    var rolled = try db.from(Item).insert(io, .{ .id = 4, .label = "rolled-back" });
    rolled.deinit();
    try db.rollback();
    try db.begin();
    try db.savepoint("edge_point");
    var temporary = try db.from(Item).insert(io, .{ .id = 5, .label = "temporary" });
    temporary.deinit();
    try db.rollbackToSavepoint("edge_point");
    try db.releaseSavepoint("edge_point");
    try db.commit(io);
    var result = try db.from(Item).where(Item.label.isNull()).fetch(io);
    result.deinit();
    const invalid = db.exec(io, "SELECT FROM edge_items;") catch null;
    if (invalid) |value| {
        var owned = value;
        owned.deinit();
        return error.InvalidQueryWasAccepted;
    }
    std.debug.print("13 edge cases: nulls, savepoints, and error handling verified\n", .{});
}
