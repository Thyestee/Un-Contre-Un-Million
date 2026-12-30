shader_type sky;
render_mode use_half_res_pass;
uniform vec3 horizon = vec3(0.98, 0.72, 0.42);
uniform vec3 middle = vec3(0.42, 0.70, 0.86);
uniform vec3 zenith = vec3(0.13, 0.36, 0.68);
uniform vec3 cloud_low = vec3(0.93, 0.93, 1.04);
uniform vec3 cloud_high = vec3(1.25, 1.2, 1.12);
uniform float cover = 0.56; // lower: more clouds
uniform float moon = 0.0; // 1: a moon and stars instead of the sun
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
	vec3 col = mix(horizon, middle, smoothstep(-0.02, 0.22, y));
	col = mix(col, zenith, smoothstep(0.2, 0.85, y));
	if (moon > 0.0 && y > 0.0) {
		vec2 g = EYEDIR.xz / (y + 0.4) * 60.0;
		float twinkle = 0.6 + 0.4 * sin(TIME * 2.0 + h2(floor(g) + 9.0) * 40.0);
		col += vec3(0.8, 0.85, 1.0) * step(0.985, h2(floor(g) + 500.0)) * smoothstep(0.32, 0.05, length(fract(g) - 0.5)) * twinkle * smoothstep(0.05, 0.4, y);
	}
	if (LIGHT0_ENABLED) {
		float s = dot(EYEDIR, LIGHT0_DIRECTION);
		if (moon > 0.0) {
			col = mix(col, vec3(0.45, 0.55, 0.75), smoothstep(0.955, 1.0, s) * 0.5);
			vec3 disc = mix(vec3(0.95, 0.97, 0.9), vec3(0.72, 0.76, 0.78), smoothstep(0.5, 0.62, noise(EYEDIR.xy * 45.0 + 100.0)));
			col = mix(col, disc, smoothstep(0.9948, 0.9952, s));
		} else {
			col = mix(col, vec3(1.0, 0.86, 0.5), smoothstep(0.965, 0.968, s) * 0.45);
			col = mix(col, vec3(1.0, 0.97, 0.8), smoothstep(0.988, 0.989, s));
		}
	}
	if (y > 0.02) {
		vec2 q = EYEDIR.xz / (y + 0.18) * 1.3 + TIME * 0.006;
		float n = noise(q) * 0.55 + noise(q * 2.3) * 0.3 + noise(q * 5.1) * 0.15;
		float edge = fwidth(n) + 0.03;
		float body = smoothstep(cover, cover + edge, n);
		vec3 cloud = mix(cloud_low, cloud_high, smoothstep(cover, cover + 0.16, n));
		col = mix(col, cloud, body * smoothstep(0.02, 0.12, y));
	}
	COLOR = col;
}
