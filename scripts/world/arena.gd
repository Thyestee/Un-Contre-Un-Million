class_name Arena
extends Node3D
## The battlefield: a village square ringed by a palisade, with a castle on the hills.
## Collision is a list of circles, shared by the player and the GPU horde.

const RADIUS := 110.0

const STONE := Color("8f8a8c") # the scenery stays muted: colour is for what moves
const STONE_D := Color("6d6870")
const WOOD := Palette.WOOD
const WOOD_D := Color("4d3429")
const PLASTER := Color("d9cba8")
const ROOFS := [Color("a84a38"), Color("4c6b80"), Color("a5713a"), Color("6b5273")]

## x, z, radius, height
var obstacles := PackedVector4Array()

var _kit := MeshKit.new()
var _cel: ShaderMaterial
var _ground_mat := ShaderMaterial.new()
var _sails: Node3D
var _rng := RandomNumberGenerator.new()
var _copies := {} # model name -> transforms


## Same formula as shaders/terrain.gdshaderinc and shaders/horde_common.glslinc.
static func ground(x: float, z: float) -> float:
	var h := 1.1 * sin(x * 0.045 + 1.3) * cos(z * 0.052) + 0.3 * sin(x * 0.11 + z * 0.07)
	return h + smoothstep(112.0, 180.0, sqrt(x * x + z * z)) * 26.0


func _ready() -> void:
	_rng.seed = 1431
	_cel = ShaderMaterial.new()
	_cel.shader = preload("res://shaders/cel.gdshader")
	_terrain()
	_props()
	_mesh(_kit.commit(), _cel, true)
	_scatter()
	for what in _copies:
		_multi(load("res://models/%s.res" % what), _copies[what], _cel, what != "pine")
	_ground_mat.set_shader_parameter("contact", _contact())


func _process(delta: float) -> void:
	_sails.rotate_object_local(Vector3.BACK, delta * 0.5)


func _mesh(mesh: Mesh, mat: Material, shadow: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _terrain() -> void:
	const N := 130
	const STEP := 3.2
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in N + 1:
		for i in N + 1:
			var x := (i - N / 2.0) * STEP
			var z := (j - N / 2.0) * STEP
			verts.append(Vector3(x, ground(x, z), z))
			norms.append(Vector3(ground(x - 0.5, z) - ground(x + 0.5, z), 1.0, ground(x, z - 0.5) - ground(x, z + 0.5)).normalized())
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			idx.append_array([a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ground_mat.shader = preload("res://shaders/ground.gdshader")
	_mesh(mesh, _ground_mat, false)


## Soft shadow at the foot of everything that stands on the ground, as a map of the whole field.
func _contact() -> ImageTexture:
	const N := 1024
	const SPAN := 240.0
	var data := PackedByteArray()
	data.resize(N * N)
	data.fill(255)
	for o in obstacles:
		var reach := o.z + 0.5 + minf(o.z, 2.0) * 0.6
		var c := (Vector2(o.x, o.y) / SPAN + Vector2(0.5, 0.5)) * N
		var r := ceili(reach / SPAN * N)
		for j in range(maxi(int(c.y) - r, 0), mini(int(c.y) + r + 1, N)):
			for i in range(maxi(int(c.x) - r, 0), mini(int(c.x) + r + 1, N)):
				var d := (Vector2(i + 0.5, j + 0.5) - c).length() * SPAN / N
				var k := 0.38 + 0.62 * smoothstep(o.z * 0.75, reach, d)
				data[j * N + i] = mini(data[j * N + i], int(k * 255.0))
	return ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_L8, data))


func _at(x: float, z: float, yaw := 0.0, sink := 0.0) -> void:
	_kit.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, ground(x, z) - sink, z))


func _block(x: float, z: float, r: float, h: float) -> void:
	obstacles.append(Vector4(x, z, r, h))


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
	_castle()


func _well(x: float, z: float) -> void:
	_at(x, z, 0.3)
	_kit.tube(Vector3(0, -0.3, 0), Vector3(0, 1.0, 0), 1.3, 1.25, STONE, 28)
	_kit.tube(Vector3(0, 1.0, 0), Vector3(0, 1.02, 0), 1.0, 1.0, Color("1d3a4a"), 28)
	for s in [-1.0, 1.0]:
		_kit.tube(Vector3(1.1 * s, 0.9, 0), Vector3(1.1 * s, 2.9, 0), 0.1, 0.1, WOOD, 12)
	_kit.tube(Vector3(-1.2, 2.5, 0), Vector3(1.2, 2.5, 0), 0.12, 0.12, WOOD_D, 12)
	_roof(Vector3(0, 2.8, 0), 3.0, 2.4, 1.0, ROOFS[0])
	_block(x, z, 1.4, 1.2)


