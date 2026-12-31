shader_type spatial;
// Static scenery and projectiles: vertex colours, optional wind. COLOR.a: 0 glows, 0.7 metal, 0.93 masonry, 1 matte.
render_mode cull_disabled;
#include "cel.gdshaderinc"
uniform float wind = 0.0; // also lights the mesh from above, for grass
uniform float grain = 3.0;
varying float v_up;
varying float v_low;
varying vec3 v_n;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_low = VERTEX.y;
	if (wind > 0.0) {
		NORMAL = vec3(0.0, 1.0, 0.0);
		float k = max(VERTEX.y, 0.0) * wind;
		VERTEX.x += (sin(TIME * 1.8 + v_wp.x * 0.5 + v_wp.z * 0.3) + 0.4 * sin(TIME * 4.3 + v_wp.x * 1.7)) * k;
		VERTEX.z += cos(TIME * 1.4 + v_wp.z * 0.5) * k * 0.6;
	}
	v_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_up = v_n.y;
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	if (!FRONT_FACING && wind <= 0.0) NORMAL = -NORMAL;
	float up = wind > 0.0 ? v_low * 4.0 - 0.7 : v_up; // blades of grass: dark at the root, light at the tip
	vec3 c = COLOR.a > 0.88 && COLOR.a < 0.97 ? masonry(COLOR.rgb, v_n) : COLOR.rgb;
	// Worn matter: blotches, coarse grain and scratches.
	float mid = 1.0 - smoothstep(14.0, 45.0, v_vd);
	if (mid > 0.0 && wind <= 0.0) {
		float g = cel_noise(v_wp * 1.7) * 0.35 + cel_noise(v_wp * 6.5) * 0.35 + cel_noise(v_wp * 21.0) * 0.3;
		c *= 1.0 + (g - 0.5) * 0.7 * mid;
	}
	// The scenery steps back so that enemies stand out.
	c = mix(vec3(dot(c, vec3(0.35, 0.5, 0.15))), c, 0.78);
	ALBEDO = painted(c, up, 1.0, grain);
	ROUGHNESS = COLOR.a < 0.85 ? 0.3 : 1.0;
	if (wind <= 0.0) EMISSION = rim_light(NORMAL, VIEW, v_up) * 0.35 * (1.0 - smoothstep(20.0, 60.0, v_vd));
	if (COLOR.a < 0.35) EMISSION = COLOR.rgb * 1.9;
}
