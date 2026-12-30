class_name Arsenal
extends Node3D
## Turns the equipped weapon, its affixes and the relics into attacks on the horde.

const MAX_SHOTS := 64
const HITSTOP := 2.0 / 60.0 # two frames

var horde: Horde
var fx: Fx
var arena: Arena
var player: Player

var special_cd := [0.0, 0.0]
var _cd := 0.0
var _shots := {} # slot -> projectile
var _next_slot := 0
var _later := [] # [time left, callable]
var _time := 0.0
var _last_shock := 0.0
var _chain := 0
var _chain_hit := {}
var _booms := 0
var _sparks := 0
var _recent := PackedVector3Array()
var _timers := {winter = 0.0, orbit = 0.0, storm = 0.0, nova = 0.0, meteor = 0.0}
var _blades: Array[MeshInstance3D] = []
var _swings := 0
var _impact := 0.0 # a blow is on its way: the first hit it lands freezes time for an instant
var _meshes := {}
var _shot_mat := ShaderMaterial.new()

var aiming := false # a technique is being placed on the ground
var _cancelled := false
var aim_pos := Vector3.ZERO


func _ready() -> void:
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


func reset() -> void:
	for s in _shots.keys():
		_drop_shot(s)
	_later.clear()
	_recent.clear()
	special_cd = [0.0, 0.0]
	_chain = 0
	aiming = false


func damage() -> float:
	var rage: float = 1.0 + G.stats.rage / 100.0 if player.hp < G.stats.max_hp * 0.5 else 1.0
	return Weapons.base_damage(player.weapon()) * G.stats.dmg_mult * rage * (1.0 + mood() / 100.0)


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


## Stats of one strike. Rolls the elemental affixes.
func hit(mult := 1.0, knock_mult := 1.0, element := -1) -> Dictionary:
	var t: Dictionary = Weapons.TYPES[player.weapon().type]
	var el: int = t.element if element < 0 else element
	if el == 0:
		var burn: bool = randf() * 100.0 < G.stats.burn
		var frost: bool = randf() * 100.0 < G.stats.frost
		el = 4 if burn and frost else 1 if burn else 2 if frost else 0
	return {damage = damage() * mult, knock = t.knock * knock_mult * (1.0 + G.stats.knock / 100.0), element = el + clampf(G.stats.burnp / 1000.0, 0.0, 0.99),
		crit = G.stats.crit / 100.0, critd = 1.0 + G.stats.critd / 100.0}


## Damage of a technique.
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
	var t: Dictionary = Weapons.TYPES[player.weapon().type]
	_cd = 1.0 / (t.rate * G.stats.speed_mult * player.frenzy())
	_swings += 1
	# The blow lands when the blade crosses the view, not on the click.
	var wait: float = minf({arc = 0.12, slam = 0.2, line = 0.09, bolt = 0.07, shot = 0.1 if t.has("blast") else 0.0}.get(t.shape, 0.0), _cd * 0.35)
	player.view.swing(clampf(_cd * 0.95, 0.12, 0.8 if t.shape == "shot" else 0.7), wait)
	var perfect: bool = G.stats.perfect > 0 and _swings % 4 == 0
	after(wait, _strike.bind(t, perfect))
	if t.shape in ["arc", "slam", "line"]:
		Sfx.play("swing", {arc = 1.3 if t.rate > 1.5 else 0.9, slam = 0.7, line = 1.6}[t.shape])
	if randf() * 100.0 < G.stats.echo:
		after(wait + minf(0.12, _cd * 0.5), _strike.bind(t, perfect))


