class_name WeaponModels
## First-person weapons, seen from half a metre: +Y runs from the hand (origin) to the tip and X is
## the cutting edge, except for the crossbow, which points at -Z. Glowing parts take the colour of
## the weapon's quality.

const STEEL := Color("8b97ad")
const EDGE := Color("cfdbea")
const DARK := Color("515d72")
const WOOD := Palette.WOOD
const WRAP := Color("5a3a2a")
const GOLD := Color("dd9c33")
const GLOW := Color.WHITE
const CORD := Color("cbb68c")
const TRIMS := [Color("858a96"), Color("b07a48"), Color("c3cad6"), Color("d09a3e"), Color("dda743"), Color("dda743")] # iron, bronze, silver, gold

## Where each hand holds the weapon: height along it, and turn around it. Null: not on the weapon.
const HOLDS := {
	epee = [[0.0, 0.0], null], hache = [[0.13, 0.0], [-0.13, 0.0]], marteau = [[0.13, 0.0], [-0.13, 0.0]],
	lance = [[0.0, 0.0], [0.46, 0.0]], arc = [null, [0.0, 0.0]], arbalete = [null, null],
	feu = [[0.0, 0.0], null], givre = [[0.0, 0.0], null], foudre = [[0.0, 0.0], null],
}

static var k: MeshKit
static var _moving := [] # name, mesh, pivot, shader parameters
static var _trim := GOLD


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


## Leather wound around a handle.
static func _wrap(from: float, to: float, r: float, color := WRAP) -> void:
	k.matter = MeshKit.LEATHER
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
	k.matter = 1.0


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
	k.matter = MeshKit.WOOD
	k.pipe([Vector3(0, from, 0), Vector3(0.004, lerpf(from, to, 0.35), 0), Vector3(-0.003, lerpf(from, to, 0.7), 0), Vector3(0, to, 0)], [r * 1.05, r, r * 0.97, r * 1.08], WOOD, 14)
	k.matter = 1.0


## The short handle of a one-handed weapon: a belly in the palm, a hooked end that cannot slip.
static func _handle(top: float, r: float) -> void:
	k.matter = MeshKit.WOOD
	k.pipe([Vector3(0.016, -0.125, 0), Vector3(0.001, -0.085, 0), Vector3(-0.003, 0.0, 0), Vector3(0.006, top * 0.5, 0), Vector3(0, top, 0)], [r * 1.35, r * 1.02, r * 1.12, r * 0.9, r * 1.05], WOOD, 14)
	k.matter = 1.0
	_wrap(-0.06, 0.06, r * 1.22)


## A hatchet: a small bearded blade, a flat poll behind it.
static func _hatchet(q: int) -> void:
	const Y := 0.31
	_handle(0.35, 0.0135)
	_collar(0.225, 0.0165, 0.022)
	k.metal = true
	k.box(Vector3(-0.004, Y, 0), Vector3(0.046, 0.062, 0.036), DARK, Basis.IDENTITY, 0.005)
	k.box(Vector3(-0.036, Y, 0), Vector3(0.026, 0.046, 0.034), STEEL, Basis.IDENTITY, 0.006)
	var beard := 0.082 + q * 0.006
	var pts := PackedVector2Array()
	for p in [[0.014, -0.026], [0.045, -0.032], [0.066, -0.052], [0.082, -beard], [0.108, -beard * 0.86], [0.124, -0.036], [0.128, 0.004], [0.121, 0.038], [0.106, 0.064], [0.074, 0.04], [0.045, 0.029], [0.014, 0.027]]:
		pts.append(Vector2(p[0], p[1] + Y))
	k.plate(pts, 0.018, STEEL, Transform3D.IDENTITY, EDGE, 0.015)
	if q >= 3: # a crest over the socket
		k.tube(Vector3(-0.004, Y + 0.028, 0), Vector3(0.016, Y + 0.075, 0), 0.011, 0.0, GOLD, 10)
	k.metal = false
	if q > 0:
		k.glow = true
		k.pipe([Vector3(0.076, Y - 0.045, 0), Vector3(0.09, Y - 0.004, 0), Vector3(0.08, Y + 0.028, 0)], [0.0035, 0.0105, 0.0035], GLOW, 8)
		k.glow = false
	_gem(Vector3(0, Y, 0.0185), 0.009)


