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
var talents := {} # weapon type (or Talents.PAIR) -> ranks, one row per specialisation
var swapped := {} # kinds of weapon whose two techniques trade their keys
var blessings := {} # sum of what was chosen at each prestige
var boons := [] # blessings on offer since the last prestige, for boon_waves finished waves
var boon_waves := 0

# This run
var wave := 1 # the wave to fight next
var gold := 0
var weapons: Array = []
var equipped: Array = [0, -1] # indices in weapons
var offhand := -1 # held in the other hand, along with the first weapon
var relics := {}
var offers: Array = []
var rerolls := 0
var run_seed := 0
var run_kills := 0
var level := 1
var xp := 0.0
var perks := {} # id -> copies of each quality
var pending := 0 # levels gained whose perk is still to be chosen
var choices := [] # perks on offer, as {id, q}: kept until one is taken, so that pausing never rerolls them

var revived := 0 # times already raised from the dead without a relic
var perk_rerolls := 0

var _gold_rest := 0.0
var _mastery_rest := 0.0
var _checkpoint := {} # the run as it was when the current wave started

var settings := {sens = 1.0, volume = 0.8, music = 0.5, fov = 100.0, horde = -1, fullscreen = false, sway = 1.0, blur = 0.7}
var args := {}
var persist := true
var stats := {}
var flags := {} # talents that change the way the weapon in hand fights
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


## The Œil du destin multiplies: it matters as much for a wooden chest as for a royal one.
func luck(chest: Dictionary) -> float:
	return (1.0 + chest.luck) * (1.0 + 0.04 * lvl("destin") + blessings.get("chance", 0.0) / 100.0) - 1.0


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
			if not i in equipped and i != offhand and (worst < 0 or Weapons.score(weapons[i]) < Weapons.score(weapons[worst])):
				worst = i
		drop_weapon(worst)


func drop_weapon(index: int) -> void:
	if index in equipped or index == offhand:
		return
	weapons.remove_at(index)
	if offhand > index:
		offhand -= 1
	for s in 2:
		if equipped[s] > index:
			equipped[s] -= 1


func one_handed(index: int) -> bool:
	return index >= 0 and weapons[index].type in Weapons.ONE_HAND


## Slots 0 and 1 are the two weapons to switch between, slot 2 the second hand of the first one.
func equip(index: int, slot: int) -> void:
	if slot == 2:
		_pair(index)
	else:
		_equip(index, slot)
		if not one_handed(equipped[0]):
			offhand = -1
	compute_stats()
	save_game()
	changed.emit()


func _pair(index: int) -> void:
	if index == offhand: # put away
		offhand = -1
	elif one_handed(index) and one_handed(equipped[0]):
		if index == equipped[0]:
			if offhand < 0:
				return
			equipped[0] = offhand
		elif index == equipped[1]:
			equipped[1] = offhand
		offhand = index


func _equip(index: int, slot: int) -> void:
	if index == offhand:
		offhand = equipped[0] if slot == 0 else -1
	var other := 1 - slot
	if equipped[other] == index:
		equipped[other] = equipped[slot]
	equipped[slot] = index
	if equipped[0] < 0: # the first slot is never empty
		equipped[0] = equipped[1]
		equipped[1] = -1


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
	if wave == 1 and run_kills == 0: # the run has not really begun: what it starts with counts at once
		_head_start(id, 1)
	compute_stats()
	save_game()
	changed.emit()
	return true


# --- Experience ----------------------------------------------------------------

## Kills feed the run level and the mastery of the weapon in hand.
func gain_kills(n: int, type: String) -> void:
	total_kills += n
	run_kills += n
	_gold_rest += n * stats.gold / 100.0
	add_gold(n + int(_gold_rest)) # one gold per enemy, always, plus the bonuses
	_gold_rest -= int(_gold_rest)
	var before := mastery_level(type)
	_mastery_rest += n * 0.1 * lvl("instinct")
	mastery[type] = int(mastery.get(type, 0)) + n + int(_mastery_rest)
	_mastery_rest -= int(_mastery_rest)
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
		choices = Perks.roll(2 + lvl("voie"), perks, level, stats.chance, rng)
	return choices


func take_perk(choice: Dictionary) -> void:
	Perks.add(perks, choice.id, choice.q)
	pending = maxi(pending - 1, 0)
	choices = []
	compute_stats()
	changed.emit()


