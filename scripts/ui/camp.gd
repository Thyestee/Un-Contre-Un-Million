class_name Camp
extends Control
## Between waves: merchant, chests, arsenal, soul altar and bestiary.

signal launch
signal prestige_asked
signal closed

const TABS := ["Marchand", "Coffres", "Arsenal", "Autel des âmes", "Bestiaire"]

var tab := 0
var after_run := false # opened right after a prestige: only a new run can follow

var _tabs: Array[Button] = []
var _page: Control
var _gold: Label
var _souls: Label
var _title: Label
var _go: Button
var _close: Button
var _found := []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UiKit.theme()
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.05, 0.1, 0.72)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 32)
	add_child(m)
	var v := UiKit.vbox(14)
	m.add_child(v)

	var head := UiKit.hbox(28)
	v.add_child(head)
	_title = UiKit.label("Campement", 46, UiKit.PAPER, true)
	head.add_child(_title)
	head.add_child(UiKit.spacer())
	_gold = UiKit.label("", 36, UiKit.GOLD, true)
	head.add_child(_gold)
	_souls = UiKit.label("", 36, UiKit.SOUL, true)
	head.add_child(_souls)

	var row := UiKit.hbox(8)
	v.add_child(row)
	for i in TABS.size():
		var b := UiKit.button(TABS[i], func(): _open(i), Color("5b4a78"), 24)
		b.toggle_mode = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		_tabs.append(b)
		row.add_child(b)

	var panel := PanelContainer.new()
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(panel)
	_page = MarginContainer.new()
	panel.add_child(_page)

	var foot := UiKit.hbox(14)
	v.add_child(foot)
	_close = UiKit.button("Retour au village  [Tab]", func(): closed.emit())
	foot.add_child(_close)
	foot.add_child(UiKit.spacer())
	_go = UiKit.button("", func(): launch.emit(), UiKit.GOLD, 32)
	_go.custom_minimum_size = Vector2(520, 66)
	foot.add_child(_go)
	G.changed.connect(refresh)
	visible = false


func show_camp(which := -1) -> void:
	visible = true
	_found = []
	_open(which if which >= 0 else tab)


func _open(i: int) -> void:
	tab = i
	refresh()


func refresh() -> void:
	if not visible:
		return
	_gold.text = "%s or" % G.num(G.gold)
	_souls.text = "%s âme%s" % [G.num(G.souls), "s" if G.souls > 1 else ""]
	_title.text = "Nouvelle expédition" if after_run else "Campement"
	_close.visible = not after_run
	if G.wave <= Waves.LAST:
		_go.text = "%s : %s ennemis  [Entrée]" % ["VAGUE FINALE" if G.wave == Waves.LAST else "Lancer la vague %d" % G.wave, G.num(Waves.count(G.wave))]
		_go.disabled = false
	else:
		_go.text = "Le million est vaincu ! Passez par l'autel"
		_go.disabled = true
	for k in _tabs.size():
		_tabs[k].set_pressed_no_signal(k == tab)
		_tabs[k].add_theme_stylebox_override("pressed", UiKit.box(UiKit.RED))
	UiKit.clear(_page)
	match tab:
		0: _merchant()
		1: _chests()
		2: _arsenal()
		3: _altar()
		4: _bestiary()


func _price_button(text: String, price: int, soul: bool, action: Callable) -> Button:
	var b := UiKit.button("%s  %s %s" % [text, G.num(price), ("âmes" if price > 1 else "âme") if soul else "or"], action, UiKit.SOUL.darkened(0.1) if soul else UiKit.GOLD)
	b.disabled = (G.souls if soul else G.gold) < price
	return b


