extends SceneTree
## Film strips of the first-person animations:
##   godot --path . -s tests/hands.gd -- out.jpg type,type… [quality] [special]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var types := a[1].split(",")
	var q := int(a[2]) if a.size() > 2 else 2
	const W := 480
	const H := 270
	const FRAMES := 7
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(W * 2, H * 2)
	var world := WorldEnvironment.new()
	world.environment = load("res://scripts/world/look.gd").environment()
	root.add_child(world)
	root.add_child(load("res://scripts/world/look.gd").sun())
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 100
	root.add_child(cam)
	await process_frame
	var view = load("res://scripts/player/view_model.gd").new()
	var player = load("res://scripts/player/player.gd").new()
	view.player = player
	cam.add_child(view)
	var sheet := Image.create(W * FRAMES, H * types.size(), false, Image.FORMAT_RGB8)
	for row in types.size():
		view.show_weapon({type = types[row], q = q})
		view._raise = 1.0
		for f in FRAMES:
			view._combo = 1 # always the first of the combo
			view.swing(1.0, 0.0 if types[row] in ["arc", "arbalete"] else 0.4, a.size() > 3)
			view._clock = [0.001, 0.2, 0.32, 0.4, 0.5, 0.68, 0.98][f]
			for i in 60: # let the springs settle
				view._land = 0.0
				view._land_v = 0.0
				view.update(0.0, false)
			for i in 3:
				await process_frame
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(W, H, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(f * W, row * H))
	sheet.save_jpg(a[0], 0.9)
	quit()
