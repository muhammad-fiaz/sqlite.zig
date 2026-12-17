//! Scalar SQL functions through raw SQL and typed DSL.
const std = @import("std");
const sqlite = @import("sqlite");

const MetricRow = struct { id: i64, label: []const u8, value: i64 };
const Metric = sqlite.table("scalar_metrics", MetricRow);

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_20.db");
    defer db.close(io) catch unreachable;
    try db.createTable(io, Metric, .{ .overWrite = true, .primaryKey = Metric.id });
    try db.truncate(io, Metric);
    var inserted = try db.from(Metric).insert(io, .{ .id = 1, .label = "Alpha", .value = 12 });
    inserted.deinit();

    var raw = try db.exec(io, "SELECT lower(label), upper(label), length(label), abs(value), typeof(value) FROM scalar_metrics;");
    defer raw.deinit();
    if (raw.count() != 1) return error.RawScalarVerificationFailed;

    var lower = try db.from(Metric).select(.{Metric.label.lower()}).fetch(io);
    defer lower.deinit();
    var absolute = try db.from(Metric).select(.{Metric.value.abs()}).fetch(io);
    defer absolute.deinit();
    if (lower.count() != 1 or absolute.at(0)[0].integer != 12) return error.TypedScalarVerificationFailed;
    std.debug.print("20 scalar functions: raw and typed projections verified\n", .{});
}
