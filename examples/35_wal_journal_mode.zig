//! WAL mode write, reopen, readback, and checkpoint.
const std = @import("std");
const sqlite = @import("sqlite");

const WalEvent = sqlite.table("wal_events", struct { id: i64, message: []const u8 });

fn checkRows(db: *sqlite.Connection, io: std.Io) !void {
    var rows = try db.from(WalEvent).selectAll().fetch(io);
    defer rows.deinit();
    if (rows.count() != 1) return error.WalReadbackFailed;
    if (rows.at(0).id != 1) return error.WalReadbackFailed;
    if (!std.mem.eql(u8, rows.at(0).message, "written through wal")) return error.WalReadbackFailed;
}

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_35.db");
    var mode = try db.exec(io, "PRAGMA journal_mode=WAL;");
    defer mode.deinit();
    if (mode.count() != 1 or !std.mem.eql(u8, mode.at(0)[0].text, "wal")) return error.WalModeNotEnabled;

    var created = try db.exec(io, "CREATE TABLE IF NOT EXISTS wal_events (id INTEGER PRIMARY KEY, message TEXT NOT NULL);");
    created.deinit();
    var cleared = try db.exec(io, "DELETE FROM wal_events;");
    cleared.deinit();
    var inserted = try db.exec(io, "INSERT INTO wal_events (id, message) VALUES (1, 'written through wal');");
    inserted.deinit();
    db.close(io) catch unreachable;

    var reopened = try sqlite.open(std.heap.page_allocator, io, "example_35.db");
    try checkRows(reopened, io);
    var checkpoint = try reopened.exec(io, "PRAGMA journal_mode=DELETE;");
    checkpoint.deinit();
    reopened.close(io) catch unreachable;

    var verified = try sqlite.open(std.heap.page_allocator, io, "example_35.db");
    defer verified.close(io) catch unreachable;
    try checkRows(verified, io);
    std.debug.print("35 WAL journal mode: native WAL write, reopen, readback, and checkpoint verified\n", .{});
}
