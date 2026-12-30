class_name Bestiary
## The 20 race + class combos. Order matters: the index is the class id used by the compute shaders.
## Behaviour itself lives in shaders/horde_enemies.glsl.

const RACES := ["Gobelin", "Orc", "Ogre", "Squelette", "Zombie"]

# hp, speed, radius, height, damage, range, windup, cooldown, scale, knockback resistance, area radius,
# pose, telegraph (0 none, >0 circle radius, <0 line length), telegraph state, unlock wave, weight in a wave
const LIST := [
	{name = "Coupe-jarret", race = 0, hp = 18, speed = 5.2, radius = .35, height = 1.2, dmg = 7, reach = 1.6, windup = .35, cd = 2.2, resist = 0., aoe = 0., pose = 1, tele = 0., wave = 1, weight = 1.2,
		desc = "Zigzague, bondit dague en avant, puis s'enfuit avant de revenir."},
	{name = "Archer", race = 0, hp = 14, speed = 4.2, radius = .35, height = 1.2, dmg = 7, reach = 22., windup = .8, cd = 2.8, resist = 0., aoe = 0., pose = 2, tele = 0., wave = 4, weight = .5,
		desc = "Garde ses distances, tourne autour de vous et anticipe vos déplacements."},
	{name = "Bombardier", race = 0, hp = 12, speed = 6.2, radius = .38, height = 1.25, dmg = 22, reach = 3.2, windup = .75, cd = 0., resist = 0., aoe = 4.2, pose = 8, tele = 4.2, wave = 8, weight = .5,
		desc = "Fonce droit sur vous, bombe allumée. Sortez du cercle avant l'explosion."},
	{name = "Chaman", race = 0, hp = 26, speed = 3.6, radius = .38, height = 1.25, dmg = 0, reach = 26., windup = 1., cd = 5., resist = 0., aoe = 0., pose = 3, tele = 0., wave = 14, weight = .15,
		desc = "Se cache derrière la meute, qu'il soigne et accélère. À tuer en priorité."},
	{name = "Guerrier", race = 1, hp = 55, speed = 3.6, radius = .55, height = 2., dmg = 12, reach = 2.6, windup = .5, cd = 1.8, resist = .3, aoe = 0., pose = 0, tele = 0., wave = 6, weight = 1.,
		desc = "Avance sans faiblir et enchaîne trois coups. Le dernier est le plus lourd."},
	{name = "Berserker", race = 1, hp = 48, speed = 4.6, radius = .55, height = 2., dmg = 14, reach = 2.4, windup = .45, cd = 3.5, resist = .3, aoe = 0., pose = 4, tele = 0., wave = 10, weight = .6,
		desc = "Rôde en cercle puis charge en vous suivant. Blessé, il devient enragé."},
	{name = "Lanceur de haches", race = 1, hp = 42, speed = 3.6, radius = .55, height = 2., dmg = 10, reach = 15., windup = .7, cd = 3.2, resist = .3, aoe = 0., pose = 7, tele = 0., wave = 17, weight = .4,
		desc = "S'arrête à mi-distance et lance trois haches en éventail."},
	{name = "Porte-bouclier", race = 1, hp = 70, speed = 2.6, radius = .6, height = 2., dmg = 11, reach = 3.4, windup = .5, cd = 2.6, resist = .6, aoe = 0., pose = 6, tele = 0., wave = 12, weight = .5,
		desc = "Son bouclier absorbe 85 % des dégâts de face. Frappez-le après sa charge."},
	{name = "Brute", race = 2, hp = 260, speed = 2.6, radius = 1.2, height = 3.8, dmg = 28, reach = 5., windup = 1.1, cd = 2.6, resist = .85, aoe = 6.5, pose = 4, tele = 6.5, wave = 9, weight = .1,
		desc = "Écrase le sol. Sautez au moment de l'impact pour éviter l'onde de choc."},
	{name = "Lanceur de rochers", race = 2, hp = 200, speed = 2.2, radius = 1.2, height = 3.8, dmg = 26, reach = 42., windup = 1.3, cd = 4.5, resist = .85, aoe = 4., pose = 7, tele = 0., wave = 15, weight = .07,
		desc = "Bombarde de très loin. Un cercle rouge marque le point de chute."},
	{name = "Bélier", race = 2, hp = 240, speed = 3., radius = 1.15, height = 3.6, dmg = 30, reach = 28., windup = 1., cd = 3., resist = .9, aoe = 0., pose = 0, tele = -34., wave = 11, weight = .08,
		desc = "Verrouille une ligne et la traverse à pleine vitesse, puis reste étourdi."},
	{name = "Glouton", race = 2, hp = 320, speed = 2.4, radius = 1.35, height = 3.7, dmg = 26, reach = 13., windup = .7, cd = 4., resist = .9, aoe = 4.8, pose = 4, tele = 4.8, wave = 20, weight = .06,
		desc = "Vous aspire vers sa gueule, puis se laisse tomber de tout son poids."},
	{name = "Épéiste", race = 3, hp = 28, speed = 4.4, radius = .4, height = 1.8, dmg = 9, reach = 2.3, windup = .35, cd = 2., resist = .1, aoe = 0., pose = 1, tele = 0., wave = 3, weight = 1.,
		desc = "Encercle sa proie avec ses semblables et estoque chacun son tour."},
	{name = "Archer", race = 3, hp = 22, speed = 3.2, radius = .4, height = 1.8, dmg = 9, reach = 34., windup = .9, cd = 4., resist = .1, aoe = 0., pose = 2, tele = 0., wave = 7, weight = .45,
		desc = "Tire en cloche, en rang et en rythme : la volée part toutes les quatre secondes."},
	{name = "Mage", race = 3, hp = 24, speed = 3., radius = .4, height = 1.85, dmg = 13, reach = 22., windup = .9, cd = 4.5, resist = .1, aoe = 0., pose = 3, tele = 0., wave = 13, weight = .3,
		desc = "Se téléporte autour de vous et lâche des orbes à tête chercheuse."},
	{name = "Chevalier revenant", race = 3, hp = 75, speed = 2.9, radius = .5, height = 1.95, dmg = 17, reach = 3.2, windup = .8, cd = 2.2, resist = .5, aoe = 3.4, pose = 4, tele = 3.4, wave = 16, weight = .35,
		desc = "Balaie large. Se relève une fois après sa mort : il faut le tuer deux fois."},
	{name = "Rôdeur", race = 4, hp = 38, speed = 1.9, radius = .42, height = 1.75, dmg = 8, reach = 2.2, windup = .6, cd = 1.8, resist = .2, aoe = 0., pose = 5, tele = 0., wave = 2, weight = 1.2,
		desc = "Titube à un rythme imprévisible et vous agrippe, ce qui vous ralentit."},
	{name = "Coureur", race = 4, hp = 26, speed = 6.6, radius = .4, height = 1.7, dmg = 8, reach = 5.5, windup = .25, cd = 2., resist = .1, aoe = 0., pose = 5, tele = 0., wave = 5, weight = .8,
		desc = "Sprinte par à-coups dans des directions folles, puis saute à la gorge."},
	{name = "Cracheur", race = 4, hp = 34, speed = 2.4, radius = .42, height = 1.75, dmg = 9, reach = 15., windup = .7, cd = 3.5, resist = .2, aoe = 0., pose = 3, tele = 0., wave = 18, weight = .35,
		desc = "Crache un acide qui laisse une flaque brûlante au sol."},
	{name = "Gonflé", race = 4, hp = 85, speed = 1.8, radius = .7, height = 1.9, dmg = 18, reach = 3., windup = 1., cd = 0., resist = .4, aoe = 4.6, pose = 9, tele = 4.6, wave = 19, weight = .25,
		desc = "Éclate au contact. Même abattu de loin, il libère un nuage toxique."},
]


static func full_name(id: int) -> String:
	return "%s – %s" % [RACES[LIST[id].race], LIST[id].name]


static func is_ogre(id: int) -> bool:
	return LIST[id].race == 2
