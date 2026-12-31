class_name Techniques
## The techniques that open every specialisation. Two at most per kind of weapon: right click and E.
## What they do is in scripts/player/casts.gd, one function per id.

const MAX := 2

# cd: recharge in seconds. place: range and radius, for those aimed at the ground.
# swing: how long the gesture lasts, and when it lands. anim: which one, if it is not that of the weapon.
const LIST := {
	estoc = {name = "Estoc fulgurant", cd = 5.0, swing = [0.5, 0.06], anim = "thrust", text = "Vous foncez sur dix mètres et transpercez tout : dégâts ×3,5, critique assuré"},
	tourbillon = {name = "Tourbillon", cd = 6.0, text = "Quatre tours de lame autour de vous (dégâts ×1,4 chacun), sans cesser d'avancer"},
	garde = {name = "Garde d'acier", cd = 12.0, text = "5 s : dégâts subis -60 %, et chaque coup reçu est renvoyé en onde de choc"},

	guillotine = {name = "Guillotine", cd = 7.0, swing = [0.8, 0.4], anim = "smash", text = "Bond puis coup vertical sur neuf mètres : dégâts ×6, achève sous 25 % de vie"},
	rage = {name = "Rage sanglante", cd = 14.0, text = "6 s : +50 % de vitesse d'attaque et +40 % de dégâts"},
	boomerang = {name = "Lancer boomerang", cd = 7.0, text = "La hache traverse la mêlée et revient (dégâts ×2,2 à l'aller et au retour)"},

	seisme = {name = "Séisme", cd = 9.0, swing = [0.8, 0.5], text = "Bond, puis onde de choc géante : dégâts ×3 et étourdit"},
	enclume = {name = "Marteau céleste", cd = 8.0, place = [35.0, 6.0], swing = [0.65, 0.12], text = "Un marteau géant s'abat où vous visez : dégâts ×5 et étourdit"},
	pierre = {name = "Peau de pierre", cd = 15.0, text = "6 s : dégâts subis -70 %, rien ne vous repousse, et vos pas font trembler le sol"},

	harpon = {name = "Harpon", cd = 6.0, swing = [0.5, 0.08], text = "Traverse tout sur 32 m (dégâts ×4) et ramène les survivants vers vous"},
	charge = {name = "Charge", cd = 5.0, swing = [0.5, 0.08], text = "Vous chargez à travers les rangs : dégâts ×2,8"},
	moulinet = {name = "Moulinet", cd = 9.0, text = "2,4 s : la lance tournoie, frappe quinze fois autour de vous et pare la moitié des dégâts"},

	perforant = {name = "Tir perforant", cd = 7.0, swing = [0.6, 0.0], text = "Une flèche traverse tout sur 60 m : dégâts ×7, critique assuré"},
	rafale = {name = "Rafale", cd = 14.0, swing = [0.6, 0.0], text = "5 s : +70 % de vitesse de tir et deux flèches de plus"},
	pluie = {name = "Pluie de flèches", cd = 8.0, place = [45.0, 7.0], swing = [0.6, 0.0], text = "Seize flèches tombent sur la zone visée (dégâts ×0,8 chacune)"},

	explosif = {name = "Carreau explosif", cd = 7.0, swing = [0.9, 0.0], text = "Une grande explosion qui embrase : dégâts ×2,4"},
	tourelle = {name = "Baliste", cd = 16.0, place = [22.0, 1.6], swing = [0.9, 0.0], text = "Pose une baliste qui tire quatre fois par seconde pendant 10 s"},
	foreuse = {name = "Carreau-foreuse", cd = 8.0, swing = [0.9, 0.0], text = "Un énorme carreau lent qui broie tout sur son passage, plusieurs fois par seconde"},

	brasier = {name = "Terre en feu", cd = 9.0, place = [35.0, 5.5], swing = [0.65, 0.12], text = "Le sol brûle 7 s : dégâts ×0,9 toutes les 0,4 s et embrase"},
	meteore = {name = "Météore", cd = 10.0, place = [50.0, 7.5], swing = [0.65, 0.12], text = "Une météorite écrase la zone visée : dégâts ×5 et embrase"},
	canonnade = {name = "Canonnade", cd = 11.0, swing = [1.1, 0.1], text = "Dix boules de feu en une seconde"},

	blizzard = {name = "Blizzard", cd = 11.0, place = [32.0, 7.5], swing = [0.8, 0.12], text = "Une tempête de neige gèle la zone 7 s : dégâts ×1,4 toutes les 0,45 s"},
	nova = {name = "Nova de glace", cd = 8.0, swing = [0.8, 0.12], text = "Une explosion de froid autour de vous : dégâts ×4 et gèle"},
	pics = {name = "Pics de glace", cd = 6.0, swing = [0.8, 0.12], text = "Une ligne de pics jaillit devant vous sur 18 m : dégâts ×3 et gèle"},

	orbe = {name = "Sphère d'orage", cd = 9.0, swing = [0.8, 0.12], text = "Une sphère avance lentement et foudroie tout autour d'elle pendant 4 s"},
	tempete = {name = "Tempête", cd = 10.0, place = [32.0, 10.0], swing = [0.8, 0.12], text = "Quatorze éclairs frappent la zone visée (dégâts ×1,6 chacun)"},
	eclair = {name = "Pas de l'éclair", cd = 6.0, swing = [0.4, 0.05], text = "Vous vous téléportez 11 m plus loin ; la foudre frappe au départ et à l'arrivée (dégâts ×3)"},

	ouragan = {name = "Ouragan de haches", cd = 11.0, text = "4 s : deux grandes haches tournent autour de vous (dégâts ×1,1 à chaque passage)"},
	mille = {name = "Mille lames", cd = 9.0, swing = [0.25, 0.08], text = "Quatorze entailles en une seconde devant vous (dégâts ×0,9 chacune)"},
	tonnerre = {name = "Tonnerre jumeau", cd = 9.0, swing = [0.8, 0.3], text = "Les deux armes frappent le sol : cinq failles s'ouvrent devant vous (dégâts ×1,6)"},
}


static func place(id: String) -> Array:
	return LIST[id].get("place", [])
