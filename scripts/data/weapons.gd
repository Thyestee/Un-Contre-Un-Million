class_name Weapons
## Weapon types, qualities, affixes and the gamble itself.

const QUALITIES := [
	{name = "Commun", color = Color("b9bcc4"), weight = 100.0},
	{name = "Inhabituel", color = Color("5fd14a"), weight = 38.0},
	{name = "Rare", color = Color("3fa2ff"), weight = 12.0},
	{name = "Épique", color = Color("b65cff"), weight = 3.0},
	{name = "Légendaire", color = Color("ff9a1f"), weight = 0.5},
	{name = "Mythique", color = Color("ff3d5a"), weight = 0.05},
]

## Melee weapons take this share of incoming damage, and heal this much per 10 kills.
const GUARD := 0.65
const GUARD_LEECH := 6.0

# shape: arc, slam, line, shot (projectile), spray, bolt
const TYPES := {
	epee = {name = "Épée", dmg = 24.0, rate = 1.9, shape = "arc", reach = 3.6, angle = 65.0, knock = 3.0, anim = "slash", element = 0, guard = true,
		special = "Tourbillon", cd = 6.0, desc = "Large coup de taille"},
	hache = {name = "Hache", dmg = 42.0, rate = 1.15, shape = "arc", reach = 3.9, angle = 85.0, knock = 5.0, anim = "slash", element = 0, guard = true,
		special = "Lancer boomerang", cd = 7.0, desc = "Balayage lourd presque circulaire"},
	marteau = {name = "Marteau", dmg = 54.0, rate = 0.9, shape = "slam", reach = 2.6, radius = 2.9, knock = 8.0, anim = "chop", element = 0, guard = true,
		special = "Séisme", cd = 9.0, desc = "Onde de choc au point d'impact"},
	lance = {name = "Lance", dmg = 32.0, rate = 1.6, shape = "line", reach = 6.5, radius = 0.6, knock = 4.0, anim = "thrust", element = 0, guard = true,
		special = "Charge", cd = 5.0, desc = "Transperce tout en ligne"},
	arc = {name = "Arc", dmg = 34.0, rate = 1.6, shape = "shot", reach = 60.0, radius = 0.35, speed = 58.0, pierce = 3, knock = 2.0, anim = "shoot", element = 0,
		special = "Pluie de flèches", cd = 9.0, desc = "Flèches perforantes à longue portée"},
	arbalete = {name = "Arbalète", dmg = 21.0, rate = 1.2, shape = "shot", reach = 45.0, radius = 0.3, speed = 50.0, pierce = 2, shots = 3, knock = 3.0, anim = "shoot", element = 0,
		special = "Carreau explosif", cd = 7.0, desc = "Trois carreaux en éventail"},
	feu = {name = "Bâton de feu", dmg = 28.0, rate = 1.2, shape = "shot", reach = 50.0, radius = 0.4, speed = 30.0, pierce = 0, blast = 3.2, knock = 4.0, anim = "cast", element = 1,
		special = "Météore", cd = 10.0, desc = "Boules de feu explosives qui embrasent"},
	givre = {name = "Bâton de givre", dmg = 8.0, rate = 5.0, shape = "spray", reach = 9.0, angle = 24.0, knock = 0.5, anim = "cast", element = 2,
		special = "Nova de glace", cd = 8.0, desc = "Souffle continu qui ralentit"},
	foudre = {name = "Sceptre de foudre", dmg = 25.0, rate = 1.7, shape = "bolt", reach = 26.0, radius = 0.8, knock = 1.0, anim = "cast", element = 3,
		special = "Tempête", cd = 10.0, desc = "Éclair instantané qui rebondit"},
}

# stat: key in the player's stats. lo/hi: roll range at item level 1. grow: extra per item level.
const AFFIXES := {
	dmg = {text = "+%d %% dégâts", lo = 10, hi = 25, grow = 0.5},
	speed = {text = "+%d %% vitesse d'attaque", lo = 6, hi = 15, grow = 0.15},
	crit = {text = "+%d %% chances de critique", lo = 4, hi = 10, grow = 0.1},
	critd = {text = "+%d %% dégâts critiques", lo = 15, hi = 40, grow = 0.8},
	area = {text = "+%d %% taille des attaques", lo = 7, hi = 16, grow = 0.25},
	life = {text = "+%d %% vie max", lo = 8, hi = 20, grow = 0.4},
	leech = {text = "+%d %% de vie par 10 ennemis tués", lo = 1, hi = 4, grow = 0.04},
	armor = {text = "+%d armure", lo = 6, hi = 15, grow = 0.6},
	move = {text = "+%d %% vitesse de déplacement", lo = 3, hi = 8, grow = 0.05},
	cdr = {text = "-%d %% de recharge des techniques", lo = 5, hi = 12, grow = 0.1},
	echo = {text = "%d %% de chances de frapper deux fois", lo = 6, hi = 14, grow = 0.2},
	boom = {text = "%d %% de chances qu'un tué explose", lo = 4, hi = 10, grow = 0.2},
	burn = {text = "%d %% de chances d'embraser", lo = 10, hi = 25, grow = 0.3},
	frost = {text = "%d %% de chances de geler", lo = 10, hi = 25, grow = 0.3},
	shock = {text = "%d %% de chances de foudroyer autour", lo = 6, hi = 14, grow = 0.2},
	knock = {text = "+%d %% recul infligé", lo = 15, hi = 40, grow = 0.4},
}

