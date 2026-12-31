class_name Camp
extends Control
## Between waves: merchant, chests, arsenal, soul altar and bestiary.

signal launch
signal prestige_asked
signal closed

const TABS := ["Marchand", "Coffres", "Arsenal", "Maîtrises", "Autel des âmes", "Bestiaire"]
const MASTERIES := 3
const ALTAR := 4

var tab := 0
var purse := 0 # gold paid for the wave just finished
var after_run := false # opened right after a prestige: only a new run can follow

var _tabs: Array[Button] = []
var _page: Control
var _gold: Label
var _souls: Label
var _title: Label
var _go: Button
var _close: Button
var _found := []
var _mastery := ""
var _altar_branch := "puissance"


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
	_close = UiKit.button("Se promener  [Tab]", func(): closed.emit())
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
	if after_run:
		purse = 0
	_mastery = G.kind(0)
	_open(which if which >= 0 else tab)


func _open(i: int) -> void:
	tab = i
	refresh()


func refresh() -> void:
	if not visible:
		return
	_gold.text = "%s or" % G.num(G.gold)
	_souls.text = "%s âme%s" % [G.num(G.souls), "s" if G.souls > 1 else ""]
	_title.text = "Nouvelle expédition" if after_run else Arena.PLACES[Waves.place(G.wave, G.run_seed)].name
	_close.visible = not after_run
	if G.wave <= Waves.LAST:
		_go.text = "%s : %s ennemis  [Entrée]" % ["VAGUE FINALE" if G.wave == Waves.LAST else "Lancer la vague %d" % G.wave, G.num(Waves.count(G.wave))]
		_go.disabled = false
	else:
		_go.text = "Le million est vaincu ! Passez par l'autel"
		_go.disabled = true
	var ready := Talents.TREES.keys().filter(func(t): return G.talent_points(t) > 0).size()
	_tabs[3].text = TABS[3] + ("  +%d" % ready if ready > 0 else "")
	for k in _tabs.size():
		_tabs[k].set_pressed_no_signal(k == tab)
		_tabs[k].add_theme_stylebox_override("pressed", UiKit.box(UiKit.RED))
	UiKit.clear(_page)
	match tab:
		0: _merchant()
		1: _chests()
		2: _arsenal()
		3: _masteries()
		4: _altar()
		5: _bestiary()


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
	if purse > 0:
		top.add_child(UiKit.label("    Prime de vague : +%s or" % G.num(purse), 20, UiKit.GOLD))
	top.add_child(UiKit.spacer())
	var rr := G.reroll_price()
	top.add_child(_price_button("Renouveler l'étal", rr, false, func():
		Sfx.play("coin" if G.reroll() else "nope")))
	var row := UiKit.hbox(12)
	v.add_child(row)
	for i in G.offers.size():
		row.add_child(_offer(i))
	v.add_child(UiKit.label("Vos reliques et vos perks", 26, UiKit.PAPER, true))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	v.add_child(_scroll(flow))
	var begun := Perks.themes(G.perks)
	for id in begun:
		var th: Dictionary = Perks.THEMES[id]
		flow.add_child(_chip("%s %s %d/%d" % [th.icon, th.name, begun[id], 3 if begun[id] < 3 else 6], "À 3 perks : %s\nÀ 6 perks : %s" % [Stats.describe(th.three), Stats.describe(th.six)], th.color if begun[id] >= 3 else UiKit.MUTED.darkened(0.3)))
	for id in G.perks:
		var k: Dictionary = Perks.LIST[id]
		var best := 0
		var copies := []
		for q in Perks.QUALITIES.size():
			if G.perks[id][q] > 0:
				best = q
				copies.append("%d × %s" % [G.perks[id][q], Perks.QUALITIES[q].name.to_lower()])
		var tip := "Perk %s : %s" % [Perks.THEMES[k.theme].name, Stats.describe(Perks.total(G.perks, id))]
		flow.add_child(_chip("%s %s ×%d" % [k.icon, k.name, Perks.count(G.perks, id)], tip + ("\n" + ", ".join(copies) if Perks.stacks(id) else ""), Perks.QUALITIES[best].color))
	if G.relics.is_empty() and G.perks.is_empty():
		flow.add_child(UiKit.label("Aucune pour l'instant.", 18, UiKit.MUTED))
	for id in G.relics:
		var r: Dictionary = Relics.LIST[id]
		flow.add_child(_chip("%s %s ×%d" % [r.icon, r.name, G.relics[id]], "%s\n%s (par exemplaire)" % [r.name, Stats.describe(r.stats)], Weapons.QUALITIES[r.q].color))


