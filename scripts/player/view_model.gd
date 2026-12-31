class_name ViewModel
extends Node3D
## The hero's hands. Melee weapons follow the paths of Gestures, the others keyframes; the hands hold it where WeaponModels says, and
## the forearms are aimed from the wrists at elbows placed by simple inverse kinematics.

# A key: [moment 0..1, hand position, direction of the weapon, direction of its cutting edge].
# Moment 0.4 is always the instant the blow lands.
const HIT := 0.4
const REST := {
	epee = [Vector3(0.27, -0.27, -0.56), Vector3(-0.2, 0.86, -0.42), Vector3(-0.75, 0.05, -0.6)],
	hache = [Vector3(0.14, -0.21, -0.56), Vector3(0.36, 0.8, -0.46), Vector3(-0.8, 0.1, -0.6)],
	marteau = [Vector3(0.13, -0.2, -0.58), Vector3(0.45, 0.76, -0.4), Vector3(-0.8, 0.3, -0.5)],
	lance = [Vector3(0.24, -0.27, -0.36), Vector3(-0.13, 0.1, -0.98), Vector3(0, -1, 0)],
	arc = [Vector3(0.1, -0.115, -0.58), Vector3(0.4, 0.915, 0.0), Vector3(0.915, -0.4, 0)],
	arbalete = [Vector3(0.13, -0.165, -0.43), Vector3(0.05, 1, 0.03), Vector3(1, -0.05, 0.05)],
	feu = [Vector3(0.26, -0.31, -0.53), Vector3(-0.14, 0.93, -0.33), Vector3(1, 0, 0)],
}
## A weapon in each hand: held low and apart, the second one further back.
const PAIRED := [
	[Vector3(0.3, -0.27, -0.55), Vector3(0.14, 0.72, -0.68), Vector3(-0.75, -0.1, -0.65)],
	[Vector3(0.31, -0.32, -0.47), Vector3(0.24, 0.6, -0.76), Vector3(-0.72, -0.1, -0.7)],
]
const SWINGS := {
	cast = [ # fire: wound up, then hurled
		[
			[0.18, Vector3(0.36, -0.16, -0.4), Vector3(0.26, 0.9, 0.36), Vector3(1, 0, 0)],
			[0.4, Vector3(0.12, -0.2, -0.68), Vector3(-0.12, 0.5, -0.86), Vector3(1, 0, 0)],
			[0.58, Vector3(0.12, -0.23, -0.66), Vector3(-0.14, 0.42, -0.9), Vector3(1, 0, 0)]],
		[
			[0.18, Vector3(0.2, -0.13, -0.4), Vector3(-0.42, 0.85, 0.3), Vector3(1, 0, 0)],
			[0.4, Vector3(0.17, -0.2, -0.68), Vector3(-0.02, 0.5, -0.86), Vector3(1, 0, 0)],
			[0.58, Vector3(0.21, -0.23, -0.66), Vector3(0.08, 0.42, -0.9), Vector3(1, 0, 0)]],
	],
	invoke = [ # raised to the sky, then brought down on them
		[
			[0.24, Vector3(0.2, 0.06, -0.52), Vector3(-0.1, 0.99, 0.08), Vector3(1, 0, 0)],
			[0.4, Vector3(0.13, -0.16, -0.68), Vector3(-0.08, 0.42, -0.9), Vector3(1, 0, 0)],
			[0.7, Vector3(0.13, -0.18, -0.66), Vector3(-0.08, 0.45, -0.88), Vector3(1, 0, 0)]],
	],
	plant = [ # driven into the ground
		[
			[0.2, Vector3(0.17, 0.02, -0.56), Vector3(-0.06, 0.99, -0.06), Vector3(1, 0, 0)],
			[0.4, Vector3(0.13, -0.33, -0.62), Vector3(-0.05, 0.98, -0.18), Vector3(1, 0, 0)],
			[0.75, Vector3(0.13, -0.32, -0.62), Vector3(-0.05, 0.98, -0.18), Vector3(1, 0, 0)]],
	],
	shoot = [[]],
}
const ANIMS := {epee = "slash", hache = "chop", marteau = "smash", lance = "thrust", arc = "shoot", arbalete = "shoot", feu = "cast", givre = "cast", foudre = "cast"}
## Where shots leave the weapon.
const SPECIALS := {feu = "invoke", givre = "plant", foudre = "invoke"}
const MUZZLE := {arc = Vector3(0, 0, -0.2), arbalete = Vector3(0, 0.05, -0.45), feu = Vector3(0, 0.62, 0), givre = Vector3(0, 0.62, 0), foudre = Vector3(0, 0.61, 0)}
## The staffs of frost and lightning stream: held out for as long as the button is.
const STREAM := [Vector3(0.15, -0.2, -0.62), Vector3(-0.1, 0.44, -0.89), Vector3(1, 0, 0)]
## Lower and further right for lightning: the ray must be seen leaving the staff.
const STREAM_RAY := [Vector3(0.33, -0.3, -0.5), Vector3(-0.1, 0.3, -0.95), Vector3(1, 0, 0)]
## Raised and ready while a technique is being placed on the ground.
const AIM := [Vector3(0.2, -0.16, -0.56), Vector3(-0.22, 0.72, -0.66), Vector3(1, 0, 0)]

