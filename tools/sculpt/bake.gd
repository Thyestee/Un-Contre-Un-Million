extends SceneTree
## Models everything and saves it to models/. Run after any change here:
##   godot --headless --path . -s tools/sculpt/bake.gd [-- name name…]

const Creatures := preload("creatures.gd")
const Gloves := preload("gloves.gd")
const Scenery := preload("scenery.gd")


const FAR := 1000 # triangles of the models seen from afar

func _init() -> void:
	var want := OS.get_cmdline_user_args()
	if want.is_empty(): # one process per model: GDScript threads mostly wait for each other
		var running := []
		for job in _jobs():
			running.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tools/sculpt/bake.gd", "--", job]))
		while running.any(func(pid): return OS.is_process_running(pid)):
			OS.delay_msec(100)
	for job in want:
		if job.is_valid_int():
			_enemy(int(job))
		elif job in Scenery.NAMES:
			ResourceSaver.save(Scenery.build(job).commit(), "res://models/%s.res" % job, ResourceSaver.FLAG_COMPRESS)
		else:
			_glove(job)
	quit()


static func _jobs() -> Array:
	return range(Bestiary.LIST.size()).map(func(i): return str(i)) + ["fist", "palm", "forearm"] + Scenery.NAMES


func _glove(what: String) -> void:
	for side in ["r", "l"]:
		var k: MeshKit = Gloves.forearm() if what == "forearm" else Gloves.hand(what == "palm")
		if side == "l":
			Gloves.mirror(k)
		ResourceSaver.save(k.commit(true), "res://models/%s_%s.res" % [what, side], ResourceSaver.FLAG_COMPRESS)


func _enemy(id: int) -> void:
	var t := Time.get_ticks_msec()
	var c = Creatures.build(id)
	var kit: MeshKit = c.k
	@warning_ignore("integer_division")
	var tris := kit.idx.size() / 3
	var mesh := kit.commit(true)
	mesh.set_meta("joints", c.joints)
	ResourceSaver.save(mesh, "res://models/enemy_%02d.res" % id, ResourceSaver.FLAG_COMPRESS)
	preload("res://tools/sculpt/thin.gd").run(kit, FAR, Bestiary.LIST[id].height)
	@warning_ignore("integer_division")
	print("%s : %d puis %d triangles, %.1f s" % [Bestiary.full_name(id), tris, kit.idx.size() / 3, (Time.get_ticks_msec() - t) / 1000.0])
	ResourceSaver.save(kit.commit(true), "res://models/enemy_%02d_far.res" % id, ResourceSaver.FLAG_COMPRESS)