## Gable roof whose ridge runs along X.
func _roof(c: Vector3, length: float, width: float, height: float, color: Color) -> void:
	var t := Transform3D(Basis(Vector3.UP, PI / 2.0), c)
	_kit.plate(PackedVector2Array([Vector2(-width / 2, 0), Vector2(width / 2, 0), Vector2(0, height)]), length, color, t, color)
	_kit.plate(PackedVector2Array([Vector2(-width / 2 - 0.15, -0.1), Vector2(0, height + 0.18), Vector2(width / 2 + 0.15, -0.1), Vector2(width / 2 - 0.15, -0.1), Vector2(0, height - 0.12), Vector2(-width / 2 + 0.15, -0.1)]), length + 0.35, color.darkened(0.3), t)
	var rows := maxi(3, roundi(Vector2(width / 2, height).length() / 0.55))
	var per := roundi(length / 0.6)
	var lean := atan2(height, width / 2)
	for i in rows: # overlapping tiles, each a slightly different shade
		var f := (i + 0.35) / rows
		for s in [-1.0, 1.0]:
			for j in per + i % 2:
				var x := (j + 0.5 - (per + i % 2) / 2.0) * length / per
				_kit.box(c + Vector3(x, height * f + 0.1, s * width / 2 * (1.0 - f)), Vector3(length / per * 0.96, 0.1, 0.62), color.lerp(Palette.INK if _rng.randf() < 0.5 else Palette.BONE, _rng.randf() * 0.12), Basis(Vector3.RIGHT, s * (lean - 0.1)), 0.05)
	_kit.tube(c + Vector3(-length / 2 - 0.2, height + 0.14, 0), c + Vector3(length / 2 + 0.2, height + 0.14, 0), 0.17, 0.17, color.darkened(0.2), 12)


func _house(x: float, z: float, yaw: float, roof: Color, big: bool) -> void:
	_at(x, z, yaw, 0.6)
	var w := 7.0 if big else 6.0
	var d := 5.0
	var h := 5.4 if big else 3.6
	_kit.box(Vector3(0, 0.6, 0), Vector3(w + 0.3, 1.2, d + 0.3), STONE_D)
	_kit.box(Vector3(0, 0.6 + h / 2, 0), Vector3(w, h, d), PLASTER)
	if big:
		_kit.box(Vector3(0, 3.6, 0), Vector3(w + 0.5, 0.3, d + 0.5), WOOD_D)
	for s in [-1.0, 1.0]:
		for e in [-1.0, 1.0]:
			_kit.box(Vector3(w / 2 * s, 0.6 + h / 2, d / 2 * e), Vector3(0.32, h, 0.32), WOOD_D)
		_kit.box(Vector3(0, 0.6 + h, d / 2 * s), Vector3(w + 0.3, 0.28, 0.24), WOOD_D)
		_kit.box(Vector3(0, 2.6, d / 2 * s), Vector3(w, 0.2, 0.16), WOOD_D)
		for e in [-1.0, 1.0]: # cross braces
			_kit.box(Vector3(w * 0.33 * e, 1.9, d / 2 * s), Vector3(0.18, 1.9, 0.14), WOOD_D, Basis(Vector3.BACK, 0.6 * e))
			_kit.glow = true
			_kit.box(Vector3(w * 0.27 * e, h - 0.1 if big else 3.35, d / 2 * s), Vector3(0.8, 0.8, 0.12), Color("ffc766"))
			_kit.glow = false
			_kit.box(Vector3(w * 0.27 * e, h - 0.1 if big else 3.35, d / 2 * s), Vector3(0.08, 0.85, 0.2), WOOD_D)
	_kit.box(Vector3(0, 1.7, d / 2 + 0.05), Vector3(1.3, 2.3, 0.18), WOOD)
	_kit.ball(Vector3(0.4, 1.7, d / 2 + 0.17), Vector3.ONE * 0.08, Palette.GOLD, 12, 8)
	_roof(Vector3(0, 0.6 + h, 0), w + 1.2, d + 1.6, 3.2, roof)
	_kit.box(Vector3(w * 0.3, h + 2.6, -0.9), Vector3(0.8, 2.6, 0.8), STONE)
	_block(x, z, 4.3, h)


