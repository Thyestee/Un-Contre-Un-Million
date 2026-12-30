extends RefCounted
## Trees, bushes and rocks. Lengths in metres, foot at the origin.

const Sculpt := preload("sculpt.gd")
const P := preload("res://scripts/world/palette.gd")
const NAMES := ["tree_0", "tree_1", "tree_2", "pine", "bush", "rock_0", "rock_1", "dead_0", "dead_1", "grave_0", "grave_1", "grave_2", "angel"]


static func build(what: String) -> MeshKit:
	var k := MeshKit.new()
	var s := Sculpt.new(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(what)
	match what:
		"tree_0": _tree(s, rng, P.MOSS.lerp(P.GREEN, 0.45))
		"tree_1": _tree(s, rng, P.MOSS)
		"tree_2": _tree(s, rng, P.GOLD.lerp(P.WOOD, 0.35))
		"pine": _pine(s, rng)
		"bush": _bush(s, rng)
		"rock_0": _rock(s, rng, 1.0)
		"rock_1": _rock(s, rng, 0.6)
		"dead_0", "dead_1": _dead_tree(s, rng)
		"grave_0": _headstone(s, 0)
		"grave_1": _headstone(s, 1)
		"grave_2": _headstone(s, 2)
		"angel": _angel(s)
	s.flush()
	# Scenery has no skeleton: its creases are darkened in the vertex colours.
	for i in k.cols.size():
		var ao := k.skin[i * 4 + 3] / 255.0
		var c := k.cols[i]
		k.cols[i] = Color(c.r * lerpf(0.42, 1.0, ao), c.g * lerpf(0.4, 1.0, ao), c.b * lerpf(0.55, 1.0, ao), c.a)
	return k


static func _tree(s: Sculpt, rng: RandomNumberGenerator, leaf: Color) -> void:
	var bark := P.WOOD.lerp(P.STONE, 0.2)
	s.part(0.09, 900)
	s.limb([Vector3(0, -0.4, 0), Vector3(0.05, 1.2, 0), Vector3(0.12, 2.6, 0.05), Vector3(0.1, 4.0, 0)], [0.46, 0.27, 0.23, 0.12], bark, 0, 0.2)
	s.limb([Vector3(0.1, 2.3, 0), Vector3(0.6, 3.1, 0.2), Vector3(1.1, 3.8, 0.4)], [0.17, 0.12, 0.07], bark, 0, 0.15)
	s.limb([Vector3(0.1, 2.0, 0), Vector3(-0.5, 2.9, -0.2), Vector3(-1.0, 3.7, -0.3)], [0.15, 0.11, 0.06], bark, 0, 0.15)
	for i in 5: # roots
		var a := TAU * i / 5.0 + rng.randf() * 0.6
		s.cone(Vector3(cos(a) * 0.2, 0.35, sin(a) * 0.2), Vector3(cos(a) * 0.85, -0.15, sin(a) * 0.85), 0.17, 0.09, bark, 0, 0.2)
	s.part(0.17, 2600)
	var lumps := [[0, 4.7, 0, 1.75], [1.35, 4.2, 0.5, 1.15], [-1.25, 4.2, -0.3, 1.25], [0.2, 5.9, 0.2, 1.15], [0.1, 4.1, -1.3, 1.1], [-0.3, 4.2, 1.35, 1.1]]
	for l in lumps:
		var c := Vector3(l[0], l[1], l[2])
		s.ball(c, Vector3(l[3], l[3] * 0.82, l[3]), leaf, 0, 0.25)
		for i in 9: # tufts
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 1), rng.randf_range(-1, 1)).normalized()
			var r := rng.randf_range(0.34, 0.55)
			s.ball(c + d * Vector3(l[3], l[3] * 0.82, l[3]) * 0.86, Vector3(r, r * 0.8, r), leaf.lerp(P.GOLD.lerp(leaf, 0.4), clampf(d.y, 0, 1) * 0.4), 0, 0.16)


static func _pine(s: Sculpt, rng: RandomNumberGenerator) -> void:
	var leaf := P.MOSS.darkened(0.3).lerp(P.STEEL, 0.15)
	s.part(0.24, 700)
	s.cone(Vector3(0, -0.6, 0), Vector3(0, 2.2, 0), 0.42, 0.32, P.WOOD.darkened(0.2))
	for i in 4:
		var y := 1.7 + i * 1.9
		var r := 2.3 - i * 0.48
		s.cone(Vector3(0, y + 0.3, 0), Vector3(0, y + 3.0, 0), r * 0.62, 0.05, leaf.lightened(i * 0.05), 0, 0.2)
		var n := 8 - i
		for j in n: # drooping boughs
			var a := TAU * (j + 0.5 * (i % 2)) / n + rng.randf() * 0.2
			var d := Vector3(cos(a), 0, sin(a))
			s.cone(Vector3(0, y + 1.1, 0) + d * r * 0.3, Vector3(0, y, 0) + d * r, 0.5 - i * 0.07, 0.14, leaf.lightened(i * 0.05), 0, 0.2)


