//! INSERT INTO ... SELECT copies filtered rows.
const std = @import("std");
const sqlite = @import("sqlite");

const Source = sqlite.table("copy_source", struct { id: i64, label: []const u8 });
const Destination = sqlite.table("copy_destination", struct { id: i64, label: []const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_37.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Source, .{ .overWrite = true });
    try db.createTable(io, Destination, .{ .overWrite = true });
    try db.truncate(io, Source);
    try db.truncate(io, Destination);
    var first = try db.from(Source).insert(io, .{ .id = 1, .label = "skip" });
    first.deinit();
    var second = try db.from(Source).insert(io, .{ .id = 2, .label = "copy" });
    second.deinit();
    var copied = try db.exec(io, "INSERT INTO copy_destination SELECT id, label FROM copy_source WHERE id > 1;");
    copied.deinit();
    var rows = try db.from(Destination).selectAll().fetch(io);
    defer rows.deinit();
    if (rows.count() != 1 or rows.at(0).id != 2) return error.InsertSelectVerificationFailed;
    std.debug.print("37 INSERT SELECT: filtered query results copied and verified\n", .{});
}
