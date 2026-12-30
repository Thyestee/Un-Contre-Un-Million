shader_type spatial;
// Under every enemy: a soft contact shadow or, while it winds up, the zone it is about to strike.
// INSTANCE_CUSTOM = kind (0 shadow, 1 circle, 2 line), progress, strength, half size.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "terrain.gdshaderinc"
varying flat vec4 v_c;
varying vec2 v_uv;
varying vec2 v_ground;

void vertex() {
	v_c = INSTANCE_CUSTOM;
	v_uv = VERTEX.xz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	w.y = ground(w.xz) + (v_c.x > 0.5 ? 0.09 : 0.05);
	v_ground = w.xz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float r = length(v_uv);
	if (v_c.x < 0.5) {
		ALBEDO = vec3(0.035, 0.02, 0.06);
		ALPHA = pow(1.0 - smoothstep(0.1, 1.0, r), 1.4) * 0.8 * v_c.z;
	} else {
		bool line = v_c.x > 1.5;
		float d = line ? abs(v_uv.x) : r;
		float along = line ? v_uv.y * -0.5 + 0.5 : r;
		float size = line ? 1.5 : v_c.w; // metres
		float w = fwidth(d);
		float rim = smoothstep(1.0 - 0.14 / size - w, 1.0 - 0.14 / size, d) * (1.0 - smoothstep(1.0 - w, 1.0, d));
		float inside = 1.0 - smoothstep(1.0 - w, 1.0, d);
		float fill = 1.0 - smoothstep(v_c.y - 0.02, v_c.y + 0.02, along);
		ALBEDO = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.08, 0.03), rim);
		ALPHA = max(rim * 0.95, inside * (0.07 + fill * 0.24));
	}
}
