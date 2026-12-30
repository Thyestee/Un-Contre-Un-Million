extends RefCounted
## Trees, bushes and rocks. Lengths in metres, foot at the origin.

const Sculpt := preload("sculpt.gd")
const P := preload("res://scripts/world/palette.gd")
const NAMES := ["tree_0", "tree_1", "tree_2", "pine", "bush", "rock_0", "rock_1"]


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
