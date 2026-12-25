//! EXISTS and NOT EXISTS subquery predicates.
const std = @import("std");
const sqlite = @import("sqlite");

const Users = sqlite.table("exists_users", struct { id: i64 });
const Marker = sqlite.table("exists_marker", struct { id: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_44.db");
    defer db.close(io) catch unreachable;
    db.dropTable(io, Users) catch {};
    db.dropTable(io, Marker) catch {};
    var result = try db.exec(io, "CREATE TABLE exists_users (id INTEGER); CREATE TABLE exists_marker (id INTEGER);");
    result.deinit();
    result = try db.exec(io, "INSERT INTO exists_users VALUES (1), (2); INSERT INTO exists_marker VALUES (1);");
    result.deinit();
    var present = try db.exec(io, "SELECT id FROM exists_users WHERE EXISTS (SELECT id FROM exists_marker) ORDER BY id;");
    defer present.deinit();
    if (present.count() != 2) return error.ExistsVerificationFailed;
    var correlated = try db.exec(io, "SELECT id FROM exists_users WHERE EXISTS (SELECT id FROM exists_marker WHERE exists_marker.id = exists_users.id) ORDER BY id;");
    defer correlated.deinit();
    if (correlated.count() != 1 or correlated.at(0)[0].integer != 1) return error.CorrelatedExistsVerificationFailed;
    var typed = try db.from(Users).whereExists(Marker, Marker.id.eq(Users.id)).fetch(io);
    defer typed.deinit();
    if (typed.count() != 1 or typed.at(0).id != 1) return error.TypedExistsVerificationFailed;
    result = try db.exec(io, "DELETE FROM exists_marker;");
    result.deinit();
    var absent = try db.exec(io, "SELECT id FROM exists_users WHERE NOT EXISTS (SELECT id FROM exists_marker) ORDER BY id;");
    defer absent.deinit();
    if (absent.count() != 2) return error.NotExistsVerificationFailed;
    std.debug.print("44 EXISTS: raw EXISTS and NOT EXISTS verified\n", .{});
}
