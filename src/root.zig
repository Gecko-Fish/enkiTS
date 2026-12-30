const std = @import("std");
pub const c = @import("clib");

fn isConst(T: type) bool {
    return switch (@typeInfo(T)) {
        .pointer => |info| info.attrs.@"const",
        .optional => |info| isConst(info.child),
        else => @compileError("Tried to check non-pointer for const"),
    };
}

/// An unexpected null value surfaced where null from C may be sanding in for an error.
const NullError = error.ClibNull;
/// Cast pointer and error on null
fn cen(comptime T: type, ptr: anytype) !(if (isConst(@TypeOf(ptr))) *const T else *T) {
    return @ptrCast(ptr orelse return NullError);
}
/// Cast to slice and error on null
fn csen(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) !(if (isConst(@TypeOf(ptr))) []const std.meta.Elem(@TypeOf(ptr)) else []std.meta.Elem(@TypeOf(ptr))) {
    return std.mem.span(ptr orelse return NullError, end);
}

/// Cast pointer optional
fn co(comptime T: type, ptr: anytype) if (isConst(@TypeOf(ptr))) ?*const T else ?*T {
    return if (ptr) |ptr_| @ptrCast(ptr_) else null;
}
/// Cast to slice optional
fn cso(ptr: anytype) if (isConst(@TypeOf(ptr))) ?[]const std.meta.Elem(@TypeOf(ptr)) else ?[]std.meta.Elem(@TypeOf(ptr)) {
    return if (ptr) |ptr_| std.mem.span(ptr_) else null;
}

pub const Completable = c.struct_enkiCompletable;
pub const CompletionAction = opaque {
    const completionFn = c.enkiCompletionFunction;

    pub const Params = c.struct_enkiParamsCompletionAction;
    pub fn completableFrom(self: *CompletionAction) *Completable {
        return co(Completable, c.struct_enkiCompletionAction.enkiGetCompletableFromCompletionAction(@ptrCast(self))).?;
    }
    pub fn getParams(self: *CompletionAction) Params {
        return c.struct_enkiCompletionAction.enkiGetParamsCompletionAction(@ptrCast(self));
    }
    pub fn setParams(self: *CompletionAction, params: Params) void {
        c.struct_enkiCompletionAction.enkiSetParamsCompletionAction(@ptrCast(self), params);
    }
};

pub const CustomAllocator = struct {
    pub const AllocFunc = c.enkiAllocFunc;
    pub const DefaultAllocFunc = c.enkiDefaultAllocFunc;
    pub const FreeFunc = c.enkiFreeFunc;
    pub const DefaultFreeFunc = c.enkiDefaultFreeFunc;

    alloc: AllocFunc = DefaultAllocFunc,
    free: FreeFunc = DefaultFreeFunc,
    userData: ?*anyopaque = null,

    pub fn newTaskScheduler(self: CustomAllocator) *TaskScheduler {
        return co(TaskScheduler, c.struct_enkiCustomAllocator.enkiNewTaskSchedulerWithCustomAllocator(self.toC())).?;
    }

    fn toC(self: CustomAllocator) c.struct_enkiCustomAllocator {
        return .{
            .alloc = self.alloc,
            .free = self.free,
            .userData = self.userData,
        };
    }
};

pub const Dependency = opaque {
    /// TODO optional/non optional signature guessed
    pub fn set(self: *Dependency, dependency_task: *Completable, on_completion_task: ?*Completable) void {
        c.struct_enkiDependency.enkiSetDependency(@ptrCast(self), @ptrCast(dependency_task), co(c.enkiCompletable, on_completion_task));
    }
};

