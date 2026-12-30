class_name WeaponModels
## First-person weapons, seen from half a metre: +Y runs from the hand (origin) to the tip and X is
## the cutting edge, except for the crossbow, which points at -Z. Glowing parts take the colour of
## the weapon's quality.

const STEEL := Color("8b97ad")
const EDGE := Color("cfdbea")
const DARK := Color("515d72")
const WOOD := Palette.WOOD
const WRAP := Color("4a2f24")
const GOLD := Color("dd9c33")
const GLOW := Color.WHITE

## Where each hand holds the weapon: height along it, and turn around it. Null: not on the weapon.
const HOLDS := {
	epee = [[0.0, 0.0], null], hache = [[0.13, 0.0], [-0.13, 0.0]], marteau = [[0.13, 0.0], [-0.13, 0.0]],
	lance = [[0.0, 0.0], [0.46, 0.0]], arc = [null, [0.0, 0.0]], arbalete = [null, null],
	feu = [[0.0, 0.0], null], givre = [[0.0, 0.0], null], foudre = [[0.0, 0.0], null],
}

static var k: MeshKit
static var _shader_mats := {}


static func material(skinned: bool, w := {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/viewmodel.gdshader")
	mat.set_shader_parameter("skinned", skinned)
	if not w.is_empty():
		mat.set_shader_parameter("glow", Weapons.QUALITIES[w.q].color)
		mat.set_shader_parameter("glow_amount", 0.0 if w.q == 0 else 0.3 + 0.14 * w.q)
	return mat


static func node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 4.0
	return n


static func build(w: Dictionary) -> MeshInstance3D:
	k = MeshKit.new()
	var fancy: int = w.q
	match w.type:
		"epee": _sword(fancy)
		"hache": _axe(fancy)
		"marteau": _hammer(fancy)
		"lance": _spear(fancy)
		"arc": _bow(fancy)
		"arbalete": _crossbow(fancy)
		_: _staff(w.type, fancy)
	return node(k.commit(), material(false, w))


## Leather wound around a handle.
static func _wrap(from: float, to: float, r: float, color := WRAP) -> void:
	k.lathe(Vector3(0, from, 0), Vector3.UP, PackedVector2Array([Vector2(r * 0.9, 0), Vector2(r, 0.004), Vector2(r, to - from - 0.004), Vector2(r * 0.9, to - from)]), color, 16)
	var pts := []
	var rad := []
	var turns := (to - from) / 0.018
	var n := int(turns * 9.0)
	for i in n + 1:
		var a := TAU * turns * i / n
		pts.append(Vector3(cos(a) * r, lerpf(from + 0.004, to - 0.004, float(i) / n), sin(a) * r))
		rad.append(0.0028)
	k.pipe(pts, rad, color.lightened(0.14), 5)


static func _collar(y: float, r: float, h: float, color := GOLD) -> void:
	k.metal = true
	k.lathe(Vector3(0, y, 0), Vector3.UP, PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r, h * 0.15), Vector2(r * 1.12, h * 0.5), Vector2(r, h * 0.85), Vector2(r * 0.8, h)]), color, 18)
	k.metal = false


static func _gem(p: Vector3, r: float, setting := true) -> void:
	if setting:
		k.metal = true
		for s in [-1.0, 1.0]:
			k.lathe(Vector3(p.x, p.y, 0), Vector3(0, 0, s), PackedVector2Array([Vector2(r * 1.45, 0), Vector2(r * 1.45, absf(p.z) - r * 0.1), Vector2(r * 1.05, absf(p.z) + r * 0.15)]), GOLD, 16)
		k.metal = false
	k.glow = true
	for s in [-1.0, 1.0]:
		k.ball(Vector3(p.x, p.y, p.z * s), Vector3(r, r, r * 0.75), GLOW, 12, 8)
	k.glow = false


