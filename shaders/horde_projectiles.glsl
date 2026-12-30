#[compute]
#version 450
// Moves enemy projectiles, hits the player and writes their MultiMesh.
#include "horde_common.glslinc"
layout(local_size_x = 64) in;
layout(set = 1, binding = 0, std430) restrict writeonly buffer MMBuf { float mm[]; };
layout(push_constant, std430) uniform PC { uint cls; uint offset; uint count; uint pad; } pc;

const int ARROW = 1, AXE = 2, BOULDER = 3, ORB = 4, ACID = 5, PUDDLE = 6, CLOUD = 7;

void main() {
	uint i = gl_GlobalInvocationID.x;
	if (i >= MAX_PROJ) return;
	Proj q = proj[i];
	int type = int(q.p.w + 0.5);
	float dt = P.timev.y;
	mat3 basis = mat3(0.0);
	float extra = 0.0;
	vec3 body = P.player.xyz;
	if (type != 0) {
		q.v.w -= dt;
		vec3 axis = vec3(body.x, clamp(q.p.y, body.y + 0.2, body.y + 1.75), body.z);
		float d = distance(q.p.xyz, axis);
		float g = ground(q.p.xz);
		vec2 push = normalize(q.v.xz + vec2(0.0001, 0.0));
		if (type == PUDDLE || type == CLOUD) {
			q.p.y = g;
			float flat_d = distance(q.p.xz, body.xz);
			if (flat_d < q.d.y && body.y - g < (type == CLOUD ? 2.2 : 0.4))
				hit_player(q.d.x, 2u, vec2(0.0));
			if (q.v.w <= 0.0) q.p.w = 0.0;
		} else {
			float grav = type == ARROW ? 10.0 : type == AXE ? 4.0 : type == BOULDER ? 18.0 : type == ACID ? 14.0 : 0.0;
			if (type == ORB) {
				vec3 want = normalize(body + vec3(0.0, 1.1, 0.0) - q.p.xyz) * 9.5;
				q.v.xyz += (want - q.v.xyz) * min(dt * 1.5, 1.0);
			}
			q.v.y -= grav * dt;
			q.p.xyz += q.v.xyz * dt;
			bool touch = d < q.d.y + 0.35 && type != BOULDER;
			for (int k = 0; k < int(P.spawnc.w); k++) {
				vec4 ob = obstacles[k];
				if (type != BOULDER && q.p.y - g < ob.w && distance(q.p.xz, ob.xy) < ob.z) q.v.w = min(q.v.w, 0.0);
			}
			bool land = q.p.y < g + 0.1;
			if (touch) hit_player(q.d.x, type == ACID ? 2u : 0u, push * 3.0);
			if (type == BOULDER && land) {
				fx_event(vec3(q.p.x, g, q.p.z), q.d.y, 1.0);
				if (distance(q.p.xz, body.xz) < q.d.y && body.y - g < 1.6)
					hit_player(q.d.x, 4u, normalize(body.xz - q.p.xz + 0.001) * 9.0);
			}
			if (type == ACID && (land || touch)) {
				q.p.w = float(PUDDLE);
				q.v = vec4(0.0, 0.0, 0.0, 5.0);
				q.d.x *= 0.5;
				q.d.y = 2.0;
			} else if (touch || land || q.v.w <= 0.0) {
				q.p.w = 0.0;
			}
		}
		vec3 f = normalize(q.v.xyz + vec3(0.0001));
		if (type == ARROW) {
			vec3 r = normalize(cross(f, vec3(0.0, 1.0, 0.001)));
			basis = mat3(r, cross(r, f), -f);
		} else {
			basis = mat3(1.0);
		}
		if (type == PUDDLE || type == CLOUD) extra = q.d.y * clamp(q.v.w * 2.0, 0.0, 1.0);
		else extra = q.p.y - g;
	}
	proj[i] = q;
	if (q.p.w < 0.5) { basis = mat3(0.0); q.p.y = -500.0; }
	uint k = i * 16u;
	for (int r = 0; r < 3; r++) {
		mm[k + r * 4 + 0] = basis[0][r];
		mm[k + r * 4 + 1] = basis[1][r];
		mm[k + r * 4 + 2] = basis[2][r];
		mm[k + r * 4 + 3] = q.p[r];
	}
	mm[k + 12] = q.p.w;
	mm[k + 13] = extra;
	mm[k + 14] = q.d.z;
	mm[k + 15] = q.d.w;
}
