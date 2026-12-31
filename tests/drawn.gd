extends Node
## Every living enemy must be drawn, once. Reads the buffers of the graphics card back.
## Run: godot --path . res://tests/drawn.tscn -- --no-save [--wave=N] [--place=N]

var main: Node3D
var _failed := 0


func _ready() -> void:
	G.persist = false
	G.args["keep-running"] = true
	G.args["autoplay"] = true
	G.args["god"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var h: Horde = main.horde
	var missing := 0
	var twice := 0
	var wild := 0
	var seen := 0
	for round_ in 60:
		for i in 9:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var en := h.rd.buffer_get_data(h._buf.enemies).to_float32_array()
		for id in Horde.CLASSES:
			if h._active[id] == 0:
				continue
			var far := h.rd.buffer_get_data(RenderingServer.multimesh_get_buffer_rd_rid(h._mm[id].get_rid())).to_float32_array()
			var near := h.rd.buffer_get_data(h._near_rid[id]).to_float32_array()
			var close := {}
			for n in h._near_mm[id].visible_instance_count:
				if absf(near[n * 16 + 5]) > 0.01:
					var key := Vector2(near[n * 16 + 3], near[n * 16 + 11])
					close[key] = close.get(key, 0) + 1
			for li in h._active[id]:
				var e: int = (h._offsets[id] + li) * 24
				if en[e + 8] < 0.5:
					continue
				seen += 1
				if not (is_finite(en[e]) and is_finite(en[e + 1]) and is_finite(en[e + 2]) and is_finite(en[e + 3])):
					wild += 1
				var here: int = close.get(Vector2(en[e], en[e + 2]), 0)
				if absf(far[li * 16 + 5]) > 0.01 and li < h._mm[id].visible_instance_count:
					here += 1
				if here == 0:
					missing += 1
				elif here > 1:
					twice += 1
	print("  %d ennemis contrôlés : %d absents, %d en double, %d hors du monde" % [seen, missing, twice, wild])
	print("Tout est bon." if missing + twice + wild == 0 and seen > 1000 else "ÉCHEC")
	get_tree().quit(0 if missing + twice + wild == 0 else 1)
