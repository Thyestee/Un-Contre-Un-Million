class_name EnemyModels
## Cartoon models for the 20 enemy classes. Models face -Z; bones: 0 body, 1 head, 2 left arm,
## 3 right arm (holds the weapon), 4 left leg, 5 right leg, 6 ground disc.

const STEEL := Color("aeb9c6")
const DARK_STEEL := Color("5b6472")
const WOOD := Color("8a5a2e")
const LEATHER := Color("6d4527")
const BONE := Color("efe6c8")
const INK := Color("1c1622")
const GOLD := Color("f2b632")

static var k: MeshKit


static func build(id: int) -> ArrayMesh:
	k = MeshKit.new()
	match Bestiary.LIST[id].race:
		0: _goblin(id)
		1: _orc(id)
		2: _ogre(id)
		3: _skeleton(id)
		4: _zombie(id)
	k.joint(6, Vector3.ZERO)
	k.xf = Transform3D.IDENTITY
	# The disc doubles as the attack warning, so it must be a unit circle; the shader sizes it.
	var r: float = Bestiary.LIST[id].radius
	if Bestiary.LIST[id].tele == 0.0:
		k.xf = Transform3D(Basis.from_scale(Vector3.ONE * r * 1.2), Vector3.ZERO)
	k.disc(28 if Bestiary.LIST[id].tele > 0.0 else 12)
	k.xf = Transform3D.IDENTITY
	return k.commit(true)


static func eyes(y: float, z: float, gap: float, r: float, color: Color, pupil := true) -> void:
	for s in [-1.0, 1.0]:
		k.glow = true
		k.ball(Vector3(gap * s, y, z), Vector3(r, r * 1.15, r * 0.6), color, 6, 4)
		k.glow = false
		if pupil:
			k.ball(Vector3(gap * s * 0.9, y, z - r * 0.5), Vector3(r, r, r) * 0.42, INK, 5, 3)


## Legs, torso and arms. Returns where the right hand is.
static func body(h: Dictionary) -> Vector3:
	var hip: float = h.hip
	var sh: float = h.shoulder
	for s in [-1.0, 1.0]:
		var b := 4 if s < 0 else 5
		k.joint(b, Vector3(h.leg_gap * s, hip, 0))
		k.tube(Vector3(h.leg_gap * s, hip, 0), Vector3(h.leg_gap * s, 0.08 * h.size, 0), h.leg_r, h.leg_r * 0.8, h.legs, 6, false)
		k.ball(Vector3(h.leg_gap * s, 0.07 * h.size, -0.06 * h.size), Vector3(h.leg_r * 1.25, 0.08 * h.size, h.leg_r * 1.8), h.feet, 7, 4)
	k.joint(0, Vector3.ZERO)
	var mid := (hip + sh) * 0.5
	k.ball(Vector3(0, mid, 0), Vector3(h.torso.x, (sh - hip) * 0.5 + h.torso.y, h.torso.z), h.shirt, 10, 7)
	k.tube(Vector3(0, hip + 0.02 * h.size, 0), Vector3(0, hip + 0.1 * h.size, 0), h.torso.x * 0.98, h.torso.x * 1.0, h.belt, 10, false)
	var hand := Vector3.ZERO
	for s in [-1.0, 1.0]:
		var top := Vector3(h.arm_gap * s, sh, 0)
		hand = top - Vector3(0, h.arm, 0)
		k.joint(2 if s < 0 else 3, top)
		k.tube(top, hand, h.arm_r, h.arm_r * 0.85, h.sleeve, 6, false)
		k.ball(top, Vector3.ONE * h.arm_r * 1.3, h.pad, 7, 4)
		k.ball(hand, Vector3.ONE * h.arm_r * 1.25, h.skin, 7, 4)
	return hand


# Weapons are modelled along -Z from the hand: raising the arm points them at the sky.
static func sword(at: Vector3, length: float, w: float, color := STEEL) -> void:
	var t := Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), at)
	k.tube(at + Vector3(0, 0, 0.1), at - Vector3(0, 0, 0.12), w * 0.35, w * 0.35, LEATHER, 5)
	k.box(at - Vector3(0, 0, 0.14), Vector3(w * 0.7, w * 3.2, 0.05), GOLD)
	k.plate(PackedVector2Array([Vector2(-w, 0.15), Vector2(w, 0.15), Vector2(w * 0.8, length * 0.85), Vector2(0, length), Vector2(-w * 0.8, length * 0.85)]), w * 0.4, color, t)


