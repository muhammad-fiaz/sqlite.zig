//! ALTER TABLE add, rename, and drop column operations.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_46.db");
    defer db.close(io) catch unreachable;
    var result = try db.exec(io, "DROP TABLE IF EXISTS altered_demo; DROP TABLE IF EXISTS alter_demo; CREATE TABLE alter_demo (id INTEGER, label TEXT); INSERT INTO alter_demo VALUES (1, 'before'); ALTER TABLE alter_demo ADD COLUMN enabled INTEGER; ALTER TABLE alter_demo RENAME COLUMN label TO name; ALTER TABLE alter_demo DROP COLUMN enabled; ALTER TABLE alter_demo RENAME TO altered_demo;");
    result.deinit();
    var rows = try db.exec(io, "SELECT id, name FROM altered_demo;");
    defer rows.deinit();
    if (rows.count() != 1 or !std.mem.eql(u8, rows.at(0)[1].text, "before")) return error.AlterVerificationFailed;
    std.debug.print("46 ALTER TABLE: add, rename, drop, and table rename verified\n", .{});
}
