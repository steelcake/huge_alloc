const Alignment = @import("std").mem.Alignment;

pub fn align_forward(addr: usize, alignment: Alignment) usize {
    const al = alignment.toByteUnits();
    return (addr +% al -% 1) & ~(al -% 1);
}

pub fn align_backward(addr: usize, alignment: Alignment) usize {
    const al = alignment.toByteUnits();
    return addr & ~(al - 1);
}
