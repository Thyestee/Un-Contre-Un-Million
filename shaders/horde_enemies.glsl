#[compute]
#version 450
// The brain of every enemy: spawning, the attack pattern of each class, hits taken
// from the player, separation, and the transform written straight into a MultiMesh.
#include "horde_common.glslinc"
layout(local_size_x = 64) in;
layout(set = 1, binding = 0, std430) restrict writeonly buffer MMBuf { float mm[]; };
layout(push_constant, std430) uniform PC { uint cls; uint offset; uint count; uint pad; } pc;

const int DEAD = 0, SPAWN = 1, MOVE = 2, WINDUP = 3, STRIKE = 4, DASH = 5, SPECIAL = 6, DYING = 7, STUN = 8, REVIVE = 9;

Enemy E;
ClassDef D;
int st;
float dt, T, dur, dist, spd;
vec2 dir, perp, want;
bool face_player;

void go(int next) { st = next; E.s.y = 0.0; }
void rest(float k) { E.s.z = D.b.w * k * (0.75 + 0.5 * rnd()); }
vec3 muzzle() { return E.p.xyz + vec3(dir.x * 0.5, D.a.w * 0.75, dir.y * 0.5); }

void die(bool counted_pos) {
	atomicAdd(o[O_KILLED], 1u);
	atomicAdd(o[O_KILLS + pc.cls], 1u);
	go(DYING);
	if (counted_pos) hit_event(E.p.xyz + vec3(0.0, D.a.w * 0.5, 0.0), 0.0, 2.0, float(pc.cls));
	if (pc.cls == 19u) { // a dead Gonflé always leaves its gas behind
		spawn_proj(7.0, E.p.xyz, vec3(0.0), 4.0, D.b.x * 0.4, D.c.z * 0.75, vec2(0.0));
		fx_event(E.p.xyz, D.c.z * 0.75, 3.0);
	}
}

// Throws something so that it lands on the player's predicted position.
void lob(float type, float speed, float grav, float dmg, float radius, float lead, float spread) {
	vec3 from = muzzle();
	float t = clamp(dist / speed, 0.35, 2.6);
	vec2 aim = P.player.xz + P.pvel.xz * t * lead + (vec2(rnd(), rnd()) - 0.5) * spread;
	vec2 d = aim - from.xz;
	float dy = (type == 3.0 ? ground(aim) : P.player.y + 1.0) - from.y;
	spawn_proj(type, from, vec3(d.x / t, dy / t + 0.5 * grav * t, d.y / t), t + 3.0, dmg, radius, aim);
}

bool melee(float reach, float dmg, uint flags, float push) {
	if (dist < reach + D.a.z && abs(P.player.y - E.p.y) < D.a.w + 0.6) { hit_player(dmg, flags, dir * push); return true; }
	return false;
}

void slam(float radius, float dmg, float push) {
	fx_event(E.p.xyz, radius, 1.0);
	if (dist < radius && P.player.y - ground(P.player.xz) < 0.55) hit_player(dmg, 4u, dir * push);
}

void keep_range(float lo, float hi, float strafe) {
	if (dist > hi) want = dir * spd;
	else if (dist < lo) want = -dir * spd;
	else want = perp * spd * strafe * (E.s.w > 0.5 ? 1.0 : -1.0);
}

