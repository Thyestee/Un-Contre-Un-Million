shader_type spatial;
// The continuous ray of lightning: a strip turned to the camera, with writhing filaments and a halo.
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.85, 0.3, 1.0);
uniform vec4 halo : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float reach = 20.0;
uniform float width = 1.0;
varying float v_s; // metres from the staff
varying float v_x;

float h1(float p) { uint u = uint(int(p) + 100000) * 1597334677u; u ^= u >> 15u; return float((u * 2246822519u) >> 8u) / 16777216.0; }
float wave(float p) { float i = floor(p), f = fract(p); return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }
float zig(float p) { float i = floor(p), f = fract(p); return mix(h1(i), h1(i + 1.0), f); } // straight segments, sharp corners

void vertex() {
	vec3 a = MODEL_MATRIX[3].xyz;
	vec3 b = (MODEL_MATRIX * vec4(0.0, 0.0, -1.0, 1.0)).xyz;
	vec3 p = mix(a, b, -VERTEX.z);
	v_s = -VERTEX.z * reach;
	v_x = VERTEX.x;
	float w = mix(0.2, 1.0 * width, smoothstep(0.0, 6.0, v_s));
	p += normalize(cross(b - a, p - CAMERA_POSITION_WORLD)) * VERTEX.x * w;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
float strand(float s, float seed, float amp, float fat) {
	float beat = floor(TIME * 24.0 + seed * 7.0);
	float at = (zig(s * 1.1 + beat * 17.0 + seed * 91.0) - 0.5) * 1.1 + (zig(s * 3.7 - beat * 31.0 + seed * 57.0) - 0.5) * 0.5;
	at *= amp * smoothstep(0.0, 1.6, s) * smoothstep(0.0, 1.2, reach - s);
	return fat / (abs(v_x - at) + fat * 0.6);
}
void fragment() {
	float edge = 1.0 - smoothstep(0.7, 1.0, abs(v_x));
	float core = strand(v_s, 1.0, 0.28, 0.05);
	float side = strand(v_s, 2.0, 0.85, 0.012) + strand(v_s, 3.0, 0.75, 0.012);
	float grain = 0.75 + 0.5 * wave(v_s * 9.0 - TIME * 60.0);
	float glow = exp(-v_x * v_x * 5.0) * 0.20 * (0.8 + 0.4 * wave(v_s * 1.5 - TIME * 16.0));
	vec3 c = color.rgb * (core * 0.55 + side * 0.5) * grain + vec3(1.0, 0.97, 0.85) * pow(clamp(core - 0.55, 0.0, 1.2), 2.0) * 1.3;
	ALBEDO = (c + halo.rgb * glow) * edge;
	ALPHA = clamp(core * 0.7 + side * 0.35 - 0.12, 0.0, 0.85) * edge; // stays readable in full daylight
}
