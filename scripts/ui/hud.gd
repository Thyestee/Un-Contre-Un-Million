class_name Hud
extends Control
## In-game overlay, drawn by hand in one pass.

var player: Player
var horde: Horde
var arsenal: Arsenal
var in_wave := false
var hint := ""

var _pops := [] # floating damage: [world pos, text, color, size, age, drift]
var _banner := ""
var _banner_sub := ""
var _banner_t := 0.0
var _streak := 0
var _streak_t := 0.0
var _hitmark := 0.0
var _shown_gold := 0.0
var _hp_ghost := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	horde.enemy_hit.connect(func(pos, dmg, crit):
		_hitmark = 0.12
		if _pops.size() < 70:
			_pops.append([pos, G.short(maxf(dmg, 1.0)), Color("ffd23e") if crit else Color.WHITE, 34 if crit else 22, 0.0, randf_range(-40, 40)]))
	horde.killed.connect(func(n):
		_streak += n
		_streak_t = 1.6)


func banner(text: String, sub := "", time := 3.0) -> void:
	_banner = text
	_banner_sub = sub
	_banner_t = time


func _process(delta: float) -> void:
	_banner_t -= delta
	_streak_t -= delta
	_hitmark -= delta
	if _streak_t <= 0.0:
		_streak = 0
	_shown_gold = lerpf(_shown_gold, G.gold, minf(delta * 10.0, 1.0))
	if absf(_shown_gold - G.gold) < 1.0:
		_shown_gold = G.gold
	_hp_ghost = move_toward(_hp_ghost, player.hp / G.stats.max_hp, delta * 0.5)
	for i in range(_pops.size() - 1, -1, -1):
		_pops[i][4] += delta
		if _pops[i][4] > 0.75:
			_pops.remove_at(i)
	queue_redraw()


func _text(p: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, title := true) -> void:
	var f := UiKit.title_font() if title else UiKit.body_font()
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		p.x -= w * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, int(size * 0.3)), Color(UiKit.INK, color.a))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _bar(r: Rect2, k: float, color: Color, ghost := 0.0) -> void:
	var skew := r.size.y * 0.35
	var quad := func(x0: float, x1: float, grow: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x0 + skew - grow, r.position.y - grow), Vector2(x1 + skew + grow, r.position.y - grow), Vector2(x1 + grow, r.end.y + grow), Vector2(x0 - grow, r.end.y + grow)])
	draw_colored_polygon(quad.call(r.position.x, r.end.x, 5.0), UiKit.INK)
	draw_colored_polygon(quad.call(r.position.x, r.end.x, 0.0), Color("4a3f57"))
	if ghost > k + 0.002:
		draw_colored_polygon(quad.call(r.position.x, r.position.x + r.size.x * clampf(ghost, 0, 1), 0.0), Color("fff0d0"))
	if k > 0.002:
		draw_colored_polygon(quad.call(r.position.x, r.position.x + r.size.x * clampf(k, 0, 1), 0.0), color)
		var top := Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y * 0.3))
		draw_colored_polygon(PackedVector2Array([top.position + Vector2(skew, 0), Vector2(top.end.x + skew, top.position.y), Vector2(top.end.x + skew * 0.7, top.end.y), Vector2(top.position.x + skew * 0.7, top.end.y)]), color.lightened(0.35))