## A small war hammer: a stubby round face, a tapered peen behind it.
static func _mallet(q: int) -> void:
	const Y := 0.31
	_handle(0.34, 0.0145)
	_collar(0.235, 0.0175, 0.024)
	k.metal = true
	k.box(Vector3(0, Y, 0), Vector3(0.062, 0.062, 0.056), DARK, Basis.IDENTITY, 0.008)
	k.lathe(Vector3(0.028, Y, 0), Vector3.RIGHT, PackedVector2Array([Vector2(0.024, 0), Vector2(0.024, 0.014), Vector2(0.036, 0.026), Vector2(0.038, 0.048), Vector2(0.032, 0.056), Vector2(0.0, 0.06)]), STEEL, 16)
	k.lathe(Vector3(0.05, Y, 0), Vector3.RIGHT, PackedVector2Array([Vector2(0.0375, 0), Vector2(0.041, 0.004), Vector2(0.041, 0.01), Vector2(0.0375, 0.014)]), GOLD, 16)
	k.tube(Vector3(-0.026, Y, 0), Vector3(-0.092 - q * 0.004, Y - 0.012, 0), 0.027, 0.006, STEEL, 8)
	k.lathe(Vector3(0, Y + 0.03, 0), Vector3.UP, PackedVector2Array([Vector2(0.017, 0), Vector2(0.017, 0.007), Vector2(0.01, 0.013), Vector2(0.0, 0.016 + q * 0.004)]), GOLD, 12)
	k.metal = false
	if q > 0:
		k.glow = true
		for z in [-1.0, 1.0]:
			k.box(Vector3(0, Y, 0.0285 * z), Vector3(0.008, 0.04, 0.004), GLOW, Basis.IDENTITY, 0.001)
			k.box(Vector3(0, Y, 0.0285 * z), Vector3(0.026, 0.007, 0.004), GLOW, Basis.IDENTITY, 0.001)
		k.glow = false
	else:
		_gem(Vector3(0, Y, 0.0285), 0.009)


## The single blade is on the side of +x, the one that Gestures turns towards the enemy.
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
	for s in [-1.0, 1.0] if two else [1.0]:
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
		k.tube(Vector3(-0.025, 0.6, 0), Vector3(-0.12, 0.585, 0), 0.022, 0.0, STEEL, 12)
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


## In a pair, axes and hammers are hatchets and small hammers, made for one hand.
static func build(w: Dictionary, paired := false) -> MeshInstance3D:
	k = MeshKit.new()
	_moving = []
	_trim = TRIMS[w.q]
	var q: int = w.q
	match w.type:
		"epee": _sword(q)
		"hache": _hatchet(q) if paired else _axe(q)
		"marteau": _mallet(q) if paired else _hammer(q)
		"lance": _spear(q)
		"arc": _bow(q)
		"arbalete": _crossbow(q)
		_: _staff(w.type, q)
	var root := node(k.commit(), material(false, w))
	root.material_override.set_shader_parameter("grain_axis", 2 if w.type == "arbalete" else 1)
	if w.type == "arc":
		root.material_override.set_shader_parameter("flex", 1)
	for m in _moving:
		var n := node(m[1], material(false, w))
		n.name = m[0]
		n.position = m[2]
		for key in m[3]:
			n.material_override.set_shader_parameter(key, m[3][key])
		root.add_child(n)
	return root


## A piece that ViewModel moves on its own, modelled around its pivot.
static func _piece(id: String, pivot: Vector3, model: Callable, params := {}) -> void:
	var keep := k
	k = MeshKit.new()
	model.call()
	_moving.append([id, k.commit(), pivot, params])
	k = keep


## A smooth pipe through a few points, flattened by `s`.
static func _limb(points: Array, radii: Array, color: Color, s := Vector3.ONE, segs := 16, per := 5) -> void:
	var pts := []
	var rad := []
	var n := points.size()
	for i in n - 1:
		for j in per + (1 if i == n - 2 else 0):
			var f := float(j) / per
			pts.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, n - 1)], f) / s)
			rad.append(lerpf(radii[i], radii[i + 1], f))
	var keep := k.xf
	k.xf = keep * Transform3D(Basis.from_scale(s), Vector3.ZERO)
	k.pipe(pts, rad, color, segs)
	k.xf = keep


## A ring around something that runs along `dir`, as flat as it.
static func _band(p: Vector3, dir: Vector3, r: float, h: float, color: Color, s := Vector3.ONE) -> void:
	var y := dir.normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized() if absf(y.x) < 0.9 else Vector3.UP
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(x * s.x, y, x.cross(y) * s.z), p)
	k.lathe(Vector3(0, -h / 2, 0), Vector3.UP, PackedVector2Array([Vector2(r * 0.86, 0), Vector2(r, h * 0.18), Vector2(r * 1.05, h * 0.5), Vector2(r, h * 0.82), Vector2(r * 0.86, h)]), color, 18)
	k.xf = keep


## Turns of cord, side by side.
static func _cord(p: Vector3, dir: Vector3, r: float, turns: int, color := CORD, s := Vector3.ONE) -> void:
	for i in turns:
		_band(p + dir.normalized() * (i - (turns - 1) / 2.0) * 0.0052, dir, r, 0.0056, color.darkened(0.07 * (i % 2)), s)


