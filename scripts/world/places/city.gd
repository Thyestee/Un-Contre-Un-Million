extends Arena
## The great city at sunset: streets between tall timbered houses, a cathedral, a covered market.
## Blocks of every length stand in rows, so that streets never line up twice the same way.

const HOUSE := Vector2(9.5, 11.5)
const KINDS := 10
const BRICK := Color("94857a")


func _build() -> void:
	plaza = _rng.randf_range(18.0, 21.0)
	var a := _rng.randf_range(PI * 1.3, PI * 1.7)
	_fountain(cos(a) * 9.0, sin(a) * 9.0)
	var houses := []
	for i in KINDS:
		houses.append(_model(_townhouse.bind(i + _rng.randi() % 60)))
	var special := ["cathedral", "market", "garden", "garden"]
	var corners := PackedVector2Array()
	var z := -112.0 + _rng.randf_range(0, 10)
	while z < 100.0:
		var deep := 1 if _rng.randf() < 0.22 else 2 # rows of houses back to back
		var depth := HOUSE.y * deep
		var x := -112.0 + _rng.randf_range(0, 12)
		while x < 105.0:
			var n: int = [1, 2, 2, 3, 3, 4][_rng.randi() % 6]
			var c := Vector2(x + n * HOUSE.x / 2.0, z + depth / 2.0)
			var half := Vector2(n * HOUSE.x, depth) / 2.0
			while n > 0 and not _fits(c, half): # shorter where the square or the ramparts are
				n -= 1
				c.x = x + n * HOUSE.x / 2.0
				half.x = n * HOUSE.x / 2.0
			if n == 0:
				x += 3.0
				continue
			if n == 2 and deep == 2 and not special.is_empty() and c.length() < 78.0:
				match special.pop_front():
					"cathedral": _cathedral(c.x, c.y)
					"market": _market(c.x, c.y)
					"garden": _garden(c.x, c.y)
			else:
				for i in n:
					for k in deep:
						var back := k == 0 and (deep == 2 or _rng.randf() < 0.5)
						_stamp(houses[_rng.randi() % KINDS], x + (i + 0.5) * HOUSE.x, z + (k + 0.5) * HOUSE.y, PI if back else 0.0)
				_wall(c.x, c.y, half.x + 0.2, half.y + 0.2, 0.0, 12.0)
				_leanable(c.x, c.y, half.x + 0.3, half.y + 0.45, 0.0)
			corners.append_array([c + half + Vector2(2.0, 2.0), c - half - Vector2(2.0, 2.0)])
			var alley := _rng.randf_range(6.0, 10.5)
			if n > 1 and _rng.randf() < 0.55: # something hangs over the street
				var gap := z + depth + 4.5
				_prop("laundry" if _rng.randf() < 0.6 else "bunting", c.x, gap, PI / 2.0, 1.25)
			x += n * HOUSE.x + alley
		z += depth + _rng.randf_range(9.0, 11.5)
	var lit := 0
	for p in corners:
		if lit < 17 and p.length() < 90.0 and _rng.randf() < 0.4 and _free(p, 1.7):
			lit += 1
			_lantern(p.x, p.y, _rng.randf() * TAU)
	var turn := _rng.randf() * TAU
	for i in 7: # around the square
		var p := Vector2.from_angle(turn + TAU * i / 7.0) * (plaza - 2.5)
		if _free(p, 2.6) and p.distance_to(Vector2(0, 4)) > 9.0:
			if i % 3 == 2:
				_prop("statue", p.x, p.y, atan2(-p.x, -p.y), 1.2)
			else:
				_stall(p.x, p.y, atan2(-p.x, -p.y), ROOFS[i % 4])
	for i in 26:
		var p := _anywhere(plaza + 1.0, 98)
		if _free(p, 2.9):
			match i % 5:
				0: _stall(p.x, p.y, PI / 2.0 * (_rng.randi() % 4), ROOFS[_rng.randi() % 4])
				1: _well(p.x, p.y)
				2: _tree(p.x, p.y, _rng.randf_range(0.8, 1.1))
				_: _prop("statue" if i % 2 else "cart", p.x, p.y)
	_lean(["barrel", "crate", "barrels", "sacks", "crates", "bench", "planter", "pots", "poster", "ivy", "poster", "planter", "bucket", "ladder", "woodpile", "trough", "pots"], 0.36)
	_sprinkle(["cart", "crates", "hydrant", "barrels", "planter", "signpost", "bale", "grindstone"], 60)
	_sprinkle(["leaves", "puddle", "pebbles", "leaves", "bucket", "pots", "moss", "cabbages"], 420)
	_ramparts()
	var b := _rng.randf() * TAU
	var hill := Vector2(sin(b), cos(b)) * 180.0
	_castle(hill.x, hill.y, b)
	_pines(hill)