void on_move() {
	bool rdy = E.s.z <= 0.0;
	float sd = E.s.w;
	switch (int(pc.cls)) {
	case 0: // Coupe-jarret: zigzags in, then leaps
		want = dir * spd + perp * sin(T * 5.0 + sd * 40.0) * spd * 0.9;
		if (dist < 6.0 && rdy) go(WINDUP);
		break;
	case 1: // Archer gobelin: keeps its distance and strafes
		keep_range(14.0, D.b.y, 0.8);
		if (dist < D.b.y + 4.0 && rdy) go(WINDUP);
		break;
	case 2: // Bombardier: straight at you
		want = dir * spd * (dist < 14.0 ? 1.35 : 1.0);
		if (dist < D.b.y) go(WINDUP);
		break;
	case 3: // Chaman: hides behind the pack
		keep_range(20.0, D.b.y, 0.4);
		if (dist < 45.0 && rdy) go(WINDUP);
		break;
	case 4: // Guerrier orc: marches in for a three-hit combo
		want = dir * spd;
		if (dist < D.b.y && rdy) { E.x.z = 0.0; go(WINDUP); }
		break;
	case 5: { // Berserker: circles, then charges; enraged when hurt
		bool rage = E.v.w < 0.5 * D.a.x * P.mult.x;
		if (rage) spd *= 1.7;
		if (rage || dist > 15.0) want = dir * spd;
		else want = perp * (sd > 0.5 ? spd : -spd) + dir * (dist - 11.0) * 0.4;
		if (rage ? dist < D.b.y && rdy : dist < 14.0 && rdy) go(rage ? WINDUP : DASH);
		break; }
	case 6: // Lanceur de haches
		keep_range(8.0, D.b.y, 0.5);
		if (dist < D.b.y + 2.0 && rdy) go(WINDUP);
		break;
	case 7: // Porte-bouclier: slow wall
		want = dir * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case 8: // Brute
		want = dir * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case 9: // Lanceur de rochers
		keep_range(16.0, D.b.y, 0.0);
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case 10: // Bélier: lines up a charge
		want = dir * spd;
		if (dist < D.b.y && rdy) { E.x.xy = dir; go(WINDUP); }
		break;
	case 11: // Glouton: inhales
		want = dir * spd;
		if (dist < D.b.y && rdy) go(SPECIAL);
		break;
	case 12: { // Épéiste squelette: encircles before thrusting
		float a = sd * 6.2832 + T * 0.35;
		vec2 to = P.player.xz + vec2(cos(a), sin(a)) * 5.5 - E.p.xz;
		want = (rdy ? dir : normalize(to + 0.001) * min(length(to), 1.0)) * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break; }
	case 13: { // Archer squelette: whole ranks fire together, on the beat
		keep_range(22.0, D.b.y, 0.0);
		if (dist < D.b.y + 6.0 && rdy && fract(T / 4.0) < 0.12) go(WINDUP);
		break; }
	case 14: // Mage: blinks around you
		keep_range(12.0, D.b.y, 0.6);
		if (dist < D.b.y + 14.0 && rdy) go(SPECIAL);
		break;
	case 15: // Chevalier revenant
		want = dir * spd;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case 16: // Rôdeur: uneven shamble
		want = dir * spd * (0.6 + 0.8 * abs(sin(T * 1.7 + sd * 30.0))) + perp * sin(T * 0.8 + sd * 20.0) * 0.6;
		if (dist < D.b.y && rdy) go(WINDUP);
		break;
	case 17: { // Coureur: erratic sprints with pauses
		float beat = fract(T * 0.5 + sd * 7.0);
		float swerve = sin(floor(T * 0.5 + sd * 7.0) * 12.9 + sd * 50.0) * 0.9;
		want = beat < 0.75 ? (dir * cos(swerve) + perp * sin(swerve)) * spd : vec2(0.0);
		if (dist < D.b.y && rdy) go(WINDUP);
		break; }
	case 18: // Cracheur
		keep_range(9.0, D.b.y, 0.3);
		if (dist < D.b.y + 2.0 && rdy) go(WINDUP);
		break;
	case 19: // Gonflé
		want = dir * spd;
		if (dist < D.b.y) go(WINDUP);
		break;
	}
}

