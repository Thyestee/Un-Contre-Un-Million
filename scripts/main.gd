extends Node3D
## Game flow: title -> camp <-> wave -> prestige.
##
## Testing flags, after `--`:
##   --no-save            neither read nor write the save
##   --wave=N --gold=N --souls=N --horde=0..3 --weapon=type:quality
##   --autoplay           a bot fights and shops
##   --bot-waves=N        quit after N finished waves (or on death)
##   --shot=file.png --shot-at=SECONDS   screenshot, then quit
##   --max=SECONDS       report and quit after this much real time
##   --keep-running      do not pause when the window loses focus
##   --god               take no damage
##   --only=3:5,8:1       replace the wave with 5 of class 3 and 1 of class 8
##   --sim=N              shop as the bot would for waves 1..wave-1, after spending N souls
##   --screen=title|camp|wave --tab=N   --fps   --no-hud   --speed=X   --pose=x,z,yaw,pitch[,height]

enum State { TITLE, CAMP, WAVE, OVER }

var state := State.TITLE
var arena: Arena
var horde: Horde
var fx: Fx
var player: Player
var arsenal: Arsenal
var hud: Hud
var camp: Camp
var menu: Menu
var _paused := false
var _clear_wait := -1.0
var _over_wait := -1.0
var _time := 0.0
var _wave_time := 0.0
var _orbit := 0.0
var _gold_before := 0
var _bot: Autoplay
var _bot_waves := 0


func _ready() -> void:
	_apply_args()
	_environment()
	arena = Arena.new()
	add_child(arena)
	fx = Fx.new()
	add_child(fx)
	horde = _new_horde()
	player = Player.new()
	player.arena = arena
	arsenal = Arsenal.new()
	arsenal.horde = horde
	arsenal.fx = fx
	arsenal.arena = arena
	arsenal.player = player
	player.arsenal = arsenal
	add_child(player)
	add_child(arsenal)
	_ink()

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.player = player
	hud.horde = horde
	hud.arsenal = arsenal
	layer.add_child(hud)
	camp = Camp.new()
	layer.add_child(camp)
	menu = Menu.new()
	layer.add_child(menu)

	horde.player_hit.connect(func(d, f, k):
		if not G.args.has("god"):
			player.hurt(d, f, k))
	horde.killed.connect(_on_killed)
	horde.enemy_killed.connect(func(_p, _c): Sfx.play("kill", 1.0, -7.0, 0.05))
	horde.enemy_hit.connect(func(_p, _d, _c): Sfx.play("hit", 1.0, -9.0, 0.05))
	horde.effect.connect(_on_effect)
	player.died.connect(_on_died)
	camp.launch.connect(_start_wave)
	camp.closed.connect(_close_camp)
	camp.prestige_asked.connect(_ask_prestige)
	menu.play.connect(_enter_camp.bind(-1))
	menu.resume.connect(_set_paused.bind(false))
	menu.quit_to_title.connect(_to_title)
	menu.settings_changed.connect(_apply_settings)
	G.changed.connect(player.refresh_weapon)
	_apply_settings()

	if not horde.ok:
		menu.message("Carte graphique incompatible", "Le jeu simule sa horde sur la carte graphique et a besoin de Vulkan. Mettez à jour le pilote graphique, puis relancez le jeu.")
		return
	_to_title()
	if G.args.has("autoplay"):
		_bot = Autoplay.new()
		_bot.main = self
		add_child(_bot)
		player.bot = true
		if not G.args.has("screen"):
			_enter_camp(0)
	match G.args.get("screen", ""):
		"camp": _enter_camp(int(G.args.get("tab", "0")))
		"wave":
			_enter_camp(0)
			_start_wave()


func _new_horde() -> Horde:
	var h := Horde.new()
	h.name = "Horde"
	add_child(h)
	h.setup(G.HORDE_SIZES[clampi(int(G.settings.horde), 0, 3)], arena.obstacles)
	return h


func _apply_args() -> void:
	var a: Dictionary = G.args
	if a.has("horde"):
		G.settings.horde = int(a.horde)
	if a.has("wave"):
		G.wave = int(a.wave)
	if a.has("gold"):
		G.gold = int(a.gold)
	if a.has("souls"):
		G.souls = int(a.souls)
	if a.has("weapon"):
		var p: PackedStringArray = a.weapon.split(":")
		G.weapons.append(Weapons.roll(G.wave, 0.0, 0.0, G.rng, p[0], int(p[1]) if p.size() > 1 else 0))
		G.equipped = [G.weapons.size() - 1, 0]
	if a.has("sim"):
		_simulate(int(a.sim))
	if a.has("speed"):
		Engine.time_scale = float(a.speed)
	G.compute_stats()