func _fits(c: Vector2, half: Vector2) -> bool:
	var near := (c.abs() - half).max(Vector2.ZERO).length()
	return near > plaza and (c.abs() + half).length() < 108.0


## Four floors at most, each leaning a little further over the street. Faces +Z.
func _townhouse(kind: int) -> void:
	var w := 9.5
	var d := 11.5
	var floors := 2 + kind % 3
	var wall: Color = [PLASTER, PLASTER.lerp(Palette.RED, 0.22), PLASTER.lerp(Palette.GOLD, 0.3), PLASTER.lerp(Palette.STEEL, 0.3), PLASTER.lerp(Palette.MOSS, 0.25), Palette.BONE.darkened(0.1)][(int(kind / 3.0) + kind) % 6]
	_kit.matter = MeshKit.MASONRY
	_kit.box(Vector3(0, 1.6, 0), Vector3(w, 3.8, d), BRICK.darkened(0.05 * (kind % 3)))
	_kit.matter = 1.0
	_kit.box(Vector3(-2.2, 1.3, d / 2 + 0.03), Vector3(1.7, 2.7, 0.2), WOOD.darkened(0.12 * (kind % 2)))
	_kit.box(Vector3(-2.2, 2.75, d / 2 + 0.05), Vector3(2.2, 0.3, 0.34), WOOD_D)
	_kit.ball(Vector3(-1.6, 1.3, d / 2 + 0.17), Vector3.ONE * 0.08, Palette.GOLD, 10, 7)
	_kit.glow = true
	_kit.box(Vector3(1.9, 1.75, d / 2 + 0.02), Vector3(2.7, 1.5, 0.14), Color("ffb85c")) # shop window
	_kit.glow = false
	for i in 5:
		_kit.box(Vector3(0.58 + i * 0.66, 1.75, d / 2 + 0.06), Vector3(0.09, 1.6, 0.16), WOOD_D)
	for y in [0.95, 2.55]:
		_kit.box(Vector3(1.9, y, d / 2 + 0.08), Vector3(3.0, 0.16, 0.3), WOOD_D)
	for i in 6: # awning
		_kit.box(Vector3(0.65 + i * 0.5, 2.95, d / 2 + 0.55), Vector3(0.5, 0.06, 1.2), ROOFS[kind % 4] if i % 2 else Palette.BONE, Basis(Vector3.RIGHT, 0.4))
	var y := 3.5
	for f in floors:
		var out := 0.28 * (f + 1)
		var hh := 2.7
		var front := d / 2 + out
		_kit.box(Vector3(0, y + hh / 2, out / 2), Vector3(w, hh, d + out), wall)
		_kit.box(Vector3(0, y + 0.08, out / 2), Vector3(w + 0.12, 0.3, d + out + 0.16), WOOD_D)
		for i in 5:
			var x := -w / 2 + 0.16 + i * (w - 0.32) / 4.0
			_kit.box(Vector3(x, y + hh / 2, front), Vector3(0.24, hh, 0.16), WOOD_D)
			if i < 4:
				var mid := x + (w - 0.32) / 8.0
				if (i + f + kind) % 3 == 0: # a crossed panel
					for s in [-1.0, 1.0]:
						_kit.box(Vector3(mid, y + hh / 2 + 0.1, front - 0.01), Vector3(0.15, 2.9, 0.12), WOOD_D, Basis(Vector3.BACK, 0.72 * s))
				else:
					_kit.glow = (i * 7 + f * 3 + kind) % 4 != 0
					_kit.box(Vector3(mid, y + 1.5, front), Vector3(1.05, 1.25, 0.12), Color("ffc766") if _kit.glow else Color("3a4356"))
					_kit.glow = false
					_kit.box(Vector3(mid, y + 1.5, front + 0.05), Vector3(0.08, 1.3, 0.1), WOOD_D)
					_kit.box(Vector3(mid, y + 1.55, front + 0.05), Vector3(1.1, 0.07, 0.1), WOOD_D)
					_kit.box(Vector3(mid, y + 0.8, front + 0.16), Vector3(1.3, 0.16, 0.34), WOOD)
					for s in [-1.0, 1.0]:
						_kit.box(Vector3(mid + 0.72 * s, y + 1.5, front + 0.05), Vector3(0.34, 1.3, 0.08), ROOFS[(kind + 1) % 4].darkened(0.1))
		for x in [-1.0, 1.0]: # side walls
			for i in 3:
				_kit.box(Vector3(w / 2 * x, y + hh / 2, -d / 2 + 0.3 + i * (d - 0.6) / 2.0), Vector3(0.14, hh, 0.24), WOOD_D)
		y += hh
	var keep := _kit.xf
	_kit.xf = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 0, 0.14 * floors))
	_roof(Vector3(0, y, 0), d + 0.28 * floors + 0.7, w + 0.5, 4.4, ROOFS[(kind * 3 + 1) % 4])
	_kit.xf = keep
	_kit.glow = true
	_kit.box(Vector3(0, y + 1.5, d / 2 + 0.28 * floors + 0.32), Vector3(0.9, 1.1, 0.14), Color("ffc766"))
	_kit.glow = false
	_kit.matter = MeshKit.MASONRY
	_kit.box(Vector3(2.6, y + 3.2, -2.5), Vector3(1.1, 4.2, 1.1), BRICK)
	_kit.matter = 1.0
	for s in [-0.25, 0.25]:
		_kit.tube(Vector3(2.6 + s, y + 5.2, -2.5), Vector3(2.6 + s, y + 5.8, -2.5), 0.17, 0.14, ROOFS[0].darkened(0.2), 10)


