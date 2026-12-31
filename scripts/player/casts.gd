class_name Casts
extends RefCounted
## What each technique does: one function per id of Techniques.LIST, called with the spot aimed at
## and the radius of its zone (0 for those that are not placed on the ground).

const COLD := Weapons.COLD
const FIRE := Weapons.FIRE
const STUN := Weapons.STUN
const SPARK := Weapons.SPARK
const ICE := [Color("ffffff"), Fx.C_COLD[1]]

var a: Arsenal
var p: Player
var _sinking: Mesh
var _ballista: Mesh
var _spikes: Mesh


func _init(arsenal: Arsenal) -> void:
	a = arsenal
	p = arsenal.player


func cast(id: String, spot: Vector3, zone: float) -> void:
	call(id, spot, zone)


func has(flag: String) -> bool:
	return G.flags.has(flag)


func _here(up := 0.9) -> Vector3:
	return p.position + Vector3(0, up, 0)


## A blow that cannot fail to be critical.
func _sure(h: Dictionary) -> Dictionary:
	h.overcrit = h.overcrit + h.crit
	h.crit = 1.0
	return h


# --- Sword -----------------------------------------------------------------------

func estoc(_spot: Vector3, _zone: float) -> void:
	var d := p.flat_forward()
	p.dash(d, 0.5)
	a.refund("estoc", 0.4 if has("estoc_kill") else 0.0)
	var id := a.horde.new_id()
	var h := _sure(a.power(3.5, 0.6))
	for i in 11:
		a.after(i * 0.05, func(): a.horde.sphere(_here() + d * 1.6, 2.4 * a.area(), h, id))
	a.fx.thrust(p.eye() - Vector3(0, 0.4, 0), p.eye() + d * 13.0 - Vector3(0, 0.4, 0), Palette.BONE, 0.3)
	Sfx.play("swing", 1.8)


func tourbillon(_spot: Vector3, _zone: float) -> void:
	var turns := 8 if has("whirl") else 4
	if has("whirl"):
		a.buff("vent", turns * 0.16)
	for i in turns:
		a.after(i * 0.16, func():
			var r := 5.6 * a.area()
			a.horde.sphere(_here(), r, a.power(1.4, -2.2 if has("vortex") else 1.0))
			a.fx.ring(_here(), r, Palette.BONE, a.tint(), 0.25)
			p.view.swing(0.2, 0.08)
			Sfx.play("swing", 1.1 + i * 0.05))


func garde(_spot: Vector3, _zone: float) -> void:
	a.buff("garde", 5.0)
	a.fx.halo(_here(), 2.6, Palette.STEEL.lightened(0.3), 0.6, 0.6)
	Sfx.play("horn", 1.5, -8.0)
	if has("garde_fin"):
		_wave(8.0, 2.0, STUN)


# --- Axe -------------------------------------------------------------------------

func guillotine(_spot: Vector3, _zone: float) -> void:
	var d := p.flat_forward()
	p.vel.y = 6.0
	a.refund("guillotine", 0.5 if has("guillotine_kill") else 0.0, 1.2)
	a.after(0.4, func():
		a.sentence = 0.15
		var from := _here(0.7)
		var tip := from + d * 9.0 * sqrt(a.area())
		a.horde.line(from, tip, 1.7 * a.area(), a.power(6.0, 1.5))
		for i in 4:
			var q := Arsenal._on_ground(from.lerp(tip, (i + 0.6) / 4.0))
			a.after(i * 0.03, func():
				a.fx.ring(q, 2.2 * a.area(), Palette.BONE, Palette.RED, 0.35)
				a.fx.dust(q, 1.6))
		p.jolt(8.0)
		Sfx.play("slam", 1.0, 3.0))


func rage(_spot: Vector3, _zone: float) -> void:
	a.buff("rage", 6.0)
	a.rage_left = 8.0 # how much longer kills may still make it last
	a.fx.halo(_here(), 2.4, Palette.RED, 0.8, 0.7)
	Sfx.play("horn", 0.7, -4.0)
	if has("cri"):
		_wave(9.0, 1.5, STUN)