func _strike(t: Dictionary, perfect := false) -> void:
	var area: float = G.stats.area_mult
	var reach: float = t.reach * G.stats.reach_mult
	var eye := player.eye()
	var dir := player.forward()
	var color: Color = Weapons.QUALITIES[player.weapon().q].color
	var h := hit(2.0 if perfect else 1.0)
	if perfect:
		h.crit = 1.0
		color = Palette.GOLD
	if t.shape in ["arc", "slam", "line"]:
		_impact = 0.12
	match t.shape:
		"arc":
			horde.cone(eye - Vector3(0, 0.4, 0), dir, reach * area, t.angle * minf(1.0 + (area - 1.0) * 0.3, 2.0), h)
			_slash(t.angle, reach * area, color)
		"slam":
			var flat := player.flat_forward()
			var p := _on_ground(player.position + flat * reach)
			horde.sphere(p + Vector3(0, 0.6, 0), t.radius * area, h)
			fx.ring(p, t.radius * area * 1.1)
			fx.dust(p, t.radius * area)
			player.jolt(5.0)
			Sfx.play("slam", 1.3)
			if G.stats.fracture > 0:
				for i in 4:
					after(0.05 + i * 0.05, func():
						var q := _on_ground(p + flat * (2.5 + i * 2.6))
						horde.sphere(q + Vector3(0, 0.6, 0), 2.2 * area, hit(0.8))
						fx.ring(q, 2.2 * area)
						fx.dust(q, 1.6 * area))
		"line":
			if G.stats.sweep > 0 and _swings % 3 == 0:
				horde.cone(eye - Vector3(0, 0.4, 0), dir, reach * 0.7 * sqrt(area), 180.0, h)
				_slash(170.0, reach * 0.7 * sqrt(area), color)
				return
			var tip := eye + dir * reach * sqrt(area)
			horde.line(eye - Vector3(0, 0.3, 0), tip, t.radius * area, h)
			fx.thrust(eye + dir * 1.6 + player.cam.global_basis * Vector3(0.16, -0.2, 0), tip, color)
		"shot":
			# An arrow or a bolt stops in the first body it meets, unless a talent says otherwise.
			var n: int = t.get("shots", 1) + int(G.stats.shots)
			var blast: float = t.get("blast", 2.4 if G.stats.boltblast > 0 and player.weapon().type == "arbalete" else 0.0)
			for i in n:
				var d := dir.rotated(Vector3.UP, (i - (n - 1) / 2.0) * (0.07 if n < 6 else 0.045))
				_shoot({kind = "fire" if t.has("blast") else "arrow", dir = d, speed = t.speed, radius = t.radius, limit = 1 if blast > 0.0 else 1 + int(G.stats.pierce),
					blast = blast * area, hit = h if i == 0 else hit(2.0 if perfect else 1.0), life = reach / t.speed})
			Sfx.play("fire" if t.has("blast") else "shoot", 1.0, -2.0)
		"spray":
			horde.cone(eye - Vector3(0, 0.3, 0), dir, reach * area, t.angle * minf(sqrt(area), 2.5), h)
			fx.frost(player.view.muzzle(player.cam), dir, reach * area)
			Sfx.play("ice", 1.0, 0.0, 0.08)
		"bolt":
			var end := eye + dir * reach
			horde.line(eye, end, t.radius * area, h)
			fx.bolt(player.view.muzzle(player.cam), end, Palette.GOLD.lightened(0.5), 0.7)
			_chain = 2 + int(area) + int(G.stats.chain)
			Sfx.play("zap")


static func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, Arena.ground(p.x, p.z), p.z)


func _slash(angle: float, reach: float, color: Color) -> void:
	if not _meshes.has(angle):
		_meshes[angle] = Fx.arc_mesh(deg_to_rad(angle))
	var side := player.view.side
	var b := player.cam.global_basis * Basis(Vector3.BACK, 0.28 * side)
	if side < 0:
		b = b * Basis(Vector3.BACK, PI)
	fx.slash(Transform3D(b, player.eye() - Vector3(0, 0.45, 0)), _meshes[angle], reach, color)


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
			"bomb":
				k.tube(Vector3(0, 0, 0.6), Vector3(0, 0, -0.5), 0.04, 0.04, Palette.WOOD, 10)
				k.glow = true
				k.ball(Vector3(0, 0, -0.55), Vector3(0.17, 0.17, 0.25), Palette.RED.lightened(0.15), 14, 9)
		_meshes[kind] = k.commit()
	return _meshes[kind]


