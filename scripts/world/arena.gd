class_name Arena
extends Node3D
## A place to fight in. The base holds the ground, the collisions shared by the player and the horde,
## and props common to several places; each script in places/ lays out one of them.

enum {VILLAGE, CEMETERY, SEWER, CITY}
const PLACES := [
	{name = "Le village", script = "village", radius = 112.0, hills = Vector2(1, 26)},
	{name = "Le cimetière", script = "cemetery", radius = 104.0, hills = Vector2(1, 26)},
	{name = "Les égouts", script = "sewer", radius = 88.0, hills = Vector2(0, 0)},
	{name = "La grande ville", script = "city", radius = 108.0, hills = Vector2(0, 26)},
]

const STONE := Color("8f8a8c") # the scenery stays muted: colour is for what moves
const STONE_D := Color("6d6870")
const WOOD := Palette.WOOD
const WOOD_D := Color("4d3429")
const PLASTER := Color("d9cba8")
const ROOFS := [Color("a84a38"), Color("4c6b80"), Color("a5713a"), Color("6b5273")]
const CELL := 8.0

static var hills := Vector2(1, 26) # height of the rolling ground, height of the rim

var place := VILLAGE
var radius := 112.0
## Rounded boxes, two vectors each: x, z, rounding, height; half sizes, cosine and sine of the yaw.
## A circle is a box without size.
var obstacles := PackedVector4Array()

var _near := {} # cell of the map -> obstacles around it
var _kit := MeshKit.new()
var _cel: ShaderMaterial
var _ground_mat := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
var _copies := {} # model name -> transforms
var _stamps := {} # mesh -> transforms


static func create(which: int) -> Arena:
	var a: Arena = load("res://scripts/world/places/%s.gd" % PLACES[which].script).new()
	a.place = which
	a.radius = PLACES[which].radius
	hills = PLACES[which].hills
	RenderingServer.global_shader_parameter_set("hills", hills)
	return a


## Same formula as shaders/terrain.gdshaderinc and shaders/horde_common.glslinc.
static func ground(x: float, z: float) -> float:
	var h := 1.1 * sin(x * 0.045 + 1.3) * cos(z * 0.052) + 0.3 * sin(x * 0.11 + z * 0.07)
	return h * hills.x + smoothstep(112.0, 180.0, sqrt(x * x + z * z)) * hills.y


func _ready() -> void:
	_rng.seed = 1431 + place
	_cel = ShaderMaterial.new()
	_cel.shader = preload("res://shaders/cel.gdshader")
	_terrain()
	_build()
	if not _kit.verts.is_empty():
		_mesh(_kit.commit(), _cel, true)
	for what in _copies:
		_multi(load("res://models/%s.res" % what), _copies[what], _cel, what != "pine")
	for mesh in _stamps:
		_multi(mesh, _stamps[mesh], _cel, true)
	_ground_mat.set_shader_parameter("contact", _contact())
	_ground_mat.set_shader_parameter("place", place)
	for i in obstacles.size() / 2:
		var o := obstacles[i * 2]
		var r := Vector2(obstacles[i * 2 + 1].x, obstacles[i * 2 + 1].y).length() + o.z + 0.6
		for cx in range(floori((o.x - r) / CELL), floori((o.x + r) / CELL) + 1):
			for cz in range(floori((o.y - r) / CELL), floori((o.y + r) / CELL) + 1):
				var c := Vector2i(cx, cz)
				if not _near.has(c):
					_near[c] = PackedInt32Array()
				_near[c].append(i)


