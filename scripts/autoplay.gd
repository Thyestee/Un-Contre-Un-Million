class_name Autoplay
extends Node
## A simple bot used to test and balance the game: kites, attacks, shops, starts the next wave.

var main: Node
var _t := 0.0
var _strafe := 1.0
var _camp_t := 0.0
var _aim := 0.0


func _process(delta: float) -> void:
	_t += delta
	var p: Player = main.player
	var h: Horde = main.horde
	if main.state == main.State.CAMP:
		_camp_t += delta
		if _camp_t > 0.5:
			_camp_t = 0.0
			shop()
			main._start_wave()
		return
	if main.state != main.State.WAVE:
		return
	if G.args.has("trace") and fmod(_t, 4.0) < delta:
		print("[bot] pos %s, proche %.1f, vie %d, tués %d" % [p.position.round(), h.near_dist, p.hp, h.total_killed])
	if fmod(_t, 3.0) < delta:
		_strafe = -_strafe
	var seen := h.near_dist < 1e6
	var t: Dictionary = Weapons.TYPES[p.weapon().type]
	if seen:
		var d := h.near_dir
		var turn := wrapf(atan2(-d.x, -d.z) - p.yaw, -PI, PI)
		p.yaw = wrapf(p.yaw + clampf(turn, -9.0 * delta, 9.0 * delta), -PI, PI)
		p.pitch = clampf(-atan2(0.8, maxf(h.near_dist, 1.0)), -0.6, 0.0)
	var reach: float = {arc = 4.6, slam = 5.0, line = 7.5, spray = 7.0, bolt = 20.0, shot = 30.0}[t.shape] * G.stats.reach_mult
	var ranged: bool = t.shape in ["shot", "bolt"]
	p.in_attack = seen and h.near_dist < reach * 1.2
	p.in_special = seen and h.near_dist < 7.0
	if t.has("place"): # aim for a moment, strike on release
		p.in_special = false
		if seen and h.near_dist < 14.0 and main.arsenal.special_cd[p.slot] <= 0.0:
			_aim += delta
			p.in_special = _aim < 0.3
			p.in_attack = false
		else:
			_aim = 0.0
	p.in_move = Vector2(_strafe * 0.7, 1.0 if h.near_dist > (18.0 if ranged else reach * 0.8) else (-1.0 if ranged else 0.0))
	if h.near_dist < 2.5 and p.hp < G.stats.max_hp * 0.5 and randf() < 0.05:
		p.in_dash = true
	p.in_jump = randf() < 0.01


## Spends talent points one specialisation at a time.
static func learn() -> void:
	for type in Weapons.TYPES:
		var progress := G.talent_points(type) > 0
		while progress:
			progress = false
			for b in 3:
				for n in range(4, -1, -1):
					if not progress and G.learn(type, b, n):
						progress = true


static func shop() -> void:
	learn()
	for c in range(Weapons.CHESTS.size() - 1, -1, -1):
		var chest: Dictionary = Weapons.CHESTS[c]
		if G.wave >= chest.wave:
			var n := int(G.gold * 0.4 / G.chest_price(chest))
			if n > 0 or (G.wave < 6 and G.gold >= G.chest_price(chest)):
				G.gamble(c, clampi(n, 1, 20))
				break
	var best := 0
	for i in G.weapons.size():
		if Weapons.score(G.weapons[i]) > Weapons.score(G.weapons[best]):
			best = i
	if G.equipped[0] != best and not G.args.has("weapon"):
		G.equip(best, 0)
	for k in 25:
		for i in G.offers.size():
			G.buy_offer(i)
		if not G.reroll():
			break