func _shoot(s: Dictionary) -> void:
	var tries := 0
	while _shots.has(_next_slot) and tries < MAX_SHOTS:
		_next_slot = (_next_slot + 1) % MAX_SHOTS
		tries += 1
	if tries >= MAX_SHOTS:
		return
	var slot := _next_slot
	_next_slot = (_next_slot + 1) % MAX_SHOTS
	s.pos = player.eye()
	s.vel = s.dir * s.speed
	s.id = horde.new_id()
	s.age = 0.0
	var n := MeshInstance3D.new()
	n.mesh = _shot_mesh(s.kind)
	n.material_override = _shot_mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	s.node = n
	horde.reset_slot(slot)
	if s.kind != "axe":
		s.trail = fx.trail(Palette.GOLD.lerp(Palette.RED, 0.3) if s.kind in ["fire", "bomb"] else Palette.BONE, 0.035 if s.kind == "arrow" else 0.16)
		n.add_child(s.trail)
	s.offset = player.view.muzzle(player.cam) - s.pos
	_shots[slot] = s


func _drop_shot(slot: int) -> void:
	if _shots.has(slot):
		_shots[slot].node.queue_free()
		_shots.erase(slot)


func _explode(slot: int, p: Vector3) -> void:
	var s: Dictionary = _shots[slot]
	horde.sphere(p, s.blast, s.hit)
	fx.blast(p, s.blast)
	fx.ring(p, s.blast, Color("ffe27a"), Color("ff7a2a"))
	Sfx.play("boom", 1.3 if s.blast < 5.0 else 0.9, -3.0, 0.06)
	_drop_shot(slot)


func _fly(delta: float) -> void:
	for slot in _shots.keys():
		var s: Dictionary = _shots[slot]
		s.age += delta
		if s.get("back", false): # boomerang on its way home
			var home := player.eye() - Vector3(0, 0.3, 0)
			s.vel = (home - s.pos).normalized() * s.speed
			if s.pos.distance_to(home) < 1.5:
				_drop_shot(slot)
				continue
		elif s.kind in ["arrow", "bomb"]:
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
		horde.line(from, s.pos, s.radius, s.hit if s.blast <= 0.0 else {damage = s.hit.damage * 0.25, element = s.hit.element}, s.id, slot, s.limit)
		var n: MeshInstance3D = s.node
		n.position = s.pos + s.offset * exp(-s.age * 9.0)
		n.visible = s.kind == "axe" or s.pos.distance_squared_to(player.position) > 6.0 # never in your face
		if s.kind == "axe":
			n.scale = Vector3.ONE * s.radius
			n.rotation = Vector3(PI / 2.0, s.age * 22.0, 0)
		elif s.vel.length() > 0.1:
			n.basis = Basis.looking_at(s.vel, Vector3.UP if absf(s.vel.normalized().y) < 0.98 else Vector3.RIGHT)
			s.trail.scale.z = s.speed * minf(s.age, 0.15) # fades out over 0.15 s


func _on_shot_hit(slot: int, count: int) -> void:
	if not _shots.has(slot):
		return
	var s: Dictionary = _shots[slot]
	if s.blast > 0.0:
		# The GPU reports the contact two frames late: explode where it happened.
		_explode(slot, s.pos - s.vel * minf(s.age, 0.03))
	elif s.kind == "arrow":
		s.limit -= count
		if s.limit <= 0:
			_drop_shot(slot)


# --- Techniques ----------------------------------------------------------------------

func special_ratio() -> float:
	var t: Dictionary = Weapons.TYPES[player.weapon().type]
	return clampf(special_cd[player.slot] / (t.cd * G.stats.cdr_mult), 0.0, 1.0)


## Radius of the zone when the technique is aimed at the ground, 0 otherwise.
func place_radius() -> float:
	var t: Dictionary = Weapons.TYPES[player.weapon().type]
	return t.place[1] * G.stats.area_mult if t.has("place") else 0.0


## Right button. Techniques aimed at the ground show their zone while it is held and strike when it
## is released (left click cancels); the others go off at once.
func hold_special(held: bool, cancel: bool) -> void:
	if place_radius() <= 0.0:
		aiming = false
		if held:
			special()
		return
	if aiming:
		if cancel:
			aiming = false
			_cancelled = true
			_cd = maxf(_cd, 0.25)
		elif not held:
			aiming = false
			special()
	elif held and not _cancelled:
		aiming = true
	if not held:
		_cancelled = false


