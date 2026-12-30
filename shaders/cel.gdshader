shader_type spatial;
// Static scenery: vertex colours, optional wind. COLOR.a below 0.5 means "glows".
render_mode cull_disabled, specular_disabled;
#include "cel.gdshaderinc"
uniform float wind = 0.0; // also lights the mesh from above, for grass
uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (wind > 0.0) {
		NORMAL = vec3(0.0, 1.0, 0.0);
		float k = max(VERTEX.y, 0.0) * wind;
		VERTEX.x += sin(TIME * 1.8 + v_wp.x * 0.5 + v_wp.z * 0.3) * k;
		VERTEX.z += cos(TIME * 1.4 + v_wp.z * 0.5) * k * 0.6;
	}
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	if (!FRONT_FACING && wind <= 0.0) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb * tint.rgb;
	if (COLOR.a < 0.5) EMISSION = ALBEDO * 1.4;
	ROUGHNESS = 1.0;
}