func _cathedral(x: float, z: float) -> void:
	_at(x, z)
	var pale := STONE.lerp(Palette.BONE, 0.35)
	_kit.matter = MeshKit.MASONRY
	_kit.box(Vector3(0, 7.5, -2), Vector3(11.0, 15.0, 22.0), pale)
	for s in [-1.0, 1.0]:
		_kit.box(Vector3(6.0 * s, 10.5, 9.5), Vector3(5.6, 21.0, 5.6), pale.darkened(0.06))
		for i in 5: # flying buttresses
			_kit.box(Vector3(7.6 * s, 4.0, -11.0 + i * 4.2), Vector3(1.4, 8.0, 1.1), pale.darkened(0.12))
	_kit.matter = 1.0
	for s in [-1.0, 1.0]:
		_kit.box(Vector3(6.0 * s, 21.2, 9.5), Vector3(6.3, 0.6, 6.3), STONE_D)
		_kit.tube(Vector3(6.0 * s, 21.4, 9.5), Vector3(6.0 * s, 33.0, 9.5), 3.7, 0.0, ROOFS[1], 8)
		_kit.metal = true
		_kit.tube(Vector3(6.0 * s, 32.6, 9.5), Vector3(6.0 * s, 35.4, 9.5), 0.09, 0.05, Palette.GOLD, 8)
		_kit.metal = false
		for y in [9.0, 15.5]:
			_kit.glow = true
			_kit.box(Vector3(6.0 * s, y, 12.32), Vector3(1.2, 3.8, 0.12), Color("6aa7d8") if y > 10.0 else Color("ffb45c"))
			_kit.glow = false
			_kit.box(Vector3(6.0 * s, y, 12.36), Vector3(0.14, 3.9, 0.16), STONE_D)
		for i in 5:
			_kit.pipe([Vector3(7.6 * s, 7.8, -11.0 + i * 4.2), Vector3(6.6 * s, 10.4, -11.0 + i * 4.2), Vector3(5.4 * s, 11.4, -11.0 + i * 4.2)], [0.4, 0.34, 0.4], pale, 8)
			_kit.glow = true
			_kit.box(Vector3(5.52 * s, 8.5, -9.0 + i * 4.2), Vector3(0.12, 5.5, 1.5), [Color("d8685a"), Color("6aa7d8"), Color("e8b04a")][i % 3])
			_kit.glow = false
	_kit.glow = true
	_kit.ball(Vector3(0, 11.8, 9.0), Vector3(2.3, 2.3, 0.25), Color("d88a5a"), 28, 10) # rose window
	_kit.ball(Vector3(0, 11.8, 9.16), Vector3(1.2, 1.2, 0.2), Color("7ab6e0"), 24, 10)
	_kit.glow = false
	for i in 6:
		var a := PI * i / 6.0
		_kit.tube(Vector3(cos(a) * 2.4, 11.8 + sin(a) * 2.4, 9.3), Vector3(-cos(a) * 2.4, 11.8 - sin(a) * 2.4, 9.3), 0.09, 0.09, STONE_D, 8)
	for k in 3: # the nested arches of the door
		var pts := []
		var rad := []
		for i in 13:
			pts.append(Vector3(cos(PI * i / 12.0) * (2.6 - k * 0.45), 4.0 + sin(PI * i / 12.0) * (3.0 - k * 0.45), 9.4 - k * 0.12))
			rad.append(0.26)
		_kit.pipe(pts, rad, pale.darkened(0.08 * k), 8)
	_kit.box(Vector3(0, 2.6, 9.05), Vector3(3.2, 5.2, 0.3), WOOD_D)
	_kit.box(Vector3(0, 0.15, 11.0), Vector3(7.0, 0.3, 3.6), STONE_D)
	_roof(Vector3(0, 15.0, -2), 1.0, 1.0, 0.1, ROOFS[1])
	_kit.xf = _kit.xf * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 0, -2))
	_roof(Vector3(0, 15.0, 0), 22.6, 12.4, 6.0, ROOFS[1])
	_wall(x, z - 1.0, 8.6, 13.0, 0.0, 22.0)