static func axe(at: Vector3, length: float, size: float) -> void:
	k.tube(at + Vector3(0, 0, length * 0.2), at - Vector3(0, 0, length), 0.035 * size * 3, 0.03 * size * 3, WOOD, 5)
	var t := Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), at - Vector3(0, 0, length * 0.86))
	k.plate(PackedVector2Array([Vector2(0.02, -0.08), Vector2(-0.34, -0.26), Vector2(-0.42, 0), Vector2(-0.34, 0.26), Vector2(0.02, 0.08)]) * Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO), 0.05 * size, DARK_STEEL, t, STEEL)


static func bow(at: Vector3, size: float) -> void:
	for s in [-1.0, 1.0]:
		k.tube(at, at + Vector3(0, 0.4 * s, 0.02) * size, 0.035 * size, 0.03 * size, WOOD, 5, false)
		k.tube(at + Vector3(0, 0.4 * s, 0.02) * size, at + Vector3(0, 0.62 * s, 0.18) * size, 0.03 * size, 0.01 * size, WOOD, 5, false)
	k.tube(at + Vector3(0, 0.62, 0.18) * size, at + Vector3(0, -0.62, 0.18) * size, 0.008, 0.008, BONE, 3, false)


static func staff(at: Vector3, length: float, color: Color, top: Callable) -> void:
	var a := at + Vector3(0, length * 0.45, 0)
	k.tube(at - Vector3(0, length * 0.55, 0), a, 0.03, 0.035, color, 5)
	top.call(a)


static func _goblin(id: int) -> void:
	var skin: Color = [Color("7cc043"), Color("8fcb3e"), Color("5fae4a"), Color("57b38a")][id]
	var cloth: Color = [Color("7a3b2e"), Color("3f6b3a"), Color("a8442a"), Color("6b3f8f")][id]
	var hand := body({size = 1.0, hip = 0.36, shoulder = 0.7, leg_gap = 0.12, leg_r = 0.07, legs = skin.darkened(0.15), feet = LEATHER,
		torso = Vector3(0.21, 0.07, 0.17), shirt = cloth, belt = LEATHER, arm_gap = 0.25, arm = 0.34, arm_r = 0.055, sleeve = skin, pad = cloth.darkened(0.2), skin = skin})
	k.joint(1, Vector3(0, 0.76, 0))
	k.ball(Vector3(0, 0.98, -0.02), Vector3(0.27, 0.22, 0.23), skin, 12, 8)
	k.tube(Vector3(0, 0.95, -0.2), Vector3(0, 0.9, -0.42), 0.055, 0.015, skin.darkened(0.12), 6)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(0.2 * s, 1.0, 0), Vector3(0.58 * s, 1.14, 0.08), 0.1, 0.0, skin.darkened(0.08), 5, false)
	eyes(1.03, -0.2, 0.1, 0.065, Color("ffe14a"))
	k.box(Vector3(0, 0.84, -0.2), Vector3(0.2, 0.025, 0.04), INK)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(0.06 * s, 0.84, -0.22), Vector3(0.06 * s, 0.89, -0.23), 0.018, 0.0, BONE, 4, false)
	match id:
		0:
			k.tube(Vector3(0, 1.08, 0.02), Vector3(0, 1.34, 0.16), 0.24, 0.0, cloth, 9) # hood
			k.joint(3, Vector3(0.25, 0.7, 0))
			sword(hand, 0.55, 0.05)
			k.joint(2, Vector3(-0.25, 0.7, 0))
			sword(hand * Vector3(-1, 1, 1), 0.45, 0.045)
		1:
			k.tube(Vector3(-0.2, 1.12, 0), Vector3(0.05, 1.32, 0.14), 0.2, 0.02, cloth, 8)
			k.tube(Vector3(0.12, 1.15, 0), Vector3(0.24, 1.42, 0.1), 0.03, 0.0, Color("e04a3a"), 4)
			k.joint(0, Vector3.ZERO)
			k.tube(Vector3(0.1, 0.45, 0.2), Vector3(-0.1, 0.85, 0.24), 0.07, 0.07, LEATHER, 6)
			k.joint(2, Vector3(-0.25, 0.7, 0))
			bow(hand * Vector3(-1, 1, 1), 0.75)
		2:
			k.ball(Vector3(0, 1.12, 0), Vector3(0.28, 0.12, 0.25), DARK_STEEL, 10, 5)
			k.box(Vector3(0, 1.08, -0.24), Vector3(0.3, 0.05, 0.04), GOLD)
			k.joint(0, Vector3.ZERO) # the bomb, held overhead by both arms
			k.ball(Vector3(0, 1.5, 0), Vector3.ONE * 0.27, Color("2b2734"), 12, 8)
			k.tube(Vector3(0, 1.74, 0), Vector3(0.05, 1.9, 0), 0.03, 0.02, BONE, 5)
			k.glow = true
			k.ball(Vector3(0.05, 1.93, 0), Vector3.ONE * 0.07, Color("ff8a1f"), 6, 4)
			k.glow = false
		3:
			for i in 5:
				var a := (i - 2) * 0.42
				k.tube(Vector3(sin(a) * 0.2, 1.12, 0.05), Vector3(sin(a) * 0.45, 1.2 + cos(a) * 0.32, 0.12), 0.05, 0.0, [Color("e8433a"), Color("f2b632"), Color("3a9be0")][i % 3], 4)
			k.joint(3, Vector3(0.25, 0.7, 0))
			staff(hand, 1.3, WOOD, func(p):
				k.ball(p + Vector3(0, 0.08, 0), Vector3(0.12, 0.13, 0.13), BONE, 8, 5)
				k.glow = true
				k.ball(p + Vector3(0, 0.3, 0), Vector3.ONE * 0.07, Color("63ff7a"), 6, 4)
				k.glow = false)