var player: Player
var side := 1.0 # which way the last blow went
var tilt := 0.28 # and its slope

var _type := ""
var _weapon := Node3D.new()
var _mesh: MeshInstance3D
var _hands := {} # side -> [fist, palm, forearm]
var _string: Array[MeshInstance3D] = [] # two halves
var _arrow: MeshInstance3D
var _bolts: Array[MeshInstance3D] = []
var _parts := {} # moving pieces of the weapon
var _stream := 0.0
var _spin := 0.0
var _special := false
var _keys := []
var _from := Transform3D.IDENTITY # where the blow started: the last one may not be over
var _pose := Transform3D.IDENTITY
var _t := 1.0 # progress of the current swing
var _clock := 0.0
var _time := 0.3
var _wait := 0.1
var _combo := 0
# A second one-handed weapon lives in a mirror: the same gestures, on its own clock.
var _off := Node3D.new()
var _off_type := ""
var _off_mesh: MeshInstance3D
var _off_keys := []
var _off_from := Transform3D.IDENTITY
var _off_pose := Transform3D.IDENTITY
var _off_clock := 1.0
var _off_time := 0.3
var _off_wait := 0.1
var _off_combo := 0
var _draw := 1.0 # how far the bow string is drawn
var _raise := 0.0 # 0 while the weapon is being switched
var _aim := 0.0
var _sway := Vector2.ZERO
var _last := Vector2.ZERO
var _land := 0.0
var _land_v := 0.0
var _was_air := false


func _ready() -> void:
	add_child(_weapon)
	add_child(_off)
	var mat := WeaponModels.material(true)
	for s in ["r", "l"]:
		var list := []
		for part in ["fist", "palm", "forearm"]:
			var n := WeaponModels.node(load("res://models/%s_%s.res" % [part, s]), mat)
			add_child(n)
			list.append(n)
		_hands[s] = list
	var string := MeshKit.new().tube(Vector3.ZERO, Vector3(0, 0, -1), 0.0016, 0.0016, Palette.BONE, 6).commit()
	for i in 2:
		_string.append(WeaponModels.node(string, WeaponModels.material(false)))
	_arrow = WeaponModels.node(WeaponModels.arrow(), WeaponModels.material(false))
	for i in 3:
		_bolts.append(WeaponModels.node(WeaponModels.bolt(), WeaponModels.material(false)))
	for n in _string + [_arrow] + _bolts:
		if n != _string[0] and n != _string[1]:
			n.material_override.set_shader_parameter("grain_axis", 2)
		_weapon.add_child(n)


