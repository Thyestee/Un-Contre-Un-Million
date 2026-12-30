shader_type spatial;
render_mode specular_disabled;
#include "cel.gdshaderinc"

// Integer hash: sin-based ones tear at cell borders, where neighbours must agree exactly.
float h2(vec2 p) {
	uvec2 u = uvec2(ivec2(p)) * uvec2(1597334677u, 3812015801u);
	return float((u.x ^ u.y) * 1597334677u >> 8u) / 16777216.0;
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec2 q = v_wp.xz;
	float n = noise(q * 0.09) * 0.6 + noise(q * 0.31) * 0.4;
	vec3 grass = n > 0.6 ? vec3(0.27, 0.47, 0.10) : n > 0.38 ? vec3(0.20, 0.39, 0.09) : vec3(0.15, 0.31, 0.08);
	// Four worn paths meeting on a cobbled square.
	float wob = (noise(q * 0.12) - 0.5) * 9.0;
	float path = min(abs(q.x + wob), abs(q.y + wob));
	float r = length(q);
	float edge = (noise(q * 1.3) - 0.5) * 1.6;
	vec3 col = grass;
	if (path + edge < 3.0 && r > 8.0) col = path + edge < 2.3 ? vec3(0.45, 0.29, 0.14) : vec3(0.33, 0.24, 0.10);
	if (r + edge * 1.5 < 13.0) {
		vec2 c = q * 0.85;
		c.x += mod(floor(c.y), 2.0) * 0.5;
		vec2 f = abs(fract(c) - 0.5);
		float shade = 0.75 + 0.35 * h2(floor(c));
		col = vec3(0.40, 0.38, 0.36) * shade;
		if (max(f.x, f.y) > 0.44 && v_vd < 45.0) col = vec3(0.16, 0.15, 0.14);
	}
	// Scattered ink strokes, like a comic background.
	float stroke = step(0.94, h2(floor(q * vec2(2.2, 0.9)))) * step(abs(fract(q.x * 2.2) - 0.5), 0.12) * step(v_vd, 40.0);
	col *= 1.0 - stroke * 0.45;
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