static func _bow(q: int) -> void:
	# ViewModel draws the string and bends the limbs. Tips at (0, ±0.56, 0.15).
	const FLAT := Vector3(1.45, 1, 0.72)
	for s in [-1.0, 1.0]:
		k.matter = MeshKit.WOOD
		# Heartwood on the belly, a strip of pale sapwood on the back.
		_limb([Vector3(0, 0.03 * s, 0), Vector3(0, 0.12 * s, -0.018), Vector3(0, 0.24 * s, -0.03), Vector3(0, 0.36 * s, -0.012), Vector3(0, 0.47 * s, 0.055), Vector3(0, 0.56 * s, 0.15)], [0.019, 0.0185, 0.0165, 0.0145, 0.0115, 0.0085], Color("6e4426"), FLAT, 18)
		_limb([Vector3(0, 0.1 * s, -0.027), Vector3(0, 0.17 * s, -0.0365), Vector3(0, 0.25 * s, -0.0385), Vector3(0, 0.36 * s, -0.0205), Vector3(0, 0.46 * s, 0.038), Vector3(0, 0.54 * s, 0.119)], [0.004, 0.0105, 0.0105, 0.0095, 0.0085, 0.005], Color("c79a5e"), Vector3(1.55, 1, 0.55), 12)
		k.matter = 1.0
		# Horn nocks that curl forward
		_limb([Vector3(0, 0.535 * s, 0.12), Vector3(0, 0.565 * s, 0.152), Vector3(0, 0.6 * s, 0.15), Vector3(0, 0.63 * s, 0.115)], [0.0085, 0.0105, 0.0085, 0.002], Color("d8c7a0"), Vector3(1.15, 1, 0.9), 14)
		k.matter = MeshKit.LEATHER
		_cord(Vector3(0, 0.505 * s, 0.09), Vector3(0, 0.75 * s, 0.66), 0.0118, 7, CORD, Vector3(1.35, 1, 0.85))
		_cord(Vector3(0, 0.33 * s, -0.021), Vector3(0, 1.0 * s, 0.28), 0.0165, 6, Color("8a3a2a"), Vector3(1.35, 1, 0.85))
		_cord(Vector3(0, 0.205 * s, -0.0285), Vector3(0, 1.0 * s, -0.1), 0.0185, 4, CORD, Vector3(1.35, 1, 0.85))
		k.matter = 1.0
		k.metal = true
		_band(Vector3(0, 0.082 * s, -0.01), Vector3(0, 1, -0.2 * s), 0.0225, 0.022, _trim, Vector3(1.25, 1, 0.95))
		_band(Vector3(0, 0.108 * s, -0.015), Vector3(0, 1, -0.2 * s), 0.0215, 0.009, _trim.darkened(0.25), Vector3(1.25, 1, 0.95))
		_limb([Vector3(0, 0.1 * s, -0.031), Vector3(0, 0.14 * s, -0.043), Vector3(0, 0.18 * s, -0.0425)], [0.013, 0.0085, 0.001], _trim, Vector3(1.3, 1, 0.45), 12) # langets
		if q >= 2:
			for x in [-1.0, 1.0]:
				_limb([Vector3(0.018 * x, 0.265 * s, -0.03), Vector3(0.032 * x, 0.31 * s, -0.055), Vector3(0.026 * x, 0.37 * s, -0.068)], [0.0065, 0.0055, 0.0008], _trim, Vector3.ONE, 9)
		if q >= 4:
			_limb([Vector3(0, 0.4 * s, 0.0), Vector3(0, 0.46 * s, -0.02), Vector3(0, 0.55 * s, 0.03)], [0.009, 0.008, 0.001], _trim, Vector3(0.6, 1, 1.5), 9)
		k.metal = false
		k.glow = true
		for i in 3: # runes let into the back
			var p := Vector3(0, (0.232 + 0.026 * i) * s, -0.0435 + 0.0016 * i)
			k.box(p, Vector3(0.0035, 0.014, 0.003), GLOW, Basis.IDENTITY, 0.001)
			k.box(p + Vector3(0.004 * (1 - 2 * (i % 2)), 0.003, 0), Vector3(0.008, 0.003, 0.003), GLOW, Basis(Vector3.BACK, 0.6), 0.001)
		k.glow = false
	k.matter = MeshKit.WOOD
	_limb([Vector3(0, -0.075, 0.0), Vector3(0, -0.03, 0.009), Vector3(0, 0.03, 0.009), Vector3(0, 0.075, 0.0)], [0.019, 0.0205, 0.0205, 0.019], Color("5a3620"), Vector3(0.9, 1, 1.15), 16)
	k.matter = 1.0
	_wrap(-0.06, 0.06, 0.0235)
	k.metal = true
	_limb([Vector3(-0.018, 0.074, -0.012), Vector3(-0.034, 0.077, -0.014), Vector3(-0.042, 0.088, -0.014)], [0.005, 0.0045, 0.003], _trim, Vector3.ONE, 9) # arrow rest
	k.metal = false


