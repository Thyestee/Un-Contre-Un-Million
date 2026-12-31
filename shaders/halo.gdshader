shader_type spatial;
// Glow around spells: a sprite that faces the camera and adds light, with soft uneven rays in it.
// col_a = colour and strength, t = age (0..1). It melts into whatever stands in it.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
instance uniform float t = 0.0;
instance uniform vec4 col_a : source_color = vec4(1.0, 0.5, 0.2, 1.0);
instance uniform vec4 col_b : source_color = vec4(1.0);
varying float v_size;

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
	v_size = length(MODEL_MATRIX[0].xyz);
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xy += VERTEX.xy * v_size;
	VERTEX = c.xyz;
	POSITION = PROJECTION_MATRIX * c;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	if (r > 1.0) discard;
	vec2 d = q / max(r, 1e-3);
	float rays = noise(d * 3.5 + vec2(TIME * 0.7, 9.0)) * 0.6 + noise(d * 9.0 - vec2(TIME * 1.1, 0.0)) * 0.4;
	float body = pow(1.0 - r, 2.2) * mix(0.65, 1.3, rays);
	body *= 0.92 + 0.16 * noise(q * 30.0 + 60.0);
	float d0 = texture(depth_tex, SCREEN_UV).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d0, 1.0);
	float room = (-back.z / back.w) + VERTEX.z; // metres to the surface behind
	float near = -VERTEX.z;
	ALBEDO = col_a.rgb * body * col_a.a * (1.0 - t * t)
		* smoothstep(-0.1, 0.5 * v_size, room) * mix(0.25, 1.0, smoothstep(0.6, 1.0 + 1.6 * v_size, near)) * 0.75;
	ALPHA = 1.0;
}