// Called once when the windup is over.
void on_strike() {
	float dmg = D.b.x;
	switch (int(pc.cls)) {
	case 0: E.x.xy = dir; E.v.xyz = vec3(dir.x * 13.0, 4.5, dir.y * 13.0); E.x.z = 0.0; go(DASH); return;
	case 1: lob(1.0, 24.0, 10.0, dmg, 0.25, 0.7, 1.2); rest(1.0); break;
	case 2: fx_event(E.p.xyz, D.c.z, 2.0); if (dist < D.c.z) hit_player(dmg, 4u, dir * 10.0); die(false); return;
	case 3:
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++)
			atomicMax(buffs[buff_cell(E.p.xz + vec2(x, y) * 8.0)], uint((T + 3.0) * 100.0));
		fx_event(E.p.xyz, 10.0, 4.0); rest(1.0); break;
	case 4: melee(D.b.y, dmg * (E.x.z > 1.5 ? 1.5 : 1.0), 0u, 3.0 + E.x.z * 2.0); E.x.z += 1.0; if (E.x.z > 2.5) rest(1.0); break;
	case 5: melee(D.b.y, dmg, 0u, 4.0); rest(0.15); break;
	case 6:
		for (int k = -1; k <= 1; k++) {
			float a = float(k) * 0.2;
			vec2 d = mat2(cos(a), sin(a), -sin(a), cos(a)) * dir;
			spawn_proj(2.0, muzzle(), vec3(d.x * 17.0, 1.2, d.y * 17.0), 2.2, dmg, 0.4, vec2(0.0));
		}
		rest(1.0); break;
	case 7: E.x.xy = dir; E.x.z = 0.0; go(DASH); return;
	case 8: slam(D.c.z, dmg, 9.0); rest(1.0); break;
	case 9: lob(3.0, 17.0, 18.0, dmg, D.c.z, 0.8, 2.0); rest(1.0); break;
	case 10: E.x.z = 0.0; go(DASH); return;
	case 11: slam(D.c.z, dmg, 12.0); rest(1.0); break;
	case 12: E.v.xz = dir * 7.0; melee(D.b.y + 0.6, dmg, 0u, 2.0); rest(1.0); break;
	case 13: lob(1.0, 13.0, 10.0, dmg, 0.3, 0.6, 5.0); rest(0.6); break;
	case 14: spawn_proj(4.0, muzzle() + vec3(0.0, 0.6, 0.0), vec3(dir.x * 5.0, 2.0, dir.y * 5.0), 6.0, dmg, 0.45, vec2(0.0)); rest(1.0); break;
	case 15: melee(D.c.z, dmg, 0u, 7.0); rest(1.0); break;
	case 16: E.v.xz = dir * 5.0; melee(D.b.y, dmg, 1u, 0.0); rest(1.0); break;
	case 17: E.v.xyz = vec3(dir.x * 11.0, 5.0, dir.y * 11.0); E.x.xy = dir; E.x.z = 0.0; go(DASH); return;
	case 18: lob(5.0, 13.0, 14.0, dmg, 0.4, 0.5, 1.5); rest(1.0); break;
	case 19: if (dist < D.c.z) hit_player(dmg, 6u, dir * 6.0); fx_event(E.p.xyz, D.c.z, 3.0); die(false); return;
	}
	go(STRIKE);
}

void on_dash() {
	float t = E.s.y;
	float dmg = D.b.x;
	face_player = false;
	bool air = E.p.y > ground(E.p.xz) + 0.05;
	switch (int(pc.cls)) {
	case 0: case 17: // leap; hits once while flying
		dur = 0.9;
		want = E.x.xy * 11.0;
		if (E.x.z < 0.5 && melee(1.75, dmg, 0u, 2.0)) E.x.z = 1.0;
		if (t > 0.15 && !air || t > dur) { rest(1.0); go(pc.cls == 0u ? SPECIAL : STRIKE); }
		break;
	case 5: // homing charge
		dur = 2.2;
		face_player = true;
		want = dir * spd * 2.6;
		if (dist < 2.3 || t > dur) { melee(2.3, dmg, 0u, 6.0); rest(1.0); go(STRIKE); }
		break;
	case 7: // shield bash
		dur = 0.4;
		want = E.x.xy * 10.0;
		if (E.x.z < 0.5 && melee(1.8, dmg, 0u, 14.0)) E.x.z = 1.0;
		if (t > dur) { rest(1.0); go(STUN); }
		break;
	case 10: // unstoppable line charge
		dur = 1.5;
		want = E.x.xy * 24.0;
		if (E.x.z < 0.5 && melee(1.75, dmg, 4u, 16.0)) E.x.z = 1.0;
		if (t > dur || length(E.p.xz) > ARENA - 1.0) { rest(1.0); go(STUN); }
		break;
	default: go(MOVE);
	}
}