static func _sword(q: int) -> void:
	_wrap(-0.075, 0.062, 0.0145)
	k.metal = true
	k.lathe(Vector3(0, -0.125, 0), Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0.004), Vector2(0.029, 0.018), Vector2(0.027, 0.034), Vector2(0.015, 0.048), Vector2(0.014, 0.052)]), GOLD, 20)
	# Guard: two arms curving towards the blade
	var reach := 0.105 + q * 0.007
	for s in [-1.0, 1.0]:
		k.pipe([Vector3(0, 0.074, 0), Vector3(reach * 0.55 * s, 0.071, 0), Vector3(reach * 0.88 * s, 0.079, 0), Vector3(reach * s, 0.099 + q * 0.004, 0)], [0.0165, 0.0125, 0.0115, 0.009], GOLD, 12)
		k.ball(Vector3(reach * s, 0.101 + q * 0.004, 0), Vector3.ONE * 0.0135, GOLD, 12, 8)
	k.box(Vector3(0, 0.077, 0), Vector3(0.058, 0.036, 0.032), GOLD)
	k.blade(Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0)), 0.8, 0.036 + q * 0.001, 0.0075, STEEL, EDGE, 0.2)
	k.metal = false
	if q > 0: # the fuller glows with quality
		k.glow = true
		k.box(Vector3(0, 0.36, 0), Vector3(0.0085, 0.46, 0.0165), GLOW, Basis.IDENTITY, 0.002)
		k.glow = false
	else:
		k.metal = true
		k.box(Vector3(0, 0.36, 0), Vector3(0.009, 0.46, 0.016), DARK, Basis.IDENTITY, 0.002)
		k.metal = false
	_gem(Vector3(0, 0.077, 0.0165), 0.0105)


static func _haft(from: float, to: float, r: float) -> void:
	k.pipe([Vector3(0, from, 0), Vector3(0.004, lerpf(from, to, 0.35), 0), Vector3(-0.003, lerpf(from, to, 0.7), 0), Vector3(0, to, 0)], [r * 1.05, r, r * 0.97, r * 1.08], WOOD, 14)


static func _axe(q: int) -> void:
	_haft(-0.36, 0.7, 0.0165)
	_wrap(-0.2, -0.06, 0.0185)
	_wrap(0.06, 0.2, 0.0185)
	_collar(-0.375, 0.023, 0.035)
	_collar(0.5, 0.024, 0.03)
	k.metal = true
	k.box(Vector3(0, 0.6, 0), Vector3(0.062, 0.11, 0.05), DARK)
	k.lathe(Vector3(0, 0.66, 0), Vector3.UP, PackedVector2Array([Vector2(0.026, 0), Vector2(0.022, 0.03), Vector2(0.0, 0.11)]), STEEL, 14)
	var two := q >= 3
	for s in [-1.0, 1.0] if two else [-1.0]:
		var pts := PackedVector2Array()
		for p in [[0.025, -0.045], [0.09, -0.058], [0.15, -0.105], [0.19, -0.155], [0.222, -0.09], [0.236, 0.0], [0.222, 0.09], [0.19, 0.155], [0.15, 0.105], [0.09, 0.058], [0.025, 0.045]]:
			pts.append(Vector2(p[0] * s, p[1] + 0.6))
		k.plate(pts, 0.026, STEEL, Transform3D.IDENTITY, EDGE, 0.022)
		k.metal = false
		k.glow = true
		k.pipe([Vector3(0.15 * s, 0.53, 0), Vector3(0.172 * s, 0.6, 0), Vector3(0.15 * s, 0.67, 0)], [0.006, 0.0145, 0.006], GLOW, 8)
		k.glow = false
		k.metal = true
	if not two:
		k.tube(Vector3(0.025, 0.6, 0), Vector3(0.12, 0.585, 0), 0.022, 0.0, STEEL, 12)
	k.metal = false
	_gem(Vector3(0, 0.6, 0.0255), 0.0125)