func boomerang(_spot: Vector3, _zone: float) -> void:
	for i in 3 if has("axes") else 1:
		var side: float = [0.0, -0.3, 0.3][i]
		a.shoot({kind = "axe", dir = p.forward().rotated(Vector3.UP, side), speed = 27.0, radius = 1.4 * a.area(), hit = a.power(2.2), life = 0.8})
	Sfx.play("swing", 0.6)


# --- Hammer ----------------------------------------------------------------------

func seisme(_spot: Vector3, _zone: float) -> void:
	p.vel.y = 7.0
	for wave in 3 if has("aftershock") else 1:
		a.after(0.5 + wave * 0.45, func(): _quake(8.5, 3.0 if wave == 0 else 1.5))
	if has("volcan"):
		a.after(0.55, func(): a.zone(p.position, 5.5 * a.area(), 6.0, 0.4, func(): return a.power(0.5, 0.2, FIRE), "fire"))


func enclume(spot: Vector3, zone: float) -> void:
	var d := (spot - p.position) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.5 else p.flat_forward()
	for i in 3 if has("enclume_bond") else 1:
		a.after(i * 0.4, func():
			var q := Arsenal._on_ground(spot + d * i * zone * 1.1)
			_drop(_hammer(), q, zone * 0.3)
			a.after(0.32, func():
				a.horde.sphere(q + Vector3(0, 0.6, 0), zone, a.power(5.0 if i == 0 else 3.0, 2.0, STUN))
				a.fx.ring(q, zone * 1.1)
				a.fx.ring(q, zone * 0.7)
				a.fx.dust(q, zone)
				p.jolt(7.0)
				Sfx.play("slam", 0.6, 4.0)))


func pierre(_spot: Vector3, _zone: float) -> void:
	a.buff("pierre", 6.0)
	Sfx.play("slam", 0.5, -2.0)
	a.fx.dust(p.position, 3.0)
	for i in 7:
		a.after(0.4 + i * 0.8, func(): _quake(4.6, 1.2, 0.5))
	if has("pierre_fin"):
		a.after(6.0, func():
			_quake(9.0, 4.0)
			a.fx.blast(_here(), 5.0 * a.area(), Palette.BONE, Palette.STONE, 0.5, 0.5))


# --- Spear -----------------------------------------------------------------------

func harpon(_spot: Vector3, _zone: float) -> void:
	for i in 3 if has("harpon_trois") else 1:
		var d := p.forward().rotated(Vector3.UP, [0.0, 0.2, -0.2][i])
		var from := p.eye() - Vector3(0, 0.3, 0)
		var tip := from + d * 32.0
		a.horde.line(from, tip, 0.9 * a.area(), a.power(4.0, -3.4))
		a.fx.thrust(from + d * 1.5, tip, Palette.GOLD, 0.35)
	Sfx.play("swing", 1.5, 3.0)
	Sfx.play("dash", 1.4)


func charge(_spot: Vector3, _zone: float) -> void:
	var d := p.flat_forward()
	p.dash(d, 0.42)
	var id := a.horde.new_id()
	var h := a.power(2.8, 2.0)
	for i in 9:
		a.after(i * 0.05, func(): a.horde.sphere(_here() + d * 1.5, 2.6 * a.area(), h, id))
	if has("chargeblast"):
		a.after(0.46, func():
			var q := _here(0.8) + d * 2.0
			a.horde.sphere(q, 5.5 * a.area(), a.power(2.5, 3.0))
			a.fx.blast(q, 4.5 * a.area())
			a.fx.ring(q, 5.5 * a.area())
			Sfx.play("boom"))
	a.fx.thrust(p.eye() - Vector3(0, 0.5, 0), p.eye() + d * 12.0 - Vector3(0, 0.5, 0), Palette.GOLD)


func moulinet(_spot: Vector3, _zone: float) -> void:
	a.buff("moulinet", 2.4)
	for i in 15:
		a.after(i * 0.16, func():
			var r := 4.8 * a.area()
			a.horde.sphere(_here(), r, a.power(0.75, -1.2 if has("aspire") else 0.6))
			a.slash_round(r, Palette.BONE, i)
			if i % 2 == 0:
				p.view.swing(0.32, 0.12, false, 0, "slash")
			Sfx.play("swing", 1.2 + 0.02 * i, -4.0))