void on_special() {
	float t = E.s.y;
	switch (int(pc.cls)) {
	case 0: // runs back out after a stab
		dur = 1.1; face_player = false;
		want = -dir * spd * 1.2 + perp * spd * (E.s.w > 0.5 ? 0.7 : -0.7);
		if (t > dur) go(MOVE);
		break;
	case 11: // inhale: drags the player in
		dur = 2.0;
		if (dist < D.b.y + 5.0 && dist > 2.0) {
			atomicAdd(o[O_KX], uint(int(-dir.x * 26.0 * dt * 256.0)));
			atomicAdd(o[O_KZ], uint(int(-dir.y * 26.0 * dt * 256.0)));
			atomicOr(o[O_FLAGS], 8u);
		}
		if (t > dur || dist < 3.4) go(WINDUP);
		break;
	case 14: // blink
		dur = 0.35;
		if (t > dur) {
			fx_event(E.p.xyz, 1.6, 5.0);
			float a = rnd() * 6.2832;
			vec2 q = P.player.xz + vec2(cos(a), sin(a)) * mix(12.0, 21.0, rnd());
			q *= min(1.0, (ARENA - 4.0) / max(length(q), 0.01));
			E.p.xyz = vec3(q.x, ground(q), q.y);
			fx_event(E.p.xyz, 1.6, 5.0);
			go(WINDUP);
		}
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
		E.e.w = E.m.y;
		E.m.y = s.d.x;
		bool crit = rnd() < s.d.y;
		float dmg = s.c.x * (crit ? s.d.z : 1.0) * (0.9 + 0.2 * rnd());
		vec2 away = type == 0 ? E.p.xz - from.xz : E.p.xz - P.player.xz;
		away = normalize(away + 0.001);
		if (pc.cls == 7u && st != STUN && st != STRIKE && dot(dir, -away) > 0.35) { // raised shield
			dmg *= 0.15;
		}
		E.v.w -= dmg;
		E.m.x = 1.0;
		float kb = s.c.z * (1.0 - D.c.y);
		E.v.xz += away * kb;
		if (st != DASH) E.v.y += kb * 0.25;
		int el = int(s.c.w + 0.5);
		if (el == 1) { E.e.y = 3.0; E.e.z = max(E.e.z, s.c.x * 0.3); }
		if (el == 2) E.e.x = 2.5;
		if (el == 4) { E.e.x = 2.5; E.e.y = 3.0; E.e.z = max(E.e.z, s.c.x * 0.3); }
		int slot = int(s.d.w);
		if (slot >= 0) atomicAdd(o[O_SHAPE + uint(slot) * 2u + 1u], 1u);
		atomicAdd(o[O_HITS], 1u);
		hit_event(vec3(mid.x, hi.y + 0.2, mid.z), dmg, crit ? 1.0 : 0.0, float(pc.cls));
	}
}

