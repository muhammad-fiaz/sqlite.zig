//! Transactions: commit applies and rollback discards changes.
const std = @import("std");
const sqlite = @import("sqlite");

const Ledger = sqlite.table("ledger", struct { id: i64, amount: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_03.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Ledger, .{ .overWrite = true });
    try db.truncate(io, Ledger);
    try db.begin();
    var rolledBackInsert = try db.from(Ledger).insert(io, .{ .id = 1, .amount = 100 });
    rolledBackInsert.deinit();
    try db.rollback();
    try db.begin();
    var committedInsert = try db.from(Ledger).insert(io, .{ .id = 1, .amount = 100 });
    committedInsert.deinit();
    try db.commit(io);
    var result = try db.from(Ledger).select(.{ Ledger.id, Ledger.amount }).fetch(io);
    defer result.deinit();
    if (result.count() != 1 or result.at(0)[0].integer != 1 or result.at(0)[1].integer != 100) return error.TransactionExampleFailed;
    std.debug.print("03 transactions: rollback and commit verified\n", .{});
}
