class_name Horde
extends Node3D
## CPU side of the horde. The enemies themselves live on the GPU (see shaders/horde_*.glsl):
## each frame this uploads the player and the attacks, runs the compute passes, and reads back
## what happened a few frames later. Every enemy is an individual, nothing is counted twice.

signal player_hit(damage: float, flags: int, push: Vector2)
signal enemy_hit(pos: Vector3, damage: float, crit: int, cls: int) # crit: 1, or 2 for a supercritical hit
signal enemy_killed(pos: Vector3, cls: int)
signal effect(pos: Vector3, radius: float, kind: int)
signal shot_hit(slot: int, count: int)
signal killed(count: int)

const CLASSES := 14
const MAX_SHAPES := 64
const MAX_OBSTACLES := 640
const MAX_GAS := 512
const OUT_WORDS := 1064
const O_TARGET := 52
const O_SHAPE := 72
const O_CLAIM := 968
const O_NEAR_N := 1032
const O_NEAR_R := 1048
const NEAR_FAR := 24.0 # beyond this distance the light models are always used
const FAR := 0xffffffff
const SPREAD := 12 # cells the distances to the player travel per frame

var rd: RenderingDevice
var ok := false
var alive_cap := 4000

var total := 0
var total_killed := 0
var total_spawned := 0
var alive := 0
var near_dist := 1e9
var near_dir := Vector3.FORWARD # flat world direction to the nearest enemy
var exec := 0.0 # hits kill below this share of life
var frozen := 0.0 # hitstop: the horde stands still for this long
var harm := {race = [1.0, 1.0, 1.0, 1.0, 1.0], frozen = 1.0, burning = 1.0} # damage multipliers

var _slots := PackedInt32Array()
var _offsets := PackedInt32Array()
var _active := PackedInt32Array()
var _mm: Array[MultiMesh] = []
var _near_mm: Array[MultiMesh] = []
var _near_rid: Array[RID] = []
var _near_r := PackedFloat32Array()
var _near_cap := 64
var _gas_mm: MultiMesh
var _decals: MultiMesh
var _buf := {}
var _pipe := {}
var _shader := {}
var _set0 := {}
var _set1: Array[RID] = []
var _set1_gas: RID
var _shapes: Array = []
var _next_id := 1
var _frame := 0
var _epoch := 0
var _time := 10.0
var _remaining := PackedInt32Array()
var _targets := PackedInt32Array()
var _kills_seen := PackedInt32Array()
var _budget := 0.0
var _rate := 5.0
var _obstacles := 0
var _radius := 112.0
var _mult := Vector3.ONE


