class_name Perks
## One perk per level gained, chosen among a few random ones. Lost at the end of the run.
## Every perk belongs to a theme: three, then six perks of one theme wake its affinities.

const THEMES := {
	feu = {name = "Feu", icon = "🔥", color = Color("ff7a3a"), three = {burn = 10, burnp = 50}, six = {vsburn = 25, boom = 8}},
	givre = {name = "Givre", icon = "❄", color = Color("7fd6ff"), three = {frost = 10, vsfrost = 15}, six = {winter = 1, armor = 15}},
	foudre = {name = "Foudre", icon = "⚡", color = Color("ffe066"), three = {shock = 10}, six = {storm = 1, chain = 1}},
	sang = {name = "Sang", icon = "🩸", color = Color("e2455a"), three = {leech = 4}, six = {rage = 40, frenzy = 15}},
	acier = {name = "Acier", icon = "🛡", color = Color("b4c2d6"), three = {armor = 20, flat = 4}, six = {orbit = 1, rampart = 15}},
	chasse = {name = "Chasse", icon = "🎯", color = Color("9acd5a"), three = {crit = 8}, six = {exec = 8, critd = 40}},
	vent = {name = "Vent", icon = "💨", color = Color("a8e6cf"), three = {move = 8, speed = 8}, six = {dash = 1, echo = 12}},
	fortune = {name = "Fortune", icon = "💰", color = Color("f7c63b"), three = {gold = 20}, six = {greed = 6, goldwave = 15}},
	esprit = {name = "Esprit", icon = "👻", color = Color("b98cf0"), three = {cdr = 12, xp = 10}, six = {wisp = 1, special = 40}},
}

# q: rarity (index in Weapons.QUALITIES). max: how many times it can be taken (0 = no limit).
const LIST := {
	braise = {name = "Lame de braise", theme = "feu", q = 1, icon = "🔥", stats = {burn = 15, burnp = 25}},
	brasier = {name = "Brasier", theme = "feu", q = 1, icon = "🏮", max = 6, stats = {vsburn = 20}},
	poudre = {name = "Poudre noire", theme = "feu", q = 2, icon = "💥", max = 8, stats = {boom = 9}},
	trainee = {name = "Traînée de braise", theme = "feu", q = 2, icon = "👟", max = 4, stats = {emberstep = 80}},
	comete = {name = "Pluie d'étoiles", theme = "feu", q = 3, icon = "☄", max = 4, stats = {meteor = 1}},

	givre = {name = "Souffle froid", theme = "givre", q = 1, icon = "❄", max = 5, stats = {frost = 15, flat = 2}},
	briseglace = {name = "Brise-glace", theme = "givre", q = 1, icon = "⛏", max = 6, stats = {vsfrost = 25}},
	carapace = {name = "Carapace de gel", theme = "givre", q = 2, icon = "🧊", max = 4, stats = {chill = 1, armor = 10}},
	hiver = {name = "Hiver ambulant", theme = "givre", q = 3, icon = "🌨", max = 4, stats = {winter = 1}},

	etincelle = {name = "Doigts d'orage", theme = "foudre", q = 2, icon = "⚡", max = 8, stats = {shock = 12}},
	dynamo = {name = "Dynamo", theme = "foudre", q = 1, icon = "🔋", max = 4, stats = {spark = 1}},
	survolt = {name = "Survoltage", theme = "foudre", q = 1, icon = "🔌", max = 6, stats = {flat = 3, shock = 6}},
	orage = {name = "Appel de l'orage", theme = "foudre", q = 3, icon = "🌩", max = 4, stats = {storm = 1}},

	sang = {name = "Sang chaud", theme = "sang", q = 1, icon = "🩸", max = 8, stats = {leech = 3, regen = 0.3}},
	pacte = {name = "Pacte de sang", theme = "sang", q = 1, icon = "📕", max = 4, stats = {dmg = 38, life = -12}},
	vampire = {name = "Faim de vampire", theme = "sang", q = 2, icon = "🦇", max = 3, stats = {lowleech = 80, leech = 1}},
	frenesie = {name = "Frénésie", theme = "sang", q = 2, icon = "😤", max = 5, stats = {frenzy = 18}},
	colere = {name = "Colère rentrée", theme = "sang", q = 2, icon = "😡", max = 4, stats = {rage = 35}},

	forge = {name = "Bras de forge", theme = "acier", q = 0, icon = "💪", stats = {dmg = 15}},
	chene = {name = "Peau de chêne", theme = "acier", q = 0, icon = "🌳", stats = {life = 18}},
	cuir = {name = "Cuir bouilli", theme = "acier", q = 0, icon = "🛡", stats = {armor = 14}},
	lestee = {name = "Arme lestée", theme = "acier", q = 0, icon = "⚓", stats = {flat = 4}},
	runes = {name = "Runes de guerre", theme = "acier", q = 2, icon = "🪬", stats = {flat = 7, armor = 6}},
	racine = {name = "Enraciné", theme = "acier", q = 1, icon = "🌲", max = 4, stats = {rooted = 25}},
	rempart = {name = "Dernier rempart", theme = "acier", q = 2, icon = "🏰", max = 3, stats = {rampart = 20, life = 10}},
	ronces = {name = "Armure de ronces", theme = "acier", q = 2, icon = "🌵", max = 4, stats = {thorns = 1, armor = 10}},
	ballet = {name = "Ballet d'acier", theme = "acier", q = 3, icon = "🗡", max = 4, stats = {orbit = 1}},
	titan = {name = "Force du titan", theme = "acier", q = 4, icon = "🗿", stats = {dmg = 35, life = 30, area = 15}},

	vif = {name = "Œil vif", theme = "chasse", q = 0, icon = "👁", stats = {crit = 6}},
	allonge = {name = "Longue allonge", theme = "chasse", q = 0, icon = "📏", max = 6, stats = {reach = 10}},
	verts = {name = "Chasseur de peaux-vertes", theme = "chasse", q = 1, icon = "👺", max = 4, stats = {vgreen = 25}},
	morts = {name = "Briseur d'os", theme = "chasse", q = 1, icon = "🦴", max = 4, stats = {vdead = 25}},
	geants = {name = "Tueur de géants", theme = "chasse", q = 1, icon = "👹", max = 4, stats = {vgiant = 50}},
	coup = {name = "Coup de grâce", theme = "chasse", q = 1, icon = "🎯", stats = {critd = 40}},
	faucheuse = {name = "Faucheuse", theme = "chasse", q = 2, icon = "💀", max = 4, stats = {exec = 6}},
	fatal = {name = "Instant fatal", theme = "chasse", q = 3, icon = "✴", max = 3, stats = {overcrit = 8, crit = 8}},
	heros = {name = "Destin de héros", theme = "chasse", q = 4, icon = "👑", stats = {speed = 20, crit = 12, critd = 50}},

	cadence = {name = "Cadence", theme = "vent", q = 0, icon = "🥁", stats = {speed = 9}},
	pas = {name = "Pas léger", theme = "vent", q = 0, icon = "👣", max = 6, stats = {move = 7}},
	ampleur = {name = "Grands gestes", theme = "vent", q = 1, icon = "🌀", stats = {area = 10}},
	elan = {name = "Élan", theme = "vent", q = 1, icon = "🐎", max = 5, stats = {momentum = 18}},
	chute = {name = "Chute du faucon", theme = "vent", q = 2, icon = "🦅", max = 3, stats = {stomp = 1, jump = 1}},
	jumeau = {name = "Double tranchant", theme = "vent", q = 2, icon = "⚔", stats = {echo = 14}},
	percee = {name = "Percée explosive", theme = "vent", q = 2, icon = "🌪", max = 4, stats = {dashburst = 150, dash = 1}},

	detrousseur = {name = "Détrousseur", theme = "fortune", q = 0, icon = "👛", stats = {gold = 12}},
	prime = {name = "Prime de guerre", theme = "fortune", q = 1, icon = "📯", max = 6, stats = {goldwave = 20}},
	mercenaire = {name = "Solde du mercenaire", theme = "fortune", q = 1, icon = "🪙", max = 6, stats = {gold = 8, flat = 3.5}},
	avarice = {name = "Avarice", theme = "fortune", q = 2, icon = "🐉", max = 4, stats = {greed = 7}},

	etude = {name = "Esprit d'étude", theme = "esprit", q = 1, icon = "📖", max = 5, stats = {xp = 15}},
	technique = {name = "Technique secrète", theme = "esprit", q = 1, icon = "📜", stats = {cdr = 10, special = 20}},
	moisson = {name = "Moisson d'âmes", theme = "esprit", q = 2, icon = "🌾", max = 4, stats = {harvest = 1.5}},
	follets = {name = "Feux follets", theme = "esprit", q = 2, icon = "👻", max = 5, stats = {wisp = 1}},
	revenant = {name = "Revenant", theme = "esprit", q = 4, icon = "⚰", max = 1, stats = {revive = 1, dmg = 15}},
}
const WEIGHTS := [100.0, 70.0, 38.0, 12.0, 4.0]