func _scroll(content: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	s.add_child(content)
	return s


# --- Merchant --------------------------------------------------------------------

func _merchant() -> void:
	var v := UiKit.vbox(14)
	_page.add_child(v)
	var top := UiKit.hbox()
	v.add_child(top)
	top.add_child(UiKit.label("Reliques du jour : leurs effets durent jusqu'au prestige.", 20))
	top.add_child(UiKit.spacer())
	var rr := G.reroll_price()
	top.add_child(_price_button("Renouveler l'étal", rr, false, func():
		Sfx.play("coin" if G.reroll() else "nope")))
	var row := UiKit.hbox(12)
	v.add_child(row)
	for i in G.offers.size():
		row.add_child(_offer(i))
	v.add_child(UiKit.label("Vos reliques", 26, UiKit.PAPER, true))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	v.add_child(_scroll(flow))
	if G.relics.is_empty():
		flow.add_child(UiKit.label("Aucune pour l'instant.", 18, UiKit.MUTED))
	for id in G.relics:
		var r: Dictionary = Relics.LIST[id]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, Weapons.QUALITIES[r.q].color, 3, 8, 10))
		p.tooltip_text = "%s\n%s (par exemplaire)" % [r.name, r.text]
		var l := UiKit.label("%s %s ×%d" % [r.icon, r.name, G.relics[id]], 17)
		l.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(l)
		flow.add_child(p)


func _offer(i: int) -> Control:
	var o: Dictionary = G.offers[i]
	var r: Dictionary = Relics.LIST[o.id]
	var q: Dictionary = Weapons.QUALITIES[r.q]
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(170, 268)
	p.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2.lerp(q.color, 0.12), q.color, 4, 10, 12))
	var v := UiKit.vbox(5)
	p.add_child(v)
	for l in [UiKit.label(r.icon, 50), UiKit.label(r.name, 22, q.color, true), UiKit.label(q.name, 14, UiKit.MUTED), UiKit.label(r.text, 16)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	v.add_child(UiKit.spacer())
	if o.sold:
		var l := UiKit.label("VENDU", 26, UiKit.RED, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	else:
		v.add_child(_price_button("", G.offer_price(o.id), false, func():
			Sfx.play("coin" if G.buy_offer(i) else "nope")))
	return p


# --- Chests ----------------------------------------------------------------------

func _chests() -> void:
	var h := UiKit.hbox(18)
	_page.add_child(h)
	var list := UiKit.vbox(10)
	list.custom_minimum_size = Vector2(620, 0)
	h.add_child(list)
	list.add_child(UiKit.label("Chaque coffre contient une arme au hasard.", 20))
	for i in Weapons.CHESTS.size():
		var c: Dictionary = Weapons.CHESTS[i]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, c.color, 4, 10, 12))
		var row := UiKit.hbox(10)
		p.add_child(row)
		var info := UiKit.vbox(2)
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UiKit.label(c.name, 23, c.color.lightened(0.25), true))
		if G.wave < c.wave:
			info.add_child(UiKit.label("Disponible à partir de la vague %d" % c.wave, 15, UiKit.MUTED))
			list.add_child(p)
			continue
		info.add_child(UiKit.label("Armes de niveau %d%s" % [mini(G.wave, c.cap), " (max. %d)" % c.cap if c.cap < Waves.LAST else ""], 15, UiKit.MUTED))
		var odds := UiKit.hbox(9)
		info.add_child(odds)
		var table := Weapons.odds(G.luck(c))
		for q in table.size():
			var pc := table[q] * 100.0
			var l := UiKit.label((("%.0f %%" if pc >= 10 else "%.1f %%" if pc >= 0.1 else "%.2f %%") % pc).replace(".", ","), 14, Weapons.QUALITIES[q].color)
			l.tooltip_text = "%s : %d affixe%s" % [Weapons.QUALITIES[q].name, q + 1, "s" if q else ""]
			l.mouse_filter = MOUSE_FILTER_STOP
			odds.add_child(l)
		for n in [1, 10]:
			var b := _price_button("×%d" % n, G.chest_price(c) * n, false, func(): _gamble(i, n))
			b.size_flags_vertical = SIZE_SHRINK_CENTER
			row.add_child(b)
		list.add_child(p)
	list.add_child(UiKit.label("Améliorez ces chances à l'autel avec l'Œil du destin.", 15, UiKit.SOUL))

	var right := UiKit.vbox(10)
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(right)
	right.add_child(UiKit.label("Trouvailles", 26, UiKit.PAPER, true))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	right.add_child(_scroll(flow))
	if _found.is_empty():
		flow.add_child(UiKit.label("Ouvrez un coffre pour tenter votre chance.", 18, UiKit.MUTED))
	for w in _found:
		if w in G.weapons:
			flow.add_child(_owned_card(w))


