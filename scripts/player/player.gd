class_name Player
extends Node3D
## Movement, health, camera and the weapon in hand. Attacks are resolved by Arsenal.

signal died

const SPEED := 5.3
const DASH := 19.0
const GRAVITY := 20.0
const JUMP := 7.0
const HEIGHT := 1.65
const HURT_PAUSE := 0.6

var arena: Arena
var arsenal: Arsenal
var active := false # takes input
var alive := true
var hp := 100.0
var vel := Vector3.ZERO
var push := Vector3.ZERO
var slow := 0.0
var poison := 0.0
var invincible := 0.0
var dash_time := 0.0
var dash_dir := Vector3.ZERO
var dashes := 2.0
var air_jumps := 0
var slot := 0
var hurt_flash := 0.0
var yaw := 0.0
var pitch := 0.0

# Input, filled from the keyboard and mouse or by Autoplay.
var in_move := Vector2.ZERO
var in_attack := false
var in_special := [false, false] # right click, E
var in_jump := false
var in_dash := false
var bot := false

var cam := Camera3D.new()
var view := ViewModel.new()
var grounded := true
var bob := 0.0
var freeze := 0.0 # hitstop: animations stand still for this long
var _jolt := Vector2.ZERO # screen shake, in pixels
var _jolt_v := Vector2.ZERO
var _frenzy := 0.0
var _dive := 0.0 # the camera dips on landing
var _dive_v := 0.0
var _fall := 0.0
var _leech := 0.0
var _shown := []
var still := 0.0 # seconds without moving
var _run := 0.0 # metres covered since the last spark of the "Dynamo"
var _spirits := 0 # kills waiting to become a wisp
var _blur := MotionBlur.new()
var _gait := 0.0 # 0 standing, 1 at full speed
var _lean := Vector2.ZERO # the body leans into its movement
var _foot := 0


func _ready() -> void:
	add_child(cam)
	var chain := Compositor.new()
	chain.compositor_effects = [_blur]
	cam.compositor = chain
	cam.near = 0.05
	cam.far = 420.0
	cam.current = true
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	view.player = self
	cam.add_child(view)
	refresh_weapon()
	respawn()


func respawn() -> void:
	position = Vector3(0, Arena.ground(0, 4), 4)
	vel = Vector3.ZERO
	push = Vector3.ZERO
	alive = true
	pitch = 0.0
	G.compute_stats(slot)
	hp = G.stats.max_hp
	dashes = G.stats.dash


func refresh_weapon() -> void:
	if G.equipped[slot] < 0:
		slot = 0
	G.compute_stats(slot)
	hp = minf(hp, G.stats.max_hp)
	var held := [weapon(), G.off(slot)]
	if held != _shown: # stats change far more often than weapons
		_shown = held
		view.show_weapon(held[0], held[1])


func weapon() -> Dictionary:
	return G.weapon(slot)


func switch_weapon() -> void:
	if G.equipped[1 - slot] >= 0:
		slot = 1 - slot
		refresh_weapon()
		Sfx.play("click", 0.8)


func eye() -> Vector3:
	return cam.global_position


func forward() -> Vector3:
	return -cam.global_basis.z


func flat_forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func _unhandled_input(event: InputEvent) -> void:
	if not active or bot:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: float = 0.0022 * G.settings.sens
		yaw = wrapf(yaw - event.relative.x * k, -PI, PI)
		pitch = clampf(pitch - event.relative.y * k, -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		switch_weapon()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE: in_jump = true
			KEY_SHIFT: in_dash = true
			KEY_Q: switch_weapon()
			KEY_1: if slot == 1: switch_weapon()
			KEY_2: if slot == 0: switch_weapon()


func _read_input() -> void:
	if bot:
		return
	in_move = Vector2.ZERO
	in_attack = false
	in_special = [false, false]
	if not active:
		in_jump = false
		in_dash = false
		return
	in_move.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	in_move.y = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		in_attack = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		in_special = [Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT), Input.is_physical_key_pressed(KEY_E)]


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_read_input()
	if alive:
		_move(delta)
		if active or bot:
			arsenal.hold_specials(in_special, in_attack)
			if in_attack and not arsenal.aiming:
				arsenal.attack()
		hp = minf(hp + G.stats.max_hp * G.stats.regen / 100.0 * delta, G.stats.max_hp)
		_leech = minf(_leech + G.stats.max_hp * 0.13 * delta, G.stats.max_hp * 0.2)
	invincible -= delta
	slow = maxf(slow - delta, 0.0)
	poison = maxf(poison - delta, 0.0)
	hurt_flash = maxf(hurt_flash - delta * 2.0, 0.0)
	_frenzy -= delta
	freeze -= delta
	_animate(delta)


