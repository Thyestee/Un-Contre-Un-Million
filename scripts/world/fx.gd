class_name Fx
extends Node3D
## Pooled cartoon effects: fireballs, ground rings, lightning, sword arcs, sparks, dust, blood, halos
## with their light, and the preview of the techniques that are aimed at the ground.

const POOL := 170
const LAMPS := 10
const SPLATS := 260
const SPLAT_LIFE := 30.0
# Heart, edge and halo of each kind of magic.
const C_FIRE := [Color("ffe9a0"), Color("ff5a1f"), Color("ff7a2a")]
const C_SPARK := [Color("fffbe0"), Color("ffd23e"), Color("ffcf4a")]
const C_COLD := [Color("ffffff"), Color("7fd6ff"), Color("8fdcff")]
const C_SOUL := [Color("eadcff"), Color("8a5af0"), Color("a87cff")]
const C_GAS := [Color("d6ff9a"), Color("6fb63a"), Color("8fe04a")]
const MAX_BITS := 500

var _mats: Array[ShaderMaterial] = []
var _free: Array[MeshInstance3D] = []
var _live: Array = [] # [node, time, duration, from scale, to scale, transform]
var _ball: Mesh
var _ring: Mesh
var _needle: Mesh
var _ribbon: ArrayMesh
var _bolt: Array[Mesh] = []
var _bits := [[], [], []] # sparks, dust, blood: [position, velocity, age, life, size, colour]
var _bit_mm: Array[MultiMesh] = []
var _trails := {}
var _preview: MeshInstance3D
var _quad := QuadMesh.new()
var _lamps: Array = [] # [light, energy, time left, duration]
var _movers := [] # [node, from, to, age, duration]
var _splats := MultiMesh.new()
var _splat_mat: ShaderMaterial
var _splat := 0
var _clock := 0.0
var _bleeds := 0
var _ray: MeshInstance3D
var _ray_ends := [] # halo and light at both ends of the ray
var _ray_t := 0.0


func _ready() -> void:
	for i in 4:
		_mats.append(_mat(preload("res://shaders/fx.gdshader"), {kind = i}))
	_mats.append(_mat(preload("res://shaders/halo.gdshader"), {}))
	_quad.size = Vector2(2, 2)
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
	for i in LAMPS:
		_lamps.append([_lamp(Color.WHITE), 0.0, 0.0, 1.0])
	_ready_ray()
	_splats.transform_format = MultiMesh.TRANSFORM_3D
	_splats.use_colors = true
	_splats.use_custom_data = true
	_splats.mesh = Horde._quad()
	_splats.instance_count = SPLATS
	_splat_mat = _mat(preload("res://shaders/splat.gdshader"), {life = SPLAT_LIFE})
	_multi(_splats, _splat_mat)
	clean()
	var quad := _quad
	for i in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = MAX_BITS
		mm.visible_instance_count = 0
		_bit_mm.append(mm)
		_multi(mm, _mat(preload("res://shaders/particle.gdshader"), {kind = i}))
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


func _lamp(color: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_attenuation = 1.2
	l.visible = false
	add_child(l)
	return l


## Washes the blood off the ground.
func clean() -> void:
	for i in SPLATS:
		_splats.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -900, 0)))
		_splats.set_instance_custom_data(i, Color(-1000, 0, 0))


func _process(delta: float) -> void:
	_clock += delta
	_bleeds = 0
	_splat_mat.set_shader_parameter("now", _clock)
	for l in _lamps:
		if l[2] > 0.0:
			l[2] -= delta
			l[0].visible = l[2] > 0.0
			l[0].light_energy = l[1] * maxf(l[2] / l[3], 0.0)
	for i in range(_movers.size() - 1, -1, -1):
		var m: Array = _movers[i]
		m[3] += delta
		if m[3] >= m[4]:
			m[0].queue_free()
			_movers.remove_at(i)
			continue
		m[0].position = (m[1] as Vector3).lerp(m[2], m[3] / m[4])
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


## Soft glow around a spell, and the light it throws on what is near. `light` is relative to `strength`.
func halo(p: Vector3, r: float, color: Color, strength := 1.0, dur := 0.35, light := 1.0) -> void:
	_show(_quad, 4, Transform3D(Basis.IDENTITY, p), Vector3.ONE * r * 0.75, Vector3.ONE * r, dur, Color(color, strength), color)
	if light <= 0.0 or strength < 0.15:
		return
	var best: Array = _lamps[0]
	for l in _lamps:
		if l[1] * l[2] < best[1] * best[2] or l[2] <= 0.0:
			best = l
	if best[2] > 0.0 and best[1] * best[2] / best[3] > strength * light * 3.0:
		return
	best[0].position = p + Vector3(0, 0.6, 0)
	best[0].light_color = color
	best[0].omni_range = clampf(r * 2.6, 3.0, 22.0)
	best[1] = strength * light * 3.4
	best[2] = dur
	best[3] = dur
	best[0].light_energy = best[1]
	best[0].visible = true