pub const PinnedTask = opaque {
    pub const executeFn = c.enkiPinnedTaskExecute;

    pub const Params = c.struct_enkiParamsPinnedTask;
    pub fn completableFrom(self: *PinnedTask) *Completable {
        return co(Completable, c.struct_enkiPinnedTask.enkiGetCompletableFromPinnedTask(@ptrCast(self))).?;
    }
    pub fn getParams(self: *PinnedTask) Params {
        return c.struct_enkiPinnedTask.enkiGetParamsPinnedTask(@ptrCast(self));
    }
    pub fn setArgs(self: *PinnedTask, args: ?*anyopaque) void {
        c.struct_enkiPinnedTask.enkiSetArgsPinnedTask(@ptrCast(self), args);
    }
    pub fn setParams(self: *PinnedTask, params: Params) void {
        c.struct_enkiPinnedTask.enkiSetParamsPinnedTask(@ptrCast(self), params);
    }
    pub fn setPriority(self: *PinnedTask, priority: i32) void {
        c.struct_enkiPinnedTask.enkiSetPriorityPinnedTask(@ptrCast(self), @intCast(priority));
    }
};

pub const TaskSet = opaque {
    pub const executeRangeFn = c.enkiTaskExecuteRange;

    pub const Params = c.struct_enkiParamsTaskSet;
    pub fn completableFrom(self: *TaskSet) *Completable {
        return co(Completable, c.struct_enkiTaskSet.enkiGetCompletableFromTaskSet(@ptrCast(self))).?;
    }
    pub fn getParams(self: *TaskSet) Params {
        return c.struct_enkiTaskSet.enkiGetParamsTaskSet(@ptrCast(self));
    }
    pub fn setArgs(self: *TaskSet, args: ?*anyopaque) void {
        c.struct_enkiTaskSet.enkiSetArgsTaskSet(@ptrCast(self), args);
    }
    pub fn setParams(self: *TaskSet, params: Params) void {
        c.struct_enkiTaskSet.enkiSetParamsTaskSet(@ptrCast(self), params);
    }
    pub fn setPriority(self: *TaskSet, priority: i32) void {
        c.struct_enkiTaskSet.enkiSetPriorityTaskSet(@ptrCast(self), @intCast(priority));
    }
    pub fn setMinRange(self: *TaskSet, min_range: u32) void {
        c.struct_enkiTaskSet.enkiSetMinRangeTaskSet(@ptrCast(self), min_range);
    }
    pub fn setSetSize(self: *TaskSet, set_size: u32) void {
        c.struct_enkiTaskSet.enkiSetSetSizeTaskSet(@ptrCast(self), set_size);
    }
};

pub const ProfilerCallbacks = c.struct_enkiProfilerCallbacks;

