class_name Props
## Small things that furnish the places. Each is built twice with other proportions, then stamped.

# name: [radius (0 = walked through), height]
const LIST := {
	crate = [0.5, 0.9], crates = [0.85, 1.7], barrel = [0.46, 1.0], barrels = [0.85, 1.0], sacks = [0.65, 0.8],
	woodpile = [0.8, 1.1], haystack = [1.15, 1.9], bale = [0.6, 1.0], cart = [1.15, 1.4], trough = [0.7, 0.7], bench = [0.65, 0.6],
	signpost = [0.15, 2.2], scarecrow = [0.2, 2.2], beehive = [0.4, 1.3], stump = [0.42, 0.6], log = [0.7, 0.7], grindstone = [0.5, 1.0],
	dummy = [0.3, 1.9], campfire = [0.7, 0.4], tent = [1.4, 2.0], statue = [0.7, 3.2], column = [0.6, 3.0], stub = [0.6, 1.2], rubble = [0.7, 0.7],
	urn = [0.36, 1.0], coffin = [0.7, 0.7], cross = [0.2, 1.6], brazier = [0.42, 1.2], planter = [0.55, 0.9], hydrant = [0.35, 0.9],
	mushrooms = [0, 0], glowcaps = [0, 0], pebbles = [0, 0], bones = [0, 0], skulls = [0, 0], candles = [0, 0], pumpkins = [0, 0], cabbages = [0, 0],
	wheat = [0, 0], leaves = [0, 0], fern = [0, 0], reeds = [0, 0], puddle = [0, 0], planks = [0, 0], bucket = [0, 0], pots = [0, 0], chains = [0, 0],
	rail = [0, 0], shovel = [0, 0], cobweb = [0, 0], laundry = [0, 0], bunting = [0, 0], ivy = [0, 0], ladder = [0, 0], poster = [0, 0], moss = [0, 0],
}
const STRAW := Color("d8b45a")
const IRON := Color("35333f")


