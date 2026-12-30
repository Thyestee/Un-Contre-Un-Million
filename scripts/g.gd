extends Node
## Autoload "G": the run (gold, wave, weapons, relics), the permanent progress (souls), settings and saving.

signal changed
signal mastered(type: String, level: int)

const SAVE_PATH := "user://sauvegarde.json"
const BAG_SIZE := 24
const HORDE_SIZES := [1500, 4000, 10000, 20000]
const HORDE_NAMES := ["Légère (1 500)", "Grande (4 000)", "Immense (10 000)", "Démesurée (20 000)"]

# Permanent
var souls := 0
var soul_levels := {}
var prestiges := 0
var best_wave := 0
var total_kills := 0
var victories := 0
var kills_by_class := PackedInt64Array()
var mastery := {} # weapon type -> kills made with it
var talents := {} # weapon type -> ranks, one row per specialisation

# This run
var wave := 1 # the wave to fight next
var gold := 0
var weapons: Array = []
var equipped: Array = [0, -1] # indices in weapons
var relics := {}
var offers: Array = []
var rerolls := 0
var run_seed := 0
var run_kills := 0
var level := 1
var xp := 0.0
var perks := {}
var pending := 0 # levels gained whose perk is still to be chosen
var choices := [] # perks on offer: kept until one is taken, so that pausing never rerolls them

var _checkpoint := {} # the run as it was when the current wave started

