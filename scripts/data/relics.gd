class_name Relics
## Loot sold by the merchant (run only) and the permanent upgrades bought with souls.

# q: rarity (index in Weapons.QUALITIES). stats: added per copy owned. max: copies allowed (0 = no limit).
const LIST := {
	pain = {name = "Miche de pain noir", q = 0, icon = "🍞", stats = {life = 12}},
	pierre = {name = "Pierre à aiguiser", q = 0, icon = "🪨", stats = {dmg = 10}},
	clou = {name = "Clous de fer", q = 0, icon = "🔩", stats = {flat = 3}},
	gants = {name = "Gants d'écuyer", q = 0, icon = "🧤", stats = {speed = 7}},
	bottes = {name = "Bottes de messager", q = 0, icon = "🥾", stats = {move = 6}, max = 8},
	maille = {name = "Cotte de mailles", q = 0, icon = "🛡", stats = {armor = 10}},
	soupe = {name = "Soupe de racines", q = 0, icon = "🍲", stats = {regen = 0.4}},
	oeil = {name = "Œil de verre", q = 1, icon = "👁", stats = {crit = 6}},
	loupe = {name = "Loupe d'alchimiste", q = 1, icon = "🔍", stats = {area = 10}},
	crocs = {name = "Crocs de loup", q = 1, icon = "🐺", stats = {leech = 2}},
	sablier = {name = "Sablier fêlé", q = 1, icon = "⏳", stats = {cdr = 8}, max = 8},
	plume = {name = "Plume de griffon", q = 1, icon = "🪶", stats = {jump = 1}, max = 2},
	torche = {name = "Torche éternelle", q = 1, icon = "🔥", stats = {burn = 18}},
	bourreau = {name = "Capuche du bourreau", q = 2, icon = "🪓", stats = {critd = 45}},
	enclume = {name = "Enclume de poche", q = 2, icon = "⚒", stats = {flat = 7}},
	patte = {name = "Patte de lapin", q = 1, icon = "🐇", stats = {chance = 10}, max = 8},
	os = {name = "Os explosif", q = 2, icon = "💥", stats = {boom = 9}},
	miroir = {name = "Miroir jumeau", q = 2, icon = "🪞", stats = {echo = 12}},
	bouteille = {name = "Éclair en bouteille", q = 2, icon = "⚡", stats = {shock = 12}},
	cape = {name = "Cape d'ombre", q = 2, icon = "🧥", stats = {dash = 1}, max = 3},
	oracle = {name = "Troisième œil", q = 3, icon = "🧿", stats = {overcrit = 8, crit = 8}, max = 3},
	lames = {name = "Lames dansantes", q = 3, icon = "⚔", stats = {orbit = 1}, max = 6},
	couronne = {name = "Couronne d'épines", q = 3, icon = "👑", stats = {nova = 1}, max = 6},
	orage = {name = "Cœur d'orage", q = 3, icon = "🌩", stats = {storm = 1}, max = 6},
	comete = {name = "Éclat de comète", q = 3, icon = "☄", stats = {meteor = 1}, max = 6},
	geant = {name = "Sang de géant", q = 4, icon = "🩸", stats = {dmg = 40, life = 40, area = 20}},
	phenix = {name = "Larme de phénix", q = 4, icon = "🐦", stats = {revive = 1}, max = 2},
	million = {name = "Poing du Million", q = 5, icon = "✊", stats = {dmg = 100, speed = 30, echo = 30}},
}
const BASE_PRICE := [8, 14, 28, 60, 150, 400]
const WEIGHTS := [100.0, 60.0, 28.0, 10.0, 2.0, 0.3]