static func build(id: String, k: MeshKit, rng: RandomNumberGenerator) -> void:
	var f := func(a: float, b: float) -> float: return rng.randf_range(a, b)
	var wood := Palette.WOOD.darkened(rng.randf() * 0.25)
	var dark := Color("4d3429")
	var stone := Palette.STONE.darkened(rng.randf() * 0.15)
	match id:
		"crate": _crate(k, Vector3(0, 0.42, 0), 0.84, wood, f.call(-0.1, 0.1))
		"crates":
			_crate(k, Vector3(-0.42, 0.4, 0.05), 0.8, wood, 0.1)
			_crate(k, Vector3(0.45, 0.36, -0.1), 0.72, wood.lightened(0.08), -0.15)
			_crate(k, Vector3(-0.1, 1.12, 0), 0.66, wood.darkened(0.1), f.call(-0.5, 0.5))
		"barrel": _barrel(k, Vector3.ZERO, 1.0, wood)
		"barrels":
			_barrel(k, Vector3(-0.45, 0, 0.15), 1.0, wood)
			_barrel(k, Vector3(0.42, 0, 0.2), 0.85, wood.darkened(0.12))
			_barrel(k, Vector3(0.0, 0, -0.45), 0.92, wood.lightened(0.06))
		"sacks":
			for i in 4:
				var p := Vector3([-0.32, 0.32, 0.0, 0.02][i], [0.28, 0.27, 0.27, 0.72][i], [0.1, 0.12, -0.38, -0.05][i])
				k.ball(p, Vector3(0.36, 0.32, 0.3), Color("b99b6b").darkened(0.06 * i), 12, 8)
				k.tube(p + Vector3(0, 0.26, 0), p + Vector3(0.03, 0.42, 0), 0.07, 0.12, Color("a5875a"), 8)
		"woodpile":
			for row in 4:
				for i in 5 - row:
					var x := (i - (4 - row) / 2.0) * 0.29
					k.tube(Vector3(x, 0.15 + row * 0.25, -0.55 + f.call(-0.05, 0.05)), Vector3(x, 0.15 + row * 0.25, 0.55 + f.call(-0.05, 0.05)), 0.145, 0.14, wood.lightened(f.call(0.0, 0.15)), 9)
					k.tube(Vector3(x, 0.15 + row * 0.25, 0.6), Vector3(x, 0.15 + row * 0.25, 0.615), 0.11, 0.11, Color("c49a68"), 9)
		"haystack":
			k.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(1.1, 0), Vector2(1.2, 0.35), Vector2(1.05, 0.9), Vector2(0.65, 1.5), Vector2(0.2, 1.95), Vector2(0, 2.0)]), STRAW, 18)
			for i in 26:
				var a: float = rng.randf() * TAU
				var y: float = f.call(0.1, 1.4)
				var r := 1.15 - y * 0.42
				k.tube(Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(a) * (r + 0.2), y - 0.28, sin(a) * (r + 0.2)), 0.03, 0.0, STRAW.lightened(f.call(-0.1, 0.2)), 4)
		"bale":
			k.tube(Vector3(-0.45, 0.5, 0), Vector3(0.45, 0.5, 0), 0.5, 0.5, STRAW, 18)
			for x in [-0.25, 0.25]:
				k.tube(Vector3(x - 0.03, 0.5, 0), Vector3(x + 0.03, 0.5, 0), 0.52, 0.52, dark, 18)
			for s in [-1.0, 1.0]:
				k.tube(Vector3(0.45 * s, 0.5, 0), Vector3(0.47 * s, 0.5, 0), 0.3, 0.28, STRAW.darkened(0.2), 14)
		"cart":
			k.box(Vector3(0, 0.85, 0), Vector3(1.3, 0.14, 2.1), wood)
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.62 * s, 1.15, 0), Vector3(0.09, 0.5, 2.1), dark)
				k.tube(Vector3(0.7 * s, 0.6, 0.1), Vector3(0.82 * s, 0.6, 0.1), 0.6, 0.6, dark, 18)
				k.tube(Vector3(0.82 * s, 0.6, 0.1), Vector3(0.84 * s, 0.6, 0.1), 0.45, 0.45, wood.lightened(0.1), 18)
				k.tube(Vector3(0.84 * s, 0.6, 0.1), Vector3(0.94 * s, 0.6, 0.1), 0.14, 0.1, Palette.STEEL, 10)
				k.tube(Vector3(0.45 * s, 0.85, 1.0), Vector3(0.45 * s, 0.5, 2.2), 0.05, 0.045, wood, 8)
			for i in 6:
				k.ball(Vector3(-0.35 + 0.35 * (i % 3), 1.1, -0.7 + 0.28 * i), Vector3(0.3, 0.26, 0.34), [STRAW, Color("b99b6b"), Palette.RED.darkened(0.15)][(i + rng.randi()) % 3], 10, 7)
		"trough":
			k.box(Vector3(0, 0.42, 0), Vector3(1.6, 0.5, 0.65), wood)
			k.box(Vector3(0, 0.62, 0), Vector3(1.4, 0.12, 0.46), Color("4f8ca6"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.62 * s, 0.12, 0), Vector3(0.16, 0.26, 0.7), dark)
		"bench":
			k.box(Vector3(0, 0.5, 0), Vector3(1.6, 0.1, 0.42), wood)
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.6 * s, 0.24, 0), Vector3(0.12, 0.48, 0.36), dark)
		"signpost":
			k.tube(Vector3.ZERO, Vector3(0.04, 2.3, 0), 0.08, 0.065, dark, 9)
			for i in 3:
				var b := Basis(Vector3.UP, f.call(0.0, TAU))
				k.plate(PackedVector2Array([Vector2(0, -0.12), Vector2(0.75, -0.12), Vector2(0.95, 0), Vector2(0.75, 0.12), Vector2(0, 0.12)]), 0.06, wood.lightened(0.05 * i), Transform3D(b, Vector3(0, 2.1 - i * 0.32, 0)))
		"scarecrow":
			k.tube(Vector3.ZERO, Vector3(0, 2.0, 0), 0.06, 0.05, dark, 8)
			k.tube(Vector3(-0.85, 1.45, 0), Vector3(0.85, 1.5, 0), 0.05, 0.05, dark, 8)
			k.box(Vector3(0, 1.2, 0), Vector3(0.6, 0.8, 0.28), Palette.RED.lerp(Palette.WOOD, 0.4))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.52 * s, 1.47, 0), Vector3(0.55, 0.22, 0.2), Palette.RED.lerp(Palette.WOOD, 0.5))
				for i in 4:
					k.tube(Vector3(0.8 * s, 1.47, 0), Vector3(1.0 * s, 1.35 + 0.08 * i, 0.05 * (i - 1.5)), 0.02, 0.0, STRAW, 4)
			k.ball(Vector3(0, 1.88, 0), Vector3(0.24, 0.26, 0.23), Color("c9a46a"), 14, 9)
			k.lathe(Vector3(0, 2.0, 0), Vector3.UP, PackedVector2Array([Vector2(0.45, 0), Vector2(0.24, 0.06), Vector2(0.18, 0.26), Vector2(0, 0.36)]), dark, 14)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.09 * s, 1.92, 0.21), Vector3(0.035, 0.045, 0.02), Palette.INK, 7, 5)
		"beehive":
			k.box(Vector3(0, 0.35, 0), Vector3(0.75, 0.08, 0.6), wood)
			for x in [-0.28, 0.28]:
				k.box(Vector3(x, 0.17, 0), Vector3(0.08, 0.34, 0.5), dark)
			for i in 5:
				k.lathe(Vector3(0, 0.39 + i * 0.15, 0), Vector3.UP, PackedVector2Array([Vector2([0.3, 0.33, 0.3, 0.23, 0.13][i], 0), Vector2([0.34, 0.35, 0.31, 0.23, 0.12][i], 0.08), Vector2([0.31, 0.31, 0.25, 0.15, 0.0][i], 0.16)]), STRAW.darkened(0.08 * (i % 2)), 14)
			k.ball(Vector3(0, 0.55, 0.32), Vector3(0.07, 0.06, 0.04), Palette.INK, 8, 6)
		"stump":
			k.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.6, 0), Vector2(0.44, 0.14), Vector2(0.38, 0.5), Vector2(0.4, 0.56), Vector2(0.33, 0.58)]), wood, 14)
			k.tube(Vector3(0, 0.5, 0), Vector3(0, 0.585, 0), 0.34, 0.33, Color("c49a68"), 14)
			k.tube(Vector3(0, 0.585, 0), Vector3(0, 0.592, 0), 0.18, 0.17, Color("a87f55"), 12)
		"log":
			k.tube(Vector3(-1.0, 0.3, 0), Vector3(1.0, 0.34, 0), 0.32, 0.27, wood, 12)
			k.tube(Vector3(1.0, 0.34, 0), Vector3(1.02, 0.34, 0), 0.22, 0.2, Color("c49a68"), 12)
			k.tube(Vector3(-1.02, 0.3, 0), Vector3(-1.0, 0.3, 0), 0.24, 0.25, Color("c49a68"), 12)
			k.tube(Vector3(0.2, 0.5, 0), Vector3(0.35, 0.95, 0.12), 0.08, 0.04, wood, 7)
			k.ball(Vector3(-0.3, 0.55, 0), Vector3(0.4, 0.1, 0.24), Palette.MOSS, 10, 6)
		"grindstone":
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.25 * s, 0.35, 0), Vector3(0.08, 0.7, 0.6), dark)
			k.tube(Vector3(-0.11, 0.75, 0), Vector3(0.11, 0.75, 0), 0.45, 0.45, stone.lightened(0.1), 20)
			k.tube(Vector3(-0.4, 0.75, 0), Vector3(0.45, 0.75, 0), 0.04, 0.04, IRON, 8)
		"dummy":
			k.tube(Vector3.ZERO, Vector3(0, 1.0, 0), 0.07, 0.07, dark, 8)
			k.ball(Vector3(0, 1.2, 0), Vector3(0.3, 0.45, 0.25), STRAW, 12, 9)
			k.tube(Vector3(-0.65, 1.4, 0), Vector3(0.65, 1.4, 0), 0.08, 0.08, STRAW.darkened(0.1), 8)
			k.ball(Vector3(0, 1.8, 0), Vector3(0.2, 0.22, 0.2), Color("c9a46a"), 12, 8)
			k.tube(Vector3(0, 1.2, 0.24), Vector3(0, 1.2, 0.27), 0.17, 0.17, Palette.RED, 14)
			k.tube(Vector3(0, 1.2, 0.27), Vector3(0, 1.2, 0.28), 0.09, 0.09, Palette.BONE, 14)
		"campfire":
			for i in 9:
				var a := TAU * i / 9.0
				k.ball(Vector3(cos(a) * 0.62, 0.08, sin(a) * 0.62), Vector3(0.17, 0.13, 0.15), stone.darkened(0.1 * (i % 3)), 8, 6)
			for i in 5:
				var a := TAU * i / 5.0
				k.tube(Vector3(cos(a) * 0.45, 0.05, sin(a) * 0.45), Vector3(0, 0.45, 0), 0.07, 0.05, dark, 7)
			k.glow = true
			k.lathe(Vector3(0, 0.12, 0), Vector3.UP, PackedVector2Array([Vector2(0.12, 0), Vector2(0.26, 0.2), Vector2(0.15, 0.55), Vector2(0, 0.95)]), Color("ffb347"), 9)
			k.glow = false
		"tent":
			var cloth := [Palette.BONE.darkened(0.12), Color("a84a38"), Color("4c6b80")][rng.randi() % 3] as Color
			k.plate(PackedVector2Array([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(0, 2.1)]), 2.4, cloth, Transform3D.IDENTITY, cloth.darkened(0.15), 0.04)
			k.plate(PackedVector2Array([Vector2(-0.45, 0), Vector2(0.45, 0), Vector2(0, 1.4)]), 0.06, Palette.INK, Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.2)))
			for z in [-1.2, 1.2]:
				k.tube(Vector3(0, 0, z), Vector3(0, 2.3, z), 0.05, 0.04, dark, 7)
		"statue":
			var pale := stone.lerp(Palette.BONE, 0.35)
			k.box(Vector3(0, 0.45, 0), Vector3(1.25, 0.9, 1.25), stone)
			k.box(Vector3(0, 0.95, 0), Vector3(1.4, 0.14, 1.4), stone.lightened(0.08))
			k.lathe(Vector3(0, 1.0, 0), Vector3.UP, PackedVector2Array([Vector2(0.42, 0), Vector2(0.36, 0.5), Vector2(0.25, 1.0), Vector2(0.34, 1.35), Vector2(0.3, 1.6), Vector2(0.1, 1.72)]), pale, 14)
			k.ball(Vector3(0, 2.9, 0), Vector3(0.2, 0.24, 0.21), pale, 14, 9)
			for s in [-1.0, 1.0]:
				k.pipe([Vector3(0.33 * s, 2.5, 0), Vector3(0.42 * s, 2.1, 0.12), Vector3(0.06 * s, 2.0, 0.36)], [0.1, 0.085, 0.07], pale, 8)
			k.box(Vector3(0, 1.75, 0.38), Vector3(0.09, 1.4, 0.05), pale.darkened(0.12))
			k.box(Vector3(0, 2.2, 0.38), Vector3(0.42, 0.08, 0.07), pale.darkened(0.12))
		"column", "stub":
			var h: float = f.call(2.4, 3.4) if id == "column" else f.call(0.6, 1.2)
			k.box(Vector3(0, 0.15, 0), Vector3(1.15, 0.3, 1.15), stone)
			k.lathe(Vector3(0, 0.3, 0), Vector3.UP, PackedVector2Array([Vector2(0.5, 0), Vector2(0.42, 0.16), Vector2(0.38, h * 0.5), Vector2(0.36, h)]), stone.lightened(0.1), 14)
			for i in 5:
				var a: float = rng.randf() * TAU
				k.box(Vector3(cos(a) * 0.18, h + 0.28, sin(a) * 0.18), Vector3.ONE * f.call(0.2, 0.36), stone.lightened(0.05), Basis(Vector3(1, 2, 0.5).normalized(), a))
			k.box(Vector3(0.75, 0.16, 0.35), Vector3(0.45, 0.3, 0.38), stone.lightened(0.08), Basis(Vector3.UP, 0.6))
		"rubble":
			for i in 9:
				var a: float = rng.randf() * TAU
				var r: float = f.call(0.0, 0.6)
				var s: float = f.call(0.2, 0.5) * (1.2 - r)
				k.box(Vector3(cos(a) * r, s * 0.4, sin(a) * r), Vector3(s * 1.3, s, s), stone.darkened(f.call(0.0, 0.2)), Basis(Vector3(f.call(-1, 1), 2, f.call(-1, 1)).normalized(), a))
		"urn":
			k.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.22, 0), Vector2(0.24, 0.1), Vector2(0.14, 0.2), Vector2(0.34, 0.5), Vector2(0.32, 0.75), Vector2(0.18, 0.86), Vector2(0.26, 0.95), Vector2(0.0, 1.08)]), stone.lightened(0.1), 14)
		"coffin":
			var t := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.25, 0))
			var shape := PackedVector2Array([Vector2(-0.26, -0.95), Vector2(0.26, -0.95), Vector2(0.4, 0.45), Vector2(0.24, 0.95), Vector2(-0.24, 0.95), Vector2(-0.4, 0.45)])
			k.plate(shape, 0.48, wood.darkened(0.25), t, wood.darkened(0.35), 0.03)
			k.plate(shape, 0.09, wood.darkened(0.1), Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.2, 0.54, 0)), wood, 0.02)
			k.box(Vector3(0.25, 0.6, -0.3), Vector3(0.08, 0.03, 0.7), Palette.GOLD.darkened(0.2), Basis(Vector3.UP, 0.25))
			k.box(Vector3(0.25, 0.6, -0.42), Vector3(0.36, 0.03, 0.08), Palette.GOLD.darkened(0.2), Basis(Vector3.UP, 0.25))
		"cross":
			var tilt := Basis(Vector3.BACK, f.call(-0.18, 0.18))
			k.box(tilt * Vector3(0, 0.75, 0), Vector3(0.16, 1.5, 0.12), wood, tilt)
			k.box(tilt * Vector3(0, 1.05, 0.02), Vector3(0.85, 0.15, 0.12), wood.darkened(0.12), tilt)
		"brazier":
			for i in 3:
				var a := TAU * i / 3.0
				k.tube(Vector3(cos(a) * 0.4, 0, sin(a) * 0.4), Vector3(cos(a) * 0.16, 0.85, sin(a) * 0.16), 0.035, 0.035, IRON, 7)
			k.metal = true
			k.lathe(Vector3(0, 0.75, 0), Vector3.UP, PackedVector2Array([Vector2(0.12, 0), Vector2(0.34, 0.12), Vector2(0.42, 0.34), Vector2(0.36, 0.34), Vector2(0.0, 0.2)]), IRON, 14)
			k.metal = false
			k.glow = true
			k.lathe(Vector3(0, 0.98, 0), Vector3.UP, PackedVector2Array([Vector2(0.14, 0), Vector2(0.28, 0.14), Vector2(0.15, 0.42), Vector2(0, 0.75)]), Color("ffa640"), 9)
			k.glow = false
		"planter":
			k.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.42, 0), Vector2(0.52, 0.5), Vector2(0.56, 0.52), Vector2(0.56, 0.62), Vector2(0.46, 0.62), Vector2(0, 0.55)]), stone.lerp(Palette.BONE, 0.2), 16)
			for i in 12:
				var a: float = rng.randf() * TAU
				k.ball(Vector3(cos(a) * 0.32, f.call(0.65, 0.95), sin(a) * 0.32), Vector3.ONE * f.call(0.12, 0.22), [Palette.MOSS, Palette.GREEN.darkened(0.25), Palette.RED.lerp(Palette.BONE, 0.35), Palette.GOLD][i % 4], 8, 6)
		"hydrant": # a public tap
			k.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.3, 0), Vector2(0.24, 0.14), Vector2(0.2, 0.8), Vector2(0.28, 0.88), Vector2(0, 1.05)]), stone, 12)
			k.tube(Vector3(0, 0.65, 0.18), Vector3(0, 0.6, 0.42), 0.05, 0.05, Palette.GOLD.darkened(0.3), 8)
		"mushrooms", "glowcaps":
			for i in 5:
				var a: float = rng.randf() * TAU
				var r: float = f.call(0.05, 0.35)
				var s: float = f.call(0.5, 1.2)
				var p := Vector3(cos(a) * r, 0, sin(a) * r)
				k.tube(p, p + Vector3(0, 0.18 * s, 0), 0.04 * s, 0.03 * s, Palette.BONE, 7)
				k.glow = id == "glowcaps"
				k.cap(p + Vector3(0, 0.15 * s, 0), 0.13 * s, Vector3.UP, 1.45, Color("7de0c0") if k.glow else Palette.RED.lerp(Palette.WOOD, 0.3 * (i % 2)), 10, 4)
				k.glow = false
		"pebbles":
			for i in 8:
				k.ball(Vector3(f.call(-0.6, 0.6), 0.02, f.call(-0.6, 0.6)), Vector3(f.call(0.05, 0.14), 0.06, f.call(0.05, 0.12)), stone.darkened(f.call(0.0, 0.25)), 7, 5)
		"bones":
			for i in 5:
				var a: float = rng.randf() * TAU
				var p := Vector3(f.call(-0.45, 0.45), 0.05, f.call(-0.45, 0.45))
				var d := Vector3(cos(a), 0.05, sin(a)) * 0.2
				k.tube(p - d, p + d, 0.028, 0.028, Palette.BONE.darkened(0.1), 6)
				for e in [-1.0, 1.0]:
					k.ball(p + d * e, Vector3.ONE * 0.05, Palette.BONE.darkened(0.05), 7, 5)
			_skull(k, Vector3(0.1, 0.13, 0.1), 0.16, rng.randf() * TAU)
		"skulls":
			for i in 5:
				_skull(k, Vector3([-0.18, 0.18, 0.0, 0.0, 0.33][i], [0.14, 0.14, 0.14, 0.38, 0.13][i], [0.1, 0.1, -0.2, 0.0, -0.22][i]), 0.17, f.call(-0.6, 0.6))
		"candles":
			for i in 5:
				var p := Vector3(f.call(-0.28, 0.28), 0, f.call(-0.28, 0.28))
				var h: float = f.call(0.1, 0.36)
				k.tube(p, p + Vector3(0, h, 0), 0.055, 0.045, Palette.BONE, 8)
				k.tube(p, p + Vector3(0, 0.02, 0), 0.1, 0.08, Palette.BONE.darkened(0.08), 8)
				k.glow = true
				k.ball(p + Vector3(0, h + 0.07, 0), Vector3(0.028, 0.07, 0.028), Color("ffc05a"), 7, 5)
				k.glow = false
		"pumpkins":
			for i in 3:
				var p := Vector3([-0.4, 0.35, 0.05][i], 0, [0.1, 0.25, -0.4][i])
				var r: float = f.call(0.2, 0.36)
				for j in 7:
					var a := TAU * j / 7.0
					k.ball(p + Vector3(cos(a) * r * 0.45, r * 0.75, sin(a) * r * 0.45), Vector3(r * 0.55, r * 0.75, r * 0.55), Color("d8792c").darkened(0.05 * (j % 2)), 8, 6)
				k.tube(p + Vector3(0, r * 1.3, 0), p + Vector3(0.05, r * 1.85, 0), 0.05, 0.03, Palette.MOSS.darkened(0.2), 6)
		"cabbages":
			for i in 3:
				var p := Vector3((i - 1) * 0.75, 0.12, 0)
				k.ball(p, Vector3(0.17, 0.16, 0.17), Color("9dbb5f"), 9, 6)
				for j in 6:
					var a := TAU * j / 6.0 + i
					k.ball(p + Vector3(cos(a) * 0.17, -0.02, sin(a) * 0.17), Vector3(0.14, 0.09, 0.14), Color("7a9c4a").darkened(0.08 * (j % 2)), 7, 5)
		"wheat":
			for i in 9:
				var p := Vector3(f.call(-0.45, 0.45), 0, f.call(-0.3, 0.3))
				var q := p + Vector3(f.call(-0.12, 0.12), f.call(0.75, 1.0), f.call(-0.12, 0.12))
				k.tube(p, q, 0.014, 0.01, STRAW.darkened(0.12), 4, false)
				k.ball(q, Vector3(0.04, 0.13, 0.04), STRAW.lightened(0.08), 6, 5)
		"leaves":
			for i in 14:
				k.plate(PackedVector2Array([Vector2(-0.07, 0), Vector2(0, -0.1), Vector2(0.07, 0), Vector2(0, 0.12)]), 0.01, [Color("b5702f"), Color("9a4b2c"), Color("c79a3c")][i % 3], Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2 + f.call(-0.3, 0.3)), Vector3(f.call(-0.7, 0.7), 0.03, f.call(-0.7, 0.7))))
		"fern", "reeds":
			for i in 8:
				var a: float = TAU * i / 8.0 + f.call(-0.2, 0.2)
				var tall: float = f.call(0.5, 0.75) if id == "fern" else f.call(0.9, 1.5)
				var lean := 0.5 if id == "fern" else 0.12
				k.pipe([Vector3.ZERO, Vector3(cos(a) * lean * 0.4, tall * 0.8, sin(a) * lean * 0.4), Vector3(cos(a) * lean, tall * (0.75 if id == "fern" else 1.0), sin(a) * lean)], [0.03, 0.055 if id == "fern" else 0.02, 0.005], Palette.MOSS.darkened(0.12 * (i % 2)), 5)
				if id == "reeds" and i % 2:
					k.ball(Vector3(cos(a) * lean, tall, sin(a) * lean), Vector3(0.045, 0.15, 0.045), Color("6b4630"), 7, 5)
		"puddle":
			k.metal = true
			k.ball(Vector3.ZERO, Vector3(f.call(0.7, 1.2), 0.055, f.call(0.6, 1.0)), Color("3d4a52"), 18, 5)
			k.ball(Vector3(0.6, 0, 0.3), Vector3(0.5, 0.053, 0.4), Color("3d4a52"), 14, 5)
			k.metal = false
		"planks":
			for i in 5:
				k.box(Vector3((i - 2) * 0.4, 0.05 + 0.01 * (i % 2), f.call(-0.1, 0.1)), Vector3(0.36, 0.09, 4.1), wood.darkened(f.call(0.0, 0.2)), Basis(Vector3.UP, f.call(-0.04, 0.04)))
		"bucket":
			k.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.15, 0), Vector2(0.21, 0.32), Vector2(0.18, 0.32), Vector2(0.0, 0.24)]), wood, 12)
			k.pipe([Vector3(-0.2, 0.3, 0), Vector3(0, 0.5, 0), Vector3(0.2, 0.3, 0)], [0.015, 0.015, 0.015], IRON, 5)
		"pots":
			for i in 3:
				var p := Vector3([-0.3, 0.25, 0.05][i], 0, [0.05, 0.12, -0.28][i])
				k.lathe(p, Vector3.UP, PackedVector2Array([Vector2(0.12, 0), Vector2(0.18, 0.26), Vector2(0.2, 0.28), Vector2(0.14, 0.28), Vector2(0, 0.24)]), Color("b5653c"), 10)
				for j in 5:
					k.ball(p + Vector3(f.call(-0.13, 0.13), f.call(0.32, 0.5), f.call(-0.13, 0.13)), Vector3.ONE * f.call(0.06, 0.12), [Palette.MOSS, Palette.GOLD, Palette.VIOLET.lerp(Palette.BONE, 0.3)][(i + j) % 3], 7, 5)
		"chains":
			for j in 3:
				var x: float = f.call(-0.5, 0.5)
				var z: float = f.call(-0.3, 0.3)
				for i in 5 + rng.randi() % 9:
					var b := Basis(Vector3.UP, PI / 2.0 * (i % 2))
					k.pipe([Vector3(x, 8.0 - i * 0.24, z) + b * Vector3(-0.07, 0, 0), Vector3(x, 7.88 - i * 0.24, z), Vector3(x, 8.0 - i * 0.24, z) + b * Vector3(0.07, 0, 0)], [0.028, 0.028, 0.028], IRON, 5)
		"rail":
			for s in [-1.0, 1.0]:
				k.tube(Vector3(1.2 * s, -0.2, 0), Vector3(1.2 * s, 1.1, 0), 0.075, 0.065, dark, 8)
			for y in [0.45, 0.85]:
				k.tube(Vector3(-1.35, y + f.call(-0.05, 0.05), 0.05), Vector3(1.35, y + f.call(-0.05, 0.05), 0.05), 0.05, 0.045, wood, 7)
		"shovel":
			var b := Basis(Vector3.RIGHT, 0.25)
			k.tube(Vector3.ZERO, b * Vector3(0, 1.2, 0), 0.03, 0.03, wood, 7)
			k.box(b * Vector3(0, 1.22, 0), Vector3(0.24, 0.05, 0.05), dark, b)
			k.ball(Vector3(0, 0.05, 0.5), Vector3(0.7, 0.28, 0.5), Color("5b4a3a"), 12, 6)
		"cobweb":
			for i in 6:
				var a := PI / 2.0 * i / 5.0
				k.tube(Vector3(0, 6.4, 0), Vector3(cos(a) * 1.3, 6.4 - sin(a) * 1.3, 0.05), 0.008, 0.008, Palette.BONE, 4, false)
		"laundry": # from wall to wall, 7 m
			k.pipe([Vector3(-3.6, 6.2, 0), Vector3(0, 5.6, 0), Vector3(3.6, 6.2, 0)], [0.025, 0.025, 0.025], dark, 5)
			for i in 6:
				var x := -2.5 + i * 1.0
				k.box(Vector3(x, 5.25 + absf(x) * 0.12, 0), Vector3(0.7, f.call(0.7, 1.1), 0.04), [Palette.BONE, Color("a84a38"), Color("4c6b80"), Palette.BONE.darkened(0.15)][(i + rng.randi()) % 4])
		"bunting":
			k.pipe([Vector3(-3.6, 6.6, 0), Vector3(0, 5.9, 0), Vector3(3.6, 6.6, 0)], [0.02, 0.02, 0.02], dark, 5)
			for i in 11:
				var x := -3.2 + i * 0.64
				k.plate(PackedVector2Array([Vector2(-0.24, 0), Vector2(0.24, 0), Vector2(0, -0.5)]), 0.03, [Palette.RED, Palette.GOLD, Color("4c6b80")][i % 3], Transform3D(Basis.IDENTITY, Vector3(x, 5.9 + x * x * 0.055, 0)))
		"ivy":
			for i in 26:
				var x: float = f.call(-0.9, 0.9)
				k.ball(Vector3(x, f.call(0.2, 3.4 - absf(x) * 1.5), 0.02), Vector3(f.call(0.12, 0.26), f.call(0.12, 0.24), 0.09), Palette.MOSS.darkened(f.call(0.0, 0.3)), 7, 5)
		"ladder":
			var lean := Basis(Vector3.RIGHT, -0.16)
			for s in [-1.0, 1.0]:
				k.tube(lean * Vector3(0.24 * s, 0, 0.5), lean * Vector3(0.24 * s, 3.6, 0.5), 0.045, 0.04, wood, 7)
			for i in 9:
				k.tube(lean * Vector3(-0.24, 0.3 + i * 0.38, 0.5), lean * Vector3(0.24, 0.3 + i * 0.38, 0.5), 0.03, 0.03, wood.lightened(0.1), 6)
		"poster":
			k.box(Vector3(0, 1.75, 0.02), Vector3(0.62, 0.85, 0.03), Palette.BONE.darkened(0.08), Basis(Vector3.BACK, f.call(-0.08, 0.08)))
			k.ball(Vector3(0, 1.85, 0.045), Vector3(0.16, 0.18, 0.015), Palette.INK.lightened(0.15), 10, 6)
			k.box(Vector3(0, 1.48, 0.045), Vector3(0.42, 0.06, 0.02), Palette.RED.darkened(0.2))
		"moss":
			for i in 7:
				k.ball(Vector3(f.call(-0.7, 0.7), 0.0, f.call(-0.7, 0.7)), Vector3(f.call(0.2, 0.45), 0.07, f.call(0.2, 0.4)), Palette.MOSS.darkened(f.call(0.05, 0.3)), 9, 5)


