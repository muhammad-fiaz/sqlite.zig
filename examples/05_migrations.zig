//! Apply ordered schema migrations to a fresh database.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_05.db");
    defer db.close(io) catch unreachable;
    const migrations = [_]sqlite.migration.Migration{
        .{ .version = 1, .upSql = "CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT);", .downSql = "DROP TABLE users;" },
    };
    var runner = sqlite.migration.Runner.init(std.heap.page_allocator, &migrations);
    _ = try runner.apply(io, db);
    std.debug.print("05 migrations: schema migration applied\n", .{});
}
