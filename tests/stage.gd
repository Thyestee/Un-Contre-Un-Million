extends Node
## Takes a picture of a fight, always from the same spot. Needs a graphics card:
##   godot --path . res://tests/stage.tscn -- --no-save --weapon=foudre:4 --shot2=out.png [--place=0]
##     [--off=epee] [--learn=0,1: branches fully learned] [--cast=0|1: only that technique]
##     [--mob=0:200,3:100] [--special] [--tough] [--pose=x,z,yaw,pitch] [--at=3.0]

func _ready() -> void:
	G.persist = false
	G.args["keep-running"] = true
	G.args["god"] = true
	G.args["only"] = G.args.get("mob", "0:90,3:90,5:40,6:12,9:70,11:90")
	G.wave = int(G.args.get("wave", 20))
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	if G.args.has("off"):
		G.weapons.append(Weapons.roll(G.wave, 0.0, 0.0, G.rng, G.args.off, 3))
		G.offhand = G.weapons.size() - 1
	if G.args.has("learn"):
		var tree := Talents.blank()
		for b in G.args.learn.split(","):
			for n in Talents.NODES:
				tree[int(b)][n] = Talents.TREES[G.kind(0)][int(b)].nodes[n][1] if n == 0 or not G.args.has("bare") else 0
		G.talents = {G.kind(0): tree}
	main._enter_camp()
	main._start_wave()
	main.player.bot = true
	if G.args.has("tough"):
		main.horde._mult.x *= 5.0
	var pose := str(G.args.get("pose", "0,10,0,-0.1")).split_floats(",")
	var t := 0.0
	var until := float(G.args.get("at", 6.0))
	while t < until:
		main.player.hp = G.stats.max_hp
		main.player.invincible = 1.0
		main.player.position = Vector3(pose[0], Arena.ground(pose[0], pose[1]), pose[1])
		main.player.yaw = pose[2]
		main.player.pitch = pose[3]
		if t > until - float(G.args.get("lead", 1.3)) and not G.args.has("calm"):
			main.player.in_attack = not G.args.has("cast")
			if G.args.has("special"):
				main.arsenal.special(0)
				main.arsenal.special(1)
			if G.args.has("cast"):
				main.arsenal.special(int(G.args.cast))
		await get_tree().process_frame
		t += get_process_delta_time()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(G.args.shot2))
	get_tree().quit()
