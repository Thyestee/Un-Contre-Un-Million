class_name Hud
extends Control
## In-game overlay, drawn by hand in one pass.

const TINTS := [UiKit.SOUL, UiKit.GOLD]
const POP := 0.6 # seconds a damage number lives

var player: Player
var horde: Horde
var arsenal: Arsenal
var in_wave := false
var hint := ""

var _pops := [] # floating damage: [world pos, text, colour, size, age, drift]
var _banner := ""
var _banner_sub := ""
var _banner_t := 0.0
var _streak := 0
var _streak_t := 0.0
var _hitmark := 0.0
var _shown_gold := 0.0
var _hp_ghost := 1.0
var _xp := 0.0
var _cd_was := [0.0, 0.0] # techniques: share still to recharge, one frame ago
var _ready_t := [0.0, 0.0] # flash of the ring when one is back
var _note := ""
var _note_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	horde.enemy_hit.connect(func(pos, dmg, crit, _cls):
		_hitmark = 0.12
		if _pops.size() < 70:
			_pops.append([pos + Vector3(0, randf_range(-0.2, 0.6), 0), G.short(maxf(dmg, 1.0)) + ("!" if crit > 1 else ""), [Color.WHITE, UiKit.GOLD.lightened(0.2), Color("ff6a3c")][crit], [26, 38, 52][crit], 0.0, randf_range(-40, 40)]))
	horde.killed.connect(func(n):
		_streak += n
		_streak_t = 1.6)


func banner(text: String, sub := "", time := 3.0) -> void:
	_banner = text
	_banner_sub = sub
	_banner_t = time


## Small line under the wave counter.
func note(text: String) -> void:
	_note = text
	_note_t = 3.5


func _process(delta: float) -> void:
	_banner_t -= delta
	_streak_t -= delta
	_note_t -= delta
	for i in 2:
		_ready_t[i] -= delta
		var cd := arsenal.special_ratio(i)
		if cd <= 0.0 and _cd_was[i] > 0.0 and in_wave:
			_ready_t[i] = 0.45
			Sfx.play("click", 1.8 + 0.3 * i, -12.0)
		_cd_was[i] = cd
	var xp := G.xp / Perks.need(G.level)
	_xp = xp if xp < _xp else lerpf(_xp, xp, minf(delta * 8.0, 1.0))
	_hitmark -= delta
	if _streak_t <= 0.0:
		_streak = 0
	_shown_gold = lerpf(_shown_gold, G.gold, minf(delta * 10.0, 1.0))
	if absf(_shown_gold - G.gold) < 1.0:
		_shown_gold = G.gold
	_hp_ghost = move_toward(_hp_ghost, player.hp / G.stats.max_hp, delta * 0.5)
	for i in range(_pops.size() - 1, -1, -1):
		_pops[i][4] += delta
		if _pops[i][4] > POP:
			_pops.remove_at(i)
	queue_redraw()


## Figures all take the same width, so that counters do not wobble.
func _text(p: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, title := true) -> void:
	var f := UiKit.title_font() if title else UiKit.body_font()
	var digit := f.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var runs := [] # [text, x, width]: digits one by one, the rest in one piece
	var x := 0.0
	var word := ""
	for c in text + "\n":
		var number := c >= "0" and c <= "9"
		if number or c == "\n":
			if word != "":
				runs.append([word, x])
				x += f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
				word = ""
			if number:
				runs.append([c, x + (digit - f.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) * 0.5])
				x += digit
		else:
			word += c
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		p.x -= x * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	p = p.round()
	for r in runs:
		draw_string_outline(f, p + Vector2(r[1], 0), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, int(size * 0.22)), Color(UiKit.INK, color.a))
	for r in runs:
		draw_string(f, p + Vector2(r[1], 0), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _bar(r: Rect2, k: float, color: Color, ghost := 0.0) -> void:
	draw_rect(r.grow(2.0), Color(UiKit.INK, 0.85))
	if ghost > k + 0.002:
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ghost, 0, 1), r.size.y)), UiKit.PAPER)
	if k > 0.002:
		var w := r.size.x * clampf(k, 0, 1)
		draw_rect(Rect2(r.position, Vector2(w, r.size.y)), color)
		draw_rect(Rect2(r.position, Vector2(w, maxf(r.size.y * 0.25, 1.0))), color.lightened(0.22))