func show_weapon(w: Dictionary, second := {}) -> void:
	if _type != w.type or _off_type != second.get("type", ""):
		_raise = 0.0
	_off_type = second.get("type", "")
	if _off_mesh:
		_off_mesh.queue_free()
		_off_mesh = null
	if _off_type != "":
		_off_mesh = WeaponModels.build(second, true)
		_off.add_child(_off_mesh)
	_off_clock = 1.0
	_off_time = 0.3
	_off_keys = []
	_type = w.type
	if _mesh:
		_mesh.queue_free()
	_mesh = WeaponModels.build(w, _off_type != "")
	_weapon.add_child(_mesh)
	_parts = {}
	for n in _mesh.get_children():
		_parts[String(n.name)] = n
	for n in _string:
		n.visible = _type in ["arc", "arbalete"]
	_arrow.visible = _type == "arc"
	for n in _bolts:
		n.visible = _type == "arbalete"
	_special = false
	_clock = 1.0
	_time = 0.3
	_draw = 1.0


## Plays one blow that lasts `time` seconds and lands after `wait`. hand 1: the second weapon.
func swing(time: float, wait := 0.0, special := false, hand := 0, anim := "") -> void:
	if hand == 1 and _off_type == "":
		return
	var type := _off_type if hand == 1 else _type
	var style: String = anim if anim != "" else ANIMS[type]
	if _off_type != "":
		style = "twin_smash" if style == "smash" else "twin"
	var count := 0
	if hand == 1:
		_off_combo += 1
		count = _off_combo
	else:
		_combo += 1
		count = _combo
	var keys: Array
	if Gestures.SWINGS.has(style):
		var i: int = count % Gestures.SWINGS[style].size()
		keys = Gestures.path(style, i)
		side = Gestures.SWINGS[style][i].side * (-1.0 if hand == 1 else 1.0)
		tilt = Gestures.SWINGS[style][i].tilt * (-1.0 if hand == 1 else 1.0)
	else:
		keys = SWINGS[style][count % SWINGS[style].size()]
	if hand == 1:
		_off_keys = keys
		_off_from = _off_pose
		_off_time = time
		_off_wait = wait
		_off_clock = 0.0
		return
	_keys = keys
	_from = _pose
	_special = special
	if special and anim == "" and _type in SPECIALS and _off_type == "":
		_keys = SWINGS[SPECIALS[_type]][0]
	_time = time
	_wait = wait
	_clock = 0.0
	if ANIMS[_type] == "shoot":
		_draw = 0.0


static func _basis(dir: Vector3, edge: Vector3) -> Basis:
	var y := dir.normalized()
	var x := (edge - y * edge.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _pose_at(k: float, keys: Array, hand := 0) -> Transform3D:
	var rest: Array = PAIRED[hand] if _off_type != "" else REST.get(_type, REST.feu)
	var home := Transform3D(_basis(rest[1], rest[2]), rest[0])
	if _off_type != "" or Gestures.SWINGS.has(ANIMS[_type]):
		return Gestures.at(keys, k, _from if hand == 0 else _off_from, home, (_type if hand == 0 else _off_type) != "hache")
	if k >= 1.0 or keys.is_empty() or ANIMS[_type] == "shoot":
		return home
	var from := home
	var t0 := 0.0
	for key in keys:
		var to := Transform3D(_basis(key[2], key[3]), key[1])
		if k < key[0]:
			var f: float = (k - t0) / (key[0] - t0)
			if t0 == 0.0:
				f = 1.0 - (1.0 - f) * (1.0 - f)
			return _blend(from, to, f)
		from = to
		t0 = key[0]
	return _blend(from, home, smoothstep(0.0, 1.0, (k - t0) / (1.0 - t0)))


## How far an arm is pulled back by the blow of the other one.
static func _drawn(k: float) -> Vector3:
	return Vector3(0.05, -0.035, 0.09) * (smoothstep(0.12, 0.42, k) - smoothstep(0.5, 1.0, k))


static func _blend(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), f)), a.origin.lerp(b.origin, f))