## Open on all sides: one may fight under it.
func _market(x: float, z: float) -> void:
	_at(x, z)
	for sx in [-1.0, 0.0, 1.0]:
		for sz in [-1.5, -0.5, 0.5, 1.5]:
			var p := Vector2(sx * 7.4, sz * 6.4)
			_kit.box(Vector3(p.x, 0.35, p.y), Vector3(0.95, 0.7, 0.95), STONE)
			_kit.box(Vector3(p.x, 2.7, p.y), Vector3(0.5, 5.0, 0.5), WOOD)
			for s in [-1.0, 1.0]:
				_kit.box(Vector3(p.x + 0.7 * s, 4.5, p.y), Vector3(0.24, 1.9, 0.24), WOOD_D, Basis(Vector3.BACK, 0.75 * s))
			_block(x + p.x, z + p.y, 0.5, 5.0)
	for sx in [-1.0, 0.0, 1.0]:
		_kit.box(Vector3(sx * 7.4, 5.3, 0), Vector3(0.5, 0.5, 21.5), WOOD_D)
	for i in 7:
		_kit.box(Vector3(0, 5.6, -9.6 + i * 3.2), Vector3(16.6, 0.34, 0.34), WOOD_D)
	_kit.xf = _kit.xf * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	_roof(Vector3(0, 5.8, 0), 23.0, 18.4, 5.0, ROOFS[2])
	for p in [Vector2(-3.7, -6), Vector2(3.7, 3), Vector2(-3.7, 6)]:
		_stall(x + p.x, z + p.y, PI / 2.0, ROOFS[0])
	_lamp(Vector3(x, 4.4, z - 4), Color("ffb45e"), 15.0, 2.0)
	_lamp(Vector3(x, 4.4, z + 6), Color("ffb45e"), 15.0, 2.0)


