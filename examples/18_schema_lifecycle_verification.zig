//! Schema lifecycle: create, alter, rename, truncate, and drop.
const std = @import("std");
const sqlite = @import("sqlite");

const Account = sqlite.table("lifecycle_accounts", struct { id: i64, name: []const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_18.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Account, .{ .overWrite = true });
    if (!db.tableExists(Account)) return error.TableWasNotCreated;
    try db.addColumn(io, Account, "active", i64);
    try db.renameColumn(io, Account, "active", "enabled");
    try db.dropColumn(io, Account, "enabled");
    try db.truncate(io, Account);
    try db.renameTable(io, Account, "lifecycle_accounts_archive");
    try db.dropTable(io, sqlite.table("lifecycle_accounts_archive", struct { id: i64, name: []const u8 }));
    std.debug.print("18 schema lifecycle: create, alter, rename, truncate, and drop verified\n", .{});
}
