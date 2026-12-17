//! STRICT table typing across raw, dynamic, and typed layers.
const std = @import("std");
const sqlite = @import("sqlite");

const Strict = sqlite.table("strict_widgets", struct { id: i64, label: []const u8, score: f64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_66.db");
    const t_db_strict_widgets = db.table("strict_widgets");
    errdefer db.close(io) catch unreachable;
    try db.createTable(io, Strict, .{ .overWrite = true, .primaryKey = Strict.id, .strict = true });
    try db.schema(Strict).validate();
    var inserted = try db.from(Strict).insert(io, .{ .id = 1, .label = "gear", .score = 9.5 });
    inserted.deinit();
    var dynInserted = try t_db_strict_widgets.insert(io, .{ .id = 2, .label = "bolt", .score = 7.25 });
    dynInserted.deinit();
    var rawInserted = try db.exec(io, "INSERT INTO strict_widgets VALUES (3, 'nut', 1.0);");
    rawInserted.deinit();
    var raw = try db.exec(io, "SELECT id, label, score FROM strict_widgets ORDER BY id;");
    defer raw.deinit();
    if (raw.count() != 3) return error.VerificationFailed;
    var dyn = try t_db_strict_widgets.selectAll().orderBy(t_db_strict_widgets.column("id").asc()).fetch(io);
    defer dyn.deinit();
    if (dyn.count() != 3) return error.VerificationFailed;
    var typed = try db.from(Strict).select(Strict.all()).orderBy(Strict.id.asc()).fetch(io);
    defer typed.deinit();
    if (typed.count() != 3) return error.VerificationFailed;
    if (!std.mem.eql(u8, typed.at(0).label, "gear")) return error.VerificationFailed;
    // STRICT rejects wrong-type writes in every interface.
    if (db.exec(io, "INSERT INTO strict_widgets VALUES ('nope', 'x', 1.0);")) |r| {
        var owned = r;
        owned.deinit();
        return error.VerificationFailed;
    } else |_| {}
    // Affinity renders numbers to TEXT (like the reference), so 999 would
    // land as '999'; genuinely wrong types still fail in every interface.
    var coerced = try t_db_strict_widgets.insert(io, .{ .id = 4, .label = 999, .score = 1.0 });
    coerced.deinit();
    var rendered = try db.exec(io, "SELECT label FROM strict_widgets WHERE id = 4;");
    defer rendered.deinit();
    if (rendered.count() != 1) return error.VerificationFailed;
    if (!std.mem.eql(u8, rendered.at(0)[0].text, "999")) return error.VerificationFailed;
    if (t_db_strict_widgets.insert(io, .{ .id = "NaN", .label = "bad", .score = 1.0 })) |r| {
        var owned = r;
        owned.deinit();
        return error.VerificationFailed;
    } else |_| {}
    var intact = try db.exec(io, "SELECT count(*) FROM strict_widgets;");
    defer intact.deinit();
    if (intact.at(0)[0].integer != 4) return error.VerificationFailed;
    db.close(io) catch unreachable;
    var reopened = try sqlite.open(std.heap.page_allocator, io, "example_66.db");
    defer reopened.close(io) catch unreachable;
    try reopened.schema(Strict).validate();
    var persisted = try reopened.exec(io, "SELECT count(*) FROM strict_widgets;");
    defer persisted.deinit();
    if (persisted.at(0)[0].integer != 4) return error.VerificationFailed;
    std.debug.print("66 strict tables: raw dynamic typed verified with persistence\n", .{});
}