## Halo and light to hang on something that flies.
func lantern(color: Color, r: float, light := true) -> Node3D:
	var n := MeshInstance3D.new()
	n.mesh = _quad
	n.material_override = _mats[4]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3.ONE * r
	n.set_instance_shader_parameter("col_a", Color(color, 0.85))
	n.set_instance_shader_parameter("t", 0.0)
	if light:
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 2.2
		l.omni_range = 7.0 / r # the scale of the halo applies
		n.add_child(l)
	return n


## `shine`: strength of the halo.
func blast(p: Vector3, r: float, ca: Color = C_FIRE[0], cb: Color = C_FIRE[1], dur := 0.45, shine := 1.0) -> void:
	halo(p, r * 1.75, cb.lerp(ca, 0.2), 0.75 * shine, dur * 1.1)
	_show(_ball, 0, Transform3D(Basis(Vector3.UP, randf() * TAU), p), Vector3.ONE * r * 0.35, Vector3.ONE * r, dur, ca, cb)


func ring(p: Vector3, r: float, ca := Color("fff3c4"), cb := Color("d9a45a"), dur := 0.5) -> void:
	var q := Vector3(p.x, Arena.ground(p.x, p.z) + 0.25, p.z)
	var n := Vector3(Arena.ground(p.x - 1, p.z) - Arena.ground(p.x + 1, p.z), 2.0, Arena.ground(p.x, p.z - 1) - Arena.ground(p.x, p.z + 1)).normalized()
	var side := n.cross(Vector3.BACK).normalized()
	_show(_ring, 1, Transform3D(Basis(side, n, side.cross(n)), q), Vector3.ONE * r * 0.2, Vector3.ONE * r, dur, ca, cb)


func bolt(a: Vector3, b: Vector3, color: Color = C_SPARK[1], width := 1.0) -> void:
	var l := a.distance_to(b)
	if l < 0.1:
		return
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT
	var t := Transform3D(Basis.looking_at(b - a, up), a)
	_show(_bolt[randi() % 3], 3, t, Vector3(width, width, l), Vector3(width * 0.3, width * 0.3, l), 0.18, color, color)


func strike(p: Vector3, r: float) -> void:
	bolt(p + Vector3(randf_range(-4, 4), 24, randf_range(-4, 4)), p, C_SPARK[1], 1.8)
	ring(p, r, C_SPARK[0], C_SPARK[1], 0.35)
	blast(p, r * 0.5, C_SPARK[0], C_SPARK[1], 0.25, 0.0)
	halo(p + Vector3(0, 0.8, 0), r * 1.25, C_SPARK[2], 0.85, 0.3)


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
	halo(from + dir * reach * randf_range(0.15, 0.6), reach * 0.22, C_COLD[2], 0.16, 0.25, 0.0)
	halo(from + dir * 0.3, 0.45, C_COLD[2], 0.2, 0.2, 2.0)


## A gust of a snowstorm turning around `p`.
func snow(p: Vector3, r: float) -> void:
	for i in 7:
		var a := randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		var far := r * sqrt(randf_range(0.08, 1.0))
		_bit(1, p + o * far + Vector3(0, randf_range(0.2, 2.6), 0), o.cross(Vector3.UP) * randf_range(6.0, 11.0) - o * 1.5, randf_range(0.45, 0.7), randf_range(0.7, 1.3), Color(Palette.CYAN.lightened(randf_range(0.5, 0.95)), 0.5))
	for i in 12:
		var a := randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		_bit(0, p + o * r * sqrt(randf()) + Vector3(0, randf_range(0.6, 4.5), 0), o.cross(Vector3.UP) * randf_range(9.0, 15.0) + Vector3(0, -3.0, 0), 0.4, randf_range(0.03, 0.05), Color.WHITE)


## Embers thrown up by a big fire.
func embers(p: Vector3, r: float) -> void:
	for i in 34:
		var a := randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		_bit(0, p + o * r * randf() * 0.6 + Vector3(0, 0.3, 0), o * r * randf_range(0.3, 1.2) + Vector3(0, randf_range(5, 13), 0), randf_range(0.5, 1.1), randf_range(0.03, 0.06), C_FIRE[2].lerp(C_FIRE[0], randf()))


# --- Blood ---------------------------------------------------------------------------

