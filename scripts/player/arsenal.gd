class_name Arsenal
extends Node3D
## Turns the equipped weapon, its affixes and the relics into attacks on the horde.

const MAX_SHOTS := 64
const HITSTOP := 2.0 / 60.0 # two frames
const FIRE := Weapons.FIRE
const COLD := Weapons.COLD
const STUN := Weapons.STUN
const SPARK := Weapons.SPARK

var horde: Horde
var fx: Fx
var arena: Arena
var player: Player

var cds := {} # technique -> seconds before it is ready again
var buffs := {} # short-lived states -> seconds left
var rage_left := 0.0
var sentence := 0.0 # seconds during which blows finish off enemies under 25 % of life
var casts: Casts
var _refunds := {} # technique -> [until, seconds given back per kill]
var _zones := [] # burning or freezing ground
var _tally := {} # kills counted by the talents that wait for a number of them
var _hand := 0 # with two weapons: the one that struck last
var _cd := 0.0
var _shots := {} # slot -> projectile
var _next_slot := 0
var _later := [] # [time left, callable]
var _time := 0.0
var _last_shock := 0.0
var _chain := 0
var _forks := 0.0 # share of the next jump of lightning
var _fork_at := Vector3.ZERO # where lightning last jumped to
var _fork_t := 0.0
var _share := 1.0 # what one hit of the last attack is worth, in whole blows
var _beam_t := 0.0 # the ray stays lit this long
var _booms := 0
var _sparks := 0
var _recent := PackedVector3Array()
var _timers := {winter = 0.0, orbit = 0.0, storm = 0.0, nova = 0.0, meteor = 0.0}
var _blades: Array[MeshInstance3D] = []
var _storm: Array[MeshInstance3D] = [] # the two axes of the "Ouragan"
var _swings := 0
var _impact := 0.0 # a blow is on its way: the first hit it lands freezes time for an instant
var _meshes := {}
var _shot_mat := ShaderMaterial.new()

var aiming := false # a technique is being placed on the ground
var aimed := 0 # which one
var _cancelled := false
var aim_pos := Vector3.ZERO


func _ready() -> void:
	casts = Casts.new(self)
	horde.shot_hit.connect(_on_shot_hit)
	horde.enemy_hit.connect(_on_enemy_hit)
	horde.enemy_killed.connect(_on_enemy_killed)
	_shot_mat.shader = preload("res://shaders/cel.gdshader")
	var k := MeshKit.new()
	k.glow = true
	k.plate(PackedVector2Array([Vector2(-0.12, -0.5), Vector2(0.12, -0.5), Vector2(0.1, 0.5), Vector2(0, 0.75), Vector2(-0.1, 0.5)]), 0.05, Palette.CYAN)
	k.box(Vector3(0, -0.52, 0), Vector3(0.45, 0.08, 0.1), Palette.BONE)
	var blade := k.commit()
	for i in 8:
		var n := MeshInstance3D.new()
		n.mesh = blade
		n.material_override = _shot_mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		_blades.append(n)
	for i in 2:
		var n := MeshInstance3D.new()
		n.mesh = _shot_mesh("axe")
		n.material_override = _shot_mat
		n.visible = false
		add_child(n)
		_storm.append(n)


func reset() -> void:
	for s in _shots.keys():
		_drop_shot(s)
	_later.clear()
	_recent.clear()
	cds = {}
	buffs = {}
	sentence = 0.0
	_refunds = {}
	_zones.clear()
	_tally = {}
	_chain = 0
	_beam_t = 0.0
	aiming = false


func damage() -> float:
	var rage: float = 1.0 + G.stats.rage / 100.0 if player.hp < G.stats.max_hp * 0.5 else 1.0
	return G.stats.blows[_hand] * rage * (1.0 + mood() / 100.0) * (1.4 if on("rage") else 1.0) * (1.35 if on("elan") else 1.0)


## The weapons in hand: one, or two that strike in turn.
func arm() -> Dictionary:
	return G.off(player.slot) if _hand == 1 and G.dual(player.slot) else player.weapon()


func tint() -> Color:
	return Weapons.QUALITIES[arm().q].color


func area() -> float:
	return G.stats.area_mult * (1.4 if on("garde") and G.flags.has("forteresse") else 1.0)


# --- States -----------------------------------------------------------------------

func buff(id: String, time: float) -> void:
	buffs[id] = maxf(buffs.get(id, 0.0), time)


func on(id: String) -> bool:
	return buffs.get(id, 0.0) > 0.0


## Share of the damage that goes through, for the techniques that protect.
func shelter() -> float:
	return (0.4 if on("garde") else 1.0) * (0.3 if on("pierre") else 1.0) * (0.5 if on("moulinet") else 1.0)


func haste() -> float:
	return (1.5 if on("rage") else 1.0) * (1.7 if on("rafale") else 1.0) * (1.5 if on("survolte") else 1.0)


## Kills made in the next moments give back part of the recharge of a technique.
func refund(id: String, per_kill: float, time := 0.9) -> void:
	if per_kill > 0.0:
		_refunds[id] = [_time + time, per_kill]


## True every `n` kills.
func _every(id: String, kills: int, n: int) -> int:
	_tally[id] = _tally.get(id, 0) + kills
	("integer_division")
	var times: int = _tally[id] / n
	_tally[id] %= n
	return times


func on_kills(n: int) -> void:
	for id in _refunds:
		if _time < _refunds[id][0] and cds.has(id):
			cds[id] = maxf(cds[id] - n * _refunds[id][1], 0.0)
	var f: Dictionary = G.flags
	if f.has("rage_longue") and on("rage"):
		var more := minf(n * 0.08, rage_left)
		rage_left -= more
		buffs.rage += more
	if f.has("skulls"):
		wisps(_every("skulls", n, 12))
	if f.has("moisson") and _every("moisson", n, 25) > 0:
		after(0.1, func():
			var r := 7.0 * area()
			horde.sphere(player.position + Vector3(0, 0.9, 0), r, power(2.0))
			slash_round(r, Palette.GOLD, 0)
			fx.ring(player.position, r, Palette.GOLD, Palette.GREEN, 0.4)
			player.hp = minf(player.hp + G.stats.max_hp * 0.03, G.stats.max_hp))
	if f.has("phenix") and _every("phenix", n, 40) > 0:
		after(0.1, func():
			var r := 9.0 * area()
			horde.sphere(player.position + Vector3(0, 0.9, 0), r, power(3.0, 2.0, FIRE))
			fx.ring(player.position, r, Fx.C_FIRE[0], Fx.C_FIRE[1])
			fx.embers(player.position, r)
			Sfx.play("fire", 0.7, 2.0))


