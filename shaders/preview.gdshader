shader_type spatial;
// The zone a technique is about to strike: a disc that hugs the ground.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "terrain.gdshaderinc"
uniform float radius = 5.0;
uniform float recharge = 0.0; // 1 just after use, 0 when ready
varying vec2 v_q;
varying vec2 v_w;
void vertex() {
	v_q = VERTEX.xz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y = ground(w.xz) + 0.13;
	v_w = w.xz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float r = length(v_q);
	float w = fwidth(r) * 1.2;
	float m = r * radius; // metres
	float a = atan(v_q.y, v_q.x) / TAU;
	bool ready = recharge <= 0.0;
	vec3 c = ready ? vec3(0.10, 0.62, 0.95) : vec3(0.95, 0.25, 0.12);
	float rim = smoothstep(1.0 - 0.3 / radius - w, 1.0 - 0.3 / radius, r) * (1.0 - smoothstep(1.0 - w, 1.0, r));
	float in_ = abs(m - (radius - 0.8)) < 0.1 ? step(fract(a * 24.0 + TIME * 0.35), 0.55) : 0.0;
	float pulse = fract(TIME * 0.9);
	float wave = ready ? smoothstep(0.12, 0.0, abs(r - pulse)) * (1.0 - pulse) : 0.0;
	float cross_ = step(min(abs(v_q.x), abs(v_q.y)) * radius, 0.045) * step(m, 0.8);
	float fill = 1.0 - smoothstep(1.0 - w, 1.0, r);
	float clock = !ready && fract(a + 0.75) < 1.0 - recharge ? 0.18 : 0.0;
	ALBEDO = c * (rim > 0.5 || cross_ > 0.5 ? 1.8 : 1.0);
	ALPHA = clamp(fill * (0.24 + clock + wave * 0.35) + rim * 0.95 + in_ * 0.7 + cross_ * 0.9, 0.0, 1.0);
}
