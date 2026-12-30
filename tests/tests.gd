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
	check(not last.has(0), "la vague finale réunit toutes les classes")
	check([Waves.souls(0), Waves.souls(1), Waves.souls(2), Waves.souls(3), Waves.souls(50)] == [0, 1, 3, 6, 1275], "âmes : 1, puis 2 de plus, puis 3 de plus...")

	var races := {}
	for e in Bestiary.LIST:
		races[e.race] = races.get(e.race, 0) + 1
	check(races.size() == 5 and races.values().min() >= 2, "plusieurs classes pour chacune des 5 races")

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

	# Levels and perks: only for the run
	G.reset_run([])
	G.persist = false
	G.gain_kills(Perks.need(1) + Perks.need(2), "arc")
	check(G.level == 3 and G.pending == 2, "les ennemis tués font monter de niveau")
	var offer := G.perk_choices()
	check(offer.size() == 2 and offer[0] != offer[1] and G.perk_choices() == offer, "2 perks différents, inchangés tant qu'on n'a pas choisi")
	G.soul_levels = {voie = 1}
	G.take_perk(offer[0])
	check(G.pending == 1 and G.perk_choices().size() == 3, "l'amélioration à 1 000 âmes ajoute un troisième choix")
	G.take_perk(G.perk_choices()[0])
	check(Relics.soul_cost("voie", 0) == 1000 and Relics.SOULS.voie.max == 1, "la troisième voie coûte 1 000 âmes, une seule fois")
	G.soul_levels = {}
	var known := true
	for id in Perks.LIST:
		for key in Perks.LIST[id].stats:
			known = known and Stats.TEXT.has(key)
	for id in Relics.LIST:
		for key in Relics.LIST[id].stats:
			known = known and Stats.TEXT.has(key) and not Stats.text(key, 1.0).is_empty()

	# Masteries: for good
	var shaped: bool = Talents.TREES.keys() == Weapons.TYPES.keys()
	for type in Talents.TREES:
		shaped = shaped and Talents.TREES[type].size() == 3
		for b in Talents.TREES[type]:
			shaped = shaped and b.nodes.size() == 5
			for n in b.nodes:
				for key in n[2]:
					known = known and Stats.TEXT.has(key)
	check(known, "chaque bonus de perk, relique ou talent existe et a un texte")
	check(shaped, "chaque type d'arme a 3 spécialisations de 5 talents")
	check(Talents.level(2_000_000_000) == 50, "la maîtrise plafonne au niveau 50")
	G.mastery = {epee = 2_000_000_000}
	G.talents = {}
	var plain: float = G.stats.dmg_mult
	check(not G.learn("epee", 0, 4), "le dernier talent demande 20 points dans sa voie")
	for n in 4:
		for i in 5:
			G.learn("epee", 0, n)
	check(G.learn("epee", 0, 4) and not G.learn("epee", 0, 4) and G.talent_points("epee") == 29, "une voie complète coûte 21 points")
	check(G.stats.dmg_mult > plain and G.stats.perfect > 0, "les talents comptent avec l'arme en main")
	check(not G.learn("arc", 0, 1), "pas de talent sans maîtrise")
	G.checkpoint()
	var xp: float = G.xp
	G.gain_kills(5000, "epee")
	G.abandon_wave()
	check(G.level == 3 and G.xp == xp and G.pending == 0, "abandonner une vague rend le niveau du départ")

	G.wave = 11
	G.souls = 0
	G.relics = {pain = 3}
	var kept := Weapons.roll(10, 0.0, 0.0, G.rng, "", 3)
	G.weapons.append(kept)
	check(G.prestige([kept]) == 55 and G.souls == 55, "10 vagues terminées = 55 âmes")
	check(G.wave == 1 and G.gold == 0 and G.relics.is_empty() and G.weapons.size() == 1 and G.level == 1 and G.perks.is_empty(), "le prestige remet l'expédition à zéro")
	check(Talents.spent(G.talents.epee) == 21, "maîtrises et talents survivent au prestige")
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
	var v1 := []
	for i in 20:
		v1.append(i)
	G.apply_save({souls = 5, kills_by_class = v1, settings = {fov = 80.0}})
	check(Array(G.kills_by_class) == Bestiary.FROM_V1 and G.settings.fov == 100.0 and G.level == 1, "une sauvegarde de la version 0.1 se convertit")
	G.apply_save({run_kills = 100, level = 1, pending = 0})
	check(G.level > 5 and G.pending == G.level - 1, "une expédition de la version 0.1 en cours reçoit ses niveaux")
	G.apply_save(JSON.parse_string(JSON.stringify({version = 2, perks = {forge = 2, inconnu = 1}, level = 7, talents = {arc = [[5, 1, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]}, mastery = {arc = 900}})))
	check(G.perks.size() == 1 and G.level == 7 and G.talents.arc[0][1] == 1 and Talents.spent(G.talents.arc) == 6, "niveau, perks et talents se relisent")
	check(G.num(1234567) == "1 234 567", "format des nombres")
	for id in Bestiary.LIST.size():
		for far in ["", "_far"]:
			var m: Mesh = load("res://models/enemy_%02d%s.res" % [id, far])
			check(m != null and m.has_meta("joints") == (far == ""), "modèle %s%s" % [Bestiary.full_name(id), far])

	print("%s" % ("Tout est bon." if _failed == 0 else "%d échec(s)." % _failed))
	get_tree().quit(0 if _failed == 0 else 1)
