//! EXPLAIN QUERY PLAN reports indexed equality access.
const std = @import("std");
const sqlite = @import("sqlite");

const Item = sqlite.table("planner_items", struct { id: i64, code: []const u8, value: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_33.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Item, .{ .overWrite = true, .primaryKey = Item.id });
    db.dropIndex(io, "planner_items_code_idx") catch {};
    try db.createIndex(io, Item, "planner_items_code_idx", &.{Item.code}, false);
    try db.truncate(io, Item);
    var inserted = try db.from(Item).insert(io, .{ .id = 1, .code = "A", .value = 10 });
    inserted.deinit();
    inserted = try db.from(Item).insert(io, .{ .id = 2, .code = "B", .value = 20 });
    inserted.deinit();

    var plan = try db.exec(io, "EXPLAIN QUERY PLAN SELECT id FROM planner_items WHERE code = 'B';");
    defer plan.deinit();
    if (plan.count() != 1 or std.mem.indexOf(u8, plan.at(0)[0].text, "USING INDEX planner_items_code_idx") == null) return error.IndexPlanVerificationFailed;
    var rows = try db.from(Item).select(&.{ Item.id, Item.value }).where(Item.code.eq("B")).fetch(io);
    defer rows.deinit();
    if (rows.count() != 1 or rows.at(0)[0].integer != 2) return error.IndexLookupVerificationFailed;
    std.debug.print("33 planner: EXPLAIN QUERY PLAN and indexed equality verified\n", .{});
}
