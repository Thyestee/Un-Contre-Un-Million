shader_type spatial;
// First-person hands and weapon: pulled towards the camera so they never clip into the horde, with
// a field of view of their own and a key light that always comes from the top left.
render_mode cull_disabled, shadows_disabled;
#define KEY_DIR normalize(vec3(-0.5, 0.72, 0.5))
#include "cel.gdshaderinc"
uniform vec4 glow : source_color = vec4(1.0);
uniform float glow_amount = 0.0;
uniform bool skinned = false;
uniform float zoom = 1.75; // 1 / tan(half the vertical field of view)
varying float v_ao;
varying float v_up;

void vertex() {
	v_wp = VERTEX;
	v_vd = 1.0;
	v_ao = skinned ? CUSTOM0.w : 1.0;
	mat4 p = PROJECTION_MATRIX;
	p[0][0] = zoom * abs(p[0][0] / p[1][1]);
	p[1][1] = zoom * sign(p[1][1]);
	POSITION = p * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, 0.9);
	v_up = (MODELVIEW_NORMAL_MATRIX * NORMAL).y;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = COLOR.rgb;
	ROUGHNESS = COLOR.a < 0.85 ? 0.3 : 1.0;
	EMISSION = rim_light(NORMAL, VIEW, v_up) * (0.5 + c) * 1.25;
	if (COLOR.a < 0.35) {
		c = mix(c, glow.rgb, min(glow_amount * 1.4, 1.0) * step(0.9, min(c.r, min(c.g, c.b)))); // orbs keep the colour of their element
		EMISSION += c * (0.35 + glow_amount * 1.6) * (0.85 + 0.25 * sin(TIME * 3.0));
	}
	ALBEDO = painted(c, v_up, v_ao, 170.0);
	EMISSION += ALBEDO * 0.1;
}