func _chip(text: String, tip: String, color: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, color, 2, 8, 10))
	p.tooltip_text = tip
	var l := UiKit.label(text, 16)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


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
	for l in [UiKit.label(r.icon, 50), UiKit.label(r.name, 22, q.color, true), UiKit.label(q.name, 14, UiKit.MUTED), UiKit.label(Stats.describe(r.stats), 16)]:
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
	list.add_child(UiKit.label("L'Œil du destin, à l'autel, améliore les chances de tous les coffres.", 15, UiKit.SOUL))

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
	v.add_child(UiKit.weapon_card(w, 282))
	var row := UiKit.hbox(4)
	v.add_child(row)
	for s in 3 if G.one_handed(i) else 2:
		var on: bool = (G.equipped[s] if s < 2 else G.offhand) == i
		var b := UiKit.button(["Arme 1", "Arme 2", "2ᵉ main"][s], func(): G.equip(G.weapons.find(w), s), UiKit.GREEN.darkened(0.25) if on else Color("5b4a78"), 15)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		if s == 2:
			b.tooltip_text = "Tenue dans l'autre main avec l'arme 1 : les deux frappent tour à tour."
			b.disabled = not G.one_handed(G.equipped[0]) or (G.equipped[0] == i and G.offhand < 0)
			if not G.one_handed(G.equipped[0]):
				b.tooltip_text = "L'arme 1 doit être une épée, une hache ou un marteau."
		row.add_child(b)
	if not i in G.equipped and i != G.offhand:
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
		var ia := G.weapons.find(a)
		var ib := G.weapons.find(b)
		var ea: bool = ia in G.equipped or ia == G.offhand
		var eb: bool = ib in G.equipped or ib == G.offhand
		return ea if ea != eb else Weapons.score(a) > Weapons.score(b))
	for w in sorted:
		flow.add_child(_owned_card(w))
	var side := UiKit.vbox(5)
	side.custom_minimum_size = Vector2(300, 0)
	h.add_child(side)
	side.add_child(UiKit.label("Caractéristiques", 26, UiKit.PAPER, true))
	side.add_child(UiKit.label("avec deux armes en main" if G.dual(0) else "avec l'arme 1", 14, UiKit.MUTED))
	G.compute_stats(0)
	var s: Dictionary = G.stats
	var w0 := G.weapon(0)
	var pace: float = Weapons.TYPES[w0.type].rate
	if G.dual(0):
		pace = (pace + Weapons.TYPES[G.off(0).type].rate) * 0.5 * Weapons.PAIR_RATE
	for line in [
		["Dégâts par coup", G.short(s.blow) if not G.dual(0) else "%s / %s" % [G.short(s.blows[0]), G.short(s.blows[1])]],
		["  arme + dégâts fixes", "%s + %s" % [G.short(s.base), G.short(s.fixed)]],
		["  bonus en %", "+%d %%" % ((s.dmg_mult - 1.0) * 100.0)],
		["Coups par seconde", ("%.2f" % (pace * s.speed_mult)).replace(".", ",")],
		["Critique", "%d %%, ×%s" % [s.crit, ("%.2f" % (1.0 + s.critd / 100.0)).replace(".", ",")]],
		["Supercritique", "%d %%, ×%s" % [s.overcrit, ("%.2f" % pow(1.0 + s.critd / 100.0, 2.0)).replace(".", ",")]],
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
		["Chance (perks)", "+%d %%" % s.chance],
	]:
		var row := UiKit.hbox()
		row.add_child(UiKit.label(line[0], 16, UiKit.MUTED))
		row.add_child(UiKit.spacer())
		row.add_child(UiKit.label(line[1], 17))
		side.add_child(row)


# --- Masteries -------------------------------------------------------------------

