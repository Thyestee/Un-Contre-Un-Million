shader_type spatial;
// Meadow, worn paths and a cobbled square, painted in soft tones.
#include "cel.gdshaderinc"
uniform sampler2D contact : filter_linear_mipmap, repeat_disable, hint_default_white; // feet of the props, 240 m wide

float h2(vec2 p) { return cel_hash(vec3(p, 7.0)); }
float noise(vec2 p) { return cel_noise(vec3(p, 0.5)); }

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec2 q = v_wp.xz;
	float near = 1.0 - smoothstep(12.0, 55.0, v_vd);
	float n = noise(q * 0.09) * 0.55 + noise(q * 0.31) * 0.3 + noise(q * 1.1) * 0.15;
	vec3 grass = mix(vec3(0.125, 0.215, 0.075), vec3(0.20, 0.315, 0.095), smoothstep(0.32, 0.5, n));
	grass = mix(grass, vec3(0.29, 0.38, 0.125), smoothstep(0.55, 0.68, n));
	// Short brush strokes that look like mown grass up close.
	float blades = noise(vec2(q.x * 9.0 + noise(q * 2.0) * 3.0, q.y * 3.0));
	grass *= 1.0 + (smoothstep(0.35, 0.75, blades) - 0.45) * 0.32 * near;

	// Four worn paths meeting on the square.
	float wob = (noise(q * 0.12) - 0.5) * 9.0;
	float path = min(abs(q.x + wob), abs(q.y + wob));
	float r = length(q);
	float edge = (noise(q * 1.3) - 0.5) * 1.6 + (noise(q * 4.0) - 0.5) * 0.5;
	float dirt = (1.0 - smoothstep(2.3, 3.1, path + edge)) * step(8.0, r);
	vec3 soil = mix(vec3(0.30, 0.215, 0.13), vec3(0.40, 0.30, 0.19), smoothstep(0.35, 0.65, noise(q * 0.8)));
	float pebble = smoothstep(0.72, 0.8, noise(q * 5.0)) * near;
	soil = mix(soil, vec3(0.42, 0.38, 0.33), pebble * 0.7);
	vec3 col = mix(grass, soil, dirt);
	float gloss = 0.0;

	// Rounded cobbles: each cell is a stone with its own size and shade, joined by dark earth.
	float square = 1.0 - smoothstep(12.7, 13.2, r + edge * 1.3);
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
	col *= mix(vec3(0.42, 0.34, 0.55), vec3(1.0), texture(contact, q / 240.0 + 0.5).r);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