pub const TaskScheduler = opaque {
    pub const Config = c.struct_enkiTaskSchedulerConfig;

    pub fn new() *TaskScheduler {
        return @ptrCast(c.enkiNewTaskScheduler().?);
    }
    pub fn newAlloc(allocator: CustomAllocator) *TaskScheduler {
        return allocator.newTaskScheduler();
    }

    pub fn getConfig(self: *TaskScheduler) Config {
        return c.enkiGetTaskSchedulerConfig(@ptrCast(self));
    }
    pub fn isRunning(self: *TaskScheduler) bool {
        return c.enkiGetIsRunning(@ptrCast(self)) == 1;
    }
    pub fn isShutdownRequested(self: *TaskScheduler) bool {
        return c.enkiGetIsShutdownRequested(@ptrCast(self)) == 1;
    }
    pub fn isWaitforAllCalled(self: *TaskScheduler) bool {
        return c.enkiGetIsWaitforAllCalled(@ptrCast(self)) == 1;
    }
    pub fn init(self: *TaskScheduler) void {
        c.enkiInitTaskScheduler(@ptrCast(self));
    }
    pub fn initNumThreads(self: *TaskScheduler, num_threads: u32) void {
        c.enkiInitTaskSchedulerNumThreads(@ptrCast(self), num_threads);
    }
    pub fn initWithConfig(self: *TaskScheduler, config: Config) void {
        c.enkiInitTaskSchedulerWithConfig(@ptrCast(self), config);
    }
    pub fn waitforAllAndShutdown(self: *TaskScheduler) void {
        c.enkiWaitforAllAndShutdown(@ptrCast(self));
    }
    pub fn delete(self: *TaskScheduler) void {
        c.enkiDeleteTaskScheduler(@ptrCast(self));
    }
    pub fn waitForAll(self: *TaskScheduler) void {
        c.enkiWaitForAll(@ptrCast(self));
    }

    // Thread
    pub fn getNumTaskThreads(self: *TaskScheduler) u32 {
        return c.enkiGetNumTaskThreads(@ptrCast(self));
    }
    pub fn getThreadNum(self: *TaskScheduler) u32 {
        return c.enkiGetThreadNum(@ptrCast(self));
    }
    /// TODO this int is probably code for something consider if error or thread num
    pub fn registerExternalTaskThread(self: *TaskScheduler) i32 {
        return @intCast(c.enkiRegisterExternalTaskThread(@ptrCast(self)));
    }
    /// Register the external thread by its number
    pub fn registerExternalTaskThreadNum(self: *TaskScheduler, thread_num: u32) i32 {
        return @intCast(c.enkiRegisterExternalTaskThreadNum(@ptrCast(self), thread_num));
    }
    pub fn deRegisterExternalTaskThread(self: *TaskScheduler) void {
        c.enkiDeRegisterExternalTaskThread(@ptrCast(self));
    }
    pub fn getNumRegisteredExternalTaskThreads(self: *TaskScheduler) u32 {
        return c.enkiGetNumRegisteredExternalTaskThreads(@ptrCast(self));
    }

    // Task Set
    pub fn createTaskSet(self: *TaskScheduler, func: TaskSet.executeRangeFn) *TaskSet {
        return co(TaskSet, c.enkiCreateTaskSet(@ptrCast(self), func)).?;
    }
    pub fn deleteTaskSet(self: *TaskScheduler, taskSet: *TaskSet) void {
        c.enkiDeleteTaskSet(@ptrCast(self), @ptrCast(taskSet));
    }
    pub fn addTaskSet(self: *TaskScheduler, taskSet: *TaskSet) void {
        c.enkiAddTaskSet(@ptrCast(self), @ptrCast(taskSet));
    }
    pub fn addTaskSetArgs(self: *TaskScheduler, taskSet: *TaskSet, args: ?*anyopaque, set_size: u32) void {
        c.enkiAddTaskSetArgs(@ptrCast(self), @ptrCast(taskSet), args, set_size);
    }
    pub fn setMinRange(self: *TaskScheduler, taskSet: *TaskSet, args: ?*anyopaque, set_size: u32, min_range: u32) void {
        c.enkiAddTaskSetMinRange(@ptrCast(self), @ptrCast(taskSet), args, set_size, min_range);
    }
    pub fn isTaskSetComplete(self: *TaskScheduler, taskSet: *TaskSet) bool {
        return c.enkiIsTaskSetComplete(@ptrCast(self), @ptrCast(taskSet)) == 1;
    }
    pub fn waitForTaskSet(self: *TaskScheduler, taskSet: *TaskSet) void {
        c.enkiWaitForTaskSet(@ptrCast(self), @ptrCast(taskSet));
    }
    pub fn waitForTaskSetPriority(self: *TaskScheduler, taskSet: *TaskSet, max_priority: i32) void {
        c.enkiWaitForTaskSetPriority(@ptrCast(self), @ptrCast(taskSet), @intCast(max_priority));
    }

    // Pinned Task
    pub fn createPinnedTask(self: *TaskScheduler, taskSet: *TaskSet, thread_num: u32) *PinnedTask {
        return co(PinnedTask, c.enkiCreatePinnedTask(@ptrCast(self), @ptrCast(taskSet), thread_num)).?;
    }
    pub fn deletePinnedTask(self: *TaskScheduler, pinnedTask: *PinnedTask) void {
        c.enkiDeletePinnedTask(@ptrCast(self), @ptrCast(pinnedTask));
    }
    pub fn addPinnedTask(self: *TaskScheduler, pinnedTask: *PinnedTask) void {
        c.enkiAddPinnedTask(@ptrCast(self), @ptrCast(pinnedTask));
    }
    // TODO this is just adding and also with settings {
    pub fn addPinnedTaskArgs(self: *TaskScheduler, pinnedTask: *PinnedTask, args: ?*anyopaque) void {
        c.enkiAddPinnedTaskArgs(@ptrCast(self), @ptrCast(pinnedTask), args);
    }
    //}
    pub fn runPinnedTasks(self: *TaskScheduler) void {
        c.enkiRunPinnedTasks(@ptrCast(self));
    }
    pub fn isPinnedTaskComplete(self: *TaskScheduler, pinnedTask: *PinnedTask) bool {
        return c.enkiIsPinnedTaskComplete(@ptrCast(self), @ptrCast(pinnedTask)) == 1;
    }
    pub fn waitForPinnedTask(self: *TaskScheduler, pinnedTask: *PinnedTask) void {
        c.enkiWaitForPinnedTask(@ptrCast(self), @ptrCast(pinnedTask));
    }
    pub fn waitForPinnedTaskPriority(self: *TaskScheduler, pinnedTask: *PinnedTask, max_priority: i32) void {
        c.enkiWaitForPinnedTaskPriority(@ptrCast(self), @ptrCast(pinnedTask), @intCast(max_priority));
    }
    pub fn waitForNewPinnedTasks(self: *TaskScheduler) void {
        c.enkiWaitForNewPinnedTasks(@ptrCast(self));
    }

    // Completable
    pub fn createCompletable(self: *TaskScheduler) *Completable {
        return co(Completable, c.enkiCreateCompletable(@ptrCast(self))).?;
    }
    pub fn deleteCompletable(self: *TaskScheduler, completable: *Completable) void {
        c.enkiDeleteCompletable(@ptrCast(self), @ptrCast(completable));
    }
    pub fn waitForCompletable(self: *TaskScheduler, completable: *Completable) void {
        c.enkiWaitForCompletable(@ptrCast(self), completable);
    }
    pub fn waitForCompletablePriority(self: *TaskScheduler, completable: *Completable, max_priority: i32) void {
        c.enkiWaitForCompletablePriority(@ptrCast(self), completable, @intCast(max_priority));
    }

    // Dependency
    pub fn createDependency(self: *TaskScheduler) *Dependency {
        return co(Dependency, c.enkiCreateDependency(@ptrCast(self))).?;
    }
    pub fn deleteDependency(self: *TaskScheduler, dependency: *Dependency) void {
        c.enkiDeleteDependency(@ptrCast(self), @ptrCast(dependency));
    }

    // CompletionAction
    pub fn createCompletionAction(self: *TaskScheduler, pre_complete_fn: CompletionAction.completionFn, pos_complete_fn: CompletionAction.completionFn) *CompletionAction {
        return co(CompletionAction, c.enkiCreateCompletionAction(@ptrCast(self), pre_complete_fn, pos_complete_fn)).?;
    }
    pub fn deleteCompletionAction(self: *TaskScheduler, dependency: *CompletionAction) void {
        c.enkiDeleteCompletionAction(@ptrCast(self), @ptrCast(dependency));
    }
};

// references all the declarations inside, so that the semantic analyzer sees them.
test "ref all decls" {
    std.testing.refAllDecls(Completable);
    std.testing.refAllDecls(CompletionAction);
    std.testing.refAllDecls(CustomAllocator);
    std.testing.refAllDecls(Dependency);
    std.testing.refAllDecls(TaskScheduler);
    std.testing.refAllDecls(TaskSet);
    std.testing.refAllDecls(PinnedTask);
}
