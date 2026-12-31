extends Node
## Rules checks. Run: godot --headless --path . res://tests/tests.tscn -- --no-save

var _failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok   " if ok else "ÉCHEC", what])


func _ready() -> void:
	# Every script must at least compile.
	for dir in ["res://scripts", "res://scripts/data", "res://scripts/horde", "res://scripts/player", "res://scripts/ui", "res://scripts/world", "res://scripts/world/places"]:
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

	# Places
	var trips := true
	for run in 40:
		var seen := {}
		for w in range(1, Waves.LAST + 1):
			seen[Waves.place(w, run)] = true
			trips = trips and (w % Waves.STAY != 0 or w == Waves.LAST or Waves.place(w, run) != Waves.place(w + 1, run)) and Waves.place(w, run) == Waves.place(w - (w - 1) % Waves.STAY, run)
		trips = trips and seen.size() == 4 and Waves.place(1, run) == Arena.VILLAGE and Waves.place(Waves.LAST, run) == Arena.CITY
	check(trips, "un nouveau lieu toutes les 5 vagues, les quatre dans chaque expédition")
	var walkable := true
	for which in Arena.PLACES.size():
		var place := Arena.create(which)
		add_child(place)
		var p := place.collide(Vector3(0, 0, 4), 0.4)
		walkable = walkable and Vector2(p.x, p.z - 4.0).length() < 0.1 and place.obstacles.size() > 40
		place.free()
	check(walkable, "chaque lieu se construit et laisse le départ libre")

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

	_levels()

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
	check(offer.size() == 2 and offer[0].id != offer[1].id and G.perk_choices() == offer, "2 perks différents, inchangés tant qu'on n'a pas choisi")
	G.soul_levels = {voie = 1}
	G.take_perk(offer[0])
	check(G.pending == 1 and G.perk_choices().size() == 3, "l'amélioration à 1 000 âmes ajoute un troisième choix")
	G.take_perk(G.perk_choices()[0])
	check(Relics.soul_cost("voie", 0) == 1000 and Relics.SOULS.voie.max == 1, "la troisième voie coûte 1 000 âmes, une seule fois")
	G.soul_levels = {}
	var known := true
	var sizes := {}
	for id in Perks.LIST:
		sizes[Perks.LIST[id].theme] = int(sizes.get(Perks.LIST[id].theme, 0)) + 1
	check(sizes.size() == Perks.THEMES.size() and sizes.values().min() >= 4, "chaque perk a un thème, chaque thème au moins 4 perks")
	for t in Perks.THEMES:
		for key in Perks.THEMES[t].three.keys() + Perks.THEMES[t].six.keys():
			known = known and Stats.TEXT.has(key)
	for id in Relics.SOULS:
		known = known and Relics.BRANCHES.has(Relics.SOULS[id].branch)
		for key in Relics.SOULS[id].get("stats", {}):
			known = known and Stats.TEXT.has(key)
	for id in Relics.BLESSINGS:
		known = known and Stats.TEXT.has(id)
	for m in Relics.MILESTONES:
		for key in m[2]:
			known = known and Stats.TEXT.has(key)
	for id in Perks.LIST:
		for key in Perks.LIST[id].stats:
			known = known and Stats.TEXT.has(key)
	for id in Relics.LIST:
		for key in Relics.LIST[id].stats:
			known = known and Stats.TEXT.has(key) and not Stats.text(key, 1.0).is_empty()

	G.perks = _owned({braise = 2})
	G.compute_stats()
	var burn: float = G.stats.burn
	G.perks = _owned({braise = 2, brasier = 1})
	G.compute_stats()
	check(G.stats.burn == burn + 10 and G.stats.vsburn == 20, "trois perks de feu éveillent l'affinité du feu")
	G.perks = _owned({braise = 5, brasier = 1})
	G.compute_stats()
	check(G.stats.vsburn == 45, "six perks de feu éveillent la maîtrise du feu")
	_grades()
	G.perks = {}
	check(Stats.text("life", -12.0).begins_with("-12") and Stats.text("dmg", 38.0).begins_with("+38"), "un malus s'écrit avec un seul signe")

	# Flat damage, percentages, and what goes past 100 %
	G.reset_run([])
	G.weapons[0].affixes = []
	G.compute_stats()
	var alone: float = G.stats.blow
	G.perks = _owned({lestee = 5})
	G.compute_stats()
	var flat: float = G.stats.blow
	G.perks = _owned({pacte = 2})
	G.compute_stats()
	var percent: float = G.stats.blow
	G.perks = _owned({lestee = 5, pacte = 2})
	G.compute_stats()
	check(flat > alone and percent > alone and G.stats.blow > flat + percent - alone, "dégâts fixes et pourcentages se renforcent")
	var evened := true
	for type in Weapons.TYPES: # the same flat bonus is worth something to all, and never the double
		var gain: float = Weapons.flat_share(type) / Weapons.TYPES[type].dmg
		evened = evened and gain > 0.02 and gain < 0.055
	check(evened, "les dégâts fixes profitent à toutes les armes")
	G.wave = 30
	G.compute_stats()
	var late: float = G.stats.fixed
	G.wave = 1
	G.compute_stats()
	check(late > G.stats.fixed * 8.0, "les dégâts fixes grandissent avec les vagues")
	G.perks = _owned({vif = 40, fatal = 1, jumeau = 9})
	G.compute_stats()
	check(G.stats.crit == 100.0 and G.stats.echo == 100.0 and G.stats.overcrit == 100.0 and G.stats.critd > 60.0, "au-delà de 100 %, critiques et doubles frappes deviennent des supercritiques")
	G.weapons.append(Weapons.roll(1, 0.0, 0.0, G.rng, "feu", 0))
	G.weapons[-1].affixes = []
	G.equipped = [1, -1]
	G.perks = _owned({braise = 2})
	G.compute_stats()
	check(G.stats.burn == 100.0 and G.stats.burnp == 80.0, "embraser avec un bâton de feu renforce ses flammes")
	G.perks = {}

	# Gold
	G.reset_run([])
	G.gain_kills(100, "arc")
	check(G.gold == 100, "un ennemi tué rapporte 1 or")
	G.soul_levels = {dime = 5, solde = 2}
	G.compute_stats()
	G.gold = 0
	for i in 100:
		G.gain_kills(1, "arc")
	check(G.gold == 150, "la dîme de guerre ajoute 10 % d'or par ennemi et par niveau")
	G.wave = 6
	check(G.wave_purse() == 48, "la solde paie 4 or × niveau × vague")
	G.wave = 1

	# Chests: the Œil du destin helps every chest in the same proportion
	G.soul_levels = {destin = 10}
	var ratio := []
	for c in Weapons.CHESTS:
		var bare := Weapons.odds(c.luck)
		var lucky := Weapons.odds(G.luck(c))
		ratio.append((lucky[5] / lucky[0]) / (bare[5] / bare[0]))
	check(ratio.max() - ratio.min() < 0.01 and ratio[0] > 5.0, "l'Œil du destin sert autant dans tous les coffres")
	print("        niveau 10 : chances mythiques ×%.1f dans chaque coffre" % ratio[0])

	# What a run starts with
	G.soul_levels = {bourse = 2, veteran = 2, avis = 1, lignee = 3, heritage = 2}
	G.reset_run([])
	check(G.gold == 60 and G.pending == 2 and G.perk_rerolls == 2 and G.weapon(0).q == 3 and Weapons.level(G.weapon(0)) == 5 and G.relics.values().reduce(func(a, b): return a + b, 0) == 2, "l'autel garnit le départ : or, perks, relances, arme, reliques")
	var first := G.perk_choices()
	check(G.reroll_perks() and G.perk_rerolls == 1 and not G.perk_choices().is_empty() and first.size() == 2, "un second avis relance les perks")
	G.soul_levels = {}
	G.reset_run([])
	G.souls = 100
	G.buy_soul("bourse")
	G.buy_soul("lignee")
	check(G.gold == 20 and G.weapon(0).q == 1, "acheté avant de partir, un bonus de départ compte tout de suite")
	G.soul_levels = {}
	G.reset_run([])

	# Masteries: for good
	var shaped: bool = Talents.TREES.keys().map(str) == Weapons.TYPES.keys().map(str) + [Talents.PAIR]
	var used := {}
	for type in Talents.TREES:
		shaped = shaped and Talents.TREES[type].size() == 3
		for b in Talents.TREES[type]:
			shaped = shaped and b.nodes.size() == Talents.NODES and Techniques.LIST.has(b.nodes[0][3]) and not used.has(b.nodes[0][3])
			used[b.nodes[0][3]] = true
			var points := 0
			for i in Talents.NODES:
				var n: Array = b.nodes[i]
				shaped = shaped and points >= Talents.NEED[i]
				points += n[1]
				for key in n[2]:
					known = known and Stats.TEXT.has(key)
			shaped = shaped and points == 25
	check(known, "chaque bonus de perk, relique ou talent existe et a un texte")
	check(shaped and used.size() == Techniques.LIST.size(), "chaque arbre a 3 voies de 25 points, chacune ouverte par sa propre technique")
	var cast := true
	for id in Techniques.LIST:
		cast = cast and (load("res://scripts/player/casts.gd") as GDScript).get_script_method_list().any(func(m): return m.name == id)
	check(cast, "chaque technique apprise fait quelque chose")
	# Every flag of the trees is read somewhere.
	var code := ""
	for f in ["arsenal", "casts", "player"]:
		code += FileAccess.get_file_as_string("res://scripts/player/%s.gd" % f)
	code += FileAccess.get_file_as_string("res://scripts/g.gd")
	var idle := []
	for type in Talents.TREES:
		for b in Talents.TREES[type]:
			for i in range(1, Talents.NODES):
				if b.nodes[i].size() > 3 and not "has(\"%s\")" % b.nodes[i][3] in code:
					idle.append(b.nodes[i][3])
	check(idle.is_empty(), "chaque talent spécial est appliqué %s" % (idle if not idle.is_empty() else ""))
	check(Talents.level(2_000_000_000) == 50, "la maîtrise plafonne au niveau 50")
	G.mastery = {epee = 2_000_000_000}
	G.talents = {}
	G.compute_stats()
	var plain: float = G.stats.dmg_mult
	check(G.techs(0).is_empty() and not G.learn("epee", 0, 1), "une arme commence sans technique, et chaque voie s'ouvre par la sienne")
	check(G.learn("epee", 0, 0) and G.techs(0) == ["estoc"] and not G.learn("epee", 0, 2), "le premier point apprend la technique de la voie")
	for n in range(1, Talents.NODES):
		for i in Talents.TREES.epee[0].nodes[n][1]:
			G.learn("epee", 0, n)
	check(Talents.branch_points(G.talents.epee[0]) == 25 and G.talent_points("epee") == 25, "une voie complète coûte 25 points")
	check(G.stats.dmg_mult > plain and G.flags.has("perfect") and G.flags.has("crescent"), "les talents comptent avec l'arme en main")
	check(G.learn("epee", 2, 0) and not G.learn("epee", 1, 0) and G.techs(0) == ["estoc", "garde"], "deux techniques au plus : la troisième voie se ferme")
	G.swap_techs("epee")
	check(G.techs(0) == ["garde", "estoc"], "les deux techniques échangent leurs touches")
	G.swap_techs("epee")
	check(not G.learn("arc", 0, 0), "pas de talent sans maîtrise")
	_two_hands()
	G.pending = 0
	G.weapons = [Weapons.starter()]
	G.equipped = [0, -1]
	G.offhand = -1
	G.checkpoint()
	var xp: float = G.xp
	var from := G.level
	G.gain_kills(5000, "epee")
	G.abandon_wave()
	check(G.level == from and G.xp == xp and G.pending == 0, "abandonner une vague rend le niveau du départ")

	G.wave = 11
	G.souls = 0
	G.relics = {pain = 3}
	var kept := Weapons.roll(10, 0.0, 0.0, G.rng, "", 3)
	G.weapons.append(kept)
	check(G.prestige([kept]) == 55 and G.souls == 55, "10 vagues terminées = 55 âmes")
	check(G.boons.size() == 3 and G.boon_waves == 10, "le prestige propose trois bénédictions")
	var boon: String = G.boons[0]
	G.bless(boon)
	G.bless(boon)
	check(is_equal_approx(G.blessings[boon], snappedf(Relics.BLESSINGS[boon].per * 10.0, 0.1)) and G.boons.is_empty(), "une seule bénédiction, à la mesure des vagues terminées")
	G.best_wave = 25
	G.compute_stats()
	check(G.stats.dash == 3.0, "les jalons comptent")
	G.best_wave = 0
	G.blessings = {}
	check(G.wave == 1 and G.gold == 0 and G.relics.is_empty() and G.weapons.size() == 1 and G.level == 1 and G.perks.is_empty(), "le prestige remet l'expédition à zéro")
	check(Talents.spent(G.talents.epee) == 26, "maîtrises et talents survivent au prestige")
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
	check(G.perks.size() == 1 and G.level == 7 and G.perks.forge == [2, 0, 0, 0, 0] and not G.talents.has("arc") and G.talent_points("arc") == Talents.level(900), "une sauvegarde plus ancienne garde ses perks et rend ses points de talent")
	G.apply_save(JSON.parse_string(JSON.stringify({version = 4, perks = {forge = [1, 0, 2, 0, 0]}, talents = {paire = [[1, 3, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0, 0]]}, swapped = {paire = true}, mastery = {paire = 900},
		weapons = [Weapons.starter(), Weapons.roll(3, 0.0, 0.0, rng, "hache", 1)], equipped = [0, -1], offhand = 1})))
	check(G.perks.forge == [1, 0, 2, 0, 0] and G.dual(0) and G.techs(0) == ["tonnerre", "ouragan"], "qualités, deuxième main et techniques se relisent")
	var older := Weapons.roll(20, 0.0, 0.0, rng, "arc", 5)
	older.roll = 1.6
	G.apply_save(JSON.parse_string(JSON.stringify({version = 3, wave = 20, weapons = [older], equipped = [0, -1]})))
	check(is_equal_approx(G.weapon(0).roll, 1.2), "les anciennes armes suivent la nouvelle règle")
	G.apply_save(JSON.parse_string(JSON.stringify({version = 2, souls = 3, soul_levels = {destin = 4, force = 2, vieux = 1}})))
	check(G.souls == 13 and G.soul_levels.size() == 1, "l'Œil du destin de la version 0.2 est remboursé")
	G.apply_save(JSON.parse_string(JSON.stringify({version = 3, souls = 3, soul_levels = {destin = 4}, blessings = {dmg = 6.0, rien = 1}, boons = ["gold", "rien"], boon_waves = 7, revived = 1})))
	check(G.lvl("destin") == 4 and G.blessings.size() == 1 and G.boons == ["gold"] and G.boon_waves == 7 and G.revived == 1, "bénédictions et autel se relisent")
	G.settings.sens = 2.5
	G.reset_progress()
	check(G.souls == 0 and G.soul_levels.is_empty() and G.blessings.is_empty() and G.mastery.is_empty() and G.wave == 1 and G.settings.sens == 2.5, "la remise à zéro efface tout sauf les réglages")
	check(G.num(1234567) == "1 234 567", "format des nombres")
	for id in Bestiary.LIST.size():
		for far in ["", "_far"]:
			var m: Mesh = load("res://models/enemy_%02d%s.res" % [id, far])
			check(m != null and m.has_meta("joints") == (far == ""), "modèle %s%s" % [Bestiary.full_name(id), far])

	_far_models()
	_gestures()

	print("%s" % ("Tout est bon." if _failed == 0 else "%d échec(s)." % _failed))
	get_tree().quit(0 if _failed == 0 else 1)


