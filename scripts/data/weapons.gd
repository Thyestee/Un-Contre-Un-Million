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

## Short-range weapons take this share of incoming damage, and heal this much per 10 kills.
const GUARD := 0.65
const GUARD_LEECH := 6.0
## Damage per item level. The level is what makes a weapon: a common one of level 10 beats a mythic
## one of level 5 (see tests/tests.gd). Waves.hp_mult follows the same curve.
const GROWTH := 1.25
## How far a weapon can be ahead of the waves: one kept through a prestige grows back with them.
const AHEAD := 4
## These can be held in pairs.
const ONE_HAND := ["epee", "hache", "marteau"]
## Two weapons strike in turn: faster, a little lighter, and less sheltered.
const PAIR_RATE := 1.45
const PAIR_BLOW := 0.8
const PAIR_GUARD := 0.8
const PAIR_AFFIX := 0.6 # share of the affixes of the second weapon

## Elements are flags, so that a blow can carry several.
const FIRE := 1
const COLD := 2
const STUN := 4
const SPARK := 8 # lightning

# shape: arc, slam, line, shot (projectile), spray, beam (`ticks` hits share the damage of one blow).
const TYPES := {
	epee = {name = "Épée", dmg = 24.0, rate = 1.9, shape = "arc", reach = 5.2, angle = 65.0, knock = 3.0, anim = "slash", element = 0, guard = true,
		desc = "Large coup de taille"},
	hache = {name = "Hache", dmg = 42.0, rate = 1.15, shape = "arc", reach = 5.6, angle = 85.0, knock = 5.0, anim = "slash", element = 0, guard = true,
		desc = "Balayage lourd presque circulaire"},
	marteau = {name = "Marteau", dmg = 54.0, rate = 0.9, shape = "slam", reach = 3.8, radius = 3.6, knock = 8.0, anim = "chop", element = 0, guard = true,
		desc = "Onde de choc au point d'impact"},
	lance = {name = "Lance", dmg = 32.0, rate = 1.6, shape = "line", reach = 9.0, radius = 0.7, knock = 4.0, anim = "thrust", element = 0, guard = true,
		desc = "Transperce tout en ligne"},
	arc = {name = "Arc", dmg = 62.0, rate = 2.2, shape = "shot", reach = 60.0, radius = 0.3, speed = 62.0, knock = 2.0, anim = "shoot", element = 0,
		desc = "Flèches puissantes, une cible par flèche"},
	arbalete = {name = "Arbalète", dmg = 36.0, rate = 1.2, shape = "shot", reach = 45.0, radius = 0.3, speed = 50.0, shots = 3, knock = 3.0, anim = "shoot", element = 0,
		desc = "Trois carreaux en éventail, une cible chacun"},
	feu = {name = "Bâton de feu", dmg = 28.0, rate = 1.2, shape = "shot", reach = 50.0, radius = 0.4, speed = 30.0, blast = 3.2, knock = 4.0, anim = "cast", element = FIRE,
		desc = "Boules de feu explosives qui embrasent"},
	givre = {name = "Bâton de givre", dmg = 8.0, rate = 5.0, shape = "spray", reach = 9.0, angle = 24.0, knock = 0.5, anim = "cast", element = COLD, guard = true,
		desc = "Souffle continu qui ralentit"},
	foudre = {name = "Sceptre de foudre", dmg = 25.0, rate = 1.7, shape = "beam", ticks = 5, reach = 26.0, radius = 0.8, knock = 1.0, anim = "cast", element = SPARK,
		desc = "Rayon continu qui traverse et saute d'ennemi en ennemi"},
}