## Fills the place: props into _kit, copies of models, stamps, lamps and obstacles.
func _build() -> void:
	pass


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
	for k in obstacles.size() / 2:
		var o := obstacles[k * 2]
		var half := Vector2(obstacles[k * 2 + 1].x, obstacles[k * 2 + 1].y).length()
		var spread := 0.5 + minf(o.z + half, 2.0) * 0.6
		var c := (Vector2(o.x, o.y) / SPAN + Vector2(0.5, 0.5)) * N
		var r := ceili((half + o.z + spread) / SPAN * N)
		for j in range(maxi(int(c.y) - r, 0), mini(int(c.y) + r + 1, N)):
			for i in range(maxi(int(c.x) - r, 0), mini(int(c.x) + r + 1, N)):
				var d := _distance(k, (i + 0.5) * SPAN / N - SPAN * 0.5, (j + 0.5) * SPAN / N - SPAN * 0.5).z
				if d < spread:
					var v := 0.38 + 0.62 * smoothstep(-o.z * 0.25, spread, d)
					data[j * N + i] = mini(data[j * N + i], int(v * 255.0))
	return ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_L8, data))


func _at(x: float, z: float, yaw := 0.0, sink := 0.0) -> void:
	_kit.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, ground(x, z) - sink, z))


func _block(x: float, z: float, r: float, h: float) -> void:
	obstacles.append_array([Vector4(x, z, r, h), Vector4(0, 0, 1, 0)])


## A box of half sizes hx and hz, turned by yaw.
func _wall(x: float, z: float, hx: float, hz: float, yaw: float, h: float, round_ := 0.15) -> void:
	obstacles.append_array([Vector4(x, z, round_, h), Vector4(hx - round_, hz - round_, cos(yaw), sin(yaw))])


## One more copy of a mesh made for this place.
func _stamp(mesh: Mesh, x: float, z: float, yaw := 0.0, sink := 0.0, s := 1.0) -> void:
	if not _stamps.has(mesh):
		_stamps[mesh] = [] as Array[Transform3D]
	_stamps[mesh].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, ground(x, z) - sink, z)))


## A warm light without shadow.
func _lamp(p: Vector3, color := Color("ffb45e"), reach := 13.0, energy := 2.2) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.3
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 25.0
	add_child(l)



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
	_wall(x, z, w / 2 + 0.3, d / 2 + 0.3, yaw, h)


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
	_wall(x, z, 1.7, 0.95, yaw, 2.4)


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




## Builds a mesh apart, to be stamped many times.
func _model(build: Callable) -> Mesh:
	var keep := _kit
	_kit = MeshKit.new()
	build.call()
	var mesh := _kit.commit()
	_kit = keep
	return mesh


## A forest on the hills, open around `gap`.
func _pines(gap := Vector2.INF) -> void:
	for i in 420:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(121, 195)
		var p := Vector2(cos(a) * r, sin(a) * r)
		if p.distance_to(gap) > 38.0:
			_copy("pine", p.x, p.y, _rng.randf_range(0.8, 1.7))


func _grass(n: int, size: float, colors := [Color("7c9a45"), Color("658a3c")]) -> ShaderMaterial:
	var tuft := MeshKit.new()
	for i in 5:
		var b := Basis(Vector3.UP, i * 1.9) * Basis(Vector3.RIGHT, 0.12 + 0.05 * i)
		var h := 0.3 + 0.07 * (i % 3) + 0.03 * i
		var w := 0.035
		tuft.plate(PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.9 + 0.02, h * 0.55), Vector2(0.07, h), Vector2(-w * 0.5 + 0.02, h * 0.6)]), 0.004, colors[i % 2], Transform3D(b, b * Vector3(0.09, 0, 0)))
	var mat := ShaderMaterial.new()
	mat.shader = _cel.shader
	mat.set_shader_parameter("wind", 0.18)
	_multi(tuft.commit(), _spots(n, size), mat, false)
	return mat