func reroll_perks() -> bool:
	if perk_rerolls <= 0:
		return false
	perk_rerolls -= 1
	choices = []
	return true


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


## Techniques of the weapon in a slot: the first on the right click, the second on E.
func techs(slot: int) -> Array:
	var k := kind(slot)
	if not talents.has(k):
		return []
	var out := Talents.learned(k, talents[k])
	if swapped.get(k, false):
		out.reverse()
	return out


func swap_techs(k: String) -> void:
	swapped[k] = not swapped.get(k, false)
	save_game()
	changed.emit()


func forget(type: String) -> void:
	talents.erase(type)
	compute_stats()
	save_game()
	changed.emit()


## Remembers the run before a wave: leaving in the middle of it brings all this back.
func checkpoint() -> void:
	_checkpoint = {revived = revived, perk_rerolls = perk_rerolls, gold = gold, xp = xp, level = level, perks = perks.duplicate(true), pending = pending, run_kills = run_kills, relics = relics.duplicate()}


func abandon_wave() -> void:
	for key in _checkpoint:
		set(key, _checkpoint[key])
	_checkpoint = {}
	compute_stats()
	save_game()


# --- Run -----------------------------------------------------------------------

func waves_done() -> int:
	return wave - 1


## Gold paid for finishing the current wave.
func wave_purse() -> int:
	return roundi(Waves.count(wave) * stats.goldwave / 100.0 + 4.0 * lvl("solde") * wave)


func wave_cleared() -> void:
	_checkpoint = {}
	add_gold(wave_purse())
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
	boon_waves = waves_done()
	boons = []
	var pool := Relics.BLESSINGS.keys()
	for i in 3 if boon_waves > 0 else 0:
		boons.append(pool.pop_at(rng.randi() % pool.size()))
	reset_run(kept.slice(0, lvl("coffre")))
	save_game()
	changed.emit()
	return gain


func boon_value(id: String) -> float:
	return snappedf(Relics.BLESSINGS[id].per * boon_waves, 0.1)


func bless(id: String) -> void:
	if not id in boons:
		return
	blessings[id] = float(blessings.get(id, 0.0)) + boon_value(id)
	boons = []
	compute_stats()
	save_game()
	changed.emit()


func start_gold(l := lvl("bourse")) -> int:
	return 20 * (int(pow(2, l)) - 1)


## What `n` more levels of an upgrade add to a run that is just starting.
func _head_start(id: String, n: int) -> void:
	if n <= 0:
		return
	var l := lvl(id)
	match id:
		"bourse": gold += start_gold(l) - start_gold(l - n)
		"veteran": pending += n
		"avis": perk_rerolls += 2 * n
		"lignee":
			for i in weapons.size():
				if weapons[i].get("starter", false):
					weapons[i] = Weapons.starter(l, rng)
		"heritage":
			for i in n:
				var ids := Relics.LIST.keys().filter(func(r): return Relics.LIST[r].q <= 2 and int(relics.get(r, 0)) < maxi(Relics.LIST[r].get("max", 0), 1) or Relics.LIST[r].q <= 1 and not Relics.LIST[r].has("max"))
				var pick: String = ids[rng.randi() % ids.size()]
				relics[pick] = int(relics.get(pick, 0)) + 1
		"etal": roll_offers()


## Erases everything but the settings. The old save is kept aside, just in case.
func reset_progress() -> void:
	if persist and FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, SAVE_PATH + ".avant-reset")
	souls = 0
	soul_levels = {}
	prestiges = 0
	best_wave = 0
	total_kills = 0
	victories = 0
	kills_by_class.fill(0)
	mastery = {}
	talents = {}
	swapped = {}
	blessings = {}
	boons = []
	boon_waves = 0
	reset_run([])
	save_game()
	changed.emit()


func reset_run(kept: Array) -> void:
	wave = 1
	gold = 0
	for w in kept:
		w.erase("starter")
	weapons = [Weapons.starter()] + kept
	equipped = [0, -1]
	offhand = -1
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
	revived = 0
	perk_rerolls = 0
	_gold_rest = 0.0
	_checkpoint = {}
	roll_offers()
	for id in ["bourse", "veteran", "avis", "lignee", "heritage"]:
		_head_start(id, lvl(id))
	compute_stats()