func special() -> void:
	if special_cd[player.slot] > 0.0:
		return
	var type: String = player.weapon().type
	var t: Dictionary = Weapons.TYPES[type]
	var area: float = G.stats.area_mult
	var s: Dictionary = G.stats
	special_cd[player.slot] = t.cd * s.cdr_mult
	player.view.swing({marteau = 0.8, lance = 0.5, arbalete = 0.9, arc = 0.6, feu = 0.65, givre = 0.8, foudre = 0.8}.get(type, 0.4), {marteau = 0.5, lance = 0.08, arc = 0.0, arbalete = 0.0}.get(type, 0.12), true)
	var zone := place_radius()
	var spot := aim_point(t.place[0]) if zone > 0.0 else Vector3.ZERO
	match type:
		"epee":
			for i in 8 if s.whirl > 0 else 4:
				after(i * 0.16, func():
					var p := player.position + Vector3(0, 0.9, 0)
					horde.sphere(p, 5.6 * area, power(1.4))
					fx.ring(p, 5.6 * area, Palette.BONE, Weapons.QUALITIES[player.weapon().q].color, 0.25)
					player.view.swing(0.2, 0.08)
					Sfx.play("swing", 1.1 + i * 0.05))
		"hache":
			for i in 3 if s.axes > 0 else 1:
				var side: float = [0.0, -0.3, 0.3][i]
				_shoot({kind = "axe", dir = player.forward().rotated(Vector3.UP, side), speed = 27.0, radius = 1.4 * area, limit = 0, blast = 0.0, hit = power(2.2), life = 0.8})
			Sfx.play("swing", 0.6)
		"marteau":
			player.vel.y = 7.0
			for wave in 3 if s.aftershock > 0 else 1:
				after(0.5 + wave * 0.45, func():
					var p := player.position + Vector3(0, 0.5, 0)
					horde.sphere(p, 8.5 * area, power(3.0 if wave == 0 else 1.5, 2.0, 5))
					for i in 3:
						after(i * 0.08, fx.ring.bind(p, (4.0 + i * 2.3) * area))
					fx.dust(p, 7.0 * area)
					player.jolt(8.0)
					Sfx.play("slam", 0.7, 4.0))
		"lance":
			var d := player.flat_forward()
			player.dash(d, 0.42)
			var id := horde.new_id()
			var h := power(2.8, 2.0)
			for i in 9:
				after(i * 0.05, func(): horde.sphere(player.position + d * 1.5 + Vector3(0, 0.9, 0), 2.6 * area, h, id))
			if s.chargeblast > 0:
				after(0.46, func():
					var p := player.position + d * 2.0 + Vector3(0, 0.8, 0)
					horde.sphere(p, 5.5 * area, power(2.5, 3.0))
					fx.blast(p, 4.5 * area)
					fx.ring(p, 5.5 * area)
					Sfx.play("boom"))
			fx.thrust(player.eye() - Vector3(0, 0.5, 0), player.eye() + d * 12.0 - Vector3(0, 0.5, 0), Palette.GOLD)
		"arc":
			for i in 32 if s.deluge > 0 else 16:
				after(0.25 + i * 0.08, func():
					var q := _scatter(spot, zone - 1.5)
					horde.sphere(q + Vector3(0, 0.8, 0), 2.2 * area, power(0.8))
					fx.thrust(q + Vector3(1.5, 14, 1.0), q, Palette.BONE, 0.2)
					fx.ring(q, 1.6 * area, Palette.BONE, Palette.WOOD, 0.25)
					Sfx.play("shoot", 1.4, -8.0))
		"arbalete":
			_shoot({kind = "bomb", dir = player.forward(), speed = 42.0, radius = 0.5, limit = 1, blast = 6.0 * area, hit = power(2.4, 3.0, 1), life = 1.4})
			Sfx.play("shoot", 0.6)
		"feu":
			meteor(spot, zone, 5.0)
			if s.meteors > 0:
				for i in 2:
					after(0.35 * (i + 1), func(): meteor(_scatter(spot, zone * 0.7), zone * 0.8, 3.5))
		"givre":
			for i in 2 if s.novatwice > 0 else 1:
				after(i * 0.6, nova.bind(9.0 * area, 9.0, 2))
		"foudre":
			for i in 28 if s.tempest > 0 else 14:
				after(i * 0.09, func():
					var q := _scatter(spot, zone - 2.0)
					horde.sphere(q + Vector3(0, 0.8, 0), 3.0 * area, power(1.6))
					fx.strike(q, 3.0 * area)
					Sfx.play("zap", 0.8, 0.0, 0.06))


