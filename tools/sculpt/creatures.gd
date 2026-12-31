extends RefCounted
## The 14 enemies. They face -Z, right hand on +X, arms spread; the enemy shader poses them.

const Sculpt := preload("sculpt.gd")
const ROOT := 0
const CHEST := 1
const HEAD := 2
const ARM_L := 3
const FORE_L := 4
const ARM_R := 5
const FORE_R := 6
const LEG_L := 7
const SHIN_L := 8
const LEG_R := 9
const SHIN_R := 10
const EARS := 11 # follows the head, flops
const CAPE := 12 # follows the chest, sways
const SKIRT := 13 # follows the hips
const HAND_L := 14 # wrists: they carry the weapons
const HAND_R := 15
const FOOT_L := 16
const FOOT_R := 17
const BELLY := 18 # lower half of the spine, under the chest
const BONES := 19

const P := preload("res://scripts/world/palette.gd")

var k := MeshKit.new()
var s: Sculpt
var joints := PackedVector3Array()
var _h := {} # hand centre per side
var _d := {} # arm direction per side
var _hr := 0.06


static func build(id: int) -> RefCounted:
	var c = new()
	c.s = Sculpt.new(c.k)
	c.joints.resize(BONES)
	c._race(id)
	c.s.flush()
	c._spine()
	return c


## Cuts the trunk in two, so that the back bends instead of swinging in one piece.
func _spine() -> void:
	var from: float = joints[BELLY].y
	var mid: float = joints[CHEST].y
	for i in k.verts.size():
		for slot in 2:
			if k.skin[i * 4 + slot] != CHEST * 8:
				continue
			var y := k.verts[i].y
			if k.skin[i * 4 + 2] == 0: # all chest: share it between the two halves
				k.skin[i * 4] = CHEST * 8
				k.skin[i * 4 + 1] = BELLY * 8
				k.skin[i * 4 + 2] = int(255.0 * (1.0 - smoothstep(from + (mid - from) * 0.3, mid + (mid - from) * 0.7, y)))
				break
			elif y < mid:
				k.skin[i * 4 + slot] = BELLY * 8


func _race(id: int) -> void:
	match Bestiary.LIST[id].race:
		0: _goblin(id)
		1: _orc(id)
		2: _ogre(id)
		3: _skeleton(id)
		4: _zombie(id)


static func mix(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, t)


# --- Shared anatomy --------------------------------------------------------------

## Places the joints. Arms hang `spread` radians away from the body.
func rig(r: Dictionary) -> void:
	joints[ROOT] = Vector3(0, r.hip, 0)
	joints[BELLY] = Vector3(0, r.waist, 0)
	joints[CHEST] = Vector3(0, lerpf(r.waist, r.neck, 0.4), 0)
	joints[HEAD] = Vector3(0, r.neck, r.get("neck_z", 0.0))
	joints[EARS] = joints[HEAD]
	joints[CAPE] = Vector3(0, r.shoulder.y, r.shoulder.z + 0.1)
	joints[SKIRT] = Vector3(0, r.waist, 0)
	for e in [-1.0, 1.0]:
		var d := Vector3(sin(r.spread) * e, -cos(r.spread), 0)
		var top: Vector3 = r.shoulder * Vector3(e, 1, 1)
		var arm := ARM_L if e < 0 else ARM_R
		joints[arm] = top
		joints[arm + 1] = top + d * r.upper
		_h[e] = top + d * (r.upper + r.fore)
		joints[HAND_L if e < 0 else HAND_R] = _h[e] - d * r.hand * 0.9
		_d[e] = d
		var leg := LEG_L if e < 0 else LEG_R
		joints[leg] = Vector3(r.leg_gap * e, r.hip, 0)
		joints[leg + 1] = Vector3(r.leg_gap * 1.1 * e, r.knee, 0)
		joints[FOOT_L if e < 0 else FOOT_R] = Vector3(r.leg_gap * 1.1 * e, r.get("ankle", 0.1), 0)
	_hr = r.hand


## Arms and legs of clay, in the current part.
func limbs(arm: Array, arm_c: Color, leg: Array, leg_c: Color, ankle: float) -> void:
	for e in [-1.0, 1.0]:
		var a := ARM_L if e < 0 else ARM_R
		var elbow := joints[a + 1]
		s.cone(joints[a], elbow, arm[0], arm[1], arm_c, a)
		s.cone(elbow, _h[e] - _d[e] * _hr * 0.5, arm[2] if arm.size() > 3 else arm[1], arm[-1], arm_c, a + 1)
		if arm.size() > 4: # muscles
			s.ball(joints[a].lerp(elbow, 0.5) + Vector3(0, 0, -arm[0] * 0.25), Vector3.ONE * arm[4], arm_c, a)
		var l := LEG_L if e < 0 else LEG_R
		var knee := joints[l + 1]
		joints[FOOT_L if e < 0 else FOOT_R].y = ankle
		s.cone(joints[l], knee, leg[0], leg[1], leg_c, l)
		s.cone(knee, Vector3(knee.x, ankle, 0.0), leg[1], leg[2], leg_c, l + 1)


## A hand at the end of an arm: a fist around a handle running along Z, or open claws.
func hand(e: float, color: Color, fist := true, nails := Color(0, 0, 0, 0)) -> void:
	var r := _hr
	var bone := HAND_L if e < 0 else HAND_R
	var d: Vector3 = _d[e]
	var o := Vector3(-d.y, d.x, 0) * e # outwards: the back of the hand
	if o.x * e < 0.0:
		o = -o
	var c: Vector3 = _h[e]
	var z := Vector3(0, 0, 1)
	s.part(r * 0.14, 520)
	s.blend = r * 0.22
	s.cone(c - d * r * 1.3, c - d * r * 0.5 + o * r * 0.25, r * 0.62, r * 0.7, color, bone)
	s.ball(c - d * r * 0.05 + o * r * 0.45, Vector3(r * 0.62, r * 0.75, r * 0.95), color, bone)
	for i in 4 if fist else 3:
		var w: float = (i - 1.5) * 0.5 * r if fist else (i - 1.0) * 0.68 * r
		var at := c + z * w
		var f := r * (0.29 if fist else 0.33)
		if fist:
			s.limb([at + o * r * 0.6 + d * r * 0.35, at + o * r * 0.3 + d * r * 0.95, at - o * r * 0.45 + d * r * 0.85, at - o * r * 0.75 + d * r * 0.2], [f * 1.05, f, f, f * 0.85], color, bone, r * 0.12)
		else:
			var splay := z * w * 0.45
			var tip := at + splay + d * r * 2.0 - o * r * 0.55
			s.limb([at + o * r * 0.3 + d * r * 0.5, at + splay * 0.5 + d * r * 1.3 + o * r * 0.1, tip], [f * 1.1, f, f * 0.75], color, bone, r * 0.12)
			if nails.a > 0.0:
				s.cone(tip, tip + d * r * 0.55 - o * r * 0.25, f * 0.6, 0.004, nails, bone, 0.0)
	if fist:
		s.limb([c - z * r * 0.75 - d * r * 0.2, c - z * r * 1.0 - o * r * 0.45 + d * r * 0.2, c - z * r * 0.5 - o * r * 0.85 + d * r * 0.55], [r * 0.34, r * 0.31, r * 0.25], color, bone, r * 0.15)
	else:
		s.limb([c - z * r * 0.7, c - z * r * 1.35 + d * r * 0.5 - o * r * 0.3, c - z * r * 1.3 + d * r * 1.15 - o * r * 0.5], [r * 0.36, r * 0.32, r * 0.24], color, bone, r * 0.15)
	s.flush()


func hands(color: Color, fist_l := true, fist_r := true, nails := Color(0, 0, 0, 0)) -> void:
	hand(-1.0, color, fist_l, nails)
	hand(1.0, color, fist_r, nails)


## Pointed boot or bare foot.
func shoe(e: float, y: float, w: float, length: float, color: Color, cuff: Color, curl := 0.0) -> void:
	var l := FOOT_L if e < 0 else FOOT_R
	var x := joints[l].x
	s.ball(Vector3(x, y * 0.75, w * 0.35), Vector3(w * 0.95, y * 0.8, w), color, l)
	s.cone(Vector3(x, y * 0.62, 0), Vector3(x + e * w * 0.15, y * 0.55, -length * 0.62), w * 0.85, w * 0.72, color, l)
	if curl > 0.0:
		s.cone(Vector3(x + e * w * 0.15, y * 0.6, -length * 0.7), Vector3(x + e * w * 0.2, y * 0.6 + curl, -length), w * 0.5, w * 0.12, color, l)
	if cuff.a > 0.0:
		s.xf = Transform3D(Basis.IDENTITY, Vector3(x, y * 1.55, 0))
		s.ring(Vector3.ZERO, w * 0.72, w * 0.3, cuff, l, 0.004)
		s.xf = Transform3D.IDENTITY


## Eyeball with iris, pupil and glint, half covered by two eyelids. `mean` tilts the upper one.
func eye(c: Vector3, r: float, e: float, iris: Color, lid: Color, mean := 0.35, open := 0.45, white := Palette.BONE, out := 0.12) -> void:
	var f := Vector3(out * e, -0.02, -1).normalized()
	k.on(HEAD)
	k.cap(c, r, f, 1.9, white.lightened(0.5), 16, 6)
	k.cap(c, r * 1.02, f, 0.68, iris, 16, 2)
	k.cap(c, r * 1.035, f, 0.38, P.INK, 12, 2)
	k.glow = true
	k.cap(c, r * 1.05, (f + Vector3(-0.28, 0.32, 0)).normalized(), 0.15, Color.WHITE, 8, 1)
	k.glow = false
	k.cap(c, r * 1.13, Vector3(mean * e, 1.0, 0.18), PI / 2.0 - 0.1 - open * 0.55, lid, 16, 5)
	k.cap(c, r * 1.12, Vector3(-mean * 0.3 * e, -1.0, 0.1), PI / 2.0 - 0.35 - open * 0.45, lid.darkened(0.08), 16, 4)


