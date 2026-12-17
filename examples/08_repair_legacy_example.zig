//! Create and repair a legacy database file layout.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var file = try std.Io.Dir.cwd().createFile(io, "example_08.db", .{ .read = true, .truncate = true });
    file.close(io);
    var db = try sqlite.open(std.heap.page_allocator, io, "example_08.db");
    defer db.close(io) catch unreachable;
    var setup = try db.exec(io, "CREATE TABLE users (id INTEGER, name TEXT);");
    setup.deinit();
    var insert = try db.exec(io, "INSERT INTO users VALUES (1, 'Fiaz');");
    insert.deinit();
    std.debug.print("08 repair legacy: legacy database created and populated\n", .{});
}
