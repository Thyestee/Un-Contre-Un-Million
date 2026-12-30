shader_type spatial;
// Ribbon behind a projectile: bright at its head (z = 0), gone at its tail (z = 1).
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 color : source_color = vec4(1.0);
varying vec2 v_q;
void vertex() { v_q = vec2(VERTEX.x + VERTEX.y, VERTEX.z); }
void fragment() {
	float w = 1.0 - v_q.y;
	ALBEDO = color.rgb * 1.5;
	ALPHA = w * w * 0.5 * (1.0 - smoothstep(0.5 * w, w + 0.01, abs(v_q.x)));
}
