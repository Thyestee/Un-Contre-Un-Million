class_name Fx
extends Node3D
## Pooled cartoon effects: fireballs, ground rings, lightning, sword arcs, sparks, dust, and the
## preview of the techniques that are aimed at the ground.

const POOL := 110
const MAX_BITS := 500

var _mats: Array[ShaderMaterial] = []
var _free: Array[MeshInstance3D] = []
var _live: Array = [] # [node, time, duration, from scale, to scale, transform]
var _ball: Mesh
var _ring: Mesh
var _needle: Mesh
var _ribbon: ArrayMesh
var _bolt: Array[Mesh] = []
var _bits := [[], []] # sparks, dust: [position, velocity, age, life, size, colour]
var _bit_mm: Array[MultiMesh] = []
var _trails := {}
var _preview: MeshInstance3D


func _ready() -> void:
	for i in 4:
		_mats.append(_mat(preload("res://shaders/fx.gdshader"), {kind = i}))
	_ball = MeshKit.new().ball(Vector3.ZERO, Vector3.ONE, Color.WHITE, 26, 16).commit()
	_ring = MeshKit.new().disc(56).commit()
	_needle = MeshKit.new().pipe([Vector3.ZERO, Vector3(0, 0, -0.15), Vector3(0, 0, -0.75), Vector3(0, 0, -1)], [0.0, 0.7, 1.0, 0.0], Color.WHITE, 10).commit()
	for v in 3: # jagged unit bolts along -Z
		var k := MeshKit.new()
		var p := Vector3.ZERO
		for i in 11:
			var q := Vector3(randf_range(-1, 1) * 0.6, randf_range(-1, 1) * 0.6, -(i + 1) / 11.0) if i < 10 else Vector3(0, 0, -1)
			k.tube(p, q, 0.15, 0.11, Color.WHITE, 6, false)
			p = q
		_bolt.append(k.commit())
	for i in POOL:
		_free.append(_node(null, null))
		_free[-1].visible = false
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	for i in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = MAX_BITS
		mm.visible_instance_count = 0
		_bit_mm.append(mm)
		_multi(mm, _mat(preload("res://shaders/particle.gdshader"), {spark = i == 0}))
	var motes := MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.use_custom_data = true
	motes.mesh = quad
	motes.instance_count = 260
	for i in 260:
		motes.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf() * 26.0, randf() * 11.0, randf() * 26.0)))
		motes.set_instance_custom_data(i, Color(randf(), 0, 0))
	_multi(motes, _mat(preload("res://shaders/motes.gdshader"), {}))
	var grid := PlaneMesh.new()
	grid.size = Vector2(2, 2)
	grid.subdivide_width = 24
	grid.subdivide_depth = 24
	_preview = _node(grid, _mat(preload("res://shaders/preview.gdshader"), {}))
	_preview.visible = false
	# Two crossed ribbons along +Z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in [Vector3.RIGHT, Vector3.UP]:
		for q in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.add_vertex(axis * q[0] + Vector3(0, 0, q[1]))
	_ribbon = st.commit()


static func _mat(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m


func _node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _multi(mm: MultiMesh, mat: Material) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-300, -100, -300), Vector3(600, 300, 600))
	add_child(n)


func _show(mesh: Mesh, kind: int, t: Transform3D, a: Vector3, b: Vector3, dur: float, ca: Color, cb: Color) -> MeshInstance3D:
	if _free.is_empty():
		return null
	var n: MeshInstance3D = _free.pop_back()
	n.mesh = mesh
	n.material_override = _mats[kind]
	n.transform = t.scaled_local(a)
	n.set_instance_shader_parameter("col_a", ca)
	n.set_instance_shader_parameter("col_b", cb)
	n.set_instance_shader_parameter("t", 0.0)
	n.visible = true
	_live.append([n, 0.0, dur, a, b, t])
	return n


