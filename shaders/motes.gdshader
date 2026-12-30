shader_type spatial;
// Dust floating in the sun, in a box that follows the camera.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
const vec3 BOX = vec3(26.0, 11.0, 26.0);
varying float v_a;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float k = INSTANCE_CUSTOM.x;
	vec3 drift = vec3(TIME * 0.35, sin(TIME * 0.4 + k * 30.0) * 0.5, TIME * 0.2 + sin(TIME * 0.3 + k * 50.0) * 0.6);
	vec3 p = mod(base + drift - CAMERA_POSITION_WORLD + BOX * 0.5, BOX) - BOX * 0.5;
	float near = length(p);
	v_a = smoothstep(1.0, 3.0, near) * (1.0 - smoothstep(7.0, 13.0, near)) * (0.35 + 0.65 * sin(TIME * 0.8 + k * 70.0) * sin(TIME * 0.8 + k * 70.0));
	vec4 c = VIEW_MATRIX * vec4(p + CAMERA_POSITION_WORLD, 1.0);
	c.xy += VERTEX.xy * (0.016 + 0.02 * k);
	POSITION = PROJECTION_MATRIX * c;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(1.0, 0.92, 0.7);
	ALPHA = (1.0 - smoothstep(0.2, 1.0, r)) * 0.6 * v_a;
}