## Frame of what the hand holds: +Y points along -Z, edges face the ground once the arm is raised.
func grip(e: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), _h[e])


func hold(e: float) -> void:
	k.on(HAND_L if e < 0 else HAND_R)
	k.xf = grip(e)


func drop() -> void:
	k.xf = Transform3D.IDENTITY
	k.metal = false
	k.glow = false


func handle(from: float, to: float, r: float, color: Color) -> void:
	k.tube(Vector3(0, from, 0), Vector3(0, to, 0), r, r * 0.92, color, 9)


func sword(e: float, length: float, w: float, color := P.STEEL.lightened(0.45), guard := P.GOLD) -> void:
	hold(e)
	handle(-w * 2.6, w * 1.7, w * 0.42, P.WOOD.darkened(0.3))
	k.metal = true
	k.ball(Vector3(0, -w * 3.0, 0), Vector3.ONE * w * 0.75, guard, 10, 6)
	k.box(Vector3(0, w * 1.8, 0), Vector3(w * 5.2, w * 0.8, w * 1.0), guard)
	k.blade(k.xf.inverse() * k.xf * Transform3D(Basis.IDENTITY, Vector3(0, w * 2.0, 0)), length, w, w * 0.24, color, color.lightened(0.35), 0.2, color.darkened(0.35))
	drop()


func axe(e: float, length: float, size: float, double := false) -> void:
	hold(e)
	handle(-length * 0.25, length * 1.02, 0.035 * size, P.WOOD)
	for i in 3:
		k.tube(Vector3(0, -length * 0.1 + i * 0.035 * size, 0), Vector3(0, -length * 0.1 + (i * 0.035 + 0.025) * size, 0), 0.043 * size, 0.043 * size, P.WOOD.darkened(0.4), 9)
	k.metal = true
	k.box(Vector3(0, length * 0.86, 0), Vector3(0.13, 0.2, 0.12) * size, P.STEEL.darkened(0.25))
	for side in [-1.0, 1.0] if double else [-1.0]:
		var pts := PackedVector2Array()
		for q in [[0.03, -0.07], [0.2, -0.14], [0.3, -0.27], [0.4, -0.13], [0.43, 0.0], [0.4, 0.13], [0.3, 0.27], [0.2, 0.14], [0.03, 0.07]]:
			pts.append(Vector2(q[0] * side, q[1]) * size)
		k.plate(pts, 0.05 * size, P.STEEL, Transform3D(Basis.IDENTITY, Vector3(0, length * 0.86, 0)), P.STEEL.lightened(0.55), 0.045 * size)
	drop()


## Row of cloth points hanging from a belt.
func skirt(y: float, r: Vector2, drop_: float, n: int, color: Color, bone := SKIRT, flare := 1.25, start := 0.0, arc := TAU, thick := 0.02) -> void:
	for i in n:
		var a := start + arc * (i + 0.5) / n
		var o := Vector3(sin(a), 0, -cos(a))
		var top := Vector3(o.x * r.x, y, o.z * r.y)
		var w := arc * maxf(r.x, r.y) / n * 0.62
		var c := color if i % 2 else color.darkened(0.12)
		s.xf = Transform3D(Basis(Vector3.UP.cross(-o).normalized(), Vector3.UP, o), top)
		s.xf.basis = s.xf.basis * Basis.from_scale(Vector3(1, 1, thick / w))
		s.cone(Vector3.ZERO, Vector3(0, -drop_, (flare - 1.0) * r.x * w / thick), w, w * 0.18, c, bone, w * 0.25)
	s.xf = Transform3D.IDENTITY


func belt(y: float, r: Vector2, thick: float, color: Color, buckle: Color, bone := ROOT) -> void:
	k.on(bone)
	var pts := []
	var rad := []
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(Vector3(sin(a) * r.x, y, -cos(a) * r.y))
		rad.append(thick)
	k.xf = Transform3D(Basis.from_scale(Vector3(1, 1.6, 1)), Vector3(0, -0.6 * y, 0))
	k.pipe(pts, rad, color, 7)
	k.xf = Transform3D.IDENTITY
	if buckle.a > 0.0:
		k.metal = true
		k.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.35, 1, 1)), Vector3(0, y, -r.y - thick * 0.6))
		k.pipe(_circle(thick * 1.9), _same(thick * 0.55, 15), buckle, 7)
		k.xf = Transform3D.IDENTITY
		k.metal = false


static func _circle(r: float, n := 14) -> Array:
	var out := []
	for i in n + 1:
		out.append(Vector3(cos(TAU * i / n) * r, 0, sin(TAU * i / n) * r))
	return out


static func _same(v: float, n: int) -> Array:
	var out := []
	out.resize(n)
	out.fill(v)
	return out


# --- Goblins ----------------------------------------------------------------------