func _process(delta: float) -> void:
	_update_bits(delta)
	for i in range(_live.size() - 1, -1, -1):
		var e: Array = _live[i]
		e[1] += delta
		var t: float = e[1] / e[2]
		if t >= 1.0:
			e[0].visible = false
			_free.append(e[0])
			_live.remove_at(i)
			continue
		var ease_out := 1.0 - (1.0 - t) * (1.0 - t)
		e[0].transform = (e[5] as Transform3D).scaled_local((e[3] as Vector3).lerp(e[4], ease_out))
		e[0].set_instance_shader_parameter("t", t)


func blast(p: Vector3, r: float, ca := Color("ffe27a"), cb := Color("ff5a1f"), dur := 0.45) -> void:
	_show(_ball, 0, Transform3D(Basis(Vector3.UP, randf() * TAU), p), Vector3.ONE * r * 0.35, Vector3.ONE * r, dur, ca, cb)


func ring(p: Vector3, r: float, ca := Color("fff3c4"), cb := Color("d9a45a"), dur := 0.5) -> void:
	var q := Vector3(p.x, Arena.ground(p.x, p.z) + 0.25, p.z)
	var n := Vector3(Arena.ground(p.x - 1, p.z) - Arena.ground(p.x + 1, p.z), 2.0, Arena.ground(p.x, p.z - 1) - Arena.ground(p.x, p.z + 1)).normalized()
	var side := n.cross(Vector3.BACK).normalized()
	_show(_ring, 1, Transform3D(Basis(side, n, side.cross(n)), q), Vector3.ONE * r * 0.2, Vector3.ONE * r, dur, ca, cb)


func bolt(a: Vector3, b: Vector3, color := Color("9fe8ff"), width := 1.0) -> void:
	var l := a.distance_to(b)
	if l < 0.1:
		return
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT
	var t := Transform3D(Basis.looking_at(b - a, up), a)
	_show(_bolt[randi() % 3], 3, t, Vector3(width, width, l), Vector3(width * 0.3, width * 0.3, l), 0.18, color, color)


func strike(p: Vector3, r: float) -> void:
	bolt(p + Vector3(randf_range(-4, 4), 24, randf_range(-4, 4)), p, Color("d9f6ff"), 1.8)
	ring(p, r, Color("e8fbff"), Color("4fb4ff"), 0.35)
	blast(p, r * 0.5, Color("ffffff"), Color("5fc8ff"), 0.25)


## Arc mesh swept in front of the camera when a blade swings.
static func arc_mesh(half_angle: float, inner := 0.45) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	const N := 26
	for i in N + 1:
		var f := float(i) / N
		var a := lerpf(-half_angle, half_angle, f)
		for e in 2:
			var r := 1.0 if e else inner
			v.append(Vector3(sin(a) * r, 0, -cos(a) * r))
			uv.append(Vector2(f, float(e)))
		if i < N:
			idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func slash(t: Transform3D, mesh: Mesh, size: float, color: Color) -> void:
	_show(mesh, 2, t, Vector3.ONE * size, Vector3.ONE * size, 0.24, Palette.BONE.lightened(0.5), color)


# --- Sparks and dust ---------------------------------------------------------------

func _bit(kind: int, p: Vector3, v: Vector3, life: float, size: float, color: Color) -> void:
	if _bits[kind].size() < MAX_BITS:
		_bits[kind].append([p, v, 0.0, life, size, color])


## Streaks thrown forward by a blow.
func sparks(p: Vector3, dir: Vector3, n := 7, color := Palette.GOLD) -> void:
	for i in n:
		var v := (dir + Vector3(randf_range(-0.7, 0.7), randf_range(-0.15, 0.9), randf_range(-0.7, 0.7))) * randf_range(4.0, 11.0)
		_bit(0, p, v, randf_range(0.16, 0.34), randf_range(0.018, 0.035), color.lightened(randf() * 0.5))


func dust(p: Vector3, r: float) -> void:
	for i in 10 + int(r * 2.0):
		var a := randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		_bit(1, p + o * r * randf_range(0.2, 0.7) + Vector3(0, 0.25, 0), o * r * randf_range(0.5, 1.4) + Vector3(0, randf_range(0.4, 1.4), 0), randf_range(0.5, 0.9), randf_range(0.3, 0.6) * (0.6 + r * 0.12), Color(Palette.BONE.lerp(Palette.WOOD, randf_range(0.2, 0.45)), 0.4))


