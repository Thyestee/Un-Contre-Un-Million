shader_type sky;
render_mode use_half_res_pass;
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
void sky() {
	float y = EYEDIR.y;
	vec3 col = mix(vec3(0.98, 0.72, 0.42), vec3(0.42, 0.70, 0.86), smoothstep(-0.02, 0.22, y));
	col = mix(col, vec3(0.13, 0.36, 0.68), smoothstep(0.2, 0.85, y));
	if (LIGHT0_ENABLED) {
		float s = dot(EYEDIR, LIGHT0_DIRECTION);
		col = mix(col, vec3(1.0, 0.86, 0.5), smoothstep(0.965, 0.968, s) * 0.45);
		col = mix(col, vec3(1.0, 0.97, 0.8), smoothstep(0.988, 0.989, s));
	}
	if (y > 0.02) {
		vec2 q = EYEDIR.xz / (y + 0.18) * 1.3 + TIME * 0.006;
		float n = noise(q) * 0.55 + noise(q * 2.3) * 0.3 + noise(q * 5.1) * 0.15;
		float edge = fwidth(n) + 0.004;
		float body = smoothstep(0.56, 0.56 + edge, n);
		float lit = smoothstep(0.64, 0.64 + edge, n);
		vec3 cloud = mix(vec3(0.80, 0.80, 0.90), vec3(1.0, 0.98, 0.94), lit);
		float rim = body * (1.0 - smoothstep(0.572, 0.572 + edge, n));
		cloud = mix(cloud, vec3(0.30, 0.32, 0.45), rim);
		col = mix(col, cloud, body * smoothstep(0.02, 0.12, y));
	}
	COLOR = col;
}
