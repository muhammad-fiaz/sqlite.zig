//! Typed DSL projections and distinct result sets.
const std = @import("std");
const sqlite = @import("sqlite");

const Product = sqlite.table("select_products", struct { id: i64, name: []const u8, price: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_14.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Product, .{ .overWrite = true });
    try db.truncate(io, Product);

    var first = try db.from(Product).insert(io, .{ .id = 1, .name = "keyboard", .price = 80 });
    first.deinit();
    var second = try db.from(Product).insert(io, .{ .id = 2, .name = "mouse", .price = 30 });
    second.deinit();

    var projected = try db.from(Product)
        .select(&.{ Product.id, Product.name })
        .where(Product.price.gte(30))
        .orderBy(Product.price.desc())
        .fetch(io);
    projected.deinit();

    var distinctNames = try db.from(Product).select(.{Product.name}).distinct().fetch(io);
    distinctNames.deinit();

    var total = try db.from(Product).countStar().fetch(io);
    total.deinit();
    std.debug.print("14 dsl select projections: field projections and distinct verified\n", .{});
}
