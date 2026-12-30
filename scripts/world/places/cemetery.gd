extends Arena
## The cemetery by moonlight: rows of graves, family crypts, a chapel in ruins and dead trees.

const MOSSY := Color("77807a")
const IRON := Color("2b2a36")
const WITCH := Color("9dff7a") # what glows behind the doors


func _build() -> void:
	_copy("angel", 0, -7, 1.25)
	_block(0, -7, 1.3, 4.5)
	for c in [[36, 13, -1.57], [30, -34, 2.4], [-34, 30, 0.8], [-13, -52, 0.0], [62, -14, -1.2], [58, 38, -2.2], [12, 58, 3.1], [-66, -8, 1.57]]:
		_crypt(c[0], c[1], c[2])
	_chapel(-50, -46, 0.5)
	_graves()
	for i in 24:
		var p := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(20, 98)
		if minf(absf(p.x), absf(p.y)) > 6.0 and _free(p, 3.0):
			_copy("dead_%d" % (i % 2), p.x, p.y, _rng.randf_range(0.95, 1.5))
			_block(p.x, p.y, 0.5, 4.0)
	for i in 10:
		var p := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 98)
		if _free(p, 3.0):
			_rock(p.x, p.y, _rng.randf_range(0.8, 1.6))
	for i in 4: # lanterns along the paths, on alternate sides
		var d := Vector2.from_angle(PI / 2.0 * i)
		for k in 4:
			var p := d * (13.0 + k * 21.0) + d.orthogonal() * (5.2 if k % 2 else -5.2)
			if _free(p, 1.5):
				_lantern(p.x, p.y, atan2(d.x, d.y) + PI / 2.0 * (1 if k % 2 else -1), Color("ffa54e") if (i + k) % 3 else WITCH)
	var post := _model(_boundary)
	for i in 134:
		var a := TAU * i / 134.0
		_stamp(post, cos(a) * 107.0, sin(a) * 107.0, -a + PI / 2.0, 0.3)
	_pines()
	_grass(6500, 1.35, [Color("7f8a5e"), Color("666f52")])


## Nothing within `r` of this point yet.
func _free(p: Vector2, r: float) -> bool:
	for i in obstacles.size() / 2:
		if _distance(i, p.x, p.y).z < r:
			return false
	return true


func _graves() -> void:
	for plot in [[17, 12, 5, 4], [17, -44, 3, 6], [-46, 11, 7, 3], [-40, -34, 6, 4], [42, -40, 6, 4], [18, 74, 6, 3], [-38, 48, 6, 6], [40, 52, 3, 4], [72, 10, 3, 6], [-86, -34, 4, 6], [18, -84, 6, 4], [-92, 16, 4, 6]]:
		var fenced: bool = plot[2] * plot[3] >= 24
		for i in plot[2]:
			for j in plot[3]:
				var p := Vector2(plot[0] + i * 3.7 + _rng.randf_range(-0.25, 0.25), plot[1] + j * 4.7 + _rng.randf_range(-0.2, 0.2))
				if _rng.randf() < 0.2 or p.length() > 100.0 or not _free(p, 1.4):
					continue
				var yaw := _rng.randf_range(-0.12, 0.12)
				var s := _rng.randf_range(1.05, 1.4)
				_copies.get_or_add("grave_%d" % [0, 0, 1, 2][_rng.randi() % 4], [] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _rng.randf_range(-0.09, 0.05)) * Basis.from_scale(Vector3.ONE * s), Vector3(p.x, ground(p.x, p.y) - 0.05, p.y)))
				_wall(p.x, p.y, 0.5 * s, 0.26 * s, yaw, 1.1 * s, 0.1)
				_at(p.x, p.y + 1.35 * s, yaw) # the mound, or a candle
				_kit.ball(Vector3.ZERO, Vector3(0.48, 0.16, 0.95) * s, Color("5b4a3a").lerp(Palette.MOSS, _rng.randf() * 0.5), 12, 6)
				if _rng.randf() < 0.22:
					_kit.tube(Vector3(0.3, 0, -0.75), Vector3(0.3, 0.3, -0.75), 0.05, 0.045, Palette.BONE, 8)
					_kit.glow = true
					_kit.ball(Vector3(0.3, 0.37, -0.75), Vector3(0.03, 0.07, 0.03), Color("ffc05a"), 8, 6)
					_kit.glow = false
		if fenced: # two rails of iron, open at the ends
			var bars := _model(_fence)
			for i in range(0, plot[2] - 1):
				for j in [-2.4, plot[3] * 4.7 - 1.0]:
					var p := Vector2(plot[0] + i * 3.7 + 1.85, plot[1] + j)
					if p.length() < 98.0 and _free(p, 2.4) and i % 3 != 2:
						_stamp(bars, p.x, p.y)
						_wall(p.x, p.y, 1.85, 0.12, 0.0, 1.7, 0.05)