func weapon(slot: int) -> Dictionary:
	return weapons[equipped[slot]] if equipped[slot] >= 0 else {}


## Two weapons at once.
func dual(slot: int) -> bool:
	return slot == 0 and offhand >= 0


## The weapon of the other hand.
func off(slot: int) -> Dictionary:
	return weapons[offhand] if dual(slot) else {}


## What the masteries and talents of a slot are filed under.
func kind(slot: int) -> String:
	return Talents.PAIR if dual(slot) else weapon(slot).get("type", "epee")


## Sums soul upgrades, relics and the weapon in hand into one table of bonuses.
func compute_stats(slot := 0) -> void:
	var s := Stats.table()
	s.merge({crit = 5.0, critd = 60.0, regen = 0.3, dash = 2.0}, true)
	for id in relics:
		if Relics.LIST.has(id):
			for key in Relics.LIST[id].stats:
				s[key] += Relics.LIST[id].stats[key] * relics[id]
	Perks.add_to(s, perks)
	for id in soul_levels:
		for key in Relics.SOULS[id].get("stats", {}):
			s[key] += Relics.SOULS[id].stats[key] * soul_levels[id]
	for id in blessings:
		s[id] += blessings[id]
	for m in Relics.MILESTONES:
		if best_wave >= m[0]:
			for key in m[2]:
				s[key] += m[2][key]
	s.revive = maxf(s.revive - revived, 0.0)
	for key in Perks.PER_LEVEL:
		s[key] += Perks.PER_LEVEL[key] * (level - 1)
	var w := weapon(slot)
	var second := off(slot)
	var k := kind(slot)
	flags = {}
	if talents.has(k):
		Talents.add_to(s, k, talents[k])
		flags = Talents.flags(k, talents[k])
	for i in 2:
		var held := w if i == 0 else second
		if held.is_empty():
			continue
		var part := 1.0 if i == 0 else Weapons.PAIR_AFFIX
		for a in held.affixes:
			s[a.id] += part * (a.val if a.id != "flat" else Weapons.flat_value(held, a.val) / Stats.flat_scale(wave))
		if held.power != "":
			s[held.power] += part * Weapons.power_level(held)
	if not w.is_empty():
		if Weapons.TYPES[w.type].get("guard", false): # short range means standing in the crowd
			s.leech += Weapons.GUARD_LEECH
	_overflow(s, 0 if w.is_empty() else Weapons.TYPES[w.type].element)
	# Flat damage adds to the weapon, percentages multiply the sum: each makes the other worth more.
	if flags.has("montagne"):
		s.dmg += maxf(s.life, 0.0) * 0.5
	s.base = 0.0 if w.is_empty() else Weapons.base_damage(w)
	s.fixed = 0.0 if w.is_empty() else s.flat * Stats.flat_scale(wave) * Weapons.flat_share(w.type)
	# Souls multiply everything found during the run instead of just adding to it.
	s.dmg_mult = (1.0 + s.dmg / 100.0) * (1.0 + 0.12 * lvl("force"))
	var light := 1.0 if second.is_empty() else Weapons.PAIR_BLOW
	s.blow = (s.base + s.fixed) * s.dmg_mult * light
	s.blows = [s.blow, s.blow]
	if not second.is_empty():
		s.blows[1] = (Weapons.base_damage(second) + s.flat * Stats.flat_scale(wave) * Weapons.flat_share(second.type)) * s.dmg_mult * light
	s.max_hp = 100.0 * maxf(1.0 + s.life / 100.0, 0.25) * (1.0 + 0.12 * lvl("coeur"))
	s.area_mult = 1.0 + s.area / 100.0
	s.reach_mult = 1.0 + s.reach / 100.0
	s.special_mult = 1.0 + s.special / 100.0
	s.speed_mult = 1.0 + s.speed / 100.0
	s.move_mult = 1.0 + minf(s.move, 90.0) / 100.0
	s.cdr_mult = 100.0 / (100.0 + s.cdr)
	s.taken_mult = 100.0 / (100.0 + s.armor)
	if not w.is_empty() and Weapons.TYPES[w.type].get("guard", false):
		s.taken_mult *= Weapons.GUARD if second.is_empty() else Weapons.PAIR_GUARD
	stats = s