## Dodges, charges and teleports.
func on_dash() -> void:
	var f: Dictionary = G.flags
	if f.has("elan"):
		buff("elan", 3.0)
	if f.has("pirouette"):
		for i in 10:
			shoot({kind = "arrow", dir = player.flat_forward().rotated(Vector3.UP, TAU * i / 10.0), speed = 50.0, radius = 0.35, limit = 1 + int(G.stats.pierce), hit = power(0.8), life = 0.5})
		Sfx.play("shoot", 1.2)
	if f.has("mines"):
		var at := player.position
		fx.halo(at + Vector3(0, 0.3, 0), 0.8, Palette.RED, 0.8, 0.8)
		after(0.8, func():
			var r := 4.2 * area()
			horde.sphere(at + Vector3(0, 0.6, 0), r, power(2.2, 2.0, FIRE))
			fx.blast(at, r * 0.8)
			fx.ring(at, r, Fx.C_FIRE[0], Fx.C_FIRE[1])
			Sfx.play("boom", 1.1, -2.0))


## Ground that strikes everything on it every so often. `chase`: it creeps towards the enemies.
func zone(p: Vector3, r: float, time: float, every: float, make: Callable, look: String, chase := false) -> void:
	if _zones.size() >= 14:
		_zones.pop_front()
	_zones.append({p = _on_ground(p), r = r, left = time, every = every, t = 0.0, hit = make, look = look, chase = chase, beat = 0})


func _step_zones(delta: float) -> void:
	for i in range(_zones.size() - 1, -1, -1):
		var z: Dictionary = _zones[i]
		z.left -= delta
		z.t -= delta
		if z.left <= 0.0:
			_zones.remove_at(i)
			continue
		if z.chase:
			var foe := nearest(z.p)
			if foe != Vector3.INF:
				z.p = _on_ground(z.p.move_toward(foe, 5.0 * delta))
		if z.look == "ice":
			z.gust = z.get("gust", 0.0) - delta
			if z.gust <= 0.0:
				z.gust = 0.07
				fx.snow(z.p, z.r)
		if z.t > 0.0:
			continue
		z.t += z.every
		z.beat += 1
		horde.sphere(z.p + Vector3(0, 0.7, 0), z.r, z.hit.call())
		if z.look == "fire":
			for k in 3:
				var q := scatter(z.p, z.r * 0.85)
				fx.blast(q + Vector3(0, 0.3, 0), z.r * randf_range(0.2, 0.34), Fx.C_FIRE[0], Fx.C_FIRE[1], 0.55, 0.35)
			fx.ring(z.p, z.r, Fx.C_FIRE[1], Fx.C_FIRE[1].darkened(0.3), 0.6)
			Sfx.play("fire", 0.8, -14.0, 0.2)
		else:
			fx.ring(z.p, z.r, Color.WHITE, Fx.C_COLD[1], 0.6)
			if z.beat % 3 == 0:
				Sfx.play("ice", 0.8, -10.0, 0.2)


## Closest enemy known around a point, or INF: the one nearest to the player, or one hit lately.
func nearest(from: Vector3) -> Vector3:
	var best := Vector3.INF
	if horde.near_dist < 45.0:
		best = _on_ground(player.position + horde.near_dir * horde.near_dist)
	for q in _recent.slice(-12):
		if best == Vector3.INF or from.distance_squared_to(q) < from.distance_squared_to(best):
			best = q
	return best


## Bonus of the moment, in percent: standing firm, running, being rich, having come far.
func mood() -> float:
	var s: Dictionary = G.stats
	var b := 0.0
	if s.rooted > 0 and player.still > 0.8:
		b += s.rooted
	if s.momentum > 0 and player.running():
		b += s.momentum
	if s.greed > 0:
		b += s.greed * (str(maxi(G.gold, 1)).length() - 1)
	return b + s.harvest * G.waves_done()


## Stats of one strike. Rolls the elemental affixes, whatever the blow already carries. `sure` adds to
## the critical chance: what goes past 100 % may count the critical hit twice. `share`: part of a whole
## blow this hit stands for, so that the elements of a stream are worth those of a heavy blow.
func hit(mult := 1.0, knock_mult := 1.0, element := -1, sure := 0.0, share := 1.0) -> Dictionary:
	var t: Dictionary = Weapons.TYPES[arm().type]
	var el: int = t.element if element < 0 else element
	if randf() < _odds(G.stats.burn, share):
		el |= FIRE
	if randf() < _odds(G.stats.frost, share):
		el |= COLD
	var crit: float = G.stats.crit / 100.0 + sure
	return {damage = damage() * mult, knock = t.knock * knock_mult * (1.0 + G.stats.knock / 100.0), element = el + clampf(((1.0 + G.stats.burnp / 100.0) / share - 1.0) / 100.0, 0.0, 0.99),
		crit = crit, overcrit = G.stats.overcrit / 100.0 + maxf(crit - 1.0, 0.0), critd = 1.0 + G.stats.critd / 100.0}


## Chance per hit when it takes several to make a blow.
static func _odds(percent: float, share: float) -> float:
	return percent / 100.0 if share == 1.0 else 1.0 - pow(1.0 - minf(percent / 100.0, 1.0), share)


## Damage of a technique, or of a power that works on its own.
func power(mult: float, knock_mult := 1.0, element := -1) -> Dictionary:
	return hit(mult * G.stats.special_mult, knock_mult, element)


func after(t: float, what: Callable) -> void:
	_later.append([t, what])


func aim_point(limit: float) -> Vector3:
	var p := player.eye()
	var d := player.forward()
	var step := 0.5
	for i in int(limit / step):
		p += d * step
		if arena.solid(p):
			break
	p.y = maxf(p.y, Arena.ground(p.x, p.z))
	return p


# --- Basic attacks ---------------------------------------------------------------

