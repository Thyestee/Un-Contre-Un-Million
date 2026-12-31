class_name Stats
## Every bonus in the game is a number under one of these keys, whatever its source:
## relic, weapon affix, perk or talent. TEXT describes one for the player.

const TEXT := {
	dmg = "+%s %% dégâts",
	flat = "+%s dégâts fixes",
	speed = "+%s %% vitesse d'attaque",
	crit = "+%s %% chances de critique",
	critd = "+%s %% dégâts critiques",
	overcrit = "+%s %% chances qu'un critique soit un supercritique",
	area = "+%s %% taille des attaques",
	reach = "+%s %% portée",
	life = "+%s %% vie max",
	leech = "+%s %% de vie par 10 ennemis tués",
	armor = "+%s armure",
	move = "+%s %% vitesse de déplacement",
	cdr = "-%s %% de recharge des techniques et des pouvoirs",
	special = "+%s %% dégâts des techniques et des pouvoirs",
	echo = "%s %% de chances de frapper deux fois",
	boom = "%s %% de chances qu'un tué explose",
	burn = "%s %% de chances d'embraser",
	burnp = "+%s %% dégâts des flammes",
	frost = "%s %% de chances de geler",
	shock = "%s %% de chances de foudroyer autour",
	knock = "+%s %% recul infligé",
	regen = "+%s %% vie par seconde",
	jump = "+%s saut en l'air",
	revive = "Vous relève %s fois par expédition",
	dash = "+%s esquive en réserve",
	xp = "+%s %% expérience",
	exec = "Achève les ennemis sous %s %% de vie",
	frenzy = "Tuer : +%s %% vitesse d'attaque pendant 3 s",
	rage = "+%s %% dégâts sous la moitié de votre vie",
	rampart = "-%s %% dégâts subis sous 35 %% de vie",
	dashburst = "L'esquive explose : %s %% des dégâts de l'arme",
	thorns = "Être touché déclenche une onde (dégâts ×%s)",
	orbit = "Lames tournantes (+%s)",
	storm = "Foudre chaque seconde (+%s)",
	nova = "Onde toutes les 5 s (+%s)",
	meteor = "Météorite toutes les 6 s (+%s)",
	pierce = "Les tirs traversent %s ennemi de plus",
	shots = "+%s projectile par tir",
	chain = "+%s rebond d'éclair",
	perfect = "Une attaque sur quatre : dégâts doublés et +100 %% de critique",
	whirl = "Le Tourbillon dure deux fois plus longtemps",
	axes = "Le Lancer boomerang envoie trois haches",
	aftershock = "Le Séisme est suivi de deux répliques",
	fracture = "Chaque coup ouvre une faille devant vous",
	unmoved = "Ni recul ni ralentissement",
	chargeblast = "La Charge se termine par une explosion",
	sweep = "Un coup sur trois balaie tout autour de vous",
	deluge = "La Pluie de flèches dure deux fois plus longtemps",
	boltblast = "Les carreaux explosent à l'impact",
	meteors = "Le Météore tombe trois fois",
	novatwice = "La Nova de glace frappe deux fois",
	tempest = "La Tempête frappe deux fois plus",
	vsburn = "+%s %% dégâts aux ennemis en feu",
	vsfrost = "+%s %% dégâts aux ennemis gelés",
	vgreen = "+%s %% dégâts aux gobelins et aux orcs",
	vgiant = "+%s %% dégâts aux ogres",
	vdead = "+%s %% dégâts aux squelettes et aux zombies",
	emberstep = "L'esquive embrase son sillage (%s %% des dégâts)",
	chill = "Être touché gèle tout autour de vous (dégâts ×%s)",
	winter = "Le froid vous entoure et gèle les ennemis proches (+%s)",
	spark = "Courir attire la foudre sur l'ennemi le plus proche (+%s)",
	lowleech = "+%s %% de soins par ennemi tué sous la moitié de votre vie",
	rooted = "Immobile : +%s %% dégâts, et vous encaissez mieux",
	momentum = "En pleine course : +%s %% dégâts",
	stomp = "Retomber d'un saut fait trembler le sol (dégâts ×%s)",
	gold = "+%s %% d'or par ennemi tué",
	goldwave = "Vague terminée : prime de %s %% de ses ennemis en or",
	greed = "+%s %% dégâts par zéro de votre fortune (10, 100, 1 000…)",
	wisp = "Tous les 20 ennemis tués, un feu follet frappe (+%s)",
	harvest = "+%s %% dégâts par vague terminée de l'expédition",
}


## Flat damage found during a run grows as weapons do, or it would be worth nothing after ten waves.
static func flat_scale(wave: int) -> float:
	return pow(Weapons.GROWTH, wave - 1)


static func table() -> Dictionary:
	var s := {}
	for key in TEXT:
		s[key] = 0.0
	return s


static func text(key: String, value: float) -> String:
	var t: String = TEXT[key]
	if key == "flat":
		value *= flat_scale(G.wave)
		if absf(value) >= 10.0:
			value = roundf(value)
	var n := ("%.1f" % value).trim_suffix(".0").replace(".", ",")
	if value < 0.0:
		t = t.trim_prefix("+")
	return t % n if "%s" in t else t.replace("%%", "%")


static func describe(bonus: Dictionary, times := 1.0, glue := ", ") -> String:
	var parts := PackedStringArray()
	for key in bonus:
		parts.append(text(key, bonus[key] * times))
	return glue.join(parts)
