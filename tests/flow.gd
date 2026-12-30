extends Node
## Plays through the real keyboard and mouse path: title, camp, wave, pause, death, prestige, altar.
## Needs a graphics card. Run: godot --path . res://tests/flow.tscn -- --no-save [--shots=DIR]

var main: Node3D
var _failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok   " if ok else "ÉCHEC", what])


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func hold(code: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = on
	Input.parse_input_event(e)


func press(code: Key) -> void:
	hold(code, true)
	await wait(0.05)
	hold(code, false)
	await wait(0.25)


func mouse(button: MouseButton, on: bool, at := Vector2(800, 450)) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = on
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


## Clicks the first visible button whose text contains `text`.
func click(text: String) -> bool:
	for b: Button in main.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and text in b.text:
			var at: Vector2 = b.get_viewport().get_screen_transform() * b.get_global_rect().get_center()
			var m := InputEventMouseMotion.new()
			m.position = at
			m.global_position = at
			Input.parse_input_event(m)
			# In one go: a focus change between the two would cancel the click.
			mouse(MOUSE_BUTTON_LEFT, true, at)
			mouse(MOUSE_BUTTON_LEFT, false, at)
			await wait(0.3)
			return true
	return false


func shot(title: String) -> void:
	if G.args.has("shots"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(G.args.shots).path_join(title + ".png"))


func _ready() -> void:
	G.persist = false
	G.args["keep-running"] = true # do not pause when the window loses focus
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = PROCESS_MODE_PAUSABLE
	add_child(main)
	await wait(1.0)
	check(await click("Commencer"), "le titre a un bouton Commencer")
	check(main.state == main.State.CAMP and main.camp.visible, "on arrive au campement")
	await press(KEY_TAB)
	check(not main.camp.visible and main.player.active, "Tab ferme le campement")
	await press(KEY_ENTER)
	check(main.state == main.State.WAVE, "Entrée lance la vague")

	var from: Vector3 = main.player.position
	hold(KEY_W, true)
	await wait(0.5)
	hold(KEY_W, false)
	check(main.player.position.distance_to(from) > 1.0, "la touche avancer déplace le joueur")
	var yaw: float = main.player.yaw
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(200, 0)
	Input.parse_input_event(m)
	await wait(0.1)
	check(absf(main.player.yaw - yaw) > 0.1, "la souris tourne la vue")
	from = main.player.position
	await press(KEY_SPACE)
	check(main.player.position.y > from.y + 0.2, "Espace fait sauter")
	from = main.player.position
	await press(KEY_SHIFT)
	check(Vector2(main.player.position.x - from.x, main.player.position.z - from.z).length() > 1.0, "Maj fait esquiver")

	await press(KEY_ESCAPE)
	check(get_tree().paused and main.menu.visible, "Échap met en pause")
	await shot("pause")
	check(await click("Options"), "la pause mène aux options")
	await shot("options")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check(not get_tree().paused and main.state == main.State.WAVE, "Échap revient puis reprend la partie")

	# Fight for real: aim at the closest enemy and hold the left button.
	G.stats.dmg_mult *= 20.0
	mouse(MOUSE_BUTTON_LEFT, true)
	var gold: int = G.gold
	for i in 260:
		if main.state != main.State.WAVE:
			break
		main.player.hp = G.stats.max_hp
		var to: Vector3 = main.horde.near_dir
		main.player.yaw = atan2(-to.x, -to.z)
		hold(KEY_W, true)
		await wait(0.1)
	hold(KEY_W, false)
	mouse(MOUSE_BUTTON_LEFT, false)
	check(main.state == main.State.CAMP and G.wave == 2, "la vague 1 se termine au clic gauche")
	check(G.gold == gold + 10, "10 ennemis tués rapportent 10 pièces d'or")
	await wait(0.3)
	check(await click("Lancer la vague 2"), "le bouton lance la vague 2")
	await wait(1.0)
	gold = main._gold_before
	G.gold += 5
	await press(KEY_ESCAPE)
	await click("Retour au titre")
	check(main.state == main.State.TITLE and G.gold == gold, "une vague abandonnée ne laisse pas son or")
	await click("Continuer")
	await press(KEY_ENTER)
	await wait(0.5)
	main.player.invincible = 0.0
	main.player.hurt(1e9, 0, Vector2.ZERO)
	await wait(3.0)
	await shot("mort")
	check(await click("Prestige : +1 âme"), "la mort propose le prestige")
	check(G.souls == 1 and G.wave == 1 and G.gold == 0, "on repart de la vague 1 avec 1 âme")
	await shot("autel")
	check(await click("1 âme"), "une amélioration à 1 âme s'achète")
	check(G.souls == 0, "l'âme est dépensée")
	print("Tout est bon." if _failed == 0 else "%d échec(s)." % _failed)
	get_tree().quit(1 if _failed else 0)