func _draw() -> void:
	var s := size
	var c := s * 0.5
	if player.hurt_flash > 0.0 or player.poison > 0.0:
		var col := Color(UiKit.RED, player.hurt_flash * 0.45) if player.hurt_flash > 0.0 else Color(UiKit.GREEN, 0.25)
		for e in 4: # stepped frame, comic style
			var m := 14.0 + e * 16.0
			draw_rect(Rect2(Vector2.ZERO, s).grow(-m * 0.5), Color(col, col.a * (1.0 - e * 0.22)), false, m)

	# Damage: rises fast then slower, shrinks, fades at the end. Scaling the canvas keeps one glyph size.
	var font := UiKit.title_font()
	for p in _pops:
		if player.cam.is_position_behind(p[0]):
			continue
		var k: float = p[4] / POP
		var out := 1.0 - (1.0 - k) * (1.0 - k)
		var q := player.cam.unproject_position(p[0]) + Vector2(p[5] * out, -78.0 * out)
		var w := font.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, p[3]).x
		draw_set_transform(q, 0.0, Vector2.ONE * lerpf(1.2, 0.6, out))
		var a := 1.0 - smoothstep(0.55, 1.0, k)
		draw_string_outline(font, Vector2(-w * 0.5, 0), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, p[3], 8, Color(UiKit.INK, a))
		draw_string(font, Vector2(-w * 0.5, 0), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, p[3], Color(p[2], a))
	draw_set_transform(Vector2.ZERO)

	# Crosshair
	if player.alive and not arsenal.aiming:
		for i in 4:
			var d := Vector2.from_angle(PI / 2.0 * i)
			draw_line(c + d * 6, c + d * 14, Color(UiKit.INK, 0.8), 4.0)
			draw_line(c + d * 7, c + d * 13, Color.WHITE, 2.0)
			if _hitmark > 0.0:
				var e := Vector2.from_angle(PI / 2.0 * i + PI / 4.0)
				draw_line(c + e * 11, c + e * 21, UiKit.INK, 5.0)
				draw_line(c + e * 12, c + e * 20, UiKit.GOLD, 2.5)

	if player.alive and in_wave:
		for i in arsenal.techs().size():
			_recharge(c, i)

	const EDGE := 36.0
	var low := s.y - EDGE
	# Bottom left: level, health, dashes
	_text(Vector2(EDGE, low - 42), "NIV. %d" % G.level, 24, UiKit.GOLD)
	for i in int(G.stats.dash):
		_bar(Rect2(EDGE + 340 - (int(G.stats.dash) - i) * 30, low - 50, 24, 5), clampf(player.dashes - i, 0, 1), UiKit.SOUL)
	_bar(Rect2(EDGE, low - 32, 334, 20), player.hp / G.stats.max_hp, UiKit.RED if player.poison <= 0.0 else UiKit.GREEN, _hp_ghost)
	_text(Vector2(EDGE + 167, low - 14), "%s / %s" % [G.num(ceilf(player.hp)), G.num(ceilf(G.stats.max_hp))], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_bar(Rect2(EDGE, low - 5, 334, 5), _xp, UiKit.GOLD)

	# Top left: money
	_text(Vector2(EDGE, 62), "%s or" % G.num(_shown_gold), 32, UiKit.GOLD)
	_text(Vector2(EDGE, 92), "%s âme%s" % [G.num(G.souls), "s" if G.souls > 1 else ""], 20, UiKit.SOUL)

	# Top: wave
	if in_wave:
		var left := maxi(horde.total - horde.total_killed, 0)
		_text(Vector2(c.x, 58), "VAGUE %d" % G.wave, 28, UiKit.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		_bar(Rect2(c.x - 200, 70, 400, 6), float(horde.total_killed) / maxf(horde.total, 1), UiKit.GOLD)
		_text(Vector2(c.x, 102), "%s restant%s" % [G.num(left), "s" if left > 1 else ""], 19, UiKit.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		if horde.near_dist < 1e6 and (left < 30 or horde.near_dist > 25.0):
			_arrow(c)
	elif hint != "":
		_text(Vector2(c.x, s.y - 170), hint, 24, UiKit.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if _note_t > 0.0:
		_text(Vector2(c.x, 134), _note, 19, Color(UiKit.GREEN.lightened(0.2), minf(_note_t, 1.0)), HORIZONTAL_ALIGNMENT_CENTER)
	if arsenal.aiming:
		var wait := arsenal.wait_for(arsenal.aimed)
		_text(c + Vector2(0, 120), "Relâchez pour frapper, clic gauche pour annuler" if wait <= 0.0 else "Prêt dans %.1f s" % wait, 20, UiKit.PAPER, HORIZONTAL_ALIGNMENT_CENTER)

	_weapons(Vector2(s.x - EDGE, low))
	if in_wave:
		_states(Vector2(c.x, s.y - 74))

	if _streak >= 5:
		var k := clampf(_streak_t, 0.0, 1.0)
		var big := 28 + mini(int(log(_streak) * 5.0), 44)
		_text(Vector2(s.x - EDGE, 40 + big), "× %s" % G.num(_streak), big, Color(UiKit.GOLD.lerp(UiKit.RED, clampf(_streak / 2000.0, 0, 1)), k), HORIZONTAL_ALIGNMENT_RIGHT)
	if _banner_t > 0.0:
		var a := minf(_banner_t, 1.0)
		_text(c + Vector2(0, -170), _banner, 72, Color(UiKit.PAPER, a), HORIZONTAL_ALIGNMENT_CENTER)
		_text(c + Vector2(0, -124), _banner_sub, 26, Color(UiKit.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER)
	if G.args.has("fps"):
		_text(Vector2(EDGE, 130), "%d i/s  %d ennemis présents" % [Engine.get_frames_per_second(), horde.alive], 20, UiKit.GREEN)


## Ring around the crosshair: fills up as a technique recharges, then flashes and fades to a thin
## line. The second technique has its own, wider and golden.
func _recharge(c: Vector2, i: int) -> void:
	var radius := 27.0 + 9.0 * i
	var tint: Color = TINTS[i]
	var k := 1.0 - arsenal.special_ratio(i)
	if k < 1.0:
		draw_arc(c, radius, 0.0, TAU, 48, Color(UiKit.INK, 0.55), 6.5, true)
		draw_arc(c, radius, 0.0, TAU, 48, Color(UiKit.PAPER, 0.18), 3.0, true)
		draw_arc(c, radius, -PI / 2.0, -PI / 2.0 + TAU * k, 48, tint.lerp(Color.WHITE, 0.15), 3.0, true)
		var left := arsenal.wait_for(i)
		if left > 0.95:
			_text(c + Vector2(-26 + 52 * i if arsenal.techs().size() > 1 else 0, 64), "%d" % ceili(left), 18, Color(tint, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
		return
	draw_arc(c, radius, 0.0, TAU, 48, Color(UiKit.INK, 0.35), 4.0, true)
	draw_arc(c, radius, 0.0, TAU, 48, Color(tint, 0.55), 1.6, true)
	if _ready_t[i] > 0.0:
		var f: float = _ready_t[i] / 0.45
		draw_arc(c, radius + (1.0 - f) * 20.0, 0.0, TAU, 48, Color(Color.WHITE.lerp(tint, 1.0 - f), f), 1.0 + 6.0 * f, true)


## Points at the closest enemy when few are left or when they are far away.
func _arrow(c: Vector2) -> void:
	var local := player.cam.global_basis.inverse() * horde.near_dir
	var a := atan2(local.x, -local.z)
	if absf(a) < 0.35:
		return
	var d := Vector2(sin(a), -cos(a))
	var p := c + d * 150.0
	var n := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([p + d * 26, p + n * 18 - d * 10, p - n * 18 - d * 10]), UiKit.INK)
	draw_colored_polygon(PackedVector2Array([p + d * 19, p + n * 12 - d * 6, p - n * 12 - d * 6]), UiKit.RED)


## Bottom centre: what the last techniques still give, and for how long.
func _states(at: Vector2) -> void:
	const SHOWN := {
		garde = ["Garde d'acier", 5.0, Palette.STEEL], rage = ["Rage sanglante", 6.0, UiKit.RED], pierre = ["Peau de pierre", 6.0, Palette.STONE],
		moulinet = ["Moulinet", 2.4, UiKit.GOLD], rafale = ["Rafale", 5.0, UiKit.GREEN], survolte = ["Survoltage", 4.0, UiKit.GOLD],
		elan = ["Élan", 3.0, UiKit.GOLD], orbite = ["Orbite de fer", 5.0, Palette.STEEL], ouragan = ["Ouragan de haches", 4.0, UiKit.RED],
	}
	var live := SHOWN.keys().filter(func(id): return arsenal.on(id))
	var x := at.x - (live.size() - 1) * 85.0
	for id in live:
		var color: Color = SHOWN[id][2].lightened(0.2)
		_text(Vector2(x, at.y), SHOWN[id][0], 18, color, HORIZONTAL_ALIGNMENT_CENTER)
		_bar(Rect2(x - 70, at.y + 9, 140, 5), arsenal.buffs[id] / SHOWN[id][1], color)
		x += 170.0


## Bottom right: weapon in hand, its techniques and the key of each; the other weapon above, dimmed.
func _weapons(corner: Vector2) -> void:
	var w := G.weapon(player.slot)
	if w.is_empty():
		return
	const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
	var y := 5.0
	var techs := arsenal.techs()
	for i in range(techs.size() - 1, -1, -1):
		var left := arsenal.wait_for(i)
		var ready := left <= 0.0
		var name_: String = Techniques.LIST[techs[i]].name
		_bar(Rect2(corner - Vector2(330, y), Vector2(330, 4)), 1.0 - arsenal.special_ratio(i), TINTS[i] if ready else UiKit.MUTED)
		_text(corner - Vector2(330, y + 9), ["Clic droit", Menu._key(KEY_E)][i], 15, UiKit.MUTED)
		_text(corner - Vector2(0, y + 9), name_ if ready else "%s  %s s" % [name_, ("%.1f" % left).replace(".", ",")], 19, UiKit.PAPER if ready else UiKit.MUTED, RIGHT)
		y += 36.0
	if techs.is_empty() and G.talent_points(G.kind(player.slot)) > 0:
		_text(corner - Vector2(0, y + 5), "Une technique à apprendre au campement", 16, UiKit.GREEN, RIGHT)
		y += 28.0
	var held := [w, G.off(player.slot)]
	for i in [1, 0]:
		if not held[i].is_empty():
			_text(corner - Vector2(0, y + 5), "%s  %d" % [held[i].name, Weapons.level(held[i])], 23 if i == 0 else 20, Weapons.QUALITIES[held[i].q].color.lightened(0.15), RIGHT)
			y += 30.0
	var other := G.weapon(1 - player.slot)
	if not other.is_empty():
		_text(corner - Vector2(0, y + 5), other.name, 16, Color(Weapons.QUALITIES[other.q].color, 0.75), RIGHT)