static func _hammer(q: int) -> void:
	_haft(-0.36, 0.66, 0.0175)
	_wrap(-0.2, -0.06, 0.0195)
	_wrap(0.06, 0.2, 0.0195)
	_collar(-0.38, 0.025, 0.04)
	_collar(0.48, 0.027, 0.035)
	k.metal = true
	k.box(Vector3(0, 0.62, 0), Vector3(0.2, 0.15, 0.15), DARK, Basis.IDENTITY, 0.014)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.105 * s, 0.62, 0), Vector3(0.022, 0.172, 0.172), GOLD, Basis.IDENTITY, 0.007)
		k.lathe(Vector3(0.115 * s, 0.62, 0), Vector3(s, 0, 0), PackedVector2Array([Vector2(0.088, 0), Vector2(0.092, 0.008), Vector2(0.092, 0.05), Vector2(0.08, 0.066), Vector2(0.0, 0.074)]), STEEL, 8)
	k.lathe(Vector3(0, 0.695, 0), Vector3.UP, PackedVector2Array([Vector2(0.03, 0), Vector2(0.03, 0.012), Vector2(0.018, 0.022), Vector2(0.0, 0.026 + q * 0.012)]), GOLD, 14)
	k.metal = false
	k.glow = true
	for z in [-1.0, 1.0]:
		k.box(Vector3(0, 0.62, 0.0755 * z), Vector3(0.012, 0.085, 0.008), GLOW, Basis.IDENTITY, 0.003)
		for y in [-1.0, 1.0]:
			k.box(Vector3(0, 0.62 + 0.022 * y, 0.0755 * z), Vector3(0.05, 0.01, 0.008), GLOW, Basis(Vector3.BACK, 0.6 * y), 0.003)
	k.glow = false


static func _spear(q: int) -> void:
	_haft(-0.62, 1.18, 0.0155)
	_wrap(-0.09, 0.09, 0.0178)
	_wrap(0.37, 0.55, 0.0178)
	_collar(-0.64, 0.02, 0.04)
	_collar(1.13, 0.022, 0.05)
	k.metal = true
	k.lathe(Vector3(0, 1.17, 0), Vector3.UP, PackedVector2Array([Vector2(0.021, 0), Vector2(0.025, 0.02), Vector2(0.014, 0.07)]), STEEL, 14)
	k.blade(Transform3D(Basis.IDENTITY, Vector3(0, 1.22, 0)), 0.3 + q * 0.015, 0.05, 0.0085, STEEL, EDGE, 0.75)
	if q >= 2:
		for s in [-1.0, 1.0]:
			k.pipe([Vector3(0.015 * s, 1.21, 0), Vector3(0.07 * s, 1.23, 0), Vector3(0.09 * s, 1.3, 0)], [0.011, 0.009, 0.001], GOLD, 9)
	k.metal = false
	# Ribbon
	for i in 5:
		var a := i * 1.3
		k.pipe([Vector3(cos(a) * 0.018, 1.13, sin(a) * 0.018), Vector3(cos(a) * 0.05, 1.07, sin(a) * 0.05), Vector3(cos(a) * 0.045, 0.98 - 0.02 * i, sin(a) * 0.045)], [0.007, 0.011, 0.003], Palette.RED if i % 2 else Palette.RED.darkened(0.2), 7)
	_gem(Vector3(0, 1.255, 0.009), 0.0095, false)