## Stretches time so that the blow lands exactly when the damage does.
static func _moment(clock: float, time: float, wait: float) -> float:
	if wait <= 0.0:
		return minf(clock / time, 1.0)
	return HIT * clock / wait if clock < wait else minf(HIT + (1.0 - HIT) * (clock - wait) / maxf(time - wait, 0.05), 1.0)


func update(delta: float, aiming: bool) -> void:
	_clock += delta
	_off_clock += delta
	_t = _moment(_clock, _time, _wait)
	_raise = minf(_raise + delta / 0.28, 1.0)
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta * 7.0)
	var pose := _pose_at(_t, _keys)
	_pose = pose
	_stream = move_toward(_stream, 1.0 if _type in ["givre", "foudre"] and not _special and _clock < 0.32 else 0.0, delta * 6.0)
	if _type in ["givre", "foudre"] and not _special:
		var shake := Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.004 * _stream
		var held := STREAM_RAY if _type == "foudre" else STREAM
		pose = _blend(Transform3D(_basis(REST.feu[1], REST.feu[2]), REST.feu[0]), Transform3D(_basis(held[1], held[2]), held[0] + shake), smoothstep(0.0, 1.0, _stream))
	if _aim > 0.0 and _type != "arc":
		pose = _blend(pose, Transform3D(_basis(AIM[1], AIM[2]), AIM[0] + Vector3(0, sin(_clock * 5.0) * 0.006, 0)), smoothstep(0.0, 1.0, _aim))

	# Life: breathing, footsteps, inertia, landings
	var clock := Time.get_ticks_msec() / 1000.0
	var step := player.bob
	var speed := clampf(Vector2(player.vel.x, player.vel.z).length() / Player.SPEED, 0.0, 1.3) if player.grounded else 0.0
	var off := Vector3(cos(step) * 0.014, -absf(sin(step)) * 0.016, 0) * speed + Vector3(0, sin(clock * 1.8) * 0.0035, 0)
	var look := Vector2(player.yaw, player.pitch)
	var turn := Vector2(wrapf(look.x - _last.x, -PI, PI), look.y - _last.y) / maxf(delta, 0.001)
	_last = look
	_sway = _sway.lerp((turn * 0.011).limit_length(0.05), minf(delta * 9.0, 1.0))
	off += Vector3(_sway.x, -_sway.y, 0)
	if player.grounded and _was_air:
		_land_v -= 0.55
	elif not player.grounded and not _was_air:
		_land_v += 0.3
	_was_air = not player.grounded
	for i in ceili(delta * 120.0): # small steps, or a slow frame makes the spring explode
		var dt := minf(delta - i / 120.0, 1.0 / 120.0)
		_land_v += (-_land * 190.0 - _land_v * 17.0) * dt
		_land += _land_v * dt
	off.y += clampf(_land, -0.07, 0.05) - (1.0 - smoothstep(0.0, 1.0, _raise)) * 0.45
	if player.dash_time > 0.0:
		off.z += 0.05
	pose.origin += off
	var lean := Basis(Vector3.BACK, -_sway.x * 2.2) * Basis(Vector3.RIGHT, _sway.y * 1.6 - _land * 1.5)

	if _type == "arc":
		var kick := pow(1.0 - _t, 3.0)
		pose.origin += Vector3(0.012 * sin(_t * 40.0) * kick, 0, kick * 0.05)
		# Aimed at the sky for the rain of arrows, turned aside to reach for the next one.
		var lift := maxf(_aim, 1.0 - smoothstep(0.25, 0.6, _t) if _special and _t < 1.0 else 0.0)
		lean = lean * Basis(Vector3.RIGHT, kick * 0.06 + lift * 0.75) * Basis(Vector3.BACK, 0.16 * _busy(0.05, 0.6))
		pose.origin += Vector3(-0.02, 0.05, -0.05) * lift
	elif _type == "arbalete":
		var kick := pow(1.0 - minf(_t * 1.6, 1.0), 3.0) * (1.7 if _special else 1.0)
		pose.origin += Vector3(0, 0.012, 0.085) * kick
		var work := _busy(0.12, 0.86)
		pose.origin += Vector3(-0.035, 0.015, 0.02) * work
		lean = lean * Basis(Vector3.RIGHT, kick * 0.2 + work * 0.2) * Basis(Vector3.BACK, work * 0.42) * Basis(Vector3.UP, work * 0.16)
	if _off_type != "":
		pose.origin += _drawn(_moment(_off_clock, _off_time, _off_wait))
	elif _t < 1.0 and Gestures.SWINGS.has(ANIMS[_type]): # the whole upper body follows the blow
		off.x -= 0.02 * side * sin(PI * smoothstep(0.1, 0.9, _t))
	pose.basis = lean * pose.basis
	_weapon.transform = pose
	_off.visible = _off_type != ""
	if _off.visible:
		var k := _moment(_off_clock, _off_time, _off_wait)
		var other := _pose_at(k, _off_keys, 1)
		_off_pose = other
		# The shoulders turn: while one arm strikes, the other is drawn back.
		other.origin += _drawn(_t)
		var mirror := Basis.from_scale(Vector3(-1, 1, 1))
		_off.transform = Transform3D(lean * mirror * other.basis * mirror * Basis(Vector3.UP, PI), other.origin * Vector3(-1, 1, 1) + off)
	_place_hands(pose)
	_magic(delta)