static func _orc(id: int) -> void:
	var skin: Color = [Color("4f8a4c"), Color("7d9a3c"), Color("5d8f6a"), Color("44784a")][id - 4]
	var cloth: Color = [DARK_STEEL, Color("8c2f28"), Color("7a5230"), Color("3f4a66")][id - 4]
	var hand := body({size = 1.6, hip = 0.78, shoulder = 1.42, leg_gap = 0.2, leg_r = 0.13, legs = Color("4a3a30"), feet = INK.lightened(0.15),
		torso = Vector3(0.4, 0.12, 0.29), shirt = cloth if id != 5 else skin, belt = GOLD if id == 4 else LEATHER, arm_gap = 0.5, arm = 0.62, arm_r = 0.12, sleeve = skin, pad = cloth.darkened(0.1), skin = skin})
	k.joint(1, Vector3(0, 1.5, 0))
	k.ball(Vector3(0, 1.72, -0.06), Vector3(0.24, 0.24, 0.24), skin, 11, 7)
	k.ball(Vector3(0, 1.6, -0.16), Vector3(0.2, 0.12, 0.16), skin.lightened(0.08), 9, 5) # jaw
	for s in [-1.0, 1.0]:
		k.tube(Vector3(0.12 * s, 1.62, -0.28), Vector3(0.15 * s, 1.8, -0.33), 0.04, 0.0, BONE, 5)
		k.tube(Vector3(0.2 * s, 1.74, 0), Vector3(0.4 * s, 1.84, 0.05), 0.07, 0.0, skin.darkened(0.1), 5, false)
	eyes(1.8, -0.25, 0.09, 0.045, Color("ff5a2e"), false)
	k.box(Vector3(0, 1.87, -0.24), Vector3(0.32, 0.05, 0.08), skin.darkened(0.3))
	match id:
		4:
			k.ball(Vector3(0, 1.88, -0.02), Vector3(0.27, 0.17, 0.26), DARK_STEEL, 10, 5)
			for s in [-1.0, 1.0]:
				k.tube(Vector3(0.22 * s, 1.92, 0), Vector3(0.42 * s, 2.14, -0.04), 0.06, 0.0, BONE, 5)
				k.joint(0, Vector3.ZERO)
				k.tube(Vector3(0.5 * s, 1.5, 0), Vector3(0.62 * s, 1.74, 0), 0.07, 0.0, STEEL, 5)
				k.joint(1, Vector3(0, 1.5, 0))
			k.joint(3, Vector3(0.5, 1.42, 0))
			sword(hand, 1.15, 0.11)
		5:
			k.tube(Vector3(0, 1.9, 0.02), Vector3(0, 2.25, 0.2), 0.1, 0.02, Color("d9372c"), 6) # mohawk
			k.joint(0, Vector3.ZERO)
			for i in 3:
				k.box(Vector3(0, 1.0 + i * 0.16, -0.31 + absf(i - 1.0) * 0.02), Vector3(0.44, 0.05, 0.03), Color("d9372c"), Basis(Vector3.BACK, 0.35))
			k.joint(3, Vector3(0.5, 1.42, 0))
			axe(hand, 0.95, 1.1)
			k.joint(2, Vector3(-0.5, 1.42, 0))
			axe(hand * Vector3(-1, 1, 1), 0.95, 1.1)
		6:
			k.box(Vector3(0, 1.94, 0), Vector3(0.5, 0.08, 0.5), cloth.darkened(0.25))
			k.joint(0, Vector3.ZERO)
			for i in 3:
				k.tube(Vector3(-0.25 + i * 0.25, 1.05, 0.34), Vector3(-0.32 + i * 0.32, 1.72, 0.36), 0.03, 0.03, WOOD, 4)
				k.box(Vector3(-0.32 + i * 0.32, 1.7, 0.36), Vector3(0.2, 0.18, 0.05), STEEL)
			k.joint(3, Vector3(0.5, 1.42, 0))
			axe(hand, 0.6, 0.9)
		7:
			k.ball(Vector3(0, 1.86, -0.02), Vector3(0.29, 0.22, 0.28), cloth, 10, 6)
			k.box(Vector3(0, 1.8, -0.28), Vector3(0.09, 0.34, 0.05), GOLD)
			k.joint(3, Vector3(0.5, 1.42, 0))
			axe(hand, 0.7, 0.8)
			k.joint(2, Vector3(-0.5, 1.42, 0)) # shield: stands up once the arm is raised forward
			var c := hand * Vector3(-1, 1, 1) + Vector3(0.22, -0.1, 0)
			var pts := PackedVector2Array([Vector2(-0.46, 0.66), Vector2(0.46, 0.66), Vector2(0.46, -0.2), Vector2(0, -0.8), Vector2(-0.46, -0.2)])
			var t := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), c)
			k.plate(pts, 0.09, Color("a8342c"), t, GOLD)
			k.ball(c - Vector3(0, 0.05, 0), Vector3(0.18, 0.12, 0.18), GOLD, 9, 5)