func _masteries() -> void:
	var h := UiKit.hbox(18)
	_page.add_child(h)
	var list := UiKit.vbox(5)
	list.custom_minimum_size = Vector2(270, 0)
	h.add_child(list)
	for type in Talents.TREES:
		var on: bool = type == _mastery
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 53)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box(UiKit.PANEL_2 if not on else UiKit.PANEL_2.lerp(UiKit.GOLD, 0.2), UiKit.GOLD if on else UiKit.INK, 3, 10, 12))
		var v := UiKit.vbox(3)
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 9)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(v)
		var row := UiKit.hbox(6)
		row.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(row)
		row.add_child(UiKit.label(Talents.label(type), 17, UiKit.GOLD if on else UiKit.PAPER))
		row.add_child(UiKit.spacer())
		var pts := G.talent_points(type)
		if pts > 0:
			row.add_child(UiKit.label("+%d" % pts, 17, UiKit.GREEN))
		row.add_child(UiKit.label("niv. %d" % G.mastery_level(type), 15, UiKit.MUTED))
		v.add_child(UiKit.meter(Talents.progress(int(G.mastery.get(type, 0))), UiKit.GOLD, 6))
		b.pressed.connect(func():
			_mastery = type
			Sfx.play("click")
			refresh())
		list.add_child(b)

	var side := UiKit.vbox(10)
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(side)
	var kills := int(G.mastery.get(_mastery, 0))
	var level := G.mastery_level(_mastery)
	var tree: Array = G.talents.get(_mastery, Talents.blank())
	var points := G.talent_points(_mastery)
	side.add_theme_constant_override("separation", 5)
	var top := UiKit.hbox(14)
	side.add_child(top)
	top.add_child(UiKit.label("%s, maîtrise %d / %d" % [Talents.label(_mastery), level, Talents.MAX_LEVEL], 27, UiKit.PAPER, true))
	top.add_child(UiKit.label("%d point%s à placer" % [points, "s" if points > 1 else ""], 20, UiKit.GREEN if points > 0 else UiKit.MUTED))
	top.add_child(UiKit.spacer())
	if Talents.spent(tree) > 0:
		top.add_child(UiKit.button("Tout reprendre", func(): G.forget(_mastery), Color("7a3b3b"), 15))
	var how := "Tuez en tenant une épée, une hache ou un marteau dans chaque main (Arsenal, « 2ᵉ main »)." if _mastery == Talents.PAIR else "Tuez avec ce type d'arme."
	side.add_child(UiKit.label("%s Un point par niveau, conservé après le prestige.  %s ennemis tués." % [how, G.num(kills)], 14, UiKit.MUTED))
	var known := Talents.learned(_mastery, tree)
	if G.swapped.get(_mastery, false):
		known.reverse()
	var keys := UiKit.hbox(12)
	side.add_child(keys)
	keys.add_child(UiKit.label("Techniques %d / %d" % [known.size(), Techniques.MAX], 17, UiKit.SOUL if not known.is_empty() else UiKit.MUTED))
	for i in known.size():
		keys.add_child(UiKit.label("%s : %s" % [["Clic droit", Menu._key(KEY_E)][i], Techniques.LIST[known[i]].name], 17))
	if known.is_empty():
		keys.add_child(UiKit.label("Le premier point d'une voie apprend sa technique. Deux voies au plus.", 15, UiKit.MUTED))
	elif known.size() == 2:
		keys.add_child(UiKit.button("Échanger", func(): G.swap_techs(_mastery), Color("5b4a78"), 13))
	var row := UiKit.hbox(12)
	side.add_child(_scroll(row))
	for b in 3:
		row.add_child(_branch(tree, b, points))