## Fast-forwards the economy to the current wave, to test late waves without playing up to them.
func _simulate(souls: int) -> void:
	var target := G.wave
	G.souls = souls
	var ids := ["destin", "force", "coeur", "ampleur", "souffle"]
	var stuck := 0
	while stuck < 40:
		stuck = 0 if G.buy_soul(ids[G.rng.randi() % ids.size()]) else stuck + 1
	for w in range(1, target + 1):
		G.wave = w
		if w > 1:
			G.gold += Waves.count(w - 1)
		G.rerolls = 0
		G.roll_offers()
		Autoplay.shop()
	var arm := G.weapon(0)
	print("[sim] vague %d : %s (%s, niv. %d), %.0f dégâts, zone x%.2f, vitesse x%.2f, vie %d, reliques %s" % [target, arm.name, arm.type, arm.ilvl, Weapons.base_damage(arm) * G.stats.dmg_mult, G.stats.area_mult, G.stats.speed_mult, G.stats.max_hp, G.relics])


func _environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.shadow_bias = 0.06
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a93c9")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("f0c795")
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 330.0
	env.fog_density = 0.7
	env.fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.environment = env
	add_child(node)


## The comic outlines: a full-screen quad drawn after everything else.
func _ink() -> void:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1, 1)
	quad.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ink.gdshader")
	mat.render_priority = 127
	quad.material_override = mat
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.cam.add_child(quad)
	quad.position.z = -1.0