static func _ogre(id: int) -> void:
	var skin: Color = [Color("c98f5e"), Color("9f8aa6"), Color("b56a55"), Color("cf9f8a")][id - 8]
	var cloth: Color = [Color("5e4632"), Color("4a5a4a"), Color("4a4f5c"), Color("d8cfc0")][id - 8]
	var fat := 1.3 if id == 11 else 1.0
	var hand := body({size = 3.0, hip = 1.15, shoulder = 2.55, leg_gap = 0.42, leg_r = 0.3, legs = cloth, feet = skin.darkened(0.2),
		torso = Vector3(0.95 * fat, 0.3, 0.8 * fat), shirt = skin, belt = cloth, arm_gap = 1.02, arm = 1.35, arm_r = 0.27, sleeve = skin, pad = skin.darkened(0.12), skin = skin})
	k.ball(Vector3(0, 1.65, -0.35 * fat), Vector3(0.72, 0.62, 0.55) * fat, skin.lightened(0.1), 11, 7) # belly
	k.joint(1, Vector3(0, 2.7, -0.1))
	k.ball(Vector3(0, 3.1, -0.22), Vector3(0.42, 0.42, 0.42), skin, 12, 8)
	k.ball(Vector3(0, 2.93, -0.42), Vector3(0.36, 0.2, 0.26), skin.lightened(0.08), 9, 5)
	k.ball(Vector3(0, 3.1, -0.66), Vector3(0.12, 0.1, 0.1), skin.darkened(0.15), 7, 4)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(0.2 * s, 2.96, -0.62), Vector3(0.24 * s, 3.2, -0.68), 0.06, 0.0, BONE, 5)
		k.ball(Vector3(0.42 * s, 3.1, -0.15), Vector3(0.1, 0.15, 0.08), skin.darkened(0.1), 6, 4)
	eyes(3.26, -0.55, 0.16, 0.075, Color("fff2c0"))
	k.box(Vector3(0, 3.38, -0.55), Vector3(0.5, 0.08, 0.14), skin.darkened(0.35))
	match id:
		8:
			k.joint(3, Vector3(1.02, 2.55, 0)) # tree-trunk club
			k.tube(hand + Vector3(0, 0, 0.3), hand - Vector3(0, 0, 2.0), 0.14, 0.4, WOOD, 8)
			for i in 5:
				var a := i * 2.4
				var p := hand + Vector3(cos(a) * 0.36, sin(a) * 0.36, -1.1 - i * 0.18)
				k.tube(p, p + Vector3(cos(a), sin(a), 0) * 0.32, 0.08, 0.0, STEEL, 5)
		9:
			k.joint(0, Vector3.ZERO)
			k.tube(Vector3(-0.7, 1.3, 0.8), Vector3(0.7, 1.3, 0.8), 0.5, 0.5, LEATHER, 9)
			for i in 3:
				k.ball(Vector3(-0.45 + i * 0.45, 1.85, 0.85), Vector3(0.33, 0.3, 0.33), Color("8b8f96"), 6, 4)
			k.joint(3, Vector3(1.02, 2.55, 0))
			k.ball(hand - Vector3(0, 0.45, 0.1), Vector3(0.52, 0.48, 0.5), Color("8b8f96"), 7, 5)
		10:
			k.ball(Vector3(0, 3.26, -0.2), Vector3(0.48, 0.36, 0.48), DARK_STEEL, 11, 6)
			for s in [-1.0, 1.0]: # ram horns
				k.tube(Vector3(0.4 * s, 3.4, -0.2), Vector3(0.86 * s, 3.5, -0.1), 0.2, 0.17, BONE, 7, false)
				k.tube(Vector3(0.86 * s, 3.5, -0.1), Vector3(0.98 * s, 3.2, -0.5), 0.17, 0.12, BONE, 7, false)
				k.tube(Vector3(0.98 * s, 3.2, -0.5), Vector3(0.75 * s, 3.1, -0.95), 0.12, 0.0, BONE, 7, false)
				k.joint(0, Vector3.ZERO)
				k.ball(Vector3(1.0 * s, 2.65, 0), Vector3(0.45, 0.35, 0.42), DARK_STEEL, 9, 5)
				k.tube(Vector3(1.1 * s, 2.9, 0), Vector3(1.3 * s, 3.3, 0), 0.12, 0.0, STEEL, 5)
				k.joint(1, Vector3(0, 2.7, -0.1))
		11:
			k.tube(Vector3(0, 3.44, -0.18), Vector3(0, 3.95, -0.14), 0.3, 0.4, Color("f6f2ea"), 9) # cook's hat
			k.ball(Vector3(0, 3.98, -0.14), Vector3(0.48, 0.22, 0.48), Color("f6f2ea"), 10, 5)
			k.ball(Vector3(0, 2.93, -0.6), Vector3(0.27, 0.17, 0.12), Color("5a1420"), 9, 5) # open maw
			k.joint(0, Vector3.ZERO)
			k.box(Vector3(0, 1.55, -1.02), Vector3(1.0, 1.1, 0.12), Color("e9e2d2"))
			k.ball(Vector3(0.2, 1.7, -1.08), Vector3(0.16, 0.12, 0.04), Color("b3282d"), 7, 4)
			k.joint(3, Vector3(1.02, 2.55, 0)) # cleaver
			k.tube(hand + Vector3(0, 0, 0.2), hand - Vector3(0, 0, 0.5), 0.1, 0.1, WOOD, 6)
			k.box(hand - Vector3(0, -0.12, 1.1), Vector3(0.08, 0.75, 1.2), STEEL)