func setup(cap: int, arena: Arena) -> bool:
	alive_cap = cap
	_near_cap = clampi(roundi(sqrt(cap) * 1.3), 48, 144)
	rd = RenderingServer.get_rendering_device()
	if rd == null:
		return false
	var defs := PackedFloat32Array()
	var slots := 0
	for id in CLASSES:
		var d: Dictionary = Bestiary.LIST[id]
		@warning_ignore("integer_division")
		var n: int = maxi(128, cap / (14 if Bestiary.is_ogre(id) else 4))
		_slots.append(n)
		_offsets.append(slots)
		slots += n
		defs.append_array([d.hp, d.speed, d.radius, d.height, d.dmg, d.reach, d.windup, d.cd, 1.0, d.resist, d.aoe, d.tele])
	_active.resize(CLASSES)
	_remaining.resize(CLASSES)
	_targets.resize(CLASSES)
	_kills_seen.resize(CLASSES)
	_near_r.resize(CLASSES)
	_near_r.fill(12.0)

	_buf.params = rd.uniform_buffer_create(128)
	_buf.classes = _storage(defs.to_byte_array())
	_buf.enemies = rd.storage_buffer_create(slots * 96, _zeros(slots * 96))
	_buf.out = rd.storage_buffer_create(OUT_WORDS * 4, _zeros(OUT_WORDS * 4))
	_buf.grid = rd.storage_buffer_create(256 * 256 * 16, _zeros(256 * 256 * 16))
	_buf.buffs = rd.storage_buffer_create(1024 * 4, _zeros(1024 * 4))
	_buf.shapes = rd.storage_buffer_create(MAX_SHAPES * 64, _zeros(MAX_SHAPES * 64))
	_buf.obstacles = rd.storage_buffer_create(MAX_OBSTACLES * 32, _zeros(MAX_OBSTACLES * 32))
	_buf.field = rd.storage_buffer_create((512 * 512 + 2 * 256 * 256) * 4)
	_buf.gas = rd.storage_buffer_create(MAX_GAS * 32, _zeros(MAX_GAS * 32))

	for name_ in ["grid", "enemies", "gas", "field"]:
		var file: RDShaderFile = load("res://shaders/horde_%s.glsl" % name_)
		var spirv := file.get_spirv()
		if spirv.compile_error_compute != "":
			push_error(spirv.compile_error_compute)
			return false
		_shader[name_] = rd.shader_create_from_spirv(spirv)
		if not _shader[name_].is_valid():
			return false
		_pipe[name_] = rd.compute_pipeline_create(_shader[name_])
		_set0[name_] = rd.uniform_set_create(_uniforms(), _shader[name_], 0)

	var huge := AABB(Vector3(-200, -50, -200), Vector3(400, 150, 400))
	_decals = _multimesh(_quad(), preload("res://shaders/decal.gdshader"), {}, slots, huge)
	for id in CLASSES:
		var d: Dictionary = Bestiary.LIST[id]
		var look := {pose = d.pose, model_height = d.height, blood = Palette.BLOOD[d.race], bony = d.race == 3}
		var joints: Resource = load("res://models/enemy_%02d.res" % id)
		look.joints = joints.get_meta("joints")
		var shader := _own_shader(look.pose, look.bony)
		_mm.append(_multimesh(load("res://models/enemy_%02d_far.res" % id), shader, look, _slots[id], huge))
		_near_mm.append(_multimesh(joints, shader, look, _near_cap, huge))
		_near_rid.append(RenderingServer.multimesh_get_buffer_rd_rid(_near_mm[id].get_rid()))
		_set1.append(_mm_set([_mm[id], _near_mm[id], _decals], "enemies"))
		_mm[id].visible_instance_count = 0
		_near_mm[id].visible_instance_count = 0
	_gas_mm = _multimesh(_puffs(), preload("res://shaders/gas.gdshader"), {}, MAX_GAS, huge)
	_set1_gas = _mm_set([_gas_mm], "gas")
	ok = true
	enter(arena)
	return true


## Learns the walls of a new place.
func enter(arena: Arena) -> void:
	clear()
	_radius = arena.radius
	@warning_ignore("integer_division")
	_obstacles = mini(arena.obstacles.size() / 2, MAX_OBSTACLES)
	if _obstacles > 0:
		var bytes := arena.obstacles.slice(0, _obstacles * 2).to_byte_array()
		rd.buffer_update(_buf.obstacles, 0, bytes.size(), bytes)
	rd.buffer_update(_buf.params, 0, 128, _params(Vector3.ZERO, Vector3.ZERO, false, 0.0, 10.0, 20.0, 0))
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, _pipe.field)
	rd.compute_list_bind_uniform_set(list, _set0.field, 0)
	rd.compute_list_set_push_constant(list, PackedInt32Array([0, 0, 0, 0]).to_byte_array(), 16)
	rd.compute_list_dispatch(list, 64, 64, 1)
	rd.compute_list_end()


func _params(pos: Vector3, vel: Vector3, here: bool, dt: float, inner: float, outer: float, shapes: int) -> PackedByteArray:
	var r: Array = harm.race
	return PackedFloat32Array([
		pos.x, pos.y, pos.z, 1.25,
		vel.x, vel.y, vel.z, 1.0 if here else 0.0,
		_time, dt, float(_frame % 1000000), float(randi() % 100000),
		_mult.x, _mult.y, _mult.z, exec,
		inner, outer, float(shapes), float(_obstacles),
		Arena.hills.x, Arena.hills.y, _radius, harm.frozen,
		r[0], r[1], r[2], r[3],
		r[4], harm.burning, 0.0, 0.0]).to_byte_array()


## The shader of the enemies with its choices made beforehand: the graphics card runs it faster.
var _own := {}
func _own_shader(pose: int, bony: bool) -> Shader:
	var key := [pose, bony]
	if not _own.has(key):
		var s := Shader.new()
		s.code = preload("res://shaders/enemy.gdshader").code \
			.replace("#include \"", "#include \"res://shaders/") \
			.replace("uniform int pose = 0", "const int pose = %d" % pose) \
			.replace("uniform bool bony = false", "const bool bony = %s" % bony)
		_own[key] = s
	return _own[key]