func _goblin(id: int) -> void:
	var skin: Color = [P.GREEN, mix(P.GREEN, P.GOLD, 0.3), mix(P.GREEN, P.CYAN, 0.32)][id]
	var cloth: Color = [P.WOOD, mix(P.RED, P.WOOD, 0.35), P.VIOLET][id]
	var dark := skin.darkened(0.22)
	rig({hip = 0.3, waist = 0.38, neck = 0.63, shoulder = Vector3(0.13, 0.565, 0), spread = 0.85, upper = 0.15, fore = 0.16, hand = 0.06, leg_gap = 0.085, knee = 0.19})
	s.blend = 0.04
	s.part(0.013, 1500)
	s.ball(Vector3(0, 0.5, 0), Vector3(0.14, 0.13, 0.115), skin, CHEST)
	s.ball(Vector3(0, 0.36, -0.01), Vector3(0.14, 0.09, 0.12), skin, ROOT)
	s.cone(Vector3(0, 0.55, 0), Vector3(0, 0.68, -0.01), 0.07, 0.07, skin, CHEST)
	limbs([0.048, 0.042, 0.042, 0.036], skin, [0.066, 0.05, 0.045], skin, 0.09)
	hands(skin, id != 1, id != 1)
	s.blend = 0.02
	s.part(0.012, 700)
	for e in [-1.0, 1.0]:
		shoe(e, 0.085, 0.075, 0.19, mix(cloth, P.WOOD, 0.5).darkened(0.15), cloth.lightened(0.1), 0.07)

	# Head
	var hc := Vector3(0, 0.87, -0.01)
	s.blend = 0.05
	s.part(0.0095, 3000)
	s.ball(hc, Vector3(0.262, 0.235, 0.235), skin, HEAD)
	s.ball(Vector3(0, 1.05, 0.01), Vector3(0.13, 0.09, 0.13), skin, HEAD, 0.09)
	s.cone(Vector3(0, 1.1, 0.02), Vector3(0.02, 1.16, 0.05), 0.045, 0.028, skin, HEAD, 0.05)
	s.ball(Vector3(0, 0.735, -0.08), Vector3(0.17, 0.09, 0.14), skin, HEAD, 0.06) # jaw
	for e in [-1.0, 1.0]:
		s.ball(Vector3(0.155 * e, 0.8, -0.13), Vector3(0.085, 0.07, 0.07), skin.lightened(0.06), HEAD, 0.05)
		# Brow: low towards the nose, wrinkled above
		s.cone(Vector3(0.04 * e, 0.955, -0.225), Vector3(0.2 * e, 1.02, -0.15), 0.034, 0.03, skin, HEAD, 0.03)
		Sculpt.carve(s.cone(Vector3(0.03 * e, 1.02, -0.215), Vector3(0.15 * e, 1.075, -0.16), 0.011, 0.007, dark, HEAD, 0.012))
		Sculpt.carve(s.ball(Vector3(0.108 * e, 0.905, -0.2), Vector3(0.075, 0.07, 0.06), dark, HEAD, 0.02), false)
		# Ears: long flat cups
		s.xf = Transform3D(Basis(Vector3.UP, -0.25 * e) * Basis(Vector3.BACK, 0.22 * e), Vector3(0.21 * e, 0.88, 0.03))
		s.xf.basis = s.xf.basis * Basis.from_scale(Vector3(1, 1, 0.34))
		s.cone(Vector3.ZERO, Vector3(0.15 * e, 0.03, 0), 0.06, 0.1, skin, HEAD, 0.05)
		s.cone(Vector3(0.15 * e, 0.03, 0), Vector3(0.43 * e, 0.12, 0), 0.1, 0.012, skin, EARS, 0.05)
		Sculpt.carve(s.cone(Vector3(0.1 * e, 0.03, -0.1), Vector3(0.36 * e, 0.1, -0.05), 0.075, 0.015, mix(P.FLESH, P.RED, 0.25), EARS, 0.02))
		s.xf = Transform3D.IDENTITY
		Sculpt.carve(s.ball(Vector3(0.028 * e, 0.835, -0.315), Vector3(0.012, 0.01, 0.02), dark.darkened(0.4), HEAD, 0.008))
	s.cone(Vector3(0, 0.915, -0.225), Vector3(0, 0.86, -0.285), 0.032, 0.045, skin, HEAD, 0.03) # nose
	s.ball(Vector3(0, 0.853, -0.292), Vector3(0.05, 0.036, 0.034), skin.lightened(0.05), HEAD, 0.02)
	for e in [-1.0, 1.0]:
		s.ball(Vector3(0.042 * e, 0.85, -0.27), Vector3(0.028, 0.025, 0.03), skin, HEAD, 0.015)
		s.cone(Vector3(0, 0.762, -0.232), Vector3(0.12 * e, 0.79, -0.185), 0.02, 0.012, skin.darkened(0.08), HEAD, 0.02) # lips
		Sculpt.carve(s.cone(Vector3(0, 0.776, -0.245), Vector3(0.115 * e, 0.806, -0.195), 0.011, 0.007, P.INK, HEAD, 0.006))
	s.flush()
	for e in [-1.0, 1.0]:
		eye(Vector3(0.106 * e, 0.9, -0.178), 0.073, e, P.GOLD, skin.darkened(0.06), 0.42)
		k.on(HEAD).tube(Vector3(0.06 * e, 0.775, -0.232), Vector3(0.063 * e, 0.815, -0.24), 0.012, 0.0, P.BONE, 7)

	# Tunic
	s.blend = 0.02
	s.part(0.0105, 1700)
	s.ball(Vector3(0, 0.5, 0), Vector3(0.158, 0.13, 0.135), cloth, CHEST)
	s.ball(Vector3(0, 0.4, -0.005), Vector3(0.16, 0.08, 0.14), cloth, ROOT, 0.05)
	Sculpt.carve(s.ball(Vector3(0, 0.66, 0), Vector3(0.1, 0.07, 0.1), cloth, CHEST, 0.01), false)
	skirt(0.385, Vector2(0.145, 0.125), 0.14, 9, cloth, SKIRT, 1.45)
	for e in [-1.0, 1.0]:
		var d: Vector3 = _d[e]
		s.cone(joints[ARM_L if e < 0 else ARM_R] - d * 0.02, joints[ARM_L if e < 0 else ARM_R] + d * 0.09, 0.062, 0.068, cloth.lightened(0.05), ARM_L if e < 0 else ARM_R)
	s.part(0.009, 700) # leafy collar
	skirt(0.615, Vector2(0.075, 0.075), 0.1, 8, mix(cloth, P.GREEN, 0.45).darkened(0.15), CHEST, 2.3, 0.2, TAU, 0.016)
	s.flush()
	belt(0.4, Vector2(0.158, 0.14), 0.018, P.WOOD.darkened(0.45), P.GOLD)

	match id:
		0: # hood and two daggers
			var hood := cloth.darkened(0.15)
			s.blend = 0.05
			s.part(0.011, 2000)
			s.ball(Vector3(0, 0.93, 0.05), Vector3(0.292, 0.262, 0.262), hood, HEAD)
			s.cone(Vector3(0, 1.11, 0.1), Vector3(0.05, 1.14, 0.4), 0.14, 0.02, hood, EARS, 0.08)
			Sculpt.carve(s.ball(Vector3(0, 0.82, -0.2), Vector3(0.262, 0.25, 0.26), hood.darkened(0.3), HEAD, 0.02), false)
			for e in [-1.0, 1.0]:
				Sculpt.carve(s.cone(Vector3(0.15 * e, 0.88, 0.02), Vector3(0.5 * e, 0.98, 0.0), 0.075, 0.09, hood, HEAD, 0.01), false)
			s.flush()
			sword(1.0, 0.36, 0.034)
			sword(-1.0, 0.3, 0.031)
		1: # helmet, and a bomb hugged in both arms
			k.on(HEAD)
			k.metal = true
			k.cap(Vector3(0, 0.93, 0.02), 0.265, Vector3(0, 1, 0.15), 1.25, P.STEEL.darkened(0.2), 22, 6)
			k.xf = Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.0, 0.03))
			k.pipe(_circle(0.258, 22), _same(0.02, 23), P.GOLD, 7)
			k.xf = Transform3D.IDENTITY
			k.tube(Vector3(0, 1.17, 0.06), Vector3(0, 1.32, 0.09), 0.04, 0.0, P.GOLD, 10)
			k.on(CHEST)
			k.ball(Vector3(0, 0.5, -0.33), Vector3.ONE * 0.2, P.INK.lightened(0.12), 22, 14)
			k.lathe(Vector3(0, 0.68, -0.36), Vector3(0, 1, -0.15), PackedVector2Array([Vector2(0.07, 0), Vector2(0.07, 0.05), Vector2(0.05, 0.06), Vector2(0, 0.06)]), P.STEEL.darkened(0.3), 12)
			k.metal = false
			k.pipe([Vector3(0, 0.73, -0.365), Vector3(0.02, 0.79, -0.38), Vector3(0.06, 0.83, -0.4)], [0.013, 0.012, 0.011], P.BONE, 6)
			k.glow = true
			k.ball(Vector3(0.065, 0.84, -0.405), Vector3.ONE * 0.04, P.GOLD, 10, 6)
			k.glow = false
			drop()
		2: # feathers, bone necklace, skull staff
			k.on(EARS)
			for i in 7:
				var a := (i - 3) * 0.36
				var c: Color = [P.RED, P.GOLD, P.CYAN][i % 3]
				var from := Vector3(sin(a) * 0.17, 1.03, 0.05 + 0.03 * absf(a))
				var o := Vector3(sin(a), cos(a) + 0.35, 0.35).normalized()
				k.xf = Transform3D(Basis.looking_at(Vector3(0, 0, -1), o), from)
				k.plate(PackedVector2Array([Vector2(-0.01, 0), Vector2(-0.045, 0.12), Vector2(-0.04, 0.24), Vector2(0, 0.33), Vector2(0.04, 0.24), Vector2(0.045, 0.12), Vector2(0.01, 0)]), 0.016, c, Transform3D.IDENTITY, c.lightened(0.25), 0.012)
			k.xf = Transform3D.IDENTITY
			k.on(CHEST)
			for i in 9:
				var a := (i - 4) * 0.33
				k.ball(Vector3(sin(a) * 0.15, 0.5 + 0.09 * absf(a) * 0.8, -0.05 - cos(a) * 0.1), Vector3(0.02, 0.028, 0.02), P.BONE, 8, 5)
			staff(1.0, 0.75, P.CYAN.lerp(P.GREEN, 0.6))


func staff(e: float, length: float, glow: Color) -> void:
	hold(e)
	k.pipe([Vector3(0, -length * 0.55, 0), Vector3(0.015, -length * 0.1, 0), Vector3(-0.01, length * 0.4, 0), Vector3(0.0, length * 0.8, 0)], [0.022, 0.024, 0.024, 0.028], P.WOOD, 9)
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, length * 0.8, 0))
	k.ball(Vector3(0, 0.1, 0), Vector3(0.085, 0.085, 0.1), P.BONE, 16, 10)
	k.box(Vector3(0, 0.02, 0.05), Vector3(0.085, 0.05, 0.08), P.BONE.darkened(0.1))
	for x in [-1.0, 1.0]:
		k.glow = true
		k.ball(Vector3(0.034 * x, 0.1, 0.08), Vector3(0.024, 0.026, 0.02), glow, 8, 5)
		k.glow = false
		k.pipe([Vector3(0.07 * x, 0.13, 0), Vector3(0.14 * x, 0.18, 0), Vector3(0.13 * x, 0.28, 0)], [0.022, 0.017, 0.002], P.BONE.darkened(0.2), 7)
	k.glow = true
	k.ball(Vector3(0, 0.27, 0), Vector3.ONE * 0.045, glow, 12, 8)
	drop()


# --- Orcs -------------------------------------------------------------------------