## A lantern on a post.
func _lantern(x: float, z: float, yaw := 0.0, color := Color("ffb45e")) -> void:
	_at(x, z, yaw)
	_kit.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.24, 0), Vector2(0.22, 0.2), Vector2(0.09, 0.32), Vector2(0.07, 3.1), Vector2(0.1, 3.2)]), Palette.INK.lightened(0.12), 12)
	_kit.pipe([Vector3(0, 3.1, 0), Vector3(0, 3.5, 0.1), Vector3(0, 3.55, 0.5), Vector3(0, 3.4, 0.65)], [0.05, 0.05, 0.04, 0.035], Palette.INK.lightened(0.12), 8)
	_kit.glow = true
	_kit.box(Vector3(0, 3.05, 0.65), Vector3(0.24, 0.36, 0.24), color)
	_kit.glow = false
	_kit.box(Vector3(0, 2.83, 0.65), Vector3(0.36, 0.07, 0.36), Palette.INK.lightened(0.12))
	_kit.tube(Vector3(0, 3.24, 0.65), Vector3(0, 3.45, 0.65), 0.27, 0.03, Palette.INK.lightened(0.12), 8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_kit.box(Vector3(0.13 * sx, 3.04, 0.65 + 0.13 * sz), Vector3(0.03, 0.4, 0.03), Palette.INK.lightened(0.12))
	_lamp(_kit.xf * Vector3(0, 2.9, 0.9), color)
	_block(x, z, 0.22, 3.4)


func _barrel(x: float, z: float, s := 1.0) -> void:
	_at(x, z, _rng.randf() * TAU)
	_kit.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.36 * s, 0), Vector2(0.45 * s, 0.35 * s), Vector2(0.46 * s, 0.6 * s), Vector2(0.37 * s, 1.0 * s), Vector2(0.32 * s, 1.0 * s), Vector2(0.32 * s, 0.94 * s), Vector2(0, 0.94 * s)]), WOOD, 16)
	_kit.metal = true
	for y in [0.18, 0.78]:
		_kit.lathe(Vector3(0, y * s, 0), Vector3.UP, PackedVector2Array([Vector2(0.4 * s, 0), Vector2(0.455 * s, 0.0), Vector2(0.455 * s, 0.09 * s), Vector2(0.4 * s, 0.09 * s)]), Palette.STEEL.darkened(0.2), 16)
	_kit.metal = false
	_block(x, z, 0.45 * s, 1.0 * s)


func _castle(x: float, z: float, yaw: float) -> void:
	_at(x, z, yaw, 3.0)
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


## Signed distance from obstacle `i` to a point, and the way out: (x, z, distance).
func _distance(i: int, x: float, z: float) -> Vector3:
	var a := obstacles[i * 2]
	var b := obstacles[i * 2 + 1]
	var lx := (x - a.x) * b.z - (z - a.y) * b.w
	var lz := (x - a.x) * b.w + (z - a.y) * b.z
	var qx := absf(lx) - b.x
	var qz := absf(lz) - b.y
	var nx := maxf(qx, 0.0)
	var nz := maxf(qz, 0.0)
	var out := sqrt(nx * nx + nz * nz)
	if out < 1e-4: # deep inside: leave by the nearest side
		if qx > qz:
			nx = 1.0
			nz = 0.0
		else:
			nx = 0.0
			nz = 1.0
	else:
		nx /= out
		nz /= out
	nx *= signf(lx)
	nz *= signf(lz)
	return Vector3(nx * b.z + nz * b.w, -nx * b.w + nz * b.z, out + minf(maxf(qx, qz), 0.0) - a.z)


## Pushes a circle of radius r out of every obstacle and back inside the arena.
func collide(p: Vector3, r: float) -> Vector3:
	for i in _near.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), []):
		var o := obstacles[i * 2]
		if p.y >= ground(o.x, o.y) + o.w:
			continue
		var d := _distance(i, p.x, p.z)
		if d.z < r:
			p.x += d.x * (r - d.z)
			p.z += d.y * (r - d.z)
	var e := Vector2(p.x, p.z)
	if e.length() > radius - 1.0:
		e = e.normalized() * (radius - 1.0)
		p.x = e.x
		p.z = e.y
	return p


## True if a point is inside the scenery or underground.
func solid(p: Vector3) -> bool:
	if p.y < ground(p.x, p.z):
		return true
	for i in _near.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), []):
		var o := obstacles[i * 2]
		if p.y < ground(o.x, o.y) + o.w and _distance(i, p.x, p.z).z < 0.0:
			return true
	return false
