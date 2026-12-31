shader_type spatial;
// Meadow, worn paths and a cobbled square, painted in soft tones.
#include "cel.gdshaderinc"
uniform sampler2D contact : filter_linear_mipmap, repeat_disable, hint_default_white; // feet of the props, 240 m wide
uniform sampler2D layout_ : filter_linear, repeat_disable, hint_default_white; // distance to roads or canals, to fields
uniform vec2 furrow = vec2(0.0, 1.0);
uniform float plaza = 13.0;
uniform int place = 0; // village, cemetery, sewer, city

float h2(vec2 p) { return cel_hash(vec3(p, 7.0)); }
float noise(vec2 p) { return cel_noise(vec3(p, 0.5)); }

// Rounded stones, one per cell of `c`; returns how much of a stone is here and shades it.
float paving(vec2 c, vec2 size, float near, float seed, inout vec3 tone) {
	c.x += mod(floor(c.y), 2.0) * 0.5;
	vec2 id = floor(c) + seed;
	vec2 f = fract(c) - 0.5;
	vec2 e = abs(f) - size + 0.05 * vec2(h2(id + 3.0), h2(id + 9.0)) + 0.12;
	float d = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 0.12;
	float aa = fwidth(d) + 0.012;
	tone *= 0.84 + 0.32 * h2(id);
	tone *= 1.0 + smoothstep(-0.13, -0.02, d) * near * clamp(dot(normalize(f + 1e-4), vec2(-0.62, 0.78)), -1.0, 1.0) * 0.3;
	return 1.0 - smoothstep(-aa, aa, d);
}

// Slabs, and canals of glowing sludge down the middle of the tunnels.
vec3 sewer(vec2 q, float near, out float gloss) {
	vec3 tone = vec3(0.235, 0.25, 0.235);
	float slab = paving(q * vec2(0.55, 0.8), vec2(0.47, 0.465), near, 0.0, tone);
	tone *= 0.85 + 0.3 * noise(q * 5.0);
	float wet = smoothstep(0.5, 0.7, noise(q * 0.35));
	vec3 col = mix(vec3(0.075, 0.09, 0.07), tone * mix(1.0, 0.72, wet), mix(0.65, slab, 0.35 + 0.65 * near));
	col = mix(col, vec3(0.13, 0.19, 0.07), smoothstep(0.62, 0.78, noise(q * 1.7)) * 0.6);
	gloss = wet * 0.5;
	float w = texture(layout_, q / 240.0 + 0.5).r * 5.0 - 2.0 + 1.25;
	w += (noise(q * 1.1) - 0.5) * 0.25;
	float canal = 1.0 - smoothstep(1.25, 1.33, w);
	float lip = (1.0 - smoothstep(1.75, 1.83, w)) - canal;
	col = mix(col, vec3(0.29, 0.30, 0.27) * (0.85 + 0.3 * noise(q * 3.0)), lip);
	if (canal > 0.0) {
		float flow = noise(q * 1.4 + vec2(TIME * 0.35, TIME * 0.28)) * 0.6 + noise(q * 3.7 - vec2(TIME * 0.4, TIME * 0.2)) * 0.4;
		vec3 water = mix(vec3(0.05, 0.13, 0.05), vec3(0.17, 0.34, 0.08), smoothstep(0.35, 0.6, flow));
		water = mix(water, vec3(0.50, 0.66, 0.24), smoothstep(0.66, 0.7, flow) * 0.8);
		water *= mix(0.45, 1.0, smoothstep(1.25, 0.85, w)); // shadow of the bank
		col = mix(col, water, canal);
		gloss = mix(gloss, 1.0, canal);
	}
	return col;
}

vec3 city(vec2 q, float near) {
	float r = length(q);
	vec3 tone = mix(vec3(0.33, 0.30, 0.28), vec3(0.39, 0.345, 0.30), noise(q * 0.15));
	vec2 c = q * 1.15;
	if (r < plaza + 1.0) c = vec2(atan(q.y, q.x) * 0.95493 * max(floor(r * 0.9), 1.0), r * 0.9); // rings around the fountain
	c += (vec2(noise(q * 0.7), noise(q * 0.7 + 31.0)) - 0.5) * 0.25;
	float stone = paving(c, vec2(0.46, 0.455), near, r < plaza + 1.0 ? 90.0 : 0.0, tone);
	if (r < plaza + 1.0) tone *= mix(vec3(1.0), vec3(1.16, 1.08, 0.98), step(0.5, fract(r * 0.225)));
	tone *= 0.9 + 0.2 * noise(q * 6.0);
	vec3 col = mix(vec3(0.15, 0.13, 0.115), tone, mix(0.65, stone, 0.35 + 0.65 * near));
	return mix(col, col * vec3(0.72, 0.66, 0.6), smoothstep(0.55, 0.7, noise(q * 0.45)) * 0.7); // mud
}