func _place_hands(pose: Transform3D) -> void:
	var r = null
	var l = null
	var hold: Array = WeaponModels.HOLDS[_type] if _off_type == "" else [[0.0, 0.0], null]
	if hold[0] != null:
		r = pose * Transform3D(_grip("r", pose), Vector3(0, hold[0][0], 0))
	if hold[1] != null:
		l = pose * Transform3D(_grip("l", pose), Vector3(0, hold[1][0], 0))
	match _type:
		"arc":
			# Loose, reach for an arrow, nock it, draw.
			var f := _t
			_draw = 1.0 - minf(f / 0.05, 1.0) if f < 0.45 else smoothstep(0.55, 0.95, f)
			if f >= 1.0 and _aim <= 0.0: # eases off when there is nothing to shoot
				_draw = 1.0 - 0.55 * smoothstep(2.0, 3.0, _clock)
			var hum := exp(-f * 11.0) * sin(_clock * 95.0) if f < 0.45 else 0.0
			var bend := _draw + hum * 0.12
			_mesh.material_override.set_shader_parameter("bend", bend)
			var nock := Vector3(hum * 0.02, 0, 0.15 + 0.27 * _draw + hum * 0.035)
			for i in 2:
				_stretch(_string[i], Vector3(0, (0.56 - 0.05 * bend) * (1 - i * 2), 0.15 + 0.1 * bend), nock)
			_arrow.visible = f > 0.4
			nock.x = 0.0
			_arrow.transform = Transform3D(Basis(Vector3.UP, 0.02), nock + Vector3(-0.022, 0.004, 0))
			var held := pose * Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, 0.2), nock + Vector3(-0.012, -0.008, 0.03))
			var away := Transform3D(held.basis * Basis(Vector3.RIGHT, 0.7), Vector3(0.42, -0.36, -0.22))
			var reach := smoothstep(0.03, 0.2, f) * (1.0 - smoothstep(0.28, 0.46, f))
			r = _blend(held.orthonormalized(), away.orthonormalized(), reach)
		"arbalete":
			r = pose * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, -0.062, 0.09))
			_cock()
			l = pose * Transform3D(Basis(Vector3.BACK, -PI / 2.0 + 0.25) * Basis(Vector3.RIGHT, 0.5), Vector3(0, -0.03, -0.2 + _parts.pump.position.z + 0.2))
	if _off_type != "":
		var place: Transform3D = _off.transform
		l = place * Transform3D(_grip("l", place), Vector3.ZERO)
	_hand("r", r, 0)
	if l == null and _aim > 0.02: # the free hand traces the spell
		l = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 1.0) * Basis(Vector3.BACK, 0.5), Vector3(-0.24, -0.5 + 0.3 * _aim + 0.01 * sin(_clock * 6.0), -0.5))
		_hand("l", l, 1)
	else:
		_hand("l", l, 0)


