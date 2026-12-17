//! Multiple dependent non-recursive CTEs in one query.
const std = @import("std");
const sqlite = @import("sqlite");

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_29.db");
    defer db.close(io) catch unreachable;
    var setup = try db.exec(io, "CREATE TABLE IF NOT EXISTS cte_source (id INTEGER, label TEXT);");
    setup.deinit();
    var cleared = try db.exec(io, "DELETE FROM cte_source;");
    cleared.deinit();
    var inserted = try db.exec(io, "INSERT INTO cte_source VALUES (1, 'alpha'), (2, 'beta'), (3, 'gamma');");
    inserted.deinit();

    var result = try db.exec(io, "WITH first_set AS (SELECT id, label FROM cte_source WHERE id >= 2), second_set AS (SELECT id, label FROM first_set) SELECT id, label FROM second_set ORDER BY id;");
    defer result.deinit();
    if (result.count() != 2 or result.at(0)[0].integer != 2 or !std.mem.eql(u8, result.at(0)[1].text, "beta") or result.at(1)[0].integer != 3) return error.MultipleCteVerificationFailed;
    std.debug.print("29 CTEs: multiple dependent non-recursive CTEs verified\n", .{});
}