func _owned(copies: Dictionary) -> Dictionary:
	var out := {}
	for id in copies:
		Perks.add(out, id, 0, copies[id])
	return out


## The level makes the weapon: any common one of level 10 beats any mythic one of level 5 or less.
func _levels() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var was := G.wave
	G.wave = 30
	var worst := INF
	for type in Weapons.TYPES:
		var low := INF
		var high := 0.0
		for i in 600:
			low = minf(low, Weapons.dps(Weapons.roll(10, 0.0, 0.0, rng, type, 0)))
			high = maxf(high, Weapons.dps(Weapons.roll(1 + i % 5, 0.0, 0.0, rng, type, 5)))
		worst = minf(worst, low / high)
	check(worst > 1.0, "la pire arme commune de niveau 10 bat la meilleure mythique de niveau 5 (×%.2f)" % worst)
	var better := true
	for q in 5: # at the same level, quality still matters
		var a := 0.0
		var b := 0.0
		for i in 300:
			a += Weapons.score(Weapons.roll(12, 0.0, 0.0, rng, "hache", q))
			b += Weapons.score(Weapons.roll(12, 0.0, 0.0, rng, "hache", q + 1))
		better = better and b > a * 1.05
	check(better, "à niveau égal, une meilleure qualité reste plus forte")
	var kept := Weapons.roll(40, 0.0, 0.0, rng, "hache", 5)
	G.wave = 1
	check(Weapons.level(kept) == 1 + Weapons.AHEAD, "une arme gardée n'a jamais plus de 4 niveaux d'avance")
	G.wave = was