static func arrow() -> Mesh:
	k = MeshKit.new()
	_arrow_at(Transform3D.IDENTITY, 0.62)
	return k.commit()


static func bolt() -> Mesh:
	k = MeshKit.new()
	_arrow_at(Transform3D.IDENTITY, 0.36, 1.25)
	return k.commit()


## Along -Z, nock at the origin of `t`.
static func _arrow_at(t: Transform3D, length: float, fat := 1.0) -> void:
	k.xf = t
	k.matter = MeshKit.WOOD
	k.pipe([Vector3.ZERO, Vector3(0, 0, -0.1), Vector3(0, 0, -length * 0.6), Vector3(0, 0, -length)], [0.0042 * fat, 0.005 * fat, 0.005 * fat, 0.0042 * fat], Color("b98d5a"), 10)
	k.matter = MeshKit.LEATHER
	for z in [-0.018, -0.122, -length + 0.012]:
		_cord(Vector3(0, 0, z), Vector3.BACK, 0.0058 * fat, 3, Color("8a3a2a"))
	k.matter = 1.0
	k.metal = true
	k.lathe(Vector3(0, 0, -length + 0.004), Vector3.FORWARD, PackedVector2Array([Vector2(0.0062, 0), Vector2(0.0068, 0.012), Vector2(0.0035, 0.034)]) , STEEL, 10)
	for i in 2: # a broadhead of four blades with barbs
		k.xf = t * Transform3D(Basis(Vector3.BACK, PI / 2.0 * i + 0.785) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -length))
		k.plate(PackedVector2Array([Vector2(0, 0.058), Vector2(0.0085, 0.036), Vector2(0.0175, 0.0), Vector2(0.0055, 0.008), Vector2(-0.0055, 0.008), Vector2(-0.0175, 0.0), Vector2(-0.0085, 0.036)]), 0.0032, STEEL, Transform3D.IDENTITY, EDGE)
	k.metal = false
	for i in 3:
		k.xf = t * Transform3D(Basis(Vector3.BACK, TAU * i / 3.0) * Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
		var c := Palette.RED.darkened(0.15) if i == 0 else Palette.BONE.darkened(0.08)
		for j in 5: # barbs of the feather
			var x := 0.026 + j * 0.0175
			var h := (0.021 - 0.0026 * j) * fat
			k.plate(PackedVector2Array([Vector2(x, 0.004), Vector2(x + 0.0165, 0.004), Vector2(x + 0.0075, h - 0.002), Vector2(x - 0.0095, h)]), 0.0016, c.darkened(0.12 * (j % 2)))
	k.xf = Transform3D.IDENTITY


static func _crossbow(q: int) -> void:
	# ViewModel moves the string, the lath, the fore-end that cocks it, and the bolts.
	var walnut := Color("6b4227")
	k.matter = MeshKit.WOOD
	_limb([Vector3(0, -0.035, 0.345), Vector3(0, -0.022, 0.27), Vector3(0, -0.004, 0.17), Vector3(0, 0.004, 0.08), Vector3(0, 0.008, -0.05), Vector3(0, 0.009, -0.22), Vector3(0, 0.009, -0.42)], [0.043, 0.04, 0.0285, 0.0315, 0.0315, 0.029, 0.0265], walnut, Vector3(0.78, 1.08, 1), 20)
	k.box(Vector3(0, -0.04, 0.345), Vector3(0.05, 0.135, 0.03), walnut.darkened(0.25))
	_limb([Vector3(0, -0.005, 0.065), Vector3(0, -0.055, 0.088), Vector3(0, -0.105, 0.105), Vector3(0, -0.125, 0.102)], [0.024, 0.0185, 0.0215, 0.02], walnut.darkened(0.1), Vector3(0.9, 1, 1.1), 16)
	k.matter = MeshKit.LEATHER
	_limb([Vector3(0, -0.045, 0.083), Vector3(0, -0.08, 0.097), Vector3(0, -0.108, 0.106)], [0.0205, 0.0215, 0.0235], WRAP, Vector3(0.92, 1, 1.1), 16)
	k.matter = 1.0
	k.metal = true
	_limb([Vector3(0, -0.03, 0.035), Vector3(0, -0.075, 0.02), Vector3(0, -0.088, 0.055), Vector3(0, -0.072, 0.085)], [0.0042, 0.0042, 0.0042, 0.004], _trim, Vector3(1.6, 1, 1), 10) # trigger guard
	_limb([Vector3(0, -0.022, 0.045), Vector3(0, -0.045, 0.043), Vector3(0, -0.062, 0.05)], [0.0042, 0.0038, 0.003], STEEL, Vector3(1.3, 1, 1), 9)
	for s in [-1.0, 1.0]: # rails of the groove, engraved side plates and their rivets
		k.box(Vector3(0.0145 * s, 0.042, -0.21), Vector3(0.008, 0.012, 0.42), DARK, Basis.IDENTITY, 0.002)
		k.plate(PackedVector2Array([Vector2(-0.1, -0.012), Vector2(0.05, -0.02), Vector2(0.085, 0.002), Vector2(0.05, 0.018), Vector2(-0.1, 0.013), Vector2(-0.125, 0.0)]), 0.005, _trim, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.0255 * s, 0.008, -0.03)), _trim.lightened(0.15), 0.002)
		for z in [-0.115, 0.035, 0.08]:
			k.ball(Vector3(0.0285 * s, 0.007, z), Vector3(0.0025, 0.0045, 0.0045), STEEL, 10, 6)
	k.box(Vector3(0, 0.036, -0.21), Vector3(0.022, 0.008, 0.42), DARK, Basis.IDENTITY, 0.002)
	k.box(Vector3(0, 0.044, 0.03), Vector3(0.03, 0.026, 0.075), _trim, Basis.IDENTITY, 0.006) # lock
	k.box(Vector3(0, 0.066, 0.045), Vector3(0.006, 0.026, 0.01), DARK) # rear sight
	k.box(Vector3(0, 0.012, -0.415), Vector3(0.062, 0.062, 0.04), _trim, Basis.IDENTITY, 0.008)
	_limb([Vector3(-0.03, 0.0, -0.43), Vector3(-0.038, -0.01, -0.48), Vector3(-0.022, -0.016, -0.52), Vector3(0.022, -0.016, -0.52), Vector3(0.038, -0.01, -0.48), Vector3(0.03, 0.0, -0.43)], [0.0062, 0.0062, 0.0066, 0.0066, 0.0062, 0.0062], DARK, Vector3.ONE, 10) # stirrup
	k.lathe(Vector3(0, -0.035, 0.356), Vector3.BACK, PackedVector2Array([Vector2(0.018, 0), Vector2(0.018, 0.006), Vector2(0.008, 0.009), Vector2(0, 0.009)]), _trim, 16)
	k.metal = false
	k.matter = MeshKit.LEATHER
	for s in [-1.0, 1.0]: # lashings that hold the lath
		for i in 5:
			_limb([Vector3(0.012 * s, 0.045, -0.392 - 0.006 * i), Vector3(0.034 * s, 0.035, -0.4 - 0.007 * i), Vector3(0.034 * s, -0.008, -0.4 - 0.007 * i), Vector3(0.012 * s, -0.022, -0.392 - 0.006 * i)], [0.0032, 0.0034, 0.0034, 0.0032], CORD.darkened(0.08 * (i % 2)), Vector3.ONE, 7, 3)
	k.matter = 1.0
	k.glow = true
	for s in [-1.0, 1.0]:
		for i in 3:
			k.box(Vector3(0.0288 * s, 0.009, -0.085 + 0.045 * i), Vector3(0.002, 0.01, 0.026 - 0.004 * i), GLOW, Basis(Vector3.RIGHT, 0.5 * (i % 2)), 0.001)
	k.glow = false
	_piece("lath", Vector3.ZERO, func():
		k.metal = true
		for s in [-1.0, 1.0]:
			_limb([Vector3(0, 0.024, -0.42), Vector3(0.09 * s, 0.024, -0.424), Vector3(0.18 * s, 0.025, -0.405), Vector3(0.26 * s, 0.026, -0.345), Vector3(0.315 * s, 0.026, -0.275)], [0.018, 0.0172, 0.0145, 0.0115, 0.0085], STEEL, Vector3(1, 1.25, 0.62), 16)
			_limb([Vector3(0.302 * s, 0.026, -0.29), Vector3(0.322 * s, 0.026, -0.268), Vector3(0.338 * s, 0.026, -0.275), Vector3(0.342 * s, 0.026, -0.295)], [0.0095, 0.0105, 0.007, 0.002], _trim, Vector3.ONE, 12)
			for x in [0.075, 0.2]:
				_band(Vector3(x * s, 0.0245, -0.424 if x < 0.1 else -0.395), Vector3(1, 0, 0.1 * s if x < 0.1 else 0.45 * s), 0.0205 if x < 0.1 else 0.0175, 0.013, _trim, Vector3(1.05, 1, 0.75))
			if q >= 2:
				_limb([Vector3(0.12 * s, 0.026, -0.43), Vector3(0.145 * s, 0.03, -0.47), Vector3(0.19 * s, 0.032, -0.5)], [0.0095, 0.0075, 0.0008], _trim, Vector3.ONE, 9)
			if q >= 4:
				_limb([Vector3(0.21 * s, 0.028, -0.395), Vector3(0.24 * s, 0.045, -0.42), Vector3(0.285 * s, 0.05, -0.43)], [0.008, 0.006, 0.0008], _trim, Vector3.ONE, 9)
		k.metal = false, {flex = 2, grain_axis = 0})
	_piece("pump", Vector3(0, -0.012, -0.2), func():
		k.matter = MeshKit.WOOD
		_limb([Vector3(0, -0.012, -0.075), Vector3(0, -0.017, -0.04), Vector3(0, -0.017, 0.04), Vector3(0, -0.012, 0.075)], [0.0285, 0.0325, 0.0325, 0.0285], walnut.darkened(0.2), Vector3(1.05, 0.8, 1), 18)
		k.matter = MeshKit.LEATHER
		for i in 6:
			_band(Vector3(0, -0.017, -0.045 + 0.018 * i), Vector3.BACK, 0.0335, 0.012, WRAP.darkened(0.1 * (i % 2)), Vector3(1.05, 1, 0.8))
		k.matter = 1.0
		k.metal = true
		for s in [-1.0, 1.0]: # arms that pull the string back
			_limb([Vector3(0.03 * s, 0.0, 0.04), Vector3(0.036 * s, 0.03, 0.03), Vector3(0.022 * s, 0.058, 0.015)], [0.005, 0.0045, 0.0055], _trim, Vector3.ONE, 9)
		k.metal = false, {grain_axis = 2})


