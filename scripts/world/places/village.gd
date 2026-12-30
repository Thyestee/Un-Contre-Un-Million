extends Arena
## The village: a cobbled square ringed by houses, a windmill, and a castle on the hills.

var _sails: Node3D

func _build() -> void:
	_props()
	_scatter()

func _process(delta: float) -> void:
	_sails.rotate_object_local(Vector3.BACK, delta * 0.5)

func _props() -> void:
	_well(0, -7)
	var houses := [[30, 14, 2.2], [24, -30, 0.5], [-28, -24, -0.9], [-34, 18, 1.2], [8, 42, 3.1], [-14, 52, 2.7], [56, -12, 1.5], [-60, -18, -1.4], [52, 40, 2.3], [-46, 58, 2.6], [10, -66, 0.1], [-42, -62, -0.6]]
	for i in houses.size():
		_house(houses[i][0], houses[i][1], houses[i][2], ROOFS[i % 4], i % 3 == 0)
	_tower(44, -46, 4.2, 13.0, true)
	_tower(-70, 34, 4.0, 9.0, false)
	_tower(74, 22, 3.8, 11.0, true)
	_windmill(-20, -88)
	for s in [[14, 5, 0.8, 0], [-13, 8, -0.7, 1], [12, -14, 2.4, 2], [-16, -8, -2.2, 3]]:
		_stall(s[0], s[1], s[2], ROOFS[s[3]])
	for i in 16: # standing trees
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(38, 98)
		_tree(cos(a) * r, sin(a) * r, _rng.randf_range(0.9, 1.5))
	for i in 14:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(26, 100)
		_rock(cos(a) * r, sin(a) * r, _rng.randf_range(0.9, 2.2))
	for i in 6: # ruined chapel arches
		_at(66 + (i % 3) * 5.0, -64 + floorf(i / 3.0) * 8.0, 0.0, 0.3)
		_kit.tube(Vector3.ZERO, Vector3(0, 5.5 - i % 4, 0), 0.7, 0.6, STONE, 20)
		_kit.box(Vector3(0, 0.3, 0), Vector3(1.9, 0.8, 1.9), STONE_D)
		_block(66 + (i % 3) * 5.0, -64 + floorf(i / 3.0) * 8.0, 0.9, 4.0)
	for i in 8: # banners on the square
		var a := TAU * i / 8.0 + 0.2
		_banner(cos(a) * 19.0, sin(a) * 19.0, a, ROOFS[i % 2])
	_castle(70, 158, 0.42)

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


func _scatter() -> void:
	var log_kit := MeshKit.new()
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

	for i in 60:
		var q := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(24, 108)
		if minf(absf(q.x), absf(q.y)) > 8.0 and not solid(Vector3(q.x, ground(q.x, q.y) + 0.5, q.y)):
			_copy("bush", q.x, q.y, _rng.randf_range(0.8, 1.5), 0.12)
	_pines(Vector2(70, 150))

	var grass_mat := _grass(9000, 1.6)
	for c in [Palette.GOLD.lerp(Palette.BONE, 0.3), Palette.RED.lerp(Palette.BONE, 0.5), Palette.BONE]:
		var flower := MeshKit.new()
		flower.tube(Vector3.ZERO, Vector3(0, 0.34, 0), 0.015, 0.012, Palette.MOSS, 4, false)
		for i in 5:
			var d := Basis(Vector3.UP, TAU * i / 5.0) * Vector3(0.055, 0, 0)
			flower.ball(Vector3(0, 0.345, 0) + d, Vector3(0.04, 0.012, 0.04), c, 8, 5)
		flower.ball(Vector3(0, 0.355, 0), Vector3(0.028, 0.02, 0.028), Palette.GOLD.darkened(0.15), 8, 5)
		_multi(flower.commit(), _spots(260, 1.3), grass_mat, false)