var settings := {sens = 1.0, volume = 0.8, music = 0.5, fov = 100.0, horde = -1, fullscreen = false}
var args := {}
var persist := true
var stats := {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	kills_by_class.resize(Bestiary.LIST.size())
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	persist = not args.has("no-save")
	reset_run([])
	load_game()
	if settings.horde < 0:
		var discrete := RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
		settings.horde = 2 if discrete else 0
	compute_stats()


# --- Economy -------------------------------------------------------------------

func discount() -> float:
	return 1.0 - 0.03 * lvl("marchandage")


func lvl(id: String) -> int:
	return int(soul_levels.get(id, 0))


func add_gold(n: int) -> void:
	gold += n


func spend(n: int) -> bool:
	if gold < n:
		return false
	gold -= n
	return true


func luck(chest: Dictionary) -> float:
	return chest.luck + 0.15 * lvl("destin")


func chest_price(chest: Dictionary) -> int:
	return maxi(1, roundi(chest.price * discount()))


## Buys `n` chests and returns the weapons found.
func gamble(chest_id: int, n: int) -> Array:
	var chest: Dictionary = Weapons.CHESTS[chest_id]
	if wave < chest.wave or not spend(chest_price(chest) * n):
		return []
	var found := []
	for i in n:
		var w := Weapons.roll(mini(wave, chest.cap), luck(chest), 0.06 * lvl("facettes"), rng)
		found.append(w)
		add_weapon(w)
	save_game()
	changed.emit()
	return found


## The bag is limited: when it overflows, the weakest unequipped weapon goes.
func add_weapon(w: Dictionary) -> void:
	weapons.append(w)
	while weapons.size() > BAG_SIZE:
		var worst := -1
		for i in weapons.size():
			if not i in equipped and (worst < 0 or Weapons.score(weapons[i]) < Weapons.score(weapons[worst])):
				worst = i
		drop_weapon(worst)


func drop_weapon(index: int) -> void:
	if index in equipped:
		return
	weapons.remove_at(index)
	for s in 2:
		if equipped[s] > index:
			equipped[s] -= 1


func equip(index: int, slot: int) -> void:
	var other := 1 - slot
	if equipped[other] == index:
		equipped[other] = equipped[slot]
	equipped[slot] = index
	if equipped[0] < 0: # the first slot is never empty
		equipped[0] = equipped[1]
		equipped[1] = -1
	compute_stats()
	save_game()
	changed.emit()


func roll_offers() -> void:
	offers.clear()
	var ids := Relics.LIST.keys()
	while offers.size() < 4 + lvl("etal"):
		var total := 0.0
		var table := {}
		for id in ids:
			var r: Dictionary = Relics.LIST[id]
			if id in offers.map(func(o): return o.id) or (r.get("max", 0) > 0 and relics.get(id, 0) >= r.max):
				continue
			table[id] = Relics.WEIGHTS[r.q] * pow(1.0 + 0.02 * wave, r.q)
			total += table[id]
		var pick := rng.randf() * total
		for id in table:
			pick -= table[id]
			if pick <= 0.0:
				offers.append({id = id, sold = false})
				break


func offer_price(id: String) -> int:
	return maxi(1, roundi(Relics.price(id, wave, relics.get(id, 0)) * discount()))


func reroll_price() -> int:
	return maxi(1, roundi(4 * Waves.price_mult(wave) * pow(1.6, rerolls) * discount()))


func reroll() -> bool:
	if not spend(reroll_price()):
		return false
	rerolls += 1
	roll_offers()
	save_game()
	changed.emit()
	return true


func buy_offer(index: int) -> bool:
	var offer: Dictionary = offers[index]
	if offer.sold or not spend(offer_price(offer.id)):
		return false
	offer.sold = true
	relics[offer.id] = int(relics.get(offer.id, 0)) + 1
	compute_stats()
	save_game()
	changed.emit()
	return true


func buy_soul(id: String) -> bool:
	var cost := Relics.soul_cost(id, lvl(id))
	if souls < cost or lvl(id) >= Relics.SOULS[id].max:
		return false
	souls -= cost
	soul_levels[id] = lvl(id) + 1
	compute_stats()
	save_game()
	changed.emit()
	return true


# --- Experience ----------------------------------------------------------------

## Kills feed the run level and the mastery of the weapon in hand.
func gain_kills(n: int, type: String) -> void:
	total_kills += n
	run_kills += n
	add_gold(n) # one gold per enemy, always
	var before := mastery_level(type)
	mastery[type] = int(mastery.get(type, 0)) + n
	if mastery_level(type) > before:
		mastered.emit(type, mastery_level(type))
	xp += n * (1.0 + stats.xp / 100.0)
	_level_up()


func _level_up() -> void:
	while xp >= Perks.need(level):
		xp -= Perks.need(level)
		level += 1
		pending += 1


func perk_choices() -> Array:
	if choices.is_empty():
		choices = Perks.roll(2 + lvl("voie"), perks, level, rng)
	return choices


func take_perk(id: String) -> void:
	perks[id] = int(perks.get(id, 0)) + 1
	pending = maxi(pending - 1, 0)
	choices = []
	compute_stats()
	changed.emit()


func mastery_level(type: String) -> int:
	return Talents.level(int(mastery.get(type, 0)))


func talent_points(type: String) -> int:
	return mastery_level(type) - Talents.spent(talents.get(type, Talents.blank()))


func learn(type: String, branch: int, node: int) -> bool:
	var tree: Array = talents.get(type, Talents.blank())
	if talent_points(type) <= 0 or not Talents.open(tree, branch, node) or tree[branch][node] >= Talents.TREES[type][branch].nodes[node][1]:
		return false
	tree[branch][node] += 1
	talents[type] = tree
	compute_stats()
	save_game()
	changed.emit()
	return true


func forget(type: String) -> void:
	talents.erase(type)
	compute_stats()
	save_game()
	changed.emit()


## Remembers the run before a wave: leaving in the middle of it brings all this back.
func checkpoint() -> void:
	_checkpoint = {gold = gold, xp = xp, level = level, perks = perks.duplicate(), pending = pending, run_kills = run_kills, relics = relics.duplicate()}


func abandon_wave() -> void:
	for key in _checkpoint:
		set(key, _checkpoint[key])
	_checkpoint = {}
	compute_stats()
	save_game()


# --- Run -----------------------------------------------------------------------

func waves_done() -> int:
	return wave - 1


func wave_cleared() -> void:
	_checkpoint = {}
	wave += 1
	best_wave = maxi(best_wave, waves_done())
	rerolls = 0
	roll_offers()
	save_game()


## Ends the run: every finished wave turns into souls, everything else starts over.
func prestige(kept: Array) -> int:
	var gain := Waves.souls(waves_done())
	souls += gain
	prestiges += 1
	reset_run(kept.slice(0, lvl("coffre")))
	save_game()
	changed.emit()
	return gain


func start_gold() -> int:
	return 0 if lvl("bourse") == 0 else 20 * (int(pow(2, lvl("bourse"))) - 1)


func reset_run(kept: Array) -> void:
	wave = 1
	gold = start_gold()
	weapons = [Weapons.starter()] + kept
	equipped = [0, -1]
	if not kept.is_empty():
		equipped = [1, 2 if kept.size() > 1 else 0]
	relics = {}
	rerolls = 0
	run_seed = rng.randi()
	run_kills = 0
	level = 1
	xp = 0.0
	perks = {}
	pending = 0
	choices = []
	_checkpoint = {}
	roll_offers()
	compute_stats()


func weapon(slot: int) -> Dictionary:
	return weapons[equipped[slot]] if equipped[slot] >= 0 else {}


## Sums soul upgrades, relics and the weapon in hand into one table of bonuses.
func compute_stats(slot := 0) -> void:
	var s := Stats.table()
	s.merge({crit = 5.0, critd = 60.0, regen = 0.3, dash = 2.0}, true)
	for id in relics:
		if Relics.LIST.has(id):
			for key in Relics.LIST[id].stats:
				s[key] += Relics.LIST[id].stats[key] * relics[id]
	for id in perks:
		for key in Perks.LIST[id].stats:
			s[key] += Perks.LIST[id].stats[key] * perks[id]
	for key in Perks.PER_LEVEL:
		s[key] += Perks.PER_LEVEL[key] * (level - 1)
	var w := weapon(slot)
	if not w.is_empty():
		if talents.has(w.type):
			Talents.add_to(s, w.type, talents[w.type])
		for a in w.affixes:
			s[a.id] += a.val
		if w.power != "":
			s[w.power] += 2.0
		if Weapons.TYPES[w.type].get("guard", false): # short range means standing in the crowd
			s.leech += Weapons.GUARD_LEECH
	s.speed += 4.0 * lvl("souffle")
	s.move += 4.0 * lvl("souffle")
	s.area += 6.0 * lvl("ampleur")
	# Souls multiply everything found during the run instead of just adding to it.
	s.dmg_mult = (1.0 + s.dmg / 100.0) * (1.0 + 0.12 * lvl("force"))
	s.max_hp = 100.0 * (1.0 + s.life / 100.0) * (1.0 + 0.12 * lvl("coeur"))
	s.area_mult = 1.0 + s.area / 100.0
	s.reach_mult = 1.0 + s.reach / 100.0
	s.special_mult = 1.0 + s.special / 100.0
	s.speed_mult = 1.0 + s.speed / 100.0
	s.move_mult = 1.0 + minf(s.move, 90.0) / 100.0
	s.cdr_mult = 100.0 / (100.0 + s.cdr)
	s.taken_mult = 100.0 / (100.0 + s.armor)
	if not w.is_empty() and Weapons.TYPES[w.type].get("guard", false):
		s.taken_mult *= Weapons.GUARD
	stats = s


# --- Saving --------------------------------------------------------------------

func save_game() -> void:
	if not persist:
		return
	var data := {
		version = 2, souls = souls, soul_levels = soul_levels, prestiges = prestiges, best_wave = best_wave,
		total_kills = total_kills, victories = victories, kills_by_class = Array(kills_by_class),
		wave = wave, gold = gold, weapons = weapons, equipped = equipped, relics = relics, offers = offers,
		rerolls = rerolls, run_seed = run_seed, run_kills = run_kills, settings = settings,
		level = level, xp = xp, perks = perks, pending = pending, mastery = mastery, talents = talents,
	}
	data.merge(_checkpoint, true) # a wave left unfinished starts over
	# Write aside, then swap, so a crash can never leave half a save.
	var file := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
	file.close()
	DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)