static func _crystal(p: Vector3, dir: Vector3, r: float, h: float, color: Color) -> void:
	var y := dir.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.8 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var rows := [Vector2(r * 0.55, 0), Vector2(r, h * 0.22), Vector2(r * 0.82, h * 0.68), Vector2(0.0004, h)]
	k.matter = MeshKit.ICE
	for i in 6:
		for j in 3:
			var q := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * c[0] / 6.0
				var row: Vector2 = rows[c[1]] * Vector2(1.0 + 0.16 * sin(c[0] % 6 * 2.4), 1.0)
				q.append(p + (x * cos(a) + z * sin(a)) * row.x + y * row.y)
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if n.dot((q[0] + q[1]) / 2.0 - p - y * rows[j].y) < 0.0:
				n = -n
			k._quad(q.map(func(v): return k._v(v, n, color.lightened(0.12 * ((i + j) % 3)))))
	k.matter = 1.0


static func _flame(r: float, h: float) -> void:
	k.matter = MeshKit.FLAME
	k.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.004, -0.01), Vector2(r * 0.75, 0.0), Vector2(r, h * 0.18), Vector2(r * 0.9, h * 0.36), Vector2(r * 0.62, h * 0.58), Vector2(r * 0.3, h * 0.8), Vector2(0.001, h)]), Color("ff9a2a"), 18)
	k.matter = 1.0


