#[compute]
#version 450
// The brain of every enemy: spawning, the attack pattern of each class, hits taken
// from the player, separation, and the transform written straight into a MultiMesh.
#include "horde_common.glslinc"
layout(local_size_x = 64) in;
layout(set = 1, binding = 0, std430) restrict writeonly buffer FarBuf { float far[]; };
layout(set = 1, binding = 1, std430) restrict writeonly buffer NearBuf { float near[]; };
layout(set = 1, binding = 2, std430) restrict writeonly buffer DecalBuf { float decal[]; };
layout(push_constant, std430) uniform PC { uint cls; uint offset; uint count; uint near_cap; } pc;

const int CUTTHROAT = 0, BOMBER = 1, SHAMAN = 2, WARRIOR = 3, BERSERKER = 4, SHIELD = 5, BRUTE = 6, RAM = 7,
	GLUTTON = 8, SWORDSMAN = 9, REVENANT = 10, SHAMBLER = 11, RUNNER = 12, BLOATED = 13;
const int DEAD = 0, SPAWN = 1, MOVE = 2, WINDUP = 3, STRIKE = 4, DASH = 5, SPECIAL = 6, DYING = 7, STUN = 8, REVIVE = 9;

#define CLS int(pc.cls)

Enemy E;
ClassDef D;
int st;
float dt, T, dur, dist, spd;
vec2 dir, perp, want;
bool face_player;
vec2 blow; // direction and strength of the last hit
float overkill = 0.0;
bool squeeze = false;
bool walled; // something stands between this one and the player

void go(int next) { st = next; E.s.y = 0.0; }
void rest(float k) { E.s.z = D.b.w * k * (0.75 + 0.5 * rnd()); }

void die(bool counted_pos) {
	atomicAdd(o[O_KILLED], 1u);
	atomicAdd(o[O_KILLS + pc.cls], 1u);
	go(DYING);
	// Thrown by the blow, harder when it was far more than needed.
	float force = (1.0 + 2.2 * rnd()) * (1.0 + min(overkill, 2.0)) * (1.0 - D.c.y * 0.75);
	E.v.xz = E.v.xz * 0.6 + blow * force;
	E.v.y = max(E.v.y, 0.0) * 0.5 + (0.8 + 1.8 * rnd()) * (1.0 + min(overkill, 2.0)) * (1.0 - D.c.y * 0.75);
	float r = rnd();
	E.x.xy = blow;
	E.x.z = overkill > 0.8 && r < 0.6 ? (r < 0.35 ? 3.0 : 2.0) : r < 0.42 ? 0.0 : r < 0.64 ? 1.0 : r < 0.78 ? 2.0 : 4.0;
	if (D.c.y > 0.7) E.x.z = r < 0.5 ? 0.0 : r < 0.8 ? 1.0 : 4.0; // ogres are too heavy to spin
	E.x.w = o[O_SPAWNED + pc.cls] < o[O_TARGET + pc.cls] ? 0.85 : 2.0; // bodies make room for the next ones
	if (counted_pos) hit_event(E.p.xyz + vec3(0.0, D.a.w * 0.5, 0.0), 0.0, 2.0, float(pc.cls));
	if (CLS == BLOATED) { // a dead Gonflé always leaves its gas behind
		spawn_gas(E.p.xyz, 4.0, D.b.x * 0.4, D.c.z * 0.75);
		fx_event(E.p.xyz, D.c.z * 0.75, 3.0);
	}
}

bool melee(float reach, float dmg, uint flags, float push) {
	if (!walled && dist < reach + D.a.z && abs(P.player.y - E.p.y) < D.a.w + 0.6) { hit_player(dmg, flags, dir * push); return true; }
	return false;
}

void slam(float radius, float dmg, float push) {
	fx_event(E.p.xyz, radius, 1.0);
	if (!walled && dist < radius && P.player.y - ground(P.player.xz) < 0.55) hit_player(dmg, 4u, dir * push);
}