static func _crate(k: MeshKit, c: Vector3, s: float, color: Color, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	k.box(c, Vector3.ONE * s * 0.92, color, b)
	for y in [-0.42, 0.42]:
		for a in 4:
			var r := b * Basis(Vector3.UP, PI / 2.0 * a)
			k.box(c + r * Vector3(0, y * s, 0.46 * s), Vector3(s, 0.13 * s, 0.09 * s), color.darkened(0.22), r)
	for a in 4:
		var r := b * Basis(Vector3.UP, PI / 2.0 * a)
		k.box(c + r * Vector3(0, 0, 0.46 * s), Vector3(0.11 * s, 0.95 * s, 0.06 * s), color.darkened(0.14), r * Basis(Vector3.BACK, 0.7))


static func _barrel(k: MeshKit, c: Vector3, s: float, color: Color) -> void:
	k.lathe(c, Vector3.UP, PackedVector2Array([Vector2(0.36 * s, 0), Vector2(0.45 * s, 0.35 * s), Vector2(0.46 * s, 0.6 * s), Vector2(0.37 * s, 1.0 * s), Vector2(0.32 * s, 1.0 * s), Vector2(0.32 * s, 0.94 * s), Vector2(0, 0.94 * s)]), color, 14)
	k.metal = true
	for y in [0.18, 0.78]:
		k.lathe(c + Vector3(0, y * s, 0), Vector3.UP, PackedVector2Array([Vector2(0.4 * s, 0), Vector2(0.455 * s, 0.0), Vector2(0.455 * s, 0.09 * s), Vector2(0.4 * s, 0.09 * s)]), Palette.STEEL.darkened(0.2), 14)
	k.metal = false


static func _skull(k: MeshKit, c: Vector3, r: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.ball(c, Vector3(r * 0.85, r * 0.85, r), Palette.BONE, 11, 8)
	k.box(c + b * Vector3(0, -r * 0.6, r * 0.55), Vector3(r * 0.9, r * 0.5, r * 0.6), Palette.BONE.darkened(0.06), b)
	for s in [-1.0, 1.0]:
		k.ball(c + b * Vector3(r * 0.36 * s, 0.02, r * 0.86), Vector3(r * 0.24, r * 0.26, r * 0.16), Palette.INK, 7, 5)