static func _bush(s: Sculpt, rng: RandomNumberGenerator) -> void:
	var leaf := P.MOSS.lerp(P.GREEN, 0.25)
	s.part(0.07, 1100)
	for i in 18:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.75
		var h := 0.75 - r * 0.55
		var q := rng.randf_range(0.24, 0.38)
		s.ball(Vector3(cos(a) * r, h * 0.75, sin(a) * r), Vector3(q, q * 0.85, q), leaf.lightened(h * 0.12), 0, 0.12)


static func _rock(s: Sculpt, rng: RandomNumberGenerator, tall: float) -> void:
	s.part(0.075, 1000)
	for i in 5: # faceted lumps leaning on each other
		var a := TAU * i / 5.0 + rng.randf()
		var r := 0.0 if i == 0 else rng.randf_range(0.45, 0.75)
		var h := Vector3(0.62, 0.6 * tall, 0.55) if i == 0 else Vector3(0.3, 0.28, 0.32) * rng.randf_range(0.7, 1.2)
		s.xf = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), a, rng.randf_range(-0.35, 0.35))), Vector3(cos(a) * r, h.y * 0.62, sin(a) * r))
		s.box(Vector3.ZERO, h, 0.13, P.STONE.lerp(P.WOOD, rng.randf() * 0.2), 0, 0.1)
	s.xf = Transform3D.IDENTITY
	Sculpt.paint(s.ball(Vector3(-0.1, 1.25 * tall, 0), Vector3(0.75, 0.42, 0.7), P.MOSS, 0, 0.12)) # moss on top


## Bare, twisted, with a hollow in the trunk.
static func _dead_tree(s: Sculpt, rng: RandomNumberGenerator) -> void:
	var bark := P.WOOD.lerp(P.INK, 0.35).lerp(P.STONE, 0.25)
	s.part(0.065, 2800)
	var top := Vector3(0.5, 3.4, 0.1)
	s.limb([Vector3(0, -0.4, 0), Vector3(-0.12, 0.9, 0.05), Vector3(0.1, 2.1, -0.05), top], [0.52, 0.34, 0.27, 0.19], bark, 0, 0.2)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf() * 0.6
		s.cone(Vector3(cos(a) * 0.2, 0.4, sin(a) * 0.2), Vector3(cos(a) * 1.05, -0.18, sin(a) * 1.05), 0.2, 0.08, bark, 0, 0.2)
	for i in 6: # boughs that fork and claw at the sky
		var a := TAU * i / 6.0 + rng.randf_range(-0.4, 0.4)
		var from := Vector3(0.1, 1.9, 0).lerp(top, rng.randf_range(0.1, 1.0))
		var d := Vector3(cos(a), 0, sin(a))
		var mid := from + d * rng.randf_range(0.7, 1.1) + Vector3(0, rng.randf_range(0.2, 0.7), 0)
		var tip := mid + d.rotated(Vector3.UP, rng.randf_range(-0.7, 0.7)) * rng.randf_range(0.6, 1.0) + Vector3(0, rng.randf_range(0.6, 1.3), 0)
		s.limb([from, mid, tip], [0.15, 0.1, 0.062], bark, 0, 0.1)
		s.cone(mid, mid + d.rotated(Vector3.UP, 0.9) * 0.8 + Vector3(0, 0.35, 0), 0.085, 0.06, bark, 0, 0.08)
	Sculpt.carve(s.ball(Vector3(0.02, 1.35, 0.34), Vector3(0.13, 0.24, 0.16), P.INK, 0, 0.08))