static func _bow(q: int) -> void:
	# The string is drawn by ViewModel, as it moves. Tips at (0, ±0.56, 0.15).
	for s in [-1.0, 1.0]:
		k.pipe([Vector3(0, 0.04 * s, 0), Vector3(0, 0.16 * s, -0.022), Vector3(0, 0.32 * s, -0.012), Vector3(0, 0.47 * s, 0.06), Vector3(0, 0.56 * s, 0.15), Vector3(0, 0.605 * s, 0.155), Vector3(0, 0.63 * s, 0.135)], [0.0165, 0.0185, 0.017, 0.013, 0.009, 0.008, 0.002], WOOD, 14)
		k.metal = true
		for y in [0.09, 0.25]:
			k.xf = Transform3D(Basis(Vector3.RIGHT, 0.12 * s), Vector3(0, y * s, -0.012 if y < 0.1 else -0.019))
			k.lathe(Vector3(0, -0.012, 0), Vector3.UP, PackedVector2Array([Vector2(0.018, 0), Vector2(0.0225, 0.004), Vector2(0.0225, 0.02), Vector2(0.018, 0.024)]), GOLD, 16)
			k.xf = Transform3D.IDENTITY
		if q >= 2:
			k.pipe([Vector3(0, 0.33 * s, -0.025), Vector3(0, 0.38 * s, -0.06), Vector3(0, 0.45 * s, -0.07)], [0.012, 0.009, 0.001], GOLD, 9)
		k.metal = false
		k.glow = true
		k.pipe([Vector3(0, 0.13 * s, -0.037), Vector3(0, 0.17 * s, -0.041), Vector3(0, 0.225 * s, -0.036)], [0.002, 0.0055, 0.002], GLOW, 7)
		k.glow = false
	_wrap(-0.062, 0.062, 0.0185)


static func arrow() -> Mesh:
	k = MeshKit.new()
	_arrow_at(Transform3D.IDENTITY, 0.62)
	return k.commit()


## Along -Z, nock at the origin of `t`.
static func _arrow_at(t: Transform3D, length: float) -> void:
	k.xf = t
	k.tube(Vector3.ZERO, Vector3(0, 0, -length), 0.0045, 0.0045, Palette.BONE.darkened(0.15), 8)
	k.metal = true
	k.tube(Vector3(0, 0, -length + 0.01), Vector3(0, 0, -length - 0.045), 0.0125, 0.0, STEEL, 8)
	k.metal = false
	for i in 3:
		var b := Basis(Vector3.BACK, TAU * i / 3.0)
		k.xf = t * Transform3D(b * Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
		k.plate(PackedVector2Array([Vector2(0.015, 0.003), Vector2(0.03, 0.02), Vector2(0.085, 0.018), Vector2(0.105, 0.003)]), 0.002, Palette.RED if i == 0 else Palette.BONE)
	k.xf = Transform3D.IDENTITY


static func _crossbow(q: int) -> void:
	var dark := WOOD.darkened(0.18)
	k.pipe([Vector3(0, -0.01, 0.3), Vector3(0, 0.0, 0.16), Vector3(0, 0.012, 0.02), Vector3(0, 0.012, -0.2), Vector3(0, 0.012, -0.42)], [0.036, 0.03, 0.0265, 0.0275, 0.024], WOOD, 14)
	k.box(Vector3(0, -0.018, 0.315), Vector3(0.05, 0.12, 0.05), dark)
	k.pipe([Vector3(0, 0.0, 0.06), Vector3(0, -0.05, 0.085), Vector3(0, -0.11, 0.1)], [0.021, 0.0185, 0.021], dark, 12)
	k.metal = true
	k.pipe([Vector3(0, -0.012, 0.03), Vector3(0, -0.045, 0.02), Vector3(0, -0.05, 0.05)], [0.004, 0.005, 0.004], GOLD, 8)
	k.box(Vector3(0, 0.04, -0.17), Vector3(0.024, 0.01, 0.46), DARK) # groove
	k.box(Vector3(0, 0.015, -0.41), Vector3(0.075, 0.056, 0.045), GOLD)
	for s in [-1.0, 1.0]:
		k.pipe([Vector3(0.02 * s, 0.02, -0.415), Vector3(0.13 * s, 0.022, -0.425), Vector3(0.235 * s, 0.024, -0.385), Vector3(0.3 * s, 0.026, -0.3), Vector3(0.315 * s, 0.026, -0.275)], [0.0165, 0.0155, 0.0125, 0.008, 0.009], STEEL, 12)
		if q >= 2:
			k.tube(Vector3(0.16 * s, 0.024, -0.43), Vector3(0.18 * s, 0.024, -0.5), 0.011, 0.0, GOLD, 9)
	k.pipe([Vector3(-0.028, 0.0, -0.44), Vector3(-0.026, -0.03, -0.5), Vector3(0, -0.035, -0.515), Vector3(0.026, -0.03, -0.5), Vector3(0.028, 0.0, -0.44)], [0.006, 0.006, 0.006, 0.006, 0.006], DARK, 8) # stirrup
	k.metal = false
	for s in [-1.0, 1.0]:
		k.tube(Vector3(0.31 * s, 0.028, -0.29), Vector3(0, 0.048, -0.03), 0.0032, 0.0032, Palette.BONE, 6)
	for i in 3:
		_arrow_at(Transform3D(Basis(Vector3.UP, (1 - i) * 0.05), Vector3((i - 1) * 0.013, 0.053, -0.02)), 0.4)
	k.glow = true
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.0285 * s, 0.012, -0.12), Vector3(0.006, 0.012, 0.18), GLOW, Basis.IDENTITY, 0.002)
	k.glow = false
	_gem(Vector3(0, 0.015, 0.0), 0.001, false)


