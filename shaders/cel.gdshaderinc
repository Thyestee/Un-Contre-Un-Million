// Look shared by every lit surface: soft-edged cartoon tones, warm key light, cool rim, painted
// gradients, a little grain, and highlights that slide over metal. A ROUGHNESS under 0.5 marks metal.
#ifndef KEY_DIR
#define KEY_DIR LIGHT
#endif
varying vec3 v_wp; // where the grain is read: world or model space
varying float v_vd;

// Integer hash: sin-based ones tear at cell borders, where neighbours must agree exactly.
float cel_hash(vec3 p) {
	uvec3 u = uvec3(ivec3(p)) * uvec3(1597334677u, 3812015801u, 2798796415u);
	return float((u.x ^ u.y ^ u.z) * 1597334677u >> 8u) / 16777216.0;
}
float cel_noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(cel_hash(i), cel_hash(i + vec3(1, 0, 0)), f.x), mix(cel_hash(i + vec3(0, 1, 0)), cel_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(cel_hash(i + vec3(0, 0, 1)), cel_hash(i + vec3(1, 0, 1)), f.x), mix(cel_hash(i + vec3(0, 1, 1)), cel_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Two-tone gradient (cooler and darker below, warmer above) and grain that fades with distance.
vec3 painted(vec3 c, float up, float ao, float grain_scale) {
	c *= mix(vec3(0.76, 0.74, 0.92), vec3(1.08, 1.04, 0.95), smoothstep(-0.7, 0.9, up));
	float near = 1.0 - smoothstep(8.0, 30.0, v_vd);
	if (near > 0.0) c *= 1.0 + (cel_noise(v_wp * grain_scale) * 0.6 + cel_noise(v_wp * grain_scale * 0.22) - 0.8) * 0.2 * near;
	return c * mix(vec3(0.30, 0.24, 0.38), vec3(1.0), ao);
}

// Courses of rough stones on any wall, for vertices marked as MASONRY.
vec3 masonry(vec3 c, vec3 n) {
	vec3 a = abs(n);
	vec2 q = a.y > 0.6 ? v_wp.xz : vec2(a.x > a.z ? v_wp.z : v_wp.x, v_wp.y);
	q += (vec2(cel_noise(v_wp * 1.3), cel_noise(v_wp * 1.3 + 20.0)) - 0.5) * 0.12;
	q /= vec2(1.05, 0.52);
	q.x += mod(floor(q.y), 2.0) * 0.5;
	vec3 id = vec3(floor(q), 3.0);
	vec2 f = abs(fract(q) - 0.5);
	float gap = max((f.x - 0.465) * 2.0, f.y - 0.435) * 14.0;
	float near = 1.0 - smoothstep(25.0, 80.0, v_vd);
	c *= mix(1.0, 0.82 + 0.34 * cel_hash(id + 50.0), near);
	c = mix(c, c * vec3(0.42, 0.40, 0.46), clamp(gap + 0.5, 0.0, 1.0) * near);
	c = mix(c, c * vec3(0.78, 1.0, 0.62), smoothstep(0.55, 0.8, cel_noise(v_wp * 0.7)) * 0.6); // damp and moss
	return c;
}

vec3 rim_light(vec3 n, vec3 v, float up) {
	float rim = smoothstep(0.5, 0.95, 1.0 - max(dot(n, v), 0.0));
	return vec3(0.34, 0.56, 0.95) * rim * (0.35 + 0.65 * smoothstep(-0.4, 0.8, up)) * 0.42;
}

void light() {
	float ndl = dot(NORMAL, KEY_DIR);
	vec3 h = normalize(KEY_DIR + VIEW);
	float ndh = max(dot(NORMAL, h), 0.0);
	if (LIGHT_IS_DIRECTIONAL) {
		float shadow = smoothstep(0.25, 0.7, ATTENUATION);
#ifdef CRISP // flat tones with hard borders
		float mid = smoothstep(-0.015, 0.025, ndl) * smoothstep(0.4, 0.5, ATTENUATION);
		float full = smoothstep(0.44, 0.48, ndl) * shadow;
#else
		float mid = smoothstep(-0.06, 0.14, ndl) * mix(0.0, 1.0, shadow);
		float full = smoothstep(0.34, 0.62, ndl) * shadow;
#endif
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (mid * 0.58 + full * 0.42);
		float gloss = ROUGHNESS < 0.5
			? smoothstep(0.4, 0.8, pow(ndh, 48.0)) * 0.9 + smoothstep(0.1, 0.9, pow(ndh, 8.0)) * 0.22
			: smoothstep(0.05, 0.9, pow(ndh, 22.0)) * 0.13;
		SPECULAR_LIGHT += LIGHT_COLOR / PI * gloss * mid * mix(vec3(1.0), ALBEDO * 1.6 + 0.25, ROUGHNESS < 0.5 ? 1.0 : 0.0);
	} else {
		float k = ATTENUATION * max(ndl * 0.8 + 0.3, 0.0);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(0.0, 0.5, k) * 0.9;
	}
}