func _apply_settings() -> void:
	Sfx.apply_volume()
	if DisplayServer.get_name() == "headless" or G.args.has("shot") or G.args.has("autoplay"):
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if G.settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	if want != now and (G.settings.fullscreen or now == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(want)


func _mouse(captured: bool) -> void:
	if not player.bot and not G.args.has("shot"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


# --- Flow ------------------------------------------------------------------------

func _to_title() -> void:
	_set_paused(false)
	# An abandoned wave starts over, so its gold is not kept.
	if state == State.WAVE:
		G.gold = _gold_before
	state = State.TITLE
	horde.clear()
	arsenal.reset()
	player.active = false
	hud.visible = false
	hud.in_wave = false
	camp.visible = false
	menu.title()
	_mouse(false)
	# A few harmless strollers behind the title.
	horde.start_wave(Waves.compose(12, 5), Vector3.ONE)


func _enter_camp(tab := -1) -> void:
	if state == State.TITLE:
		horde.clear()
		player.respawn()
	state = State.CAMP
	menu.visible = false
	hud.visible = false
	hud.in_wave = false
	player.active = false
	player.refresh_weapon()
	camp.show_camp(tab)
	_mouse(false)


func _close_camp() -> void:
	if camp.after_run:
		return
	camp.visible = false
	hud.visible = true
	player.active = true
	hud.hint = "Tab : campement     Entrée : lancer la vague %d" % G.wave if G.wave <= Waves.LAST else "Tab : campement"
	_mouse(true)


func _start_wave() -> void:
	if state != State.CAMP or G.wave > Waves.LAST:
		return
	# A new horde size chosen in the options needs fresh GPU buffers.
	if G.HORDE_SIZES[int(G.settings.horde)] != horde.alive_cap:
		_swap_horde()
	_gold_before = G.gold
	state = State.WAVE
	hud.visible = true
	camp.visible = false
	camp.after_run = false
	menu.visible = false
	player.respawn()
	player.refresh_weapon()
	player.active = true
	arsenal.reset()
	var counts := Waves.compose(G.wave, G.run_seed)
	if G.args.has("only"):
		counts.fill(0)
		for part in G.args.only.split(","):
			counts[int(part.get_slice(":", 0))] = int(part.get_slice(":", 1))
	horde.start_wave(counts, Vector3(Waves.hp_mult(G.wave), Waves.dmg_mult(G.wave), Waves.speed_mult(G.wave)))
	hud.in_wave = true
	hud.hint = ""
	_wave_time = 0.0
	_clear_wait = -1.0
	var fresh := []
	for id in counts.size():
		if counts[id] > 0 and Bestiary.LIST[id].wave == G.wave:
			fresh.append(Bestiary.full_name(id))
	var title := "LE MILLION" if G.wave == Waves.LAST else "VAGUE %d" % G.wave
	hud.banner(title, "%s ennemis%s" % [G.num(Waves.count(G.wave)), "   Nouveau : " + ", ".join(fresh) if not fresh.is_empty() else ""], 4.0)
	Sfx.play("horn", 0.8 if G.wave % 10 == 0 else 1.0)
	_mouse(true)


func _swap_horde() -> void:
	horde.alive_cap = G.HORDE_SIZES[int(G.settings.horde)]
	var signals := ["player_hit", "enemy_hit", "enemy_killed", "effect", "shot_hit", "killed"]
	var fresh := _new_horde()
	for s in signals:
		for c in horde.get_signal_connection_list(s):
			fresh.connect(s, c.callable)
	horde.queue_free()
	horde = fresh
	arsenal.horde = fresh
	hud.horde = fresh


func _on_killed(n: int) -> void:
	if state == State.WAVE or state == State.OVER:
		G.add_gold(n) # one gold per enemy, always
		G.total_kills += n
		G.run_kills += n
		player.on_kills(n)


func _on_effect(pos: Vector3, radius: float, kind: int) -> void:
	match kind:
		1:
			fx.ring(pos, radius)
			if pos.distance_to(player.position) < 25.0:
				player.shake = minf(player.shake + 0.35, 1.0)
			Sfx.play("slam", 1.0, -6.0, 0.08)
		2:
			fx.blast(pos + Vector3.UP * 0.5, radius)
			Sfx.play("boom", 1.2, -5.0, 0.08)
		3:
			fx.blast(pos + Vector3.UP * 0.5, radius, Color("dcff6a"), Color("6faa1e"))
			Sfx.play("boom", 0.7, -8.0, 0.1)
		4:
			fx.ring(pos, radius, Color("c8ffd0"), Color("4fe06a"), 0.7)
		5:
			fx.blast(pos + Vector3.UP, radius, Color("e8b0ff"), Color("8a3cff"), 0.35)
			Sfx.play("teleport", 1.0, -10.0, 0.1)


func _on_died() -> void:
	state = State.OVER
	player.active = false
	_over_wait = 2.2
	hud.in_wave = false
	Sfx.play("death")
	print("[jeu] mort à la vague %d après %.0f s, %d tués sur %d" % [G.wave, _wave_time, horde.total_killed, horde.total])


func _souls(n: int) -> String:
	return "%s âme%s" % [G.num(n), "s" if n > 1 else ""]


func _show_death() -> void:
	_mouse(false)
	var gain := Waves.souls(G.waves_done())
	var lines := ["Vous êtes tombé à la vague %d après %s ennemis tués." % [G.wave, G.num(G.run_kills)]]
	lines.append("%d vague%s terminée%s : %s à gagner." % [G.waves_done(), "s" if G.waves_done() > 1 else "", "s" if G.waves_done() > 1 else "", _souls(gain)] if gain > 0 else "Terminez au moins une vague pour gagner des âmes.")
	menu.run_over("VOUS ÊTES MORT", UiKit.RED, lines, "Prestige : +" + _souls(gain) if gain > 0 else "Recommencer", _finish_run)


func _ask_prestige() -> void:
	camp.visible = false
	var gain := Waves.souls(G.waves_done())
	menu.run_over("PRESTIGE", UiKit.SOUL, ["Retour à la vague 1, avec %s de plus." % _souls(gain)],
		"Confirmer", _finish_run, func():
			menu.visible = false
			camp.show_camp(3))


func _finish_run(kept: Array) -> void:
	var gain := G.prestige(kept)
	horde.clear()
	arsenal.reset()
	player.slot = 0
	player.respawn()
	Sfx.play("soul" if gain > 0 else "click")
	camp.after_run = true
	_enter_camp(3)


func _wave_done() -> void:
	var n := G.wave
	G.wave_cleared()
	hud.in_wave = false
	print("[jeu] vague %d terminée en %.1f s, vie %d/%d, or %d" % [n, _wave_time, player.hp, G.stats.max_hp, G.gold])
	Sfx.play("clear")
	if n == Waves.LAST:
		G.victories += 1
		G.save_game()
		state = State.OVER
		_mouse(false)
		player.active = false
		Sfx.play("jackpot")
		menu.run_over("UN MILLION !", UiKit.GOLD, ["Vous avez vaincu la dernière vague, seul contre un million.", "%s ennemis tués pendant cette expédition." % G.num(G.run_kills), "Vos 50 vagues valent %s âmes." % G.num(Waves.souls(G.waves_done()))],
			"Prestige : +%s âmes" % G.num(Waves.souls(G.waves_done())), _finish_run)
	else:
		_enter_camp(1 if G.gold >= G.chest_price(Weapons.CHESTS[0]) else 0)
	_bot_waves += 1
	if G.args.has("bot-waves") and _bot_waves >= int(G.args["bot-waves"]):
		get_tree().quit()


func _set_paused(on: bool) -> void:
	_paused = on
	get_tree().paused = on
	if on:
		menu.pause()
		_mouse(false)
	elif menu:
		menu.visible = false
		_mouse(state == State.WAVE or (state == State.CAMP and not camp.visible))


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			if state == State.CAMP and camp.visible:
				_close_camp()
			elif state == State.WAVE or (state == State.CAMP and not menu.visible):
				_set_paused(true)
		KEY_TAB:
			if state == State.CAMP and not menu.visible:
				if camp.visible:
					_close_camp()
				else:
					_enter_camp()
		KEY_ENTER, KEY_KP_ENTER:
			if state == State.CAMP and not menu.visible:
				_start_wave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.WAVE and not _paused and player and not player.bot and not G.args.has("shot") and not G.args.has("keep-running"):
		_set_paused(true)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and state == State.CAMP:
		G.save_game()


func _process(delta: float) -> void:
	_time += delta
	if horde.ok:
		var fighting := state == State.WAVE and player.alive
		horde.step(delta, player.position, player.vel, fighting)
	if state == State.WAVE:
		_wave_time += delta
		if horde.finished() and _clear_wait < 0.0:
			_clear_wait = 1.6
			hud.banner("VAGUE %d TERMINÉE" % G.wave, "+%s âme%s au prochain prestige" % [G.num(G.wave), "s" if G.wave > 1 else ""], 2.5)
		if _clear_wait > 0.0:
			_clear_wait -= delta
			if _clear_wait <= 0.0 and player.alive:
				_clear_wait = -1.0
				_wave_done()
	elif state == State.OVER and _over_wait > 0.0:
		_over_wait -= delta
		if _over_wait <= 0.0:
			if G.args.has("bot-waves"):
				get_tree().quit()
			else:
				_show_death()
	elif state == State.TITLE:
		_orbit += delta * 0.05
		player.position = Vector3(cos(_orbit) * 26.0, 0, sin(_orbit) * 26.0)
		player.position.y = Arena.ground(player.position.x, player.position.z) + 1.8
		player.yaw = -_orbit + PI / 2.0
		player.pitch = -0.06
	if G.args.has("no-hud"):
		hud.visible = false
	if G.args.has("pose") and state != State.TITLE:
		var p: PackedFloat64Array = G.args.pose.split_floats(",")
		player.position = Vector3(p[0], Arena.ground(p[0], p[1]), p[1])
		player.yaw = deg_to_rad(p[2])
		player.pitch = deg_to_rad(p[3])
		if p.size() > 4:
			player.position.y += p[4]
		player.hp = G.stats.max_hp
	if G.args.has("max") and Time.get_ticks_msec() > 1000 * int(G.args["max"]):
		print("[jeu] arrêt : vague %d après %.0f s, %d tués sur %d, vie %d/%d, %d présents, %d i/s" % [G.wave, _wave_time, horde.total_killed, horde.total, player.hp, G.stats.max_hp, horde.alive, Engine.get_frames_per_second()])
		G.args.erase("max")
		get_tree().quit()
	if G.args.has("shot") and _time > float(G.args.get("shot-at", "3")):
		_screenshot()


func _screenshot() -> void:
	var path: String = G.args.shot
	G.args.erase("shot")
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if path.ends_with(".jpg"):
		image.save_jpg(path, 0.88)
	else:
		image.save_png(path)
	print("[jeu] capture %s, %d i/s, %d présents" % [path, Engine.get_frames_per_second(), horde.alive])
	get_tree().quit()