## Drops flying off a body, and a stain where they land. Skeletons lose splinters of bone.
func bleed(p: Vector3, dir: Vector3, cls: int, amount: float) -> void:
	if _bleeds >= 9:
		return
	_bleeds += 1
	var race: int = Bestiary.LIST[cls].race
	var color: Color = Palette.BLOOD[race]
	var size: float = Bestiary.LIST[cls].height / 1.9
	var at := p - Vector3(0, 0.5 * size, 0)
	for i in int(3 + 7 * amount):
		var v := (dir * randf_range(0.6, 1.6) + Vector3(randf_range(-0.8, 0.8), randf_range(0.1, 1.3), randf_range(-0.8, 0.8))) * randf_range(1.6, 4.6)
		_bit(2, at, v, randf_range(0.35, 0.7), randf_range(0.022, 0.055) * (0.7 + 0.5 * amount) * minf(size, 1.6), color.lightened(randf() * 0.12))
	if race == 3 or randf() > 0.2 + amount * 0.4:
		return
	var q := at + (dir * Vector3(1, 0, 1) * randf_range(0.3, 1.6) + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))) * size
	var r := randf_range(0.35, 0.7) * (0.6 + 0.7 * amount) * minf(size, 1.7)
	_splats.set_instance_transform(_splat, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(r, 1, r)), Vector3(q.x, 0, q.z)))
	_splats.set_instance_color(_splat, color.srgb_to_linear())
	_splats.set_instance_custom_data(_splat, Color(_clock, randf(), 0, 0))
	_splat = (_splat + 1) % SPLATS


# --- The ray ---------------------------------------------------------------------------

func _ready_ray() -> void:
	var st := SurfaceTool.new() # a strip along -Z that turns to the camera
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	for i in N:
		for q in [[-1, i], [1, i], [1, i + 1], [-1, i], [1, i + 1], [-1, i + 1]]:
			st.add_vertex(Vector3(q[0], 0, -float(q[1]) / N))
	_ray = _node(st.commit(), _mat(preload("res://shaders/ray.gdshader"), {color = C_SPARK[1], halo = C_SPARK[2]}))
	_ray.extra_cull_margin = 60.0
	_ray.visible = false
	for i in 2:
		var l := lantern(C_SPARK[2], 1.0)
		l.visible = false
		add_child(l)
		_ray_ends.append(l)


## The continuous ray of the staff of lightning, called every frame.
func beam(on: bool, a: Vector3, b: Vector3, width: float, delta: float) -> void:
	_ray.visible = on
	for l in _ray_ends:
		l.visible = on
	if not on:
		return
	var l := maxf(a.distance_to(b), 0.2)
	var dir := (b - a) / l
	_ray.transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, l)), a)
	_ray.material_override.set_shader_parameter("reach", l)
	_ray.material_override.set_shader_parameter("width", width)
	var flicker := randf_range(0.8, 1.15)
	_ray_ends[0].position = a
	_ray_ends[0].scale = Vector3.ONE * 0.42 * flicker
	_ray_ends[1].position = b - dir * 0.2
	_ray_ends[1].scale = Vector3.ONE * 1.6 * flicker * sqrt(width)
	for k in 2:
		var light: OmniLight3D = _ray_ends[k].get_child(0)
		light.light_energy = 1.3 * flicker
		light.omni_range = 9.0
	_ray_t -= delta
	if _ray_t <= 0.0: # stray arcs down to the ground, sparks where it ends
		_ray_t = randf_range(0.05, 0.11)
		var p := a + dir * l * randf_range(0.15, 0.95)
		var q := p + Vector3(randf_range(-2.4, 2.4), 0, randf_range(-2.4, 2.4))
		q.y = Arena.ground(q.x, q.z)
		if p.distance_to(q) < 4.5:
			bolt(p, q, C_SPARK[1], 0.28)
		sparks(b - dir * 0.2, -dir, 3, C_SPARK[1])


## A burning rock that falls from the sky.
func comet(a: Vector3, b: Vector3, dur: float, r: float) -> void:
	var n := _node(_ball, _mats[0])
	n.scale = Vector3.ONE * r
	n.position = a
	n.set_instance_shader_parameter("col_a", C_FIRE[0])
	n.set_instance_shader_parameter("col_b", C_FIRE[1])
	n.set_instance_shader_parameter("t", 0.12)
	n.add_child(lantern(C_FIRE[2], 2.6))
	var tail := trail(C_FIRE[2], 0.95)
	tail.scale.z = 11.0
	tail.basis = Basis.looking_at(b - a, Vector3.UP) * tail.basis
	n.add_child(tail)
	_movers.append([n, a, b, 0.0, dur])

func level_up(p: Vector3) -> void:
	for i in 3:
		ring(p, 2.5 + i * 2.0, Palette.BONE, Palette.GOLD, 0.6 + i * 0.12)
	for i in 50:
		var a := randf() * TAU
		_bit(0, p + Vector3(cos(a) * 1.6, 0.1, sin(a) * 1.6), Vector3(cos(a) * 1.5, randf_range(4, 10), sin(a) * 1.5), randf_range(0.5, 1.0), 0.04, Palette.GOLD)


func _update_bits(delta: float) -> void:
	for kind in 3:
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
			if kind != 1:
				b[1].y -= (14.0 if kind == 0 else 17.0) * delta
			else:
				b[1] *= exp(-4.0 * delta)
			b[0] += b[1] * delta
			var s: float = b[4] * (1.0 - t * 0.6 if kind != 1 else 0.5 + t * 1.2)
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
