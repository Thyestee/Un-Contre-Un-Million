shader_type spatial;
// First-person weapon: cel shaded, pulled towards the camera so it never clips into the horde.
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "cel.gdshaderinc"
uniform vec4 glow : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float glow_amount = 0.0;
void vertex() {
	v_wp = VERTEX * 1.7;
	v_vd = 1.0;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, 0.85);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = COLOR.rgb;
	float rim = smoothstep(0.55, 0.6, 1.0 - max(dot(NORMAL, VIEW), 0.0));
	if (COLOR.a < 0.5) { c = mix(c, glow.rgb, glow_amount); EMISSION = c * (0.7 + 0.35 * sin(TIME * 3.0)); }
	EMISSION += c * 0.22;
	ALBEDO = c + rim * glow.rgb * glow_amount * 0.35;
	ROUGHNESS = 1.0;
}
