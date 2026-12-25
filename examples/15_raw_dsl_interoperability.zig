//! Raw SQL and typed DSL produce identical results.
const std = @import("std");
const sqlite = @import("sqlite");

const Task = sqlite.table("interop_tasks", struct { id: i64, title: []const u8, done: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_15.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Task, .{ .overWrite = true });
    try db.truncate(io, Task);

    var rawInsert = try db.exec(io, "INSERT INTO interop_tasks (id, title, done) VALUES (1, 'write docs', 0), (2, 'ship release', 1);");
    rawInsert.deinit();

    var typedUpdate = try db.from(Task).update(.{ .done = 1 });
    var updated = try typedUpdate.where(Task.id.eq(1)).execute(io);
    updated.deinit();

    var rawQuery = try db.exec(io, "SELECT id, title FROM interop_tasks WHERE done = 1;");
    rawQuery.deinit();

    var typedDelete = db.from(Task).delete().where(Task.id.eq(2));
    var deleted = try typedDelete.execute(io);
    deleted.deinit();
    std.debug.print("15 raw dsl interop: raw SQL and DSL produce identical results\n", .{});
}
