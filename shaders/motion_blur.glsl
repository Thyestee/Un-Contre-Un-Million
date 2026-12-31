#[compute]
#version 450
// Light blur along the camera's own movement. Two passes: gather into a copy, then copy back.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D source;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(rgba16f, set = 0, binding = 2) uniform restrict writeonly image2D dest;
layout(push_constant) uniform PC {
	vec4 r0, r1, r2; // where a point seen now was at the start of the exposure, in camera space
	vec4 lens; // tan of the half angles, near, far
	vec2 size;
	float limit; // longest smear, as a share of the screen's height
	float gather;
} pc;

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(at, ivec2(pc.size)))) return;
	vec2 uv = (vec2(at) + 0.5) / pc.size;
	if (pc.gather < 0.5) {
		imageStore(dest, at, texelFetch(source, at, 0));
		return;
	}
	float d = texelFetch(depth_tex, at, 0).r;
	float z = pc.lens.z * pc.lens.w / (pc.lens.z + d * (pc.lens.w - pc.lens.z));
	vec4 col = texelFetch(source, at, 0);
	if (z > 1.3) { // the hands and the weapon stay sharp
		vec2 ndc = uv * 2.0 - 1.0;
		vec4 p = vec4(ndc.x * pc.lens.x * z, -ndc.y * pc.lens.y * z, -z, 1.0);
		vec3 q = vec3(dot(pc.r0, p), dot(pc.r1, p), dot(pc.r2, p));
		q.z = min(q.z, -0.05);
		vec2 before = vec2(q.x / (-q.z * pc.lens.x), -q.y / (-q.z * pc.lens.y)) * 0.5 + 0.5;
		vec2 v = before - uv;
		float l = length(v * vec2(pc.size.x / pc.size.y, 1.0));
		// A whole creature is only a few pixels wide over there: never smear it away.
		v *= min(1.0, pc.limit * mix(1.0, 0.22, smoothstep(5.0, 28.0, z)) / max(l, 1e-5));
		float jitter = fract(52.9829189 * fract(dot(vec2(at), vec2(0.06711056, 0.00583715)))) - 0.5;
		float n = 1.0;
		for (int i = 0; i < 8; i++) {
			vec2 s = uv + v * ((float(i) + 0.5 + jitter * 0.9) / 8.0 - 0.5);
			if (any(lessThan(s, vec2(0.0))) || any(greaterThan(s, vec2(1.0)))) continue;
			float ds = textureLod(depth_tex, s, 0.0).r;
			if (pc.lens.z * pc.lens.w / (pc.lens.z + ds * (pc.lens.w - pc.lens.z)) < 1.3) continue;
			col += min(textureLod(source, s, 0.0), vec4(8.0));
			n += 1.0;
		}
		col /= n;
	}
	imageStore(dest, at, col);
}
