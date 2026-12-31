class_name Talents
## Weapon masteries: kills made with a kind of weapon raise its level (50 at most), and each level
## gives one point to spend in its three specialisations. Masteries are permanent.
## Every specialisation opens with its own technique, and only two techniques can be learned per
## kind of weapon: fifty points fill exactly two of the three branches.

const MAX_LEVEL := 50
## Points needed in a branch before each of its talents opens.
const NEED := [0, 1, 5, 5, 12, 12, 21]
const NODES := 7
## A pair of one-handed weapons has masteries of its own.
const PAIR := "paire"

# Each talent: name, ranks, bonuses per rank (keys of Stats), then for talents that change the way
# the weapon fights: a flag read by Arsenal and Casts, and its description.
# The first one is always the technique (its flag is a key of Techniques.LIST).
const TREES := {
	epee = [
		{name = "Duelliste", icon = "🎯", nodes = [["", 1, {}, "estoc"],
			["Fil aiguisé", 7, {dmg = 5}], ["Élan mortel", 1, {}, "estoc_kill", "Chaque ennemi tué par l'Estoc fulgurant rend 0,4 s de sa recharge"],
			["Point faible", 7, {crit = 3}], ["Coup parfait", 1, {}, "perfect", "Une attaque sur quatre : dégâts doublés et +100 % de critique"],
			["Estocade", 7, {critd = 14}], ["Lame céleste", 1, {}, "crescent", "Le coup parfait lance un croissant d'acier qui traverse tout"]]},
		{name = "Danse-lame", icon = "🌀", nodes = [["", 1, {}, "tourbillon"],
			["Poignet souple", 7, {speed = 4}], ["Œil du cyclone", 1, {}, "vortex", "Le Tourbillon aspire les ennemis vers vous"],
			["Deuxième lame", 7, {echo = 4}], ["Taille tournante", 1, {}, "sweep", "Un coup sur trois balaie tout autour de vous"],
			["Grands cercles", 7, {area = 3, special = 7}], ["Tourbillon sans fin", 1, {}, "whirl", "Le Tourbillon dure deux fois plus longtemps et vous porte : +35 % de déplacement"]]},
		{name = "Gardien", icon = "🛡", nodes = [["", 1, {}, "garde"],
			["Garde haute", 7, {armor = 6}], ["Mur de lames", 1, {}, "garde_fin", "La Garde d'acier s'ouvre sur une onde qui étourdit à la ronde"],
			["Lame avide", 7, {leech = 1, life = 4}], ["Riposte", 1, {thorns = 3}],
			["Dernier carré", 7, {rampart = 5, dmg = 2}], ["Forteresse", 1, {}, "forteresse", "Pendant la Garde d'acier : +4 % de vie par seconde et des attaques 40 % plus grandes"]]},
	],
	hache = [
		{name = "Bourreau", icon = "💀", nodes = [["", 1, {}, "guillotine"],
			["Tranchant lourd", 7, {dmg = 5}], ["Au suivant", 1, {}, "guillotine_kill", "Chaque ennemi tué par la Guillotine rend 0,5 s de sa recharge"],
			["Plaies béantes", 7, {critd = 14}], ["Décapitation", 1, {exec = 10}],
			["Main sûre", 7, {crit = 3}], ["Crânes vengeurs", 1, {}, "skulls", "Tous les 12 ennemis tués, un esprit va frapper les vivants"]]},
		{name = "Berserker", icon = "😡", nodes = [["", 1, {}, "rage"],
			["Sang bouillant", 7, {speed = 4}], ["Cri de guerre", 1, {}, "cri", "La Rage sanglante commence par un cri qui repousse et étourdit"],
			["Soif de sang", 7, {leech = 1}], ["Carnage", 1, {frenzy = 35}],
			["Cuir tanné", 7, {life = 6, dmg = 2}], ["Rage sans fin", 1, {}, "rage_longue", "Chaque ennemi tué prolonge la Rage sanglante, jusqu'à 14 s"]]},
		{name = "Lanceur", icon = "🪃", nodes = [["", 1, {}, "boomerang"],
			["Bras long", 7, {special = 12}], ["Haches jumelles", 1, {}, "axes", "Le Lancer boomerang envoie trois haches"],
			["Rattrapage", 7, {cdr = 5}], ["Hachettes", 1, {}, "hachette", "Un coup sur trois lance aussi une hachette qui traverse trois ennemis"],
			["Large fer", 7, {area = 4}], ["Orbite de fer", 1, {}, "orbite", "Au retour du boomerang, des lames tournent autour de vous pendant 5 s"]]},
	],
	marteau = [
		{name = "Séisme", icon = "🌋", nodes = [["", 1, {}, "seisme"],
			["Onde large", 7, {area = 4}], ["Répliques", 1, {}, "aftershock", "Le Séisme est suivi de deux répliques"],
			["Fracas", 7, {special = 12}], ["Ligne de faille", 1, {}, "fracture", "Chaque coup ouvre une faille devant vous"],
			["Terre brûlée", 7, {burn = 6, burnp = 10}], ["Volcan", 1, {}, "volcan", "Le Séisme laisse une mare de lave pendant 6 s"]]},
		{name = "Briseur", icon = "🔨", nodes = [["", 1, {}, "enclume"],
			["Masse lourde", 7, {dmg = 6}], ["Ricochets", 1, {}, "enclume_bond", "Le Marteau céleste rebondit deux fois plus loin devant vous"],
			["Os brisés", 7, {critd = 14}], ["Onde de choc", 1, {}, "onde", "Un coup sur trois est 70 % plus large et étourdit"],
			["Point d'impact", 7, {crit = 3, knock = 5}], ["Double écrasement", 1, {}, "ecrase", "Chaque coup est suivi d'une seconde onde au même endroit (60 % des dégâts)"]]},
		{name = "Colosse", icon = "🗿", nodes = [["", 1, {}, "pierre"],
			["Corpulence", 7, {life = 7}], ["Réveil du titan", 1, {}, "pierre_fin", "La Peau de pierre éclate à la fin : dégâts ×4 autour de vous"],
			["Plaques", 7, {armor = 6}], ["Inébranlable", 1, {unmoved = 1, armor = 25}],
			["Ferveur", 7, {leech = 1, regen = 0.1}], ["Montagne", 1, {}, "montagne", "La moitié de votre bonus de vie s'ajoute à vos dégâts"]]},
	],
	lance = [
		{name = "Empaleur", icon = "📌", nodes = [["", 1, {}, "harpon"],
			["Pointe trempée", 7, {dmg = 5}], ["Trident", 1, {}, "harpon_trois", "Trois harpons partent en éventail"],
			["Défaut d'armure", 7, {crit = 3}], ["Percée", 1, {reach = 30, area = 40}],
			["Transpercer", 7, {critd = 14}], ["Lance fantôme", 1, {}, "spectre", "Chaque estocade se prolonge de moitié (60 % des dégâts au-delà)"]]},
		{name = "Hussard", icon = "🐎", nodes = [["", 1, {}, "charge"],
			["Au galop", 7, {move = 2, dmg = 3}], ["Impact", 1, {}, "chargeblast", "La Charge se termine par une explosion"],
			["Charge lourde", 7, {special = 13}], ["Élan", 1, {}, "elan", "Après une esquive ou une charge : +35 % de dégâts pendant 3 s"],
			["Toujours prêt", 7, {cdr = 5}], ["Cavalcade", 1, {}, "cavalcade", "Vous gardez deux charges en réserve"]]},
		{name = "Moissonneur", icon = "🌾", nodes = [["", 1, {}, "moulinet"],
			["Poignet vif", 7, {speed = 4}], ["Aspiration", 1, {}, "aspire", "Le Moulinet attire les ennemis dans la lame"],
			["Hampe large", 7, {area = 4}], ["Fauchage", 1, {}, "sweep", "Un coup sur trois balaie tout autour de vous"],
			["Reprise", 7, {echo = 4}], ["Grande moisson", 1, {}, "moisson", "Tous les 25 ennemis tués, un grand balayage gratuit vous rend 3 % de vie"]]},
	],
	arc = [
		{name = "Tireur d'élite", icon = "🎯", nodes = [["", 1, {}, "perforant"],
			["Corde tendue", 7, {dmg = 6}], ["Ricochet", 1, {}, "ricochet", "Vos flèches rebondissent vers un deuxième ennemi (70 % des dégâts)"],
			["Visée", 7, {crit = 4}], ["Œil de faucon", 1, {}, "perfect", "Un tir sur quatre : dégâts doublés et +100 % de critique"],
			["Pointe barbelée", 7, {critd = 15}], ["Trait spectral", 1, {}, "perce_parfait", "Le tir parfait traverse tous les ennemis"]]},
		{name = "Franc-archer", icon = "🏹", nodes = [["", 1, {}, "rafale"],
			["Tir rapide", 7, {speed = 4}], ["Tir en pirouette", 1, {}, "pirouette", "Chaque esquive tire dix flèches tout autour de vous"],
			["Double encoche", 7, {echo = 4}], ["Volée", 1, {shots = 1}],
			["Flèches lourdes", 7, {pierce = 0.3, dmg = 3}], ["Éclats", 1, {}, "eclats", "Une flèche qui touche éclate en deux autres (50 % des dégâts)"]]},
		{name = "Pluie d'acier", icon = "🌧", nodes = [["", 1, {}, "pluie"],
			["Carquois plein", 7, {cdr = 5}], ["Flèches de feu", 1, {}, "pluie_feu", "La Pluie de flèches embrase, et laisse le sol en feu"],
			["Averse", 7, {special = 13}], ["Grêle", 1, {}, "grele", "Un tir sur huit appelle une petite averse sur la cible"],
			["Nuage de flèches", 7, {area = 4}], ["Déluge", 1, {}, "deluge", "La Pluie de flèches dure deux fois plus longtemps"]]},
	],
	arbalete = [
		{name = "Artificier", icon = "💣", nodes = [["", 1, {}, "explosif"],
			["Poudre fine", 7, {special = 13}], ["Grappe", 1, {}, "grappe", "Le Carreau explosif sème cinq petites bombes"],
			["Mèche courte", 7, {cdr = 5}], ["Mines", 1, {}, "mines", "Chaque esquive laisse une mine derrière vous"],
			["Grande charge", 7, {area = 4}], ["Carreaux explosifs", 1, {}, "boltblast", "Tous vos carreaux explosent à l'impact"]]},
		{name = "Répétition", icon = "⚙", nodes = [["", 1, {}, "tourelle"],
			["Cric graissé", 7, {speed = 4}], ["Batterie", 1, {}, "tourelle_deux", "Vous posez deux balistes à la fois"],
			["Double détente", 7, {echo = 4}], ["Cadence folle", 1, {frenzy = 35}],
			["Rechargement", 7, {dmg = 5}], ["Rampe large", 1, {shots = 3}]]},
		{name = "Perce-armure", icon = "🔩", nodes = [["", 1, {}, "foreuse"],
			["Carreau d'acier", 7, {dmg = 6}], ["Vrille", 1, {}, "foreuse_large", "La foreuse est moitié plus large et aspire les ennemis"],
			["Défaut", 7, {crit = 3}], ["Pointe fine", 1, {pierce = 3}],
			["Impact", 7, {critd = 14}], ["Rail", 1, {}, "rail", "Un tir sur cinq traverse tout sur 45 m : dégâts ×3"]]},
	],
	feu = [
		{name = "Pyromane", icon = "🔥", nodes = [["", 1, {}, "brasier"],
			["Braises", 7, {burnp = 22}], ["Mur de flammes", 1, {}, "brasier_large", "La Terre en feu devient un mur trois fois plus long"],
			["Chaleur", 7, {dmg = 5}], ["Combustion", 1, {boom = 15}],
			["Cendres", 7, {exec = 1, vsburn = 4}], ["Phénix", 1, {}, "phenix", "Tous les 40 ennemis tués, une vague de feu jaillit de vous"]]},
		{name = "Astromancien", icon = "☄", nodes = [["", 1, {}, "meteore"],
			["Appel du ciel", 7, {special = 13}], ["Pluie de feu", 1, {}, "meteors", "Le Météore tombe trois fois"],
			["Conjonction", 7, {cdr = 5}], ["Étoile filante", 1, {}, "etoile", "Un sort sur six appelle une petite météorite sur la cible"],
			["Cratère", 7, {area = 4}], ["Sol en fusion", 1, {}, "cratere", "Les météores laissent le sol en feu"]]},
		{name = "Artilleur", icon = "🎇", nodes = [["", 1, {}, "canonnade"],
			["Incantation", 7, {speed = 4}], ["Feu nourri", 1, {}, "canonnade_longue", "La Canonnade tire dix-huit boules de feu"],
			["Souffle", 7, {area = 4}], ["Salve", 1, {shots = 1}],
			["Écho ardent", 7, {echo = 4}], ["Fragmentation", 1, {}, "fragments", "Chaque explosion en projette trois petites"]]},
	],
	givre = [
		{name = "Blizzard", icon = "🌨", nodes = [["", 1, {}, "blizzard"],
			["Bourrasque", 7, {area = 4}], ["Tempête vivante", 1, {}, "blizzard_suit", "Le Blizzard poursuit les ennemis"],
			["Souffle ample", 7, {dmg = 5}], ["Vent du nord", 1, {reach = 40}],
			["Tourmente", 7, {speed = 4}], ["Long hiver", 1, {}, "blizzard_long", "Le Blizzard dure deux fois plus longtemps et s'élargit d'un tiers"]]},
		{name = "Cryomancien", icon = "❄", nodes = [["", 1, {}, "nova"],
			["Nova vive", 7, {cdr = 5}], ["Double nova", 1, {}, "novatwice", "La Nova de glace frappe deux fois"],
			["Nova lourde", 7, {special = 13}], ["Armure de givre", 1, {chill = 2, armor = 15}],
			["Carapace", 7, {armor = 6, life = 3}], ["Zéro absolu", 1, {}, "zero", "La Nova de glace porte 60 % plus loin et fait le double de dégâts"]]},
		{name = "Gel profond", icon = "🧊", nodes = [["", 1, {}, "pics"],
			["Morsure", 7, {dmg = 5}], ["Herse", 1, {}, "pics_trois", "Trois lignes de pics jaillissent"],
			["Éclats", 7, {crit = 3}], ["Bris de glace", 1, {}, "bris", "Un ennemi tué sur six éclate en glace autour de lui"],
			["Fêlure", 7, {critd = 14}], ["Brisure", 1, {exec = 10, vsfrost = 40}]]},
	],
	foudre = [
		{name = "Conducteur", icon = "🔗", nodes = [["", 1, {}, "orbe"],
			["Haute tension", 7, {dmg = 5}], ["Sphères jumelles", 1, {}, "orbe_deux", "Deux sphères partent côte à côte"],
			["Rayon long", 7, {reach = 5}], ["Chaîne d'orage", 1, {chain = 3}],
			["Champ large", 7, {area = 4}], ["Trident de foudre", 1, {}, "rayons", "Deux rayons de plus, de chaque côté (60 % des dégâts)"]]},
		{name = "Tempestaire", icon = "🌩", nodes = [["", 1, {}, "tempete"],
			["Nuées", 7, {cdr = 5}], ["Œil de la tempête", 1, {}, "tempete_aspire", "La Tempête attire les ennemis en son centre"],
			["Grondement", 7, {special = 13}], ["Paratonnerre", 1, {storm = 1}],
			["Pluie battante", 7, {area = 4}], ["Tempête noire", 1, {}, "tempest", "La Tempête frappe deux fois plus"]]},
		{name = "Surcharge", icon = "⚡", nodes = [["", 1, {}, "eclair"],
			["Impulsion", 7, {speed = 4}], ["Survoltage", 1, {}, "survolte", "Après le Pas de l'éclair : +50 % de vitesse d'attaque pendant 4 s"],
			["Court-circuit", 7, {crit = 3}], ["Étincelles", 1, {shock = 20}],
			["Claquement", 7, {critd = 14}], ["Coup de foudre", 1, {}, "perfect", "Une décharge sur quatre : dégâts doublés et +100 % de critique"]]},
	],
	paire = [
		{name = "Hache", icon = "🪓", nodes = [["", 1, {}, "ouragan"],
			["Fers croisés", 7, {dmg = 5}], ["Festin de fer", 1, {}, "ouragan_sang", "Pendant l'Ouragan, vos soins par ennemi tué triplent"],
			["Plaies ouvertes", 7, {critd = 14}], ["Carnage", 1, {frenzy = 35}],
			["Peau épaisse", 7, {life = 5, leech = 0.5}], ["Pluie de hachettes", 1, {}, "hachette", "Un coup sur trois lance aussi une hachette qui traverse trois ennemis"]]},
		{name = "Épée", icon = "⚔", nodes = [["", 1, {}, "mille"],
			["Ambidextre", 7, {speed = 4}], ["Pas de l'ombre", 1, {}, "mille_ombre", "Rien ne peut vous blesser pendant les Mille lames"],
			["Deux tranchants", 7, {crit = 3}], ["Contretemps", 1, {}, "perfect", "Une attaque sur quatre : dégâts doublés et +100 % de critique"],
			["Enchaînement", 7, {echo = 4}], ["Lames croisées", 1, {}, "croix", "Un coup sur trois frappe des deux armes et lance un croissant d'acier"]]},
		{name = "Marteau", icon = "🔨", nodes = [["", 1, {}, "tonnerre"],
			["Poids double", 7, {dmg = 4, knock = 6}], ["Couronne de failles", 1, {}, "tonnerre_rond", "Dix failles s'ouvrent tout autour de vous"],
			["Onde longue", 7, {area = 4}], ["Tambour de guerre", 1, {}, "onde", "Un coup sur trois fait trembler le sol et étourdit"],
			["Cuirasse", 7, {armor = 6}], ["Forge vivante", 1, {}, "forge", "Un coup sur quatre met le feu au sol pendant 3 s"]]},
	],
}