func _scatter(centre: Vector3, r: float) -> Vector3:
	return _on_ground(centre + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * maxf(r, 0.5))


## The dash of the "Percée explosive" perk.
func dash_blast(mult: float) -> void:
	var p := player.position + Vector3(0, 0.8, 0)
	horde.sphere(p, 3.6 * G.stats.area_mult, hit(mult, 2.0))
	fx.blast(p, 2.6 * G.stats.area_mult)
	Sfx.play("boom", 1.4, -5.0)


## Explosions in the wake of the player: "Traînée de braise".
func ember_step(mult: float) -> void:
	for i in 5:
		after(0.03 + i * 0.045, func():
			var p := player.position + Vector3(0, 0.5, 0)
			horde.sphere(p, 2.4 * G.stats.area_mult, hit(mult, 0.6, 1))
			fx.blast(p, 1.5 * G.stats.area_mult))


## Landing from a jump: "Chute du faucon".
func stomp(mult: float) -> void:
	var r: float = 4.2 * G.stats.area_mult
	horde.sphere(player.position + Vector3(0, 0.5, 0), r, hit(1.4 * mult, 2.0, 5))
	fx.ring(player.position, r)
	fx.dust(player.position, r * 0.8)
	player.jolt(4.0)
	Sfx.play("slam", 1.2, -3.0, 0.1)


## Cold bursting out of the player.
func chill(r: float, mult: float) -> void:
	r *= G.stats.area_mult
	horde.sphere(player.position + Vector3(0, 0.8, 0), r, hit(mult, 0.4, 2))
	fx.ring(player.position, r, Color("ffffff"), Color("7fd6ff"), 0.4)
	Sfx.play("ice", 0.9, -8.0, 0.1)


## Lightning on the nearest enemy: "Dynamo".
func discharge() -> void:
	if horde.near_dist > 40.0:
		return
	var p := _on_ground(player.position + horde.near_dir * horde.near_dist)
	horde.sphere(p + Vector3(0, 0.8, 0), 2.8 * G.stats.area_mult, hit(1.5, 0.5, 3))
	fx.strike(p, 2.8 * G.stats.area_mult)
	Sfx.play("zap", 1.1, -5.0, 0.08)


## Spirits of the dead striking the living: "Feux follets".
func wisps(n: int) -> void:
	for i in mini(n, 6):
		after(0.15 + i * 0.11, func():
			var p := _target()
			var r: float = 2.6 * G.stats.area_mult
			horde.sphere(p + Vector3(0, 0.8, 0), r, hit(1.2, 0.4))
			fx.bolt(player.position + Vector3(0, 2.6, 0), p + Vector3(0, 0.8, 0), Color("c9a4ff"), 0.5)
			fx.blast(p + Vector3(0, 0.8, 0), r * 0.7, Color("eadcff"), Color("8a5af0"), 0.3)
			Sfx.play("soul", 1.6, -14.0, 0.1))


func meteor(p: Vector3, r: float, mult: float) -> void:
	fx.bolt(p + Vector3(14, 34, 6), p, Color("ffb04a"), 1.6)
	fx.ring(p, r, Color("ff3a1a"), Color("ff8a2a"), 0.6)
	Sfx.play("fire", 0.5)
	after(0.55, func():
		horde.sphere(p + Vector3(0, 0.6, 0), r, power(mult, 3.0, 1))
		fx.blast(p, r * 0.9)
		fx.ring(p, r * 1.2, Color("ffe27a"), Color("ff5a1f"))
		player.jolt(7.0)
		Sfx.play("boom", 0.8, 2.0))


func nova(r: float, mult: float, element := -1) -> void:
	var p := player.position + Vector3(0, 0.8, 0)
	horde.sphere(p, r, power(mult * 0.45, 4.0, element))
	var ice := element == 2
	fx.ring(p, r * 1.05, Color("ffffff"), Color("7fd6ff") if ice else Color("ffd04a"), 0.45)
	fx.ring(p, r * 0.7, Color("ffffff"), Color("4fb4ff") if ice else Color("ff9a3a"), 0.4)
	Sfx.play("ice" if ice else "slam", 0.5 if ice else 1.1, 4.0)


# --- Relics and procs ------------------------------------------------------------------

