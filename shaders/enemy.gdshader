shader_type spatial;
// Poses the horde in the vertex shader, from a 14-bone skeleton (see tools/sculpt/creatures.gd).
// CUSTOM0 = two bones, weight of the second, ambient occlusion.
// INSTANCE_CUSTOM = walk phase, state + progress, flash + status bits (burning 1, cold 2, blessed 4,
// wounds 8 x 0..7, electrified 64), seed (written by the compute shader).
render_mode cull_back;
#define CRISP
#include "cel.gdshaderinc"
#include "terrain.gdshaderinc"

uniform int pose = 0; // 0 chop, 1 thrust, 3 cast, 4 two-hand slam, 5 zombie, 6 shield, 8 bomb, 9 bloat
uniform float model_height = 1.8;
uniform vec3 joints[14];
uniform vec4 blood : source_color = vec4(0.45, 0.03, 0.03, 1.0);
uniform bool bony = false; // cracks and splinters rather than blood

varying flat vec4 v_state; // state, progress, flash, status bits
varying flat float v_seed;
varying float v_ao;
varying float v_up;

mat3 rot_x(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 rot_y(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 rot_z(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

struct Pose {
	vec4 body;  // lean, twist, hip drop, head pitch
	vec4 left;  // arm raise, spread, elbow, turn inwards
	vec4 right;
	vec4 legs;  // left thigh, left knee, right thigh, right knee
	vec4 loose; // ears, cape, skirt, head roll
};

void turn(mat3 m, vec3 at, inout vec3 v, inout vec3 n) { v = m * (v - at) + at; n = m * n; }

void apply(int b, Pose p, inout vec3 v, inout vec3 n) {
	if (b >= 7 && b <= 10) {
		bool l = b < 9;
		int hip = l ? 7 : 9;
		if (b == hip + 1) turn(rot_x(-(l ? p.legs.y : p.legs.w)), joints[hip + 1], v, n);
		turn(rot_x(l ? p.legs.x : p.legs.z), joints[hip], v, n);
		return;
	}
	if (b >= 3 && b <= 6) {
		bool l = b < 5;
		float s = l ? -1.0 : 1.0;
		vec4 a = l ? p.left : p.right;
		int top = l ? 3 : 5;
		vec3 up = joints[top];
		vec3 arm = joints[top + 1] - up;
		mat3 undo = rot_z(-atan(arm.x, -arm.y));
		v = undo * (v - up);
		n = undo * n;
		if (b == top + 1) turn(rot_x(a.z), vec3(0.0, -length(arm), 0.0), v, n);
		mat3 m = rot_y(a.w * s) * rot_z(a.y * s) * rot_x(a.x);
		v = m * v + up;
		n = m * n;
	}
	if (b == 11) turn(rot_z(p.loose.x * sign(v.x)) * rot_x(p.loose.x * 0.5), joints[11], v, n);
	if (b == 2 || b == 11) turn(rot_z(p.loose.w) * rot_x(p.body.w), joints[2], v, n);
	if (b == 12) turn(rot_x(p.loose.y), joints[12], v, n);
	if (b == 13) turn(rot_x(p.loose.z), joints[13], v, n);
	if (b != 0 && b != 13) turn(rot_y(p.body.y) * rot_x(p.body.x), joints[1], v, n);
}

void vertex() {
	int st = int(floor(INSTANCE_CUSTOM.y));
	float pr = fract(INSTANCE_CUSTOM.y);
	float ph = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.w;
	float flash = fract(INSTANCE_CUSTOM.z);
	v_state = vec4(float(st), pr, flash, floor(INSTANCE_CUSTOM.z));
	v_seed = seed;
	v_ao = CUSTOM0.w;
	v_wp = VERTEX;

	float t = TIME + seed * 20.0;
	float moving = st == 2 || st == 5 || st == 6 ? 1.0 : st == 1 ? 0.0 : 0.15;
	float run = st == 5 ? 1.35 : 1.0;
	float walk = sin(ph), lift = cos(ph);
	float breath = sin(t * 2.2) * (1.0 - moving * 0.6);
	Pose p;
	// Knees fold as the leg comes forward.
	p.legs = vec4(walk * 0.75 * run, max(lift, 0.0) * 1.15 + 0.1, -walk * 0.75 * run, max(-lift, 0.0) * 1.15 + 0.1) * moving + vec4(0.06, 0.1, -0.04, 0.1) * (1.0 - moving);
	p.body = vec4(-0.1 * moving * run + breath * 0.02, walk * 0.16 * moving, 0.0, breath * 0.03 + 0.06);
	p.left = vec4(0.25 - walk * 0.45 * moving, 0.25, 0.75, 0.0);
	p.right = vec4(0.2 + walk * 0.3 * moving, 0.2, 1.15, 0.0);
	p.loose = vec4(sin(ph * 2.0 + 1.0) * 0.16 * moving + sin(t * 1.7) * 0.05, 0.12 + 0.25 * moving + sin(ph * 2.0) * 0.1 * moving + sin(t * 1.3) * 0.04, 0.08 * moving * lift, sin(ph) * 0.07 * moving);
	float lunge = 0.0;
	float hop = abs(walk) * 0.045 * moving;
	float squash = 0.0;

	// Wind-up, blow, recovery
	float u = st == 3 ? 1.0 - pow(1.0 - min(pr * 1.25, 1.0), 3.0) : 0.0;
	float hit = 1.0 - smoothstep(0.55, 1.0, pr);
	float snap = 1.0 - pow(1.0 - min(pr * 4.0, 1.0), 3.0);
	bool blow = st == 4;
	if (pose == 0 || pose == 6) {
		vec4 high = vec4(2.5, 0.35, 1.35, 0.0), low = vec4(0.55, 0.1, 0.1, 0.5);
		if (st == 3) { p.right = mix(p.right, high, u); p.body.xy = mix(p.body.xy, vec2(0.18, -0.45), u); p.left.x -= u * 0.5; }
		if (blow) { p.right = mix(p.right, mix(high, low, snap), hit); p.body.xy = mix(p.body.xy, mix(vec2(0.18, -0.45), vec2(-0.45, 0.5), snap), hit); lunge = 0.12 * snap * hit; }
	}
	if (pose == 1) {
		vec4 back = vec4(-0.95, 0.3, 1.15, 0.0), out_ = vec4(0.62, 0.0, -0.05, 0.35);
		if (st == 3) { p.right = mix(p.right, back, u); p.body.xy = mix(p.body.xy, vec2(-0.12, -0.6), u); p.left = mix(p.left, vec4(1.0, 0.1, 0.9, 0.2), u); squash = 0.1 * u; }
		if (blow) { p.right = mix(p.right, mix(back, out_, snap), hit); p.body.xy = mix(p.body.xy, vec2(-0.42, 0.55), snap * hit); lunge = 0.26 * snap * hit; p.legs = mix(p.legs, vec4(0.8, 0.7, -0.6, 0.15), snap * hit); }
		if (st == 5) { p.right = vec4(1.6, 0.2, 0.7, 0.0); p.left = vec4(1.6, 0.2, 0.7, 0.0); p.legs = vec4(-0.5, 0.9, -0.8, 0.7); }
	}
	if (pose == 3) {
		p.right = vec4(0.75 + sin(ph) * 0.1, 0.25, 0.85, 0.0);
		if (st == 3) { p.right = mix(p.right, vec4(2.4, 0.3, 0.2, 0.0), u); p.left = mix(p.left, vec4(2.3, 0.6, 0.3, 0.0), u); p.body.x = 0.22 * u; p.body.w -= 0.4 * u; hop = 0.05 * u * (0.5 + 0.5 * sin(t * 18.0)); }
		if (blow) { p.right = mix(p.right, vec4(1.2, 0.2, 0.0, 0.0), hit); p.left = mix(p.left, vec4(1.3, 0.8, 0.0, 0.0), hit); }
	}
	if (pose == 4) {
		vec4 high = vec4(2.75, 0.1, 0.75, -0.15), low = vec4(0.45, 0.0, 0.05, 0.25);
		if (st == 3) { p.right = mix(p.right, high, u); p.left = mix(p.left, high, u); p.body.x = mix(p.body.x, 0.32, u); p.body.y *= 1.0 - u; squash = -0.05 * u; }
		if (blow) { p.right = mix(p.right, mix(high, low, snap), hit); p.left = mix(p.left, mix(high, low, snap), hit); p.body.x = mix(p.body.x, mix(0.32, -0.75, snap), hit); p.legs = mix(p.legs, vec4(0.55, 0.9, 0.35, 0.8), snap * hit); squash = 0.12 * hit * (1.0 - smoothstep(0.0, 0.35, pr)); lunge = 0.08 * hit; }
		if (st == 6) { p.right = vec4(0.4, 1.0, 0.9, 0.0); p.left = p.right; p.body.x = 0.28; p.body.w = -0.45; }
		if (st == 5) { p.right.xz = vec2(1.9, 1.2); p.left.xz = vec2(1.9, 1.2); p.body.x = -0.5; }
	}
	if (pose == 5) {
		p.right = vec4(1.35 + sin(t * 2.0) * 0.13, 0.05, 0.3 + sin(t * 1.3) * 0.2, 0.12);
		p.left = vec4(1.15 + sin(t * 2.3) * 0.13, 0.05, 0.5 + sin(t * 1.7) * 0.2, 0.12);
		p.body.x = -0.2 + sin(ph * 0.5) * 0.06; p.body.y = sin(ph * 0.5) * 0.22;
		p.loose.w = 0.22 * sin(seed * 40.0) + sin(ph * 0.5) * 0.16;
		p.legs.xz *= 0.75;
		if (st == 3) { p.right.x += u * 0.9; p.left.x += u * 0.9; p.body.x = mix(p.body.x, 0.2, u); }
		if (blow) { p.right = mix(p.right, vec4(1.0, 0.0, 0.5, 0.5), snap * hit); p.left = mix(p.left, vec4(1.0, 0.0, 0.5, 0.5), snap * hit); p.body.x = mix(p.body.x, -0.5, snap * hit); p.body.w = 0.3 * hit; lunge = 0.1 * snap * hit; }
		if (st == 5) { p.right.x = 1.9; p.left.x = 1.9; p.body.x = -0.65; p.body.w = 0.5; }
	}
	if (pose == 6) {
		float guard = st == 8 ? 0.0 : 1.0;
		p.left = mix(p.left, vec4(0.25, 0.1, 1.35, 0.35), guard);
		if (st == 3) p.body.x = mix(p.body.x, 0.1, u);
		if (st == 5) { p.left = vec4(0.6, 0.0, 1.0, 0.3); p.body.xy = vec2(-0.5, 0.35); }
	}
	if (pose == 8) { p.right = vec4(0.75, 0.12, 0.85, 0.62); p.left = p.right; p.body.x = 0.08; p.body.y *= 0.5; }
	if (pose == 9) { p.right = vec4(0.2 + walk * 0.2, 0.75, 0.6, 0.0); p.left = vec4(0.2 - walk * 0.2, 0.75, 0.6, 0.0); p.body.x = 0.06; p.loose.w = walk * 0.14; hop *= 0.6; }
	if (pose == 0 && st == 5) p.body.x = -0.75; // the ram lowers its horns
	if (st == 5) lunge = max(lunge, 0.0);
	if (st == 8) { p.body.x = 0.12 + sin(t * 3.0) * 0.1; p.body.y = sin(t * 2.1) * 0.3; p.loose.w = sin(t * 3.4) * 0.35; p.right.xz = vec2(0.1, 0.2); p.left.xz = vec2(0.1, 0.2); }
	p.body.x += flash * 0.3; // knocked back by the blow
	p.body.w -= flash * 0.4;
	squash += flash * 0.07;

	int ba = int(CUSTOM0.x * 31.875 + 0.5), bb = int(CUSTOM0.y * 31.875 + 0.5);
	vec3 v0 = VERTEX, n0 = NORMAL;
	apply(ba, p, v0, n0);
	if (CUSTOM0.z > 0.01) {
		vec3 v1 = VERTEX, n1 = NORMAL;
		apply(bb, p, v1, n1);
		v0 = mix(v0, v1, CUSTOM0.z);
		n0 = mix(n0, n1, CUSTOM0.z);
	}
	VERTEX = v0;
	NORMAL = normalize(n0);
	// Breathing
	if (ba == 1 || ba == 0) VERTEX.xz *= 1.0 + breath * 0.016;
	VERTEX.y += hop * model_height;
	VERTEX.z -= lunge * model_height;

	// Belly swelling before a blast or an inhale
	if (((pose == 8 || pose == 9) && st == 3) || (pose == 4 && st == 6)) {
		float k = pr * 0.4 + sin(pr * 50.0) * 0.05;
		VERTEX *= vec3(1.0 + k, 1.0 + k * 0.4, 1.0 + k);
	}
	// Stretch in the air, squash on impact; hitboxes live on the GPU and never change.
	float air = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y - ground((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz);
	squash -= clamp(air * 0.14, 0.0, 0.16);
	float tall = (1.0 - squash) * (0.94 + 0.12 * fract(seed * 7.3));
	VERTEX *= vec3(1.0 / sqrt(1.0 - squash), tall, 1.0 / sqrt(1.0 - squash));

	if (st == 1) VERTEX.y -= (1.0 - smoothstep(0.0, 1.0, pr)) * model_height * 1.1;
	if (st == 7 || st == 9) { // topple backwards; the dead also shrink away, a revenant gets back up
		float fall = st == 7 ? smoothstep(0.0, 0.35, pr) : 1.0 - smoothstep(0.7, 0.98, pr);
		mat3 m = rot_z((seed - 0.5) * 0.6 * fall) * rot_x(fall * 1.5);
		VERTEX = m * VERTEX;
		NORMAL = m * NORMAL;
		VERTEX.y += fall * 0.16 * model_height + (st == 7 ? sin(min(pr / 0.35, 1.0) * PI) * 0.22 * model_height : 0.0);
		if (st == 7) VERTEX *= 1.0 - smoothstep(0.55, 1.0, pr);
	}
	v_vd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	v_up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

void fragment() {
	// Whatever still gets in the camera's face dissolves instead of filling the screen.
	if (v_vd < 1.1) {
		vec2 px = mod(floor(FRAGCOORD.xy), 2.0);
		if (v_vd < 0.75 || px.x + px.y != 1.0) discard;
	}
	bool metal = COLOR.a < 0.85;
	vec3 c = COLOR.rgb * (0.94 + 0.2 * v_seed);
	c = max(mix(vec3(dot(c, vec3(0.35, 0.5, 0.15))), c, 1.22), vec3(0.0)); // brighter than the world around
	int bits = int(v_state.w + 0.5);
	// Wounds open as life goes down, somewhere else on each one: gashes, then stains that run down.
	float hurt = v_state.x == 7.0 ? 1.0 : float((bits >> 3) & 7) / 7.0;
	float wet = 0.0;
	if (hurt > 0.0) {
		vec3 q = v_wp / model_height + v_seed * 17.0;
		float jag = (cel_noise(q * 34.0) - 0.5) * 0.09;
		float cut = abs(cel_noise(vec3(q.x * 9.0 + q.y * 7.0, q.y * 11.0 - q.x * 5.0, q.z * 8.0)) - 0.5 + jag * 0.5);
		float where = cel_noise(q * 5.0 + 30.0);
		float open_ = smoothstep(1.0 - hurt * 0.75, 1.06 - hurt * 0.75, where + 0.18);
		float gash = (1.0 - smoothstep(0.02 + 0.045 * hurt, 0.035 + 0.055 * hurt, cut)) * open_;
		float stain = smoothstep(0.80 - hurt * 0.27, 0.86 - hurt * 0.27, cel_noise(q * vec3(13.0, 4.5, 13.0) + 8.0) * 0.72 + cel_noise(q * vec3(31.0, 12.0, 31.0)) * 0.28);
		if (bony) {
			c = mix(c, c * vec3(0.55, 0.48, 0.42), stain * 0.6);
			gash = (1.0 - smoothstep(0.045 + 0.05 * hurt, 0.055 + 0.06 * hurt, cut)) * open_;
			c = mix(c, vec3(0.05, 0.035, 0.04), gash);
		} else {
			c = mix(c, blood.rgb * (metal ? 0.8 : 1.0), stain * 0.88);
			c = mix(c, mix(blood.rgb * 0.32, blood.rgb * 1.9 + 0.03, smoothstep(0.02, 0.0, cut)), gash);
			wet = max(stain, gash);
		}
	}
	// Every status keeps the colours of the creature: frost settles on what faces up, a shaman lights the edges.
	float rime = (bits & 2) != 0 ? smoothstep(0.35, 0.75, v_up * 0.55 + cel_noise(v_wp * 11.0) * 0.5 + cel_noise(v_wp * 37.0) * 0.2) : 0.0;
	c = mix(c, vec3(0.80, 0.86, 0.88), rime * 0.8);
	// On fire: flames climb from the feet, embers glow in thin cracks, the rest keeps its colour.
	float lick = 0.0, crack = 0.0;
	if ((bits & 1) != 0) {
		float n = cel_noise(v_wp * vec3(9.0, 4.5, 9.0) - vec3(0.0, TIME * 3.4, 0.0)) * 0.65 + cel_noise(v_wp * vec3(21.0, 11.0, 21.0) - vec3(0.0, TIME * 6.0, 0.0)) * 0.35;
		lick = smoothstep(0.0, 0.22, n - 0.34 - v_wp.y / model_height * 0.62);
		crack = (1.0 - smoothstep(0.0, 0.055, abs(cel_noise(v_wp * 9.0 + 4.0) - 0.5))) * smoothstep(0.52, 0.7, cel_noise(v_wp * 3.0 + vec3(0.0, TIME * 0.8, 0.0)));
		c *= mix(vec3(0.80, 0.72, 0.68), vec3(0.35, 0.2, 0.15), max(lick, crack * 0.8));
	}
	if ((pose == 8 || pose == 9) && v_state.x == 3.0) c = mix(c, vec3(1.0, 0.1, 0.05), smoothstep(-0.2, 0.2, sin(v_state.y * 40.0)) * 0.7);
	ALBEDO = painted(c, v_up + (v_wp.y / model_height - 0.55) * 0.7, v_ao, 26.0);
	ROUGHNESS = metal || wet > 0.6 ? 0.2 : 0.8; // these two values tell ink.gdshader that this is an enemy
	float edge = rim_light(NORMAL, VIEW, v_up).b;
	edge = smoothstep(0.045, 0.07, edge) * 0.24; // a hard line of light
	EMISSION = edge * vec3(0.72, 0.70, 0.78) * (0.2 + c * 1.5) + ALBEDO * 0.07; // nearly white, or green and brown skins turn blue
	if ((bits & 1) != 0) EMISSION += mix(vec3(0.85, 0.13, 0.01), vec3(0.95, 0.38, 0.05), lick * lick) * lick * 0.85 + vec3(1.0, 0.36, 0.05) * (crack * 0.9 + smoothstep(0.02, 0.3, edge) * 0.5);
	if ((bits & 4) != 0) EMISSION += vec3(0.25, 0.9, 0.15) * smoothstep(0.02, 0.3, edge) * (0.45 + 0.2 * sin(TIME * 5.0));
	if ((bits & 64) != 0) { // lightning crawls over the body
		float zip = abs(cel_noise(v_wp * 7.0 + floor(TIME * 22.0) * 13.0) - 0.5);
		EMISSION += vec3(1.0, 0.82, 0.3) * (1.0 - smoothstep(0.0, 0.045, zip)) * 1.7 + vec3(0.9, 0.7, 0.2) * edge;
	}
	if (COLOR.a < 0.35) EMISSION = COLOR.rgb * 2.2;
	EMISSION += vec3(1.0, 0.9, 0.75) * smoothstep(0.05, 1.0, v_state.z) * mix(0.12, 0.5, smoothstep(1.5, 7.0, v_vd)); // gentle up close, or a crowd turns the screen white
}