func _orc(id: int) -> void:
	var skin: Color = [mix(P.MOSS, P.GREEN, 0.4), mix(P.MOSS, P.GOLD, 0.22), mix(P.MOSS, P.STEEL, 0.35)][id - 3]
	skin = skin.darkened(0.08)
	var cloth: Color = [P.STEEL.darkened(0.2), P.RED.darkened(0.15), P.WOOD][id - 3]
	rig({hip = 0.72, waist = 0.92, neck = 1.47, neck_z = -0.06, shoulder = Vector3(0.4, 1.34, 0), spread = 0.7, upper = 0.34, fore = 0.36, hand = 0.125, leg_gap = 0.2, knee = 0.42})
	s.blend = 0.09
	s.soft = 0.06
	s.part(0.027, 2300)
	s.ball(Vector3(0, 1.22, 0), Vector3(0.37, 0.26, 0.25), skin, CHEST)
	s.ball(Vector3(0, 0.92, -0.01), Vector3(0.29, 0.22, 0.23), skin, ROOT)
	for e in [-1.0, 1.0]:
		s.ball(Vector3(0.16 * e, 1.24, -0.15), Vector3(0.19, 0.14, 0.12), skin.lightened(0.04), CHEST, 0.04)
		s.cone(Vector3(0.12 * e, 1.44, 0.06), Vector3(0.36 * e, 1.38, 0.02), 0.13, 0.12, skin, CHEST)
		Sculpt.carve(s.ball(Vector3(0.09 * e, 0.98, -0.23), Vector3(0.02, 0.07, 0.03), skin.darkened(0.2), ROOT, 0.03))
	limbs([0.13, 0.1, 0.105, 0.09, 0.15], skin, [0.15, 0.12, 0.1], skin.darkened(0.3).lerp(P.WOOD, 0.6), 0.16)
	hands(skin)
	s.blend = 0.04
	s.part(0.026, 700)
	for e in [-1.0, 1.0]:
		shoe(e, 0.15, 0.13, 0.27, P.WOOD.darkened(0.4), P.BONE.darkened(0.25))

	var hc := Vector3(0, 1.68, -0.1)
	s.blend = 0.07
	s.part(0.0155, 2600)
	s.ball(hc, Vector3(0.235, 0.24, 0.24), skin, HEAD)
	s.cone(Vector3(0, 1.45, 0), Vector3(0, 1.58, -0.06), 0.17, 0.16, skin, HEAD)
	s.ball(Vector3(0, 1.545, -0.2), Vector3(0.215, 0.12, 0.17), skin.lightened(0.05), HEAD, 0.06) # heavy jaw
	s.cone(Vector3(0, 1.72, -0.32), Vector3(0, 1.665, -0.365), 0.04, 0.052, skin, HEAD, 0.04)
	for e in [-1.0, 1.0]:
		s.cone(Vector3(0.02 * e, 1.765, -0.325), Vector3(0.2 * e, 1.82, -0.235), 0.048, 0.042, skin.darkened(0.06), HEAD, 0.03)
		s.ball(Vector3(0.05 * e, 1.66, -0.345), Vector3(0.036, 0.032, 0.04), skin, HEAD, 0.02)
		s.ball(Vector3(0.17 * e, 1.65, -0.23), Vector3(0.07, 0.05, 0.06), skin, HEAD, 0.05)
		Sculpt.carve(s.ball(Vector3(0.1 * e, 1.735, -0.315), Vector3(0.062, 0.045, 0.05), skin.darkened(0.35), HEAD, 0.03))
		Sculpt.carve(s.ball(Vector3(0.036 * e, 1.65, -0.395), Vector3(0.015, 0.013, 0.02), P.INK, HEAD, 0.01))
		Sculpt.carve(s.cone(Vector3(0, 1.588, -0.375), Vector3(0.16 * e, 1.6, -0.29), 0.015, 0.011, P.INK, HEAD, 0.012))
		Sculpt.carve(s.cone(Vector3(0.05 * e, 1.86, -0.27), Vector3(0.14 * e, 1.88, -0.22), 0.012, 0.008, skin.darkened(0.2), HEAD, 0.015))
		s.xf = Transform3D(Basis(Vector3.UP, -0.4 * e) * Basis(Vector3.BACK, 0.3 * e) * Basis.from_scale(Vector3(1, 1, 0.38)), Vector3(0.2 * e, 1.7, -0.07))
		s.cone(Vector3.ZERO, Vector3(0.1 * e, 0.02, 0), 0.06, 0.075, skin, HEAD, 0.05)
		s.cone(Vector3(0.1 * e, 0.02, 0), Vector3(0.25 * e, 0.09, 0), 0.075, 0.01, skin, EARS, 0.05)
		Sculpt.carve(s.cone(Vector3(0.09 * e, 0.02, -0.08), Vector3(0.2 * e, 0.07, -0.04), 0.052, 0.012, mix(P.FLESH, P.RED, 0.2).darkened(0.15), EARS, 0.02))
		s.xf = Transform3D.IDENTITY
	s.flush()
	for e in [-1.0, 1.0]:
		eye(Vector3(0.1 * e, 1.733, -0.285), 0.046, e, P.RED if id == 4 else P.GOLD, skin.darkened(0.12), 0.6, 0.25)
		k.on(HEAD).pipe([Vector3(0.1 * e, 1.565, -0.345), Vector3(0.125 * e, 1.63, -0.375), Vector3(0.12 * e, 1.71, -0.37)], [0.032, 0.026, 0.001], P.BONE, 9)
	belt(0.86, Vector2(0.31, 0.26), 0.04, P.WOOD.darkened(0.5), P.GOLD)
	s.blend = 0.03
	s.part(0.022, 800)
	skirt(0.84, Vector2(0.27, 0.22), 0.3, 9, cloth if id != 3 else P.WOOD.darkened(0.1), SKIRT, 1.25, 0.0, TAU, 0.035)
	# Fur over the shoulders
	if id != 4:
		s.part(0.024, 800)
		var fur := P.WOOD.lerp(P.STONE, 0.4)
		for i in 13:
			var a := (i - 6) * 0.44
			var o := Vector3(sin(a), 0, -cos(a) * 0.72)
			s.cone(Vector3(o.x * 0.24, 1.42 + 0.03 * (i % 2), o.z * 0.2), Vector3(o.x * 0.42, 1.27 - 0.03 * (i % 2), o.z * 0.33), 0.085, 0.02, fur if i % 2 else fur.darkened(0.15), CHEST, 0.04)
	s.flush()
	for e in [-1.0, 1.0]: # bracers
		var a := FORE_L if e < 0 else FORE_R
		var d: Vector3 = _d[e]
		k.on(a)
		k.metal = id == 3
		k.lathe(_h[e] - d * 0.32, d, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.118, 0.0), Vector2(0.125, 0.02), Vector2(0.11, 0.15), Vector2(0.112, 0.17), Vector2(0.0, 0.17)]), cloth.darkened(0.15), 16)
		k.metal = false

	match id:
		3: # horned helmet, chestplate, great sword
			helmet(Vector3(0, 1.72, -0.085), 0.262, P.STEEL, P.GOLD)
			for e in [-1.0, 1.0]:
				k.on(HEAD).pipe([Vector3(0.23 * e, 1.83, -0.05), Vector3(0.36 * e, 1.87, -0.05), Vector3(0.44 * e, 1.98, -0.08), Vector3(0.42 * e, 2.12, -0.12)], [0.055, 0.05, 0.035, 0.001], P.BONE, 11)
			s.part(0.022, 800)
			s.mat = MeshKit.METAL
			s.ball(Vector3(0, 1.17, -0.02), Vector3(0.375, 0.22, 0.27), P.STEEL, CHEST)
			for e in [-1.0, 1.0]:
				s.ball(Vector3(0.16 * e, 1.22, -0.17), Vector3(0.18, 0.13, 0.12), P.STEEL, CHEST, 0.04)
				Sculpt.carve(s.ball(Vector3(0.45 * e, 1.25, 0), Vector3(0.14, 0.2, 0.3), P.STEEL, CHEST, 0.02), false)
			Sculpt.carve(s.ball(Vector3(0, 1.48, -0.08), Vector3(0.24, 0.17, 0.25), P.STEEL, CHEST, 0.02), false)
			s.mat = 1.0
			pauldrons(0.17, P.STEEL, P.GOLD, true)
			sword(1.0, 0.95, 0.075)
		4: # mohawk, war paint, two axes
			s.blend = 0.03
			s.part(0.017, 700)
			for i in 8:
				var a := -0.5 + i * 0.33
				var o := Vector3(0, cos(a), sin(a))
				s.cone(hc + o * 0.2, hc + o * (0.4 + 0.05 * sin(i * 2.1)) + Vector3(0, 0.02, 0.05), 0.055, 0.015, P.RED if i % 2 else P.RED.darkened(0.15), EARS, 0.03)
			s.flush()
			k.on(CHEST)
			for e in [-1.0, 1.0]:
				for i in 2:
					k.pipe([Vector3(0.06 * e, 1.3 - i * 0.075, -0.275), Vector3(0.19 * e, 1.27 - i * 0.075, -0.272), Vector3(0.3 * e, 1.28 - i * 0.075, -0.2)], [0.012, 0.022, 0.006], P.RED, 6)
				k.on(HEAD)
				k.pipe([Vector3(0.07 * e, 1.67, -0.33), Vector3(0.14 * e, 1.655, -0.292), Vector3(0.2 * e, 1.64, -0.225)], [0.008, 0.02, 0.006], P.RED, 6)
				k.on(CHEST)
			axe(1.0, 0.75, 1.0)
			axe(-1.0, 0.75, 1.0)
		5: # helmet, tower shield, axe
			helmet(Vector3(0, 1.72, -0.085), 0.262, P.WOOD.darkened(0.2), P.STEEL)
			k.on(HEAD)
			k.metal = true
			k.box(Vector3(0, 1.72, -0.36), Vector3(0.05, 0.26, 0.035), P.STEEL.lightened(0.1))
			pauldrons(0.16, P.WOOD, P.STEEL, false)
			axe(1.0, 0.55, 0.85)
			_shield()


func helmet(c: Vector3, r: float, color: Color, trim: Color) -> void:
	k.on(HEAD)
	k.metal = true
	k.cap(c, r, Vector3(0, 1, 0.12), 1.38, color, 22, 6)
	k.xf = Transform3D(Basis(Vector3.RIGHT, 0.12), c + Vector3(0, r * 0.19, 0.01))
	k.pipe(_circle(r * 0.985, 22), _same(r * 0.085, 23), trim, 7)
	k.xf = Transform3D.IDENTITY
	var pts := []
	for i in 9:
		var a := -0.9 + i * 0.28
		pts.append(c + Vector3(0, cos(a), sin(a)) * r * 1.0)
	k.pipe(pts, _same(r * 0.075, 9), trim, 7)
	k.metal = false


func pauldrons(r: float, color: Color, trim: Color, spike: bool) -> void:
	k.metal = true
	for e in [-1.0, 1.0]:
		var a := ARM_L if e < 0 else ARM_R
		var c := joints[a]
		var up := Vector3(0.75 * e, 1, 0).normalized()
		k.on(a)
		k.cap(c - up * r * 0.25, r * 1.12, up, 1.35, color, 16, 5)
		k.xf = Transform3D(Basis(Vector3.BACK.cross(up).normalized(), up, Vector3.BACK).orthonormalized(), c)
		k.pipe(_circle(r * 1.08, 16), _same(r * 0.1, 17), trim, 7)
		k.xf = Transform3D.IDENTITY
		if spike:
			k.tube(c + up * r * 0.75, c + up * r * 1.75, r * 0.3, 0.0, P.BONE, 10)
	k.metal = false