// Marches the straight line to the player from wall to wall.
bool wall_between() {
	float r = D.a.z * 0.8, end = dist - max(D.a.z, 0.5) - 0.4, t = 0.0;
	for (int i = 0; i < 20; i++) {
		if (t >= end) return false;
		float s = sdf(E.p.xz + dir * t);
		if (s < r) { if (t > 0.6) return true; s = 0.4; } // leaning on a wall is not being behind it
		t += max(s, 0.4);
	}
	return true;
}

// The way around: three cells down the slope of the distances.
vec2 way() {
	int l = D.a.z > 0.9 ? 1 : 0;
	ivec2 c = cell_of(E.p.xz);
	for (int k = 0; k < 3; k++) {
		ivec2 to = c;
		float best = field[flow_at(c, l)];
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			ivec2 n = clamp(c + ivec2(x, y), ivec2(0), ivec2(GRID - 1));
			float f = field[flow_at(n, l)];
			if (f < best) { best = f; to = n; }
		}
		c = to;
	}
	vec2 d = vec2(c) + 0.5 - 128.0 - E.p.xz;
	return d / max(length(d), 0.01);
}

void keep_range(float lo, float hi, float strafe) {
	if (dist > hi) want = dir * spd;
	else if (dist < lo) want = -dir * spd;
	else want = perp * spd * strafe * (E.s.w > 0.5 ? 1.0 : -1.0);
}

void on_move() {
	if (walled) { // first come into view, then fight
		want = way() * spd;
		face_player = false;
		// Wedged against a wall for too long: squeeze through, walking, for a second or two.
		if (E.x.z > T) squeeze = true;
		else if (distance(E.p.xz, E.x.xy) > 1.2 || E.x.z < T - 20.0) { E.x.xy = E.p.xz; E.x.z = T; }
		else if (T - E.x.z > 6.0) { E.x.z = T + 1.6; squeeze = true; }
		return;
	}
	bool rdy = E.s.z <= 0.0;
	float sd = E.s.w;
	switch (CLS) {
	case CUTTHROAT: // Coupe-jarret: zigzags in, then leaps
		want = dir * spd + perp * sin(T * 3.8 + sd * 40.0) * spd * 0.8;
		if (dist < 5.0 && rdy) go(WINDUP);
		break;
	case BOMBER: // Bombardier: straight at you
		want = dir * spd * (dist < 14.0 ? 1.35 : 1.0);
		if (dist < D.b.y) go(WINDUP);
		break;
	case SHAMAN: // Chaman: hides behind the pack
		keep_range(20.0, D.b.y, 0.4);
		if (dist < 45.0 && rdy) go(WINDUP);
		break;
	case WARRIOR: // Guerrier orc: marches in for a three-hit combo
		want = dir * spd;
		if (dist < D.b.y && rdy) { E.x.z = 0.0; go(WINDUP); }
		break;
	case BERSERKER: { // Berserker: circles, then charges; enraged when hurt
		bool rage = E.v.w < 0.5 * D.a.x * P.mult.x;
		if (rage) spd *= 1.7;
		if (rage || dist > 15.0) want = dir * spd;
		else want = perp * (sd > 0.5 ? spd : -spd) + dir * (dist - 11.0) * 0.4;
		if (rage ? dist < D.b.y && rdy : dist < 14.0 && rdy) go(rage ? WINDUP : DASH);
		break; }
	case SHIELD: // Porte-bouclier: slow wall
		want = dir * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case BRUTE: // Brute
		want = dir * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case RAM: // Bélier: lines up a charge
		want = dir * spd;
		if (dist < D.b.y && rdy) { E.x.xy = dir; go(WINDUP); }
		break;
	case GLUTTON: // Glouton: inhales
		want = dir * spd;
		if (dist < D.b.y && rdy) go(SPECIAL);
		break;
	case SWORDSMAN: { // Épéiste squelette: encircles before thrusting
		float a = sd * 6.2832 + T * 0.35;
		vec2 to = P.player.xz + vec2(cos(a), sin(a)) * 5.5 - E.p.xz;
		want = (rdy ? dir : normalize(to + 0.001) * min(length(to), 1.0)) * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break; }
	case REVENANT: // Chevalier revenant
		want = dir * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case SHAMBLER: // Rôdeur: uneven shamble
		want = dir * spd * (0.6 + 0.8 * abs(sin(T * 1.7 + sd * 30.0))) + perp * sin(T * 0.8 + sd * 20.0) * 0.6;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case RUNNER: { // Coureur: erratic sprints with pauses
		float beat = fract(T * 0.5 + sd * 7.0);
		float swerve = sin(floor(T * 0.5 + sd * 7.0) * 12.9 + sd * 50.0) * 0.9;
		want = beat < 0.75 ? (dir * cos(swerve) + perp * sin(swerve)) * spd : vec2(0.0);
		if (dist < D.b.y && rdy) go(WINDUP);
		break; }
	case BLOATED: // Gonflé
		want = dir * spd;
		if (dist < D.b.y) go(WINDUP);
		break;
	}
}

