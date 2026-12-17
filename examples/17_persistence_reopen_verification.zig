//! Rows survive close and reopen of the database file.
const std = @import("std");
const sqlite = @import("sqlite");

const Note = sqlite.table("persisted_notes", struct { id: i64, body: []const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    const path = "example_17.db";
    var db = try sqlite.open(std.heap.page_allocator, io, path);
    try db.createTable(io, Note, .{ .overWrite = true });
    try db.truncate(io, Note);
    var inserted = try db.from(Note).insert(io, .{ .id = 1, .body = "stored on disk" });
    inserted.deinit();
    db.close(io) catch unreachable;

    db = try sqlite.open(std.heap.page_allocator, io, path);
    defer db.close(io) catch unreachable;
    var rows = try db.from(Note).select(.{ Note.id, Note.body }).fetch(io);
    defer rows.deinit();
    if (rows.count() != 1 or rows.at(0)[0].integer != 1 or !std.mem.eql(u8, rows.at(0)[1].text, "stored on disk")) return error.PersistenceVerificationFailed;
    std.debug.print("17 persistence: persisted_notes contains {d} verified row\n", .{rows.count()});
}
