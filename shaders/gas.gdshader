shader_type spatial;
// Toxic clouds: soft puffs that swell, drift and thin out. INSTANCE_CUSTOM = time left, seed.
render_mode cull_back, depth_draw_never, shadows_disabled, specular_disabled;
varying flat float v_left;

void vertex() {
	float t = TIME * 0.9 + INSTANCE_CUSTOM.y * 40.0 + float(VERTEX_ID / 117) * 1.7;
	VERTEX *= 0.92 + 0.1 * sin(t * 1.7);
	VERTEX.y += 0.05 * sin(t);
	v_left = INSTANCE_CUSTOM.x;
}
void fragment() {
	float near = -VERTEX.z;
	float face = max(dot(NORMAL, VIEW), 0.0);
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.18;
	ROUGHNESS = 1.0;
	// Never blinds the player: fades out close to the camera.
	ALPHA = smoothstep(0.15, 0.9, face) * 0.34 * clamp(v_left, 0.0, 1.0) * smoothstep(1.5, 6.0, near);
	ALPHA *= mix(1.0, 0.4, smoothstep(8.0, 32.0, near)); // far clouds pile up on screen: they must not hide the horde
}