func _branch(tree: Array, b: int, points: int) -> Control:
	const COLORS := [Palette.RED, Palette.GOLD, Palette.CYAN]
	var branch: Dictionary = Talents.TREES[_mastery][b]
	var color: Color = COLORS[b]
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(250, 0)
	p.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL.lerp(color, 0.06), color.darkened(0.35), 3, 12, 12))
	var v := UiKit.vbox(3)
	p.add_child(v)
	var head := UiKit.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiKit.label(branch.icon, 20))
	head.add_child(UiKit.label(branch.name, 23, color.lightened(0.2), true))
	v.add_child(head)
	for n in Talents.NODES:
		var node: Array = branch.nodes[n]
		var rank: int = tree[b][n]
		var open := Talents.open(tree, b, n)
		var full: bool = rank >= node[1]
		var can := open and not full and points > 0
		if n > 0:
			var link := ColorRect.new()
			link.color = color if open else Color("4a4358")
			link.custom_minimum_size = Vector2(4, 2)
			link.size_flags_horizontal = SIZE_SHRINK_CENTER
			v.add_child(link)
		var btn := Button.new()
		btn.focus_mode = FOCUS_NONE
		btn.disabled = not can
		btn.custom_minimum_size = Vector2(0, 64 if node[1] == 1 else 45)
		var fill := UiKit.PANEL_2.lerp(color, 0.32 if full else 0.16 if rank > 0 else 0.0)
		var edge := UiKit.GOLD if full else color if rank > 0 or can else UiKit.INK
		for state in ["normal", "disabled", "pressed"]:
			btn.add_theme_stylebox_override(state, UiKit.box(fill, edge, 3, 10, 10))
		btn.add_theme_stylebox_override("hover", UiKit.box(fill.lightened(0.12), UiKit.PAPER, 3, 10, 10))
		var box := UiKit.vbox(0)
		box.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
		box.offset_top = 3
		box.mouse_filter = MOUSE_FILTER_IGNORE
		btn.add_child(box)
		var line := UiKit.hbox(4)
		line.mouse_filter = MOUSE_FILTER_IGNORE
		box.add_child(line)
		line.add_child(UiKit.label(("⚔ " if n == 0 else "★ " if node[1] == 1 else "") + Talents.node_name(_mastery, b, n), 16, UiKit.PAPER if open else UiKit.MUTED))
		line.add_child(UiKit.spacer())
		line.add_child(UiKit.label("%d / %d" % [rank, node[1]], 16, UiKit.GOLD if full else UiKit.PAPER if open else UiKit.MUTED))
		var d_tip := ""
		var text := Talents.node_text(_mastery, b, n)
		if n == 0:
			text += ".  %s s de recharge." % str(Techniques.LIST[node[3]].cd).trim_suffix(".0")
			if not open:
				text = "Deux techniques au plus par arme : cette voie reste fermée."
		elif not open:
			d_tip = text
			text = "Apprenez d'abord la technique" if tree[b][0] == 0 else "%d points dans cette voie" % Talents.NEED[n]
			if n % 2 == 0: # what it does matters for the choice
				text = "(%s)  %s" % [text, d_tip]
		var d := UiKit.label(text, 13, UiKit.MUTED if not open else UiKit.PAPER.darkened(0.12))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_constant_override("line_spacing", 0)
		box.add_child(d)
		btn.pressed.connect(func(): Sfx.play("reveal" if G.learn(_mastery, b, n) else "nope"))
		v.add_child(btn)
	return p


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
	var txt := UiKit.label("Vague 1 : 1 âme, vague 2 : 2, vague 3 : 3... %s, votre or, vos reliques, votre niveau et vos perks disparaissent. Âmes, autel, maîtrises et jalons restent, et vous choisissez une bénédiction." % kept, 16)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(txt)
	var b := UiKit.button("Prestige : +%s âme%s" % [G.num(gain), "s" if gain > 1 else ""], func(): prestige_asked.emit(), UiKit.SOUL.darkened(0.1), 26)
	b.disabled = gain <= 0
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(b)
	v.add_child(p)
	var tabs := UiKit.hbox(6)
	v.add_child(tabs)
	for id in Relics.BRANCHES.keys() + ["gloire"]:
		var br: Dictionary = Relics.BRANCHES.get(id, {name = "Jalons et bénédictions", icon = "🏆", color = UiKit.GOLD})
		var on: bool = id == _altar_branch
		var t := UiKit.button("%s  %s" % [br.icon, br.name], func():
			_altar_branch = id
			refresh(), br.color.darkened(0.15) if on else br.color.darkened(0.62), 19)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(t)
	if _altar_branch == "gloire":
		v.add_child(_scroll(_glory()))
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(_scroll(grid))
	for id in Relics.SOULS:
		var u: Dictionary = Relics.SOULS[id]
		if u.branch != _altar_branch:
			continue
		var tint: Color = Relics.BRANCHES[u.branch].color
		var lvl := G.lvl(id)
		var c := PanelContainer.new()
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, tint.darkened(0.35), 3, 10, 12))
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


## Milestones reached and blessings received.
func _glory() -> Control:
	var h := UiKit.hbox(18)
	var left := UiKit.vbox(6)
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(left)
	left.add_child(UiKit.label("Jalons : récompenses de votre meilleure vague (%d)" % G.best_wave, 22, UiKit.GOLD, true))
	for m in Relics.MILESTONES:
		var done: bool = G.best_wave >= m[0]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, UiKit.GOLD.darkened(0.2) if done else UiKit.INK, 3, 8, 8))
		var row := UiKit.hbox(12)
		p.add_child(row)
		row.add_child(UiKit.label("✔" if done else "Vague %d" % m[0], 17, UiKit.GREEN if done else UiKit.MUTED))
		row.add_child(UiKit.label(m[1], 18, UiKit.PAPER if done else UiKit.MUTED, true))
		row.add_child(UiKit.spacer())
		row.add_child(UiKit.label(Stats.describe(m[2]), 16, UiKit.PAPER if done else UiKit.MUTED))
		left.add_child(p)
	var right := UiKit.vbox(6)
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(right)
	right.add_child(UiKit.label("Bénédictions reçues", 22, UiKit.SOUL, true))
	if G.blessings.is_empty():
		right.add_child(UiKit.label("Chaque prestige en propose trois : plus vous êtes allé loin, plus elles sont fortes.", 16, UiKit.MUTED))
	for id in G.blessings:
		var info: Dictionary = Relics.BLESSINGS[id]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_2, UiKit.SOUL.darkened(0.4), 3, 8, 8))
		var row := UiKit.hbox(12)
		p.add_child(row)
		row.add_child(UiKit.label("%s  %s" % [info.icon, info.name], 18, UiKit.PAPER, true))
		row.add_child(UiKit.spacer())
		row.add_child(UiKit.label(Relics.blessing_text(id, G.blessings[id]), 16))
		right.add_child(p)
	return h


# --- Bestiary --------------------------------------------------------------------

func _bestiary() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_page.add_child(_scroll(grid))
	const COLORS := [Palette.GREEN, Palette.MOSS, Palette.FLESH, Palette.BONE, Palette.STONE]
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
