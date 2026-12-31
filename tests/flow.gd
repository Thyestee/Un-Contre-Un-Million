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


## Clicks the first visible button whose text contains `text`, or that holds the label `inside`.
func click(text: String, inside := "") -> bool:
	for b: Button in main.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and (text == "" or text in b.text) and (inside == "" or b.find_children("*", "Label", true, false).any(func(l): return l.text == inside)):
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
	var picked := false
	for i in 260:
		if main.state != main.State.WAVE:
			break
		main.player.hp = G.stats.max_hp
		if G.pending > 0 and get_tree().paused:
			await shot("niveau")
			await press(KEY_ESCAPE)
			var offer: Array = G.perk_choices()
			await press(KEY_1)
			picked = G.perks.has(offer[0].id) and not get_tree().paused
			G.stats.dmg_mult *= 20.0
		var to: Vector3 = main.horde.near_dir
		main.player.yaw = atan2(-to.x, -to.z)
		hold(KEY_W, true)
		await wait(0.1)
	hold(KEY_W, false)
	mouse(MOUSE_BUTTON_LEFT, false)
	check(picked and G.level == 2 and G.perks.size() == 1, "un niveau gagné arrête le temps et fait choisir un perk")
	check(main.state == main.State.CAMP and G.wave == 2, "la vague 1 se termine au clic gauche")
	check(G.gold == gold + 10, "10 ennemis tués rapportent 10 pièces d'or")
	await wait(0.3)
	G.settings.horde = 0 if int(G.settings.horde) != 0 else 1
	check(await click("Lancer la vague 2"), "le bouton lance la vague 2")
	check(main.horde.alive_cap == G.HORDE_SIZES[int(G.settings.horde)] and main.horde.ok, "la taille de la horde change entre deux vagues")
	await wait(1.0)
	gold = G.gold
	G.gain_kills(1, "epee")
	await press(KEY_ESCAPE)
	await click("Retour au titre")
	check(main.state == main.State.TITLE and G.gold == gold, "une vague abandonnée ne laisse pas son or")
	# Masteries tab: spend a point, take it back.
	G.mastery = {epee = 60}
	main._enter_camp(Camp.MASTERIES)
	await wait(0.3)
	check(await click("", "⚔ Estoc fulgurant") and G.talents.epee[0][0] == 1 and G.techs(0) == ["estoc"], "un point de talent se place à la souris")
	await shot("talents")
	check(await click("Tout reprendre") and G.talent_points("epee") == G.mastery_level("epee"), "les points se reprennent")
	main._to_title()
	await wait(0.3)
	await click("Continuer")
	await press(KEY_ENTER)
	await wait(0.5)
	# A technique aimed at the ground: held = preview, left click = cancel, released = strike.
	G.add_weapon(Weapons.roll(5, 0.0, 0.0, G.rng, "feu", 2))
	G.equip(G.weapons.size() - 1, 0)
	mouse(MOUSE_BUTTON_RIGHT, true)
	await wait(0.2)
	mouse(MOUSE_BUTTON_RIGHT, false)
	check(not main.arsenal.aiming and main.arsenal.cds.is_empty(), "sans technique apprise, le clic droit ne fait rien")
	G.mastery.feu = 2000
	G.learn("feu", 0, 0)
	G.learn("feu", 2, 0)
	main.player.pitch = -0.25
	mouse(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	check(main.arsenal.aiming and main.fx._preview.visible, "clic droit maintenu : la zone s'affiche au sol")
	await shot("visee")
	mouse(MOUSE_BUTTON_LEFT, true)
	await wait(0.1)
	mouse(MOUSE_BUTTON_LEFT, false)
	mouse(MOUSE_BUTTON_RIGHT, false)
	await wait(0.1)
	check(not main.arsenal.aiming and main.arsenal.wait_for(0) == 0.0, "clic gauche : la visée s'annule")
	mouse(MOUSE_BUTTON_RIGHT, true)
	await wait(0.2)
	mouse(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	check(main.arsenal.wait_for(0) > 0.0 and not main.fx._preview.visible, "relâcher déclenche la technique")
	check(main.arsenal.wait_for(1) == 0.0, "l'autre technique reste prête")
	hold(KEY_E, true)
	await wait(0.1)
	hold(KEY_E, false)
	check(main.arsenal.wait_for(1) > 0.0, "E lance la deuxième technique")
	await shot("deux_techniques")
	# A weapon in each hand
	G.add_weapon(Weapons.roll(5, 0.0, 0.0, G.rng, "epee", 2))
	G.equip(G.weapons.size() - 1, 0)
	G.add_weapon(Weapons.roll(5, 0.0, 0.0, G.rng, "hache", 3))
	G.equip(G.weapons.size() - 1, 2)
	mouse(MOUSE_BUTTON_LEFT, true)
	await wait(1.2)
	await shot("deux_mains")
	mouse(MOUSE_BUTTON_LEFT, false)
	check(G.dual(0) and main.player.view._off.visible, "une arme dans chaque main")
	main.player.invincible = 0.0
	main.player.hurt(1e9, 0, Vector2.ZERO)
	await wait(3.0)
	await shot("mort")
	check(await click("Prestige : +1 âme"), "la mort propose le prestige")
	await shot("benediction")
	check(G.boons.size() == 3 and not main.camp.visible, "trois bénédictions attendent un choix")
	await press(KEY_2)
	check(G.blessings.size() == 1 and main.camp.visible, "la touche 2 choisit la deuxième")
	check(G.souls == 1 and G.wave == 1 and G.gold == 0, "on repart de la vague 1 avec 1 âme")
	await shot("autel")
	check(await click("1 âme"), "une amélioration à 1 âme s'achète")
	check(G.souls == 0, "l'âme est dépensée")
	check(await click("Jalons"), "l'autel a une page de jalons")
	await shot("jalons")
	# Starting over
	G.souls = 40
	main._to_title()
	await wait(0.3)
	await click("Options")
	check(await click("Réinitialiser"), "les options proposent d'effacer la progression")
	await shot("effacer")
	await click("Annuler")
	check(G.souls == 40, "annuler n'efface rien")
	await click("Réinitialiser")
	await click("Continuer…")
	check(G.souls == 40, "il faut confirmer deux fois")
	await click("Oui, effacer")
	check(G.souls == 0 and G.prestiges == 0 and main.state == main.State.TITLE, "la progression est effacée, retour au titre")
	# A new place
	G.wave = 6
	var was: int = main.arena.place
	main._enter_camp(0)
	await wait(0.3)
	await press(KEY_ENTER)
	await wait(2.0)
	check(main.arena.place != was and main.player.arena == main.arena and main.horde.alive > 0, "la vague 6 se joue ailleurs")
	await shot("ailleurs")
	print("Tout est bon." if _failed == 0 else "%d échec(s)." % _failed)
	get_tree().quit(1 if _failed else 0)