const BRANCHES := {
	puissance = {name = "Puissance", icon = "⚔", color = Color("e2513d")},
	survie = {name = "Survie", icon = "❤", color = Color("85cc4c")},
	fortune = {name = "Fortune", icon = "💰", color = Color("f7b93b")},
	destin = {name = "Destin", icon = "🎲", color = Color("b98cf0")},
	savoir = {name = "Savoir", icon = "📖", color = Color("7fdcf2")},
}
# stats: given per level. The others are read where they matter, with G.lvl().
const SOULS := {
	force = {branch = "puissance", name = "Force des anciens", icon = "💪", max = 50, base = 1, grow = 1.0, text = "+12 % dégâts, multipliés avec tout le reste"},
	trempe = {branch = "puissance", name = "Trempe des aïeux", icon = "⚒", max = 30, base = 1, grow = 1.0, text = "Dégâts fixes ajoutés à chaque coup avant les bonus en % (ils grandissent avec les vagues)", stats = {flat = 1.5}},
	souffle = {branch = "puissance", name = "Souffle de tempête", icon = "💨", max = 15, base = 2, grow = 1.5, text = "+4 % vitesse d'attaque et de déplacement", stats = {speed = 4, move = 4}},
	ampleur = {branch = "puissance", name = "Ampleur", icon = "🌀", max = 20, base = 2, grow = 1.5, text = "+6 % taille des attaques", stats = {area = 6}},
	maitre = {branch = "puissance", name = "Œil du maître", icon = "🎯", max = 15, base = 2, grow = 1.5, text = "+2 % chances de critique, +8 % dégâts critiques", stats = {crit = 2, critd = 8}},
	arcanes = {branch = "puissance", name = "Arcanes martiaux", icon = "📜", max = 15, base = 2, grow = 1.5, text = "+10 % dégâts des techniques, -3 % de recharge", stats = {special = 10, cdr = 3}},

	coeur = {branch = "survie", name = "Cœur vaillant", icon = "❤", max = 50, base = 1, grow = 1.0, text = "+12 % vie max, multipliés avec tout le reste"},
	peau = {branch = "survie", name = "Peau d'airain", icon = "🛡", max = 20, base = 2, grow = 1.5, text = "+6 armure", stats = {armor = 6}},
	seve = {branch = "survie", name = "Sève ancienne", icon = "🌿", max = 10, base = 3, grow = 2.0, text = "+0,15 % vie par seconde et +0,5 % de vie par 10 ennemis tués", stats = {regen = 0.15, leech = 0.5}},
	derobade = {branch = "survie", name = "Dérobade", icon = "👟", max = 2, base = 25, grow = 50.0, text = "+1 esquive en réserve", stats = {dash = 1}},
	retour = {branch = "survie", name = "Refus de mourir", icon = "🕯", max = 2, base = 60, grow = 190.0, text = "Vous relève une fois de plus par expédition", stats = {revive = 1}},

	dime = {branch = "fortune", name = "Dîme de guerre", icon = "🪙", max = 30, base = 1, grow = 1.0, text = "+10 % d'or par ennemi tué", stats = {gold = 10}},
	solde = {branch = "fortune", name = "Solde de campagne", icon = "📯", max = 20, base = 1, grow = 1.0, text = "Prime à chaque vague terminée : 4 or × numéro de la vague"},
	bourse = {branch = "fortune", name = "Bourse enterrée", icon = "💰", max = 15, base = 1, grow = 1.0, text = "Commencez avec plus d'or (20, 60, 140...)"},
	marchandage = {branch = "fortune", name = "Marchandage", icon = "🤝", max = 10, base = 2, grow = 2.0, text = "-3 % sur tous les prix"},
	etal = {branch = "fortune", name = "Étal garni", icon = "🧺", max = 3, base = 4, grow = 5.0, text = "+1 objet proposé par le marchand à chaque vague"},

	destin = {branch = "destin", name = "Œil du destin", icon = "🎲", max = 30, base = 1, grow = 1.0, text = "Tous les coffres : +4 % de chance d'une qualité supérieure, multipliés par la chance du coffre"},
	etoile = {branch = "destin", name = "Bonne étoile", icon = "🌟", max = 25, base = 1, grow = 1.0, text = "+5 % de chance : les perks proposés sont plus souvent rares, légendaires ou uniques", stats = {chance = 5}},
	facettes = {branch = "destin", name = "Seconde facette", icon = "💎", max = 10, base = 3, grow = 2.0, text = "Les affixes des armes sortent plus près de leur maximum, voire au-delà (+6 %)"},
	lignee = {branch = "destin", name = "Arme de lignée", icon = "🗡", max = 4, base = 5, grow = 12.0, text = "L'épée de départ gagne une qualité et trois niveaux (au plus 4 de plus que la vague)"},
	heritage = {branch = "destin", name = "Héritage", icon = "🎁", max = 5, base = 5, grow = 6.0, text = "Commencez avec une relique au hasard de plus"},
	coffre = {branch = "destin", name = "Coffre ancestral", icon = "🗝", max = 3, base = 8, grow = 12.0, text = "Gardez une arme de plus à travers le prestige. Son niveau revient avec les vagues (au plus 4 de plus)"},

	memoire = {branch = "savoir", name = "Mémoire des vies", icon = "📖", max = 20, base = 1, grow = 1.0, text = "+6 % expérience", stats = {xp = 6}},
	veteran = {branch = "savoir", name = "Vétéran", icon = "🎖", max = 5, base = 6, grow = 8.0, text = "Commencez avec un perk de plus à choisir"},
	avis = {branch = "savoir", name = "Second avis", icon = "🔁", max = 5, base = 3, grow = 4.0, text = "Deux relances de perks de plus par expédition"},
	instinct = {branch = "savoir", name = "Instinct d'arme", icon = "🥋", max = 10, base = 4, grow = 4.0, text = "+10 % de maîtrise gagnée par ennemi tué"},
	voie = {branch = "savoir", name = "Troisième voie", icon = "🔱", max = 1, base = 1000, grow = 0.0, text = "Un perk de plus au choix à chaque niveau gagné (3 au lieu de 2)"},
}