func _on_enemy_hit(pos: Vector3, _damage: float, crit: bool) -> void:
	_remember(pos)
	if _sparks < 6:
		_sparks += 1
		var away := (pos - player.position) * Vector3(1, 0, 1)
		fx.sparks(pos, away.normalized(), 12 if crit else 6, Palette.GOLD if crit else Palette.BONE)
	if _impact > 0.0:
		_impact = 0.0
		horde.frozen = HITSTOP
		player.freeze = HITSTOP
		player.jolt(4.0)
	if _chain > 0:
		_chain -= 1
		horde.sphere(pos, 2.6 * G.stats.area_mult, hit(0.55, 0.3, 3))
		fx.bolt(player.eye() + player.forward() * 3.0 if _chain % 2 else pos + Vector3(0, 5, 0), pos, Color("fff3a0"), 0.6)
	elif G.stats.shock > 0.0 and _time - _last_shock > 0.12 and randf() * 100.0 < G.stats.shock:
		_last_shock = _time
		horde.sphere(pos, 3.2 * G.stats.area_mult, hit(0.7, 0.3, 3))
		fx.strike(pos, 3.2 * G.stats.area_mult)
		Sfx.play("zap", 1.3, -6.0, 0.08)


func _on_enemy_killed(pos: Vector3, _cls: int) -> void:
	_remember(pos)
	if _booms < 5 and randf() * 100.0 < G.stats.boom:
		_booms += 1
		var r: float = 3.0 * G.stats.area_mult
		horde.sphere(pos, r, hit(0.8, 1.0, 1))
		fx.blast(pos, r * 0.8)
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
	horde.exec = st.exec / 100.0
	var green: float = 1.0 + st.vgreen / 100.0
	var dead: float = 1.0 + st.vdead / 100.0
	horde.harm = {race = [green, green, 1.0 + st.vgiant / 100.0, dead, dead], frozen = 1.0 + st.vsfrost / 100.0, burning = 1.0 + st.vsburn / 100.0}
	_booms = 0
	_sparks = 0
	for i in 2:
		special_cd[i] = maxf(special_cd[i] - delta, 0.0)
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
	if aiming:
		aim_pos = _on_ground(aim_point(Weapons.TYPES[player.weapon().type].place[0]))
	fx.preview(aiming and player.alive, aim_pos, place_radius(), special_ratio())
	if horde.total <= 0 or horde.finished() or not player.alive:
		for b in _blades:
			b.visible = false
		return
	var area: float = G.stats.area_mult
	var s: Dictionary = G.stats

	var n := mini(int(s.orbit) + 1, 8) if s.orbit > 0 else 0
	var reach := 3.2 * area
	for i in _blades.size():
		_blades[i].visible = i < n
		if i < n:
			var a := _time * 3.4 + TAU * i / n
			_blades[i].position = player.position + Vector3(cos(a) * reach, 0.95, sin(a) * reach)
			_blades[i].rotation = Vector3(0, -a, 0)
			_blades[i].rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	if n > 0 and _tick("orbit", 0.4, delta):
		for i in n:
			horde.sphere(_blades[i].position, 1.5 * area, hit(0.45, 0.4))
	if horde.near_dist < 45.0:
		if s.storm > 0 and _tick("storm", 1.0 / s.storm, delta):
			var p := _target()
			horde.sphere(p + Vector3(0, 0.8, 0), 3.4 * area, hit(1.4, 0.5, 3))
			fx.strike(p, 3.4 * area)
			Sfx.play("zap", 0.9, -5.0, 0.1)
		if s.meteor > 0 and _tick("meteor", 6.0 / s.meteor, delta):
			meteor(_target(), 5.5 * area, 3.2)
	if s.winter > 0 and horde.near_dist < 6.0 * area and _tick("winter", 2.0, delta):
		chill(4.0 + 0.8 * s.winter, 0.35 * s.winter)
	if s.nova > 0 and horde.near_dist < 9.0 * area and _tick("nova", 5.0 / (0.5 + 0.5 * s.nova), delta):
		nova(6.5 * area, 3.5)


func _tick(id: String, every: float, delta: float) -> bool:
	_timers[id] += delta
	if _timers[id] < every:
		return false
	_timers[id] = 0.0
	return true
