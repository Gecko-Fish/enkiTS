const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const root = b.addModule("enki_ts", .{
        .target = target,
        .optimize = optimize,
        .root_source_file = b.path("src/root.zig"),
    });

    const enkiTS_dep = b.dependency("enkiTS", .{ .target = target, .optimize = optimize });
    const enkiTS = enkiTS_dep.artifact("enki_ts");

    // - Use `#include "TaskScheduler_c.h"`
    const files = b.addWriteFiles();
    const translate_header = files.add("enkitTS-translate-c.h",
        \\#include "TaskScheduler_c.h"
    );
    const enkiTS_translate = b.addTranslateC(.{
        .link_libc = true,
        .target = target,
        .optimize = optimize,
        .root_source_file = translate_header,
    });

    // - Add enkiTS/src to your include path
    enkiTS_translate.addIncludePath(enkiTS.getEmittedIncludeTree());

    // - Compile / Add to project:
    //  - `TaskScheduler.cpp`
    //  - `TaskScheduler_c.cpp`
    enkiTS_translate.step.dependOn(&enkiTS.step);

    const enkiTS_translate_mod = enkiTS_translate.createModule();
    enkiTS_translate_mod.link_libcpp = true;
    enkiTS_translate_mod.linkLibrary(enkiTS);

    root.addImport("clib", enkiTS_translate_mod);

    // ---
    // Test

    const root_tests = b.addTest(.{
        .root_module = root,
    });

    const run_root_tests = b.addRunArtifact(root_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_root_tests.step);
}
