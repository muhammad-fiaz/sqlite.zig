//! Typed DSL intro: where, orderBy, and limit on a typed table.
const std = @import("std");
const sqlite = @import("sqlite");

const User = sqlite.table("users", struct { id: i64, name: []const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_04.db");
    defer db.close(io) catch unreachable;
    var setup = try db.exec(io, "CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT); DELETE FROM users;");
    setup.deinit();
    var insert = try db.exec(io, "INSERT INTO users VALUES (1, 'Fiaz'), (2, 'Ada');");
    insert.deinit();
    var rows = try db.from(User).where(User.id.gt(0)).orderBy(User.id.asc()).limit(10).fetch(io);
    defer rows.deinit();
    if (rows.count() != 2) return error.VerificationFailed;
    std.debug.print("04 dsl query builder: {d} row(s) fetched\n", .{rows.count()});
}