# --- Bow -------------------------------------------------------------------------

func perforant(_spot: Vector3, _zone: float) -> void:
	var from := p.eye()
	var tip := a.aim_point(60.0)
	a.horde.line(from, tip, 0.9 * a.area(), _sure(a.power(7.0, 2.0)))
	a.fx.thrust(p.view.muzzle(p.cam), tip, Palette.GOLD, 0.45)
	a.fx.halo(tip, 1.6, Palette.GOLD, 0.8, 0.3)
	p.jolt(5.0)
	Sfx.play("shoot", 0.6, 3.0)
	Sfx.play("zap", 1.6, -8.0)


func rafale(_spot: Vector3, _zone: float) -> void:
	a.buff("rafale", 5.0)
	a.fx.halo(_here(), 2.0, Palette.GREEN, 0.6, 0.6)
	Sfx.play("reveal", 1.4, -4.0)


func pluie(spot: Vector3, zone: float) -> void:
	rain(spot, zone, 32 if has("deluge") else 16, 0.8)
	if has("pluie_feu"):
		a.after(0.6, func(): a.zone(spot, zone * 0.8, 5.0 if has("deluge") else 3.5, 0.4, func(): return a.power(0.35, 0.1, FIRE), "fire"))


func rain(spot: Vector3, zone: float, n: int, mult: float) -> void:
	for i in n:
		a.after(0.25 + i * 0.08, func():
			var q := a.scatter(spot, zone - 1.5)
			a.horde.sphere(q + Vector3(0, 0.8, 0), 2.2 * a.area(), a.power(mult, 1.0, FIRE if has("pluie_feu") else -1))
			a.fx.thrust(q + Vector3(1.5, 14, 1.0), q, Fx.C_FIRE[1] if has("pluie_feu") else Palette.BONE, 0.2)
			a.fx.ring(q, 1.6 * a.area(), Palette.BONE, Palette.WOOD, 0.25)
			Sfx.play("shoot", 1.4, -8.0))


# --- Crossbow --------------------------------------------------------------------

func explosif(_spot: Vector3, _zone: float) -> void:
	a.shoot({kind = "bomb", dir = p.forward(), speed = 42.0, radius = 0.5, limit = 1, blast = 6.0 * a.area(), hit = a.power(2.4, 3.0, FIRE), life = 1.4, grappe = has("grappe")})
	Sfx.play("shoot", 0.6)


func tourelle(spot: Vector3, _zone: float) -> void:
	for i in 2 if has("tourelle_deux") else 1:
		var q := Arsenal._on_ground(spot + p.flat_forward().cross(Vector3.UP) * (i * 2.6))
		_drop(_ballista_mesh(), q, 1.0, 10.0, 0.25, func(n: Node3D):
			a.fx.dust(q, 1.4)
			_guard(n, 40))
	Sfx.play("click", 0.6, 3.0)


## The ballista shoots on its own until it falls apart (`n` may be gone by then: no type).
func _guard(n, left: int) -> void:
	if left <= 0 or not is_instance_valid(n):
		return
	var head: Vector3 = n.position + Vector3(0, 1.0, 0)
	var foe := a.nearest(head)
	if foe != Vector3.INF:
		var d: Vector3 = (foe + Vector3(0, 0.7, 0) - head).normalized()
		n.rotation.y = atan2(-d.x, -d.z)
		a.horde.line(head, head + d * 30.0, 0.35, a.power(0.9))
		a.fx.thrust(head + d * 0.8, head + d * 30.0, Palette.BONE, 0.14)
		Sfx.play("shoot", 1.3, -10.0, 0.08)
	a.after(0.25, _guard.bind(n, left - 1))


