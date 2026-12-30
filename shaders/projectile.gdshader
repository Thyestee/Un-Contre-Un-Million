shader_type spatial;
// One mesh holds every projectile; UV2.x says which type each vertex belongs to, UV2.y = 1 marks ground discs.
render_mode cull_disabled, specular_disabled;
#include "cel.gdshaderinc"
#include "terrain.gdshaderinc"
varying flat float v_disc_type;
varying vec2 v_uv;

void vertex() {
	int type = int(INSTANCE_CUSTOM.x + 0.5);
	float extra = INSTANCE_CUSTOM.y;
	v_disc_type = 0.0;
	v_uv = VERTEX.xz;
	if (int(UV2.x + 0.5) != type) {
		VERTEX = vec3(0.0);
	} else if (UV2.y > 0.5) {
		v_disc_type = float(type);
		vec3 o = MODEL_MATRIX[3].xyz;
		vec2 c = type == 3 ? INSTANCE_CUSTOM.zw : o.xz;
		float r = type == 3 ? 4.0 : extra;
		vec2 q = c + VERTEX.xz * r;
		VERTEX = vec3(q.x - o.x, ground(q) + 0.11 - o.y, q.y - o.z);
	} else if (type == 7) {
		float t = TIME * 0.9 + VERTEX.x * 2.0;
		VERTEX *= extra * (0.9 + 0.12 * sin(t * 3.0));
		VERTEX.y = max(VERTEX.y, 0.0);
	} else if (type == 2 || type == 3) {
		float a = TIME * (type == 2 ? 18.0 : 4.0) + INSTANCE_CUSTOM.z;
		float c = cos(a), s = sin(a);
		mat3 m = mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c));
		VERTEX = m * VERTEX;
		NORMAL = m * NORMAL;
	} else if (type == 4 || type == 5) {
		VERTEX *= 1.0 + 0.18 * sin(TIME * 16.0 + VERTEX.y * 8.0);
	}
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	ROUGHNESS = 1.0;
	ALBEDO = COLOR.rgb;
	if (COLOR.a < 0.5) EMISSION = COLOR.rgb * 1.3;
	if (v_disc_type > 0.5) {
		float r = length(v_uv);
		if (r > 1.0) discard;
		if (v_disc_type < 3.5) { // boulder landing warning
			if (r < 0.88 && fract((v_wp.x - v_wp.z) * 1.5) > 0.35) discard;
			ALBEDO = vec3(0.0);
			EMISSION = vec3(1.0, 0.15, 0.03);
		} else {
			float b = sin(v_wp.x * 5.0 + TIME * 2.0) * sin(v_wp.z * 5.0 - TIME * 1.6);
			ALBEDO = r > 0.88 ? vec3(0.12, 0.3, 0.02) : b > 0.45 ? vec3(0.75, 1.0, 0.2) : vec3(0.35, 0.72, 0.05);
			EMISSION = ALBEDO * 0.4;
		}
	} else if (v_disc_type < 0.5 && COLOR.a > 0.2 && COLOR.a < 0.4) { // gas puffs: dithered
		vec2 px = floor(FRAGCOORD.xy);
		if (!FRONT_FACING || v_vd < 3.0 || mod(px.x + px.y, 2.0) > 0.5) discard;
		if (v_vd < 8.0 && mod(px.x, 2.0) > 0.5) discard;
	}
}
