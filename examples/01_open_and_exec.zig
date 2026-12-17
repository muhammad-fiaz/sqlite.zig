//! Open a database file, create a table, and insert a row.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_01.db");
    defer db.close(io) catch unreachable;
    var result = try db.exec(io, "CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT);");
    result.deinit();
    result = try db.exec(io, "INSERT INTO users VALUES (1, 'Fiaz');");
    result.deinit();
    std.debug.print("01 open and exec: table created and row inserted\n", .{});
}