func _multimesh(mesh: Mesh, shader: Shader, look: Dictionary, count: int, aabb: AABB) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in look:
		mat.set_shader_parameter(key, look[key])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.custom_aabb = aabb
	var zero := PackedFloat32Array()
	zero.resize(count * 16)
	mm.buffer = zero
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = aabb
	add_child(node)
	return mm


func _mm_set(list: Array, shader: String) -> RID:
	var uniforms: Array[RDUniform] = []
	for mm: MultiMesh in list:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = uniforms.size()
		u.add_id(RenderingServer.multimesh_get_buffer_rd_rid(mm.get_rid()))
		uniforms.append(u)
	return rd.uniform_set_create(uniforms, _shader[shader], 1)


## Unit square on the ground, cut finely enough to follow the terrain.
static func _quad() -> Mesh:
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	q.subdivide_width = 3
	q.subdivide_depth = 3
	return q


## A unit toxic cloud: a few soft puffs.
static func _puffs() -> Mesh:
	var k := MeshKit.new()
	for i in 9:
		var a := i * 2.4
		var r := 0.0 if i == 0 else 0.62
		k.ball(Vector3(cos(a) * r, 0.2 + 0.07 * (i % 3), sin(a) * r), Vector3(0.4, 0.3, 0.4), Palette.GREEN if i % 2 else Palette.GOLD, 12, 8)
	return k.commit()


func _uniforms() -> Array[RDUniform]:
	var list: Array[RDUniform] = []
	var names := ["params", "classes", "enemies", "out", "grid", "buffs", "shapes", "obstacles", "gas", "field"]
	for i in names.size():
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER if i == 0 else RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = i
		u.add_id(_buf[names[i]])
		list.append(u)
	return list


func _storage(bytes: PackedByteArray) -> RID:
	return rd.storage_buffer_create(bytes.size(), bytes)


