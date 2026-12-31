extends Arena
## The village: a cobbled square, houses along winding lanes, tilled fields, woods, a windmill and a
## castle on the hills.

var _sails: Node3D


func _build() -> void:
	plaza = _rng.randf_range(11.5, 15.0)
	_spokes(_rng.randi_range(4, 6), plaza - 2.0, 2.4, 0.55)
	_square()
	var castle := _rng.randf() * TAU
	castle = snappedf(castle, 0.01)
	var hill := Vector2(sin(castle), cos(castle)) * 172.0
	_castle(hill.x, hill.y, castle)
	_landmarks()
	_houses()
	_fields()
	_lean(["crate", "barrel", "barrels", "sacks", "woodpile", "bench", "pots", "bucket", "ladder", "ivy", "trough", "pots"], 0.32)
	_woods(hill)


func _process(delta: float) -> void:
	_sails.rotate_object_local(Vector3.BACK, delta * 0.5)


func _square() -> void:
	var a := _rng.randf_range(PI * 1.2, PI * 1.8)
	_well(cos(a) * 7.0, sin(a) * 7.0)
	var turn := _rng.randf() * TAU
	for i in 5:
		var p := Vector2.from_angle(turn + TAU * i / 5.0) * (plaza + 2.4)
		if _off(p) > 1.8:
			_stall(p.x, p.y, atan2(-p.x, -p.y), ROOFS[i % 4])
	for i in 10: # banners around it
		var b := TAU * i / 10.0 + turn
		var p := Vector2.from_angle(b) * (plaza + 4.6)
		if _off(p) > 0.4 and _free(p, 1.6):
			_banner(p.x, p.y, b, ROOFS[i % 2])
	_along(26.0, 3.4, func(p: Vector2, way: Vector2):
		if p.length() > plaza + 6.0 and p.length() < 92.0 and _off(p) > 0.5 and _free(p, 1.8):
			_lantern(p.x, p.y, atan2(way.x, way.y)))


func _landmarks() -> void:
	for i in 60:
		var p := _anywhere(58, 98)
		if _room(p, Vector2(6, 6), 0.0, 3.0, 2.0) or i == 59:
			_windmill(p.x, p.y)
			break
	var towers := _rng.randi_range(2, 4)
	for i in 80:
		var p := _anywhere(45, 98)
		if towers > 0 and _room(p, Vector2(4.5, 4.5), 0.0, 3.0):
			towers -= 1
			_tower(p.x, p.y, _rng.randf_range(3.4, 4.4), _rng.randf_range(8.5, 13.5), _rng.randf() < 0.65)
			_leanable(p.x, p.y, 3.4, 3.4, 0.0)
	for i in 60: # a ruined chapel: two rows of columns
		var p := _anywhere(40, 95)
		var yaw := _rng.randf() * TAU
		if _room(p, Vector2(8, 11), yaw, 2.0):
			for k in 10:
				var q := p + Vector2(4.5 if k % 2 else -4.5, -9.0 + (k >> 1) * 4.5).rotated(-yaw)
				_prop("column" if _rng.randf() < 0.55 else "stub", q.x, q.y, yaw, 1.25)
			for k in 6:
				var q := p + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-9, 9)).rotated(-yaw)
				_prop(["pebbles", "moss", "fern"][k % 3], q.x, q.y)
			_prop("statue", p.x, p.y, yaw)
			break


func _houses() -> void:
	var kinds := []
	for i in 8:
		kinds.append(_house(i))
	var built := [0]
	var place := func(p: Vector2, yaw: float) -> void:
		var house: Dictionary = kinds[_rng.randi() % kinds.size()]
		if _room(p, Vector2(house.w / 2 + (2.6 if house.wing else 0.4), house.d / 2 + 0.4), yaw, 2.6, 0.7):
			_put_house(house, p, yaw)
			built[0] += 1
	for row in 2:
		_along(5.0, 8.2 + row * 1.6, func(p: Vector2, way: Vector2):
			if p.length() < 96.0 and _rng.randf() > 0.25 + p.length() * 0.003:
				place.call(p - way * _rng.randf_range(-0.6, 1.5), atan2(way.x, way.y) + _rng.randf_range(-0.12, 0.12)))
	for i in 160: # farms away from the roads
		if built[0] < 26:
			place.call(_anywhere(plaza + 12.0, 92), _rng.randf() * TAU)


func _fields() -> void:
	var yaw := _rng.randf() * PI
	_ground_mat.set_shader_parameter("furrow", Vector2(sin(yaw), cos(yaw)))
	var left := _rng.randi_range(3, 5)
	for t in 140:
		if left <= 0:
			break
		var c := _anywhere(34, 96)
		var half := Vector2(_rng.randf_range(6, 11), _rng.randf_range(5, 9))
		if not _room(c, half + Vector2.ONE * 1.2, yaw, 2.0, 1.5):
			continue
		left -= 1
		_draw_field(c, half, yaw)
		var crop: String = ["wheat", "cabbages", "wheat", "pumpkins"][left % 4]
		var step := Vector2(0.9, 0.85) if crop == "wheat" else Vector2(2.3, 1.3)
		var n := Vector2i((half * 2.0 / step).floor())
		for i in n.x:
			for j in n.y:
				if _rng.randf() < 0.86:
					var p := c + ((Vector2(i, j) + Vector2.ONE * 0.5) * step - half + Vector2(_rng.randf_range(-0.15, 0.15), 0)).rotated(-yaw)
					_prop(crop, p.x, p.y, yaw, _rng.randf_range(0.85, 1.15))
		_prop("scarecrow", c.x, c.y, _rng.randf() * TAU, 1.1)
		_fence_in(c, half + Vector2.ONE * 0.7, yaw)
		for i in 5: # hay beside it
			var p := c + Vector2.from_angle(_rng.randf() * TAU) * (half.length() + _rng.randf_range(1, 5))
			var id: String = ["haystack", "bale", "bale", "cart", "beehive"][i]
			if _off(p) > 1.4 and _off(p, 1) > 1.5 and p.length() < 100.0 and _free(p, Props.LIST[id][0] + 1.9):
				_prop(id, p.x, p.y)


