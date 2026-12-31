shader_type spatial;
// Stains on the ground: a blot with fingers and a few drops around it. Lit like everything else.
// INSTANCE_CUSTOM = time of birth, seed.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "cel.gdshaderinc"
#include "terrain.gdshaderinc"
uniform float now = 0.0;
uniform float life = 30.0;
varying flat vec4 v_c;
varying vec2 v_q;

void vertex() {
	v_c = INSTANCE_CUSTOM;
	v_q = VERTEX.xz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	w.y = ground(w.xz) + 0.035 + 0.02 * v_c.y;
	v_wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	v_vd = -(VIEW_MATRIX * vec4(w, 1.0)).z;
}
void fragment() {
	float age = now - v_c.x;
	float spread = 0.45 + 0.55 * smoothstep(0.0, 0.22, age);
	vec2 q = v_q / spread;
	float r = length(q);
	vec2 d = q / max(r, 1e-3);
	float seed = v_c.y * 91.0;
	float fingers = cel_noise(vec3(d * 2.6, seed)) * 0.7 + cel_noise(vec3(d * 7.0, seed + 5.0)) * 0.4;
	float blot = 0.22 + fingers * 0.55 - r;
	float drops = cel_noise(vec3(q * 5.5, seed + 9.0)) - 0.62 - r * 0.12;
	float m = r < 0.95 ? max(blot, drops) : -1.0;
	float w = fwidth(m) + 0.01;
	float fade = 1.0 - smoothstep(life * 0.75, life, age);
	float dry = smoothstep(2.0, 16.0, age);
	vec3 c = COLOR.rgb * 0.8 * mix(0.9, 0.5, dry);
	c = mix(c * 0.5, c, smoothstep(0.0, 0.1, m)); // darker rim
	c *= 0.85 + 0.3 * cel_noise(v_wp * 24.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.35, 1.0, step(0.4, dry));
	ALPHA = smoothstep(-w, w, m) * fade * 0.92;
}
