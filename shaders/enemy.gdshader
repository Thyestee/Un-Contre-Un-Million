shader_type spatial;
// Poses the horde in the vertex shader. CUSTOM0 = joint position + bone index.
// INSTANCE_CUSTOM = walk phase, state + progress, flash + status bits, seed (written by the compute shader).
render_mode cull_back, specular_disabled;
#include "cel.gdshaderinc"
#include "terrain.gdshaderinc"

uniform int pose = 0;       // 0 chop, 1 thrust, 2 bow, 3 cast, 4 two-hand slam, 5 zombie, 6 shield, 7 throw, 8 bomb, 9 bloat
uniform float model_height = 1.8;
uniform float telegraph = 0.0; // radius of the warning circle, negative = length of a warning line
uniform int telegraph_state = 3;

varying flat vec4 v_state; // state, progress, flash, status bits
varying flat float v_seed;
varying vec2 v_disc;
varying flat float v_is_disc;

mat3 rot_x(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 rot_z(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

void vertex() {
	int st = int(floor(INSTANCE_CUSTOM.y));
	float pr = fract(INSTANCE_CUSTOM.y);
	float ph = INSTANCE_CUSTOM.x;
	float fx = INSTANCE_CUSTOM.z;
	v_state = vec4(float(st), pr, fract(fx), floor(fx));
	v_seed = INSTANCE_CUSTOM.w;
	v_is_disc = 0.0;
	v_disc = vec2(0.0);
	int bone = int(CUSTOM0.w + 0.5);
	vec3 piv = CUSTOM0.xyz;
	float sc = length(MODEL_MATRIX[1].xyz);

	if (bone == 6) { // ground disc: blob shadow or attack warning
		v_disc = VERTEX.xz;
		bool warn = telegraph != 0.0 && st == telegraph_state;
		v_is_disc = warn ? 2.0 : 1.0;
		if (warn && telegraph < 0.0) VERTEX = vec3(VERTEX.x * 1.5, 0.0, (VERTEX.z * 0.5 - 0.5) * -telegraph) / max(sc, 0.001);
		else if (warn) VERTEX *= telegraph / max(sc, 0.001);
		else VERTEX *= st == 7 || st == 0 ? 0.0 : 1.0;
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.y += (ground(w.xz) + (warn ? 0.14 : 0.07) - w.y) / max(sc, 0.001);
		NORMAL = vec3(0.0, 1.0, 0.0);
	} else {
		float walk = sin(ph);
		float swing = st == 2 || st == 5 || st == 6 ? 0.65 : 0.12;
		float ra = 0.35, la = 0.15, side = 0.12, lean = 0.0;
		float up = 0.0; // 0 = rest, 1 = fully wound up
		if (st == 3) up = smoothstep(0.0, 0.6, pr);
		if (st == 4) up = 1.0 - smoothstep(0.0, 0.3, pr);
		ra += -walk * swing * 0.7;
		la += walk * swing * 0.7;
		if (pose == 0 || pose == 6) { ra = mix(ra, st == 4 ? 0.2 : ra, 1.0); ra += up * 2.4; lean = st == 4 ? -0.35 * (1.0 - pr) : 0.12 * up; }
		if (pose == 1) { ra += st == 4 ? 1.3 * (1.0 - pr) : -up * 1.1; lean = st == 4 ? -0.3 * (1.0 - pr) : 0.0; }
		if (pose == 2) { ra = mix(ra, 1.5, up); la = mix(la, 1.5, max(up, 0.4)); }
		if (pose == 3) { ra += up * 2.0; la += up * 2.0; }
		if (pose == 4) { ra += up * 2.6; la += up * 2.6; lean = st == 4 ? -0.6 * (1.0 - pr) : 0.25 * up; }
		if (pose == 5) { ra = 1.35 + sin(TIME * 2.0 + v_seed * 9.0) * 0.15 + up * 0.7; la = 1.25 + sin(TIME * 2.3 + v_seed * 5.0) * 0.15 + up * 0.7; lean = -0.12; }
		if (pose == 6) la = 1.35 + (st == 5 ? 0.2 : 0.0) - (st == 8 ? 1.1 : 0.0);
		if (pose == 7) { ra += up * 2.7; lean = 0.2 * up; }
		if (pose == 8) { ra = 2.7; la = 2.7; }
		if (pose == 9) { side = 0.7; }
		if (st == 5) lean = -0.45;
		if (st == 6) lean = pose == 4 ? 0.3 : lean;

		if (bone == 1) {
			VERTEX = rot_z(sin(ph * 0.5) * 0.08 + (st == 8 ? sin(TIME * 9.0) * 0.4 : 0.0)) * (VERTEX - piv) + piv;
		} else if (bone == 2) {
			mat3 m = rot_z(-side) * rot_x(la); VERTEX = m * (VERTEX - piv) + piv; NORMAL = m * NORMAL;
		} else if (bone == 3) {
			mat3 m = rot_z(side) * rot_x(ra); VERTEX = m * (VERTEX - piv) + piv; NORMAL = m * NORMAL;
		} else if (bone == 4 || bone == 5) {
			mat3 m = rot_x((bone == 4 ? walk : -walk) * swing); VERTEX = m * (VERTEX - piv) + piv; NORMAL = m * NORMAL;
		}
		if (bone < 4) {
			mat3 m = rot_x(lean); VERTEX = m * (VERTEX - vec3(0.0, model_height * 0.4, 0.0)) + vec3(0.0, model_height * 0.4, 0.0); NORMAL = m * NORMAL;
			VERTEX.y += abs(walk) * 0.05 * model_height * swing;
		}
		// Fuse / gas swelling right before blowing up, belly swelling for the Glouton's inhale.
		if (((pose == 8 || pose == 9) && st == 3) || (pose == 4 && st == 6 && telegraph > 0.0)) {
			float k = 1.0 + pr * 0.45 + sin(pr * 50.0) * 0.06;
			VERTEX *= vec3(k, 1.0 + (k - 1.0) * 0.4, k);
		}
		if (st == 1) VERTEX.y -= (1.0 - smoothstep(0.0, 1.0, pr)) * model_height * 1.1;
		if (st == 7 || st == 9) { // topple backwards; the dead also shrink away, a revenant gets back up
			float fall = st == 7 ? smoothstep(0.0, 0.35, pr) : 1.0 - smoothstep(0.7, 0.98, pr);
			mat3 m = rot_x(fall * 1.5); VERTEX = m * VERTEX; NORMAL = m * NORMAL;
			VERTEX.y += fall * 0.18 * model_height;
			if (st == 7) VERTEX *= 1.0 - smoothstep(0.55, 1.0, pr);
		}
		if (st == 8) VERTEX.x += sin(TIME * 6.0) * 0.06 * VERTEX.y;
	}
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	ROUGHNESS = 1.0;
	// Whatever still gets in the camera's face dissolves instead of filling the screen.
	if (v_is_disc < 0.5 && v_vd < 1.1) {
		vec2 px = mod(floor(FRAGCOORD.xy), 2.0);
		if (v_vd < 0.75 || px.x + px.y != 1.0) discard;
	}
	if (v_is_disc > 1.5) {
		float r = telegraph > 0.0 ? length(v_disc) : abs(v_disc.x);
		float fill = telegraph > 0.0 ? length(v_disc) : v_disc.y * -0.5 + 0.5;
		bool line = r > 0.9;
		float stripe = step(0.5, fract((v_wp.x + v_wp.z) * 1.6));
		if (telegraph > 0.0 && r > 1.0) discard;
		// Small zones only show their rim: filled in, a rank of knights would hide the ground.
		if (!line && (abs(telegraph) < 4.0 || !(fill < v_state.y && stripe > 0.5))) discard;
		ALBEDO = vec3(0.0);
		EMISSION = line ? vec3(1.0, 0.12, 0.03) : vec3(1.0, 0.42, 0.05);
	} else if (v_is_disc > 0.5) {
		vec2 px = floor(FRAGCOORD.xy);
		if (length(v_disc) > 1.0 || mod(px.x + px.y, 2.0) > 0.5) discard;
		ALBEDO = vec3(0.02, 0.03, 0.02);
	} else {
		vec3 c = COLOR.rgb * (0.82 + 0.36 * v_seed);
		int bits = int(v_state.w + 0.5);
		if ((bits & 2) != 0) c = mix(c, vec3(0.25, 0.65, 1.0), 0.6);
		if ((bits & 1) != 0) c = mix(c, vec3(1.0, 0.3, 0.02), 0.35 + 0.25 * sin(TIME * 14.0 + v_wp.y * 9.0));
		if ((bits & 4) != 0) c = mix(c, vec3(0.3, 1.0, 0.3), 0.3);
		if ((pose == 8 || pose == 9) && v_state.x == 3.0) c = mix(c, vec3(1.0, 0.1, 0.05), step(0.0, sin(v_state.y * 40.0)) * 0.7);
		ALBEDO = c;
		if (COLOR.a < 0.5) EMISSION = COLOR.rgb * 1.6;
		if (v_state.z > 0.05) EMISSION = vec3(v_state.z * 0.8);
		// Bright rim, so silhouettes stay readable inside the crowd.
		float rim = smoothstep(0.62, 0.68, 1.0 - max(dot(NORMAL, VIEW), 0.0));
		ALBEDO += rim * 0.12;
	}
}