// Grit over every kind of ground: blotches, coarse grain, then specks that fade with distance.
vec3 gritty(vec3 c, vec2 q) {
	float mid = 1.0 - smoothstep(18.0, 60.0, v_vd), fine = 1.0 - smoothstep(5.0, 20.0, v_vd);
	c *= 0.84 + 0.32 * (noise(q * 0.23 + 40.0) * 0.6 + noise(q * 0.9) * 0.4);
	float g = noise(q * 3.1) * 0.5 + noise(q * 8.3) * 0.5;
	c *= 1.0 + (g - 0.5) * 0.52 * mid;
	if (fine > 0.0) {
		c *= 1.0 + (noise(q * 24.0) * 0.55 + noise(q * 57.0) * 0.45 - 0.5) * 0.62 * fine;
		float speck = noise(q * 15.0 + 70.0);
		c = mix(c, c * 0.52, smoothstep(0.78, 0.84, speck) * fine * 0.8);
		c = mix(c, c * 1.4 + 0.02, smoothstep(0.2, 0.15, speck) * fine * 0.7);
	}
	float crack = abs(noise(q * 0.75 + 11.0) - 0.5) + (noise(q * 6.0) - 0.5) * 0.05;
	return mix(c, c * 0.62, (1.0 - smoothstep(0.0, 0.012, crack)) * mid * 0.6);
}

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec2 q = v_wp.xz;
	float near = 1.0 - smoothstep(12.0, 55.0, v_vd);
	ROUGHNESS = 1.0;
	float feet = texture(contact, q / 240.0 + 0.5).r;
	if (place == 2 || (place == 3 && length(q) < 111.0)) {
		float gloss = 0.0;
		ALBEDO = (place == 2 ? sewer(q, near, gloss) : city(q, near)) * mix(vec3(0.42, 0.34, 0.55), vec3(1.0), feet);
		if (gloss > 0.4) ROUGHNESS = 0.3;
		if (gloss > 0.9) EMISSION = ALBEDO * 0.55;
	} else {
	float n = noise(q * 0.09) * 0.55 + noise(q * 0.31) * 0.3 + noise(q * 1.1) * 0.15;
	vec3 grass = mix(vec3(0.125, 0.215, 0.075), vec3(0.20, 0.315, 0.095), smoothstep(0.32, 0.5, n));
	grass = mix(grass, vec3(0.29, 0.38, 0.125), smoothstep(0.55, 0.68, n));
	// Short brush strokes that look like mown grass up close.
	float blades = noise(vec2(q.x * 9.0 + noise(q * 2.0) * 3.0, q.y * 3.0));
	grass *= 1.0 + (smoothstep(0.35, 0.75, blades) - 0.45) * 0.32 * near;

	if (place == 1) grass = mix(vec3(dot(grass, vec3(0.4, 0.5, 0.1))), grass, 0.45) * vec3(0.95, 0.92, 0.88); // withered

	// Worn paths from the square outwards, and tilled fields.
	vec2 lay = texture(layout_, q / 240.0 + 0.5).rg * 5.0 - 2.0;
	float path = lay.x;
	float r = length(q);
	float edge = (noise(q * 1.3) - 0.5) * 1.6 + (noise(q * 4.0) - 0.5) * 0.5;
	float dirt = (1.0 - smoothstep(-0.35, 0.35, path + edge * 0.8)) * step(8.0, r);
	float field = 1.0 - smoothstep(-0.25, 0.25, lay.y + edge * 0.5);
	vec3 soil = mix(vec3(0.30, 0.215, 0.13), vec3(0.40, 0.30, 0.19), smoothstep(0.35, 0.65, noise(q * 0.8)));
	float pebble = smoothstep(0.72, 0.8, noise(q * 5.0)) * near;
	soil = mix(soil, vec3(0.42, 0.38, 0.33), pebble * 0.7);
	vec3 col = mix(grass, soil, dirt);
	if (field > 0.0) {
		float row = 0.5 + 0.5 * sin(dot(q, vec2(furrow.y, -furrow.x)) * 5.2 + (noise(q * 1.5) - 0.5) * 1.6);
		col = mix(col, mix(vec3(0.17, 0.11, 0.075), vec3(0.33, 0.225, 0.14), row) * (0.85 + 0.3 * noise(q * 4.0)), field);
	}

	// Rounded cobbles: each cell is a stone with its own size and shade, joined by dark earth.
	float square = 1.0 - smoothstep(plaza - 0.3, plaza + 0.2, r + edge * 1.3);
	if (square > 0.0) {
		vec2 c = q * 0.95 + (vec2(noise(q * 0.7), noise(q * 0.7 + 31.0)) - 0.5) * 0.35;
		c.x += mod(floor(c.y), 2.0) * 0.5;
		vec2 id = floor(c);
		vec2 f = fract(c) - 0.5;
		vec2 half_ = vec2(0.455 - 0.05 * h2(id + 3.0), 0.45 - 0.05 * h2(id + 9.0));
		vec2 e = abs(f) - half_ + 0.16;
		float d = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 0.16; // < 0 inside the stone
		float aa = fwidth(d) + 0.012;
		float stone = 1.0 - smoothstep(-aa, aa, d);
		vec3 tone = mix(vec3(0.315, 0.30, 0.30), vec3(0.40, 0.375, 0.35), h2(id));
		tone = mix(tone, vec3(0.30, 0.32, 0.36), step(0.8, h2(id + 5.0)) * 0.6);
		// Lit on the edge facing the sun, dark on the other.
		float bevel = smoothstep(-0.13, -0.02, d) * near;
		tone *= 1.0 + bevel * clamp(dot(normalize(f + 1e-4), vec2(-0.62, 0.78)), -1.0, 1.0) * 0.32;
		tone *= 0.93 + 0.14 * noise(q * 6.0);
		vec3 joint = mix(vec3(0.17, 0.145, 0.13), vec3(0.15, 0.20, 0.09), smoothstep(0.5, 0.7, noise(q * 0.6)));
		col = mix(col, mix(joint, tone, mix(0.65, stone, 0.35 + 0.65 * near)), square);
	}
	col *= mix(vec3(0.42, 0.34, 0.55), vec3(1.0), feet);
	ALBEDO = col;
	}
	if (ROUGHNESS > 0.5) ALBEDO = gritty(ALBEDO, q);
}