static func _skeleton(id: int) -> void:
	var cloth: Color = [Color("8c2f3a"), Color("3d5d7a"), Color("4b2f7a"), Color("2e3444")][id - 12]
	var bulk := 1.25 if id == 15 else 1.0
	for s in [-1.0, 1.0]:
		k.joint(4 if s < 0 else 5, Vector3(0.14 * s, 0.8, 0))
		k.tube(Vector3(0.14 * s, 0.8, 0), Vector3(0.14 * s, 0.42, 0), 0.05 * bulk, 0.04 * bulk, BONE if id != 15 else DARK_STEEL, 6)
		k.ball(Vector3(0.14 * s, 0.42, 0), Vector3.ONE * 0.075 * bulk, BONE, 6, 4)
		k.tube(Vector3(0.14 * s, 0.42, 0), Vector3(0.14 * s, 0.06, 0), 0.045 * bulk, 0.04 * bulk, BONE if id != 15 else DARK_STEEL, 6)
		k.ball(Vector3(0.14 * s, 0.05, -0.07), Vector3(0.07, 0.05, 0.14), BONE, 7, 4)
	k.joint(0, Vector3.ZERO)
	k.ball(Vector3(0, 0.84, 0), Vector3(0.2, 0.1, 0.13), BONE, 8, 4)
	k.tube(Vector3(0, 0.84, 0), Vector3(0, 1.4, 0), 0.045, 0.045, BONE, 5)
	for i in 4:
		k.ball(Vector3(0, 1.08 + i * 0.095, 0), Vector3(0.17 + i * 0.022, 0.032, 0.13 + i * 0.01) * bulk, BONE, 9, 4)
	for s in [-1.0, 1.0]:
		k.joint(2 if s < 0 else 3, Vector3(0.27 * s * bulk, 1.4, 0))
		var top := Vector3(0.27 * s * bulk, 1.4, 0)
		k.ball(top, Vector3.ONE * 0.075 * bulk, BONE, 6, 4)
		k.tube(top, top - Vector3(0, 0.56, 0), 0.04 * bulk, 0.035 * bulk, BONE, 6)
		k.ball(top - Vector3(0, 0.58, 0), Vector3.ONE * 0.065, BONE, 6, 4)
	var hand := Vector3(0.27 * bulk, 0.82, 0)
	k.joint(1, Vector3(0, 1.45, 0))
	k.ball(Vector3(0, 1.66, -0.01), Vector3(0.19, 0.18, 0.2), BONE, 11, 7)
	k.box(Vector3(0, 1.5, -0.09), Vector3(0.2, 0.09, 0.16), BONE.darkened(0.08))
	for i in 4:
		k.box(Vector3(-0.06 + i * 0.04, 1.53, -0.175), Vector3(0.012, 0.07, 0.01), INK)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(0.075 * s, 1.66, -0.165), Vector3(0.058, 0.065, 0.05), INK, 7, 4)
		k.glow = true
		k.ball(Vector3(0.075 * s, 1.66, -0.2), Vector3.ONE * 0.026, Color("63d8ff") if id != 15 else Color("ff4438"), 5, 3)
		k.glow = false
	match id:
		12:
			k.tube(Vector3(0, 1.72, 0), Vector3(0, 1.79, 0), 0.215, 0.21, cloth, 10, false)
			k.joint(3, Vector3(0.27, 1.4, 0))
			sword(hand, 0.95, 0.055)
			k.joint(2, Vector3(-0.27, 1.4, 0))
			k.tube(hand * Vector3(-1, 1, 1) + Vector3(-0.05, 0, 0), hand * Vector3(-1, 1, 1) + Vector3(-0.11, 0, 0), 0.27, 0.27, WOOD, 11)
			k.ball(hand * Vector3(-1, 1, 1) + Vector3(-0.12, 0, 0), Vector3(0.04, 0.09, 0.09), STEEL, 7, 4)
		13:
			k.tube(Vector3(0, 1.72, 0.02), Vector3(0, 2.0, 0.16), 0.23, 0.0, cloth, 9)
			k.joint(0, Vector3.ZERO)
			k.tube(Vector3(0.12, 0.95, 0.17), Vector3(-0.12, 1.45, 0.2), 0.075, 0.075, LEATHER, 6)
			k.joint(2, Vector3(-0.27, 1.4, 0))
			bow(hand * Vector3(-1, 1, 1), 1.05)
		14:
			k.tube(Vector3(0, 1.74, 0), Vector3(0, 1.77, 0), 0.4, 0.38, cloth, 12) # wizard hat
			k.tube(Vector3(0, 1.77, 0), Vector3(0.06, 2.28, 0.12), 0.21, 0.0, cloth, 9)
			k.tube(Vector3(0, 1.79, 0), Vector3(0, 1.85, 0), 0.215, 0.195, GOLD, 9, false)
			k.joint(0, Vector3.ZERO)
			k.tube(Vector3(0, 1.36, 0), Vector3(0, 0.25, 0), 0.2, 0.36, cloth, 10, false)
			k.joint(3, Vector3(0.27, 1.4, 0))
			staff(hand, 1.7, WOOD, func(p):
				k.glow = true
				k.ball(p + Vector3(0, 0.12, 0), Vector3.ONE * 0.12, Color("c85cff"), 8, 5)
				k.glow = false)
		15:
			k.joint(0, Vector3.ZERO)
			k.ball(Vector3(0, 1.22, 0), Vector3(0.32, 0.28, 0.22), DARK_STEEL, 11, 6)
			k.box(Vector3(0, 0.85, 0.2), Vector3(0.5, 1.15, 0.03), Color("7a1f2b"), Basis(Vector3.RIGHT, 0.12))
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.36 * s, 1.46, 0), Vector3(0.17, 0.13, 0.17), DARK_STEEL, 8, 5)
			k.joint(1, Vector3(0, 1.45, 0))
			k.ball(Vector3(0, 1.76, 0.02), Vector3(0.23, 0.16, 0.23), DARK_STEEL, 10, 6)
			k.tube(Vector3(0, 1.9, 0.02), Vector3(0, 2.1, 0.22), 0.06, 0.02, Color("7a1f2b"), 5)
			k.joint(3, Vector3(0.27 * bulk, 1.4, 0))
			sword(hand, 1.65, 0.1, Color("8fa0b5"))