## Flat bonus of every level on top of its perk.
const PER_LEVEL := {dmg = 2.0, life = 2.0}


## Kills needed to go from `level` to the next one.
static func need(level: int) -> int:
	return roundi(8.0 * pow(1.2, level - 1))


## How many perks of each theme are owned.
static func themes(owned: Dictionary) -> Dictionary:
	var out := {}
	for id in owned:
		var t: String = LIST[id].theme
		out[t] = int(out.get(t, 0)) + int(owned[id])
	return out


## Everything the perks give, affinities included.
static func add_to(stats: Dictionary, owned: Dictionary) -> void:
	for id in owned:
		for key in LIST[id].stats:
			stats[key] += LIST[id].stats[key] * owned[id]
	var count := themes(owned)
	for t in count:
		for step in [[3, "three"], [6, "six"]]:
			if count[t] >= step[0]:
				for key in THEMES[t][step[1]]:
					stats[key] += THEMES[t][step[1]][key]


## Rare perks show up more as levels go, and themes already begun come back a little more often.
static func roll(count: int, owned: Dictionary, level: int, rng: RandomNumberGenerator) -> Array:
	var picks := []
	var begun := themes(owned)
	while picks.size() < count:
		var table := {}
		var total := 0.0
		for id in LIST:
			var p: Dictionary = LIST[id]
			if id in picks or (p.get("max", 0) > 0 and owned.get(id, 0) >= p.max):
				continue
			table[id] = WEIGHTS[p.q] * pow(1.0 + 0.015 * level, p.q) * (1.0 + 0.15 * mini(begun.get(p.theme, 0), 6))
			total += table[id]
		var pick := rng.randf() * total
		for id in table:
			pick -= table[id]
			if pick <= 0.0:
				picks.append(id)
				break
	return picks
