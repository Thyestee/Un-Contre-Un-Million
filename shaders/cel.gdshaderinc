// Cel lighting shared by every lit surface: three flat tones, plus ink hatching in the mid tone.
varying vec3 v_wp;
varying float v_vd;

float hatch(vec3 wp, float dist_to_cam) {
	float f = (wp.x + wp.y * 1.3 + wp.z) * 9.0;
	float w = fwidth(f);
	float line = 1.0 - smoothstep(0.16, 0.16 + w * 1.5, abs(fract(f) - 0.5));
	return line * (1.0 - smoothstep(0.25, 0.7, w)) * (1.0 - smoothstep(14.0, 32.0, dist_to_cam));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float tone;
	if (LIGHT_IS_DIRECTIONAL) {
		float shadow = smoothstep(0.4, 0.55, ATTENUATION);
		float mid = smoothstep(0.0, 0.03, ndl);
		float full = smoothstep(0.42, 0.45, ndl);
		tone = (mid * 0.55 + full * 0.45) * shadow;
		tone -= (1.0 - full) * mid * shadow * hatch(v_wp, v_vd) * 0.3;
	} else {
		tone = smoothstep(0.02, 0.05, ATTENUATION * max(ndl + 0.3, 0.0)) * 0.35
			+ smoothstep(0.25, 0.28, ATTENUATION * max(ndl + 0.3, 0.0)) * 0.5;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * tone;
}