static func _zeros(n: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(n)
	return b


## Stops the simulation, waits until no readback is pending, then calls `done`.
func retire(done: Callable) -> void:
	ok = false
	visible = false
	for i in 5:
		await get_tree().process_frame
	done.call()


func _exit_tree() -> void:
	if rd == null:
		return
	# Uniform sets and pipelines go with the resources they depend on.
	for name_ in _shader:
		rd.free_rid(_shader[name_])
	for b in _buf:
		rd.free_rid(_buf[b])


# --- Waves ---------------------------------------------------------------------

func clear() -> void:
	for b in ["enemies", "gas", "buffs"]:
		rd.buffer_clear(_buf[b], 0, _size_of(b))
	rd.buffer_clear(_buf.out, 0, OUT_WORDS * 4)
	_remaining.fill(0)
	_targets.fill(0)
	_kills_seen.fill(0)
	_active.fill(0)
	_shapes.clear()
	_epoch = _frame + 1 # readbacks still in flight belong to the past
	total = 0
	total_killed = 0
	total_spawned = 0
	alive = 0
	near_dist = 1e9


func _size_of(b: String) -> int:
	match b:
		"enemies": return (_offsets[CLASSES - 1] + _slots[CLASSES - 1]) * 96
		"gas": return MAX_GAS * 32
		_: return 1024 * 4


## counts: enemies per class. mult: hp, damage, speed multipliers.
func start_wave(counts: PackedInt32Array, mult: Vector3) -> void:
	clear()
	_mult = mult
	_remaining = counts.duplicate()
	for id in CLASSES:
		total += counts[id]
		_active[id] = mini(_slots[id], counts[id])
		_mm[id].visible_instance_count = _active[id]
		_near_mm[id].visible_instance_count = mini(_active[id], _near_cap)
	# Small waves trickle in over 12 s; big ones refill the field as fast as you empty it.
	_rate = clampf(total / 12.0, 3.0, alive_cap / 2.5)
	_budget = minf(total * 0.25, alive_cap * 0.25)


func finished() -> bool:
	return total > 0 and total_killed >= total


func _spawn(delta: float) -> void:
	var left := total - total_spawned
	if left <= 0:
		return
	_budget = minf(_budget + _rate * delta, _rate)
	var room := alive_cap - (total_spawned - total_killed)
	var n := mini(mini(int(_budget), room), left)
	if n <= 0:
		return
	_budget -= n
	var before := total_spawned
	for id in CLASSES:
		if _remaining[id] <= 0:
			continue
		var share := mini(ceili(float(n) * _remaining[id] / left), _remaining[id])
		share = mini(share, n - (total_spawned - before))
		share = mini(share, _slots[id] - (_targets[id] - _kills_seen[id]))
		if share <= 0:
			continue
		_remaining[id] -= share
		_targets[id] += share
		total_spawned += share


# --- Attacks -------------------------------------------------------------------

func new_id() -> int:
	_next_id = _next_id % 16000000 + 1
	return _next_id


## Everything the player throws at the horde is one of three shapes. `hit` holds
## damage, knock, element (flags, plus a fraction: extra strength of the flames), crit and overcrit
## (chances, 0..1), critd (multiplier). An enemy is hit once per id.
func sphere(pos: Vector3, radius: float, hit: Dictionary, id := 0, slot := -1) -> void:
	_push(pos, 0.0, Vector3.ZERO, radius, 0.0, hit, id, slot)


func cone(pos: Vector3, dir: Vector3, reach: float, half_angle: float, hit: Dictionary, id := 0) -> void:
	_push(pos, 1.0, dir, reach, cos(deg_to_rad(minf(half_angle, 180.0))), hit, id, -1)


## `limit`: how many enemies this shot may still hit in its whole flight (0 = no limit).
func line(a: Vector3, b: Vector3, radius: float, hit: Dictionary, id := 0, slot := -1, limit := 0) -> void:
	_push(a, 2.0, b, radius, 0.0, hit, id, slot + 64 * limit if slot >= 0 else -1)


## A shot slot is reused: forget what its previous owner hit.
func reset_slot(slot: int) -> void:
	if ok:
		rd.buffer_update(_buf.out, (O_CLAIM + slot) * 4, 4, _zeros(4))


func _push(a: Vector3, type: float, b: Vector3, size: float, angle: float, hit: Dictionary, id: int, slot: int) -> void:
	if _shapes.size() < 512:
		_shapes.append([a.x, a.y, a.z, type, b.x, b.y, b.z, size, hit.damage, angle, hit.get("knock", 0.0), hit.get("element", 0.0),
			float(id if id > 0 else new_id()), floorf(minf(hit.get("crit", 0.0), 1.0) * 1000.0) + minf(hit.get("overcrit", 0.0), 0.999), hit.get("critd", 1.5), float(slot)])


# --- Per frame -----------------------------------------------------------------

func step(delta: float, player_pos: Vector3, player_vel: Vector3, player_alive: bool) -> void:
	if not ok:
		return
	var dt := minf(delta, 1.0 / 20.0)
	if frozen > 0.0:
		frozen -= delta
		dt = 0.0
	_time += dt
	_frame += 1
	_spawn(dt)

	var n := mini(_shapes.size(), MAX_SHAPES)
	# Small waves appear close by, so nobody waits for a lone zombie to cross the field.
	var spread := clampf(log(maxf(total, 1.0)) / log(5000.0), 0.0, 1.0)
	var inner := lerpf(11.0, 27.0, spread) if total < 20000 else 23.0
	var outer := lerpf(20.0, 49.0, spread) if total < 20000 else 60.0
	rd.buffer_update(_buf.params, 0, 128, _params(player_pos, player_vel, player_alive, dt, inner, outer, n))
	if n > 0:
		var data := PackedFloat32Array()
		for i in n:
			data.append_array(_shapes[i])
		_shapes = _shapes.slice(n) # leftovers of a very busy frame go next
		rd.buffer_update(_buf.shapes, 0, n * 64, data.to_byte_array())

	# Reset this frame's half of the output buffer; counters and spawn totals persist.
	rd.buffer_update(_buf.out, 8, 40, PackedInt32Array([0, _frame, 0, 0, 0, 0, 0, 0, 0, FAR]).to_byte_array())
	rd.buffer_update(_buf.out, O_TARGET * 4, CLASSES * 4, _targets.to_byte_array())
	rd.buffer_clear(_buf.out, O_SHAPE * 4, 128 * 4)
	rd.buffer_update(_buf.out, O_NEAR_N * 4, 64, _zeros(64))
	rd.buffer_update(_buf.out, O_NEAR_R * 4, CLASSES * 4, _near_r.to_byte_array())
	for id in CLASSES:
		if _active[id] > 0:
			rd.buffer_clear(_near_rid[id], 0, _near_cap * 64)
	rd.buffer_clear(_buf.grid, 0, 256 * 256 * 16)

	# Let the distances to the player spread over the map.
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, _pipe.field)
	rd.compute_list_bind_uniform_set(list, _set0.field, 0)
	for i in SPREAD:
		for layer in 2:
			rd.compute_list_set_push_constant(list, PackedInt32Array([1, layer, 0, 0]).to_byte_array(), 16)
			rd.compute_list_dispatch(list, 32, 32, 1)
		rd.compute_list_add_barrier(list)
	rd.compute_list_end()

	list = rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, _pipe.grid)
	rd.compute_list_bind_uniform_set(list, _set0.grid, 0)
	for id in CLASSES:
		_dispatch(list, id)
	rd.compute_list_end()

	list = rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, _pipe.enemies)
	rd.compute_list_bind_uniform_set(list, _set0.enemies, 0)
	for id in CLASSES:
		if _active[id] > 0:
			rd.compute_list_bind_uniform_set(list, _set1[id], 1)
			_dispatch(list, id)
	rd.compute_list_end()

	list = rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, _pipe.gas)
	rd.compute_list_bind_uniform_set(list, _set0.gas, 0)
	rd.compute_list_bind_uniform_set(list, _set1_gas, 1)
	@warning_ignore("integer_division")
	rd.compute_list_dispatch(list, MAX_GAS / 64, 1, 1)
	rd.compute_list_end()

	rd.buffer_get_data_async(_buf.out, _on_readback)