## Nothing is lost past 100 %: chances of extra blows turn into supercritical hits, and elements a
## weapon already carries make that element stronger.
static func _overflow(s: Dictionary, element: int) -> void:
	if element & Weapons.FIRE:
		s.burn += 100.0
	if element & Weapons.COLD:
		s.frost += 100.0
	s.burnp += maxf(s.burn - 100.0, 0.0)
	s.burn = minf(s.burn, 100.0)
	s.vsfrost += maxf(s.frost - 100.0, 0.0) * 0.5
	s.frost = minf(s.frost, 100.0)
	for key in ["crit", "echo", "shock", "boom"]:
		s.overcrit += maxf(s[key] - 100.0, 0.0)
		s[key] = minf(s[key], 100.0)
	s.critd += maxf(s.overcrit - 100.0, 0.0)
	s.overcrit = minf(s.overcrit, 100.0)
	s.exec = minf(s.exec, 50.0)


# --- Saving --------------------------------------------------------------------

func save_game() -> void:
	if not persist:
		return
	var data := {
		version = 4, souls = souls, soul_levels = soul_levels, prestiges = prestiges, best_wave = best_wave,
		total_kills = total_kills, victories = victories, kills_by_class = Array(kills_by_class),
		wave = wave, gold = gold, weapons = weapons, equipped = equipped, offhand = offhand, relics = relics, offers = offers,
		rerolls = rerolls, run_seed = run_seed, run_kills = run_kills, settings = settings,
		level = level, xp = xp, perks = perks, pending = pending, mastery = mastery, talents = talents, swapped = swapped,
		blessings = blessings, boons = boons, boon_waves = boon_waves, revived = revived, perk_rerolls = perk_rerolls,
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
	for key in ["souls", "prestiges", "best_wave", "total_kills", "victories", "wave", "gold", "rerolls", "run_seed", "run_kills", "level", "pending", "boon_waves", "revived", "perk_rerolls"]:
		set(key, int(data.get(key, get(key))))
	wave = clampi(wave, 1, Waves.LAST + 1)
	soul_levels = _known(data.get("soul_levels", {}), Relics.SOULS)
	if data.has("version") and int(data.version) < 3 and soul_levels.has("destin"):
		# The Œil du destin grows more slowly now: its souls are given back to be spent anew.
		for l in int(soul_levels.destin):
			souls += Relics.soul_cost("destin", l)
		soul_levels.erase("destin")
	blessings = _known(data.get("blessings", {}), Relics.BLESSINGS)
	boons = data.get("boons", []).filter(func(id): return Relics.BLESSINGS.has(id))
	relics = data.get("relics", {})
	xp = float(data.get("xp", 0.0))
	var version := int(data.get("version", 1))
	perks = {}
	var had := _known(data.get("perks", {}), Perks.LIST)
	for id in had: # before version 4, perks had no quality
		perks[id] = had[id].map(func(n): return int(n)) if had[id] is Array else [int(had[id]), 0, 0, 0, 0]
	mastery = _known(data.get("mastery", {}), Talents.TREES)
	swapped = _known(data.get("swapped", {}), Talents.TREES)
	talents = {}
	if version >= 4: # the trees were redrawn: older points are all free to spend again
		for type in _known(data.get("talents", {}), Talents.TREES):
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
			if version < 4: # quality counts for less and the level for more
				w.roll = snappedf(w.roll / (1.0 + 0.12 * w.q) * (1.0 + 0.04 * w.q), 0.01)
			list.append(w)
	if not list.is_empty():
		weapons = list
		var e: Array = data.get("equipped", [0, -1])
		equipped = [clampi(int(e[0]), 0, list.size() - 1), clampi(int(e[1]), -1, list.size() - 1)]
		offhand = clampi(int(data.get("offhand", -1)), -1, list.size() - 1)
		if offhand in equipped or not one_handed(offhand) or not one_handed(equipped[0]):
			offhand = -1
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
	if n >= 1e12:
		return ("%.1f B" % (n / 1e12)).replace(".", ",")
	if n >= 1e9:
		return ("%.1f Md" % (n / 1e9)).replace(".", ",")
	if n >= 1e6:
		return ("%.1f M" % (n / 1e6)).replace(".", ",")
	if n >= 1e4:
		return "%d k" % int(n / 1000)
	return num(n)