func foreuse(_spot: Vector3, _zone: float) -> void:
	var wide := 1.5 if has("foreuse_large") else 1.0
	a.shoot({kind = "drill", dir = p.forward(), speed = 15.0, radius = 1.5 * a.area() * wide, hit = a.power(0.8, -0.5 if wide > 1.0 else 0.3), life = 2.6})
	Sfx.play("shoot", 0.4, 2.0)


# --- Fire ------------------------------------------------------------------------

func brasier(spot: Vector3, zone: float) -> void:
	var side := p.flat_forward().cross(Vector3.UP)
	for i in 3 if has("brasier_large") else 1:
		var q := Arsenal._on_ground(spot + side * [0.0, -1.0, 1.0][i] * zone * 1.5)
		a.zone(q, zone, 7.0, 0.4, func(): return a.power(0.9, 0.1, FIRE), "fire")
		a.fx.blast(q, zone * 0.8)
	Sfx.play("fire", 0.6, 3.0)


func meteore(spot: Vector3, zone: float) -> void:
	a.meteor(spot, zone, 5.0)
	if has("meteors"):
		for i in 2:
			a.after(0.35 * (i + 1), func(): a.meteor(a.scatter(spot, zone * 0.7), zone * 0.8, 3.5))


func canonnade(_spot: Vector3, _zone: float) -> void:
	for i in 18 if has("canonnade_longue") else 10:
		a.after(0.1 + i * 0.09, func():
			var d := p.forward().rotated(Vector3.UP, sin(i * 1.9) * 0.28)
			a.shoot({kind = "fire", dir = d, speed = 34.0, radius = 0.4, limit = 1, blast = 3.0 * a.area(), hit = a.power(0.9), life = 1.5})
			Sfx.play("fire", 1.2, -4.0, 0.05))


# --- Frost -----------------------------------------------------------------------

func blizzard(spot: Vector3, zone: float) -> void:
	var long := has("blizzard_long")
	a.zone(spot, zone * (1.33 if long else 1.0), 14.0 if long else 7.0, 0.45, func(): return a.power(1.4, 0.1, COLD), "ice", has("blizzard_suit"))
	Sfx.play("ice", 0.5, 4.0)


func nova(_spot: Vector3, _zone: float) -> void:
	var zero := has("zero")
	for i in 2 if has("novatwice") else 1:
		a.after(i * 0.6, func(): a.nova(9.0 * a.area() * (1.6 if zero else 1.0), 18.0 if zero else 9.0, COLD))


func pics(_spot: Vector3, _zone: float) -> void:
	for line in 3 if has("pics_trois") else 1:
		var d := p.flat_forward().rotated(Vector3.UP, [0.0, 0.35, -0.35][line])
		for i in 8:
			var q := p.position + d * (2.0 + i * 2.2)
			a.after(0.06 + i * 0.045, func():
				var g := Arsenal._on_ground(q)
				a.horde.sphere(g + Vector3(0, 0.8, 0), 1.9 * a.area(), a.power(3.0, 0.6, COLD))
				_drop(_spike_mesh(), g, a.area() * (0.8 + 0.07 * i), 0.9, 0.0)
				a.fx.halo(g + Vector3(0, 0.6, 0), 1.6 * a.area(), Fx.C_COLD[2], 0.35, 0.3, 0.0)
				Sfx.play("ice", 1.2 + 0.05 * i, -6.0, 0.03))


# --- Lightning -------------------------------------------------------------------

func orbe(_spot: Vector3, _zone: float) -> void:
	for i in 2 if has("orbe_deux") else 1:
		var turn := 0.0 if not has("orbe_deux") else 0.22 - 0.44 * i
		a.shoot({kind = "orb", dir = p.flat_forward().rotated(Vector3.UP, turn), speed = 6.5, radius = 0.9, hit = a.power(0.4), life = 4.0})
	Sfx.play("zap", 0.5, 2.0)