func attack() -> void:
	if _cd > 0.0:
		return
	var two := G.dual(player.slot)
	_hand = 1 - _hand if two else 0
	var t: Dictionary = Weapons.TYPES[arm().type]
	# Streams strike many times a second: past thirty, hits are merged.
	var ticks: int = t.get("ticks", 1)
	var rate: float = t.rate * ticks * G.stats.speed_mult * player.frenzy() * haste() * (Weapons.PAIR_RATE if two else 1.0)
	var merged := maxi(1, ceili(rate * 0.03)) if t.shape in ["spray", "beam"] else 1
	_share = float(merged) / ticks
	_cd = maxf(_cd, -0.02) + merged / rate
	_swings += 1
	# The blow lands when the blade crosses the view, not on the click.
	var wait: float = minf({arc = 0.12, slam = 0.2, line = 0.09, shot = 0.1 if t.has("blast") else 0.0}.get(t.shape, 0.0), _cd * 0.35)
	player.view.swing(clampf(_cd * (1.6 if two else 0.95), 0.12, 0.8 if t.shape == "shot" else 0.7), wait, false, _hand)
	var perfect: bool = G.flags.has("perfect") and _swings % 4 == 0
	after(wait, _strike.bind(t, perfect, _share, _swings, _hand))
	if t.shape == "beam":
		_beam_t = 1.0 / rate + 0.1
	if t.shape in ["arc", "slam", "line"]:
		Sfx.play("swing", {arc = 1.3 if t.rate > 1.5 else 0.9, slam = 0.7, line = 1.6}[t.shape])
	if randf() * 100.0 < G.stats.echo:
		after(wait + minf(0.12, _cd * 0.5), _strike.bind(t, perfect, _share, _swings, _hand))
	if two and _swings % 3 == 0 and G.flags.has("croix"): # the other weapon joins in
		player.view.swing(0.35, wait, false, 1 - _hand)
		after(wait + 0.02, func():
			_strike(Weapons.TYPES[G.weapon(player.slot).type if _hand == 1 else G.off(player.slot).type], perfect, 1.0, 1, 1 - _hand)
			_crescent(1.2))
	_talents(_swings, wait)


## Talents that add something of their own to one attack out of a few.
func _talents(n: int, wait: float) -> void:
	var f: Dictionary = G.flags
	if n % 3 == 0 and f.has("hachette"):
		after(wait, func(): shoot({kind = "hatchet", dir = player.forward(), speed = 34.0, radius = 0.6 * area(), limit = 3 + int(G.stats.pierce), hit = hit(0.9), life = 0.9}))
	if n % 4 == 0 and f.has("forge"):
		after(wait, func(): zone(player.position + player.flat_forward() * 2.5, 2.8 * area(), 3.0, 0.4, func(): return power(0.35, 0.1, FIRE), "fire"))
	if n % 8 == 0 and f.has("grele"):
		after(wait, func(): casts.rain(_target(), 4.5 * area(), 7, 0.7))
	if n % 6 == 0 and f.has("etoile"):
		after(wait, func(): meteor(_target(), 4.0 * area(), 2.2))
	if n % 5 == 0 and f.has("rail"):
		after(wait, func():
			var tip := aim_point(45.0)
			horde.line(player.eye(), tip, 0.6 * area(), hit(3.0, 2.0))
			fx.thrust(player.view.muzzle(player.cam), tip, Palette.STEEL.lightened(0.5), 0.3)
			player.jolt(4.0)
			Sfx.play("shoot", 0.5, 2.0))


func _crescent(mult: float) -> void:
	shoot({kind = "crescent", dir = player.forward(), speed = 30.0, radius = 1.7 * area(), hit = hit(mult), life = 0.75})
	Sfx.play("swing", 2.0, -2.0)


func _strike(t: Dictionary, perfect := false, share := 1.0, n := 1, hand := 0) -> void:
	var was := _hand
	_hand = hand
	_land(t, perfect, share, n)
	_hand = was


func _land(t: Dictionary, perfect: bool, share: float, n: int) -> void:
	var f: Dictionary = G.flags
	var big := area()
	var reach: float = t.reach * G.stats.reach_mult
	var eye := player.eye()
	var dir := player.forward()
	var color := tint()
	var third := n % 3 == 0
	var h := hit(share * (2.0 if perfect else 1.0), minf(share, 1.0), -1, 1.0 if perfect else 0.0, share)
	if perfect:
		color = Palette.GOLD
		if f.has("crescent"):
			_crescent(1.5)
	if t.shape in ["arc", "slam", "line"]:
		_impact = 0.12
	if third and f.has("sweep") and t.shape in ["arc", "line"]:
		var r: float = maxf(reach * 0.7, 5.0) * sqrt(big)
		horde.cone(eye - Vector3(0, 0.4, 0), dir, r, 180.0, h)
		slash_round(r, color, n)
		if t.shape == "line":
			return
	match t.shape:
		"arc":
			horde.cone(eye - Vector3(0, 0.4, 0), dir, reach * big, t.angle * minf(1.0 + (big - 1.0) * 0.3, 2.0), h)
			slash(t.angle, reach * big, color)
			if third and f.has("onde"):
				_shock(_on_ground(player.position + player.flat_forward() * 2.8), 3.6 * big, hit(0.8, 1.5, STUN))
		"slam":
			var flat := player.flat_forward()
			# More reach also widens the blow, or nearby enemies would be out of it.
			var wide: float = sqrt(G.stats.reach_mult) * (1.7 if third and f.has("onde") else 1.0)
			var p := _on_ground(player.position + flat * t.reach * sqrt(G.stats.reach_mult))
			if third and f.has("onde"):
				h.element += STUN
			_shock(p, t.radius * big * wide, h)
			player.jolt(5.0)
			if f.has("ecrase"):
				after(0.32, func(): _shock(p, t.radius * big * wide * 1.15, hit(0.6)))
			if f.has("fracture"):
				for i in 4:
					after(0.05 + i * 0.05, func(): _shock(_on_ground(p + flat * (2.5 + i * 2.6)), 2.2 * big, hit(0.8)))
		"line":
			var tip := eye + dir * reach * sqrt(big)
			horde.line(eye - Vector3(0, 0.3, 0), tip, t.radius * big, h)
			fx.thrust(eye + dir * 1.6 + player.cam.global_basis * Vector3(0.16, -0.2, 0), tip, color)
			if f.has("spectre"):
				after(0.09, func():
					var end := tip + dir * reach * 0.5 * sqrt(big)
					horde.line(tip, end, t.radius * big * 1.3, hit(0.6))
					fx.thrust(tip, end, Fx.C_SOUL[1], 0.25))
		"shot":
			# An arrow or a bolt stops in the first body it meets, unless a talent says otherwise.
			var count: int = t.get("shots", 1) + int(G.stats.shots) + (2 if on("rafale") else 0)
			var blast: float = t.get("blast", 2.4 if f.has("boltblast") and arm().type == "arbalete" else 0.0)
			var limit := 1 + int(G.stats.pierce)
			for i in count:
				var d := dir.rotated(Vector3.UP, (i - (count - 1) / 2.0) * (0.07 if count < 6 else 0.045))
				shoot({kind = "fire" if t.has("blast") else "arrow", dir = d, speed = t.speed * G.stats.reach_mult, radius = t.radius, limit = 60 if perfect and f.has("perce_parfait") else limit,
					blast = blast * big, hit = h if i == 0 else hit(2.0 if perfect else 1.0, 1.0, -1, 1.0 if perfect else 0.0), life = t.reach / t.speed, first = true})
			Sfx.play("fire" if t.has("blast") else "shoot", 1.0, -2.0)
		"spray":
			horde.cone(eye - Vector3(0, 0.3, 0), dir, reach * big, t.angle * minf(sqrt(big), 2.5), h)
			fx.frost(player.view.muzzle(player.cam), dir, reach * big)
			Sfx.play("ice", 1.0, 0.0, 0.08)
		"beam":
			horde.line(eye, _ray_end(), t.radius * big, h)
			if f.has("rayons"):
				for s in [-1.0, 1.0]:
					var end := eye + dir.rotated(Vector3.UP, 0.24 * s) * reach
					horde.line(eye, end, t.radius * big, hit(share * (1.2 if perfect else 0.6), minf(share, 1.0), -1, 1.0 if perfect else 0.0, share))
					fx.bolt(player.view.muzzle(player.cam), end, Fx.C_SPARK[1], 0.8)
			_forks += (2 + int(big) + int(G.stats.chain)) * share
			_chain = int(_forks)
			_forks -= _chain


