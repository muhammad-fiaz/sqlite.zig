//! ON UPDATE CASCADE, SET NULL, and RESTRICT actions.
const std = @import("std");
const sqlite = @import("sqlite");

const ParentRow = struct { id: i64, name: []const u8 };
const CascadeChildRow = struct { id: i64, parent_id: i64 };
const NullableChildRow = struct { id: i64, parent_id: ?i64 };
const RestrictedChildRow = struct { id: i64, parent_id: i64 };
const Parent = sqlite.table("update_parents", ParentRow);
const CascadeChild = sqlite.table("update_cascade_children", CascadeChildRow);
const NullableChild = sqlite.table("update_nullable_children", NullableChildRow);
const RestrictedChild = sqlite.table("update_restricted_children", RestrictedChildRow);

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_28.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Parent, .{ .overWrite = true, .primaryKey = Parent.id });
    try db.createTable(io, CascadeChild, .{ .overWrite = true, .primaryKey = CascadeChild.id, .foreignKeys = &.{.{ .column = CascadeChild.parent_id, .references = Parent.id, .onUpdate = .cascade }} });
    try db.createTable(io, NullableChild, .{ .overWrite = true, .primaryKey = NullableChild.id, .foreignKeys = &.{.{ .column = NullableChild.parent_id, .references = Parent.id, .onUpdate = .setNull }} });
    try db.createTable(io, RestrictedChild, .{ .overWrite = true, .primaryKey = RestrictedChild.id, .foreignKeys = &.{.{ .column = RestrictedChild.parent_id, .references = Parent.id, .onUpdate = .restrict }} });
    try db.truncate(io, RestrictedChild);
    try db.truncate(io, NullableChild);
    try db.truncate(io, CascadeChild);
    try db.truncate(io, Parent);

    var parent = try db.from(Parent).insert(io, .{ .id = 1, .name = "parent" });
    parent.deinit();
    var cascade = try db.from(CascadeChild).insert(io, .{ .id = 1, .parent_id = 1 });
    cascade.deinit();
    var nullable = try db.from(NullableChild).insert(io, .{ .id = 1, .parent_id = 1 });
    nullable.deinit();
    var update = try db.from(Parent).update(.{ .id = 2 });
    var result = try update.where(Parent.id.eq(1)).execute(io);
    result.deinit();

    var child = try db.from(CascadeChild).selectAll().fetch(io);
    defer child.deinit();
    if (child.at(0).parent_id != 2) return error.CascadeUpdateVerificationFailed;
    var cleared = try db.from(NullableChild).selectAll().fetch(io);
    defer cleared.deinit();
    if (cleared.at(0).parent_id != null) return error.SetNullUpdateVerificationFailed;

    var restrictedParent = try db.from(Parent).insert(io, .{ .id = 3, .name = "restricted" });
    restrictedParent.deinit();
    var restrictedChild = try db.from(RestrictedChild).insert(io, .{ .id = 1, .parent_id = 3 });
    restrictedChild.deinit();
    var blocked = try db.from(Parent).update(.{ .id = 4 });
    try std.testing.expectError(error.ConstraintViolation, blocked.where(Parent.id.eq(3)).execute(io));
    std.debug.print("28 foreign keys: ON UPDATE CASCADE, SET NULL, and RESTRICT verified\n", .{});
}