func _fence() -> void:
	for x in [-1.8, 1.8]:
		_kit.box(Vector3(x, 0.8, 0), Vector3(0.14, 1.7, 0.14), IRON)
		_kit.ball(Vector3(x, 1.72, 0), Vector3.ONE * 0.11, IRON, 10, 7)
	for y in [0.3, 1.25]:
		_kit.box(Vector3(0, y, 0), Vector3(3.6, 0.06, 0.05), IRON)
	for i in 11:
		var x := -1.5 + i * 0.3
		_kit.tube(Vector3(x, 0, 0), Vector3(x, 1.45, 0), 0.022, 0.022, IRON, 6)
		_kit.tube(Vector3(x, 1.42, 0), Vector3(x, 1.65, 0), 0.05, 0.0, IRON, 6)


func _boundary() -> void:
	_kit.matter = MeshKit.MASONRY
	_kit.box(Vector3(0, 1.0, 0), Vector3(5.1, 2.6, 0.7), MOSSY)
	_kit.box(Vector3(2.5, 1.4, 0), Vector3(0.95, 3.4, 1.0), MOSSY.darkened(0.1))
	_kit.matter = 1.0
	_kit.box(Vector3(0, 2.36, 0), Vector3(5.1, 0.18, 0.95), STONE_D)
	_kit.tube(Vector3(2.5, 3.1, 0), Vector3(2.5, 3.7, 0), 0.75, 0.0, STONE_D, 4)
	for i in 9:
		var x := -2.1 + i * 0.48
		_kit.tube(Vector3(x, 2.4, 0), Vector3(x, 3.4, 0), 0.03, 0.03, IRON, 6)
		_kit.tube(Vector3(x, 3.38, 0), Vector3(x, 3.68, 0), 0.07, 0.0, IRON, 6)