## 1 while the hands are busy between two moments of the shot. Hurried shots skip the show.
func _busy(from: float, to: float) -> float:
	return smoothstep(from, from + 0.14, _t) * (1.0 - smoothstep(to - 0.14, to, _t)) * smoothstep(0.16, 0.4, _time)


static func _stretch(n: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	n.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.RIGHT if absf(d.normalized().x) < 0.9 else Vector3.UP) * Basis.from_scale(Vector3(1, 1, d.length())), a)


## The crossbow after a shot: the fore-end slides back with the string, then three bolts rise.
func _cock() -> void:
	var pull := smoothstep(0.16, 0.42, _t)
	var back := pull * (1.0 - smoothstep(0.46, 0.64, _t))
	if _t >= 1.0:
		pull = 1.0
	_draw = maxf(1.0 - _t / 0.04, pull) if _clock > 0.0 else 1.0
	var hum := exp(-_t * 14.0) * sin(_clock * 110.0) if _t < 0.16 else 0.0
	var bend := _draw + hum * 0.2
	_parts.lath.material_override.set_shader_parameter("bend", bend)
	_parts.pump.position = Vector3(0, -0.012, -0.2 + 0.15 * back)
	var nock := Vector3(0, 0.05 + hum * 0.008, lerpf(-0.272, -0.035, _draw) + hum * 0.02)
	for i in 2:
		var s := 1 - i * 2
		_stretch(_string[i], Vector3((0.315 - 0.035 * bend) * s, 0.026, -0.275 + 0.07 * bend), nock)
	for i in 3:
		var up := smoothstep(0.5 + 0.09 * i, 0.64 + 0.09 * i, _t)
		_bolts[i].visible = up > 0.02
		var x := [0.0, -1.0, 1.0][i] as float
		_bolts[i].transform = Transform3D(Basis(Vector3.UP, -x * 0.085) * Basis(Vector3.RIGHT, (1.0 - up) * 0.35), Vector3(x * 0.007, 0.057 - 0.05 * (1.0 - up), -0.04 + 0.1 * (1.0 - up)))


## Flames, crystals, rings and sparks of the staffs, swelling until the spell bursts.
func _magic(delta: float) -> void:
	if not _parts.has("charm"):
		return
	var busy := _t < 1.0 and not _keys.is_empty()
	var charge := 0.0
	if busy:
		charge = smoothstep(0.0, HIT, _t) if _t < HIT else exp(-(_t - HIT) * 9.0)
	charge = maxf(maxf(charge, _aim * (0.75 + 0.2 * sin(_clock * 9.0))), _stream * 0.8)
	_mesh.material_override.set_shader_parameter("charge", charge)
	for id in _parts:
		_parts[id].material_override.set_shader_parameter("charge", charge)
	_spin += delta * (1.0 + charge * 11.0)
	var clock := Time.get_ticks_msec() / 1000.0
	# The charm hangs from the head of the staff, wherever down is.
	var down := (_weapon.basis.inverse() * Vector3(_sway.x * 9.0 + sin(clock * 1.9) * 0.08, -1, _sway.y * 6.0 + _land * 4.0)).normalized()
	_parts.charm.basis = Basis(Quaternion(Vector3.DOWN, down)) if down.y < 0.98 else Basis(Vector3.RIGHT, PI)
	match _type:
		"feu":
			var spent := smoothstep(HIT, HIT + 0.05, _t) * (1.0 - smoothstep(0.55, 1.0, _t)) if busy else 0.0
			var size := (1.0 + charge * 0.55) * (1.0 - spent * 0.7)
			_parts.flame.basis = Basis(Quaternion(Vector3.UP, -down).slerp(Quaternion.IDENTITY, 0.45)) * Basis.from_scale(Vector3(0.75 + size * 0.25, size, 0.75 + size * 0.25))
		"givre":
			_parts.crystal.transform = Transform3D(Basis(Vector3.UP, _spin * 0.8), Vector3(0, 0.605 + 0.007 * sin(clock * 2.3) + 0.012 * charge, 0))
			_parts.orbit.basis = Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, -_spin * 1.5) * Basis.from_scale(Vector3(1, 1, 1) * (1.0 + 0.18 * charge))
		"foudre":
			_parts.ring0.basis = Basis(Vector3.BACK, 0.45) * Basis(Vector3.RIGHT, _spin * 1.3)
			_parts.ring1.basis = Basis(Vector3.RIGHT, 0.7) * Basis(Vector3.BACK, -_spin * 2.1)
			_parts.core.scale = Vector3.ONE * (1.0 + 0.35 * charge + 0.06 * sin(clock * 21.0))
			var beat := int(clock * 22.0) # arcs jump about twenty times a second
			for i in 6:
				var luck := absi(hash([beat, i])) % 100
				_parts["arc%d" % i].visible = luck < 24 + charge * 76
				_parts["arc%d" % i].basis = Basis(Vector3.UP, luck * 0.7 + i) * Basis(Vector3.RIGHT, luck * 1.3)