## One of three is offered at every prestige. Permanent and without limit: `per` is multiplied by
## the number of waves finished. "chance" is also luck in every chest.
const BLESSINGS := {
	dmg = {name = "Bénédiction de la guerre", icon = "⚔", per = 0.6},
	flat = {name = "Bénédiction de la forge", icon = "⚒", per = 0.15},
	life = {name = "Bénédiction du chêne", icon = "🌳", per = 0.6},
	armor = {name = "Bénédiction du rempart", icon = "🏰", per = 0.4},
	speed = {name = "Bénédiction du vent", icon = "💨", per = 0.2},
	critd = {name = "Bénédiction du faucon", icon = "🦅", per = 0.8},
	special = {name = "Bénédiction des mages", icon = "📜", per = 0.8},
	burnp = {name = "Bénédiction de la flamme", icon = "🔥", per = 1.2},
	gold = {name = "Bénédiction du dragon", icon = "🐉", per = 0.8},
	xp = {name = "Bénédiction des sages", icon = "🦉", per = 0.5},
	chance = {name = "Bénédiction des étoiles", icon = "✨", per = 0.2},
}

## Rewards for the best wave ever finished, kept for good.
const MILESTONES := [
	[5, "Premier sang", {dmg = 10}],
	[10, "Pillard", {gold = 15}],
	[15, "Insaisissable", {dash = 1}],
	[20, "Tacticien", {xp = 20}],
	[25, "Œil de lynx", {crit = 5, critd = 20}],
	[30, "Vieille cicatrice", {armor = 15, regen = 0.3}],
	[35, "Bras de géant", {area = 10}],
	[40, "Ombre jumelle", {echo = 8}],
	[45, "Maître d'armes", {special = 40}],
	[50, "Un contre un million", {dmg = 50, gold = 50}],
]


static func blessing_text(id: String, value: float) -> String:
	return "+%s %% de chance (perks et coffres)" % ("%.1f" % value).trim_suffix(".0").replace(".", ",") if id == "chance" else Stats.text(id, value)


static func soul_cost(id: String, level: int) -> int:
	return int(SOULS[id].base + SOULS[id].grow * level)


static func price(id: String, wave: int, owned: int) -> float:
	return BASE_PRICE[LIST[id].q] * Waves.price_mult(wave) * (1.0 + 0.08 * owned)