func _windmill(x: float, z: float) -> void:
	_at(x, z, 0.0, 0.6)
	_kit.tube(Vector3.ZERO, Vector3(0, 11, 0), 4.0, 2.6, PLASTER, 28)
	_kit.tube(Vector3(0, 11, 0), Vector3(0, 14, 0), 3.0, 0.2, ROOFS[0], 28)
	_kit.box(Vector3(0, 1.5, 3.7), Vector3(1.4, 2.8, 0.5), WOOD)
	var sails := MeshKit.new()
	sails.tube(Vector3(0, 0, -1.4), Vector3(0, 0, 0.4), 0.3, 0.3, WOOD_D, 12)
	for i in 4:
		var b := Basis(Vector3.BACK, TAU * i / 4.0)
		sails.xf = Transform3D(b, Vector3.ZERO)
		sails.box(Vector3(0, 3.6, 0.2), Vector3(0.2, 7.2, 0.15), WOOD_D)
		sails.box(Vector3(0.75, 4.2, 0.25), Vector3(1.3, 5.6, 0.06), Palette.BONE.darkened(0.05))
		for j in 5:
			sails.box(Vector3(0.75, 1.7 + j * 1.25, 0.3), Vector3(1.4, 0.1, 0.08), WOOD_D)
	_sails = _mesh(sails.commit(), _cel, true)
	_sails.position = Vector3(x, ground(x, z) + 9.8, z + 3.8)
	_block(x, z, 4.1, 11)


func _woods(castle: Vector2) -> void:
	var log_kit := MeshKit.new() # the palisade
	log_kit.tube(Vector3(0, -1.0, 0), Vector3(0, 3.6, 0), 0.42, 0.4, WOOD, 10, false)
	log_kit.tube(Vector3(0, 3.6, 0), Vector3(0, 4.5, 0), 0.4, 0.0, Color("a87f55"), 10, false)
	var fence: Array[Transform3D] = []
	var count := int(TAU * 115.0 / 0.86)
	for i in count:
		var a := TAU * i / count
		var p := Vector3(cos(a) * 115.0, 0, sin(a) * 115.0)
		p.y = ground(p.x, p.z)
		fence.append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(1, _rng.randf_range(0.85, 1.15), 1)), p))
	_multi(log_kit.commit(), fence, _cel, true)

	for g in 14: # groves
		var c := _anywhere(35, 98)
		for i in _rng.randi_range(4, 8):
			var p := c + _anywhere_near(8.0)
			if p.length() < 104.0 and _off(p) > 1.2 and _off(p, 1) > 1.5 and _free(p, 2.9):
				_tree(p.x, p.y, _rng.randf_range(0.9, 1.6))
	for i in 26:
		var p := _anywhere(plaza + 8.0, 102)
		if _off(p) > 1.2 and _off(p, 1) > 1.5 and _free(p, 3.4):
			if i % 2:
				_tree(p.x, p.y, _rng.randf_range(0.9, 1.5))
			else:
				_rock(p.x, p.y, _rng.randf_range(0.8, 2.1))
	_sprinkle(["stump", "log", "signpost", "cart", "bale", "dummy", "tent", "campfire", "grindstone", "woodpile", "rubble"], 60)
	_sprinkle(["mushrooms", "pebbles", "fern", "fern", "leaves", "pebbles", "moss", "reeds"], 620)
	for i in 170:
		var q := _anywhere(plaza + 5.0, 110)
		if _off(q) > 0.6 and _off(q, 1) > 1.0 and _free(q, 0.3):
			_copy("bush", q.x, q.y, _rng.randf_range(0.7, 1.5), 0.12)
	_pines(castle)

	var grass_mat := _grass(12000, 1.6)
	for c in [Palette.GOLD.lerp(Palette.BONE, 0.3), Palette.RED.lerp(Palette.BONE, 0.5), Palette.BONE, Palette.VIOLET.lerp(Palette.BONE, 0.45)]:
		var flower := MeshKit.new()
		flower.tube(Vector3.ZERO, Vector3(0, 0.34, 0), 0.015, 0.012, Palette.MOSS, 4, false)
		for i in 5:
			var d := Basis(Vector3.UP, TAU * i / 5.0) * Vector3(0.055, 0, 0)
			flower.ball(Vector3(0, 0.345, 0) + d, Vector3(0.04, 0.012, 0.04), c, 8, 5)
		flower.ball(Vector3(0, 0.355, 0), Vector3(0.028, 0.02, 0.028), Palette.GOLD.darkened(0.15), 8, 5)
		_multi(flower.commit(), _spots(420, 1.3), grass_mat, false)


func _anywhere_near(r: float) -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * r
