extends Node
## Rules checks. Run: godot --headless --path . res://tests/tests.tscn -- --no-save

var _failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok   " if ok else "ÉCHEC", what])


func _ready() -> void:
	# Every script must at least compile.
	for dir in ["res://scripts", "res://scripts/data", "res://scripts/horde", "res://scripts/player", "res://scripts/ui", "res://scripts/world"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				check((load(dir.path_join(f)) as GDScript).can_instantiate(), "compile " + f)

	check(Waves.count(1) == 10, "la première vague compte 10 ennemis")
	check(Waves.count(Waves.LAST) == 1_000_000, "la dernière vague compte 1 000 000 d'ennemis")
	var sums := true
	var grows := true
	for w in range(1, Waves.LAST + 1):
		for run in 5:
			var total := 0
			for n in Waves.compose(w, run * 991):
				total += n
				sums = sums and n >= 0
			sums = sums and total == Waves.count(w)
		grows = grows and (w == 1 or Waves.count(w) > Waves.count(w - 1))
	check(sums, "la composition de chaque vague fait exactement le bon total")
	check(grows, "chaque vague est plus grande que la précédente")
	var last := Waves.compose(Waves.LAST, 3)
	check(not 0 in last, "la vague finale réunit les 20 classes")
	check([Waves.souls(0), Waves.souls(1), Waves.souls(2), Waves.souls(3), Waves.souls(50)] == [0, 1, 3, 6, 1275], "âmes : 1, puis 2 de plus, puis 3 de plus...")

	var races := {}
	for e in Bestiary.LIST:
		races[e.race] = races.get(e.race, 0) + 1
	check(races == {0: 4, 1: 4, 2: 4, 3: 4, 4: 4}, "4 classes pour chacune des 5 races")

	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var good := true
	for q in 6:
		for i in 200:
			var w := Weapons.roll(20, 0.0, 0.0, rng, "", q)
			var ids := {}
			for a in w.affixes:
				ids[a.id] = true
			good = good and w.affixes.size() == q + 1 and ids.size() == q + 1 and (w.power != "") == (q >= 4)
	check(good, "une qualité de plus = un affixe de plus, sans doublon")
	var a0 := Weapons.odds(0.0)
	var a1 := Weapons.odds(3.0)
	check(a1[5] > a0[5] and a1[4] > a0[4] and a1[3] > a0[3] and a1[0] < a0[0], "la chance favorise les hautes qualités")
	print("        chances sans âmes  : ", Array(a0).map(func(x): return "%.2f %%" % (x * 100)))
	print("        chances +300 %     : ", Array(a1).map(func(x): return "%.2f %%" % (x * 100)))

	G.gold = 1_000_000
	G.wave = 30
	var before := G.gold
	var found := G.gamble(2, 10)
	check(found.size() == 10 and before - G.gold == 10 * G.chest_price(Weapons.CHESTS[2]), "10 coffres payés au bon prix")
	G.gamble(0, 40)
	check(G.weapons.size() == G.BAG_SIZE, "le sac est plafonné")
	check(G.gamble(4, 1).is_empty(), "un coffre verrouillé ne s'achète pas")
	G.equip(3, 1)
	var second: Dictionary = G.weapon(1)
	G.drop_weapon(1)
	check(G.weapon(1) == second, "jeter une arme ne change pas celle en main")
	G.equip(G.equipped[1], 0)
	check(G.equipped[0] >= 0 and G.equipped[0] != G.equipped[1], "la même arme n'occupe pas les deux mains")

	G.wave = 11
	G.souls = 0
	G.relics = {pain = 3}
	var kept: Dictionary = G.weapons[4]
	check(G.prestige([kept]) == 55 and G.souls == 55, "10 vagues terminées = 55 âmes")
	check(G.wave == 1 and G.gold == 0 and G.relics.is_empty() and G.weapons.size() == 1, "le prestige remet l'expédition à zéro")
	G.souls = 1000
	G.buy_soul("coffre")
	G.weapons.append(kept)
	G.prestige([kept, kept])
	check(G.weapons.size() == 2 and G.weapon(0) == kept, "le coffre ancestral garde une arme, déjà en main")
	check(G.lvl("coffre") == 1, "les améliorations survivent au prestige")

	G.gold = 777
	var copy = JSON.parse_string(JSON.stringify({souls = 12, gold = 34, wave = 5, weapons = G.weapons, equipped = G.equipped, relics = {os = 2}, soul_levels = {destin = 3}, offers = []}))
	G.apply_save(copy)
	check(G.gold == 34 and G.wave == 5 and G.weapon(0).name == kept.name and G.lvl("destin") == 3, "la sauvegarde se relit")
	G.compute_stats()
	check(G.stats.boom >= 18.0, "les reliques relues comptent dans les caractéristiques")
	check(G.num(1234567) == "1 234 567", "format des nombres")
	for id in Bestiary.LIST.size():
		var m := EnemyModels.build(id)
		if id % 5 == 0:
			print("        %s : %d triangles" % [Bestiary.full_name(id), m.surface_get_array_index_len(0) / 3])

	print("%s" % ("Tout est bon." if _failed == 0 else "%d échec(s)." % _failed))
	get_tree().quit(0 if _failed == 0 else 1)
