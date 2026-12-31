extends Arena
## The cemetery by moonlight: rows of graves, family crypts, a chapel in ruins and dead trees.

const MOSSY := Color("77807a")
const IRON := Color("2b2a36")
const WITCH := Color("9dff7a") # what glows behind the doors


func _build() -> void:
	plaza = _rng.randf_range(9.5, 12.0)
	_spokes(_rng.randi_range(4, 6), plaza - 1.5, 1.7, 0.7)
	var a := _rng.randf_range(PI * 1.25, PI * 1.75)
	_copy("angel", cos(a) * 7.0, sin(a) * 7.0, 1.25)
	_block(cos(a) * 7.0, sin(a) * 7.0, 1.3, 4.5)
	for i in 90:
		var p := _anywhere(38, 82)
		var yaw := _rng.randf() * TAU
		if _room(p, Vector2(9.5, 14), yaw, 2.5, 0.2) or i == 89:
			_chapel(p.x, p.y, yaw)
			break
	var crypts := _rng.randi_range(8, 13)
	_along(15.0, 6.6, func(p: Vector2, way: Vector2):
		var yaw := atan2(way.x, way.y)
		if crypts > 0 and _rng.randf() < 0.55 and _room(p, Vector2(3.3, 3.8), yaw, 2.6):
			crypts -= 1
			_crypt(p.x, p.y, yaw))
	_along(21.0, 2.8, func(p: Vector2, way: Vector2): # lanterns and braziers along the paths
		if p.length() > plaza + 2.0 and p.length() < 90.0 and _off(p) > 0.3 and _free(p, 1.7):
			if _rng.randf() < 0.65:
				_lantern(p.x, p.y, atan2(way.x, way.y), Color("ffa54e") if _rng.randf() < 0.65 else WITCH)
			else:
				_prop("brazier", p.x, p.y)
				_lamp(Vector3(p.x, ground(p.x, p.y) + 1.6, p.y), Color("ff9d45"), 10.0, 1.7))
	_graves()
	for i in 46:
		var p := _anywhere(plaza + 6.0, 98)
		if _off(p) > 1.0 and _free(p, 2.8):
			_copy("dead_%d" % (i % 2), p.x, p.y, _rng.randf_range(0.95, 1.6))
			_block(p.x, p.y, 0.5, 4.0)
	for i in 16:
		var p := _anywhere(plaza + 8.0, 98)
		if _off(p) > 1.5 and _free(p, 3.2):
			_rock(p.x, p.y, _rng.randf_range(0.8, 1.6))
	_lean(["urn", "candles", "skulls", "rubble", "coffin", "ivy", "bones", "moss", "shovel", "urn"], 0.42)
	_sprinkle(["statue", "column", "stub", "rubble", "coffin", "urn", "cross", "stump", "bench", "cross", "stub"], 110)
	_sprinkle(["candles", "skulls", "bones", "pebbles", "mushrooms", "leaves", "leaves", "fern", "moss", "shovel", "glowcaps", "pumpkins"], 640)
	for i in 70:
		var q := _anywhere(plaza + 5.0, 102)
		if _off(q) > 0.6 and _free(q, 0.3):
			_copy("bush", q.x, q.y, _rng.randf_range(0.6, 1.2), 0.12)
	var post := _model(_boundary)
	for i in 134:
		var b := TAU * i / 134.0
		_stamp(post, cos(b) * 107.0, sin(b) * 107.0, -b + PI / 2.0, 0.3)
	_pines()
	_grass(9000, 1.35, [Color("7f8a5e"), Color("666f52")])


## Plots of graves wherever there is room, some of them fenced.
func _graves() -> void:
	var plots := 0
	var bars := _model(_fence)
	for t in 260:
		if plots >= 17:
			break
		var cols := _rng.randi_range(3, 7)
		var rows := _rng.randi_range(2, 6)
		var half := Vector2(cols * 3.7, rows * 4.7) * 0.5
		var c := _anywhere(plaza + 7.0, 94)
		var yaw := snappedf(_rng.randf() * TAU, PI / 8.0)
		if not _room(c, half, yaw, 1.8, 0.6):
			continue
		plots += 1
		for i in cols:
			for j in rows:
				var p := c + (Vector2((i + 0.5) * 3.7 + _rng.randf_range(-0.25, 0.25), (j + 0.5) * 4.7 + _rng.randf_range(-0.2, 0.2)) - half).rotated(-yaw)
				if _rng.randf() < 0.16 or p.length() > 101.0 or not _free(p, 1.4):
					continue
				_grave(p, yaw + _rng.randf_range(-0.12, 0.12))
		if cols * rows >= 12: # two rails of iron, open at the ends
			for i in cols:
				for j in [-half.y - 1.0, half.y + 0.4]:
					var p := c + Vector2((i + 0.5) * 3.7 - half.x, j).rotated(-yaw)
					if p.length() < 99.0 and _off(p) > 0.3 and i % 3 != 2 and _free(p, 1.5):
						_stamp(bars, p.x, p.y, yaw)
						_wall(p.x, p.y, 1.85, 0.33, yaw, 1.7, 0.05)


func _grave(p: Vector2, yaw: float) -> void:
	var s := _rng.randf_range(1.05, 1.4)
	_copies.get_or_add("grave_%d" % [0, 0, 1, 2][_rng.randi() % 4], [] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _rng.randf_range(-0.09, 0.05)) * Basis.from_scale(Vector3.ONE * s), Vector3(p.x, ground(p.x, p.y) - 0.05, p.y)))
	_wall(p.x, p.y, 0.5 * s, 0.26 * s, yaw, 1.1 * s, 0.1)
	var q := p + Vector2(0, 1.35 * s).rotated(-yaw)
	_at(q.x, q.y, yaw) # the mound, or what people left on it
	_kit.ball(Vector3.ZERO, Vector3(0.48, 0.16, 0.95) * s, Color("5b4a3a").lerp(Palette.MOSS, _rng.randf() * 0.5), 12, 6)
	var luck := _rng.randf()
	if luck < 0.4:
		_prop("candles" if luck < 0.16 else "pots" if luck < 0.26 else "skulls" if luck < 0.31 else "mushrooms", q.x, q.y, yaw, 0.8)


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
	_leanable(x, z, 3.0, 3.4, yaw, false)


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
