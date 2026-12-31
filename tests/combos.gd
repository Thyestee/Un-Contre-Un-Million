extends Node
## Every weapon with every branch of its talents and every theme of perks, on real enemies.
## Needs a graphics card. Run: godot --path . res://tests/combos.tscn -- --no-save [--type=foudre]

class Errors extends Logger:
	var count := 0
	func _log_error(_f: String, _file: String, _line: int, _code: String, why: String, _ed: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			count += 1
			print("    erreur : ", why)

const SPAN := 1.6 # simulated seconds per combination
var main: Node3D
var _failed := 0
var _sum := 0.0
var _hits := [0, 0, 0]
var _log := Errors.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok   " if ok else "ÉCHEC", what])


## Fights for `span` simulated seconds and returns the damage per second.
func fight(span: float, technique := true, tweak := {}) -> float:
	main.arsenal.reset()
	main.arsenal._cd = 0.0
	main.player.refresh_weapon()
	G.stats.merge(tweak, true)
	await get_tree().create_timer(0.25).timeout # leftovers of the previous one
	_sum = 0.0
	_hits = [0, 0, 0]
	var t := 0.0
	while t < span:
		main.player.hp = G.stats.max_hp
		main.player.invincible = 1.0
		main.player.position = Vector3(0, Arena.ground(0, 4), 4)
		var to: Vector3 = main.horde.near_dir
		main.player.yaw = atan2(-to.x, -to.z)
		main.player.pitch = -atan2(0.6, maxf(main.horde.near_dist, 0.8))
		main.arsenal.attack()
		if technique:
			for i in 2:
				main.arsenal.special(i)
		await get_tree().process_frame
		t += get_process_delta_time()
	return _sum / t


func arm(type: String) -> void:
	var w := Weapons.roll(20, 0.0, 0.0, G.rng, type if type != Talents.PAIR else "hache", 0)
	w.affixes = []
	w.roll = 1.0
	G.weapons = [w]
	G.equipped = [0, -1]
	G.offhand = -1
	if type == Talents.PAIR:
		G.weapons = [w, w.duplicate(true)]
		G.weapons[0].type = "hache"
		G.weapons[1].type = "epee"
		G.offhand = 1
	G.perks = {}
	G.talents = {}
	G.relics = {}
	G.compute_stats()


func crowd(n: int) -> void:
	var counts := PackedInt32Array()
	counts.resize(Bestiary.LIST.size())
	counts[11] = n
	main.horde.start_wave(counts, Vector3(1e9, 0.0, 3.0))
	await get_tree().create_timer(7.0).timeout


func _ready() -> void:
	OS.add_logger(_log)
	G.persist = false
	G.args["keep-running"] = true
	G.args["autoplay"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	main.set_process(true)
	for c in main.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("autoplay.gd"):
			c.queue_free()
	Engine.time_scale = 3.0
	G.wave = 20
	main._enter_camp()
	main._start_wave()
	main.horde.enemy_hit.connect(func(_p, d, crit, _c):
		_sum += d
		_hits[crit] += 1)

	# One target: the ray is worth what the bolts were, 25 x 1.7 blows and three jumps at 55 %.
	await crowd(1)
	arm("foudre")
	var dps: float = await fight(12.0, false)
	var due: float = G.stats.blow * 1.7 * (1.0 + 3 * 0.55) * (1.0 + 0.05 * 0.6)
	check(absf(dps / due - 1.0) < 0.08, "le rayon vaut les anciens éclairs : %.0f dégâts par seconde pour %.0f" % [dps, due])
	arm("epee")
	dps = await fight(4.0, false, {crit = 100.0, overcrit = 100.0})
	check(_hits[2] > 3 and _hits[0] + _hits[1] == 0, "tous les coups peuvent devenir des supercritiques")
	due = G.stats.blow * pow(1.0 + G.stats.critd / 100.0, 2.0)
	check(absf(_sum / _hits[2] / due - 1.0) < 0.06, "un supercritique applique deux fois les dégâts critiques")

	await crowd(400)
	for type in Talents.TREES:
		if G.args.has("type") and G.args.type != type:
			continue
		arm(type)
		var bare: float = await fight(SPAN)
		var line := PackedStringArray()
		var ok := bare > 0.0
		for b in 3:
			arm(type)
			G.talents = {type: Talents.blank()}
			for n in Talents.NODES:
				G.talents[type][b][n] = Talents.TREES[type][b].nodes[n][1]
			G.compute_stats()
			var x: float = await fight(SPAN) / bare
			ok = ok and x > 0.7
			line.append("%s ×%.1f" % [Talents.TREES[type][b].name, x])
		for theme in Perks.THEMES:
			arm(type)
			for id in Perks.LIST:
				if Perks.LIST[id].theme == theme:
					Perks.add(G.perks, id, 0, maxi(1, mini(3, Perks.LIST[id].get("max", 3))))
			G.compute_stats()
			var x: float = await fight(SPAN) / bare
			ok = ok and x > 0.7
			line.append("%s ×%.1f" % [Perks.THEMES[theme].name, x])
		for id in Perks.LIST: # everything at once
			G.perks.erase(id)
			Perks.add(G.perks, id, 0, maxi(1, mini(4, Perks.LIST[id].get("max", 4))))
		G.compute_stats()
		var all: float = await fight(SPAN) / bare
		ok = ok and all > 3.0 and is_finite(all)
		check(ok, "%s : %s, tout ×%.0f" % [Talents.label(type), ", ".join(line), all])
	check(_log.count == 0, "aucune erreur pendant les combats")
	print("%s" % ("Tout est bon." if _failed == 0 else "%d échec(s)." % _failed))
	OS.remove_logger(_log)
	get_tree().quit(0 if _failed == 0 else 1)
