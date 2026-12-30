class_name Fx
extends Node3D
## Pooled cartoon effects: blasts, ground rings, lightning, sword trails.

const POOL := 90

var _mats: Array[ShaderMaterial] = []
var _free: Array[MeshInstance3D] = []
var _live: Array = [] # [node, time, duration, from scale, to scale]
var _ball: Mesh
var _ring: Mesh
var _bolt: Array[Mesh] = []


func _ready() -> void:
	for i in 4:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fx.gdshader")
		m.set_shader_parameter("kind", i)
		_mats.append(m)
	_ball = MeshKit.new().ball(Vector3.ZERO, Vector3.ONE, Color.WHITE, 18, 12).commit()
	_ring = MeshKit.new().disc(40).commit()
	for v in 3: # jagged unit bolts along -Z
		var k := MeshKit.new()
		var p := Vector3.ZERO
		for i in 9:
			var q := Vector3(randf_range(-1, 1) * 0.6, randf_range(-1, 1) * 0.6, -(i + 1) / 9.0) if i < 8 else Vector3(0, 0, -1)
			k.tube(p, q, 0.16, 0.12, Color.WHITE, 4, false)
			p = q
		_bolt.append(k.commit())
	for i in POOL:
		var n := MeshInstance3D.new()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		_free.append(n)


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
	_show(mesh, 2, t, Vector3.ONE * size, Vector3.ONE * size, 0.24, Color("ffffff"), color)