## Tower shield on the left forearm: it stands upright once that arm is raised.
func _shield() -> void:
	var d: Vector3 = _d[-1.0]
	var o := Vector3(d.y, -d.x, 0) * 1.0 # towards the outside of the arm
	if o.x > 0.0:
		o = -o
	k.on(FORE_L)
	# x across, y along -Z (up once raised), z facing the enemy (along the arm)
	var across := o
	k.xf = Transform3D(Basis(across, Vector3(0, 0, -1), across.cross(Vector3(0, 0, -1))), _h[-1.0] + d * 0.17 - o * 0.2)
	var face := signf(k.xf.basis.z.dot(d))
	var pts := PackedVector2Array([Vector2(-0.42, 0.55), Vector2(-0.2, 0.68), Vector2(0, 0.72), Vector2(0.2, 0.68), Vector2(0.42, 0.55), Vector2(0.44, 0.1), Vector2(0.36, -0.35), Vector2(0.2, -0.62), Vector2(0, -0.78), Vector2(-0.2, -0.62), Vector2(-0.36, -0.35), Vector2(-0.44, 0.1)])
	k.plate(pts, 0.09, P.RED.darkened(0.1), Transform3D.IDENTITY, P.RED.darkened(0.3), 0.03)
	k.metal = true
	var rim := []
	for i in pts.size() + 1:
		rim.append(Vector3(pts[i % pts.size()].x, pts[i % pts.size()].y, 0))
	k.pipe(rim, _same(0.045, rim.size()), P.GOLD, 8)
	k.cap(Vector3(0, 0, face * -0.02), 0.2, Vector3(0, 0, face), 1.3, P.GOLD, 18, 5)
	k.tube(Vector3(0, 0, face * 0.15), Vector3(0, 0, face * 0.3), 0.06, 0.0, P.STEEL.lightened(0.3), 10)
	for i in 6:
		var a := TAU * i / 6.0
		k.ball(Vector3(cos(a) * 0.3, sin(a) * 0.42, face * 0.05), Vector3.ONE * 0.03, P.GOLD, 8, 5)
	drop()


# --- Ogres ------------------------------------------------------------------------

func _ogre(id: int) -> void:
	var skin: Color = [P.FLESH, mix(P.FLESH, P.VIOLET, 0.32), mix(P.FLESH, P.RED, 0.16)][id - 6]
	skin = skin.darkened(0.05)
	var fat := 1.18 if id == 8 else 1.0
	rig({hip = 1.0, waist = 1.45, neck = 2.62, neck_z = -0.25, shoulder = Vector3(0.88, 2.3, -0.05), spread = 0.55, upper = 0.72, fore = 0.78, hand = 0.3, leg_gap = 0.44, knee = 0.56})
	s.blend = 0.2
	s.soft = 0.13
	s.part(0.056, 2600)
	s.ball(Vector3(0, 2.1, 0.02), Vector3(0.88, 0.62, 0.62), skin, CHEST)
	s.ball(Vector3(0, 1.45, -0.18), Vector3(0.86 * fat, 0.66, 0.78 * fat), skin.lightened(0.07), ROOT)
	s.cone(Vector3(-0.5, 2.45, 0.12), Vector3(0.5, 2.45, 0.12), 0.32, 0.32, skin, CHEST)
	for e in [-1.0, 1.0]:
		s.ball(Vector3(0.36 * e, 2.12, -0.45), Vector3(0.36, 0.24, 0.2), skin.lightened(0.05), CHEST, 0.08)
	Sculpt.carve(s.ball(Vector3(0, 1.38, -0.97 * (0.6 + 0.4 * fat) - 0.05), Vector3(0.05, 0.06, 0.09), skin.darkened(0.3), ROOT, 0.05))
	limbs([0.29, 0.23, 0.27, 0.22, 0.31], skin, [0.36, 0.29, 0.25], skin.darkened(0.04), 0.24)
	hands(skin, id != 7, id != 7)
	s.blend = 0.08
	s.part(0.05, 900)
	for e in [-1.0, 1.0]: # bare feet
		var l := FOOT_L if e < 0 else FOOT_R
		var x := joints[l].x
		s.ball(Vector3(x, 0.18, -0.02), Vector3(0.28, 0.2, 0.32), skin.darkened(0.06), l)
		for i in 3:
			s.ball(Vector3(x + (i - 1) * 0.17, 0.12, -0.36 + 0.04 * absf(i - 1.0)), Vector3(0.105, 0.11, 0.14), skin, l, 0.03)
			s.ball(Vector3(x + (i - 1) * 0.17, 0.17, -0.45 + 0.04 * absf(i - 1.0)), Vector3(0.06, 0.05, 0.05), P.BONE.darkened(0.15), l, 0.0)

	var hc := Vector3(0, 2.98, -0.42)
	s.blend = 0.13
	s.part(0.028, 2800)
	s.ball(hc, Vector3(0.45, 0.42, 0.42), skin, HEAD)
	s.cone(Vector3(0, 2.6, -0.1), Vector3(0, 2.8, -0.3), 0.36, 0.34, skin, HEAD)
	s.ball(Vector3(0, 2.74, -0.62), Vector3(0.42, 0.22, 0.3), skin.lightened(0.05), HEAD, 0.09)
	s.ball(Vector3(0, 2.99, -0.86), Vector3(0.14, 0.12, 0.13), mix(skin, P.RED, 0.18), HEAD, 0.05)
	for e in [-1.0, 1.0]:
		s.cone(Vector3(0.03 * e, 3.17, -0.8), Vector3(0.36 * e, 3.23, -0.62), 0.085, 0.07, skin.darkened(0.08), HEAD, 0.05)
		s.ball(Vector3(0.1 * e, 2.96, -0.82), Vector3(0.075, 0.065, 0.08), mix(skin, P.RED, 0.12), HEAD, 0.03)
		s.ball(Vector3(0.3 * e, 2.92, -0.65), Vector3(0.14, 0.1, 0.12), skin.lightened(0.03), HEAD, 0.08)
		Sculpt.carve(s.ball(Vector3(0.17 * e, 3.09, -0.79), Vector3(0.1, 0.08, 0.09), skin.darkened(0.25), HEAD, 0.05))
		Sculpt.carve(s.ball(Vector3(0.065 * e, 2.94, -0.95), Vector3(0.028, 0.025, 0.04), P.INK, HEAD, 0.015))
		s.xf = Transform3D(Basis(Vector3.UP, -0.5 * e) * Basis.from_scale(Vector3(1, 1, 0.4)), Vector3(0.43 * e, 3.0, -0.34))
		s.ball(Vector3(0.06 * e, 0.02, 0), Vector3(0.14, 0.18, 0.16), skin, HEAD, 0.05)
		Sculpt.carve(s.ball(Vector3(0.07 * e, 0.02, -0.14), Vector3(0.08, 0.12, 0.12), skin.darkened(0.25), HEAD, 0.03))
		s.xf = Transform3D.IDENTITY
		if id != 8:
			Sculpt.carve(s.cone(Vector3(0, 2.795, -0.93), Vector3(0.3 * e, 2.83, -0.76), 0.028, 0.02, P.INK, HEAD, 0.02))
	if id == 8: # gaping mouth
		Sculpt.carve(s.ball(Vector3(0, 2.76, -0.92), Vector3(0.28, 0.15, 0.22), P.RED.darkened(0.55), HEAD, 0.04))
	Sculpt.carve(s.cone(Vector3(-0.2, 3.32, -0.62), Vector3(0.2, 3.32, -0.62), 0.022, 0.022, skin.darkened(0.2), HEAD, 0.03))
	s.flush()
	for e in [-1.0, 1.0]:
		eye(Vector3(0.17 * e, 3.09, -0.735), 0.082, e, mix(P.GOLD, P.GREEN, 0.3) if id != 8 else P.CYAN, skin.darkened(0.12), 0.4, 0.35)
		k.on(HEAD)
		if id == 8:
			for i in 3:
				k.tube(Vector3((0.05 + i * 0.075) * e, 2.655 + i * 0.02, -0.96 + i * 0.045), Vector3((0.05 + i * 0.075) * e, 2.74 + i * 0.02, -0.97 + i * 0.045), 0.035, 0.012, P.BONE, 8)
				k.tube(Vector3((0.05 + i * 0.075) * e, 2.875 - i * 0.012, -0.94 + i * 0.045), Vector3((0.05 + i * 0.075) * e, 2.81 - i * 0.012, -0.95 + i * 0.045), 0.032, 0.01, P.BONE, 8)
		else:
			k.pipe([Vector3(0.2 * e, 2.73, -0.85), Vector3(0.235 * e, 2.86, -0.92), Vector3(0.23 * e, 3.0, -0.92)], [0.06, 0.05, 0.002], P.BONE, 10)

	var cloth: Color = [P.WOOD, P.STEEL.darkened(0.25), P.WOOD.darkened(0.3)][id - 6]
	belt(1.05, Vector2(0.78, 0.72) * Vector2(fat, fat), 0.09, P.WOOD.darkened(0.5), P.GOLD if id != 6 else P.BONE)
	s.blend = 0.06
	s.part(0.05, 900)
	skirt(1.03, Vector2(0.7, 0.62) * fat, 0.5, 10, cloth, SKIRT, 1.12, 0.0, TAU, 0.07)
	s.flush()

	match id:
		6: # club, topknot, bone necklace
			hold(1.0)
			var wood := P.WOOD.darkened(0.1)
			k.lathe(Vector3(0, -0.45, 0), Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0.02), Vector2(0.14, 0.08), Vector2(0.1, 0.14), Vector2(0.1, 0.8), Vector2(0.17, 1.3), Vector2(0.28, 1.75), Vector2(0.31, 2.1), Vector2(0.24, 2.3), Vector2(0.0, 2.36)]), wood, 16)
			for i in 3:
				k.metal = true
				k.lathe(Vector3(0, 0.75 + i * 0.36, 0), Vector3.UP, PackedVector2Array([Vector2(0.17 + i * 0.055, 0), Vector2(0.21 + i * 0.055, 0.02), Vector2(0.215 + i * 0.055, 0.1), Vector2(0.18 + i * 0.055, 0.12)]), P.STEEL, 16)
			for i in 9:
				var a := i * 2.4
				var y := 1.0 + (i % 3) * 0.33
				var o := Vector3(cos(a), 0, sin(a))
				k.tube(Vector3(0, y, 0) + o * 0.22, Vector3(0, y, 0) + o * 0.52, 0.07, 0.0, P.STEEL.lightened(0.35), 9)
			drop()
			s.part(0.034, 500)
			s.cone(Vector3(0, 3.34, -0.36), Vector3(0, 3.52, -0.3), 0.08, 0.12, P.INK.lightened(0.1), EARS)
			s.cone(Vector3(0, 3.52, -0.3), Vector3(0, 3.5, 0.08), 0.12, 0.03, P.INK.lightened(0.1), EARS)
			s.flush()
			k.on(CHEST)
			for i in 9:
				var a := (i - 4) * 0.3
				k.pipe([Vector3(sin(a) * 0.62, 2.36 - cos(a) * 0.14, -0.2 - cos(a) * 0.48), Vector3(sin(a) * 0.68, 2.24 - cos(a) * 0.2, -0.24 - cos(a) * 0.5), Vector3(sin(a) * 0.66, 2.12 - cos(a) * 0.2, -0.26 - cos(a) * 0.5)], [0.045, 0.04, 0.003], P.BONE, 8)
		7: # ram-horned helmet and spiked shoulders
			k.on(HEAD)
			k.metal = true
			k.cap(Vector3(0, 3.03, -0.42), 0.47, Vector3(0, 1, 0.05), 1.35, P.STEEL.darkened(0.15), 22, 6)
			k.box(Vector3(0, 3.36, -0.72), Vector3(0.62, 0.3, 0.22), P.STEEL, Basis(Vector3.RIGHT, -0.75))
			for i in 3:
				k.ball(Vector3(-0.22 + i * 0.22, 3.42, -0.84), Vector3.ONE * 0.05, P.GOLD, 8, 5)
			k.metal = false
			for e in [-1.0, 1.0]:
				var pts := []
				var rad := []
				for i in 13:
					var a := i * 0.42
					var r := 0.36 - i * 0.012
					pts.append(Vector3((0.42 + i * 0.028) * e, 3.16 + sin(a + 0.9) * r, -0.35 - cos(a + 0.9) * r * -1.0 - 0.1))
					rad.append(0.19 * (1.0 - i / 12.5))
				k.pipe(pts, rad, P.BONE.darkened(0.08), 12)
			pauldrons(0.42, P.STEEL.darkened(0.1), P.GOLD, true)
		8: # chef's hat, apron, cleaver
			s.blend = 0.08
			s.part(0.045, 700)
			var white := P.BONE.lightened(0.35)
			s.cyl(Vector3(0, 3.46, -0.38), 0.32, 0.14, 0.04, white, HEAD)
			for i in 6:
				var a := TAU * i / 6.0
				s.ball(Vector3(cos(a) * 0.24, 3.72, -0.38 + sin(a) * 0.24), Vector3(0.24, 0.22, 0.24), white, EARS)
			s.part(0.05, 700)
			s.ball(Vector3(0, 1.45, -0.18), Vector3(0.88 * fat, 0.68, 0.81 * fat), white, ROOT)
			s.ball(Vector3(0, 2.05, -0.03), Vector3(0.82, 0.55, 0.66), white, CHEST)
			for e in [-1.0, 1.0]:
				Sculpt.carve(s.box(Vector3(0.95 * e, 1.8, 0), Vector3(0.38, 1.4, 1.4), 0.1, white, ROOT, 0.05), false)
			Sculpt.carve(s.box(Vector3(0, 1.8, 0.75), Vector3(1.4, 1.4, 0.95), 0.1, white, ROOT, 0.05), false)
			Sculpt.carve(s.box(Vector3(0, 2.75, 0), Vector3(1.4, 0.45, 1.4), 0.1, white, CHEST, 0.05), false)
			for q in [[0.2, 1.5, 0.12], [-0.25, 1.25, 0.09], [0.05, 1.85, 0.07], [0.35, 1.2, 0.06]]:
				Sculpt.paint(s.ball(Vector3(q[0], q[1], -1.0), Vector3(q[2], q[2] * 1.4, 0.4), P.RED.darkened(0.2), ROOT))
			s.flush()
			hold(1.0)
			handle(-0.3, 0.42, 0.075, P.WOOD.darkened(0.2))
			k.metal = true
			k.plate(PackedVector2Array([Vector2(-0.62, 0.42), Vector2(-0.66, 1.0), Vector2(-0.6, 1.5), Vector2(0.12, 1.5), Vector2(0.12, 0.42)]), 0.07, P.STEEL.lightened(0.15), Transform3D.IDENTITY, P.STEEL.lightened(0.6), 0.07)
			drop()


