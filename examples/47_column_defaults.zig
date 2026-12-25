//! DEFAULT values and DEFAULT VALUES insertion behavior.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_47.db");
    defer db.close(io) catch unreachable;
    var result = try db.exec(io, "DROP TABLE IF EXISTS default_demo; CREATE TABLE default_demo (id INTEGER, label TEXT DEFAULT 'untitled', enabled INTEGER DEFAULT 1); INSERT INTO default_demo (id) VALUES (1); INSERT INTO default_demo DEFAULT VALUES;");
    result.deinit();
    var rows = try db.exec(io, "SELECT label, enabled FROM default_demo ORDER BY id;");
    defer rows.deinit();
    if (rows.count() != 2 or !std.mem.eql(u8, rows.at(0)[0].text, "untitled") or rows.at(1)[1].integer != 1) return error.DefaultVerificationFailed;
    std.debug.print("47 column defaults: omitted columns and DEFAULT VALUES verified\n", .{});
}