func _shock(p: Vector3, r: float, h: Dictionary) -> void:
	horde.sphere(p + Vector3(0, 0.6, 0), r, h)
	fx.ring(p, r * 1.1)
	fx.dust(p, r)
	Sfx.play("slam", 1.3, 0.0, 0.05)


## Where the ray stops: at full reach, or against a wall.
func _ray_end() -> Vector3:
	var t: Dictionary = Weapons.TYPES.foudre
	return aim_point(t.reach * G.stats.reach_mult)


## The ray follows the aim every frame, between two hits as well.
func _shine(delta: float) -> void:
	_beam_t -= delta
	_fork_t -= delta
	var on: bool = _beam_t > 0.0 and player.alive and player.weapon().type == "foudre"
	var a := player.view.muzzle(player.cam)
	var b := _ray_end() if on else a
	var ahead := (a - player.eye()).dot(player.forward()) + 0.6
	if (b - player.eye()).dot(player.forward()) < ahead: # nose to a wall
		b = player.eye() + player.forward() * ahead
	fx.beam(on, a, b, sqrt(area()), delta)
	Sfx.hum(on)


static func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, Arena.ground(p.x, p.z), p.z)


func slash(angle: float, reach: float, color: Color) -> void:
	if not _meshes.has(angle):
		_meshes[angle] = Fx.arc_mesh(deg_to_rad(angle))
	var side := player.view.side
	var b := player.cam.global_basis * Basis(Vector3.BACK, player.view.tilt)
	if side < 0:
		b = b * Basis(Vector3.BACK, PI)
	fx.slash(Transform3D(b, player.eye() - Vector3(0, 0.45, 0)), _meshes[angle], reach, color)


## A blade that goes all the way round.
func slash_round(r: float, color: Color, turn: int) -> void:
	if not _meshes.has(170.0):
		_meshes[170.0] = Fx.arc_mesh(deg_to_rad(170.0))
	fx.slash(Transform3D(Basis(Vector3.UP, turn * 2.1), player.eye() - Vector3(0, 0.55, 0)), _meshes[170.0], r, color)


# --- Projectiles -------------------------------------------------------------------