func frost(from: Vector3, dir: Vector3, reach: float) -> void:
	for i in 9:
		var d := (dir + Vector3(randf_range(-0.42, 0.42), randf_range(-0.25, 0.25), randf_range(-0.42, 0.42))).normalized()
		_bit(1, from + d * 0.5, d * reach * randf_range(1.6, 2.4), randf_range(0.3, 0.45), randf_range(0.35, 0.7), Color(Palette.CYAN.lightened(randf_range(0.2, 0.7)), 0.4))
	for i in 4:
		var d := (dir + Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.3), randf_range(-0.4, 0.4))).normalized()
		_bit(0, from + d * 0.6, d * reach * 2.6, 0.32, 0.03, Palette.CYAN.lightened(0.6))


func level_up(p: Vector3) -> void:
	for i in 3:
		ring(p, 2.5 + i * 2.0, Palette.BONE, Palette.GOLD, 0.6 + i * 0.12)
	for i in 50:
		var a := randf() * TAU
		_bit(0, p + Vector3(cos(a) * 1.6, 0.1, sin(a) * 1.6), Vector3(cos(a) * 1.5, randf_range(4, 10), sin(a) * 1.5), randf_range(0.5, 1.0), 0.04, Palette.GOLD)


func _update_bits(delta: float) -> void:
	for kind in 2:
		var list: Array = _bits[kind]
		var mm := _bit_mm[kind]
		var data := PackedFloat32Array()
		data.resize(MAX_BITS * 20)
		var n := 0
		for i in range(list.size() - 1, -1, -1):
			var b: Array = list[i]
			b[2] += delta
			var t: float = b[2] / b[3]
			if t >= 1.0:
				list[i] = list[-1]
				list.pop_back()
				continue
			if kind == 0:
				b[1].y -= 14.0 * delta
			else:
				b[1] *= exp(-4.0 * delta)
			b[0] += b[1] * delta
			var s: float = b[4] * (1.0 - t * 0.6 if kind == 0 else 0.5 + t * 1.2)
			var o := n * 20
			data[o] = s
			data[o + 5] = s
			data[o + 10] = s
			data[o + 3] = b[0].x
			data[o + 7] = b[0].y
			data[o + 11] = b[0].z
			var c: Color = b[5]
			data[o + 12] = c.r
			data[o + 13] = c.g
			data[o + 14] = c.b
			data[o + 15] = c.a * (1.0 - t * t)
			data[o + 16] = b[1].x * 0.035
			data[o + 17] = b[1].y * 0.035
			data[o + 18] = b[1].z * 0.035
			n += 1
		mm.visible_instance_count = n
		if n > 0:
			mm.buffer = data


# --- Streaks, trails, preview --------------------------------------------------------

func thrust(a: Vector3, b: Vector3, color: Color, dur := 0.16) -> void:
	var l := a.distance_to(b)
	if l < 0.1:
		return
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT
	_show(_needle, 3, Transform3D(Basis.looking_at(b - a, up), a), Vector3(0.09, 0.09, l * 0.6), Vector3(0.02, 0.02, l), dur, color, color)


## Ribbon to hang behind a projectile; the caller scales its Z to the length it has flown.
func trail(color: Color, width: float) -> MeshInstance3D:
	if not _trails.has(color):
		_trails[color] = _mat(preload("res://shaders/trail.gdshader"), {color = color})
	var n := MeshInstance3D.new()
	n.mesh = _ribbon
	n.material_override = _trails[color]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3(width, width, 0.01)
	return n


func preview(on: bool, p: Vector3, r: float, recharge: float) -> void:
	_preview.visible = on
	if on:
		_preview.position = p
		_preview.scale = Vector3(r, 1, r)
		var m: ShaderMaterial = _preview.material_override
		m.set_shader_parameter("radius", r)
		m.set_shader_parameter("recharge", recharge)