func load_game() -> void:
	if not persist or not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary:
		DirAccess.copy_absolute(SAVE_PATH, SAVE_PATH + ".illisible")
		return
	apply_save(data)


func apply_save(data: Dictionary) -> void:
	for key in ["souls", "prestiges", "best_wave", "total_kills", "victories", "wave", "gold", "rerolls", "run_seed", "run_kills", "level", "pending"]:
		set(key, int(data.get(key, get(key))))
	wave = clampi(wave, 1, Waves.LAST + 1)
	soul_levels = data.get("soul_levels", {})
	relics = data.get("relics", {})
	xp = float(data.get("xp", 0.0))
	perks = _known(data.get("perks", {}), Perks.LIST)
	mastery = _known(data.get("mastery", {}), Weapons.TYPES)
	talents = {}
	for type in _known(data.get("talents", {}), Weapons.TYPES):
		talents[type] = data.talents[type].map(func(branch): return branch.map(func(n): return int(n)))
	settings.merge(data.get("settings", {}), true)
	settings.horde = int(settings.horde)
	var kills: Array = data.get("kills_by_class", [])
	var old: bool = int(data.get("version", 1)) < 2
	if old: # fewer classes since, and the field of view is now horizontal
		settings.fov = 100.0
		xp = float(data.get("run_kills", 0)) # the levels this run would have given
		_level_up()
	for i in kills_by_class.size():
		var from: int = Bestiary.FROM_V1[i] if old else i
		if from < kills.size():
			kills_by_class[i] = int(kills[from])
	var list := []
	for w in data.get("weapons", []):
		if w is Dictionary and Weapons.TYPES.has(w.get("type", "")):
			w.q = clampi(int(w.q), 0, Weapons.QUALITIES.size() - 1)
			w.ilvl = int(w.ilvl)
			w.affixes = w.affixes.filter(func(a): return Weapons.AFFIXES.has(a.id))
			list.append(w)
	if not list.is_empty():
		weapons = list
		var e: Array = data.get("equipped", [0, -1])
		equipped = [clampi(int(e[0]), 0, list.size() - 1), clampi(int(e[1]), -1, list.size() - 1)]
	offers = data.get("offers", []).filter(func(o): return Relics.LIST.has(o.id))
	if offers.is_empty():
		roll_offers()


## Drops the entries this version no longer knows.
static func _known(saved: Dictionary, list: Dictionary) -> Dictionary:
	var out := {}
	for id in saved:
		if list.has(id):
			out[id] = saved[id]
	return out


## 1234567 -> "1 234 567"
static func num(n: float) -> String:
	var text := str(int(absf(n)))
	var out := ""
	for i in text.length():
		if i > 0 and (text.length() - i) % 3 == 0:
			out += " "
		out += text[i]
	return ("-" if n < 0 else "") + out


static func short(n: float) -> String:
	if n >= 1e6:
		return ("%.1f M" % (n / 1e6)).replace(".", ",")
	if n >= 1e4:
		return "%d k" % int(n / 1000)
	return num(n)