func _shot_mesh(kind: String) -> Mesh:
	if not _meshes.has(kind):
		var k := MeshKit.new()
		match kind:
			"arrow":
				k.tube(Vector3(0, 0, 0.5), Vector3(0, 0, -0.4), 0.016, 0.016, Palette.BONE.darkened(0.1), 8)
				k.tube(Vector3(0, 0, -0.4), Vector3(0, 0, -0.62), 0.05, 0.0, Palette.STEEL.lightened(0.5), 8)
				for i in 3:
					k.box(Vector3(0, 0, 0.4), Vector3(0.12, 0.008, 0.18), Palette.RED if i == 0 else Palette.BONE, Basis(Vector3.BACK, PI * i / 3.0))
			"fire":
				k.glow = true
				k.ball(Vector3.ZERO, Vector3.ONE * 0.24, Palette.GOLD.lightened(0.4), 16, 10)
				for i in 5:
					var a := TAU * i / 5.0
					k.tube(Vector3(cos(a), sin(a), 0) * 0.14, Vector3(cos(a) * 0.1, sin(a) * 0.1, 0.75), 0.13, 0.0, Palette.GOLD.lerp(Palette.RED, 0.6), 9)
			"axe":
				k.tube(Vector3(0, -0.6, 0), Vector3(0, 0.6, 0), 0.045, 0.04, Palette.WOOD, 10)
				for s in [-1.0, 1.0]:
					k.metal = true
					k.plate(PackedVector2Array([Vector2(0.03 * s, 0.28), Vector2(0.4 * s, 0.16), Vector2(0.62 * s, -0.02), Vector2(0.72 * s, 0.4), Vector2(0.62 * s, 0.82), Vector2(0.4 * s, 0.64), Vector2(0.03 * s, 0.52)]), 0.09, Palette.STEEL.lightened(0.2), Transform3D.IDENTITY, Palette.STEEL.lightened(0.65), 0.08)
			"hatchet":
				k.tube(Vector3(0, -0.35, 0), Vector3(0, 0.35, 0), 0.03, 0.028, Palette.WOOD, 8)
				k.metal = true
				k.plate(PackedVector2Array([Vector2(0.02, 0.12), Vector2(0.24, 0.02), Vector2(0.32, 0.22), Vector2(0.24, 0.42), Vector2(0.02, 0.32)]), 0.05, Palette.STEEL.lightened(0.25), Transform3D.IDENTITY, Palette.STEEL.lightened(0.65), 0.05)
			"crescent":
				k.glow = true
				var pts := PackedVector2Array()
				for i in 13:
					var a := PI * i / 12.0
					pts.append(Vector2(cos(a), sin(a) * 0.62))
				for i in 13:
					var a := PI * (12 - i) / 12.0
					pts.append(Vector2(cos(a) * 0.93, sin(a) * 0.34 - 0.02))
				k.plate(pts, 0.05, Palette.BONE.lightened(0.4), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
			"drill":
				k.metal = true
				k.tube(Vector3(0, 0, 0.9), Vector3(0, 0, -0.2), 0.3, 0.42, Palette.STEEL, 14)
				k.tube(Vector3(0, 0, -0.2), Vector3(0, 0, -1.2), 0.5, 0.0, Palette.STEEL.lightened(0.3), 14)
				for i in 10:
					var a := i * 1.9
					var r := 0.5 * (1.0 - i / 10.5)
					k.tube(Vector3(cos(a) * r, sin(a) * r, -0.2 - i * 0.095), Vector3(cos(a) * (r + 0.18), sin(a) * (r + 0.18), -0.12 - i * 0.095), 0.08, 0.0, Palette.GOLD, 7)
			"orb":
				k.glow = true
				k.ball(Vector3.ZERO, Vector3.ONE * 0.42, Palette.GOLD.lightened(0.55), 18, 12)
				for i in 9:
					var o := Vector3(cos(i * 2.4) * 0.8, sin(i * 1.7), sin(i * 2.4)).normalized()
					k.tube(o * 0.36, o * 0.85, 0.07, 0.0, Palette.GOLD.lightened(0.3), 6)
			"bomb":
				k.tube(Vector3(0, 0, 0.6), Vector3(0, 0, -0.5), 0.04, 0.04, Palette.WOOD, 10)
				k.glow = true
				k.ball(Vector3(0, 0, -0.55), Vector3(0.17, 0.17, 0.25), Palette.RED.lightened(0.15), 14, 9)
		_meshes[kind] = k.commit()
	return _meshes[kind]


## kind, dir, speed, radius, hit, life; and as needed limit (enemies it may hit, 0 = no limit), blast, from, id.
func shoot(s: Dictionary) -> void:
	var tries := 0
	while _shots.has(_next_slot) and tries < MAX_SHOTS:
		_next_slot = (_next_slot + 1) % MAX_SHOTS
		tries += 1
	if tries >= MAX_SHOTS:
		return
	var slot := _next_slot
	_next_slot = (_next_slot + 1) % MAX_SHOTS
	s.merge({limit = 0, blast = 0.0, id = horde.new_id(), first = false})
	s.pos = s.get("from", player.eye())
	s.vel = s.dir * s.speed
	s.age = 0.0
	s.beat = 0.0
	s.left = s.limit
	var n := MeshInstance3D.new()
	n.mesh = _shot_mesh(s.kind)
	n.material_override = _shot_mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	s.node = n
	horde.reset_slot(slot)
	if s.kind in ["fire", "bomb", "orb"]:
		n.add_child(fx.lantern(Fx.C_SPARK[1] if s.kind == "orb" else Fx.C_FIRE[2], {fire = 1.5, bomb = 0.9, orb = 2.6}[s.kind]))
	if s.kind in ["arrow", "fire", "bomb"]:
		s.trail = fx.trail(Palette.GOLD.lerp(Palette.RED, 0.3) if s.kind in ["fire", "bomb"] else Palette.BONE, 0.035 if s.kind == "arrow" else 0.16)
		n.add_child(s.trail)
	s.offset = Vector3.ZERO if s.has("from") or s.kind in ["drill", "orb", "crescent"] else player.view.muzzle(player.cam) - s.pos
	_shots[slot] = s


func _drop_shot(slot: int) -> void:
	if _shots.has(slot):
		_shots[slot].node.queue_free()
		_shots.erase(slot)


## `more`: the shot goes on afterwards, and its next explosions are a little weaker.
func _explode(slot: int, p: Vector3, more := false) -> void:
	var s: Dictionary = _shots[slot]
	horde.sphere(p, s.blast, s.hit)
	fx.blast(p, s.blast)
	fx.ring(p, s.blast, Fx.C_FIRE[0], Fx.C_FIRE[1])
	Sfx.play("boom", 1.3 if s.blast < 5.0 else 0.9, -3.0, 0.06)
	if s.kind == "fire" and G.flags.has("fragments"):
		_scatter_blasts(p, 3, s.blast * 0.95, s.blast * 0.62, s.hit, 0.4)
	if s.get("grappe", false):
		_scatter_blasts(p, 5, s.blast * 0.95, s.blast * 0.5, s.hit, 0.45)
	if more:
		s.hit = s.hit.duplicate()
		s.hit.damage *= 0.7
	else:
		_drop_shot(slot)


func _scatter_blasts(p: Vector3, n: int, far: float, r: float, h: Dictionary, mult: float) -> void:
	var small := h.duplicate()
	small.damage *= mult
	var turn := randf() * TAU
	for i in n:
		after(0.12 + i * 0.05, func():
			var q := _on_ground(p + Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * i / n) * far) + Vector3(0, 0.5, 0)
			horde.sphere(q, r, small)
			fx.blast(q, r * 0.9, Fx.C_FIRE[0], Fx.C_FIRE[1], 0.35, 0.5)
			Sfx.play("boom", 1.7, -9.0, 0.06))


