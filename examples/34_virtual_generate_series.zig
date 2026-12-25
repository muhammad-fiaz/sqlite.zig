//! Virtual generate_series table read natively and via DSL.
const std = @import("std");
const sqlite = @import("sqlite");

const Series = sqlite.table("numbers_series", struct { value: i64 });

fn verify(db: *sqlite.Connection, io: std.Io) !void {
    var rows = try db.from(Series).selectAll().fetch(io);
    defer rows.deinit();
    if (rows.count() != 5 or rows.at(0).value != 1 or rows.at(4).value != 5) return error.VirtualTableVerificationFailed;
}

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_34.db");
    var created = try db.exec(io, "CREATE VIRTUAL TABLE IF NOT EXISTS numbers_series USING generate_series(1, 5, 1);");
    created.deinit();
    try verify(db, io);
    db.close(io) catch unreachable;

    var reopened = try sqlite.open(std.heap.page_allocator, io, "example_34.db");
    defer reopened.close(io) catch unreachable;
    try verify(reopened, io);
    std.debug.print("34 virtual tables: generate_series native DSL reads and reopen verified\n", .{});
}