// Called once when the windup is over.
void on_strike() {
	float dmg = D.b.x;
	switch (CLS) {
	case CUTTHROAT: E.x.xy = dir; E.v.xyz = vec3(dir.x * 10.5, 4.2, dir.y * 10.5); E.x.z = 0.0; go(DASH); return;
	case BOMBER: fx_event(E.p.xyz, D.c.z, 2.0); if (dist < D.c.z) hit_player(dmg, 4u, dir * 10.0); die(false); return;
	case SHAMAN:
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++)
			atomicMax(buffs[buff_cell(E.p.xz + vec2(x, y) * 8.0)], uint((T + 3.0) * 100.0));
		fx_event(E.p.xyz, 10.0, 4.0); rest(1.0); break;
	case WARRIOR: melee(D.b.y, dmg * (E.x.z > 1.5 ? 1.5 : 1.0), 0u, 3.0 + E.x.z * 2.0); E.x.z += 1.0; if (E.x.z > 2.5) rest(1.0); break;
	case BERSERKER: melee(D.b.y, dmg, 0u, 4.0); rest(0.15); break;
	case SHIELD: E.x.xy = dir; E.x.z = 0.0; go(DASH); return;
	case BRUTE: slam(D.c.z, dmg, 9.0); rest(1.0); break;
	case RAM: E.x.z = 0.0; go(DASH); return;
	case GLUTTON: slam(D.c.z, dmg, 12.0); rest(1.0); break;
	case SWORDSMAN: E.v.xz = dir * 5.5; melee(D.b.y + 0.6, dmg, 0u, 2.0); rest(1.0); break;
	case REVENANT: melee(D.c.z, dmg, 0u, 7.0); rest(1.0); break;
	case SHAMBLER: E.v.xz = dir * 4.0; melee(D.b.y, dmg, 1u, 0.0); rest(1.0); break;
	case RUNNER: E.v.xyz = vec3(dir.x * 9.0, 4.4, dir.y * 9.0); E.x.xy = dir; E.x.z = 0.0; go(DASH); return;
	case BLOATED: if (dist < D.c.z) hit_player(dmg, 6u, dir * 6.0); fx_event(E.p.xyz, D.c.z, 3.0); die(false); return;
	}
	go(STRIKE);
}

