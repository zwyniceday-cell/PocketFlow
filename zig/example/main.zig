const std = @import("std");
const pf = @import("../src/pocketflow.zig");

const MissingOutput = error{MissingOutput};

fn prepStart(shared: *pf.Shared) ![]const u8 {
    return shared.get("input") orelse "";
}

fn execStart(prep: []const u8) ![]const u8 {
    return prep;
}

fn postStart(shared: *pf.Shared, _: []const u8, exec: []const u8) ![]const u8 {
    try shared.put("output", exec);
    return "default";
}

fn prepFinish(shared: *pf.Shared) ![]const u8 {
    if (shared.get("output")) |value| return value;
    return MissingOutput.MissingOutput;
}

fn execFinish(_: []const u8) ![]const u8 {
    return "";
}

fn postFinish(_: *pf.Shared, _: []const u8, _: []const u8) ![]const u8 {
    return "";
}

fn next(node: []const u8, action: []const u8) []const u8 {
    if (std.mem.eql(u8, node, "start") and std.mem.eql(u8, action, "default")) {
        return "finish";
    }
    return "";
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var shared = pf.Shared.init(allocator);
    defer shared.deinit();
    try shared.put("input", "hello");

    const nodes = [_]pf.Node{
        .{ .id = "start", .prep = prepStart, .exec = execStart, .post = postStart },
        .{ .id = "finish", .prep = prepFinish, .exec = execFinish, .post = postFinish },
    };

    const flow = pf.Flow{
        .start = "start",
        .nodes = &nodes,
        .next = next,
        .store = pf.FileCheckpointStore{ .path = "checkpoint.txt" },
    };

    flow.run(allocator, &shared);
}
