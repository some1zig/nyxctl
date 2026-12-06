const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});

    const nyx = b.dependency("nyx", .{
        .target = target,
        .optimize = .ReleaseSmall,
    }).module("nyx");

    const vxrt = b.dependency("vxrt", .{
        .target = target,
        .optimize = .ReleaseSmall,
    }).module("vxrt");

    const obj = b.addObject(.{
        .name = "vxprop",
        .root_module = b.createModule(.{
            .root_source_file = b.path("main.zig"),
            .target = target,
            .optimize = .ReleaseSmall,
            .single_threaded = true,
            .unwind_tables = .none,
            .strip = true,
        }),
    });
    obj.root_module.addImport("nyx", nyx);
    obj.root_module.addImport("vxrt", vxrt);

    const lld = b.addSystemCommand(&.{
        "zig",
        "ld.lld",
        "-s",
        "--gc-sections",
        "-e",
        "_start",
    });
    lld.addFileArg(obj.getEmittedBin());
    lld.addArg("-o");
    const out_bin = lld.addOutputFileArg("vxprop");

    const install = b.addInstallBinFile(out_bin, "vxprop");
    b.getInstallStep().dependOn(&install.step);
}