## Qualities of perks, and the luck that improves them.
func _grades() -> void:
	G.perks = {}
	Perks.add(G.perks, "forge", 0)
	Perks.add(G.perks, "forge", 4)
	check(is_equal_approx(Perks.total(G.perks, "forge").dmg, 15.0 * 4.2) and Perks.count(G.perks, "forge") == 2, "chaque exemplaire d'un perk compte selon sa qualité")
	check(Perks.bonus("pacte", 4).life == -12.0 and Perks.bonus("chute", 4).jump == 1.0, "la qualité n'aggrave pas les malus et ne coupe pas les sauts en deux")
	var seen := [0, 0, 0, 0, 0]
	var lucky := [0, 0, 0, 0, 0]
	var alone := true
	for i in 4000:
		for p in Perks.roll(2, {}, 5, 0.0, G.rng):
			seen[p.q] += 1
			alone = alone and (Perks.stacks(p.id) or p.q == 0)
		for p in Perks.roll(2, {}, 5, 100.0, G.rng):
			lucky[p.q] += 1
	check(seen.min() > 0 and alone and seen[0] > seen[1] and seen[1] > seen[2] and seen[2] > seen[3] and seen[3] > seen[4], "cinq qualités de perks, les meilleures plus rares")
	check(lucky[4] > seen[4] * 4 and lucky[0] < seen[0], "la chance améliore la qualité des perks")
	print("        qualités sans chance : ", seen.map(func(n): return "%.1f %%" % (n / 80.0)), ", chance +100 % : ", lucky.map(func(n): return "%.1f %%" % (n / 80.0)))
	G.perks = {}
	G.compute_stats()
	var base: float = G.stats.chance
	G.soul_levels = {etoile = 4}
	Perks.add(G.perks, "trefle")
	G.weapons[0].affixes = [{id = "chance", val = 10}]
	G.compute_stats()
	check(G.stats.chance == base + 20 + 14 + 10, "la chance vient des armes, de l'autel et des perks")
	G.soul_levels = {}
	G.weapons[0].affixes = []


