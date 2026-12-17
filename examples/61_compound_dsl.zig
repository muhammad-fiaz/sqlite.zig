//! Compound SELECT (UNION/UNION ALL) through the DSL.
//!
//! Sections run as small functions so no single frame grows large
//! (one giant main frame overflows the stack in Debug).
const std = @import("std");
const sqlite = @import("sqlite");

const Left = sqlite.table("cp_left", struct { id: ?i64, label: ?[]const u8 });
const Right = sqlite.table("cp_right", struct { id: ?i64, label: ?[]const u8 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_61.db");
    var dbClosed = false;
    errdefer if (!dbClosed) db.close(io) catch unreachable;
    try setupPart(db, io);
    try setOpsPart(db, io);
    try pagingPart(db, io);
    try typedPart(db, io);
    db.close(io) catch unreachable;
    dbClosed = true;
    try reopenPart(io);
    std.debug.print("61 compound dsl: raw dynamic typed verified with persistence\n", .{});
}

fn setupPart(db: *sqlite.Connection, io: std.Io) !void {
    var setup = try db.exec(io, "DROP TABLE IF EXISTS cp_left; DROP TABLE IF EXISTS cp_right; CREATE TABLE cp_left (id INTEGER, label TEXT); CREATE TABLE cp_right (id INTEGER, label TEXT); INSERT INTO cp_left VALUES (1, 'alpha'), (2, 'beta'), (2, 'beta'), (NULL, 'null'), (4, 'delta'); INSERT INTO cp_right VALUES (2, 'beta'), (3, 'gamma'), (NULL, 'null'), (5, 'eps');");
    setup.deinit();
    try db.schema(Left).validate();
    try db.schema(Right).validate();
}

fn setOpsPart(db: *sqlite.Connection, io: std.Io) !void {
    const t_db_cp_left = db.table("cp_left");
    const t_db_cp_right = db.table("cp_right");
    var rawUnion = try db.exec(io, "SELECT id FROM cp_left UNION SELECT id FROM cp_right ORDER BY id;");
    defer rawUnion.deinit();
    if (rawUnion.count() != 6) return error.VerificationFailed;
    if (rawUnion.at(0)[0] != .null) return error.VerificationFailed;
    if (rawUnion.at(5)[0].integer != 5) return error.VerificationFailed;
    var dynUnion = try t_db_cp_left.select(.{t_db_cp_left.column("id")}).unionDistinct(t_db_cp_right.select(.{t_db_cp_right.column("id")})).orderBy(t_db_cp_left.column("id").asc()).fetch(io);
    defer dynUnion.deinit();
    if (dynUnion.count() != rawUnion.count()) return error.VerificationFailed;
    for (rawUnion.rows, 0..) |row, i| {
        if (row[0] == .null) {
            if (dynUnion.at(i)[0] != .null) return error.VerificationFailed;
        } else if (dynUnion.at(i)[0].integer != row[0].integer) return error.VerificationFailed;
    }
    var rawAll = try db.exec(io, "SELECT id FROM cp_left UNION ALL SELECT id FROM cp_right;");
    defer rawAll.deinit();
    if (rawAll.count() != 9) return error.VerificationFailed;
    var dynAll = try t_db_cp_left.select(.{t_db_cp_left.column("id")}).unionAll(t_db_cp_right.select(.{t_db_cp_right.column("id")})).fetch(io);
    defer dynAll.deinit();
    if (dynAll.count() != 9) return error.VerificationFailed;
    var rawIntersect = try db.exec(io, "SELECT id FROM cp_left INTERSECT SELECT id FROM cp_right;");
    defer rawIntersect.deinit();
    if (rawIntersect.count() != 2) return error.VerificationFailed;
    var dynIntersect = try t_db_cp_left.select(.{t_db_cp_left.column("id")}).intersect(t_db_cp_right.select(.{t_db_cp_right.column("id")})).fetch(io);
    defer dynIntersect.deinit();
    if (dynIntersect.count() != 2) return error.VerificationFailed;
    if (dynIntersect.at(0)[0].integer != 2) return error.VerificationFailed;
    if (dynIntersect.at(1)[0] != .null) return error.VerificationFailed;
    var rawExcept = try db.exec(io, "SELECT id FROM cp_left EXCEPT SELECT id FROM cp_right;");
    defer rawExcept.deinit();
    if (rawExcept.count() != 2) return error.VerificationFailed;
    var dynExcept = try t_db_cp_left.select(.{t_db_cp_left.column("id")}).except(t_db_cp_right.select(.{t_db_cp_right.column("id")})).fetch(io);
    defer dynExcept.deinit();
    if (dynExcept.count() != 2) return error.VerificationFailed;
    if (dynExcept.at(0)[0].integer != 1) return error.VerificationFailed;
    if (dynExcept.at(1)[0].integer != 4) return error.VerificationFailed;
}

fn pagingPart(db: *sqlite.Connection, io: std.Io) !void {
    const t_db_cp_left = db.table("cp_left");
    const t_db_cp_right = db.table("cp_right");
    var crossType = try db.exec(io, "SELECT 1 UNION SELECT 1.0;");
    defer crossType.deinit();
    if (crossType.count() != 1) return error.VerificationFailed;
    var rawPaged = try db.exec(io, "SELECT id FROM cp_left UNION SELECT id FROM cp_right ORDER BY id LIMIT 2 OFFSET 1;");
    defer rawPaged.deinit();
    if (rawPaged.count() != 2) return error.VerificationFailed;
    if (rawPaged.at(0)[0].integer != 1) return error.VerificationFailed;
    var dynPaged = try t_db_cp_left.select(.{t_db_cp_left.column("id")}).unionDistinct(t_db_cp_right.select(.{t_db_cp_right.column("id")})).orderBy(t_db_cp_left.column("id").asc()).limit(2).offset(1).fetch(io);
    defer dynPaged.deinit();
    if (dynPaged.count() != 2) return error.VerificationFailed;
    if (dynPaged.at(0)[0].integer != 1) return error.VerificationFailed;
    var rawChain = try db.exec(io, "SELECT id FROM cp_left EXCEPT SELECT id FROM cp_right UNION SELECT id FROM cp_right ORDER BY id;");
    defer rawChain.deinit();
    if (rawChain.count() != 6) return error.VerificationFailed;
    var dynChain = try t_db_cp_left.select(.{t_db_cp_left.column("id")}).except(t_db_cp_right.select(.{t_db_cp_right.column("id")})).unionDistinct(t_db_cp_right.select(.{t_db_cp_right.column("id")})).orderBy(t_db_cp_left.column("id").asc()).fetch(io);
    defer dynChain.deinit();
    if (dynChain.count() != 6) return error.VerificationFailed;
}

fn typedPart(db: *sqlite.Connection, io: std.Io) !void {
    const t_db_cp_left = db.table("cp_left");
    const t_db_cp_right = db.table("cp_right");
    var typedUnion = try db.from(Left).unionDistinct(db.from(Right)).fetch(io);
    defer typedUnion.deinit();
    if (typedUnion.count() != 6) return error.VerificationFailed;
    if (typedUnion.at(0).id.? != 1) return error.VerificationFailed;
    var typedIds = try db.from(Left).select(.{Left.id}).unionDistinct(db.from(Right).select(.{Right.id})).orderBy(Left.id.asc()).fetch(io);
    defer typedIds.deinit();
    if (typedIds.count() != 6) return error.VerificationFailed;
    if (typedIds.at(0)[0] != .null) return error.VerificationFailed;
    var one = try db.from(Left).where(Left.id.eq(1)).unionDistinct(db.from(Right).where(Right.id.gt(100))).fetchOne(io);
    if (one.id.? != 1) return error.VerificationFailed;
    db.from(Left).freeRow(&one);
    var inserted = try db.from(Left).insert(io, .{ .id = 6, .label = "zeta" });
    inserted.deinit();
    var afterInsert = try db.exec(io, "SELECT id FROM cp_left UNION SELECT id FROM cp_right ORDER BY id;");
    defer afterInsert.deinit();
    if (afterInsert.count() != 7) return error.VerificationFailed;
    var dynAfter = try t_db_cp_left.select(.{t_db_cp_left.column("id")}).unionDistinct(t_db_cp_right.select(.{t_db_cp_right.column("id")})).orderBy(t_db_cp_left.column("id").asc()).fetch(io);
    defer dynAfter.deinit();
    if (dynAfter.count() != 7) return error.VerificationFailed;
    if (db.exec(io, "SELECT id FROM cp_left UNION SELECT id, label FROM cp_right;")) |r| {
        var owned = r;
        owned.deinit();
        return error.VerificationFailed;
    } else |_| {}
    var intactLeft = try db.exec(io, "SELECT count(*) FROM cp_left;");
    defer intactLeft.deinit();
    if (intactLeft.at(0)[0].integer != 6) return error.VerificationFailed;
    var intactRight = try db.exec(io, "SELECT count(*) FROM cp_right;");
    defer intactRight.deinit();
    if (intactRight.at(0)[0].integer != 4) return error.VerificationFailed;
}

fn reopenPart(io: std.Io) !void {
    var reopened = try sqlite.open(std.heap.page_allocator, io, "example_61.db");
    defer reopened.close(io) catch unreachable;
    const t_reopened_cp_left = reopened.table("cp_left");
    const t_reopened_cp_right = reopened.table("cp_right");
    var persisted = try reopened.exec(io, "SELECT id FROM cp_left UNION SELECT id FROM cp_right ORDER BY id;");
    defer persisted.deinit();
    if (persisted.count() != 7) return error.VerificationFailed;
    var persistedDyn = try t_reopened_cp_left.select(.{t_reopened_cp_left.column("id")}).unionDistinct(t_reopened_cp_right.select(.{t_reopened_cp_right.column("id")})).orderBy(t_reopened_cp_left.column("id").asc()).fetch(io);
    defer persistedDyn.deinit();
    if (persistedDyn.count() != 7) return error.VerificationFailed;
}