static func _zombie(id: int) -> void:
	var skin: Color = [Color("8fa87a"), Color("a3a06a"), Color("86b06a"), Color("9ab56a")][id - 16]
	var shirt: Color = [Color("6a5a78"), Color("8a4a3a"), Color("4a6a72"), Color("7d8a4a")][id - 16]
	var bloat := 2.0 if id == 19 else 1.0
	body({size = 1.4, hip = 0.72 if id != 19 else 0.55, shoulder = 1.28, leg_gap = 0.13 * (1.4 if id == 19 else 1.0), leg_r = 0.09, legs = Color("4b4652"), feet = skin.darkened(0.25),
		torso = Vector3(0.25 * bloat, 0.08, 0.18 * bloat), shirt = shirt if id != 19 else skin, belt = Color("3b3540"), arm_gap = 0.31 * (1.5 if id == 19 else 1.0), arm = 0.55, arm_r = 0.07, sleeve = skin, pad = shirt, skin = skin})
	k.box(Vector3(0.1, 1.1, -0.17 * bloat), Vector3(0.12, 0.16, 0.05), Color("7a2030"), Basis(Vector3.BACK, 0.4))
	k.joint(1, Vector3(0, 1.32, 0))
	k.ball(Vector3(0, 1.54, -0.03), Vector3(0.2, 0.22, 0.2), skin, 11, 7)
	k.ball(Vector3(0.09, 1.7, -0.04), Vector3(0.1, 0.06, 0.1), Color("d8788a"), 7, 4) # showing brain
	k.ball(Vector3(0, 1.43, -0.19), Vector3(0.09, 0.07, 0.05), INK, 7, 4)
	for i in 3:
		k.box(Vector3(-0.045 + i * 0.045, 1.475, -0.225), Vector3(0.02, 0.03, 0.02), BONE)
	k.glow = true
	k.ball(Vector3(-0.08, 1.58, -0.19), Vector3(0.055, 0.06, 0.04), Color("f4ff9a"), 7, 4)
	k.ball(Vector3(0.08, 1.57, -0.19), Vector3(0.04, 0.045, 0.04), Color("f4ff9a"), 7, 4)
	k.glow = false
	match id:
		16:
			k.ball(Vector3(-0.05, 1.68, 0.05), Vector3(0.2, 0.12, 0.19), Color("3a2e2a"), 9, 5)
		17:
			for i in 5:
				k.tube(Vector3(-0.12 + i * 0.06, 1.7, 0.04), Vector3(-0.2 + i * 0.1, 1.9, 0.18), 0.04, 0.0, Color("b0522e"), 4)
			k.joint(0, Vector3.ZERO)
			k.tube(Vector3(0, 1.22, 0), Vector3(0.05, 1.27, 0.35), 0.16, 0.02, Color("c43a3a"), 6)
		18:
			k.ball(Vector3(0, 1.36, -0.12), Vector3(0.2, 0.17, 0.17), Color("b9e04a"), 9, 6) # acid goitre
			k.glow = true
			k.tube(Vector3(0, 1.4, -0.23), Vector3(0, 1.22, -0.27), 0.035, 0.0, Color("c8ff3a"), 5)
			k.glow = false
		19:
			k.joint(0, Vector3.ZERO)
			for i in 7:
				var a := i * 1.9
				k.glow = i % 2 == 0
				k.ball(Vector3(cos(a) * 0.45, 0.85 + 0.08 * i, sin(a) * 0.36), Vector3.ONE * (0.09 + 0.02 * (i % 3)), Color("d4ff4a"), 7, 4)
			k.glow = false
			k.box(Vector3(0, 1.22, 0.02), Vector3(0.62, 0.14, 0.52), shirt)


