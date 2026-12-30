#[compute]
#version 450
// Buckets every living enemy in a 1 m grid, used to keep them from overlapping.
#include "horde_common.glslinc"
layout(local_size_x = 64) in;
layout(push_constant, std430) uniform PC { uint cls; uint offset; uint count; uint pad; } pc;

void main() {
	if (gl_GlobalInvocationID.x >= pc.count) return;
	uint i = pc.offset + gl_GlobalInvocationID.x;
	float st = en[i].s.x;
	if (st < 0.5 || (st > 6.5 && st < 7.5)) return;
	ivec2 c = cell_of(en[i].p.xz);
	uint k = uint(c.y * GRID + c.x) * 4u;
	uint n = atomicAdd(grid[k], 1u);
	if (n < CELL_CAP) grid[k + 1u + n] = i;
}