func _fly(delta: float) -> void:
	for slot in _shots.keys():
		var s: Dictionary = _shots[slot]
		s.age += delta
		if s.get("back", false): # boomerang on its way home
			var home := player.eye() - Vector3(0, 0.3, 0)
			s.vel = (home - s.pos).normalized() * s.speed
			if s.pos.distance_to(home) < 1.5:
				_drop_shot(slot)
				if G.flags.has("orbite"):
					buff("orbite", 5.0)
				continue
		elif s.kind in ["arrow", "bomb", "hatchet"]:
			s.vel.y -= 5.0 * delta
		var from: Vector3 = s.pos
		s.pos += s.vel * delta
		if s.kind != "axe" and arena.solid(s.pos):
			if s.blast > 0.0:
				_explode(slot, from)
			else:
				_drop_shot(slot)
			continue
		if s.age > s.life:
			if s.kind == "axe" and not s.get("back", false):
				s.back = true
				s.id = horde.new_id()
			elif s.kind != "axe" or s.age > s.life * 6.0:
				_drop_shot(slot)
				continue
		s.beat += delta
		if s.kind == "drill" and s.beat > 0.14: # bites again and again
			s.beat = 0.0
			s.id = horde.new_id()
			fx.sparks(s.pos, -s.dir, 5, Palette.GOLD)
			Sfx.play("swing", 0.5, -9.0, 0.1)
		if s.kind == "orb" and s.beat > 0.2:
			s.beat = 0.0
			s.id = horde.new_id()
			var r := 4.4 * area()
			horde.sphere(s.pos, r, power(0.65, 0.2, SPARK))
			for i in 3:
				fx.bolt(s.pos, _on_ground(s.pos + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * r) + Vector3(0, 0.6, 0), Fx.C_SPARK[1], 0.6)
			Sfx.play("zap", 1.3, -9.0, 0.1)
		horde.line(from, s.pos, s.radius, s.hit if s.blast <= 0.0 else {damage = s.hit.damage * 0.25, element = s.hit.element}, s.id, slot, s.limit)
		var n: MeshInstance3D = s.node
		n.position = s.pos + s.offset * exp(-s.age * 9.0)
		n.visible = s.kind in ["axe", "crescent", "orb"] or s.pos.distance_squared_to(player.position) > 6.0 # never in your face
		if s.kind == "axe":
			n.scale = Vector3.ONE * s.radius
			n.rotation = Vector3(PI / 2.0, s.age * 22.0, 0)
		elif s.kind == "orb":
			n.rotation = Vector3(s.age * 5.0, s.age * 7.0, 0)
		elif s.vel.length() > 0.1:
			n.basis = Basis.looking_at(s.vel, Vector3.UP if absf(s.vel.normalized().y) < 0.98 else Vector3.RIGHT)
			if s.has("trail"):
				s.trail.scale.z = s.speed * minf(s.age, 0.15) # fades out over 0.15 s
			if s.kind in ["crescent", "drill"]:
				n.scale = Vector3.ONE * s.radius * (1.0 if s.kind == "crescent" else 0.8)
			if s.kind == "drill":
				n.rotate_object_local(Vector3.BACK, s.age * 14.0)
			elif s.kind == "hatchet":
				n.rotate_object_local(Vector3.RIGHT, -s.age * 24.0)


func _on_shot_hit(slot: int, count: int) -> void:
	if not _shots.has(slot):
		return
	var s: Dictionary = _shots[slot]
	if s.blast > 0.0:
		# The GPU reports the contact two frames late: explode where it happened.
		s.left -= count
		_explode(slot, s.pos - s.vel * minf(s.age, 0.03), s.left > 0)
	elif s.kind in ["arrow", "hatchet"]:
		s.left -= count
		if s.first and s.kind == "arrow":
			s.first = false
			_split(s)
		if s.left <= 0:
			_drop_shot(slot)


## Arrows that go on living after their first victim. They keep its id: it cannot be hit twice.
func _split(s: Dictionary) -> void:
	var at: Vector3 = s.pos - s.vel * minf(s.age, 0.02)
	at.y = maxf(at.y, Arena.ground(at.x, at.z) + 0.8)
	if G.flags.has("ricochet"):
		var to := Vector3.INF
		for q in _recent:
			var d := at.distance_to(q)
			if d > 1.5 and d < 14.0 and (to == Vector3.INF or d < at.distance_to(to)):
				to = q
		var dir: Vector3 = (to + Vector3(0, 0.2, 0) - at).normalized() if to != Vector3.INF else s.dir.rotated(Vector3.UP, randf_range(-1.2, 1.2))
		var less: Dictionary = s.hit.duplicate()
		less.damage *= 0.7
		shoot({kind = "arrow", from = at, dir = dir, speed = s.speed, radius = 0.5, limit = 1, hit = less, life = 0.4, id = s.id})
	if G.flags.has("eclats"):
		var h: Dictionary = s.hit.duplicate()
		h.damage *= 0.5
		for side in [-0.45, 0.45]:
			shoot({kind = "arrow", from = at, dir = s.dir.rotated(Vector3.UP, side), speed = s.speed * 0.8, radius = 0.4, limit = 1, hit = h, life = 0.4, id = s.id})


# --- Techniques ----------------------------------------------------------------------

## Techniques learned for the weapons in hand: the first on the right click, the second on E.
func techs() -> Array:
	return G.techs(player.slot)


func recharge(id: String) -> float:
	return Techniques.LIST[id].cd * G.stats.cdr_mult


## Uses that can be kept in store.
func _store(id: String) -> int:
	return 2 if id == "charge" and G.flags.has("cavalcade") else 1


## Seconds before a technique can be used.
func wait_for(i: int) -> float:
	var list := techs()
	if i >= list.size():
		return INF
	return maxf(cds.get(list[i], 0.0) - recharge(list[i]) * (_store(list[i]) - 1), 0.0)


## 0 when ready, 1 when just used.
func special_ratio(i := 0) -> float:
	var list := techs()
	return 0.0 if i >= list.size() else clampf(wait_for(i) / recharge(list[i]), 0.0, 1.0)


## Radius of the zone when the technique is aimed at the ground, 0 otherwise.
func place_radius(i := 0) -> float:
	var list := techs()
	var spot: Array = [] if i >= list.size() else Techniques.place(list[i])
	return 0.0 if spot.is_empty() else spot[1] * area()


## Techniques aimed at the ground show their zone while the button is held and strike when it is
## released (left click cancels); the others go off at once.
func hold_specials(held: Array, cancel: bool) -> void:
	if aiming:
		if aimed >= techs().size(): # another weapon was drawn
			aiming = false
		elif cancel:
			aiming = false
			_cancelled = true
			_cd = maxf(_cd, 0.25)
		elif not held[aimed]:
			aiming = false
			special(aimed)
	elif not _cancelled:
		for i in 2:
			if held[i] and i < techs().size():
				if place_radius(i) > 0.0:
					aiming = true
					aimed = i
				else:
					special(i)
				break
	if not held[0] and not held[1]:
		_cancelled = false