void on_dash() {
	float t = E.s.y;
	float dmg = D.b.x;
	face_player = false;
	bool air = E.p.y > ground(E.p.xz) + 0.05;
	switch (CLS) {
	case CUTTHROAT: case RUNNER: // leap; hits once while flying
		dur = 0.9;
		want = E.x.xy * (CLS == CUTTHROAT ? 9.0 : 8.0);
		if (E.x.z < 0.5 && melee(1.75, dmg, 0u, 2.0)) E.x.z = 1.0;
		if (t > 0.15 && !air || t > dur) { rest(1.0); go(CLS == CUTTHROAT ? SPECIAL : STRIKE); }
		break;
	case BERSERKER: // homing charge
		dur = 2.2;
		face_player = true;
		want = dir * spd * 2.6;
		if (walled) { go(MOVE); return; }
		if (dist < 2.3 || t > dur) { melee(2.3, dmg, 0u, 6.0); rest(1.0); go(STRIKE); }
		break;
	case SHIELD: // shield bash
		dur = 0.4;
		want = E.x.xy * 8.0;
		if (E.x.z < 0.5 && melee(1.8, dmg, 0u, 14.0)) E.x.z = 1.0;
		if (t > dur) { rest(1.0); go(STUN); }
		break;
	case RAM: // unstoppable line charge
		dur = 1.5;
		want = E.x.xy * 18.0;
		if (E.x.z < 0.5 && melee(1.75, dmg, 4u, 16.0)) E.x.z = 1.0;
		if (t > 0.1 && sdf(E.p.xz) < D.a.z + 0.15) { fx_event(E.p.xyz, 2.5, 1.0); t = dur + 1.0; } // head first into a wall
		if (t > dur) { rest(1.0); go(STUN); }
		break;
	default: go(MOVE);
	}
}

void on_special() {
	float t = E.s.y;
	switch (CLS) {
	case CUTTHROAT: // runs back out after a stab
		dur = 1.1; face_player = false;
		want = -dir * spd * 1.2 + perp * spd * (E.s.w > 0.5 ? 0.7 : -0.7);
		if (t > dur) go(MOVE);
		break;
	case GLUTTON: // inhale: drags the player in
		if (walled) { go(MOVE); return; }
		dur = 2.0;
		if (dist < D.b.y + 5.0 && dist > 2.0) {
			atomicAdd(o[O_KX], uint(int(-dir.x * 19.0 * dt * 256.0)));
			atomicAdd(o[O_KZ], uint(int(-dir.y * 19.0 * dt * 256.0)));
			atomicOr(o[O_FLAGS], 8u);
		}
		if (t > dur || dist < 3.4) go(WINDUP);
		break;
	default: go(MOVE);
	}
}

float seg_dist(vec3 p, vec3 a, vec3 b) {
	vec3 ab = b - a;
	return distance(p, a + ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0));
}

