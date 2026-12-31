extends SceneTree
## Turntable for the baked models, one picture per call:
##   godot --path . -s tests/viewer.gd -- out.png [ids] [state.progress] [yaw] [far|near] [status bits: 1 burning, 2 frozen, 4 blessed, 8 x wounds, 64 electrified] [walk phase; for the dead (state 7): way of falling 0-4 + direction 0-1] [seed]
## `ids` can also be weapon types.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: PackedStringArray = a[1].split(",") if a.size() > 1 else PackedStringArray(range(14))
	var state := float(a[2]) if a.size() > 2 else 2.3
	var yaw := float(a[3]) if a.size() > 3 else 25.0
	var far := "_far" if a.size() > 4 and a[4] == "far" else ""
	var bits := float(a[5]) if a.size() > 5 else 0.0
	var phase := float(a[6]) if a.size() > 6 else 0.9
	var seed_ := float(a[7]) if a.size() > 7 else 0.5
	root.size = Vector2i(1800, 1000)
	var env := WorldEnvironment.new()
	env.environment = Look.environment()
	root.add_child(env)
	root.add_child(Look.sun())
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	var cols := ceili(sqrt(ids.size() * 1.8))
	var rows := ceili(float(ids.size()) / cols)
	cam.position = Vector3(0, 0.62 * rows + 0.15, 2.7 * maxf(rows, cols / 1.8) + 0.3)
	cam.look_at_from_position(cam.position, Vector3(0, 0.6 * rows, 0))
	for i in ids.size():
		var id := int(ids[i])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var near: Mesh = load("res://models/enemy_%02d.res" % id)
		mm.mesh = load("res://models/enemy_%02d%s.res" % [id, far])
		mm.instance_count = 1
		var d: Dictionary = Bestiary.LIST[id]
		var k: float = 1.0 / d.height
		@warning_ignore("integer_division")
		var at := Vector3(((i % cols) - (cols - 1) / 2.0) * 1.35, (rows - 1 - i / cols) * 1.25, 0)
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, PI + deg_to_rad(yaw)).scaled(Vector3.ONE * k), at))
		mm.set_instance_custom_data(0, Color(phase, state, bits, fmod(seed_ + i * 0.137, 1.0)))
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/enemy.gdshader")
		mat.set_shader_parameter("pose", d.pose)
		mat.set_shader_parameter("model_height", d.height)
		mat.set_shader_parameter("blood", Palette.BLOOD[d.race])
		mat.set_shader_parameter("bony", d.race == 3)
		mat.set_shader_parameter("joints", near.get_meta("joints"))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mat
		root.add_child(n)
	Look.ink(cam)
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()