void write_mm(uint li, float sc, float prog, float fx) {
	uint k = li * 16u;
	float c = cos(E.p.w) * sc, s = sin(E.p.w) * sc;
	mm[k] = c;        mm[k + 1] = 0.0; mm[k + 2] = s;    mm[k + 3] = E.p.x;
	mm[k + 4] = 0.0;  mm[k + 5] = sc;  mm[k + 6] = 0.0;  mm[k + 7] = E.p.y;
	mm[k + 8] = -s;   mm[k + 9] = 0.0; mm[k + 10] = c;   mm[k + 11] = E.p.z;
	mm[k + 12] = E.m.z; mm[k + 13] = float(st) + clamp(prog, 0.0, 0.99); mm[k + 14] = fx; mm[k + 15] = E.s.w;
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
				float l = length(q);
				if (l > ARENA - 3.0) q *= (ARENA - 3.0) / l;
				if (distance(q, P.player.xz) < P.spawnc.x * 0.6) q = -normalize(P.player.xz + 0.01) * P.spawnc.x;
				float seed = rnd();
				E.p = vec4(q.x, ground(q), q.y, 0.0);
				E.v = vec4(0.0, 0.0, 0.0, D.a.x * P.mult.x);
				E.s = vec4(0.0, 0.0, D.b.w * rnd(), seed);
				E.m = vec4(0.0, 0.0, seed * 6.0, 0.0);
				E.e = vec4(0.0);
				E.x = vec4(0.0, 0.0, 0.0, pc.cls == 15u ? 1.0 : 0.0);
				st = SPAWN;
			} else {
				atomicAdd(o[O_SPAWNED + pc.cls], 0xffffffffu);
			}
		}
		if (st == DEAD) {
			E.p = vec4(0.0, -500.0, 0.0, 0.0);
			write_mm(li, 0.0, 0.0, 0.0);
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

	bool buffed = buffs[buff_cell(E.p.xz)] > uint(T * 100.0);
	spd = D.a.y * P.mult.z * (E.e.x > 0.0 ? 0.4 : 1.0) * (buffed ? 1.35 : 1.0) * (0.88 + 0.24 * E.s.w);
	float adt = dt * (E.e.x > 0.0 ? 0.6 : 1.0);
	E.s.y += adt;
	E.s.z -= adt;
	E.e.xy = max(E.e.xy - dt, vec2(0.0));
	E.m.x = max(E.m.x - dt * 6.0, 0.0);

	if (st != DYING && st != REVIVE) {
		take_hits();
		if (E.e.y > 0.0) E.v.w -= E.e.z * dt; else E.e.z = 0.0;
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
	case WINDUP: dur = D.b.z; if (pc.cls == 10u) face_player = false; if (E.s.y > dur) on_strike(); break;
	case STRIKE:
		dur = 0.4;
		if (E.s.y > dur) go(pc.cls == 4u && E.x.z > 0.5 && E.x.z < 2.5 && dist < D.b.y + 1.5 ? WINDUP : MOVE);
		break;
	case DASH: on_dash(); break;
	case SPECIAL: on_special(); break;
	case STUN: dur = pc.cls == 10u ? 2.2 : 1.2; face_player = false; if (E.s.y > dur) go(MOVE); break;
	case REVIVE: dur = 2.4; face_player = false; if (E.s.y > dur) { fx_event(E.p.xyz, 1.8, 5.0); go(MOVE); } break;
	case DYING: dur = 0.8; face_player = false; if (E.s.y > dur) st = DEAD; break;
	}

	// Steering
	float g0 = ground(E.p.xz);
	bool air = E.p.y > g0 + 0.05;
	float grip = st == DYING ? 2.0 : air ? 1.0 : (st == DASH ? 9.0 : 7.0);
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

	for (int k = 0; k < int(P.spawnc.w); k++) {
		vec4 ob = obstacles[k];
		vec2 d = E.p.xz - ob.xy;
		float l = length(d), r = ob.z + D.a.z;
		if (l < r) {
			vec2 nrm = d / max(l, 0.001);
			E.p.xz = ob.xy + nrm * r;
			// Slide around the obstacle instead of pushing into it.
			vec2 tan_dir = vec2(-nrm.y, nrm.x) * (dot(vec2(-nrm.y, nrm.x), want) + (E.s.w - 0.5) >= 0.0 ? 1.0 : -1.0);
			E.p.xz += tan_dir * spd * 0.8 * dt;
		}
	}
	if (st != DYING && P.pvel.w > 0.5) {
		vec2 d = E.p.xz - P.player.xz;
		float l = length(d), r = D.a.z + P.player.w;
		if (l < r) E.p.xz += (l > 0.01 ? d / l : vec2(1.0, 0.0)) * (r - l);
	}
	float edge = length(E.p.xz);
	if (edge > ARENA) E.p.xz *= ARENA / edge;
	float g = ground(E.p.xz);
	if (E.p.y <= g) { E.p.y = g; E.v.y = max(E.v.y, 0.0); }

	vec2 look = face_player ? dir : (st == WINDUP || st == DASH) ? E.x.xy : E.v.xz;
	if (st != DYING && st != REVIVE && st != STUN && dot(look, look) > 0.01) {
		float target = atan(-look.x, -look.y);
		float dy = mod(target - E.p.w + 3.14159265, 6.2831853) - 3.14159265;
		E.p.w += dy * min(dt * 10.0, 1.0);
	}
	E.m.z += length(E.v.xz) * dt * 2.6 / max(D.c.x, 0.3);

	E.s.x = float(st);
	en[i] = E;
	float fx = min(E.m.x, 0.99) + (E.e.y > 0.0 ? 1.0 : 0.0) + (E.e.x > 0.0 ? 2.0 : 0.0) + (buffed ? 4.0 : 0.0);
	float sc = D.c.x * (0.9 + 0.2 * E.s.w);
	write_mm(li, st == DEAD ? 0.0 : sc, E.s.y / dur, fx);
}