# Keys are those of Stats. lo/hi: range of the roll. grow: extra per item level. Under level 10, all are weaker.
const AFFIXES := {
	dmg = {lo = 10, hi = 25, grow = 0.5},
	flat = {lo = 3, hi = 7, grow = 0.12},
	speed = {lo = 6, hi = 15, grow = 0.15},
	crit = {lo = 4, hi = 10, grow = 0.1},
	critd = {lo = 15, hi = 40, grow = 0.8},
	area = {lo = 7, hi = 16, grow = 0.25},
	life = {lo = 8, hi = 20, grow = 0.4},
	leech = {lo = 1, hi = 4, grow = 0.04},
	armor = {lo = 6, hi = 15, grow = 0.6},
	move = {lo = 3, hi = 8, grow = 0.05},
	cdr = {lo = 5, hi = 12, grow = 0.1},
	echo = {lo = 6, hi = 14, grow = 0.2},
	boom = {lo = 4, hi = 10, grow = 0.2},
	burn = {lo = 10, hi = 25, grow = 0.3},
	frost = {lo = 10, hi = 25, grow = 0.3},
	shock = {lo = 6, hi = 14, grow = 0.2},
	knock = {lo = 15, hi = 40, grow = 0.4},
	chance = {lo = 6, hi = 15, grow = 0.3},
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
	{name = "Coffre de fer", price = 120, luck = 0.35, cap = 20, wave = 5, color = Color("8d98a8")},
	{name = "Coffre d'argent", price = 1200, luck = 0.8, cap = 30, wave = 11, color = Color("d5e2ee")},
	{name = "Coffre d'or", price = 12000, luck = 1.4, cap = 40, wave = 21, color = Color("ffc93c")},
	{name = "Coffre royal", price = 120000, luck = 2.2, cap = 50, wave = 33, color = Color("ff4a6a")},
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
		affixes.append({id = id, val = maxi(1, roundi(lerpf(a.lo, a.hi, spread) * minf(0.4 + 0.06 * ilvl, 1.0) + a.grow * ilvl * (0.7 + 0.1 * quality)))})
	var prefix: String = (PREFIXES if type in FEMININE else PREFIXES_M)[quality]
	var weapon := {
		type = type, q = quality, ilvl = ilvl, affixes = affixes, power = "",
		roll = snappedf(rng.randf_range(0.95, 1.05) * (1.0 + 0.04 * quality), 0.01),
		name = "%s %s" % [prefix, TYPES[type].name.to_lower()],
	}
	if quality >= 4:
		weapon.power = POWERS.keys()[rng.randi() % POWERS.size()]
		weapon.name = "%s %s" % [TYPES[type].name, POWERS[weapon.power].name]
	return weapon


static func starter(level := 0, rng: RandomNumberGenerator = null) -> Dictionary:
	if level <= 0:
		return {type = "epee", q = 0, ilvl = 1, affixes = [], power = "", roll = 1.0, name = "Épée rouillée", starter = true}
	var w := roll(1 + 3 * level, 0.0, 0.0, rng, "epee", level)
	w.name = "Épée de lignée"
	w.starter = true
	return w


## Item level that counts now.
static func level(w: Dictionary) -> int:
	return mini(w.ilvl, G.wave + AHEAD)


## Strength of the power of a legendary weapon: it grows with the level as well.
static func power_level(w: Dictionary) -> float:
	return 0.0 if w.power == "" else 1.0 + level(w) / 25.0


## Damage of one hit, before the player's bonuses.
static func base_damage(w: Dictionary) -> float:
	return TYPES[w.type].dmg * w.roll * pow(GROWTH, level(w) - 1)


static func affix_text(w: Dictionary, a: Dictionary) -> String:
	return "+%s dégâts fixes" % G.num(flat_value(w, a.val)) if a.id == "flat" else Stats.text(a.id, a.val)


## How much of the flat damage each blow of this type carries: more for heavy blows, but less than
## in proportion. Quick weapons gain more from flat damage, slow ones from percentages.
static func flat_share(type: String) -> float:
	return pow(TYPES[type].dmg / 30.0, 0.7)


## Flat damage of an affix, at the level of its weapon rather than that of the wave.
static func flat_value(w: Dictionary, val: float) -> float:
	return val * pow(GROWTH, level(w) - 1)


## Damage per second of the weapon alone: its blows, and those of its affixes that make it hit harder.
static func dps(w: Dictionary) -> float:
	var t: Dictionary = TYPES[w.type]
	var sum := {dmg = 0.0, flat = 0.0, speed = 0.0, crit = 5.0, critd = 60.0, area = 0.0, echo = 0.0}
	for a in w.affixes:
		if sum.has(a.id):
			sum[a.id] += a.val
	var blow := base_damage(w) + flat_value(w, sum.flat) * flat_share(w.type)
	return blow * t.rate * t.get("shots", 1) * (1.0 + sum.dmg / 100.0) * (1.0 + sum.speed / 100.0) * (1.0 + sum.echo / 100.0) \
		* (1.0 + minf(sum.crit, 100.0) / 100.0 * sum.critd / 100.0) / 1.03 * (1.0 + sum.area / 200.0)


## Used to sort the arsenal and decide what to throw away: damage per second, and a little for the rest.
static func score(w: Dictionary) -> float:
	var s := dps(w)
	for a in w.affixes:
		if not a.id in ["dmg", "flat", "speed", "crit", "critd", "area", "echo"]:
			s *= 1.0 + a.val / 400.0
	return s * (1.0 + 0.25 * power_level(w))