func _gamble(chest: int, n: int) -> void:
	var found := G.gamble(chest, n)
	if found.is_empty():
		Sfx.play("nope")
		return
	found.sort_custom(func(a, b): return a.q > b.q or (a.q == b.q and Weapons.score(a) > Weapons.score(b)))
	_found = found
	Sfx.play("jackpot" if found[0].q >= 3 else "reveal", 1.0 + 0.1 * found[0].q)
	refresh()


func _owned_card(w: Dictionary) -> Control:
	var i := G.weapons.find(w)
	var v := UiKit.vbox(4)
	v.add_child(UiKit.weapon_card(w, 262))
	var row := UiKit.hbox(4)
	v.add_child(row)
	for s in 2:
		var on: bool = G.equipped[s] == i
		var b := UiKit.button("Équipée %d" % (s + 1) if on else "Main %d" % (s + 1), func(): G.equip(G.weapons.find(w), s), UiKit.GREEN.darkened(0.25) if on else Color("5b4a78"), 15)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)
	if not i in G.equipped:
		row.add_child(UiKit.button("Jeter", func():
			G.drop_weapon(G.weapons.find(w))
			G.save_game()
			refresh(), Color("7a3b3b"), 15))
	return v


# --- Arsenal ---------------------------------------------------------------------

func _arsenal() -> void:
	var h := UiKit.hbox(18)
	_page.add_child(h)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	h.add_child(_scroll(flow))
	var sorted := G.weapons.duplicate()
	sorted.sort_custom(func(a, b):
		var ea: bool = G.weapons.find(a) in G.equipped
		var eb: bool = G.weapons.find(b) in G.equipped
		return ea if ea != eb else Weapons.score(a) > Weapons.score(b))
	for w in sorted:
		flow.add_child(_owned_card(w))
	var side := UiKit.vbox(5)
	side.custom_minimum_size = Vector2(300, 0)
	h.add_child(side)
	side.add_child(UiKit.label("Caractéristiques", 26, UiKit.PAPER, true))
	side.add_child(UiKit.label("avec l'arme de la main 1", 14, UiKit.MUTED))
	G.compute_stats(0)
	var s: Dictionary = G.stats
	var w0 := G.weapon(0)
	for line in [
		["Dégâts par coup", G.num(Weapons.base_damage(w0) * s.dmg_mult)],
		["Coups par seconde", ("%.2f" % (Weapons.TYPES[w0.type].rate * s.speed_mult)).replace(".", ",")],
		["Critique", "%d %%, ×%s" % [s.crit, ("%.2f" % (1.0 + s.critd / 100.0)).replace(".", ",")]],
		["Taille des attaques", "×%s" % ("%.2f" % s.area_mult).replace(".", ",")],
		["Double frappe", "%d %%" % s.echo],
		["Vie max", G.num(s.max_hp)],
		["Régénération", ("%.1f %% / s" % s.regen).replace(".", ",")],
		["Vie par 10 tués", "%d %%" % s.leech],
		["Dégâts subis", "-%d %%" % ((1.0 - s.taken_mult) * 100.0)],
		["Déplacement", "+%d %%" % ((s.move_mult - 1.0) * 100.0)],
		["Recharge", "-%d %%" % ((1.0 - s.cdr_mult) * 100.0)],
		["Embraser / geler", "%d %% / %d %%" % [s.burn, s.frost]],
		["Foudroyer / exploser", "%d %% / %d %%" % [s.shock, s.boom]],
	]:
		var row := UiKit.hbox()
		row.add_child(UiKit.label(line[0], 16, UiKit.MUTED))
		row.add_child(UiKit.spacer())
		row.add_child(UiKit.label(line[1], 17))
		side.add_child(row)