# --- Skeletons ----------------------------------------------------------------------

func _bone(a: Vector3, b: Vector3, r: float, bone: int, color: Color) -> void:
	s.cone(a, b, r * 0.72, r * 0.66, color, bone, r * 0.5)
	var side := Vector3(r * 0.55, 0, 0)
	for p in [a, b]:
		s.ball(p + side, Vector3.ONE * r, color, bone, r * 0.6)
		s.ball(p - side, Vector3.ONE * r, color, bone, r * 0.6)


func _skeleton(id: int) -> void:
	var knight := id == 10
	var bone := P.BONE if not knight else mix(P.BONE, P.STONE, 0.35)
	var cloth: Color = P.RED.darkened(0.35) if not knight else P.VIOLET.darkened(0.35)
	rig({hip = 0.76, waist = 0.92, neck = 1.36, shoulder = Vector3(0.25, 1.27, 0), spread = 0.7, upper = 0.28, fore = 0.29, hand = 0.082, leg_gap = 0.115, knee = 0.43})
	s.blend = 0.03
	s.soft = 0.02
	s.part(0.0155, 3400)
	for e in [-1.0, 1.0]:
		var a := ARM_L if e < 0 else ARM_R
		var l := LEG_L if e < 0 else LEG_R
		_bone(joints[a], joints[a + 1], 0.043, a, bone)
		_bone(joints[a + 1], _h[e] - _d[e] * 0.09, 0.037, a + 1, bone)
		_bone(joints[l], joints[l + 1], 0.05, l, bone)
		var ankle := Vector3(joints[l + 1].x, 0.1, 0.01)
		_bone(joints[l + 1], ankle, 0.043, l + 1, bone)
		var foot := FOOT_L if e < 0 else FOOT_R
		s.ball(Vector3(ankle.x, 0.055, 0.03), Vector3(0.05, 0.05, 0.06), bone, foot)
		for i in 3:
			s.cone(Vector3(ankle.x, 0.06, 0), Vector3(ankle.x + (i - 1) * 0.045, 0.03, -0.17), 0.032, 0.026, bone, foot, 0.012)
		# Pelvis, collarbones, ribs
		s.xf = Transform3D(Basis(Vector3.UP, 0.4 * e) * Basis.from_scale(Vector3(1, 1, 0.55)), Vector3(0.085 * e, 0.8, 0))
		s.ball(Vector3.ZERO, Vector3(0.1, 0.09, 0.12), bone, ROOT)
		Sculpt.carve(s.ball(Vector3(0.02 * e, 0.02, -0.1), Vector3(0.055, 0.05, 0.09), bone.darkened(0.45), ROOT, 0.02))
		s.xf = Transform3D.IDENTITY
		s.cone(Vector3(0.02 * e, 1.29, -0.1), Vector3(0.24 * e, 1.31, -0.02), 0.026, 0.032, bone, CHEST)
		for i in 4:
			var y := 1.24 - i * 0.078
			var w := 0.17 - 0.012 * absf(i - 1.0)
			s.limb([Vector3(0.0, y + 0.035, 0.1), Vector3(w * 0.85 * e, y + 0.025, 0.075), Vector3(w * 1.05 * e, y - 0.01, -0.02), Vector3(w * 0.65 * e, y - 0.03, -0.115), Vector3(0.025 * e, y - 0.015, -0.14)], [0.022, 0.024, 0.024, 0.023, 0.02], bone, CHEST, 0.01)
	s.cone(Vector3(0, 1.26, -0.135), Vector3(0, 1.02, -0.135), 0.032, 0.022, bone, CHEST, 0.02) # breastbone
	for i in 9:
		s.ball(Vector3(0, 0.82 + i * 0.065, 0.075 - 0.03 * sin(i * 0.4)), Vector3(0.04, 0.03, 0.045), bone, ROOT if i < 2 else CHEST, 0.012)
	hands(bone)

	# Skull
	var hc := Vector3(0, 1.62, -0.01)
	s.blend = 0.04
	s.part(0.0105, 2600)
	s.ball(hc + Vector3(0, 0.03, 0.01), Vector3(0.2, 0.185, 0.21), bone, HEAD)
	s.ball(Vector3(0, 1.53, -0.12), Vector3(0.125, 0.085, 0.1), bone, HEAD, 0.05)
	s.box(Vector3(0, 1.435, -0.105), Vector3(0.095, 0.035, 0.085), 0.03, bone.darkened(0.05), HEAD, 0.012) # jaw
	for e in [-1.0, 1.0]:
		s.cone(Vector3(0.09 * e, 1.44, -0.06), Vector3(0.13 * e, 1.53, 0.0), 0.032, 0.035, bone.darkened(0.05), HEAD, 0.02)
		s.cone(Vector3(0.07 * e, 1.555, -0.19), Vector3(0.175 * e, 1.565, -0.08), 0.03, 0.026, bone, HEAD, 0.02) # cheekbone
		s.cone(Vector3(0.025 * e, 1.665, -0.205), Vector3(0.15 * e, 1.7, -0.155), 0.028, 0.022, bone, HEAD, 0.025)
		Sculpt.carve(s.ball(Vector3(0.082 * e, 1.62, -0.195), Vector3(0.056, 0.058, 0.075), P.INK, HEAD, 0.014))
		Sculpt.carve(s.cone(Vector3(0.012 * e, 1.572, -0.225), Vector3(0.02 * e, 1.545, -0.225), 0.012, 0.015, P.INK, HEAD, 0.008))
	Sculpt.carve(s.cone(Vector3(0.05, 1.83, 0.02), Vector3(0.075, 1.75, -0.13), 0.004, 0.009, P.INK, HEAD, 0.004)) # crack
	Sculpt.carve(s.cone(Vector3(0.075, 1.75, -0.13), Vector3(0.12, 1.72, -0.14), 0.007, 0.002, P.INK, HEAD, 0.004))
	s.flush()
	k.on(HEAD)
	for i in 6:
		var x := (i - 2.5) * 0.031
		k.box(Vector3(x, 1.494, -0.193 + absf(x) * 0.35), Vector3(0.027, 0.045, 0.022), P.BONE.lightened(0.3))
		k.box(Vector3(x, 1.458, -0.186 + absf(x) * 0.35), Vector3(0.025, 0.03, 0.02), P.BONE.lightened(0.15))
	k.glow = true
	for e in [-1.0, 1.0]:
		k.ball(Vector3(0.082 * e, 1.62, -0.175), Vector3.ONE * 0.027, P.RED if knight else P.CYAN, 10, 6)
	k.glow = false

	if not knight:
		s.blend = 0.02 # headband and torn sash
		s.part(0.0125, 900)
		s.xf = Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(1, 1.5, 1.04)), Vector3(0, 1.715, 0.0))
		s.ring(Vector3.ZERO, 0.19, 0.02, cloth, HEAD)
		s.xf = Transform3D.IDENTITY
		s.limb([Vector3(0.02, 1.7, 0.2), Vector3(0.08, 1.62, 0.28), Vector3(0.1, 1.5, 0.3)], [0.03, 0.028, 0.012], cloth, EARS)
		s.limb([Vector3(-0.02, 1.7, 0.2), Vector3(-0.03, 1.6, 0.3), Vector3(-0.08, 1.46, 0.34)], [0.03, 0.026, 0.01], cloth.darkened(0.12), EARS)
		skirt(0.82, Vector2(0.15, 0.12), 0.24, 7, cloth, SKIRT, 1.2, 0.3)
		s.flush()
		belt(0.82, Vector2(0.17, 0.135), 0.022, P.WOOD.darkened(0.3), P.GOLD)
		sword(1.0, 0.72, 0.045)
		k.on(FORE_L) # round shield
		var d: Vector3 = _d[-1.0]
		var o := Vector3(-cos(0.7), -sin(0.7), 0)
		var at: Vector3 = _h[-1.0] - d * 0.05 + o * 0.09
		k.lathe(at, o, PackedVector2Array([Vector2(0, -0.02), Vector2(0.28, -0.035), Vector2(0.28, 0.0), Vector2(0.2, 0.03), Vector2(0, 0.05)]), P.WOOD, 24)
		k.metal = true
		k.xf = Transform3D(Basis(Vector3.BACK.cross(o).normalized(), o, Vector3.BACK).orthonormalized(), at - o * 0.015)
		k.pipe(_circle(0.28, 24), _same(0.026, 25), P.STEEL, 7)
		k.cap(Vector3(0, 0.0, 0), 0.1, Vector3.UP, 1.3, P.STEEL.lightened(0.15), 14, 4)
		drop()
	else:
		var plate := mix(P.STEEL, P.INK, 0.35)
		s.blend = 0.04
		s.mat = MeshKit.METAL
		s.part(0.018, 1200)
		s.ball(Vector3(0, 1.14, -0.02), Vector3(0.23, 0.21, 0.19), plate, CHEST)
		s.cone(Vector3(0, 1.28, -0.16), Vector3(0, 1.0, -0.21), 0.05, 0.03, plate, CHEST)
		s.ball(Vector3(0, 0.9, 0), Vector3(0.18, 0.1, 0.16), plate.darkened(0.15), ROOT)
		for e in [-1.0, 1.0]:
			s.cone(Vector3(0.03 * e, 1.0, -0.19), Vector3(0.19 * e, 1.08, -0.1), 0.018, 0.014, P.GOLD, CHEST, 0.01)
			var l := SHIN_L if e < 0 else SHIN_R
			s.cone(joints[l] + Vector3(0, 0.0, -0.02), Vector3(joints[l].x, 0.14, 0.0), 0.078, 0.066, plate, l, 0.02)
			s.ball(joints[l] + Vector3(0, 0.02, -0.05), Vector3(0.06, 0.07, 0.05), plate.lightened(0.15), l, 0.01)
		s.mat = 1.0
		s.part(0.02, 1000) # torn cape
		s.xf = Transform3D(Basis(Vector3.RIGHT, 0.14) * Basis.from_scale(Vector3(1, 1, 0.12)), Vector3(0, 1.28, 0.19))
		for i in 5:
			var x := (i - 2) * 0.115
			s.cone(Vector3(x * 0.75, 0, 0), Vector3(x * 1.25, -0.9 - 0.12 * (i % 2) , 0), 0.1, 0.045, cloth if i % 2 else cloth.lightened(0.07), CAPE, 0.06)
		s.xf = Transform3D.IDENTITY
		s.flush()
		pauldrons(0.13, plate.lightened(0.1), P.GOLD, false)
		k.on(HEAD)
		k.metal = true
		k.cap(Vector3(0, 1.66, 0.005), 0.222, Vector3(0, 1, 0.22), 1.42, plate, 20, 6)
		k.box(Vector3(0, 1.66, -0.225), Vector3(0.035, 0.16, 0.03), plate.lightened(0.15))
		k.xf = Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.7, 0.01))
		k.pipe(_circle(0.22, 20), _same(0.018, 21), P.GOLD, 7)
		for i in 5: # crown
			var a := PI + (i - 2) * 0.55
			k.tube(Vector3(sin(a) * 0.215, 0.0, cos(a) * 0.215), Vector3(sin(a) * 0.235, 0.13 if i != 2 else 0.18, cos(a) * 0.235), 0.03, 0.0, P.GOLD, 8)
		k.xf = Transform3D.IDENTITY
		k.metal = false
		sword(1.0, 1.25, 0.075, mix(P.STEEL, P.CYAN, 0.25).lightened(0.2))