## A one-handed weapon in each hand.
func _two_hands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	G.weapons = [Weapons.starter(), Weapons.roll(1, 0.0, 0.0, rng, "hache", 0), Weapons.roll(1, 0.0, 0.0, rng, "arc", 0), Weapons.roll(1, 0.0, 0.0, rng, "marteau", 2)]
	G.equipped = [0, -1]
	G.offhand = -1
	G.equip(2, 2)
	check(G.offhand == -1, "un arc ne se tient pas d'une main")
	G.equip(1, 2)
	check(G.dual(0) and not G.dual(1) and G.kind(0) == Talents.PAIR and G.techs(0).is_empty() and G.stats.blows[0] != G.stats.blows[1], "deux armes à une main ont leur propre maîtrise")
	G.equip(1, 0)
	check(G.equipped[0] == 1 and G.offhand == 0, "les deux mains s'échangent")
	G.equip(3, 2)
	G.drop_weapon(0)
	check(G.offhand == 2 and G.off(0).type == "marteau" and G.weapon(0).type == "hache", "jeter une arme ne change pas l'autre main")
	G.drop_weapon(G.offhand)
	check(G.weapons.size() == 3, "une arme tenue ne se jette pas")
	G.gain_kills(20, G.kind(0))
	check(G.mastery_level(Talents.PAIR) == 1 and G.learn(Talents.PAIR, 1, 0) and G.techs(0) == ["mille"], "les deux armes font progresser leur propre arbre")
	G.equip(1, 0)
	check(G.offhand == -1 and G.kind(0) == "arc", "une arme à deux mains libère l'autre")