## Where the head of the weapon seems to be in the world, given that hands have their own lens.
func muzzle(cam: Camera3D) -> Vector3:
	var p: Vector3 = _weapon.transform * MUZZLE.get(_type, Vector3(0, 0.4, 0))
	var s := 1.75 / cam.get_camera_projection().y.y
	return cam.global_transform * (Vector3(p.x * s, p.y * s, p.z) * 1.3)


## Turns a hand around the handle so that its wrist faces its own shoulder, as a real grip does.
func _grip(s: String, pose: Transform3D) -> Basis:
	var shoulder := Vector3(0.24 if s == "r" else -0.3, -0.42, 0.02)
	var to := pose.basis.inverse() * (shoulder - pose.origin)
	return Basis(Vector3.UP, atan2(to.x, to.z))


func _hand(s: String, at, part: int) -> void:
	for i in 3:
		_hands[s][i].visible = at != null and (i == part or i == 2)
	if at == null:
		return
	var hand: Transform3D = at
	_hands[s][part].transform = hand
	var wrist := hand * Vector3(0.012 if s == "r" else -0.012, 0, 0.066)
	var x := 1.0 if s == "r" else -1.0
	# A raised arm keeps its elbow out, clear of the eyes.
	var lift := smoothstep(-0.25, 0.0, wrist.y)
	var across := smoothstep(0.05, -0.15, wrist.x * x)
	var shoulder := Vector3((0.24 + 0.1 * lift) * x, -0.42 - 0.12 * across, 0.06 - 0.16 * across)
	# Elbow: where two 32 cm bones meet, bent outwards and down.
	const BONE := 0.32
	var span := wrist - shoulder
	var d := clampf(span.length(), 0.05, BONE * 1.98)
	var axis := span.normalized()
	var pole := Vector3(0.3 * x, -1.0, 0.4)
	pole = (pole - axis * pole.dot(axis)).normalized()
	var elbow := shoulder + axis * d * 0.5 + pole * sqrt(maxf(BONE * BONE - d * d * 0.25, 0.0))
	var dir := (elbow - wrist).normalized()
	# The wrist only bends so far; past that the forearm follows the hand.
	var straight := hand.basis.z.normalized()
	var bend := straight.angle_to(dir)
	var limit := 0.95 + 0.4 * maxf(lift, across)
	if bend > limit:
		dir = straight.slerp(dir, limit / bend).normalized()
	var up := hand.basis.y - dir * hand.basis.y.dot(dir)
	up = up.normalized() if up.length() > 0.05 else dir.cross(Vector3.RIGHT).normalized()
	_hands[s][2].transform = Transform3D(Basis(up.cross(dir), up, dir), wrist)
