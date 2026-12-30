shader_type spatial;
// Sparks and dust. The instance's scale is its size; INSTANCE_CUSTOM.xyz stretches it along a direction.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform bool spark = true;
varying float v_near;

void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 along = mat3(VIEW_MATRIX) * INSTANCE_CUSTOM.xyz;
	vec2 q = VERTEX.xy * size;
	vec3 p = c + vec3(q, 0.0);
	if (spark) {
		vec2 d = along.xy + vec2(1e-4, 0.0);
		vec2 u = normalize(d);
		p = c + vec3(vec2(-u.y, u.x) * q.x, 0.0) + along * (VERTEX.y);
	}
	v_near = -c.z;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (spark) {
		float a = (1.0 - abs(q.x)) * (1.0 - q.y * q.y);
		ALBEDO = COLOR.rgb * (1.2 + 1.6 * smoothstep(0.4, 0.9, a));
		ALPHA = smoothstep(0.0, 0.45, a) * COLOR.a * smoothstep(0.4, 1.2, v_near);
	} else {
		float r = length(q);
		ALBEDO = COLOR.rgb * mix(0.82, 1.1, smoothstep(0.6, -0.6, q.y));
		ALPHA = (1.0 - smoothstep(0.35, 1.0, r)) * COLOR.a * smoothstep(0.8, 3.0, v_near);
	}
}