static func _staff(type: String, q: int) -> void:
	var wood: Color = {feu = Color("5e3320"), givre = Color("8d8272"), foudre = Color("3c2f33")}[type]
	k.matter = MeshKit.WOOD
	# A gnarled branch: a main stem and two shoots twisted around it.
	_limb([Vector3(0.004, -0.55, 0), Vector3(-0.007, -0.3, 0.005), Vector3(0.002, -0.1, 0), Vector3(-0.002, 0.1, 0), Vector3(0.007, 0.28, -0.005), Vector3(0, 0.46, 0)], [0.0135, 0.0165, 0.0175, 0.018, 0.0185, 0.022], wood, Vector3.ONE, 16)
	for s in 2:
		var pts := []
		var rad := []
		for i in 25:
			var f := i / 24.0
			var a := f * 7.5 + PI * s
			var r := 0.0165 + 0.004 * f
			pts.append(Vector3(cos(a) * r, lerpf(0.15, 0.475, f), sin(a) * r))
			rad.append(lerpf(0.0065, 0.0085, f) * (0.35 + 0.65 * smoothstep(0.0, 0.15, f)))
		k.pipe(pts, rad, wood.lightened(0.07 + 0.05 * s), 9)
	for i in 3: # knots
		k.ball(Vector3([0.015, -0.014, 0.012][i], [-0.22, -0.38, 0.12][i], 0.006), Vector3(0.0085, 0.014, 0.009), wood.darkened(0.15), 10, 7)
	k.matter = 1.0
	_wrap(-0.085, 0.085, 0.0205)
	k.matter = MeshKit.LEATHER
	_cord(Vector3(0, 0.1, 0), Vector3.UP, 0.021, 4)
	_cord(Vector3(0, -0.1, 0), Vector3.UP, 0.02, 4)
	k.matter = 1.0
	k.metal = true
	k.lathe(Vector3(0, -0.6, 0), Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0.008), Vector2(0.013, 0.05), Vector2(0.019, 0.055), Vector2(0.019, 0.075), Vector2(0.015, 0.08)]), _trim, 16)
	k.metal = false
	_collar(0.44, 0.0285, 0.02, _trim)
	_collar(0.465, 0.025, 0.012, _trim.darkened(0.2))
	k.glow = true
	for i in 5 + q: # runes winding up the stem
		var a := i * 1.25
		var y := 0.17 + i * 0.026
		k.box(Vector3(cos(a) * 0.0195, y, sin(a) * 0.0195), Vector3(0.004, 0.013, 0.004), GLOW, Basis(Vector3.UP, -a), 0.001)
	k.glow = false
	_piece("charm", Vector3(0.02, 0.435, 0.008), func(): # beads and a feather on a thong
		k.matter = MeshKit.LEATHER
		k.pipe([Vector3.ZERO, Vector3(0.012, -0.03, 0.004), Vector3(0.013, -0.085, 0.004)], [0.0018, 0.0018, 0.0018], WRAP, 6)
		k.matter = 1.0
		k.ball(Vector3(0.0125, -0.045, 0.004), Vector3.ONE * 0.0065, Color("b8452f"), 10, 7)
		k.metal = true
		k.ball(Vector3(0.013, -0.058, 0.004), Vector3.ONE * 0.0052, _trim, 10, 7)
		k.metal = false
		k.plate(PackedVector2Array([Vector2(0, 0), Vector2(0.009, -0.018), Vector2(0.0075, -0.05), Vector2(0, -0.066), Vector2(-0.007, -0.045), Vector2(-0.008, -0.016)]), 0.002, {feu = Color("c9512c"), givre = Color("dfe8ee"), foudre = Color("3f4d78")}[type], Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.013, -0.082, 0.004))))
	match type:
		"feu": _brazier(q)
		"givre": _frost(q)
		"foudre": _dynamo(q)