func tempete(spot: Vector3, zone: float) -> void:
	for i in 28 if has("tempest") else 14:
		a.after(i * 0.09, func():
			var q := a.scatter(spot, zone - 2.0)
			a.horde.sphere(q + Vector3(0, 0.8, 0), 3.0 * a.area(), a.power(1.6))
			a.fx.strike(q, 3.0 * a.area())
			if has("tempete_aspire") and i % 3 == 0:
				a.horde.sphere(spot + Vector3(0, 0.8, 0), zone * 1.3, a.power(0.1, -5.0))
				a.fx.ring(spot, zone, Fx.C_SPARK[0], Fx.C_SPARK[1], 0.4)
			Sfx.play("zap", 0.8, 0.0, 0.06))


func eclair(_spot: Vector3, _zone: float) -> void:
	_thunder()
	var d := p.flat_forward()
	var from := _here(1.0)
	for i in 22: # up to the first wall
		p.position = a.arena.collide(p.position + d * 0.5, 0.4)
	p.position.y = maxf(p.position.y, Arena.ground(p.position.x, p.position.z))
	p.invincible = maxf(p.invincible, 0.5)
	a.on_dash()
	a.fx.bolt(from, _here(1.0), Fx.C_SPARK[1], 1.6)
	_thunder()
	if has("survolte"):
		a.buff("survolte", 4.0)


func _thunder() -> void:
	var r := 5.0 * a.area()
	a.horde.sphere(_here(), r, a.power(3.0, 1.5, SPARK))
	a.fx.strike(p.position, r)
	a.fx.ring(p.position, r, Fx.C_SPARK[0], Fx.C_SPARK[1], 0.35)
	Sfx.play("zap", 0.7, 3.0)


# --- A weapon in each hand ---------------------------------------------------------

func ouragan(_spot: Vector3, _zone: float) -> void:
	a.buff("ouragan", 4.0)
	for i in 27:
		a.after(i * 0.15, func():
			var turn := i * 1.05
			for s in 2:
				var o := Vector3(cos(turn + PI * s), 0, sin(turn + PI * s))
				a.horde.sphere(_here() + o * 4.0 * a.area(), 2.5 * a.area(), a.power(1.1))
			if i % 2 == 0:
				Sfx.play("swing", 0.7, -5.0))


func mille(_spot: Vector3, _zone: float) -> void:
	if has("mille_ombre"):
		p.invincible = maxf(p.invincible, 1.2)
	for i in 14:
		a.after(0.08 + i * 0.075, func():
			var r := 6.4 * a.area()
			a.horde.cone(p.eye() - Vector3(0, 0.4, 0), p.forward(), r, 55.0, a.power(0.9, 0.3))
			p.view.swing(0.16, 0.05, false, i % 2)
			a.slash(55.0, r, a.tint())
			Sfx.play("swing", 1.5 + 0.03 * i, -3.0))


func tonnerre(_spot: Vector3, _zone: float) -> void:
	var round_ := has("tonnerre_rond")
	a.after(0.3, func():
		_quake(4.0, 1.6)
		var d := p.flat_forward()
		var from := p.position
		for i in 10 if round_ else 5:
			var o := d.rotated(Vector3.UP, i * TAU / 10.0 if round_ else (i - 2) * 0.33)
			for k in 5:
				a.after(0.05 + k * 0.05, func():
					var q := Arsenal._on_ground(from + o * (3.0 + k * 2.4))
					a.horde.sphere(q + Vector3(0, 0.6, 0), 1.9 * a.area(), a.power(1.6, 1.2, STUN))
					a.fx.ring(q, 1.9 * a.area(), Palette.BONE, Palette.WOOD, 0.35)
					if k % 2 == 0:
						a.fx.dust(q, 1.2)))


# --- Shared ------------------------------------------------------------------------

func _quake(r: float, mult: float, jolt := 1.0) -> void:
	r *= a.area()
	var q := _here(0.5)
	a.horde.sphere(q, r, a.power(mult, 2.0, STUN))
	for i in 3 if jolt >= 1.0 else 1:
		a.after(i * 0.08, a.fx.ring.bind(q, r * (0.5 + 0.27 * i) if jolt >= 1.0 else r))
	a.fx.dust(q, r * 0.8)
	p.jolt(8.0 * jolt)
	Sfx.play("slam", 0.7 if jolt >= 1.0 else 1.1, 4.0 if jolt >= 1.0 else -5.0)