func _move(delta: float) -> void:
	var dir := (flat_forward() * in_move.y + flat_forward().cross(Vector3.UP) * in_move.x).limit_length(1.0)
	var speed: float = SPEED * G.stats.move_mult * (0.5 if slow > 0.0 and not firm() else 1.0) * (1.35 if arsenal.on("vent") else 1.0)
	var floor_y := Arena.ground(position.x, position.z)
	var was := grounded
	grounded = position.y <= floor_y + 0.02 and vel.y <= 0.0
	dashes = minf(dashes + delta / (2.2 * G.stats.cdr_mult), G.stats.dash)
	if in_dash and dashes >= 1.0 and dash_time <= 0.0:
		dashes -= 1.0
		dash(dir if dir.length() > 0.1 else flat_forward(), 0.27)
	if grounded:
		air_jumps = int(G.stats.jump)
	if in_jump and (grounded or air_jumps > 0):
		if not grounded:
			air_jumps -= 1
		vel.y = JUMP
		grounded = false
		Sfx.play("jump", 1.0, -6.0)
	in_jump = false
	in_dash = false

	var want := dir * speed
	if dash_time > 0.0:
		dash_time -= delta
		want = dash_dir * DASH
		vel.x = want.x
		vel.z = want.z
	else:
		var grip := 9.0 if grounded else 3.5
		vel.x = lerpf(vel.x, want.x, minf(grip * delta, 1.0))
		vel.z = lerpf(vel.z, want.z, minf(grip * delta, 1.0))
	vel.y -= GRAVITY * delta
	push = push.lerp(Vector3.ZERO, minf(5.0 * delta, 1.0))
	position += (vel + push) * delta
	position = arena.collide(position, 0.4)
	floor_y = Arena.ground(position.x, position.z)
	if position.y < floor_y or (grounded and position.y < floor_y + 0.35):
		position.y = floor_y
		_fall = vel.y
		vel.y = 0.0
	if grounded and not was:
		_dive_v += clampf(_fall * 0.07, -1.1, -0.15)
		if _fall < -6.0:
			arsenal.fx.dust(position, 1.3)
			if G.stats.stomp > 0 and (active or bot):
				arsenal.stomp(G.stats.stomp)
	var pace := Vector2(vel.x, vel.z).length()
	still = still + delta if pace < 1.0 and dash_time <= 0.0 else 0.0
	if G.stats.spark > 0:
		_run += pace * delta * G.stats.spark
		if _run > 12.0:
			_run = 0.0
			arsenal.discharge()
	if grounded:
		bob += pace * delta * 1.45 if dash_time <= 0.0 else 0.0
		var foot := int(bob / PI)
		if foot != _foot:
			_foot = foot
			if pace > 1.5:
				Sfx.play("step", randf_range(0.85, 1.15), -13.0)


## Nothing pushes or slows the hero down.
func firm() -> bool:
	return G.stats.unmoved > 0 or arsenal.on("pierre")


## Moving at full speed.
func running() -> bool:
	return dash_time > 0.0 or Vector2(vel.x, vel.z).length() > SPEED * 0.85


## Also the "Charge" of the spear: whatever a dash sets off, a charge does too.
func dash(dir: Vector3, time: float) -> void:
	dash_dir = dir.normalized()
	dash_time = time
	invincible = maxf(invincible, time + 0.12)
	Sfx.play("dash", 1.0, -3.0)
	arsenal.on_dash()
	if G.stats.dashburst > 0:
		arsenal.dash_blast(G.stats.dashburst / 100.0)
	if G.stats.emberstep > 0:
		arsenal.ember_step(G.stats.emberstep / 100.0)


func hurt(damage: float, flags: int, knock: Vector2) -> void:
	if not alive:
		return
	if flags & 8 and not firm(): # inhaled by a Glouton: a steady pull, not a hit
		push += Vector3(knock.x, 0, knock.y).limit_length(3.0)
	if damage <= 0.0 or invincible > 0.0:
		return
	invincible = HURT_PAUSE
	var taken: float = damage * G.stats.taken_mult * arsenal.shelter()
	if hp < G.stats.max_hp * 0.35:
		taken *= maxf(1.0 - G.stats.rampart / 100.0, 0.2)
	if G.stats.rooted > 0 and still > 0.8:
		taken *= 0.8
	hp -= taken
	if G.stats.chill > 0 and hp > 0.0:
		arsenal.chill(5.0, G.stats.chill)
	if G.stats.thorns > 0 and hp > 0.0:
		arsenal.nova(4.5 * G.stats.area_mult, G.stats.thorns)
	if arsenal.on("garde") and hp > 0.0:
		arsenal.nova(4.5 * arsenal.area(), 1.5)
	hurt_flash = 1.0
	jolt(8.0 if flags & 4 else 4.0)
	if flags & 1:
		slow = 1.0
	if flags & 2:
		poison = 0.6
	if not flags & 8 and not firm():
		var k := knock.limit_length(16.0)
		push += Vector3(k.x, 0, k.y)
	Sfx.play("hurt", 0.8 if flags & 4 else 1.0)
	if hp <= 0.0:
		if G.stats.revive > 0:
			_use_phoenix()
		else:
			hp = 0.0
			alive = false
			died.emit()