func _draw() -> void:
	var s := size
	var c := s * 0.5
	if player.hurt_flash > 0.0 or player.poison > 0.0:
		var col := Color(UiKit.RED, player.hurt_flash * 0.45) if player.hurt_flash > 0.0 else Color(0.5, 0.9, 0.1, 0.25)
		for e in 4: # stepped frame, comic style
			var m := 14.0 + e * 16.0
			draw_rect(Rect2(Vector2.ZERO, s).grow(-m * 0.5), Color(col, col.a * (1.0 - e * 0.22)), false, m)

	for p in _pops:
		if player.cam.is_position_behind(p[0]):
			continue
		var q := player.cam.unproject_position(p[0])
		var k: float = p[4] / 0.75
		var sz := int(p[3] * (1.5 - 0.5 * minf(k * 6.0, 1.0)))
		_text(q + Vector2(p[5] * k, -70.0 * k), p[1], sz, Color(p[2], 1.0 - k * k), HORIZONTAL_ALIGNMENT_CENTER)

	# Crosshair
	if player.alive:
		for i in 4:
			var d := Vector2.from_angle(PI / 2.0 * i)
			draw_line(c + d * 7, c + d * 17, UiKit.INK, 6.0)
			draw_line(c + d * 8, c + d * 16, Color.WHITE, 2.5)
			if _hitmark > 0.0:
				var e := Vector2.from_angle(PI / 2.0 * i + PI / 4.0)
				draw_line(c + e * 12, c + e * 24, UiKit.INK, 6.0)
				draw_line(c + e * 13, c + e * 23, UiKit.GOLD, 3.0)

	# Health, dashes
	var hp_rect := Rect2(34, s.y - 78, 380, 34)
	_bar(hp_rect, player.hp / G.stats.max_hp, UiKit.RED if player.poison <= 0.0 else Color("8fc92e"), _hp_ghost)
	_text(hp_rect.position + Vector2(204, 27), "%s / %s" % [G.num(ceilf(player.hp)), G.num(ceilf(G.stats.max_hp))], 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	for i in int(G.stats.dash):
		_bar(Rect2(40 + i * 62, s.y - 104, 50, 11), clampf(player.dashes - i, 0, 1), Color("6fd0ff"))

	# Money
	_text(Vector2(34, 56), "%s or" % G.num(_shown_gold), 38, UiKit.GOLD)
	_text(Vector2(34, 92), "%s âme%s" % [G.num(G.souls), "s" if G.souls > 1 else ""], 24, UiKit.SOUL)

	# Wave progress
	if in_wave:
		var left := maxi(horde.total - horde.total_killed, 0)
		_text(Vector2(c.x, 46), "VAGUE %d / %d" % [G.wave, Waves.LAST], 34, UiKit.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		_bar(Rect2(c.x - 260, 60, 520, 20), float(horde.total_killed) / maxf(horde.total, 1), Color("ff9a1f"))
		_text(Vector2(c.x, 108), "%s ennemis restants" % G.num(left), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		if horde.near_dist < 1e6 and (left < 30 or horde.near_dist > 25.0):
			_arrow(c)
	elif hint != "":
		_text(Vector2(c.x, s.y - 170), hint, 26, UiKit.PAPER, HORIZONTAL_ALIGNMENT_CENTER)

	_weapons(s)

	if _streak >= 5:
		var k := clampf(_streak_t, 0.0, 1.0)
		var big := 30 + mini(int(log(_streak) * 7.0), 60)
		_text(Vector2(s.x - 40, 150 + big), "× %s" % G.num(_streak), big, Color(UiKit.GOLD.lerp(UiKit.RED, clampf(_streak / 2000.0, 0, 1)), k), HORIZONTAL_ALIGNMENT_RIGHT)
	if _banner_t > 0.0:
		var a := minf(_banner_t, 1.0)
		_text(c + Vector2(0, -170), _banner, 72, Color(UiKit.PAPER, a), HORIZONTAL_ALIGNMENT_CENTER)
		_text(c + Vector2(0, -122), _banner_sub, 28, Color(UiKit.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER)
	if G.args.has("fps"):
		_text(Vector2(34, 130), "%d i/s  %d ennemis présents" % [Engine.get_frames_per_second(), horde.alive], 20, UiKit.GREEN)


## Points at the closest enemy when few are left or when they are far away.
func _arrow(c: Vector2) -> void:
	var local := player.cam.global_basis.inverse() * horde.near_dir
	var a := atan2(local.x, -local.z)
	if absf(a) < 0.35:
		return
	var d := Vector2(sin(a), -cos(a))
	var p := c + d * 150.0
	var n := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([p + d * 30, p + n * 21 - d * 11, p - n * 21 - d * 11]), UiKit.INK)
	draw_colored_polygon(PackedVector2Array([p + d * 20, p + n * 13 - d * 6, p - n * 13 - d * 6]), UiKit.RED)


func _weapons(s: Vector2) -> void:
	for i in 2:
		var w := G.weapon(i)
		if w.is_empty():
			continue
		var on := i == player.slot
		var q: Dictionary = Weapons.QUALITIES[w.q]
		var h := 74.0 if on else 44.0
		var y := s.y - 118.0 if on else s.y - 176.0
		var r := Rect2(s.x - (372 if on else 300), y, 340 if on else 268, h)
		draw_style_box(UiKit.box(Color(UiKit.PANEL, 0.92), q.color if on else UiKit.INK, 4, 8), r)
		_text(r.position + Vector2(14, 31), w.name, 23 if on else 18, q.color)
		if on:
			var t: Dictionary = Weapons.TYPES[w.type]
			var k := arsenal.special_ratio()
			_bar(Rect2(r.position + Vector2(14, 47), Vector2(300, 14)), 1.0 - k, UiKit.GOLD if k <= 0.0 else Color("8a7a55"))
			_text(r.position + Vector2(164, 62), t.special if k <= 0.0 else "%.1f s" % arsenal.special_cd[player.slot], 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