static func label(kind: String) -> String:
	return "Deux armes" if kind == PAIR else Weapons.TYPES[kind].name


static func node_name(kind: String, b: int, n: int) -> String:
	var node: Array = TREES[kind][b].nodes[n]
	return Techniques.LIST[node[3]].name if n == 0 else node[0]


static func node_text(kind: String, b: int, n: int) -> String:
	var node: Array = TREES[kind][b].nodes[n]
	if n == 0:
		return Techniques.LIST[node[3]].text
	return node[4] if node.size() > 4 else Stats.describe(node[2]) + (" par rang" if node[1] > 1 else "")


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
	var out := []
	for b in 3:
		out.append([])
		for n in NODES:
			out[b].append(0)
	return out


static func spent(tree: Array) -> int:
	var n := 0
	for branch in tree:
		n += branch_points(branch)
	return n


static func branch_points(branch: Array) -> int:
	return branch.reduce(func(a, b): return a + b, 0)


## Techniques learned, by branch.
static func learned(kind: String, tree: Array) -> Array:
	var out := []
	for b in 3:
		if tree[b][0] > 0:
			out.append(TREES[kind][b].nodes[0][3])
	return out


static func open(tree: Array, b: int, n: int) -> bool:
	if n == 0:
		return tree[b][0] > 0 or tree.reduce(func(k, branch): return k + branch[0], 0) < Techniques.MAX
	if tree[b][0] == 0:
		return false
	var below := 0
	for i in n:
		below += tree[b][i]
	return below >= NEED[n]


static func add_to(stats: Dictionary, kind: String, tree: Array) -> void:
	for b in 3:
		for n in NODES:
			var bonus: Dictionary = TREES[kind][b].nodes[n][2]
			for key in bonus:
				stats[key] += bonus[key] * tree[b][n]


## Everything learned that changes the way the weapon fights.
static func flags(kind: String, tree: Array) -> Dictionary:
	var out := {}
	for b in 3:
		for n in NODES:
			var node: Array = TREES[kind][b].nodes[n]
			if tree[b][n] > 0 and node.size() > 3:
				out[node[3]] = true
	return out