func _dispatch(list: int, id: int) -> void:
	if _active[id] <= 0:
		return
	rd.compute_list_set_push_constant(list, PackedInt32Array([id, _offsets[id], _active[id], _near_cap]).to_byte_array(), 16)
	rd.compute_list_dispatch(list, ceili(_active[id] / 64.0), 1, 1)


func _on_readback(data: PackedByteArray) -> void:
	if not is_inside_tree() or data.decode_u32(12) < _epoch:
		return
	alive = data.decode_u32(36)
	for id in CLASSES: # widen or narrow the detailed zone so that it is just full
		var used := data.decode_u32((O_NEAR_N + id) * 4)
		_near_r[id] = clampf(_near_r[id] * (clampf(sqrt(0.9 * _near_cap / maxf(used, 1.0)), 0.3, 0.97) if used > _near_cap else 1.02 if used < _near_cap * 0.8 else 1.0), 1.5, NEAR_FAR)
	var near := data.decode_u32(44)
	if near != FAR:
		near_dist = (near >> 12) / 64.0
		var a := (near & 4095) / 4095.0 * TAU - PI
		near_dir = Vector3(cos(a), 0, sin(a))
	else:
		near_dist = 1e9

	var now := data.decode_u32(0)
	if now > total_killed:
		var diff := now - total_killed
		total_killed = now
		for id in CLASSES:
			var c := data.decode_u32((32 + id) * 4)
			G.kills_by_class[id] += c - _kills_seen[id]
			_kills_seen[id] = c
		killed.emit(diff)
	for i in mini(data.decode_u32(8), 64):
		var k := (200 + i * 8) * 4
		var pos := Vector3(data.decode_float(k), data.decode_float(k + 4), data.decode_float(k + 8))
		var kind := int(data.decode_float(k + 16))
		if kind == 2:
			enemy_killed.emit(pos, int(data.decode_float(k + 20)))
		else:
			enemy_hit.emit(pos, data.decode_float(k + 12), mini(kind, 1) if kind < 3 else 2, int(data.decode_float(k + 20)))
	for i in mini(data.decode_u32(32), 32):
		var k := (712 + i * 8) * 4
		effect.emit(Vector3(data.decode_float(k), data.decode_float(k + 4), data.decode_float(k + 8)), data.decode_float(k + 12), int(data.decode_float(k + 16)))
	for i in 64:
		var hits := data.decode_u32((O_SHAPE + i * 2 + 1) * 4)
		if hits > 0:
			shot_hit.emit(i, hits)
	var dmg := data.decode_u32(16) / 16.0
	var flags := data.decode_u32(20)
	if dmg > 0.0 or flags != 0:
		player_hit.emit(dmg, flags, Vector2(data.decode_s32(24), data.decode_s32(28)) / 256.0)
