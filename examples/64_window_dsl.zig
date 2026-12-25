//! Window functions verified raw, dynamic, and typed.
const std = @import("std");
const sqlite = @import("sqlite");

const Emp = sqlite.table("w_emp", struct { dept: []const u8, emp: []const u8, salary: i64 });

pub fn main() !void {
    var ioInstance: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer ioInstance.deinit();
    const io = ioInstance.io();
    var db = try sqlite.open(std.heap.page_allocator, io, "example_64.db");
    const t_db_w_emp = db.table("w_emp");
    errdefer db.close(io) catch unreachable;
    var setup = try db.exec(io, "DROP TABLE IF EXISTS w_emp; CREATE TABLE w_emp (dept TEXT NOT NULL, emp TEXT NOT NULL, salary INTEGER NOT NULL); INSERT INTO w_emp VALUES ('HR', 'Alice', 1000), ('HR', 'Bob', 1500), ('IT', 'Charlie', 2000), ('IT', 'Dave', 2000), ('IT', 'Eve', 2500);");
    setup.deinit();
    try db.schema(Emp).validate();
    var rawRanks = try db.exec(io, "SELECT emp, ROW_NUMBER() OVER (PARTITION BY dept ORDER BY salary) AS rn, RANK() OVER (PARTITION BY dept ORDER BY salary) AS rk FROM w_emp ORDER BY salary;");
    defer rawRanks.deinit();
    if (rawRanks.count() != 5) return error.VerificationFailed;
    if (rawRanks.at(0)[1].integer != 1) return error.VerificationFailed;
    if (rawRanks.at(1)[1].integer != 2) return error.VerificationFailed;
    var dynRanks = try t_db_w_emp.select(.{ t_db_w_emp.column("emp"), sqlite.rowNumber().partitionBy(t_db_w_emp.column("dept")).orderBy(t_db_w_emp.column("salary").asc()), sqlite.rank().partitionBy(t_db_w_emp.column("dept")).orderBy(t_db_w_emp.column("salary").asc()) }).orderBy(t_db_w_emp.column("salary").asc()).fetch(io);
    defer dynRanks.deinit();
    if (dynRanks.count() != rawRanks.count()) return error.VerificationFailed;
    if (!std.mem.eql(u8, dynRanks.columns[1], "row_number")) return error.VerificationFailed;
    for (rawRanks.rows, 0..) |row, i| {
        if (dynRanks.at(i)[1].integer != row[1].integer) return error.VerificationFailed;
        if (dynRanks.at(i)[2].integer != row[2].integer) return error.VerificationFailed;
    }
    var typedRanks = try db.from(Emp).select(.{ Emp.emp, sqlite.denseRank().partitionBy(Emp.dept).orderBy(Emp.salary.asc()), sqlite.lag(Emp.salary).offset(1).defaultValue(0).orderBy(Emp.salary.asc()) }).orderBy(Emp.salary.asc()).fetch(io);
    defer typedRanks.deinit();
    if (typedRanks.count() != 5) return error.VerificationFailed;
    if (typedRanks.at(0)[1].integer != 1) return error.VerificationFailed;
    if (typedRanks.at(0)[2].integer != 0) return error.VerificationFailed;
    if (typedRanks.at(1)[2].integer != 1000) return error.VerificationFailed;
    var rawFramed = try db.exec(io, "SELECT emp, FIRST_VALUE(emp) OVER (ORDER BY salary ROWS BETWEEN 1 PRECEDING AND CURRENT ROW), NTILE(2) OVER (ORDER BY salary) FROM w_emp ORDER BY salary;");
    defer rawFramed.deinit();
    if (rawFramed.count() != 5) return error.VerificationFailed;
    var rawNamed = try db.exec(io, "SELECT emp, ROW_NUMBER() OVER w, RANK() OVER w FROM w_emp WINDOW w AS (PARTITION BY dept ORDER BY salary) ORDER BY dept, salary;");
    defer rawNamed.deinit();
    if (rawNamed.count() != 5) return error.VerificationFailed;
    if (rawNamed.at(0)[1].integer != 1) return error.VerificationFailed;
    const shared = sqlite.rowNumber().partitionBy(t_db_w_emp.column("dept")).orderBy(t_db_w_emp.column("salary").asc());
    var dynShared = try t_db_w_emp.select(.{ t_db_w_emp.column("emp"), shared, sqlite.rowNumber().partitionBy(t_db_w_emp.column("dept")).orderBy(t_db_w_emp.column("salary").asc()) }).orderBy(t_db_w_emp.column("salary").asc()).fetch(io);
    defer dynShared.deinit();
    if (dynShared.count() != rawNamed.count()) return error.VerificationFailed;
    if (dynShared.at(0)[1].integer != rawNamed.at(0)[1].integer) return error.VerificationFailed;
    var dynFramed = try t_db_w_emp.select(.{ t_db_w_emp.column("emp"), sqlite.firstValue(t_db_w_emp.column("emp")).orderBy(t_db_w_emp.column("salary").asc()).rowsBetween(sqlite.preceding(1), sqlite.currentRow()), sqlite.ntile(2).orderBy(t_db_w_emp.column("salary").asc()) }).orderBy(t_db_w_emp.column("salary").asc()).fetch(io);
    defer dynFramed.deinit();
    if (dynFramed.count() != 5) return error.VerificationFailed;
    if (!std.mem.eql(u8, dynFramed.at(0)[1].text, "Alice")) return error.VerificationFailed;
    if (!std.mem.eql(u8, dynFramed.at(1)[1].text, "Alice")) return error.VerificationFailed;
    if (dynFramed.at(4)[2].integer != 2) return error.VerificationFailed;
    if (db.exec(io, "SELECT RANK() OVER (ORDER BY nope) FROM w_emp;")) |r| {
        var owned = r;
        owned.deinit();
        return error.VerificationFailed;
    } else |_| {}
    if (t_db_w_emp.select(.{sqlite.rank().orderBy(t_db_w_emp.column("nope").asc())}).fetch(io)) |r| {
        var owned = r;
        owned.deinit();
        return error.VerificationFailed;
    } else |_| {}
    var intact = try db.exec(io, "SELECT count(*) FROM w_emp;");
    defer intact.deinit();
    if (intact.at(0)[0].integer != 5) return error.VerificationFailed;
    var inserted = try db.from(Emp).insert(io, .{ .dept = "HR", .emp = "Zed", .salary = 900 });
    inserted.deinit();
    var afterInsert = try db.exec(io, "SELECT emp, ROW_NUMBER() OVER (PARTITION BY dept ORDER BY salary) FROM w_emp ORDER BY salary;");
    defer afterInsert.deinit();
    if (afterInsert.count() != 6) return error.VerificationFailed;
    var dynAfter = try t_db_w_emp.select(.{ t_db_w_emp.column("emp"), sqlite.rowNumber().partitionBy(t_db_w_emp.column("dept")).orderBy(t_db_w_emp.column("salary").asc()) }).orderBy(t_db_w_emp.column("salary").asc()).fetch(io);
    defer dynAfter.deinit();
    if (dynAfter.count() != 6) return error.VerificationFailed;
    if (!std.mem.eql(u8, dynAfter.at(0)[0].text, "Zed")) return error.VerificationFailed;
    if (dynAfter.at(0)[1].integer != 1) return error.VerificationFailed;
    db.close(io) catch unreachable;
    var reopened = try sqlite.open(std.heap.page_allocator, io, "example_64.db");
    const t_reopened_w_emp = reopened.table("w_emp");
    defer reopened.close(io) catch unreachable;
    var persisted = try t_reopened_w_emp.select(.{ t_reopened_w_emp.column("emp"), sqlite.rowNumber().partitionBy(t_reopened_w_emp.column("dept")).orderBy(t_reopened_w_emp.column("salary").asc()) }).orderBy(t_reopened_w_emp.column("salary").asc()).fetch(io);
    defer persisted.deinit();
    if (persisted.count() != 6) return error.VerificationFailed;
    if (!std.mem.eql(u8, persisted.at(0)[0].text, "Zed")) return error.VerificationFailed;
    std.debug.print("64 window dsl: raw dynamic typed verified with persistence\n", .{});
}