## Every blow lands with the cutting edge first, near the middle of the view, without a jolt.
func _gestures() -> void:
	var edge := true
	var centred := true
	var smooth := true
	for style in Gestures.SWINGS:
		for i in Gestures.SWINGS[style].size():
			var keys := Gestures.path(style, i)
			for paired in [style.begins_with("twin")]:
				var rest: Array = ViewModel.PAIRED[0] if paired else ViewModel.REST[{slash = "epee", smash = "marteau", thrust = "lance"}.get(style, "hache")]
				var home := Transform3D(Gestures.aim(rest[1], rest[2]), rest[0])
				var last := Gestures.at(keys, 0.0, home, home)
				var pace := 0.0
				for s in range(1, 201):
					var k := s / 200.0
					var pose := Gestures.at(keys, k, home, home)
					var way := pose * Vector3(0, 0.6, 0) - last * Vector3(0, 0.6, 0)
					if style != "thrust" and k > 0.34 and k < 0.47:
						edge = edge and pose.basis.x.dot(way.normalized()) > 0.85
					if is_equal_approx(k, Gestures.HIT):
						var tip := pose * Vector3(0, 0.6, 0)
						centred = centred and absf(tip.x / tip.z) < 0.35 and tip.z < -0.9
					smooth = smooth and way.length() < 0.11 and absf(way.length() - pace) < 0.02
					pace = way.length()
					last = pose
	check(edge, "en mêlée, c'est toujours le tranchant qui frappe")
	check(centred and smooth, "chaque coup passe devant soi, sans à-coup")


