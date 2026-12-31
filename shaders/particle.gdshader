shader_type spatial;
// Sparks, dust and drops of blood. The instance's scale is its size; INSTANCE_CUSTOM.xyz stretches it along a direction.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform int kind = 0;
varying float v_near;
varying flat float v_seed;

float h2(vec2 p) {
	uvec2 u = uvec2(ivec2(p)) * uvec2(1597334677u, 3812015801u);
	return float((u.x ^ u.y) * 1597334677u >> 8u) / 16777216.0;
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 along = mat3(VIEW_MATRIX) * INSTANCE_CUSTOM.xyz;
	vec2 q = VERTEX.xy * size;
	vec3 p = c + vec3(q, 0.0);
	if (kind != 1) {
		vec2 d = along.xy + vec2(1e-4, 0.0);
		vec2 u = normalize(d);
		p = c + vec3(vec2(-u.y, u.x) * q.x, 0.0) + along * (kind == 0 ? VERTEX.y : VERTEX.y * 0.5) + (kind == 2 ? vec3(u * q.y, 0.0) : vec3(0.0));
	}
	v_near = -c.z;
	v_seed = float(INSTANCE_ID) * 7.0;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (kind == 2) {
		float r = length(q * vec2(1.0, 0.9));
		ALBEDO = COLOR.rgb * mix(0.55, 1.15, smoothstep(0.9, 0.2, r));
		ALPHA = (1.0 - smoothstep(0.8, 1.0, r)) * smoothstep(0.35, 0.9, v_near) * smoothstep(0.0, 0.25, COLOR.a);
	} else if (kind == 0) {
		float a = (1.0 - abs(q.x)) * (1.0 - q.y * q.y);
		ALBEDO = COLOR.rgb * (1.2 + 1.6 * smoothstep(0.4, 0.9, a));
		ALPHA = smoothstep(0.0, 0.45, a) * COLOR.a * smoothstep(0.4, 1.2, v_near);
	} else {
		vec2 g = q + v_seed; // a torn puff rather than a disc
		float n = noise(g * 2.2 + TIME * 0.5) * 0.6 + noise(g * 5.5 - TIME * 0.4) * 0.28 + noise(g * 14.0) * 0.12;
		float r = length(q) + (0.5 - n) * 0.9;
		ALBEDO = COLOR.rgb * mix(0.8, 1.12, smoothstep(0.6, -0.6, q.y)) * (0.8 + 0.4 * n);
		ALPHA = (1.0 - smoothstep(0.3, 0.85, r)) * (1.0 - smoothstep(0.8, 1.0, length(q))) * COLOR.a * smoothstep(0.8, 3.0, v_near);
	}
}
