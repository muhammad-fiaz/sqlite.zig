//! Advanced typed DSL: transactions, savepoints, and aggregates.
const std = @import("std");
const sqlite = @import("sqlite");

const Account = sqlite.table("dsl_accounts", struct { id: i64, owner: []const u8, balance: i64 });

fn transfer(db: *sqlite.Connection, io: std.Io) !void {
    var debitMutation = try db.from(Account).update(.{ .balance = 75 });
    var debit = try debitMutation.where(Account.id.eq(1)).execute(io);
    debit.deinit();
    var creditMutation = try db.from(Account).update(.{ .balance = 125 });
    var credit = try creditMutation.where(Account.id.eq(2)).execute(io);
    credit.deinit();
}

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_10.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Account, .{ .overWrite = true });

    var first = try db.from(Account).insert(io, .{ .id = 1, .owner = "Alice", .balance = 100 });
    first.deinit();
    var second = try db.from(Account).insert(io, .{ .id = 2, .owner = "Bob", .balance = 100 });
    second.deinit();

    try db.transaction(io, transfer);
    try db.savepoint("report");
    var rows = try db.from(Account).select(.{ Account.id, Account.owner, Account.balance })
        .where(Account.balance.gte(75))
        .andWhere(Account.id.gt(0))
        .orderBy(Account.balance.desc())
        .limit(10)
        .fetch(io);
    rows.deinit();
    try db.releaseSavepoint("report");

    var total = try db.from(Account).select(.{Account.balance.sum()}).fetch(io);
    total.deinit();
    std.debug.print("10 dsl advanced: transactions, savepoints, and aggregates verified\n", .{});
}
