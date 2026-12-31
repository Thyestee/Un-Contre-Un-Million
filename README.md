# Un contre un million

Roguelike incrémental médiéval en vue à la première personne, fait avec Godot 4.7.
Cinquante vagues de gobelins, d'orcs, d'ogres, de squelettes et de zombies. La première compte 10 ennemis, la dernière **1 000 000**.

![La vague 20 dans le village](docs/combat.jpg)

## Jouer

1. Téléchargez `Un-Contre-Un-Million-Lanceur.exe` depuis la [dernière version](https://github.com/Thyestee/Un-Contre-Un-Million/releases/latest).
2. Lancez-le : il installe le jeu dans un dossier `jeu` à côté de lui, le met à jour à chaque nouvelle version et le démarre.

L'exécutable n'est pas signé, donc Windows peut afficher un avertissement au premier lancement.
Il faut Windows 64 bits et une carte graphique compatible Vulkan. Si le jeu ralentit, baissez « Ennemis affichés à la fois » dans les options.

## Règles

- **Lieux** : le village, le cimetière, les égouts et la grande ville. On change de lieu toutes les 5 vagues, dans un ordre propre à chaque expédition, et chaque lieu est généré à nouveau.
- **Or** : 1 par ennemi tué, plus les bonus de perks et de l'autel. Il sert à acheter des reliques et à ouvrir des coffres.
- **Coffres** : une arme au hasard parmi 9 types, de Commun (1 affixe) à Mythique (6 affixes). Les Légendaires et les Mythiques ont en plus un pouvoir. Le niveau compte plus que la qualité : une Commune de niveau 10 bat une Mythique de niveau 5.
- **Deux armes** : épées, hachettes et petits marteaux se tiennent aussi à deux, un dans chaque main. Cette façon de se battre a sa propre maîtrise.
- **Niveaux** : les ennemis tués font monter de niveau. Chaque niveau propose 2 perks au hasard, à garder jusqu'à la fin de l'expédition. Ils sont répartis en 9 thèmes : 3 perks d'un même thème éveillent son affinité, 6 sa maîtrise. « Troisième voie » (1 000 âmes) en propose un troisième. Les perks cumulables ont une qualité, de Commun à Unique, que la chance améliore.
- **Dégâts** : (arme + dégâts fixes) × pourcentages. Les dégâts fixes suivent la vague en cours. Au-delà de 100 %, les chances de critique, de double frappe, d'éclair et d'explosion deviennent des chances de supercritique, qui applique deux fois le bonus critique.
- **Maîtrises** : tuer avec un type d'arme fait progresser sa maîtrise, jusqu'au niveau 50. Chaque niveau donne un point à placer dans l'une des 3 spécialisations de ce type. Le premier point d'une spécialisation apprend sa technique ; on peut en connaître deux à la fois. Les maîtrises sont permanentes et les points se reprennent librement.
- **Âmes** : gagnées uniquement par le prestige. La vague 1 vaut 1 âme, la vague 2 en vaut 2, et ainsi de suite (10 vagues = 55 âmes, 50 vagues = 1 275).
- **Prestige** : on repart de la vague 1 sans or, ni armes, ni reliques, ni niveaux. Les maîtrises, les âmes et ce qu'elles achètent à l'autel sont permanents : puissance, survie, or par ennemi et par vague, chance dans tous les coffres, perks et reliques de départ.
- **Bénédictions et jalons** : chaque prestige offre un bonus permanent parmi trois, selon les vagues terminées. Dix jalons récompensent la meilleure vague atteinte.
- **Mort** : elle met fin à l'expédition et convertit les vagues terminées en âmes.

## Commandes

Les touches suivent leur position sur le clavier : ZQSD sur un AZERTY, WASD sur un QWERTY.

| | |
|---|---|
| ZQSD, souris | Se déplacer, viser |
| Clic gauche | Attaquer |
| Clic droit, E | Première et deuxième technique apprises |
| Technique maintenue | Voir la zone des techniques à placer au sol : relâcher frappe, le clic gauche annule |
| 1, 2, 3 ou souris | Choisir un perk |
| Maj | Esquive, invulnérable |
| Espace | Sauter, évite les ondes de choc |
| A, molette, 1, 2 | Changer d'arme |
| Tab / Entrée | Campement / lancer la vague |
| Échap | Pause |

## Les ennemis

Aucun ne tire : tous viennent au contact.

| Race | Classes et comportements |
|---|---|
| Gobelins | **Coupe-jarret** : zigzague, bondit, s'enfuit · **Bombardier** : fonce et explose · **Chaman** : soigne et accélère la meute |
| Orcs | **Guerrier** : enchaîne trois coups · **Berserker** : rôde, charge, s'enrage · **Porte-bouclier** : bloque de face, puis charge |
| Ogres | **Brute** : onde de choc à sauter · **Bélier** : charge en ligne puis reste étourdi · **Glouton** : aspire puis s'écrase |
| Squelettes | **Épéiste** : encercle et estoque · **Chevalier revenant** : se relève une fois |
| Zombies | **Rôdeur** : titube et agrippe · **Coureur** : sprints erratiques et bonds · **Gonflé** : éclate en nuage toxique |

## Développement

La horde est simulée sur la carte graphique. À chaque image, `scripts/horde/horde.gd` envoie le joueur et ses attaques à deux compute shaders,
qui font bouger, attaquer et mourir chaque ennemi, écrivent directement les MultiMesh affichés, puis renvoient ce qui s'est passé.
Chaque ennemi est compté individuellement ; jusqu'à 20 000 sont présents en même temps et les renforts arrivent au fil des morts.

- `shaders/horde_field.glsl` : carte des murs et champ de direction qui guide les ennemis autour des obstacles
- `shaders/horde_enemies.glsl` : états et patterns des 14 classes. `horde_gas.glsl` : nuages toxiques
- `shaders/cel.gdshaderinc`, `shaders/ink.gdshader`, `scripts/world/look.gd` : matières, contours, lumière
- `scripts/world/palette.gd` : les 12 couleurs dont tout le reste est tiré
- `scripts/data/` : bestiaire, vagues, armes, reliques, perks, talents, améliorations d'âmes
- `tools/sculpt/` : modelage des ennemis, des mains et du décor, enregistrés dans `models/`
- `scripts/g.gd` : état de la partie, économie, sauvegarde
- `scripts/player/` : déplacements, attaques, mains et armes à l'écran
- `scripts/world/`, `scripts/ui/` : arène, effets, interface. `scripts/world/places/` : un générateur par lieu, `scripts/world/props.gd` : les petits décors
- `launcher/` : le lanceur, un second projet Godot

Les modèles, les sons et la musique sont générés par le code.

```bash
godot --headless --path . res://tests/tests.tscn -- --no-save   # tests des règles
godot --path . res://tests/flow.tscn -- --no-save              # parcours complet au clavier et à la souris (carte graphique requise)
godot --path . res://tests/paths.tscn -- --no-save --place=3 --layout=7   # ennemis coincés derrière un obstacle, par lieu et par plan
godot --path . res://tests/combos.tscn -- --no-save --type=arc  # chaque arme avec chaque spécialisation et chaque thème de perks
godot --headless --path . -s tools/sculpt/bake.gd                # refaire models/ après un changement dans tools/sculpt
godot --path . -- --no-save --screen=wave --wave=30 --sim=500   # essayer une vague avancée (options dans scripts/main.gd)
GODOT=chemin/vers/godot tools/build.sh v0.4.0                   # compiler dans build/
```

### Publier une version

Écrire les nouveautés dans `docs/versions/vX.Y.Z.md`, puis pousser un tag : le workflow teste, compile et publie. Les lanceurs récupèrent la version au démarrage suivant.

```bash
git tag vX.Y.Z && git push origin vX.Y.Z
```