## Every projectile type in one mesh; UV2.x is the type, UV2.y marks ground discs.
static func projectiles() -> ArrayMesh:
	k = MeshKit.new()
	k.tag = Vector2(1, 0)
	k.tube(Vector3(0, 0, 0.45), Vector3(0, 0, -0.4), 0.025, 0.025, WOOD, 4)
	k.tube(Vector3(0, 0, -0.38), Vector3(0, 0, -0.6), 0.07, 0.0, STEEL, 5)
	k.box(Vector3(0, 0, 0.4), Vector3(0.16, 0.012, 0.18), Color("e04a3a"))
	k.box(Vector3(0, 0, 0.4), Vector3(0.012, 0.16, 0.18), Color("e04a3a"))
	k.tag = Vector2(2, 0)
	k.xf = Transform3D(Basis(Vector3.BACK, 0.0), Vector3(0, 0, 0.35))
	axe(Vector3.ZERO, 0.7, 1.1)
	k.xf = Transform3D.IDENTITY
	k.tag = Vector2(3, 0)
	k.ball(Vector3.ZERO, Vector3(0.62, 0.55, 0.58), Color("8b8f96"), 7, 5)
	k.tag = Vector2(3, 1)
	k.disc(32)
	k.tag = Vector2(4, 0)
	k.glow = true
	k.ball(Vector3.ZERO, Vector3.ONE * 0.2, Color("ffe0ff"), 9, 6)
	k.glow = false
	for i in 6:
		var a := TAU * i / 6.0
		k.tube(Vector3(cos(a), sin(a), 0) * 0.18, Vector3(cos(a), sin(a), 0) * 0.42, 0.09, 0.0, Color("a03cff"), 4)
	k.tag = Vector2(5, 0)
	k.glow = true
	k.ball(Vector3.ZERO, Vector3(0.22, 0.22, 0.28), Color("b6f03a"), 8, 5)
	k.glow = false
	for t in [6, 7]:
		k.tag = Vector2(t, 1)
		k.disc(28)
	k.tag = Vector2(7, 0)
	k.alpha = 0.3
	for i in 7:
		var a := i * 2.4
		k.ball(Vector3(cos(a) * 0.55, 0.12 + 0.05 * (i % 3), sin(a) * 0.55) * (0.0 if i == 0 else 1.0) + Vector3(0, 0.15, 0), Vector3(0.36, 0.26, 0.36), Color("9fd23a") if i % 2 else Color("7fb52e"), 8, 5)
	return k.commit(false, true)