func _tower(x: float, z: float, r: float, h: float, roof: bool) -> void:
	_at(x, z, 0.0, 0.6)
	_kit.tube(Vector3.ZERO, Vector3(0, h, 0), r, r * 0.86, STONE, 32)
	_kit.tube(Vector3(0, h - 0.4, 0), Vector3(0, h + 0.5, 0), r * 1.05, r * 1.08, STONE_D, 32)
	for i in 9:
		var a := TAU * i / 9.0
		_kit.box(Vector3(cos(a) * r, h + 0.9, sin(a) * r), Vector3(0.9, 0.9, 0.9), STONE_D, Basis(Vector3.UP, -a))
	for i in 20: # loose stones that break up the wall
		var a := _rng.randf() * TAU
		var y := _rng.randf_range(0.8, h - 1.0)
		var rr := lerpf(r, r * 0.86, y / h)
		_kit.box(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.18, 0.35, 0.8), STONE.darkened(_rng.randf_range(0.05, 0.25)), Basis(Vector3.UP, -a))
	if roof:
		_kit.tube(Vector3(0, h + 0.6, 0), Vector3(0, h + 6.0, 0), r * 1.0, 0.0, ROOFS[1], 32)
		_kit.tube(Vector3(0, h + 5.8, 0), Vector3(0, h + 7.4, 0), 0.06, 0.05, WOOD_D, 12)
		_kit.plate(PackedVector2Array([Vector2(0, 0), Vector2(1.6, 0.35), Vector2(0, 0.8)]), 0.05, ROOFS[0], Transform3D(Basis.IDENTITY, Vector3(0, h + 6.5, 0)))
	_block(x, z, r + 0.1, h)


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


func _stall(x: float, z: float, yaw: float, color: Color) -> void:
	_at(x, z, yaw, 0.1)
	_kit.box(Vector3(0, 0.6, 0), Vector3(3.0, 1.0, 1.1), WOOD)
	_kit.box(Vector3(0, 1.13, 0), Vector3(3.2, 0.1, 1.3), WOOD_D)
	for s in [-1.0, 1.0]:
		for e in [-1.0, 1.0]:
			_kit.tube(Vector3(1.5 * s, 0, 0.8 * e), Vector3(1.5 * s, 2.5 + 0.2 * e, 0.8 * e), 0.06, 0.06, WOOD_D, 12)
	for i in 6: # striped awning
		_kit.box(Vector3(-1.45 + i * 0.58, 2.55, 0), Vector3(0.58, 0.07, 2.2), color if i % 2 else Palette.BONE.darkened(0.05), Basis(Vector3.RIGHT, -0.13))
	for i in 5:
		_kit.ball(Vector3(-1.1 + i * 0.55, 1.3, 0.1), Vector3.ONE * 0.17, [Palette.RED, Palette.GOLD, Palette.GREEN][i % 3], 14, 9)
	_block(x, z, 1.7, 2.4)


## Remembers one more copy of a model from models/.
func _copy(what: String, x: float, z: float, s: float, sink := 0.0) -> void:
	if not _copies.has(what):
		_copies[what] = [] as Array[Transform3D]
	var size := Vector3(s, s * _rng.randf_range(0.9, 1.1), s)
	_copies[what].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(size), Vector3(x, ground(x, z) - sink, z)))


func _tree(x: float, z: float, s: float) -> void:
	_copy("tree_%d" % (_rng.randi() % 3), x, z, s)
	_block(x, z, 0.55 * s, 4.0)


func _rock(x: float, z: float, s: float) -> void:
	_copy("rock_%d" % (_rng.randi() % 2), x, z, s, 0.1)
	_block(x, z, 0.95 * s, s)


func _banner(x: float, z: float, a: float, color: Color) -> void:
	_at(x, z, -a + PI / 2.0)
	_kit.tube(Vector3.ZERO, Vector3(0, 5.2, 0), 0.09, 0.07, WOOD_D, 12)
	_kit.tube(Vector3(-0.75, 4.9, 0), Vector3(0.75, 4.9, 0), 0.05, 0.05, WOOD_D, 12)
	_kit.plate(PackedVector2Array([Vector2(-0.65, 4.85), Vector2(0.65, 4.85), Vector2(0.65, 2.4), Vector2(0, 2.9), Vector2(-0.65, 2.4)]), 0.05, color, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.1)))
	_kit.ball(Vector3(0, 4.0, 0.14), Vector3(0.3, 0.3, 0.05), Palette.GOLD, 16, 10)
	_block(x, z, 0.2, 4.0)


