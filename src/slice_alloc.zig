const std = @import("std");
const Allocator = std.mem.Allocator;
const Alignment = std.mem.Alignment;

const mem = @import("./mem.zig");

pub const SliceAlloc = struct {
    const Self = @This();
    
    free_sizes: []u32,
    free_ptrs: []usize,
    num_free: u16,
    slice: []u8,

    pub fn init(slice: []const u8, num_slots: u16) error{OutOfMemory}!Self {
        if (slice.len == 0 or num_slots == 0) {
            return .{
                .free_sizes = &.{},
                .free_ptrs = &.{},
                .num_free = 0,
            };
        }

        const slice_addr = @intFromEnum(slice.ptr);

        const free_sizes_addr = mem.align_forward(slice_addr, Alignment.fromByteUnits(@alignOf(u32)));
        const free_sizes_num_bytes = num_slots * @sizeOf(u32);

        const free_ptrs_addr = mem.align_forward(free_sizes_addr + free_sizes_num_bytes, Alignment.fromByteUnits(@alignOf(usize)));
        const free_ptrs_num_bytes = num_slots * @sizeOf(usize);

        if (free_ptrs_addr + free_ptrs_num_bytes > slice_addr + slice.len) {
            return error.OutOfMemory;
        }

        const free_sizes = @as([*]u32, @ptrFromInt(free_sizes_addr))[0..num_slots];
        free_sizes[0] = slice_addr + slice.len - free_ptrs_addr - free_ptrs_num_bytes;

        const free_ptrs = @as([*]usize, @ptrFromInt(free_ptrs_addr))[0..num_slots];
        free_ptrs[0] = free_ptrs_addr + free_ptrs_num_bytes;

        return .{
            .free_sizes = free_sizes,
            .free_ptrs = free_ptrs,
            .num_free = 1,
        };
    }

    pub fn allocator(self: *Self) Allocator {
        return Allocator {
            .vtable = &VTABLE,
            .ptr = self,
        };
    }

    fn alloc(self: *Self, size: usize, alignment: Alignment) ?[*]u8 {

    }

    fn resize(self: *Self, memory: []u8, alignment: Alignment, new_len: usize) bool {}

    fn remap(self: *Self, memory: []u8, alignment: Alignment, new_len: usize) bool {}

    fn free(self: *Self, memory: []u8, alignment: Alignment) void {}
};

fn alloc_dispatch(ctx: *anyopaque, size: usize, alignment: Alignment, ret_addr: usize) ?[*]u8 {
    _ = ret_addr;
    const self: *SliceAlloc = @ptrCast(@alignCast(ctx));
    return self.alloc(size, alignment);
}

fn resize_dispatch(ctx: *anyopaque, memory: []u8, alignment: Alignment, new_len: usize, ret_addr: usize) bool {
    _ = ret_addr;
    const self: *SliceAlloc = @ptrCast(@alignCast(ctx));
    return self.resize(memory, alignment, new_len);
}

fn remap_dispatch(ctx: *anyopaque, memory: []u8, alignment: Alignment, new_len: usize, ret_addr: usize) bool {
    _ = ret_addr;
    const self: *SliceAlloc = @ptrCast(@alignCast(ctx));
    return self.remap(memory, alignment, new_len);
}

fn free_dispatch(ctx: *anyopaque, memory: []u8, alignment: u8, ret_addr: usize) void {
    _ = ret_addr;
    const self: *SliceAlloc = @ptrCast(@alignCast(ctx));
    return self.free(memory, alignment);
}

const VTABLE = Allocator.VTable {
    .alloc = alloc_dispatch,
    .resize = resize_dispatch,
    .remap = remap_dispatch,
    .free = free_dispatch,
};