void take_hits() {
	vec3 lo = E.p.xyz + vec3(0.0, min(D.a.z, D.a.w * 0.4), 0.0);
	vec3 hi = E.p.xyz + vec3(0.0, D.a.w - D.a.z * 0.5, 0.0);
	vec3 mid = (lo + hi) * 0.5;
	int n = int(P.spawnc.z);
	for (int k = 0; k < n; k++) {
		Shape s = shapes[k];
		if (s.d.x == E.m.y || s.d.x == E.e.w) continue;
		vec3 from = s.a.xyz;
		int type = int(s.a.w + 0.5);
		bool hit = false;
		if (type == 0) {
			hit = distance(from, vec3(E.p.x, clamp(from.y, lo.y, hi.y), E.p.z)) < s.b.w + D.a.z;
		} else if (type == 1) {
			vec3 c = vec3(E.p.x, clamp(from.y, lo.y, hi.y), E.p.z);
			vec2 f = c.xz - from.xz;
			float l = length(f);
			hit = distance(c, from) < s.b.w + D.a.z && (l < D.a.z + 0.7 || dot(f / l, normalize(s.b.xz)) > s.c.y);
		} else {
			// Closest approach between the attack line and the body's vertical axis.
			vec3 ab = s.b.xyz - from;
			float t = clamp(dot(mid - from, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
			for (int r = 0; r < 2; r++) {
				float y = clamp(from.y + ab.y * t, lo.y, hi.y);
				t = clamp(dot(vec3(E.p.x, y, E.p.z) - from, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
			}
			vec3 q = from + ab * t;
			hit = seg_dist(q, lo, hi) < s.b.w + D.a.z;
		}
		if (!hit) continue;
		int slot = -1;
		if (s.d.w >= 0.0) {
			// slot + 64 * how many bodies the shot may still go through (0 = no limit)
			slot = int(s.d.w) % 64;
			uint limit = uint(s.d.w) / 64u;
			if (limit > 0u && atomicAdd(o[O_CLAIM + uint(slot)], 1u) >= limit) continue;
		}
		E.e.w = E.m.y;
		E.m.y = s.d.x;
		int crit = rnd() * 1000.0 < floor(s.d.y) ? rnd() < fract(s.d.y) ? 2 : 1 : 0;
		float race = CLS < 3 ? P.race.x : CLS < 6 ? P.race.y : CLS < 9 ? P.race.z : CLS < 11 ? P.race.w : P.more.x;
		float dmg = s.c.x * (crit > 1 ? s.d.z * s.d.z : crit > 0 ? s.d.z : 1.0) * (0.9 + 0.2 * rnd()) * race;
		if (E.m.w > 0.0) dmg *= P.map.w;
		if (E.e.y > 0.0) dmg *= P.more.y;
		vec2 away = type == 0 ? E.p.xz - from.xz : E.p.xz - P.player.xz;
		away = normalize(away + 0.001);
		if (CLS == SHIELD && st != STUN && st != STRIKE && dot(dir, -away) > 0.35) { // raised shield
			dmg *= 0.15;
		}
		E.v.w -= dmg;
		blow = away;
		overkill = max(overkill, -E.v.w / (D.a.x * P.mult.x));
		if (E.v.w < P.mult.w * D.a.x * P.mult.x) E.v.w = 0.0; // finished off
		int el = int(s.c.w);
		E.m.x = (el & 8) != 0 ? 2.0 : max(E.m.x, 1.0);
		float kb = s.c.z * (1.0 - D.c.y);
		E.v.xz += away * kb;
		if (st != DASH) E.v.y += kb * 0.25;
		float burn = s.c.x * race * 0.3 * (1.0 + fract(s.c.w) * 100.0);
		if ((el & 1) != 0) { E.e.y = 3.0; E.e.z = max(E.e.z, burn); }
		if ((el & 6) != 0) E.e.x = 2.5; // cold and stun slow down
		if ((el & 2) != 0) E.m.w = 2.5;
		if (slot >= 0) atomicAdd(o[O_SHAPE + uint(slot) * 2u + 1u], 1u);
		atomicAdd(o[O_HITS], 1u);
		hit_event(vec3(mid.x, hi.y + 0.2, mid.z), dmg, crit > 1 ? 3.0 : float(crit), float(pc.cls));
	}
}

// Close enemies go to the detailed model while it has room, the others to the light one.
// Every enemy also owns a ground decal: its contact shadow, or the warning of its attack.
void write_out(uint li, uint i, float sc, float prog, float fx) {
	float c = cos(E.p.w) * sc, s = sin(E.p.w) * sc;
	float gait = E.m.z;
	if (st == DYING) { // the direction of the fall, seen from the body
		vec2 l = vec2(cos(E.p.w) * E.x.x - sin(E.p.w) * E.x.y, sin(E.p.w) * E.x.x + cos(E.p.w) * E.x.y);
		if (E.x.z > 3.5) l = vec2(l.x * 0.4, -1.0);
		gait = E.x.z + clamp(fract(atan(l.x, l.y) / 6.2831853 + 1.0), 0.0, 0.998);
	}
	float data[16] = float[16](c, 0.0, s, E.p.x, 0.0, sc, 0.0, E.p.y, -s, 0.0, c, E.p.z,
		gait, float(st) + clamp(prog, 0.0, 0.99), fx, E.s.w);
	bool detailed = false;
	// The dead leave the detailed models to the living, unless they fall at our feet.
	if (sc > 0.0 && dist < uintBitsToFloat(o[O_NEAR_R + pc.cls]) * (st == DYING ? 0.6 : 1.0)) {
		uint n = atomicAdd(o[O_NEAR_N + pc.cls], 1u);
		if (n < pc.near_cap) {
			detailed = true;
			for (uint k = 0u; k < 16u; k++) near[n * 16u + k] = data[k];
		}
	}
	for (uint k = 0u; k < 16u; k++) far[li * 16u + k] = detailed && k < 12u && k % 4u != 3u ? 0.0 : data[k];

	float tele = D.c.w;
	bool warn = st == WINDUP && tele != 0.0;
	bool line = warn && tele < 0.0;
	float r = sc <= 0.0 ? 0.0 : warn && !line ? tele : D.a.z * 1.5 * (st == DYING ? 1.0 - smoothstep(0.75, 1.0, prog) : st == SPAWN ? smoothstep(0.15, 0.9, prog) : 1.0);
	float along = line ? -tele : r, across = line ? 1.5 : r;
	vec2 mid = E.p.xz;
	c = cos(E.p.w); s = sin(E.p.w);
	if (line) mid += vec2(-s, -c) * along * 0.5;
	if (line) along *= 0.5;
	float lift = clamp(1.0 - (E.p.y - ground(E.p.xz)) * 0.35, 0.25, 1.0); // fades as they leap
	float dec[16] = float[16](c * across, 0.0, s * along, mid.x, 0.0, 1.0, 0.0, 0.0, -s * across, 0.0, c * along, mid.y,
		line ? 2.0 : warn ? 1.0 : 0.0, clamp(prog, 0.0, 1.0), warn ? 1.0 : lift, max(across, along));
	for (uint k = 0u; k < 16u; k++) decal[i * 16u + k] = dec[k];
}

bool can_stand(vec2 q) {
	return sdf(q) > D.a.z + 0.2 && distance(q, P.player.xz) > P.spawnc.x * 0.6 && (P.pvel.w < 0.5 || field[flow_at(cell_of(q), D.a.z > 0.9 ? 1 : 0)] < 900.0);
}

void main() {
	uint li = gl_GlobalInvocationID.x;
	if (li >= pc.count) return;
	uint i = pc.offset + li;
	E = en[i];
	D = defs[pc.cls];
	st = int(E.s.x + 0.5);
	T = P.timev.x;
	dt = P.timev.y;
	rng = hash(i * 7919u + uint(P.timev.z) * 104729u + uint(P.timev.w));

	if (st == DEAD) {
		if (o[O_SPAWNED + pc.cls] < o[O_TARGET + pc.cls]) {
			uint n = atomicAdd(o[O_SPAWNED + pc.cls], 1u);
			if (n < o[O_TARGET + pc.cls]) {
				float a = rnd() * 6.2832;
				float r = mix(P.spawnc.x, P.spawnc.y, sqrt(rnd()));
				vec2 q = P.player.xz * 0.6 + vec2(cos(a), sin(a)) * r;
				for (int k = 0; k < 10 && !can_stand(q); k++) { // on free ground from which the player can be reached
					a = rnd() * 6.2832;
					q = P.player.xz * 0.6 + vec2(cos(a), sin(a)) * mix(P.spawnc.x * 0.8, P.map.z, sqrt(rnd()) * float(k + 1) * 0.1);
				}
				if (!can_stand(q)) { // next time
					atomicAdd(o[O_SPAWNED + pc.cls], 0xffffffffu);
					E.p = vec4(0.0, -500.0, 0.0, 0.0);
					write_out(li, i, 0.0, 0.0, 0.0);
					return;
				}
				float seed = rnd();
				E.p = vec4(q.x, ground(q), q.y, 0.0);
				E.v = vec4(0.0, 0.0, 0.0, D.a.x * P.mult.x);
				E.s = vec4(0.0, 0.0, D.b.w * rnd(), seed);
				E.m = vec4(0.0, 0.0, seed * 6.0, 0.0);
				E.e = vec4(0.0);
				E.x = vec4(0.0, 0.0, 0.0, CLS == REVENANT ? 1.0 : 0.0);
				st = SPAWN;
			} else {
				atomicAdd(o[O_SPAWNED + pc.cls], 0xffffffffu);
			}
		}
		if (st == DEAD) {
			E.p = vec4(0.0, -500.0, 0.0, 0.0);
			write_out(li, i, 0.0, 0.0, 0.0);
			return;
		}
	}

	vec2 to = P.player.xz - E.p.xz;
	dist = length(to);
	dir = to / max(dist, 0.001);
	perp = vec2(-dir.y, dir.x);
	want = vec2(0.0);
	face_player = true;
	dur = 1.0;
	blow = -dir;

	walled = P.pvel.w > 0.5 && dist > 1.0 && wall_between();

	bool buffed = buffs[buff_cell(E.p.xz)] > uint(T * 100.0);
	spd = D.a.y * P.mult.z * (E.e.x > 0.0 ? 0.4 : 1.0) * (buffed ? 1.35 : 1.0) * (0.88 + 0.24 * E.s.w)
		* (1.0 + 0.35 * smoothstep(30.0, 50.0, dist)); // stragglers hurry
	float adt = dt * (E.e.x > 0.0 ? 0.6 : 1.0);
	E.s.y += adt;
	E.s.z -= adt;
	E.e.xy = max(E.e.xy - dt, vec2(0.0));
	bool zapped = E.m.x > 1.0;
	E.m.xw = max(E.m.xw - dt * vec2(6.0, 1.0), vec2(0.0));
	if (zapped && E.m.x <= 1.0) E.m.x = 0.0;

	if (st != DYING && st != REVIVE) {
		take_hits();
		if (E.e.y > 0.0) {
			E.v.w -= E.e.z * dt;
			if (E.v.w < P.mult.w * D.a.x * P.mult.x) E.v.w = 0.0; // the flames finish them off as well
		} else E.e.z = 0.0;
		if (buffed) E.v.w = min(E.v.w + D.a.x * P.mult.x * 0.12 * dt, D.a.x * P.mult.x);
		if (E.v.w <= 0.0) {
			if (E.x.w > 0.5) { E.x.w = 0.0; E.v.w = D.a.x * P.mult.x * 0.6; go(REVIVE); }
			else die(true);
		}
	}
	if (st != DYING) {
		atomicAdd(o[O_ALIVE], 1u);
		// Nearest enemy: distance in the high bits, heading in the low ones.
		uint ang = uint((atan(-to.y, -to.x) + 3.14159265) / 6.2831853 * 4095.0);
		atomicMin(o[O_NEAR], (uint(min(dist * 64.0, 65535.0)) << 12) | (ang & 4095u));
	}

	if (P.pvel.w < 0.5 && st == MOVE) { // nobody to fight: wander
		float a = E.s.w * 6.2832 + T * 0.2;
		want = vec2(cos(a), sin(a)) * spd * 0.5;
		face_player = false;
	} else switch (st) {
	case SPAWN: dur = 0.8; if (E.s.y > dur) go(MOVE); break;
	case MOVE: on_move(); break;
	case WINDUP: dur = D.b.z; if (CLS == RAM) face_player = false; if (E.s.y > dur) on_strike(); break;
	case STRIKE:
		dur = 0.4;
		if (E.s.y > dur) go(CLS == WARRIOR && E.x.z > 0.5 && E.x.z < 2.5 && dist < D.b.y + 1.5 ? WINDUP : MOVE);
		break;
	case DASH: on_dash(); break;
	case SPECIAL: on_special(); break;
	case STUN: dur = CLS == RAM ? 2.2 : 1.2; face_player = false; if (E.s.y > dur) go(MOVE); break;
	case REVIVE: dur = 2.4; face_player = false; if (E.s.y > dur) { fx_event(E.p.xyz, 1.8, 5.0); go(MOVE); } break;
	case DYING: dur = max(E.x.w, 0.5); face_player = false; if (E.s.y > dur) st = DEAD; break;
	}

	// Along a wall rather than into it
	float room = sdf(E.p.xz) - D.a.z;
	vec2 out_ = room < 0.7 ? away_from_wall(E.p.xz) : vec2(0.0);
	float into = -dot(want, out_);
	if (into > 0.0 && st != DASH && !squeeze) {
		float speed = length(want);
		want += out_ * into * (1.0 - clamp(room, 0.0, 0.7));
		want *= min(speed / max(length(want), 0.01), 3.0);
	}

	// Steering
	float g0 = ground(E.p.xz);
	bool air = E.p.y > g0 + 0.05;
	float grip = st == DYING ? (air ? 0.4 : 5.0) : air ? 1.0 : (st == DASH ? 9.0 : 7.0);
	E.v.xz += (want - E.v.xz) * min(grip * dt, 1.0);
	if (st != DYING) {
		ivec2 c = cell_of(E.p.xz);
		vec2 push = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			ivec2 q = c + ivec2(x, y);
			if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(GRID)))) continue;
			uint k = uint(q.y * GRID + q.x) * 4u;
			uint n = min(grid[k], CELL_CAP);
			for (uint j = 0u; j < n; j++) {
				uint id = grid[k + 1u + j];
				if (id == i) continue;
				vec2 d = E.p.xz - en[id].p.xz;
				float l = length(d);
				float r = D.a.z + 0.42;
				if (l < r) push += (l > 0.01 ? d / l : vec2(rnd() - 0.5, rnd() - 0.5)) * (r - l);
			}
		}
		push *= 9.0 * (1.0 - D.c.y * 0.8);
		// Cells hold more bodies than they can list: flow from packed cells to emptier ones,
		// and queue up instead of piling onto the player.
		vec2 flow = vec2(0.0);
		uint here = grid[uint(c.y * GRID + c.x) * 4u];
		if (here > 1u) {
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				ivec2 q = clamp(c + ivec2(x, y), ivec2(0), ivec2(GRID - 1));
				flow += vec2(x, y) * (float(here) - float(grid[uint(q.y * GRID + q.x) * 4u]));
			}
			if (length(flow) < 0.5) flow = vec2(cos(E.s.w * 6.2832), sin(E.s.w * 6.2832));
			push += clamp(flow * 0.35, vec2(-1.0), vec2(1.0)) * min(float(here - 1u) * 2.5, 11.0);
		}
		E.p.xz += clamp(push, vec2(-12.0), vec2(12.0)) * dt;
	}
	E.v.y -= 20.0 * dt;
	E.p.xyz += E.v.xyz * dt;

	room = sdf(E.p.xz) - D.a.z;
	if (room < 0.0 && !squeeze) {
		out_ = away_from_wall(E.p.xz);
		E.p.xz -= out_ * room;
		E.v.xz -= out_ * min(dot(E.v.xz, out_), 0.0);
	}
	if (st != DYING && P.pvel.w > 0.5) {
		vec2 d = E.p.xz - P.player.xz;
		float l = length(d), r = D.a.z + P.player.w;
		if (l < r) E.p.xz += (l > 0.01 ? d / l : vec2(1.0, 0.0)) * (r - l);
	}
	float edge = length(E.p.xz);
	if (edge > P.map.z) E.p.xz *= P.map.z / edge;
	float g = ground(E.p.xz);
	if (E.p.y <= g) { E.p.y = g; E.v.y = st == DYING && E.v.y < -2.0 ? E.v.y * -0.35 : max(E.v.y, 0.0); }

	vec2 look = face_player ? dir : (st == WINDUP || st == DASH) ? E.x.xy : E.v.xz;
	if (st != DYING && st != REVIVE && st != STUN && dot(look, look) > 0.01) {
		float target = atan(-look.x, -look.y);
		float dy = mod(target - E.p.w + 3.14159265, 6.2831853) - 3.14159265;
		E.p.w += dy * min(dt * 10.0, 1.0);
	}
	E.m.z += length(E.v.xz) * dt * 2.6 / max(D.c.x, 0.3);

	E.s.x = float(st);
	en[i] = E;
	float fx = min(E.m.x, 0.99) + (E.e.y > 0.0 ? 1.0 : 0.0) + (E.m.w > 0.0 ? 2.0 : 0.0) + (buffed ? 4.0 : 0.0)
		+ 8.0 * ceil(clamp(1.0 - E.v.w / (D.a.x * P.mult.x), 0.0, 1.0) * 7.0 - 0.3) + (E.m.x > 1.0 ? 64.0 : 0.0);
	float sc = D.c.x * (0.9 + 0.2 * E.s.w);
	write_out(li, i, st == DEAD ? 0.0 : sc, E.s.y / dur, fx);
}
