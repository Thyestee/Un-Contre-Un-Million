shader_type spatial;
// Full-screen comic outlines from depth and normals. Drawn right after the opaque world, so smoke,
// sparks and ground decals go over the lines.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, blend_mix;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform float thickness = 0.9; // screen pixels at 1080p

float lin(vec2 uv, mat4 inv) {
	float d = texture(depth_tex, uv).r;
	vec4 p = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -p.z / p.w;
}
vec3 nrm(vec2 uv) { return texture(normal_tex, uv).xyz * 2.0 - 1.0; }

bool foe(vec2 uv) { float r = texture(normal_tex, uv).a; return (r > 0.72 && r < 0.88) || (r > 0.12 && r < 0.26); } // see enemy.gdshader

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	vec2 px = thickness * max(1.0, VIEWPORT_SIZE.y / 1080.0) / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	// Enemies wear a line twice as bold as the scenery.
	vec2 w = px * 1.9;
	bool bold = foe(uv) || foe(uv + w) || foe(uv - w) || foe(uv + vec2(w.x, -w.y)) || foe(uv + vec2(-w.x, w.y));
	if (bold) px = w;
	float c = lin(uv, INV_PROJECTION_MATRIX);
	vec2 o1 = vec2(px.x, px.y), o2 = vec2(px.x, -px.y);
	float a1 = lin(uv + o1, INV_PROJECTION_MATRIX), a2 = lin(uv - o1, INV_PROJECTION_MATRIX);
	float b1 = lin(uv + o2, INV_PROJECTION_MATRIX), b2 = lin(uv - o2, INV_PROJECTION_MATRIX);
	// The second derivative ignores flat ground seen at a grazing angle.
	float curv = max(abs(a1 + a2 - 2.0 * c), abs(b1 + b2 - 2.0 * c)) / c;
	float ink = smoothstep(0.035, 0.1, curv);
	vec3 n1 = nrm(uv + o1), n2 = nrm(uv - o1), n3 = nrm(uv + o2), n4 = nrm(uv - o2);
	float dn = max(1.0 - dot(n1, n2), 1.0 - dot(n3, n4));
	ink = max(ink, smoothstep(0.55, 1.1, dn) * 0.55 * (1.0 - smoothstep(10.0, 28.0, c)));
	ALBEDO = vec3(0.022, 0.014, 0.036);
	// Far lines thin out, or a distant crowd turns into a black mass.
	ALPHA = ink * (bold ? mix(1.0, 0.6, smoothstep(10.0, 45.0, c)) : mix(0.72, 0.22, smoothstep(6.0, 40.0, c))) * (1.0 - smoothstep(60.0, 220.0, c) * 0.8);
}
