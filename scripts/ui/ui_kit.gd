class_name UiKit
## Shared look: slanted comic lettering, thick ink borders, flat colours.

const INK := Color("17121f")
const PAPER := Palette.BONE
const PANEL := Color("282235")
const PANEL_2 := Color("362e45")
const GOLD := Palette.GOLD
const SOUL := Color("7fdcf2") # Palette.CYAN, lighter
const RED := Color("e2513d") # Palette.RED, lighter
const GREEN := Color("85cc4c") # Palette.GREEN, lighter
const MUTED := Color("b8abc8")

static var _title: Font
static var _body: Font


## Slanted heavy lettering for titles and numbers.
static func title_font() -> Font:
	if _title == null:
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Impact", "Haettenschweiler", "Anton", "Arial Black", "DejaVu Sans"])
		base.font_weight = 700
		var f := FontVariation.new()
		f.base_font = base
		f.variation_transform = Transform2D(Vector2(1, 0.0), Vector2(0.14, 1), Vector2.ZERO)
		f.spacing_glyph = 1
		f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1} # figures of equal width
		_title = f
	return _title


static func body_font() -> Font:
	if _body == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Trebuchet MS", "Verdana", "DejaVu Sans"])
		f.font_weight = 600
		_body = f
	return _body


static func box(color: Color, border := INK, width := 4, radius := 10, margin := 14) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	b.content_margin_left = margin
	b.content_margin_right = margin
	b.content_margin_top = margin * 0.6
	b.content_margin_bottom = margin * 0.6
	return b


## A card in the colour of a quality; `hot` when pointed at.
static func card(color: Color, hot := false) -> StyleBoxFlat:
	var b := box(PANEL.lerp(color, 0.16 if hot else 0.07), color if hot else color.darkened(0.25), 3, 14, 18)
	b.shadow_color = Color(color, 0.35 if hot else 0.0)
	b.shadow_size = 14
	return b


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 18
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, box(Color("5b4a78")))
		t.set_stylebox("hover", c, box(Color("7a63a3")))
		t.set_stylebox("pressed", c, box(Color("453761")))
		t.set_stylebox("disabled", c, box(Color("35303d")))
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
		t.set_color("font_color", c, PAPER)
		t.set_color("font_hover_color", c, Color.WHITE)
		t.set_color("font_pressed_color", c, PAPER)
		t.set_color("font_disabled_color", c, Color("7d7588"))
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(s, "CheckBox", StyleBoxEmpty.new())
	t.set_color("font_color", "Label", PAPER)
	var tip := box(INK, GOLD, 2, 6, 10)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", PAPER)
	var track := box(INK, INK, 0, 6, 0)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(GOLD, GOLD, 0, 6, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, GOLD, 0, 6, 0))
	return t


static func label(text: String, size := 18, color := PAPER, title := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if title:
		l.add_theme_font_override("font", title_font())
		l.add_theme_constant_override("outline_size", maxi(6, int(size * 0.28)))
		l.add_theme_color_override("font_outline_color", INK)
	return l


static func button(text: String, action: Callable, color := Color("5b4a78"), size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	if size >= 24:
		b.add_theme_font_override("font", title_font())
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.18)))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.2)))
	if color.get_luminance() > 0.45:
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, INK)
	b.pressed.connect(func():
		Sfx.play("click")
		action.call())
	return b


## Thin progress bar.
static func meter(value: float, color: Color, height := 8.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.step = 0.0
	p.value = value
	p.custom_minimum_size = Vector2(0, height)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := box(INK, INK, 0, int(height / 2), 0)
	var fill := box(color, color, 0, int(height / 2), 0)
	p.add_theme_stylebox_override("background", back)
	p.add_theme_stylebox_override("fill", fill)
	return p


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hbox(gap := 10) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func vbox(gap := 10) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


## A weapon card, in the colours of its quality.
static func weapon_card(w: Dictionary, width := 250.0) -> PanelContainer:
	var q: Dictionary = Weapons.QUALITIES[w.q]
	var t: Dictionary = Weapons.TYPES[w.type]
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 0)
	p.add_theme_stylebox_override("panel", box(PANEL_2.lerp(q.color, 0.12), q.color, 4, 10, 12))
	var v := vbox(3)
	p.add_child(v)
	var name_ := label(w.name, 21, q.color, true)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name_)
	var now := Weapons.level(w)
	var row := hbox(8)
	v.add_child(row)
	row.add_child(label("NIV. %d" % now, 20, GOLD, true))
	row.add_child(label(q.name + (" · niv. %d plus tard" % w.ilvl if now < w.ilvl else ""), 14, MUTED))
	if now < w.ilvl:
		row.tooltip_text = "Une arme n'a jamais plus de %d niveaux d'avance sur la vague : celle-ci retrouvera les siens." % Weapons.AHEAD
		row.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(label("%s dégâts / s" % G.short(Weapons.dps(w)), 19))
	var hands := "  ·  une main" if w.type in Weapons.ONE_HAND else ""
	v.add_child(label("%s par coup, ×%s / s%s" % [G.short(Weapons.base_damage(w) * t.get("shots", 1)), str(t.rate).replace(".", ","), hands], 14, MUTED))
	var d := label(t.desc + ".", 13, MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	if t.get("guard", false):
		v.add_child(label("-%d %% dégâts subis, soigne en tuant" % roundi((1.0 - Weapons.GUARD) * 100.0), 13, GREEN))
	for a in w.affixes:
		var line := label("◆ " + Weapons.affix_text(w, a), 14, q.color.lightened(0.45))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(line)
	if w.power != "":
		var pw := label("★ " + Weapons.POWERS[w.power].text, 15, GOLD)
		pw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(pw)
	return p
