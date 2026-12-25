//! Multi-column UNIQUE index enforced via typed DSL.
const std = @import("std");
const sqlite = @import("sqlite");

const MembershipRow = struct { id: i64, user_id: i64, group_id: i64 };
const Membership = sqlite.table("composite_memberships", MembershipRow);

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_27.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Membership, .{ .overWrite = true, .primaryKey = Membership.id });
    try db.truncate(io, Membership);
    db.dropIndex(io, "membership_user_group") catch {};
    try db.createIndex(io, Membership, "membership_user_group", &.{ Membership.user_id, Membership.group_id }, true);

    var first = try db.from(Membership).insert(io, .{ .id = 1, .user_id = 10, .group_id = 20 });
    first.deinit();
    try std.testing.expectError(error.ConstraintViolation, db.from(Membership).insert(io, .{ .id = 2, .user_id = 10, .group_id = 20 }));
    var differentGroup = try db.from(Membership).insert(io, .{ .id = 3, .user_id = 10, .group_id = 21 });
    differentGroup.deinit();
    std.debug.print("27 composite keys: typed multi-column UNIQUE index verified\n", .{});
}