## 0 round, 1 cross, 2 broken. Seen from the front along +Z.
static func _headstone(s: Sculpt, kind: int) -> void:
	var stone := P.STONE.lerp(P.BONE, 0.12 * kind)
	s.part(0.035, 1100)
	s.box(Vector3(0, 0.06, 0), Vector3(0.48, 0.14, 0.24), 0.05, stone.darkened(0.15), 0, 0.03)
	match kind:
		0:
			s.box(Vector3(0, 0.5, 0), Vector3(0.36, 0.42, 0.1), 0.04, stone, 0, 0.04)
			s.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.9, 0))
			s.cyl(Vector3.ZERO, 0.36, 0.1, 0.04, stone, 0, 0.04)
			s.xf = Transform3D.IDENTITY
			for i in 3: # worn lines of text
				Sculpt.carve(s.box(Vector3(0, 0.78 - i * 0.14, 0.12), Vector3(0.2 - 0.04 * i, 0.018, 0.035), 0.01, stone.darkened(0.45), 0, 0.01))
		1:
			s.box(Vector3(0, 0.72, 0), Vector3(0.1, 0.68, 0.09), 0.035, stone, 0, 0.04)
			s.box(Vector3(0, 0.98, 0), Vector3(0.36, 0.1, 0.09), 0.035, stone, 0, 0.04)
			s.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.98, 0))
			s.ring(Vector3.ZERO, 0.24, 0.045, stone, 0, 0.03)
			s.xf = Transform3D.IDENTITY
		2:
			s.xf = Transform3D(Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, -0.1), Vector3.ZERO)
			s.box(Vector3(0, 0.42, 0), Vector3(0.36, 0.36, 0.1), 0.04, stone, 0, 0.04)
			Sculpt.carve(s.box(Vector3(0.3, 0.86, 0), Vector3(0.42, 0.2, 0.3), 0.02, stone.darkened(0.2), 0, 0.03))
			s.xf = Transform3D(Basis(Vector3.BACK, 1.35) * Basis(Vector3.RIGHT, 0.5), Vector3(0.55, 0.1, 0.35))
			s.box(Vector3.ZERO, Vector3(0.13, 0.26, 0.09), 0.04, stone, 0, 0.03)
			s.xf = Transform3D.IDENTITY
	Sculpt.paint(s.ball(Vector3(-0.32, 0.2, 0.12), Vector3(0.24, 0.3, 0.3), P.MOSS, 0, 0.1))


## A weeping angel on its pedestal, 4 m tall.
static func _angel(s: Sculpt) -> void:
	var stone := P.STONE.lerp(P.BONE, 0.3)
	s.part(0.075, 1500)
	s.box(Vector3(0, 0.25, 0), Vector3(1.0, 0.3, 1.0), 0.06, stone.darkened(0.2))
	s.box(Vector3(0, 0.95, 0), Vector3(0.72, 0.5, 0.72), 0.06, stone.darkened(0.1))
	s.box(Vector3(0, 1.5, 0), Vector3(0.85, 0.1, 0.85), 0.05, stone.darkened(0.15))
	s.part(0.05, 4200)
	s.limb([Vector3(0, 1.6, 0), Vector3(0, 2.3, 0), Vector3(0, 2.95, 0.03)], [0.5, 0.33, 0.25], stone, 0, 0.12)
	for i in 9: # folds of the robe
		var a := TAU * i / 9.0
		s.cone(Vector3(cos(a) * 0.46, 1.6, sin(a) * 0.46), Vector3(cos(a) * 0.24, 2.6, sin(a) * 0.24), 0.1, 0.05, stone, 0, 0.07)
	s.ball(Vector3(0, 3.42, 0.12), Vector3(0.19, 0.23, 0.2), stone, 0, 0.05)
	s.ball(Vector3(0, 3.47, 0.02), Vector3(0.24, 0.26, 0.22), stone.darkened(0.08), 0, 0.05)
	for x in [-1.0, 1.0]: # hands over the face, wings half open
		s.limb([Vector3(0.28 * x, 3.02, 0.03), Vector3(0.36 * x, 2.72, 0.3), Vector3(0.09 * x, 3.28, 0.36)], [0.13, 0.1, 0.075], stone, 0, 0.06)
		s.limb([Vector3(0.12 * x, 2.95, -0.2), Vector3(0.6 * x, 3.55, -0.42), Vector3(1.0 * x, 3.75, -0.5)], [0.12, 0.13, 0.07], stone, 0, 0.08)
		for i in 7:
			var from := Vector3(0.12 * x, 2.95, -0.2).lerp(Vector3(1.0 * x, 3.75, -0.5), (i + 1) / 7.0)
			s.cone(from, from + Vector3(0.12 * x + 0.03 * i * x, -1.25 - 0.1 * (3 - absi(i - 3)), -0.05), 0.11, 0.05, stone.lerp(P.STONE, 0.08 * (i % 2)), 0, 0.05)
	Sculpt.paint(s.ball(Vector3(0.3, 1.75, 0.35), Vector3(0.4, 0.3, 0.4), P.MOSS, 0, 0.15))
