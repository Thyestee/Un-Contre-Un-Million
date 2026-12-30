class_name Perks
## One perk per level gained, chosen among a few random ones. Lost at the end of the run.

# q: rarity (index in Weapons.QUALITIES). max: how many times it can be taken (0 = no limit).
const LIST := {
	forge = {name = "Bras de forge", q = 0, icon = "💪", stats = {dmg = 15}},
	cadence = {name = "Cadence", q = 0, icon = "🥁", stats = {speed = 9}},
	chene = {name = "Peau de chêne", q = 0, icon = "🌳", stats = {life = 18}},
	cuir = {name = "Cuir bouilli", q = 0, icon = "🛡", stats = {armor = 14}},
	pas = {name = "Pas léger", q = 0, icon = "👣", max = 6, stats = {move = 7}},
	allonge = {name = "Longue allonge", q = 0, icon = "📏", max = 6, stats = {reach = 10}},
	vif = {name = "Œil vif", q = 0, icon = "👁", stats = {crit = 6}},
	etude = {name = "Esprit d'étude", q = 1, icon = "📖", max = 5, stats = {xp = 15}},
	ampleur = {name = "Grands gestes", q = 1, icon = "🌀", stats = {area = 10}},
	technique = {name = "Technique secrète", q = 1, icon = "📜", stats = {cdr = 10, special = 20}},
	sang = {name = "Sang chaud", q = 1, icon = "🩸", max = 8, stats = {leech = 3, regen = 0.3}},
	braise = {name = "Lame de braise", q = 1, icon = "🔥", stats = {burn = 15, burnp = 25}},
	givre = {name = "Souffle froid", q = 1, icon = "❄", max = 5, stats = {frost = 15, dmg = 6}},
	coup = {name = "Coup de grâce", q = 1, icon = "🎯", stats = {critd = 40}},
	jumeau = {name = "Double tranchant", q = 2, icon = "⚔", stats = {echo = 14}},
	poudre = {name = "Poudre noire", q = 2, icon = "💥", max = 8, stats = {boom = 9}},
	etincelle = {name = "Doigts d'orage", q = 2, icon = "⚡", max = 8, stats = {shock = 12}},
	faucheuse = {name = "Faucheuse", q = 2, icon = "💀", max = 4, stats = {exec = 6}},
	frenesie = {name = "Frénésie", q = 2, icon = "😤", max = 5, stats = {frenzy = 18}},
	rempart = {name = "Dernier rempart", q = 2, icon = "🏰", max = 3, stats = {rampart = 20, life = 10}},
	colere = {name = "Colère rentrée", q = 2, icon = "😡", max = 4, stats = {rage = 35}},
	percee = {name = "Percée explosive", q = 2, icon = "💨", max = 4, stats = {dashburst = 150, dash = 1}},
	ronces = {name = "Armure de ronces", q = 2, icon = "🌵", max = 4, stats = {thorns = 1, armor = 10}},
	ballet = {name = "Ballet d'acier", q = 3, icon = "🗡", max = 4, stats = {orbit = 1}},
	orage = {name = "Appel de l'orage", q = 3, icon = "🌩", max = 4, stats = {storm = 1}},
	comete = {name = "Pluie d'étoiles", q = 3, icon = "☄", max = 4, stats = {meteor = 1}},
	titan = {name = "Force du titan", q = 4, icon = "🗿", stats = {dmg = 35, life = 30, area = 15}},
	heros = {name = "Destin de héros", q = 4, icon = "👑", stats = {speed = 20, crit = 12, critd = 50}},
}
const WEIGHTS := [100.0, 70.0, 38.0, 12.0, 4.0]

## Flat bonus of every level on top of its perk.
const PER_LEVEL := {dmg = 2.0, life = 2.0}


## Kills needed to go from `level` to the next one.
static func need(level: int) -> int:
	return roundi(8.0 * pow(1.2, level - 1))


static func roll(count: int, owned: Dictionary, level: int, rng: RandomNumberGenerator) -> Array:
	var picks := []
	while picks.size() < count:
		var table := {}
		var total := 0.0
		for id in LIST:
			var p: Dictionary = LIST[id]
			if id in picks or (p.get("max", 0) > 0 and owned.get(id, 0) >= p.max):
				continue
			table[id] = WEIGHTS[p.q] * pow(1.0 + 0.015 * level, p.q)
			total += table[id]
		var pick := rng.randf() * total
		for id in table:
			pick -= table[id]
			if pick <= 0.0:
				picks.append(id)
				break
	return picks
