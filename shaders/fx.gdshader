shader_type spatial;
// Cartoon bursts: kind 0 = blast ball, 1 = ground ring, 2 = slash, 3 = solid glow.
render_mode unshaded, cull_disabled, shadows_disabled;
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
	if (kind == 0) VERTEX *= 0.75 + 0.45 * noise(normalize(VERTEX) * 3.0 + t * 1.5);
}
void fragment() {
	vec3 c = col_a.rgb;
	if (kind == 0) {
		// Never fill the screen: no inside faces, and see-through up close.
		float near = -VERTEX.z;
		vec2 px = mod(floor(FRAGCOORD.xy), 2.0);
		if (!FRONT_FACING || near < 2.5 || (near < 7.0 && px.x + px.y != 1.0)) discard;
		float n = noise(v_op * 4.0 + vec3(0.0, -t * 2.0, 0.0));
		if (n < t * 1.25 - 0.2) discard;
		c = n < t * 1.25 - 0.02 ? vec3(0.06, 0.03, 0.05) : n < 0.35 + t * 0.7 ? col_b.rgb : col_a.rgb;
	} else if (kind == 1) {
		float r = length(v_op.xz);
		float inner = mix(0.35, 0.98, t);
		float wob = noise(vec3(normalize(v_op.xz) * 6.0, t)) * 0.12;
		if (r < inner + wob || r > 1.0) discard;
		c = r > 0.93 ? col_a.rgb : col_b.rgb;
	} else if (kind == 2) {
		// UV.x runs along the arc, UV.y from the inner to the outer edge.
		float head = t * 1.6;
		float tail = head - 0.75;
		if (UV.x > head || UV.x < tail) discard;
		float w = (UV.x - tail) / 0.75;
		if (abs(UV.y - 0.6) > w * 0.42) discard;
		c = UV.y > 0.72 ? col_a.rgb : col_b.rgb;
	} else if (t > 0.6 && mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) > 0.5) {
		discard;
	}
	ALBEDO = c;
}