# --- Altar -----------------------------------------------------------------------

func _altar() -> void:
	var v := UiKit.vbox(12)
	_page.add_child(v)
	var gain := Waves.souls(G.waves_done())
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color("24384a"), UiKit.SOUL, 4, 10, 16))
	var row := UiKit.hbox(16)
	p.add_child(row)
	var info := UiKit.vbox(2)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiKit.label("Prestige", 28, UiKit.SOUL, true))
	var kept := "Vos armes" if G.lvl("coffre") == 0 else "Vos armes (sauf %d)" % G.lvl("coffre")
	var txt := UiKit.label("Vague 1 : 1 âme, vague 2 : 2, vague 3 : 3... %s, votre or et vos reliques disparaissent, les âmes restent." % kept, 16)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(txt)
	var b := UiKit.button("Prestige : +%s âme%s" % [G.num(gain), "s" if gain > 1 else ""], func(): prestige_asked.emit(), UiKit.SOUL.darkened(0.1), 26)
	b.disabled = gain <= 0
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(b)
	v.add_child(p)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(_scroll(grid))
	for id in Relics.SOULS:
		var u: Dictionary = Relics.SOULS[id]
		var lvl := G.lvl(id)
		var c := PanelContainer.new()
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, UiKit.SOUL.darkened(0.4), 3, 10, 12))
		var r := UiKit.hbox(12)
		c.add_child(r)
		r.add_child(UiKit.label(u.icon, 34))
		var t := UiKit.vbox(1)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(t)
		t.add_child(UiKit.label("%s  %d / %d" % [u.name, lvl, u.max], 20, UiKit.PAPER, true))
		var d := UiKit.label(u.text, 15, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_child(d)
		if lvl >= u.max:
			r.add_child(UiKit.label("MAX", 24, UiKit.GREEN, true))
		else:
			var buy := _price_button("", Relics.soul_cost(id, lvl), true, func():
				Sfx.play("soul" if G.buy_soul(id) else "nope"))
			buy.size_flags_vertical = SIZE_SHRINK_CENTER
			r.add_child(buy)
		grid.add_child(c)


# --- Bestiary --------------------------------------------------------------------

func _bestiary() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_page.add_child(_scroll(grid))
	const COLORS := [Color("8fcb3e"), Color("5d9f6a"), Color("d99a6a"), Color("efe6c8"), Color("a9c07a")]
	for id in Bestiary.LIST.size():
		var e: Dictionary = Bestiary.LIST[id]
		var c := PanelContainer.new()
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, COLORS[e.race].darkened(0.3), 3, 8, 12))
		var v := UiKit.vbox(1)
		c.add_child(v)
		var row := UiKit.hbox()
		v.add_child(row)
		var seen: bool = G.kills_by_class[id] > 0 or G.best_wave + 1 >= e.wave
		row.add_child(UiKit.label(Bestiary.full_name(id) if seen else "%s – ???" % Bestiary.RACES[e.race], 20, COLORS[e.race], true))
		row.add_child(UiKit.spacer())
		row.add_child(UiKit.label("%s tués" % G.num(G.kills_by_class[id]) if seen else "Apparaît à la vague %d" % e.wave, 15, UiKit.MUTED))
		var d := UiKit.label(e.desc if seen else "Vous ne l'avez pas encore rencontré.", 16)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		grid.add_child(c)
