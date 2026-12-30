#[compute]
#version 450
// The toxic clouds left by the Gonflé: they burn the player, fade, and fill their MultiMesh.
#include "horde_common.glslinc"
layout(local_size_x = 64) in;
layout(set = 1, binding = 0, std430) restrict writeonly buffer MMBuf { float mm[]; };

void main() {
	uint i = gl_GlobalInvocationID.x;
	if (i >= MAX_GAS) return;
	Gas q = gas[i];
	float size = 0.0;
	if (q.p.w > 0.0) {
		q.p.w -= P.timev.y;
		q.p.y = ground(q.p.xz);
		if (distance(q.p.xz, P.player.xz) < q.d.y && P.player.y - q.p.y < 2.2) hit_player(q.d.x, 2u, vec2(0.0));
		size = q.d.y * clamp(q.p.w * 2.0, 0.0, 1.0);
		gas[i] = q;
	}
	float data[16] = float[16](size, 0.0, 0.0, q.p.x, 0.0, size, 0.0, q.p.y, 0.0, 0.0, size, q.p.z,
		q.p.w, fract(float(i) * 0.618), 0.0, 0.0);
	for (uint k = 0u; k < 16u; k++) mm[i * 16u + k] = data[k];
}