## A small temple with a barred door.
func _crypt(x: float, z: float, yaw: float) -> void:
	_at(x, z, yaw, 0.4)
	_kit.box(Vector3(0, 0.5, 0), Vector3(6.2, 1.0, 7.0), STONE_D)
	_kit.matter = MeshKit.MASONRY
	_kit.box(Vector3(0, 2.6, -0.3), Vector3(4.8, 4.0, 5.4), MOSSY.lightened(0.08))
	_kit.matter = 1.0
	_kit.box(Vector3(0, 4.65, 0), Vector3(5.9, 0.4, 6.7), STONE)
	_kit.plate(PackedVector2Array([Vector2(-3.0, 0), Vector2(3.0, 0), Vector2(0, 1.6)]), 6.6, STONE.lerp(Palette.BONE, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 4.85, 0)), STONE_D, 0.1)
	for s in [-1.0, 1.0]:
		_kit.lathe(Vector3(2.35 * s, 1.0, 2.75), Vector3.UP, PackedVector2Array([Vector2(0.42, 0), Vector2(0.42, 0.18), Vector2(0.29, 0.3), Vector2(0.25, 3.1), Vector2(0.4, 3.3), Vector2(0.4, 3.46)]), STONE.lerp(Palette.BONE, 0.25), 16)
		_kit.lathe(Vector3(2.35 * s, 5.0, 3.0), Vector3.UP, PackedVector2Array([Vector2(0.2, 0), Vector2(0.36, 0.3), Vector2(0.3, 0.6), Vector2(0.1, 0.8), Vector2(0, 0.95)]), STONE_D, 14) # urns
	_kit.box(Vector3(0, 2.2, 2.42), Vector3(1.9, 2.9, 0.14), Palette.INK)
	_kit.glow = true
	_kit.box(Vector3(0, 2.15, 2.47), Vector3(1.2, 2.3, 0.1), WITCH.darkened(0.55))
	_kit.glow = false
	for i in 6:
		_kit.tube(Vector3(-0.72 + i * 0.29, 0.95, 2.56), Vector3(-0.72 + i * 0.29, 3.55, 2.56), 0.035, 0.035, IRON, 6)
	_kit.ball(Vector3(0, 5.45, 3.3), Vector3(0.36, 0.4, 0.16), Palette.BONE.darkened(0.2), 14, 9) # a skull in the pediment
	for s in [-1.0, 1.0]:
		_kit.ball(Vector3(0.13 * s, 5.44, 3.44), Vector3(0.09, 0.1, 0.05), Palette.INK, 10, 7)
	_lamp(_kit.xf * Vector3(0, 2.4, 3.8), WITCH, 9.0, 1.3)
	_wall(x, z, 3.0, 3.4, yaw, 5.5)


## Four broken walls, open at both ends: the horde walks through it.
func _chapel(x: float, z: float, yaw: float) -> void:
	_at(x, z, yaw, 0.4)
	var here := _kit.xf
	for side in [-1.0, 1.0]:
		for i in 4:
			var h: float = [7.5, 5.0, 6.8, 3.2][(i + (0 if side > 0 else 2)) % 4]
			var at := Vector3(7.0 * side, 0, -9.0 + i * 6.0)
			_kit.matter = MeshKit.MASONRY
			_kit.box(at + Vector3(0, h / 2, 0), Vector3(1.0, h, 4.1), MOSSY)
			_kit.box(at + Vector3(0, h * 0.3 + 0.4, 2.0), Vector3(1.7, h * 0.6 + 0.8, 0.9), MOSSY.darkened(0.12))
			_kit.matter = 1.0
			for k in 4: # crumbling top
				_kit.box(at + Vector3(_rng.randf_range(-0.2, 0.2), h + _rng.randf_range(-0.1, 0.4), -1.6 + k), Vector3(0.9, _rng.randf_range(0.5, 1.3), 0.8), STONE.darkened(_rng.randf() * 0.2), Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)))
			var w := here * (at + Vector3(0, 0, 0.4))
			_wall(w.x, w.z, 0.8, 2.5, yaw, h)
	for s in [-1.0, 1.0]: # the gable and its rose window
		_kit.matter = MeshKit.MASONRY
		_kit.box(Vector3(5.4 * s, 5.5, -12.4), Vector3(4.2, 11.0, 1.1), MOSSY)
		_kit.matter = 1.0
		var w := here * Vector3(5.4 * s, 0, -12.4)
		_wall(w.x, w.z, 2.1, 0.6, yaw, 9.0)
	var ring := []
	var thick := []
	for i in 25:
		ring.append(Vector3(cos(TAU * i / 24.0) * 3.3, 8.2 + sin(TAU * i / 24.0) * 3.3, -12.4))
		thick.append(0.5)
	_kit.pipe(ring, thick, STONE, 10)
	for i in 4:
		var a := PI * i / 4.0
		_kit.tube(Vector3(cos(a) * 3.2, 8.2 + sin(a) * 3.2, -12.4), Vector3(-cos(a) * 3.2, 8.2 - sin(a) * 3.2, -12.4), 0.13, 0.13, STONE_D, 8)
	_lamp(here * Vector3(0, 3.0, -8.0), WITCH, 14.0, 1.6)