static func _staff(type: String, q: int) -> void:
	var c: Color = {feu = Palette.GOLD.lerp(Palette.RED, 0.55), givre = Palette.CYAN, foudre = Palette.GOLD.lightened(0.35)}[type]
	var wood := WOOD if type == "feu" else mix(WOOD, Palette.STEEL, 0.5) if type == "givre" else WOOD.darkened(0.35)
	k.pipe([Vector3(0.004, -0.55, 0), Vector3(-0.006, -0.25, 0.004), Vector3(0, 0, 0), Vector3(0.006, 0.25, -0.004), Vector3(0, 0.46, 0)], [0.015, 0.0165, 0.0165, 0.0175, 0.021], wood, 14)
	_wrap(-0.08, 0.08, 0.019)
	_collar(-0.57, 0.02, 0.04)
	_collar(0.13, 0.0215, 0.03)
	_collar(0.43, 0.026, 0.045)
	var top := Vector3(0, 0.6, 0)
	match type:
		"feu": # claws around a flame
			k.metal = true
			for i in 4:
				var b := Basis(Vector3.UP, TAU * i / 4.0 + 0.4)
				k.pipe([b * Vector3(0.018, 0.47, 0), b * Vector3(0.075, 0.53, 0), b * Vector3(0.088, 0.61, 0), b * Vector3(0.05, 0.7 + q * 0.006, 0)], [0.013, 0.0125, 0.0105, 0.001], GOLD, 10)
		"givre": # crown of ice
			for i in 7:
				var b := Basis(Vector3.UP, TAU * i / 7.0)
				var l := 0.15 + 0.05 * (i % 2) + q * 0.006
				k.tube(b * Vector3(0.022, 0.47, 0), b * Vector3(0.05, 0.47 + l * 0.45, 0), 0.011, 0.02, c.lightened(0.35), 6, false)
				k.tube(b * Vector3(0.05, 0.47 + l * 0.45, 0), b * Vector3(0.075, 0.47 + l, 0), 0.02, 0.0, c.lightened(0.55), 6, false)
		"foudre": # two horns and a ring
			k.metal = true
			for s in [-1.0, 1.0]:
				k.pipe([Vector3(0.015 * s, 0.47, 0), Vector3(0.085 * s, 0.51, 0), Vector3(0.105 * s, 0.6, 0), Vector3(0.055 * s, 0.69, 0), Vector3(0.075 * s, 0.76 + q * 0.006, 0)], [0.015, 0.0145, 0.012, 0.0085, 0.001], GOLD, 10)
			var ring := []
			var rad := []
			for i in 25:
				ring.append(top + Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 0.07)
				rad.append(0.0052)
			k.pipe(ring, rad, STEEL, 8)
	k.metal = false
	k.glow = true
	k.ball(top, Vector3.ONE * 0.043, c, 20, 12)
	k.glow = false
	_gem(Vector3(0, 0.45, 0.026), 0.0095, false)


static func mix(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, t)