# Legendary and mythic weapons also carry one of these, as a free copy of the matching relic effect.
const POWERS := {
	orbit = {text = "Des lames spectrales tournent autour de vous", name = "des Lames dansantes"},
	storm = {text = "La foudre frappe un ennemi toutes les secondes", name = "de l'Orage sans fin"},
	nova = {text = "Une onde repousse les ennemis toutes les 5 s", name = "du Souverain"},
	meteor = {text = "Une météorite tombe toutes les 6 s", name = "de la Comète"},
}

const PREFIXES := ["Vieille", "Solide", "Fine", "Terrible", "Glorieuse", "Divine"]
const PREFIXES_M := ["Vieux", "Solide", "Fin", "Terrible", "Glorieux", "Divin"]
const FEMININE := ["epee", "hache", "lance", "arbalete"]

# Chests sold by the merchant. Item level is the current wave, capped by the chest.
const CHESTS := [
	{name = "Coffre de bois", price = 12, luck = 0.0, cap = 10, wave = 1, color = Color("9a6a3a")},
	{name = "Coffre de fer", price = 120, luck = 0.35, cap = 20, wave = 8, color = Color("8d98a8")},
	{name = "Coffre d'argent", price = 1200, luck = 0.8, cap = 30, wave = 17, color = Color("d5e2ee")},
	{name = "Coffre d'or", price = 12000, luck = 1.4, cap = 40, wave = 27, color = Color("ffc93c")},
	{name = "Coffre royal", price = 120000, luck = 2.2, cap = 50, wave = 37, color = Color("ff4a6a")},
]


## Probability of each quality for a given luck. Luck multiplies better qualities harder.
static func odds(luck: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	var total := 0.0
	for q in QUALITIES.size():
		result.append(QUALITIES[q].weight * pow(1.0 + luck, q))
		total += result[q]
	for q in result.size():
		result[q] /= total
	return result


static func roll(ilvl: int, luck: float, roll_bonus: float, rng: RandomNumberGenerator, type := "", quality := -1) -> Dictionary:
	if quality < 0:
		quality = 0
		var pick := rng.randf()
		var table := odds(luck)
		for q in table.size():
			pick -= table[q]
			if pick <= 0.0:
				quality = q
				break
	if type == "":
		type = TYPES.keys()[rng.randi() % TYPES.size()]
	var affixes := []
	var pool := AFFIXES.keys()
	for i in quality + 1:
		var id: String = pool.pop_at(rng.randi() % pool.size())
		var a: Dictionary = AFFIXES[id]
		var spread := clampf(rng.randf() + roll_bonus, 0.0, 1.0 + roll_bonus)
		affixes.append({id = id, val = maxi(1, roundi(lerpf(a.lo, a.hi, spread) + a.grow * ilvl * (0.7 + 0.1 * quality)))})
	var prefix: String = (PREFIXES if type in FEMININE else PREFIXES_M)[quality]
	var weapon := {
		type = type, q = quality, ilvl = ilvl, affixes = affixes, power = "",
		roll = snappedf(rng.randf_range(0.9, 1.1) * (1.0 + 0.12 * quality), 0.01),
		name = "%s %s" % [prefix, TYPES[type].name.to_lower()],
	}
	if quality >= 4:
		weapon.power = POWERS.keys()[rng.randi() % POWERS.size()]
		weapon.name = "%s %s" % [TYPES[type].name, POWERS[weapon.power].name]
	return weapon


static func starter() -> Dictionary:
	return {type = "epee", q = 0, ilvl = 1, affixes = [], power = "", roll = 1.0, name = "Épée rouillée"}


## Damage of one hit, before the player's bonuses.
static func base_damage(w: Dictionary) -> float:
	return TYPES[w.type].dmg * w.roll * pow(1.085, w.ilvl - 1)


static func affix_text(a: Dictionary) -> String:
	return AFFIXES[a.id].text % int(a.val)


## Rough score used to sort the arsenal and decide what to throw away.
static func score(w: Dictionary) -> float:
	var s: float = base_damage(w) * TYPES[w.type].rate * TYPES[w.type].get("shots", 1)
	for a in w.affixes:
		s *= 1.0 + (a.val / 100.0) * (1.0 if a.id in ["dmg", "speed", "area", "echo"] else 0.5)
	return s * (1.3 if w.power != "" else 1.0)
