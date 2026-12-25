//! Prepared statement with a bound parameter insert.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_02.db");
    defer db.close(io) catch unreachable;
    var setup = try db.exec(io, "CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT);");
    setup.deinit();
    var statement = try db.prepare("INSERT INTO users VALUES (?, ?);");
    defer statement.finalize();
    try statement.bind(1, 1);
    try statement.bind(2, "Fiaz");
    try statement.step(io);
    std.debug.print("02 prepared statement: parameterized insert completed\n", .{});
}