func special(i := 0) -> void:
	if i >= techs().size() or wait_for(i) > 0.0:
		return
	var id: String = techs()[i]
	var t: Dictionary = Techniques.LIST[id]
	cds[id] = cds.get(id, 0.0) + recharge(id)
	_hand = 0
	var gesture: Array = t.get("swing", [0.4, 0.12])
	for h in 2 if G.dual(player.slot) else 1:
		player.view.swing(gesture[0], gesture[1], true, h, t.get("anim", ""))
	var radius := place_radius(i)
	casts.cast(id, _on_ground(aim_point(t.place[0])) if radius > 0.0 else Vector3.ZERO, radius)


func scatter(centre: Vector3, r: float) -> Vector3:
	return _on_ground(centre + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * maxf(r, 0.5))


## The dash of the "Percée explosive" perk.
func dash_blast(mult: float) -> void:
	var p := player.position + Vector3(0, 0.8, 0)
	horde.sphere(p, 3.6 * area(), power(mult, 2.0))
	fx.blast(p, 2.6 * area())
	Sfx.play("boom", 1.4, -5.0)


## Explosions in the wake of the player: "Traînée de braise".
func ember_step(mult: float) -> void:
	for i in 5:
		after(0.03 + i * 0.045, func():
			var p := player.position + Vector3(0, 0.5, 0)
			horde.sphere(p, 2.4 * area(), power(mult, 0.6, FIRE))
			fx.blast(p, 1.5 * area()))


## Landing from a jump: "Chute du faucon".
func stomp(mult: float) -> void:
	var r: float = 4.2 * area()
	horde.sphere(player.position + Vector3(0, 0.5, 0), r, power(1.4 * mult, 2.0, STUN))
	fx.ring(player.position, r)
	fx.dust(player.position, r * 0.8)
	player.jolt(4.0)
	Sfx.play("slam", 1.2, -3.0, 0.1)


## Cold bursting out of the player.
func chill(r: float, mult: float) -> void:
	r *= area()
	horde.sphere(player.position + Vector3(0, 0.8, 0), r, power(mult, 0.4, COLD))
	fx.ring(player.position, r, Fx.C_COLD[0], Fx.C_COLD[1], 0.4)
	fx.halo(player.position + Vector3(0, 0.6, 0), r * 0.9, Fx.C_COLD[2], 0.3, 0.4)
	Sfx.play("ice", 0.9, -8.0, 0.1)


## Lightning on the nearest enemy: "Dynamo".
func discharge() -> void:
	if horde.near_dist > 40.0:
		return
	var p := _on_ground(player.position + horde.near_dir * horde.near_dist)
	horde.sphere(p + Vector3(0, 0.8, 0), 2.8 * area(), power(1.5, 0.5, SPARK))
	fx.strike(p, 2.8 * area())
	Sfx.play("zap", 1.1, -5.0, 0.08)


## Spirits of the dead striking the living: "Feux follets".
func wisps(n: int) -> void:
	for i in mini(n, 6):
		after(0.15 + i * 0.11, func():
			var p := _target()
			var r: float = 2.6 * area()
			horde.sphere(p + Vector3(0, 0.8, 0), r, power(1.2, 0.4))
			fx.bolt(player.position + Vector3(0, 2.6, 0), p + Vector3(0, 0.8, 0), Fx.C_SOUL[2], 0.5)
			fx.blast(p + Vector3(0, 0.8, 0), r * 0.7, Fx.C_SOUL[0], Fx.C_SOUL[1], 0.3, 0.6)
			Sfx.play("soul", 1.6, -14.0, 0.1))


func meteor(p: Vector3, r: float, mult: float) -> void:
	fx.comet(p + Vector3(14, 34, 6), p, 0.55, r * 0.28)
	fx.ring(p, r, Color("ff3a1a"), Color("ff8a2a"), 0.6)
	Sfx.play("fire", 0.5)
	after(0.55, func():
		horde.sphere(p + Vector3(0, 0.6, 0), r, power(mult, 3.0, FIRE))
		fx.blast(p, r * 0.9, Fx.C_FIRE[0], Fx.C_FIRE[1], 0.55, 1.4)
		fx.ring(p, r * 1.2, Fx.C_FIRE[0], Fx.C_FIRE[1])
		fx.embers(p, r)
		player.jolt(7.0)
		if G.flags.has("cratere"):
			zone(p, r * 0.75, 4.0, 0.4, func(): return power(0.65, 0.1, FIRE), "fire")
		Sfx.play("boom", 0.8, 2.0))


func nova(r: float, mult: float, element := -1) -> void:
	var p := player.position + Vector3(0, 0.8, 0)
	horde.sphere(p, r, power(mult * 0.45, 4.0, element))
	var ice := element == COLD
	fx.ring(p, r * 1.05, Color("ffffff"), Fx.C_COLD[1] if ice else Palette.BONE.darkened(0.1), 0.45)
	fx.ring(p, r * 0.7, Color("ffffff"), Color("4fb4ff") if ice else Palette.GOLD, 0.4)
	fx.halo(p, r * 0.8, Fx.C_COLD[2] if ice else Palette.GOLD, 0.45 if ice else 0.3, 0.5, 1.2)
	Sfx.play("ice" if ice else "slam", 0.5 if ice else 1.1, 4.0)


# --- Relics and procs ------------------------------------------------------------------

func _on_enemy_hit(pos: Vector3, _damage: float, crit: int, cls: int) -> void:
	_remember(pos)
	if _sparks < 6:
		_sparks += 1
		var away := (pos - player.position) * Vector3(1, 0, 1)
		fx.sparks(pos, away.normalized(), 6 + 6 * crit, [Palette.BONE, Palette.GOLD, Palette.RED][crit])
		fx.bleed(pos, away.normalized(), cls, 0.35 + 0.35 * crit)
	if _impact > 0.0:
		_impact = 0.0
		horde.frozen = HITSTOP
		player.freeze = HITSTOP
		player.jolt(4.0)
	if _chain > 0:
		_chain -= 1
		horde.sphere(pos, 2.6 * area(), hit(0.55, 0.3, SPARK))
		var body := pos - Vector3(0, 0.6, 0)
		var a := player.eye()
		if _fork_t <= 0.0 or _fork_at.distance_to(body) > 12.0 or _fork_at.distance_to(body) < 0.5: # leaves the ray beside its target
			_fork_at = Geometry3D.get_closest_point_to_segment(body, a, a + player.forward() * 40.0)
		fx.bolt(_fork_at, body, Fx.C_SPARK[1], 0.45)
		_fork_at = body
		_fork_t = 0.3
	if G.stats.shock > 0.0 and _time - _last_shock > 0.12 and randf() < _odds(G.stats.shock, _share):
		_last_shock = _time
		horde.sphere(pos, 3.2 * area(), power(0.7, 0.3, SPARK))
		fx.strike(pos, 3.2 * area())
		Sfx.play("zap", 1.3, -6.0, 0.08)