func _use_phoenix() -> void:
	if G.relics.has("phenix"): # the tear breaks first
		G.relics.phenix -= 1
		if G.relics.phenix <= 0:
			G.relics.erase("phenix")
	else:
		G.revived += 1
	G.compute_stats(slot)
	hp = G.stats.max_hp
	invincible = 2.5
	arsenal.nova(12.0, 6.0)
	Sfx.play("jackpot")


## Healing on kill is capped per second, or a big wave would make the player immortal.
func on_kills(n: int) -> void:
	if not alive:
		return
	_frenzy = 3.0
	arsenal.on_kills(n)
	var heal: float = minf(G.stats.max_hp * G.stats.leech / 100.0 * n / 10.0 * (3.0 if arsenal.on("ouragan") and G.flags.has("ouragan_sang") else 1.0) * (1.0 + G.stats.lowleech / 100.0 if hp < G.stats.max_hp * 0.5 else 1.0), _leech)
	_leech -= heal
	if G.stats.wisp > 0:
		_spirits += n
		if _spirits >= 20:
			@warning_ignore("integer_division")
			arsenal.wisps(int(_spirits / 20 * G.stats.wisp))
			_spirits %= 20
	hp = minf(hp + heal, G.stats.max_hp)


## Attack speed gained by killing.
func frenzy() -> float:
	return 1.0 + (G.stats.frenzy / 100.0 if _frenzy > 0.0 else 0.0)


## Kicks the screen by `px` pixels; the shake dies out like a spring.
func jolt(px: float) -> void:
	var a := randf() * TAU
	_jolt_v = (_jolt_v + Vector2(cos(a), sin(a)) * px * 58.0).limit_length(9.0 * 58.0)


func _animate(delta: float) -> void:
	if freeze > 0.0:
		return
	# Springs run in small steps: a slow frame would make them explode.
	for i in ceili(delta * 120.0):
		var dt := minf(delta - i / 120.0, 1.0 / 120.0)
		_dive_v += (-_dive * 170.0 - _dive_v * 16.0) * dt
		_dive += _dive_v * dt
		_jolt_v += (-_jolt * 1900.0 - _jolt_v * 26.0) * dt
		_jolt += _jolt_v * dt
	cam.position = Vector3(0, HEIGHT if alive else lerpf(cam.position.y, 0.35, minf(delta * 4.0, 1.0)), 0)
	# The head follows the steps, and leans into turns and starts. The aim itself never moves.
	var sway: float = G.settings.sway
	var side := flat_forward().cross(Vector3.UP)
	var local := Vector2(vel.dot(side), vel.dot(flat_forward())) / SPEED
	_gait = lerpf(_gait, clampf(local.length(), 0.0, 1.2) if grounded and alive and dash_time <= 0.0 else 0.0, minf(delta * 7.0, 1.0))
	_lean = _lean.lerp(local.limit_length(2.2), minf(delta * 6.0, 1.0))
	cam.position.y += clampf(_dive, -0.3, 0.1) * lerpf(0.4, 1.0, sway)
	cam.position.y += (0.022 - absf(sin(bob)) * 0.055) * _gait * sway + sin(Time.get_ticks_msec() * 0.0017) * 0.006 * sway
	cam.position += side * cos(bob) * 0.03 * _gait * sway
	var px := deg_to_rad(cam.fov) / 1600.0
	var roll := (cos(bob) * 0.0045 * _gait - _lean.x * 0.014) * sway
	cam.rotation = Vector3(pitch + _jolt.y * px, yaw + _jolt.x * px, roll if alive else 0.5)
	cam.fov = lerpf(cam.fov, G.settings.fov + ((6.0 if dash_time > 0.0 else 0.0) + clampf(_lean.y, 0.0, 1.0) * 1.5) * sway, minf(delta * 9.0, 1.0))
	_blur.follow(cam, G.settings.blur * (1.8 if dash_time > 0.0 else 1.0) if active or bot else 0.0, delta)
	view.visible = alive and (active or bot)
	view.update(delta, arsenal.aiming)