func _castle() -> void:
	_at(70, 158, 0.42, 3.0)
	for t in [[-24, 0, 6, 28], [24, 0, 6, 28], [-10, 6, 5, 38], [10, 6, 5, 34], [0, 16, 8, 48]]:
		_kit.tube(Vector3(t[0], 0, t[1]), Vector3(t[0], t[3], t[1]), t[2], t[2] * 0.92, STONE, 32)
		_kit.tube(Vector3(t[0], t[3] - 1.5, t[1]), Vector3(t[0], t[3] + 1.0, t[1]), t[2] * 1.1, t[2] * 1.15, STONE_D, 32)
		_kit.tube(Vector3(t[0], t[3] + 1.0, t[1]), Vector3(t[0], t[3] + t[2] * 2.6, t[1]), t[2] * 1.15, 0.0, ROOFS[1], 32)
		for i in 3:
			_kit.box(Vector3(t[0], t[3] * (0.45 + 0.17 * i), t[1] - t[2]), Vector3(1.0, 2.0, 0.6), Color("2b2734"))
	_kit.box(Vector3(0, 9, 0), Vector3(48, 18, 4), STONE)
	for i in 13:
		_kit.box(Vector3(-24 + i * 4.0, 19, 0), Vector3(2.2, 2.2, 4.4), STONE_D)
	_kit.box(Vector3(0, 6, -2.2), Vector3(7, 12, 0.8), WOOD_D)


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
	for i in 420:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(121, 195)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if Vector2(p.x - 70, p.z - 150).length() < 38.0:
			continue
		_copy("pine", p.x, p.z, _rng.randf_range(0.8, 1.7))

	var tuft := MeshKit.new()
	for i in 5:
		var b := Basis(Vector3.UP, i * 1.9) * Basis(Vector3.RIGHT, 0.12 + 0.05 * i)
		var h := 0.3 + 0.07 * (i % 3) + 0.03 * i
		var w := 0.035
		tuft.plate(PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.9 + 0.02, h * 0.55), Vector2(0.07, h), Vector2(-w * 0.5 + 0.02, h * 0.6)]), 0.004, Color("7c9a45") if i % 2 else Color("658a3c"), Transform3D(b, b * Vector3(0.09, 0, 0)))
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = _cel.shader
	grass_mat.set_shader_parameter("wind", 0.18)
	_multi(tuft.commit(), _spots(9000, 1.6), grass_mat, false)
	for c in [Palette.GOLD.lerp(Palette.BONE, 0.3), Palette.RED.lerp(Palette.BONE, 0.5), Palette.BONE]:
		var flower := MeshKit.new()
		flower.tube(Vector3.ZERO, Vector3(0, 0.34, 0), 0.015, 0.012, Palette.MOSS, 4, false)
		for i in 5:
			var d := Basis(Vector3.UP, TAU * i / 5.0) * Vector3(0.055, 0, 0)
			flower.ball(Vector3(0, 0.345, 0) + d, Vector3(0.04, 0.012, 0.04), c, 8, 5)
		flower.ball(Vector3(0, 0.355, 0), Vector3(0.028, 0.02, 0.028), Palette.GOLD.darkened(0.15), 8, 5)
		_multi(flower.commit(), _spots(260, 1.3), grass_mat, false)


func _spots(n: int, size: float) -> Array[Transform3D]:
	var list: Array[Transform3D] = []
	for i in n:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 112.0
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if r < 15.0 or minf(absf(p.x), absf(p.z)) < 5.0 + _rng.randf() * 3.0:
			continue
		p.y = ground(p.x, p.z)
		list.append(Transform3D(Basis(Vector3.UP, a * 5.0).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.3) * size), p))
	return list


func _multi(mesh: Mesh, list: Array[Transform3D], mat: Material, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Pushes a circle of radius r out of every obstacle and back inside the arena.
func collide(p: Vector3, r: float) -> Vector3:
	for o in obstacles:
		var d := Vector2(p.x - o.x, p.z - o.y)
		var l := d.length()
		if l < o.z + r and l > 0.001 and p.y < ground(o.x, o.y) + o.w:
			d *= (o.z + r) / l
			p.x = o.x + d.x
			p.z = o.y + d.y
	var e := Vector2(p.x, p.z)
	if e.length() > RADIUS:
		e = e.normalized() * RADIUS
		p.x = e.x
		p.z = e.y
	return p


## True if a point is inside the scenery or underground.
func solid(p: Vector3) -> bool:
	if p.y < ground(p.x, p.z):
		return true
	for o in obstacles:
		if Vector2(p.x - o.x, p.z - o.y).length_squared() < o.z * o.z and p.y < ground(o.x, o.y) + o.w:
			return true
	return false