## Iron claws around burning coals.
static func _brazier(q: int) -> void:
	k.metal = true
	k.lathe(Vector3(0, 0.475, 0), Vector3.UP, PackedVector2Array([Vector2(0.018, 0), Vector2(0.03, 0.01), Vector2(0.052, 0.034), Vector2(0.058, 0.056), Vector2(0.054, 0.058), Vector2(0.046, 0.036), Vector2(0, 0.024)]), DARK, 24)
	_band(Vector3(0, 0.533, 0), Vector3.UP, 0.0585, 0.012, _trim)
	var n := 4 + mini(q, 3)
	for i in n:
		var b := Basis(Vector3.UP, TAU * i / n + 0.4)
		_limb([b * Vector3(0.03, 0.482, 0), b * Vector3(0.071, 0.525, 0), b * Vector3(0.086, 0.59, 0), b * Vector3(0.074, 0.655, 0), b * Vector3(0.044, 0.7 + q * 0.006, 0)], [0.0085, 0.0095, 0.0085, 0.0065, 0.0008], DARK.lerp(_trim, 0.35), Vector3.ONE, 10)
		k.ball(b * Vector3(0.0605, 0.533, 0), Vector3.ONE * 0.0075, _trim, 10, 7)
	k.metal = false
	for i in 11:
		var a := i * 2.4
		var r := 0.011 * sqrt(i)
		k.glow = i % 2 == 0
		k.box(Vector3(cos(a) * r, 0.525 + 0.006 * (i % 3), sin(a) * r), Vector3(0.022, 0.018, 0.02), Color("ff6a1e") if k.glow else Color("2a2022"), Basis(Vector3(1, i, 2).normalized(), i * 1.7), 0.004)
	k.glow = false
	_piece("flame", Vector3(0, 0.53, 0), func():
		_flame(0.046, 0.2)
		_flame(0.028, 0.125))


