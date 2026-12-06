//! vxprop: libc-free getprop alternative, custom _start

const std = @import("std");
const linux = std.os.linux;
const vxrt = @import("vxrt.zig");
const astprop = @import("astprop/main.zig");

pub const panic = std.debug.noPanic;

export fn memcpy(dst: ?[*]u8, src: ?[*]const u8, n: usize) callconv(.c) ?[*]u8 {
    if (dst != null and src != null) {
        var i: usize = 0;
        while (i < n) : (i += 1) {
            dst.?[i] = src.?[i];
        }
    }
    return dst;
}

export fn strlen(s: [*:0]const u8) callconv(.c) usize {
    var i: usize = 0;
    while (s[i] != 0) : (i += 1) {}
    return i;
}

var out: vxrt.OutBuf = .{};

fn writeProp(name: []const u8, value: []const u8) void {
    vxrt.writeStrBuf(&out, "[");
    vxrt.writeStrBuf(&out, name);
    vxrt.writeStrBuf(&out, "]: [");
    vxrt.writeStrBuf(&out, value);
    vxrt.writeStrBuf(&out, "]\n");
}

fn writeValue(value: []const u8) void {
    vxrt.writeStrBuf(&out, value);
    vxrt.writeStrBuf(&out, "\n");
}

fn cstrToSlice(s: [*:0]const u8) []const u8 {
    return s[0..strlen(s)];
}

export fn _start() callconv(.naked) noreturn {
    asm volatile (
        \\mov x0, sp
        \\b vxprop_entry
        ::: .{ .memory = true });
}

export fn vxprop_entry(sp: [*]const usize) noreturn {
    const argc = sp[0];
    const argv: [*][*:0]const u8 = @ptrFromInt(@intFromPtr(sp) + @sizeOf(usize));

    if (argc <= 1) {
        astprop.listAll(writeProp) catch {
            vxrt.writeStrErr("listAll failed\n");
            _ = linux.exit_group(1);
            unreachable;
        };
        vxrt.flush(&out);
        _ = linux.exit_group(0);
        unreachable;
    }

    const key = cstrToSlice(argv[1]);
    const default_value = if (argc > 2) cstrToSlice(argv[2]) else "";

    var prop_out: [92]u8 = undefined;
    const val = astprop.readProp(key, &prop_out) catch |err| {
        if (err == error.PropertyNotFound or err == error.PropertyNotInTrie) {
            if (default_value.len > 0) {
                writeValue(default_value);
                vxrt.flush(&out);
            }
            _ = linux.exit_group(0);
            unreachable;
        }
        vxrt.writeStrErr("readProp failed\n");
        _ = linux.exit_group(1);
        unreachable;
    };

    writeValue(val);
    vxrt.flush(&out);
    _ = linux.exit_group(0);
    unreachable;
}
