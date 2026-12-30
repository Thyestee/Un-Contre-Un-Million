// Same formula as horde_common.glslinc and Arena.ground().
float ground(vec2 q) {
	float h = 1.1 * sin(q.x * 0.045 + 1.3) * cos(q.y * 0.052) + 0.3 * sin(q.x * 0.11 + q.y * 0.07);
	return h + smoothstep(112.0, 180.0, length(q)) * 26.0;
}