# --- Zombies ------------------------------------------------------------------------

func _zombie(id: int) -> void:
	var skin: Color = [mix(P.MOSS, P.BONE, 0.38), mix(P.MOSS, P.GOLD, 0.35), mix(P.GREEN, P.BONE, 0.35)][id - 11]
	var shirt: Color = [mix(P.VIOLET, P.STONE, 0.55), P.RED.darkened(0.25), P.STEEL][id - 11]
	var pants := mix(P.STEEL, P.INK, 0.5)
	var big := id == 13
	if big:
		rig({hip = 0.62, waist = 0.85, neck = 1.38, neck_z = -0.06, shoulder = Vector3(0.4, 1.22, 0), spread = 0.95, upper = 0.24, fore = 0.27, hand = 0.09, leg_gap = 0.2, knee = 0.36})
	else:
		rig({hip = 0.66, waist = 0.82, neck = 1.24, neck_z = -0.03, shoulder = Vector3(0.21, 1.15, 0), spread = 0.7, upper = 0.27, fore = 0.29, hand = 0.082, leg_gap = 0.11, knee = 0.38})
	s.blend = 0.06
	s.soft = 0.045
	s.part(0.019 if not big else 0.026, 2000)
	if big:
		s.ball(Vector3(0, 0.95, -0.03), Vector3(0.52, 0.45, 0.48), skin, ROOT, 0.1)
		s.ball(Vector3(0, 1.18, 0), Vector3(0.4, 0.22, 0.32), skin, CHEST, 0.12)
		Sculpt.carve(s.cone(Vector3(0.02, 1.25, -0.47), Vector3(-0.02, 0.7, -0.52), 0.014, 0.014, P.RED.darkened(0.45), ROOT, 0.03)) # seam
	else:
		s.ball(Vector3(0, 1.04, 0), Vector3(0.2, 0.19, 0.145), skin, CHEST)
		s.ball(Vector3(0, 0.78, 0), Vector3(0.165, 0.14, 0.13), skin, ROOT)
	limbs([0.07, 0.055, 0.057, 0.048], skin, [0.092, 0.075, 0.062], pants, 0.12)
	hands(skin, false, false, P.INK.lightened(0.2))
	s.blend = 0.03
	s.part(0.018, 700)
	shoe(-1.0, 0.1, 0.08, 0.2, P.WOOD.darkened(0.35), Color(0, 0, 0, 0))
	var x := joints[FOOT_R].x # one shoe is lost
	s.ball(Vector3(x, 0.07, 0.0), Vector3(0.07, 0.065, 0.085), skin.darkened(0.08), FOOT_R)
	for i in 3:
		s.cone(Vector3(x + (i - 1) * 0.025, 0.06, -0.05), Vector3(x + (i - 1) * 0.052, 0.035, -0.16), 0.036, 0.03, skin, FOOT_R, 0.015)

	var hc := Vector3(0, 1.5 if not big else 1.6, -0.03 if not big else -0.08)
	s.blend = 0.05
	s.part(0.0115, 3000)
	s.xf = Transform3D(Basis(Vector3.BACK, 0.06), hc)
	s.ball(Vector3(0, 0.03, 0.01), Vector3(0.195, 0.2, 0.2), skin, HEAD)
	s.cone(Vector3(0, -0.28, 0.03), Vector3(0, -0.12, 0.02), 0.075, 0.085, skin, HEAD)
	s.ball(Vector3(0, -0.115, -0.09), Vector3(0.14, 0.085, 0.115), skin, HEAD, 0.05)
	s.cone(Vector3(0, 0.02, -0.19), Vector3(0, -0.03, -0.215), 0.02, 0.03, skin, HEAD, 0.02)
	Sculpt.carve(s.ball(Vector3(0.01, -0.105, -0.19), Vector3(0.085, 0.05, 0.075), P.RED.darkened(0.6), HEAD, 0.02)) # mouth
	for e in [-1.0, 1.0]:
		s.ball(Vector3(0.12 * e, -0.035, -0.13), Vector3(0.05, 0.035, 0.045), skin.lightened(0.05), HEAD, 0.03)
		s.cone(Vector3(0.02 * e, 0.095, -0.195), Vector3(0.14 * e, 0.105 + 0.02 * e, -0.14), 0.025, 0.02, skin.darkened(0.08), HEAD, 0.02)
		Sculpt.carve(s.ball(Vector3(0.078 * e, 0.045, -0.185), Vector3(0.052, 0.048, 0.05), skin.darkened(0.45).lerp(P.VIOLET, 0.25), HEAD, 0.02))
		Sculpt.carve(s.ball(Vector3(0.013 * e, -0.035, -0.245), Vector3(0.009, 0.012, 0.02), P.INK, HEAD, 0.006))
		s.xf = Transform3D(Basis(Vector3.BACK, 0.06), hc) * Transform3D(Basis(Vector3.UP, -0.5 * e) * Basis.from_scale(Vector3(1, 1, 0.42)), Vector3(0.19 * e, 0.01, 0.01))
		s.ball(Vector3(0.02 * e, 0, 0), Vector3(0.045, 0.06, 0.06), skin, HEAD, 0.02)
		Sculpt.carve(s.ball(Vector3(0.025 * e, 0, -0.05), Vector3(0.025, 0.038, 0.045), skin.darkened(0.3), HEAD, 0.01))
		s.xf = Transform3D(Basis(Vector3.BACK, 0.06), hc)
	Sculpt.carve(s.ball(Vector3(0.1, 0.2, -0.03), Vector3(0.105, 0.075, 0.105), P.RED.darkened(0.4), HEAD, 0.012)) # open skull
	for i in 6: # brain
		var a := i * 1.05
		s.ball(Vector3(0.088 + cos(a) * 0.042, 0.152 + 0.012 * (i % 2), -0.03 + sin(a) * 0.045), Vector3(0.037, 0.034, 0.037), mix(P.FLESH, P.RED, 0.35), HEAD, 0.007)
	Sculpt.carve(s.cone(Vector3(-0.17, 0.1, -0.12), Vector3(-0.1, -0.08, -0.19), 0.006, 0.006, P.RED.darkened(0.4), HEAD, 0.006)) # scar
	s.xf = Transform3D.IDENTITY
	s.flush()
	eye(hc + Vector3(-0.078, 0.042, -0.155), 0.053, -1.0, P.GOLD, skin.darkened(0.2), 0.1, 0.75, mix(P.BONE, P.GOLD, 0.35))
	eye(hc + Vector3(0.078, 0.052, -0.155), 0.044, 1.0, P.RED, skin.darkened(0.2), -0.2, 0.35, mix(P.BONE, P.GOLD, 0.35))
	k.on(HEAD)
	for q in [[-0.05, 1, 0.03], [-0.015, 1, 0.022], [0.045, 1, 0.032], [-0.03, -1, 0.026], [0.03, -1, 0.03], [0.062, -1, 0.02]]:
		var p := hc + Vector3(q[0], -0.105 + 0.045 * q[1], -0.185 + absf(q[0]) * 0.3)
		k.tube(p, p - Vector3(0, q[2] * q[1], 0), 0.013, 0.006, P.BONE.lerp(P.GOLD, 0.25), 7)
	for i in 3: # stitches across the scar
		var p := hc + Vector3(-0.155 + i * 0.026, 0.055 - i * 0.055, -0.145 - i * 0.022)
		k.tube(p + Vector3(-0.026, -0.008, 0), p + Vector3(0.024, 0.01, -0.012), 0.0055, 0.0055, P.INK, 5)

	# Torn shirt
	s.blend = 0.03
	if not big:
		s.part(0.0155, 1500)
		s.ball(Vector3(0, 1.03, 0), Vector3(0.222, 0.19, 0.165), shirt, CHEST)
		s.ball(Vector3(0, 0.84, 0), Vector3(0.188, 0.12, 0.15), shirt, ROOT, 0.06)
		skirt(0.82, Vector2(0.165, 0.13), 0.15, 8, shirt, SKIRT, 1.2)
		for e in [-1.0, 1.0]:
			var a := ARM_L if e < 0 else ARM_R
			s.cone(joints[a], joints[a] + _d[e] * (0.14 if e < 0 else 0.22), 0.082, 0.08, shirt.lightened(0.05), a)
		Sculpt.carve(s.ball(Vector3(0, 1.25, -0.04), Vector3(0.12, 0.09, 0.14), shirt, CHEST, 0.01), false)
		Sculpt.carve(s.ball(Vector3(0.1, 0.98, -0.17), Vector3(0.055, 0.075, 0.08), shirt.darkened(0.3), CHEST, 0.008))
		Sculpt.carve(s.ball(Vector3(-0.13, 0.86, -0.13), Vector3(0.04, 0.05, 0.08), shirt.darkened(0.3), ROOT, 0.008))
		s.flush()
	match id:
		11: # greasy hair, tie
			s.blend = 0.025
			s.part(0.015, 800)
			for i in 9:
				var a := -0.4 + i * 0.52
				var o := Vector3(-cos(a) * 0.9, 0, sin(a) + 0.2)
				s.limb([hc + Vector3(-0.05, 0.2, 0.05), hc + Vector3(o.x * 0.17 - 0.03, 0.13, o.z * 0.15 + 0.03), hc + Vector3(o.x * 0.215 - 0.01, -0.02 - 0.03 * (i % 2), o.z * 0.2 + 0.03)], [0.06, 0.05, 0.014], P.INK.lightened(0.15), HEAD)
			s.flush()
			k.on(CHEST)
			k.xf = Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0.01, 1.18, -0.165))
			k.plate(PackedVector2Array([Vector2(-0.028, 0), Vector2(0.028, 0), Vector2(0.045, -0.26), Vector2(0, -0.32), Vector2(-0.045, -0.26)]), 0.02, P.GOLD.darkened(0.2), Transform3D.IDENTITY, P.GOLD.darkened(0.35), 0.008)
			k.xf = Transform3D.IDENTITY
		12: # spiky hair, scarf
			s.blend = 0.025
			s.part(0.015, 800)
			for i in 9:
				var a := i * 0.7
				var o := Vector3(cos(a) * 0.5, 0.8, sin(a) * 0.5 + 0.35)
				s.cone(hc + Vector3(-0.04, 0.06, 0.04) + o * 0.13, hc + Vector3(-0.04, 0.06, 0.06) + o * 0.31, 0.055, 0.008, P.RED.lerp(P.GOLD, 0.35).darkened(0.1), HEAD)
			s.part(0.015, 700)
			s.xf = Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 1.23, -0.01))
			s.ring(Vector3.ZERO, 0.1, 0.045, P.GOLD.darkened(0.15), CHEST)
			s.xf = Transform3D.IDENTITY
			s.limb([Vector3(0.05, 1.22, 0.1), Vector3(0.09, 1.16, 0.26), Vector3(0.05, 1.12, 0.42)], [0.045, 0.045, 0.02], P.GOLD.darkened(0.15), CAPE)
			s.flush()
		13: # rags stretched over a swollen belly, glowing boils
			s.part(0.024, 900)
			s.ball(Vector3(0, 1.13, 0), Vector3(0.47, 0.26, 0.4), shirt, CHEST)
			Sculpt.carve(s.ball(Vector3(0, 0.82, -0.1), Vector3(0.6, 0.3, 0.62), shirt, ROOT, 0.02), false)
			Sculpt.carve(s.ball(Vector3(0, 1.38, -0.06), Vector3(0.24, 0.16, 0.24), shirt, CHEST, 0.02), false)
			for e in [-1.0, 1.0]:
				var a := ARM_L if e < 0 else ARM_R
				s.cone(joints[a] - _d[e] * 0.05, joints[a] + _d[e] * 0.14, 0.11, 0.095, shirt.lightened(0.05), a)
			s.flush()
			belt(0.62, Vector2(0.34, 0.31), 0.03, P.WOOD.darkened(0.4), P.GOLD)
			k.on(ROOT)
			for q in [[-0.3, 1.02, -0.38, 0.085], [0.28, 0.86, -0.42, 0.1], [0.12, 1.08, -0.47, 0.055], [-0.2, 0.72, -0.4, 0.07], [0.45, 1.0, -0.1, 0.08], [-0.46, 0.85, -0.05, 0.09], [0.2, 0.9, 0.4, 0.1], [-0.22, 1.0, 0.38, 0.08]]:
				k.glow = true
				k.ball(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], mix(P.GREEN, P.GOLD, 0.45), 12, 8)
				k.glow = false
			for i in 5: # stitches along the seam
				var y := 1.18 - i * 0.11
				var z := -0.03 - 0.49 * sqrt(maxf(1.0 - pow((y - 0.95) / 0.45, 2.0), 0.0))
				k.tube(Vector3(-0.06, y, z), Vector3(0.06, y + 0.02, z), 0.011, 0.011, P.INK, 6)