func _garden(x: float, z: float) -> void:
	_at(x, z)
	for s in [-1.0, 1.0]:
		_kit.box(Vector3(5.2 * s, 0.35, 0), Vector3(5.0, 0.7, 16.0), STONE)
		_kit.box(Vector3(5.2 * s, 0.68, 0), Vector3(4.5, 0.12, 15.5), Palette.MOSS.darkened(0.2))
		_wall(x + 5.2 * s, z, 2.5, 8.0, 0.0, 1.0)
		for i in 3:
			_copy("tree_%d" % ((i + int(s) + 1) % 3), x + 5.2 * s, z - 5.0 + i * 5.0, 0.95, -0.6)
			_block(x + 5.2 * s, z - 5.0 + i * 5.0, 0.5, 5.0)
			_copy("bush", x + 5.2 * s + 1.2, z - 2.6 + i * 4.4, 0.7, -0.6)
			_copy("bush", x + 5.2 * s - 1.2, z - 7.0 + i * 4.8, 0.8, -0.6)


func _fountain(x: float, z: float) -> void:
	_at(x, z)
	_kit.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(4.3, 0), Vector2(4.3, 0.25), Vector2(3.9, 0.3), Vector2(3.9, 0.95), Vector2(4.1, 1.0), Vector2(4.1, 1.15), Vector2(3.5, 1.15), Vector2(3.5, 0.4), Vector2(0, 0.4)]), STONE.lerp(Palette.BONE, 0.2), 40)
	_kit.tube(Vector3(0, 0.6, 0), Vector3(0, 0.92, 0), 3.55, 3.55, Color("3f7f9c"), 40)
	_kit.lathe(Vector3(0, 0.4, 0), Vector3.UP, PackedVector2Array([Vector2(1.0, 0), Vector2(0.6, 0.7), Vector2(0.45, 1.6), Vector2(1.9, 2.3), Vector2(2.0, 2.5), Vector2(1.7, 2.5), Vector2(0.4, 2.2), Vector2(0.3, 3.3), Vector2(0.95, 3.7), Vector2(1.0, 3.85), Vector2(0, 3.8)]), STONE.lerp(Palette.BONE, 0.3), 32)
	_kit.glow = true
	for i in 10: # water falling from bowl to basin
		var d := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
		_kit.pipe([d * 1.9 + Vector3(0, 2.85, 0), d * 2.3 + Vector3(0, 2.5, 0), d * 2.55 + Vector3(0, 0.95, 0)], [0.05, 0.07, 0.11], Color("7fb4cc"), 7)
	_kit.glow = false
	_block(x, z, 4.2, 2.5)


func _ramparts() -> void:
	var piece := _model(func():
		_kit.matter = MeshKit.MASONRY
		_kit.box(Vector3(0, 4.5, 0), Vector3(8.1, 9.6, 2.6), BRICK)
		_kit.box(Vector3(0, 0.8, 0), Vector3(8.1, 1.8, 3.3), BRICK.darkened(0.12))
		_kit.matter = 1.0
		_kit.box(Vector3(0, 9.3, 0), Vector3(8.1, 0.4, 3.5), STONE_D)
		for i in 4:
			_kit.box(Vector3(-3.0 + i * 2.0, 10.1, 0.9), Vector3(1.15, 1.4, 0.8), BRICK.darkened(0.05)))
	for i in 88:
		var a := TAU * i / 88.0
		_stamp(piece, cos(a) * 112.0, sin(a) * 112.0, -a - PI / 2.0)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_tower(cos(a) * 112.0, sin(a) * 112.0, 5.2, 17.0, i % 2 == 0)
