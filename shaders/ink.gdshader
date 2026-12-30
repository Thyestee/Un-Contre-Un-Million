shader_type spatial;
// Full-screen comic outlines from depth and normals, then a light colour grade.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform float thickness = 1.3;

float lin(vec2 uv, mat4 inv) {
	float d = texture(depth_tex, uv).r;
	vec4 p = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -p.z / p.w;
}
vec3 nrm(vec2 uv) { return texture(normal_tex, uv).xyz * 2.0 - 1.0; }

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	vec2 px = thickness * max(1.0, VIEWPORT_SIZE.y / 1080.0) / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float c = lin(uv, INV_PROJECTION_MATRIX);
	vec2 o1 = vec2(px.x, px.y), o2 = vec2(px.x, -px.y);
	float a1 = lin(uv + o1, INV_PROJECTION_MATRIX), a2 = lin(uv - o1, INV_PROJECTION_MATRIX);
	float b1 = lin(uv + o2, INV_PROJECTION_MATRIX), b2 = lin(uv - o2, INV_PROJECTION_MATRIX);
	// The second derivative ignores flat ground seen at a grazing angle.
	float curv = max(abs(a1 + a2 - 2.0 * c), abs(b1 + b2 - 2.0 * c)) / c;
	float ink = smoothstep(0.035, 0.09, curv);
	vec3 n1 = nrm(uv + o1), n2 = nrm(uv - o1), n3 = nrm(uv + o2), n4 = nrm(uv - o2);
	float dn = max(1.0 - dot(n1, n2), 1.0 - dot(n3, n4));
	ink = max(ink, smoothstep(0.45, 0.8, dn) * (1.0 - smoothstep(18.0, 45.0, c)));
	vec3 col = texture(screen_tex, uv).rgb;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, 1.18);
	// Far lines take the colour of what they outline, or a distant crowd turns into a black mass.
	vec3 line = mix(vec3(0.025, 0.015, 0.04), col * 0.5, smoothstep(5.0, 32.0, c));
	ALBEDO = mix(col, line, ink * (1.0 - smoothstep(45.0, 220.0, c) * 0.7));
}