## A great crystal floating in a crown of ice.
static func _frost(q: int) -> void:
	var ice := Color("8fd6f2")
	k.metal = true
	k.lathe(Vector3(0, 0.475, 0), Vector3.UP, PackedVector2Array([Vector2(0.018, 0), Vector2(0.034, 0.014), Vector2(0.036, 0.026), Vector2(0.02, 0.03), Vector2(0, 0.03)]), _trim, 18)
	for i in 3:
		var b := Basis(Vector3.UP, TAU * i / 3.0 + 0.5)
		_limb([b * Vector3(0.026, 0.485, 0), b * Vector3(0.066, 0.52, 0), b * Vector3(0.076, 0.58, 0), b * Vector3(0.058, 0.635, 0), b * Vector3(0.068, 0.675, 0)], [0.0075, 0.0082, 0.0068, 0.0048, 0.0007], _trim, Vector3.ONE, 10)
	k.metal = false
	for i in 8:
		var b := Basis(Vector3.UP, TAU * i / 8.0)
		_crystal(b * Vector3(0.012, 0.485, 0), b * Vector3(0.6 + 0.3 * (i % 2), 1, 0), 0.0115, 0.06 + 0.024 * (i % 3), ice)
	for i in 7: # rime spreading down the wood
		var a := i * 2.1
		_crystal(Vector3(cos(a) * 0.016, 0.44 - 0.032 * i, sin(a) * 0.016), Vector3(cos(a), 0.5, sin(a)), 0.0062, 0.024 - 0.002 * i, ice.lightened(0.3))
	_piece("crystal", Vector3(0, 0.605, 0), func():
		_crystal(Vector3(0, 0.0, 0), Vector3.UP, 0.029 + q * 0.001, 0.1 + q * 0.004, ice)
		_crystal(Vector3(0, 0.004, 0), Vector3.DOWN, 0.029 + q * 0.001, 0.068, ice))
	_piece("orbit", Vector3(0, 0.61, 0), func():
		for i in 4 + mini(q, 2):
			var b := Basis(Vector3.UP, TAU * i / (4.0 + mini(q, 2)))
			_crystal(b * Vector3(0.078, -0.014 + 0.018 * (i % 2), 0), Vector3(0.15, 1, 0.1), 0.0065, 0.032, ice.lightened(0.2)))


## Two horns, rings that spin inside one another and a captive storm.
static func _dynamo(q: int) -> void:
	k.metal = true
	k.lathe(Vector3(0, 0.475, 0), Vector3.UP, PackedVector2Array([Vector2(0.02, 0), Vector2(0.031, 0.006), Vector2(0.031, 0.012), Vector2(0.018, 0.018), Vector2(0.018, 0.026), Vector2(0.026, 0.032), Vector2(0.026, 0.038), Vector2(0.0, 0.044)]), Color("a8683c"), 20)
	for s in [-1.0, 1.0]:
		_limb([Vector3(0.018 * s, 0.482, 0), Vector3(0.08 * s, 0.505, 0), Vector3(0.112 * s, 0.575, 0), Vector3(0.1 * s, 0.655, 0), Vector3(0.062 * s, 0.7, 0), Vector3(0.074 * s, 0.765 + q * 0.006, 0)], [0.0125, 0.0135, 0.012, 0.0095, 0.0068, 0.0008], _trim, Vector3(1, 1, 1.2), 14)
		for i in 5: # copper windings
			_band(Vector3((0.103 + 0.0025 * i - 0.0012 * i * i) * s, 0.545 + 0.011 * i, 0), Vector3(0.25 * s * (1.0 - 0.5 * i), 1, 0), 0.0155, 0.009, Color("b8683a").darkened(0.1 * (i % 2)), Vector3(1, 1, 1.2))
		if q >= 3:
			_limb([Vector3(0.108 * s, 0.59, 0), Vector3(0.14 * s, 0.62, 0), Vector3(0.145 * s, 0.67, 0)], [0.0085, 0.006, 0.0008], _trim, Vector3.ONE, 9)
	k.metal = false
	for i in 2:
		_piece("ring%d" % i, Vector3(0, 0.605, 0), func():
			var pts := []
			var rad := []
			for j in 33:
				pts.append(Vector3(cos(TAU * j / 32.0), 0, sin(TAU * j / 32.0)) * (0.075 - 0.019 * i))
				rad.append(0.0048 - 0.0008 * i)
			k.metal = true
			k.pipe(pts, rad, STEEL if i == 0 else _trim, 10)
			for j in 4:
				k.ball(pts[j * 8], Vector3.ONE * 0.0078, _trim, 10, 7)
			k.metal = false)
	_piece("core", Vector3(0, 0.605, 0), func():
		k.glow = true
		k.ball(Vector3.ZERO, Vector3.ONE * 0.031, Color("ffe27a"), 20, 12)
		k.glow = false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 6:
		_piece("arc%d" % i, Vector3(0, 0.605, 0), func():
			var pts := []
			var rad := []
			var tilt := rng.randf_range(-0.9, 0.9)
			for j in 9:
				var f := j / 8.0
				pts.append(Vector3(lerpf(0.026, 0.1 + 0.03 * (i % 2), f), tilt * 0.09 * f, 0) + Vector3(0, rng.randf_range(-0.014, 0.014), rng.randf_range(-0.014, 0.014)) * sin(PI * f) * 1.4)
				rad.append(lerpf(0.0032, 0.0011, f))
			k.glow = true
			k.pipe(pts, rad, Color("fff3b0"), 6)
			k.glow = false)
