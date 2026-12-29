const std = @import("std");
pub const c = @import("clib");

pub const Completable = c.struct_enkiCompletable;
pub const CompletionAction = c.struct_enkiCompletionAction;

pub const CustomAllocator = c.struct_enkiCustomAllocator;
pub const AllocFunc = c.enkiAllocFunc;
pub const DefaultAllocFunc = c.enkiDefaultAllocFunc;
pub const FreeFunc = c.enkiFreeFunc;
pub const DefaultFreeFunc = c.enkiDefaultFreeFunc;

pub const Dependency = c.struct_enkiDependency;
pub const ParamsCompletionAction = c.struct_enkiParamsCompletionAction;
pub const ParamsPinnedTask = c.struct_enkiParamsPinnedTask;
pub const ParamsTaskSet = c.struct_enkiParamsTaskSet;
pub const PinnedTask = c.struct_enkiPinnedTask;
pub const ProfilerCallbacks = c.struct_enkiProfilerCallbacks;

pub const TaskScheduler = c.struct_enkiTaskScheduler;
pub const NewTaskScheduler = c.enkiNewTaskScheduler;

pub const TaskSchedulerConfig = c.struct_enkiTaskSchedulerConfig;
pub const TaskSet = c.struct_enkiTaskSet;

// references all the declarations inside, so that the semantic analyzer sees them.
test "ref all decls" {
    std.testing.refAllDecls(Completable);
    std.testing.refAllDecls(CompletionAction);
    std.testing.refAllDecls(CustomAllocator);
    std.testing.refAllDecls(Dependency);
    std.testing.refAllDecls(ParamsCompletionAction);
    std.testing.refAllDecls(ParamsPinnedTask);
    std.testing.refAllDecls(ParamsTaskSet);
    std.testing.refAllDecls(ProfilerCallbacks);
    std.testing.refAllDecls(TaskScheduler);
    std.testing.refAllDecls(TaskSchedulerConfig);
    std.testing.refAllDecls(TaskSet);

    const scheduler = NewTaskScheduler();
    _ = scheduler;
}