## The models seen from afar must cover the detailed ones: in v0.4.0, whole bodies had vanished.
func _far_models() -> void:
	for id in Bestiary.LIST.size():
		var full: Array = (load("res://models/enemy_%02d.res" % id) as Mesh).surface_get_arrays(0)
		var far: Array = (load("res://models/enemy_%02d_far.res" % id) as Mesh).surface_get_arrays(0)
		var cell: float = Bestiary.LIST[id].height * 0.045
		var filled := {}
		var v: PackedVector3Array = far[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = far[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var a := v[idx[t]]
			var b := v[idx[t + 1]] - a
			var c := v[idx[t + 2]] - a
			var steps := ceili(maxf(b.length(), maxf(c.length(), (b - c).length())) / cell) + 1
			for i in steps + 1:
				for j in steps + 1 - i:
					filled[Vector3i(((a + b * i / steps + c * j / steps) / cell).floor())] = true
		var bare := 0
		var seen := 0
		var points: PackedVector3Array = full[Mesh.ARRAY_VERTEX]
		for i in range(0, points.size(), 5):
			var at := Vector3i((points[i] / cell).floor())
			var found := false
			for n in 27:
				@warning_ignore("integer_division")
				if filled.has(at + Vector3i(n % 3 - 1, n / 3 % 3 - 1, n / 9 - 1)):
					found = true
					break
			seen += 1
			bare += 0 if found else 1
		check(bare < seen * 0.02, "modèle lointain complet : %s (%.1f %% de manque)" % [Bestiary.full_name(id), 100.0 * bare / seen])
