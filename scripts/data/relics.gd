class_name Relics
## Loot sold by the merchant (run only) and the permanent upgrades bought with souls.

# q: rarity (index in Weapons.QUALITIES). stats: added per copy owned. max: copies allowed (0 = no limit).
const LIST := {
	pain = {name = "Miche de pain noir", q = 0, icon = "🍞", stats = {life = 12}},
	pierre = {name = "Pierre à aiguiser", q = 0, icon = "🪨", stats = {dmg = 10}},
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
	os = {name = "Os explosif", q = 2, icon = "💥", stats = {boom = 9}},
	miroir = {name = "Miroir jumeau", q = 2, icon = "🪞", stats = {echo = 12}},
	bouteille = {name = "Éclair en bouteille", q = 2, icon = "⚡", stats = {shock = 12}},
	cape = {name = "Cape d'ombre", q = 2, icon = "🧥", stats = {dash = 1}, max = 3},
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

const SOULS := {
	destin = {name = "Œil du destin", icon = "🎲", max = 30, base = 1, grow = 1.0, text = "Coffres : bien plus de chances d'obtenir une qualité supérieure (+15 % de chance)"},
	facettes = {name = "Seconde facette", icon = "💎", max = 10, base = 3, grow = 2.0, text = "Les affixes des armes sortent plus près de leur maximum, voire au-delà (+6 %)"},
	force = {name = "Force des anciens", icon = "💪", max = 50, base = 1, grow = 1.0, text = "+12 % dégâts, pour toujours"},
	coeur = {name = "Cœur vaillant", icon = "❤", max = 50, base = 1, grow = 1.0, text = "+12 % vie max, pour toujours"},
	souffle = {name = "Souffle de tempête", icon = "💨", max = 15, base = 2, grow = 1.5, text = "+4 % vitesse d'attaque et de déplacement"},
	ampleur = {name = "Ampleur", icon = "🌀", max = 20, base = 2, grow = 1.5, text = "+6 % taille des attaques"},
	bourse = {name = "Bourse enterrée", icon = "💰", max = 15, base = 1, grow = 1.0, text = "Commencez avec plus d'or (20, 60, 140...)"},
	coffre = {name = "Coffre ancestral", icon = "🗝", max = 3, base = 8, grow = 12.0, text = "Gardez une arme de plus à travers le prestige"},
	etal = {name = "Étal garni", icon = "🧺", max = 3, base = 4, grow = 5.0, text = "+1 objet proposé par le marchand à chaque vague"},
	marchandage = {name = "Marchandage", icon = "🤝", max = 10, base = 2, grow = 2.0, text = "-3 % sur tous les prix"},
	voie = {name = "Troisième voie", icon = "🔱", max = 1, base = 1000, grow = 0.0, text = "Un perk de plus au choix à chaque niveau gagné (3 au lieu de 2)"},
}


static func soul_cost(id: String, level: int) -> int:
	return int(SOULS[id].base + SOULS[id].grow * level)


static func price(id: String, wave: int, owned: int) -> float:
	return BASE_PRICE[LIST[id].q] * Waves.price_mult(wave) * (1.0 + 0.08 * owned)
