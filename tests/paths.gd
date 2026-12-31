extends Node
## Do the enemies find their way? The player stands still behind the scenery of each place, and the
## test counts who stays put behind something, further than the crowd that queues for its turn. Needs a graphics card.
## Run: godot --path . res://tests/paths.tscn -- --no-save [--place=N]

const COUNT := 121
const SECONDS := 35.0
const DT := 1.0 / 30.0

var arena: Arena


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	arena = Arena.create(int(G.args.get("place", "0")), int(G.args.get("layout", "0")))
	add_child(arena)
	var horde := Horde.new()
	add_child(horde)
	horde.setup(1500, arena)
	var spots := []
	for i in arena.obstacles.size() / 2: # hiding right behind the big things
		var o := arena.obstacles[i * 2]
		var at := Vector2(o.x, o.y)
		var size := maxf(arena.obstacles[i * 2 + 1].x, arena.obstacles[i * 2 + 1].y)
		if o.z + size > 2.4 and at.length() < 75.0 and spots.size() < 6:
			var p := arena.collide(Vector3(at.x, 0, at.y) + Vector3(at.x + 0.1, 0, at.y).normalized() * (o.z + size + 0.8), 0.5)
			if not arena.solid(p + Vector3.UP * 3.0):
				spots.append(Vector2(p.x, p.z))
	var late := 0
	for s in spots:
		late += await _run(horde, Vector3(s.x, Arena.ground(s.x, s.y), s.y))
	print("%d coincés sur %d" % [late, spots.size() * COUNT])
	horde.retire(get_tree().quit)


## True if something stands between the two points.
func _hidden(a: Vector2, b: Vector2) -> bool:
	for i in 60:
		var p := a.lerp(b, i / 60.0)
		if arena.solid(Vector3(p.x, 2.2, p.y)):
			return true
	return false


func _run(horde: Horde, at: Vector3) -> int:
	var counts := PackedInt32Array()
	counts.resize(Bestiary.LIST.size())
	for id in [0, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]: # all but those who blow up or stay back
		counts[id] = COUNT / 11
	horde.start_wave(counts, Vector3.ONE)
	horde._rate = 1000.0
	horde._budget = 1000.0
	var before := PackedFloat32Array()
	for i in int(SECONDS / DT):
		if i == int((SECONDS - 5.0) / DT):
			before = horde.rd.buffer_get_data(horde._buf.enemies).to_float32_array()
		horde.step(DT, at, Vector3.ZERO, true)
		await get_tree().process_frame
	var data := horde.rd.buffer_get_data(horde._buf.enemies).to_float32_array()
	var late := 0
	var who := {}
	for i in range(0, data.size(), 24):
		if int(data[i + 8]) in [0, 7]:
			continue
		var moved := Vector2(data[i] - before[i], data[i + 2] - before[i + 2]).length()
		if moved < 2.0 and Vector2(data[i] - at.x, data[i + 2] - at.z).length() > 9.0 and _hidden(Vector2(data[i], data[i + 2]), Vector2(at.x, at.z)):
			late += 1
			var id := 0
			while id < 13 and i / 24 >= horde._offsets[id + 1]:
				id += 1
			who[Bestiary.LIST[id].name] = who.get(Bestiary.LIST[id].name, 0) + 1
			if G.args.has("trace"):
				var near := []
				for k in arena.obstacles.size() / 2:
					var o := arena.obstacles[k * 2]
					var e := arena.obstacles[k * 2 + 1]
					if Vector2(o.x - data[i], o.y - data[i + 2]).length() < o.z + maxf(e.x, e.y) + 2.0:
						near.append("(%.1f %.1f r%.2f %.1fx%.1f)" % [o.x, o.y, o.z, e.x, e.y])
				print("    %s en (%.1f, %.1f), état %d, bougé de %.1f : %s" % [Bestiary.LIST[id].name, data[i], data[i + 2], int(data[i + 8]), moved, " ".join(near)])
	print("  joueur en (%.0f, %.0f) : %d ennemis sur %d sont coincés derrière un obstacle après %d s" % [at.x, at.z, late, horde.total, SECONDS], "  ", who)
	return late
