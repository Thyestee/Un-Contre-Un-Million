#[compute]
#version 450
// The map as the horde sees it. Mode 0, once per place: distance to the nearest wall, every half
// metre. Mode 1, a few times per frame: length of the way to the player, every metre, spreading one
// cell at a time from the player's feet. Layer 0 suits anyone, layer 1 only the gaps ogres fit in.
#include "horde_common.glslinc"
layout(local_size_x = 8, local_size_y = 8) in;
layout(push_constant, std430) uniform PC { uint mode; uint layer; uint pad0; uint pad1; } pc;

float wall(vec2 q) {
	float d = P.map.z - length(q);
	for (int k = 0; k < int(P.spawnc.w); k++) {
		vec4 a = obstacles[k * 2], b = obstacles[k * 2 + 1];
		vec2 l = q - a.xy;
		l = abs(vec2(l.x * b.z - l.y * b.w, l.x * b.w + l.y * b.z)) - b.xy;
		d = min(d, length(max(l, 0.0)) + min(max(l.x, l.y), 0.0) - a.z);
	}
	return d;
}

void main() {
	ivec2 c = ivec2(gl_GlobalInvocationID.xy);
	if (pc.mode == 0u) {
		field[c.y * SDF + c.x] = wall((vec2(c) + 0.5) * 0.5 - 128.0);
		if (c.x < GRID && c.y < GRID)
			for (int l = 0; l < 2; l++) field[flow_at(c, l)] = 1e5;
		return;
	}
	vec2 q = vec2(c) + 0.5 - 128.0;
	int l = int(pc.layer);
	float d = distance(q, P.player.xz);
	if (d < 1.5) { field[flow_at(c, l)] = d; return; }
	float need = l == 0 ? 0.45 : 1.3;
	float room = sdf(q);
	float cost = room < need ? 1000.0 : room < need + 0.8 ? 1.8 : 1.0; // keep off the walls when there is a choice
	float best = 1e5;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		ivec2 n = c + ivec2(x, y);
		if ((x == 0 && y == 0) || any(lessThan(n, ivec2(0))) || any(greaterThanEqual(n, ivec2(GRID)))) continue;
		best = min(best, field[flow_at(n, l)] + (x != 0 && y != 0 ? 1.4142 : 1.0) * cost);
	}
	field[flow_at(c, l)] = min(best, 1e5);
}
