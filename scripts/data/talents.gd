class_name Talents
## Weapon masteries: kills made with a type of weapon raise its level (50 at most), and each level
## gives one point to spend in the three specialisations of that type. Masteries are permanent.

const MAX_LEVEL := 50
const PER_TIER := 5 # points needed in a branch to open its next talent

# Each talent: name, ranks, bonuses per rank.
const TREES := {
	epee = [
		{name = "Duelliste", icon = "🎯", nodes = [["Fil aiguisé", 5, {dmg = 5}], ["Point faible", 5, {crit = 3}], ["Estocade", 5, {critd = 14}], ["Allonge", 5, {reach = 4, dmg = 3}], ["Coup parfait", 1, {perfect = 1}]]},
		{name = "Danse-lame", icon = "🌀", nodes = [["Poignet souple", 5, {speed = 4}], ["Deuxième lame", 5, {echo = 4}], ["Pas de danse", 5, {move = 3, cdr = 3}], ["Grand tourbillon", 5, {special = 12, area = 2}], ["Tourbillon sans fin", 1, {whirl = 1}]]},
		{name = "Gardien", icon = "🛡", nodes = [["Garde haute", 5, {armor = 6}], ["Endurance", 5, {life = 6}], ["Lame avide", 5, {leech = 1}], ["Dernier carré", 5, {rampart = 6}], ["Riposte", 1, {thorns = 3}]]},
	],
	hache = [
		{name = "Bourreau", icon = "💀", nodes = [["Tranchant lourd", 5, {dmg = 5}], ["Plaies béantes", 5, {critd = 14}], ["Sentence", 5, {exec = 1.2}], ["Main sûre", 5, {crit = 3}], ["Décapitation", 1, {exec = 10}]]},
		{name = "Berserker", icon = "😡", nodes = [["Sang bouillant", 5, {speed = 4}], ["Soif de sang", 5, {leech = 1}], ["Carnage", 5, {frenzy = 6}], ["Cuir tanné", 5, {life = 6}], ["Rage rouge", 1, {rage = 70}]]},
		{name = "Lanceur", icon = "🪃", nodes = [["Bras long", 5, {special = 12}], ["Rattrapage", 5, {cdr = 5}], ["Large fer", 5, {area = 4}], ["Élan", 5, {move = 3, dmg = 3}], ["Haches jumelles", 1, {axes = 1}]]},
	],
	marteau = [
		{name = "Séisme", icon = "🌋", nodes = [["Onde large", 5, {area = 4}], ["Fracas", 5, {special = 12}], ["Souffle court", 5, {cdr = 5}], ["Terre brûlée", 5, {burn = 7, burnp = 10}], ["Répliques", 1, {aftershock = 1}]]},
		{name = "Briseur", icon = "🔨", nodes = [["Masse lourde", 5, {dmg = 6}], ["Repousser", 5, {knock = 15, dmg = 2}], ["Os brisés", 5, {critd = 14}], ["Point d'impact", 5, {crit = 3}], ["Ligne de faille", 1, {fracture = 1}]]},
		{name = "Colosse", icon = "🗿", nodes = [["Corpulence", 5, {life = 7}], ["Plaques", 5, {armor = 6}], ["Second souffle", 5, {regen = 0.2}], ["Ferveur", 5, {leech = 1}], ["Inébranlable", 1, {unmoved = 1, armor = 25}]]},
	],
	lance = [
		{name = "Empaleur", icon = "📌", nodes = [["Pointe trempée", 5, {dmg = 5}], ["Longue hampe", 5, {reach = 5}], ["Défaut d'armure", 5, {crit = 3}], ["Transpercer", 5, {critd = 14}], ["Percée", 1, {reach = 30, area = 40}]]},
		{name = "Hussard", icon = "🐎", nodes = [["Au galop", 5, {move = 3}], ["Charge lourde", 5, {special = 14}], ["Toujours prêt", 5, {cdr = 5}], ["Élan défensif", 5, {armor = 6}], ["Impact", 1, {chargeblast = 1}]]},
		{name = "Moissonneur", icon = "🌾", nodes = [["Moulinet", 5, {speed = 4}], ["Hampe large", 5, {area = 5}], ["Récolte", 5, {leech = 1}], ["Reprise", 5, {echo = 4}], ["Fauchage", 1, {sweep = 1}]]},
	],
	arc = [
		{name = "Tireur d'élite", icon = "🎯", nodes = [["Corde tendue", 5, {dmg = 6}], ["Visée", 5, {crit = 4}], ["Pointe barbelée", 5, {critd = 16}], ["Sang-froid", 5, {exec = 1.2}], ["Œil de faucon", 1, {perfect = 1}]]},
		{name = "Franc-archer", icon = "🏹", nodes = [["Tir rapide", 5, {speed = 5}], ["Double encoche", 5, {echo = 5}], ["Pas de côté", 5, {move = 3}], ["Flèches lourdes", 5, {pierce = 0.4, dmg = 3}], ["Volée", 1, {shots = 2}]]},
		{name = "Pluie d'acier", icon = "🌧", nodes = [["Carquois plein", 5, {cdr = 5}], ["Averse", 5, {special = 14}], ["Nuage de flèches", 5, {area = 5}], ["Flèches de feu", 5, {burn = 7, burnp = 10}], ["Déluge", 1, {deluge = 1}]]},
	],
	arbalete = [
		{name = "Artificier", icon = "💣", nodes = [["Poudre fine", 5, {special = 14}], ["Mèche courte", 5, {cdr = 5}], ["Grande charge", 5, {area = 5}], ["Soufre", 5, {burn = 7, burnp = 10}], ["Carreaux explosifs", 1, {boltblast = 1}]]},
		{name = "Répétition", icon = "⚙", nodes = [["Cric graissé", 5, {speed = 5}], ["Double détente", 5, {echo = 5}], ["Cadence folle", 5, {frenzy = 6}], ["Rechargement", 5, {dmg = 5}], ["Rampe large", 1, {shots = 3}]]},
		{name = "Perce-armure", icon = "🔩", nodes = [["Carreau d'acier", 5, {dmg = 6}], ["Pointe fine", 5, {pierce = 0.4, dmg = 2}], ["Défaut", 5, {crit = 3}], ["Impact", 5, {critd = 14, knock = 10}], ["Traverse-tout", 1, {pierce = 4}]]},
	],
	feu = [
		{name = "Pyromane", icon = "🔥", nodes = [["Braises", 5, {burnp = 25}], ["Chaleur", 5, {dmg = 5}], ["Combustion", 5, {boom = 3}], ["Cendres", 5, {exec = 1.2}], ["Réaction en chaîne", 1, {boom = 20}]]},
		{name = "Astromancien", icon = "☄", nodes = [["Appel du ciel", 5, {special = 14}], ["Conjonction", 5, {cdr = 5}], ["Cratère", 5, {area = 4}], ["Alignement", 5, {crit = 3}], ["Pluie de feu", 1, {meteors = 1}]]},
		{name = "Artilleur", icon = "🎇", nodes = [["Incantation", 5, {speed = 5}], ["Souffle", 5, {area = 4}], ["Écho ardent", 5, {echo = 4}], ["Bouclier de braise", 5, {armor = 6}], ["Salve", 1, {shots = 2}]]},
	],
	givre = [
		{name = "Blizzard", icon = "🌨", nodes = [["Vent glacial", 5, {reach = 5}], ["Bourrasque", 5, {area = 4}], ["Souffle ample", 5, {dmg = 5}], ["Tourmente", 5, {speed = 4}], ["Tempête blanche", 1, {reach = 40, area = 20}]]},
		{name = "Cryomancien", icon = "❄", nodes = [["Nova vive", 5, {cdr = 5}], ["Nova lourde", 5, {special = 14}], ["Carapace", 5, {armor = 6}], ["Hibernation", 5, {regen = 0.2}], ["Double nova", 1, {novatwice = 1}]]},
		{name = "Gel profond", icon = "🧊", nodes = [["Morsure", 5, {dmg = 5}], ["Éclats", 5, {crit = 3}], ["Fêlure", 5, {critd = 14}], ["Coup sec", 5, {exec = 1.2}], ["Brisure", 1, {exec = 10}]]},
	],
	foudre = [
		{name = "Conducteur", icon = "🔗", nodes = [["Haute tension", 5, {dmg = 5}], ["Rayon long", 5, {reach = 5}], ["Rebond", 5, {chain = 0.4, dmg = 2}], ["Champ large", 5, {area = 4}], ["Chaîne d'orage", 1, {chain = 4}]]},
		{name = "Tempestaire", icon = "🌩", nodes = [["Nuées", 5, {cdr = 5}], ["Grondement", 5, {special = 14}], ["Œil du cyclone", 5, {move = 3}], ["Pluie battante", 5, {area = 4}], ["Tempête noire", 1, {tempest = 1}]]},
		{name = "Surcharge", icon = "⚡", nodes = [["Impulsion", 5, {speed = 4}], ["Étincelles", 5, {shock = 4}], ["Court-circuit", 5, {crit = 3}], ["Claquement", 5, {critd = 14}], ["Coup de foudre", 1, {perfect = 1}]]},
	],
}


## Kills needed to go from `level` to the next one.
static func need(level: int) -> int:
	return roundi(15.0 * pow(1.22, level))


static func level(kills: int) -> int:
	var l := 0
	while l < MAX_LEVEL and kills >= need(l):
		kills -= need(l)
		l += 1
	return l


## Progress towards the next level, 0..1.
static func progress(kills: int) -> float:
	for l in MAX_LEVEL:
		if kills < need(l):
			return float(kills) / need(l)
		kills -= need(l)
	return 1.0


static func blank() -> Array:
	return [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]


static func spent(tree: Array) -> int:
	var n := 0
	for branch in tree:
		n += branch_points(branch)
	return n


static func branch_points(branch: Array) -> int:
	return branch.reduce(func(a, b): return a + b, 0)


static func open(tree: Array, b: int, n: int) -> bool:
	var below := 0
	for i in n:
		below += tree[b][i]
	return below >= PER_TIER * n


static func add_to(stats: Dictionary, type: String, tree: Array) -> void:
	for b in 3:
		for n in 5:
			var bonus: Dictionary = TREES[type][b].nodes[n][2]
			for key in bonus:
				stats[key] += bonus[key] * tree[b][n]