func _on_enemy_killed(pos: Vector3, cls: int) -> void:
	_remember(pos)
	fx.bleed(pos, Vector3.UP * 0.4, cls, 1.4)
	if _booms < 5 and G.flags.has("bris") and randf() < 0.17:
		_booms += 1
		var wide := 3.2 * area()
		horde.sphere(pos, wide, power(0.9, 0.8, COLD))
		fx.blast(pos, wide * 0.7, Fx.C_COLD[0], Fx.C_COLD[1], 0.4, 0.6)
		Sfx.play("ice", 1.6, -8.0, 0.08)
	if _booms < 5 and randf() * 100.0 < G.stats.boom:
		_booms += 1
		var r: float = 3.0 * area()
		horde.sphere(pos, r, power(0.8, 1.0, FIRE))
		fx.blast(pos, r * 0.8, Fx.C_FIRE[0], Fx.C_FIRE[1], 0.45, 0.7)
		Sfx.play("boom", 1.5, -8.0, 0.08)


func _remember(pos: Vector3) -> void:
	_recent.append(pos)
	if _recent.size() > 40:
		_recent.remove_at(0)


## Somewhere worth striking: a recently hit enemy, or towards the nearest one.
func _target() -> Vector3:
	var p := player.position + horde.near_dir * minf(horde.near_dist, 30.0)
	if not _recent.is_empty() and randf() < 0.6:
		p = _recent[randi() % _recent.size()]
	p += Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
	p.y = Arena.ground(p.x, p.z)
	return p


func _process(delta: float) -> void:
	_time += delta
	_cd -= delta
	_impact -= delta
	var st: Dictionary = G.stats
	sentence -= delta
	horde.exec = maxf(st.exec, 25.0 if sentence > 0.0 else 0.0) / 100.0
	var green: float = 1.0 + st.vgreen / 100.0
	var dead: float = 1.0 + st.vdead / 100.0
	horde.harm = {race = [green, green, 1.0 + st.vgiant / 100.0, dead, dead], frozen = 1.0 + st.vsfrost / 100.0, burning = 1.0 + st.vsburn / 100.0}
	_booms = 0
	_sparks = 0
	for id in cds:
		cds[id] = maxf(cds[id] - delta, 0.0)
	for id in buffs:
		buffs[id] -= delta
	if on("garde") and G.flags.has("forteresse"):
		player.hp = minf(player.hp + st.max_hp * 0.04 * delta, st.max_hp)
	# Callbacks may queue more callbacks, so work on a copy.
	var due := _later
	_later = []
	for e in due:
		e[0] -= delta
		if e[0] <= 0.0:
			if player.alive:
				e[1].call()
		else:
			_later.append(e)
	_fly(delta)
	_shine(delta)
	if player.alive:
		_step_zones(delta)
	if aiming and aimed < techs().size():
		aim_pos = _on_ground(aim_point(Techniques.place(techs()[aimed])[0]))
	fx.preview(aiming and player.alive, aim_pos, place_radius(aimed), special_ratio(aimed))
	if horde.total <= 0 or horde.finished() or not player.alive:
		for b in _blades + _storm:
			b.visible = false
		return
	var big := area()
	var s: Dictionary = G.stats

	var orbit: float = s.orbit + (3.0 if on("orbite") else 0.0)
	var n := mini(int(orbit) + 1, 8) if orbit > 0 else 0
	var bite := 0.45 * (orbit + 1.0) / maxf(n, 1.0) # what does not make one more blade makes them sharper
	var reach := 3.2 * big
	for i in _blades.size():
		_blades[i].visible = i < n
		if i < n:
			var a := _time * 3.4 + TAU * i / n
			_blades[i].position = player.position + Vector3(cos(a) * reach, 0.95, sin(a) * reach)
			_blades[i].rotation = Vector3(0, -a, 0)
			_blades[i].rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	for i in 2:
		var b := _storm[i]
		b.visible = on("ouragan")
		if b.visible:
			var a := _time * 9.0 + PI * i
			b.position = player.position + Vector3(cos(a), 0, sin(a)) * 4.0 * big + Vector3(0, 0.95, 0)
			b.basis = Basis(Vector3.UP, -a + _time * 5.0) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 2.1)
	if n > 0 and _tick("orbit", 0.4, delta):
		for i in n:
			horde.sphere(_blades[i].position, 1.5 * big, power(bite, 0.4))
	if horde.near_dist < 45.0:
		if s.storm > 0 and _tick("storm", s.cdr_mult / s.storm, delta):
			var p := _target()
			horde.sphere(p + Vector3(0, 0.8, 0), 3.4 * big, power(1.4, 0.5, SPARK))
			fx.strike(p, 3.4 * big)
			Sfx.play("zap", 0.9, -5.0, 0.1)
		if s.meteor > 0 and _tick("meteor", 6.0 * s.cdr_mult / s.meteor, delta):
			meteor(_target(), 5.5 * big, 3.2)
	if s.winter > 0 and horde.near_dist < 6.0 * big and _tick("winter", 2.0 * s.cdr_mult, delta):
		chill(4.0 + 0.8 * s.winter, 0.35 * s.winter)
	if s.nova > 0 and horde.near_dist < 9.0 * big and _tick("nova", 5.0 * s.cdr_mult / (0.5 + 0.5 * s.nova), delta):
		nova(6.5 * big, 3.5)


func _tick(id: String, every: float, delta: float) -> bool:
	_timers[id] += delta
	if _timers[id] < every:
		return false
	_timers[id] = 0.0
	return true
