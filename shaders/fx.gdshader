shader_type spatial;
// Cartoon bursts, brighter than white so that they bloom: kind 0 = fireball, 1 = ground ring,
// 2 = sword arc, 3 = streak or lightning.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform int kind = 0;
instance uniform float t = 0.0;
instance uniform vec4 col_a : source_color = vec4(1.0, 0.8, 0.2, 1.0);
instance uniform vec4 col_b : source_color = vec4(1.0, 0.25, 0.05, 1.0);
varying vec3 v_op;

float h3(vec3 p) {
	uvec3 u = uvec3(ivec3(p)) * uvec3(1597334677u, 3812015801u, 2798796415u);
	return float((u.x ^ u.y ^ u.z) * 1597334677u >> 8u) / 16777216.0;
}
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	v_op = VERTEX;
	if (kind == 0) VERTEX *= 0.72 + 0.5 * noise(normalize(VERTEX) * 3.0 + t * 1.5);
}
void fragment() {
	float near = -VERTEX.z;
	if (kind == 0) {
		if (!FRONT_FACING) discard;
		float n = noise(v_op * 3.6 + vec3(0.0, -t * 2.0, 0.0)) * 0.62 + noise(v_op * 8.0 - vec3(0.0, t * 3.0, 0.0)) * 0.26 + noise(v_op * 21.0) * 0.12;
		float vein = 1.0 - smoothstep(0.0, 0.09, abs(noise(v_op * 5.5 + vec3(9.0, -t * 4.0, 0.0)) - 0.5));
		float hole = t * 1.3 - 0.25;
		float body = smoothstep(hole, hole + 0.12, n);
		float face = max(dot(NORMAL, VIEW), 0.0);
		float heat = clamp(n * 1.1 + face * 0.5 - t * 0.9, 0.0, 1.0);
		heat = clamp(heat + vein * 0.22 * (1.0 - t), 0.0, 1.0);
		vec3 smoke = col_b.rgb * 0.16 * (0.6 + 0.8 * noise(v_op * 13.0));
		ALBEDO = mix(smoke, mix(col_b.rgb * 1.5, col_a.rgb * 2.4, smoothstep(0.45, 0.9, heat)), smoothstep(0.1, 0.4, heat));
		// Never fill the screen: see-through up close.
		ALPHA = body * smoothstep(1.8, 7.0, near) * mix(1.0, 0.55, t);
	} else if (kind == 1) {
		float r = length(v_op.xz);
		float inner = mix(0.45, 0.96, t);
		float wob = noise(vec3(normalize(v_op.xz + 1e-4) * 6.0, t)) * 0.14;
		float w = fwidth(r);
		float streak = noise(vec3(normalize(v_op.xz + 1e-4) * 26.0, r * 2.5 - t * 3.0)) * 0.6 + noise(v_op * 17.0) * 0.4;
		float band = smoothstep(inner + wob - 0.12, inner + wob + 0.05, r) * (1.0 - smoothstep(1.0 - w * 2.0, 1.0, r));
		ALBEDO = mix(col_b.rgb, col_a.rgb * 1.4, smoothstep(0.86, 0.97, r));
		ALPHA = band * mix(0.45, 1.15, smoothstep(0.25, 0.7, streak)) * (1.0 - t * t) * smoothstep(0.6, 2.5, near) * 0.9;
	} else if (kind == 2) {
		// UV.x runs along the arc, UV.y from the inner to the outer edge.
		float head = t * 1.7;
		float tail = head - 0.8;
		float w = clamp((UV.x - tail) / 0.8, 0.0, 1.0) * step(UV.x, head);
		float across = abs(UV.y - 0.62) / max(w * 0.4, 0.001);
		float body = (1.0 - smoothstep(0.75, 1.0, across)) * w;
		ALBEDO = mix(col_b.rgb * 1.2, col_a.rgb * 1.7, smoothstep(0.62, 0.84, UV.y));
		float streak = noise(vec3(UV.y * 34.0, UV.x * 3.0, t * 2.0)) * 0.7 + noise(vec3(UV.y * 80.0, UV.x * 7.0, 4.0)) * 0.3;
		ALPHA = body * mix(0.5, 1.2, smoothstep(0.3, 0.65, streak)) * (1.0 - t) * 0.75 * smoothstep(0.7, 2.2, near);
	} else {
		float edge = max(dot(NORMAL, VIEW) * (FRONT_FACING ? 1.0 : -1.0), 0.0);
		ALBEDO = mix(col_b.rgb * 1.6, vec3(2.4), smoothstep(0.35, 0.95, edge) * (1.0 - t));
		ALBEDO *= 0.7 + 0.6 * noise(v_op * vec3(3.0, 3.0, 30.0) + TIME * 30.0);
		ALPHA = smoothstep(0.0, 0.5, edge) * (1.0 - t * t);
	}
}