func _wave(r: float, mult: float, element: int) -> void:
	r *= a.area()
	a.horde.sphere(_here(), r, a.power(mult, 2.5, element))
	a.fx.ring(p.position, r, Color.WHITE, a.tint(), 0.45)
	a.fx.ring(p.position, r * 0.7, Color.WHITE, Palette.GOLD, 0.35)
	Sfx.play("slam", 1.2)


## Lets something fall from the sky (or rise from the ground when `fall` is 0) and stay a while.
func _drop(mesh: Mesh, at: Vector3, size: float, stay := 0.45, fall := 0.32, landed := Callable()) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = a._shot_mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3.ONE * size
	n.rotation.y = randf() * TAU if fall <= 0.0 else p.yaw
	a.add_child(n)
	var t := n.create_tween()
	if fall > 0.0:
		n.position = at + Vector3(0, 16, 0)
		t.tween_property(n, "position", at, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		n.position = at - Vector3(0, size * 1.6, 0)
		t.tween_property(n, "position", at, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if landed.is_valid():
		t.tween_callback(landed.bind(n))
	t.tween_interval(stay)
	t.tween_property(n, "position", at - Vector3(0, size * 2.2, 0), 0.25)
	t.tween_callback(n.queue_free)


func _hammer() -> Mesh:
	if _sinking == null:
		var k := MeshKit.new()
		k.tube(Vector3(0, 0.8, 0), Vector3(0, 5.2, 0), 0.22, 0.2, Palette.WOOD, 12)
		k.metal = true
		k.box(Vector3(0, 0.95, 0), Vector3(3.0, 1.7, 1.7), Palette.STEEL)
		for s in [-1.0, 1.0]:
			k.box(Vector3(1.35 * s, 0.95, 0), Vector3(0.45, 1.95, 1.95), Palette.STEEL.lightened(0.25))
		k.metal = false
		k.glow = true
		for s in [-1.0, 1.0]:
			k.ball(Vector3(0, 0.95, 0.86 * s), Vector3(0.4, 0.4, 0.12), Palette.GOLD, 14, 8)
		_sinking = k.commit()
	return _sinking


func _ballista_mesh() -> Mesh:
	if _ballista == null:
		var k := MeshKit.new()
		for i in 3:
			var o := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5))
			k.tube(o * 0.6, Vector3(0, 0.85, 0), 0.06, 0.05, Palette.WOOD, 10)
		k.box(Vector3(0, 0.95, 0.05), Vector3(0.16, 0.14, 1.3), Palette.WOOD.lightened(0.1))
		k.metal = true
		for s in [-1.0, 1.0]:
			k.pipe([Vector3(0, 0.98, -0.45), Vector3(0.42 * s, 1.0, -0.38), Vector3(0.72 * s, 1.02, -0.1)], [0.06, 0.05, 0.025], Palette.STEEL, 8)
			k.tube(Vector3(0.72 * s, 1.02, -0.1), Vector3(0, 1.05, 0.3), 0.012, 0.012, Palette.BONE, 6)
		k.metal = false
		k.tube(Vector3(0, 1.06, 0.3), Vector3(0, 1.06, -0.75), 0.03, 0.03, Palette.BONE, 8)
		k.tube(Vector3(0, 1.06, -0.75), Vector3(0, 1.06, -0.98), 0.07, 0.0, Palette.STEEL.lightened(0.4), 8)
		_ballista = k.commit()
	return _ballista


func _spike_mesh() -> Mesh:
	if _spikes == null:
		var k := MeshKit.new()
		for i in 5:
			var o := Vector3(cos(i * 2.5), 0, sin(i * 2.5)) * (0.0 if i == 0 else 0.45)
			var h := 1.9 if i == 0 else 0.9 + 0.12 * i
			k.tube(o * 0.6 - Vector3(0, 0.3, 0), o * 1.5 + Vector3(0, h, 0), 0.3 if i == 0 else 0.2, 0.0, Palette.CYAN.lightened(0.5 + 0.12 * (i % 3)), 6)
		_spikes = k.commit()
	return _spikes
