const std = @import("std");

pub const Shared = std.StringHashMap([]const u8);

pub const Node = struct {
    id: []const u8,
    prep: fn (shared: *Shared) anyerror![]const u8,
    exec: fn (prep: []const u8) anyerror![]const u8,
    post: fn (shared: *Shared, prep: []const u8, exec: []const u8) anyerror![]const u8,
};

pub const Checkpoint = struct {
    node: []const u8,
    shared: Shared,
};

pub const FileCheckpointStore = struct {
    path: []const u8,

    pub fn load(self: FileCheckpointStore, allocator: std.mem.Allocator) !?Checkpoint {
        var file = std.fs.cwd().openFile(self.path, .{}) catch |err| {
            if (err == error.FileNotFound) return null;
            return err;
        };
        defer file.close();

        const data = try file.readToEndAlloc(allocator, 1_000_000);
        defer allocator.free(data);

        var lines = std.mem.splitScalar(u8, data, '\n');
        const header = lines.next() orelse return null;
        if (!std.mem.startsWith(u8, header, "node:")) return error.InvalidCheckpoint;

        const node_name = header["node:".len..];
        var shared = Shared.init(allocator);
        while (lines.next()) |line| {
            if (line.len == 0) continue;
            var parts = std.mem.splitScalar(u8, line, '=');
            const key = parts.next() orelse continue;
            const value = parts.next() orelse "";
            try shared.put(try allocator.dupe(u8, key), try allocator.dupe(u8, value));
        }

        return Checkpoint{ .node = try allocator.dupe(u8, node_name), .shared = shared };
    }

    pub fn save(self: FileCheckpointStore, node: []const u8, shared: *Shared) !void {
        var file = try std.fs.cwd().createFile(self.path, .{ .truncate = true });
        defer file.close();
        var writer = file.writer();
        try writer.print("node:{s}\n", .{node});
        var it = shared.iterator();
        while (it.next()) |entry| {
            try writer.print("{s}={s}\n", .{ entry.key_ptr.*, entry.value_ptr.* });
        }
    }

    pub fn clear(self: FileCheckpointStore) !void {
        std.fs.cwd().deleteFile(self.path) catch |err| {
            if (err != error.FileNotFound) return err;
        };
    }
};

pub const Flow = struct {
    start: []const u8,
    nodes: []const Node,
    next: fn (node: []const u8, action: []const u8) []const u8,
    store: ?FileCheckpointStore = null,

    pub fn run(self: Flow, allocator: std.mem.Allocator, shared: *Shared) void {
        var cur = self.start;
        if (self.store) |store| {
            if (store.load(allocator)) |cp| {
                if (cp) |checkpoint| {
                    shared.deinit();
                    shared.* = checkpoint.shared;
                    cur = checkpoint.node;
                }
            } else |_| {}
        }

        while (cur.len != 0) {
            std.log.info("node:start name={s}", .{cur});
            const node = self.findNode(cur);
            const prep_res = node.prep(shared) catch |err| {
                self.handleError(cur, shared, err);
                return;
            };
            const exec_res = node.exec(prep_res) catch |err| {
                self.handleError(cur, shared, err);
                return;
            };
            var action = node.post(shared, prep_res, exec_res) catch |err| {
                self.handleError(cur, shared, err);
                return;
            };
            if (action.len == 0) action = "default";
            const next_node = self.next(cur, action);
            std.log.info("node:end name={s} action={s} next={s}", .{ cur, action, next_node });

            if (next_node.len == 0) {
                if (self.store) |store| {
                    _ = store.clear() catch {};
                }
                return;
            }
            if (self.store) |store| {
                _ = store.save(next_node, shared) catch {};
            }
            cur = next_node;
        }
    }

    fn findNode(self: Flow, name: []const u8) Node {
        for (self.nodes) |node| {
            if (std.mem.eql(u8, node.id, name)) return node;
        }
        unreachable;
    }

    fn handleError(self: Flow, cur: []const u8, shared: *Shared, err: anyerror) void {
        _ = self;
        std.log.err("node:error name={s} err={}", .{ cur, err });
        if (self.store) |store| {
            _ = store.save(cur, shared) catch {};
        }
    }
};
