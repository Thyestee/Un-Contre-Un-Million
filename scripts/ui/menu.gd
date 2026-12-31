class_name Menu
extends Control
## Title screen, pause, options, and the end-of-run screens.

signal play
signal resume
signal quit_to_title
signal quit_game
signal settings_changed
signal erased

var _box: VBoxContainer
var _dim: ColorRect
var _back := Callable()
var _picks := [] # perks on offer, for keys 1 to 3


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UiKit.theme()
	process_mode = PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_dim)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(c)
	_box = UiKit.vbox(14)
	_box.custom_minimum_size = Vector2(560, 0)
	c.add_child(_box)
	visible = false


## Escape goes back one page. Handled here because this node keeps running while the game is paused.
func _unhandled_key_input(event: InputEvent) -> void:
	if visible and _back.is_valid() and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_back.call()
	elif visible and event.pressed and not event.echo and not _picks.is_empty():
		var n: int = [KEY_1, KEY_2, KEY_3].find(event.physical_keycode)
		if n < 0:
			n = [KEY_KP_1, KEY_KP_2, KEY_KP_3].find(event.physical_keycode)
		if n >= 0 and n < _picks.size():
			get_viewport().set_input_as_handled()
			_picks[n].call()


func _page(dim: float) -> void:
	_back = Callable()
	_picks = []
	UiKit.clear(_box)
	_dim.color = Color(0.07, 0.05, 0.1, dim)
	visible = true


func _line(text: String, size: int, color := UiKit.PAPER, title := true) -> void:
	var l := UiKit.label(text, size, color, title)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)


func _button(text: String, action: Callable, color := Color("5b4a78"), size := 28) -> Button:
	var b := UiKit.button(text, action, color, size)
	b.custom_minimum_size = Vector2(0, 58)
	_box.add_child(b)
	return b


func title() -> void:
	_page(0.15)
	_line("UN CONTRE", 74, UiKit.PAPER)
	_line("UN MILLION", 122, UiKit.GOLD)
	_line("Cinquante vagues. La dernière compte 1 000 000 d'ennemis.", 21, Color.WHITE)
	var fresh := G.wave == 1 and G.prestiges == 0 and G.total_kills == 0
	_button("Commencer" if fresh else "Continuer (vague %d)" % mini(G.wave, Waves.LAST), func(): play.emit(), UiKit.GOLD, 34)
	_button("Commandes", func(): controls(title))
	_button("Options", func(): options(title))
	_button("Quitter", func(): quit_game.emit())
	if not fresh:
		_line("Record : vague %d    Prestiges : %d    Ennemis tués : %s" % [G.best_wave, G.prestiges, G.num(G.total_kills)], 20, UiKit.PAPER)


func pause() -> void:
	_page(0.6)
	_back = func(): resume.emit()
	_line("PAUSE", 80)
	_button("Reprendre", func(): resume.emit(), UiKit.GOLD, 32)
	_button("Commandes", func(): controls(pause))
	_button("Options", func(): options(pause))
	_button("Retour au titre", func(): quit_to_title.emit())
	_line("Quitter pendant une vague la fait recommencer depuis le début.", 16, UiKit.MUTED, false)


func controls(back: Callable) -> void:
	_page(0.75)
	_back = back
	_line("COMMANDES", 64)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	_box.add_child(grid)
	for r in [
		["%s %s %s %s" % [_key(KEY_W), _key(KEY_A), _key(KEY_S), _key(KEY_D)], "Se déplacer"], ["Souris", "Viser"], ["Clic gauche (maintenir)", "Attaquer"],
		["Clic droit, %s" % _key(KEY_E), "Techniques apprises (maintenir pour voir la zone au sol)"], ["Maj", "Esquive (invulnérable)"], ["Espace", "Sauter (évite les ondes de choc)"],
		["%s, molette, 1, 2" % _key(KEY_Q), "Changer d'arme"], ["Tab", "Campement, entre deux vagues"], ["Entrée", "Lancer la vague"], ["Échap", "Pause"]]:
		grid.add_child(UiKit.label(r[0], 20, UiKit.GOLD))
		grid.add_child(UiKit.label(r[1], 20))
	_button("Retour", back)


## Name of a key on the player's own keyboard layout (Z on AZERTY where QWERTY has W).
static func _key(physical: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(physical)
	return OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(physical))


func options(back: Callable) -> void:
	_page(0.75)
	_back = back
	_line("OPTIONS", 64)
	_slider("Sensibilité de la souris", "sens", 0.2, 3.0, 0.05)
	_slider("Champ de vision", "fov", 80, 125, 1)
	_slider("Balancement de la tête", "sway", 0, 1, 0.1)
	_slider("Flou de mouvement", "blur", 0, 1, 0.1)
	_slider("Volume général", "volume", 0, 1, 0.05)
	_slider("Musique", "music", 0, 1, 0.05)
	var row := UiKit.hbox()
	_box.add_child(row)
	var l := UiKit.label("Ennemis affichés à la fois", 20)
	l.custom_minimum_size = Vector2(280, 0)
	row.add_child(l)
	var o := OptionButton.new()
	o.size_flags_horizontal = SIZE_EXPAND_FILL
	for n in G.HORDE_NAMES:
		o.add_item(n)
	o.selected = G.settings.horde
	o.item_selected.connect(func(i):
		G.settings.horde = i
		settings_changed.emit())
	row.add_child(o)
	_line("Baissez ce réglage si le jeu ralentit. Il s'applique à la prochaine vague.", 15, UiKit.MUTED, false)
	var full := UiKit.button("Plein écran : %s" % ("oui" if G.settings.fullscreen else "non"), func():
		G.settings.fullscreen = not G.settings.fullscreen
		settings_changed.emit()
		options(back))
	_box.add_child(full)
	_box.add_child(UiKit.button("Réinitialiser la progression…", func(): _erase(back, false), Color("7a3b3b")))
	_button("Retour", func():
		G.save_game()
		back.call())


## Two pages of warning before everything goes.
func _erase(back: Callable, sure: bool) -> void:
	_page(0.88)
	_back = options.bind(back)
	_line("DERNIÈRE CONFIRMATION" if sure else "TOUT RECOMMENCER ?", 60, UiKit.RED)
	if sure:
		_line("Votre progression va être effacée maintenant.", 24, Color.WHITE, false)
	else:
		_line("Vous perdrez : %s âme%s, l'autel, les bénédictions, les jalons," % [G.num(G.souls), "s" if G.souls > 1 else ""], 21, Color.WHITE, false)
		_line("les maîtrises et leurs talents, le bestiaire et l'expédition en cours.", 21, Color.WHITE, false)
		_line("Vos réglages sont conservés. L'ancienne sauvegarde reste à côté, dans « sauvegarde.json.avant-reset ».", 16, UiKit.MUTED, false)
	_box.add_child(_gap(8))
	_button("Annuler", options.bind(back), UiKit.GOLD, 30)
	if sure:
		_button("Oui, effacer ma progression", func(): erased.emit(), UiKit.RED)
	else:
		_button("Continuer…", _erase.bind(back, true), Color("7a3b3b"))


func _slider(text: String, key: String, lo: float, hi: float, step: float) -> void:
	var row := UiKit.hbox()
	_box.add_child(row)
	var l := UiKit.label(text, 20)
	l.custom_minimum_size = Vector2(280, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = G.settings[key]
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v):
		G.settings[key] = v
		settings_changed.emit())
	row.add_child(s)


## A level gained during a wave: pick one perk, with the mouse or keys 1 to 3.
func level_up(choices: Array, done: Callable, again := Callable()) -> void:
	var begun := Perks.themes(G.perks)
	_page(0.62)
	_line("NIVEAU %d" % G.level, 76, UiKit.GOLD)
	_line("Choisissez un perk, valable jusqu'à la fin de l'expédition", 21, Color.WHITE, false)
	_box.add_child(_gap(6))
	var row := UiKit.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	_picks = []
	for i in choices.size():
		var id: String = choices[i].id
		var grade: int = choices[i].q
		var p: Dictionary = Perks.LIST[id]
		var alone := not Perks.stacks(id)
		var q: Dictionary = Perks.QUALITIES[-1 if alone else grade]
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 440)
		b.add_theme_stylebox_override("normal", UiKit.card(q.color))
		b.add_theme_stylebox_override("hover", UiKit.card(q.color, true))
		b.add_theme_stylebox_override("pressed", UiKit.card(q.color, true))
		var v := UiKit.vbox(7)
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 18)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(v)
		var owned := Perks.count(G.perks, id)
		var most: int = p.get("max", 0)
		var note: String = "Sans pareil" if alone else q.name + (" · effets ×%s" % str(q.mult).replace(".", ",") if grade > 0 else "")
		if owned > 0:
			note += " · déjà ×%d" % owned
		if most > 0:
			note += " · max. %d" % most
		for l in [UiKit.label(p.icon, 60), UiKit.label(p.name, 27, q.color.lightened(0.15), true), UiKit.label(note, 16, q.color), _theme_line(p.theme, int(begun.get(p.theme, 0))), UiKit.label(Stats.describe(Perks.bonus(id, grade), 1.0, "\n"), 18)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = MOUSE_FILTER_IGNORE
			v.add_child(l)
		v.add_child(UiKit.spacer())
		v.add_child(_affinity(p.theme, int(begun.get(p.theme, 0))))
		var key := UiKit.label(str(i + 1), 20, UiKit.MUTED, true)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(key)
		var pick := func():
			_picks = []
			Sfx.play("jackpot" if grade >= 3 else "reveal", 1.0 + 0.1 * grade)
			done.call(choices[i])
		b.pressed.connect(pick)
		_picks.append(pick)
		row.add_child(b)
	var odds := Perks.odds(G.stats.chance)
	_line("Chance +%d %% :  %s" % [G.stats.chance, "   ".join(range(1, odds.size()).map(func(k): return "%s %s %%" % [Perks.QUALITIES[k].name.to_lower(), ("%.1f" % (odds[k] * 100.0)).replace(".", ",")]))], 15, UiKit.MUTED, false)
	if again.is_valid() and G.perk_rerolls > 0:
		_button("Second avis : relancer (%d)" % G.perk_rerolls, again, UiKit.SOUL.darkened(0.25), 20)
	if G.pending > 1:
		_line("Encore %d niveau%s à répartir ensuite" % [G.pending - 1, "x" if G.pending > 2 else ""], 17, UiKit.MUTED, false)


static func _theme_line(id: String, owned: int) -> Label:
	var t: Dictionary = Perks.THEMES[id]
	return UiKit.label("%s %s  %d → %d" % [t.icon, t.name, owned, owned + 1], 17, t.color)


## What the next step of this theme gives, and whether this card reaches it.
static func _affinity(id: String, owned: int) -> Label:
	var t: Dictionary = Perks.THEMES[id]
	var text := "Affinités complètes"
	var hot := false
	if owned < 6:
		var step := 3 if owned < 3 else 6
		hot = owned + 1 == step
		text = "%s à %d perks : %s" % ["Affinité" if step == 3 else "Maîtrise", step, Stats.describe(t.three if step == 3 else t.six)]
	var l := UiKit.label(text, 14, t.color if hot else UiKit.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l


## After a prestige: one permanent blessing out of three.
func blessing(done: Callable) -> void:
	_page(0.8)
	_line("BÉNÉDICTION", 76, UiKit.SOUL)
	_line("Choisissez-en une, conservée pour toujours. Plus vous finissez de vagues, plus elle est forte (cette fois : %d)." % G.boon_waves, 21, Color.WHITE, false)
	_box.add_child(_gap(6))
	var row := UiKit.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	for i in G.boons.size():
		var id: String = G.boons[i]
		var info: Dictionary = Relics.BLESSINGS[id]
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 300)
		b.add_theme_stylebox_override("normal", UiKit.card(UiKit.SOUL))
		b.add_theme_stylebox_override("hover", UiKit.card(UiKit.SOUL, true))
		b.add_theme_stylebox_override("pressed", UiKit.card(UiKit.SOUL, true))
		var v := UiKit.vbox(8)
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 18)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(v)
		var had := float(G.blessings.get(id, 0.0))
		for l in [UiKit.label(info.icon, 58), UiKit.label(info.name, 25, UiKit.SOUL, true), UiKit.label(Relics.blessing_text(id, G.boon_value(id)), 20), UiKit.label("Déjà acquis : %s" % Relics.blessing_text(id, had) if had > 0.0 else "", 14, UiKit.MUTED)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = MOUSE_FILTER_IGNORE
			v.add_child(l)
		v.add_child(UiKit.spacer())
		var key := UiKit.label(str(i + 1), 20, UiKit.MUTED, true)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(key)
		var pick := func():
			_picks = []
			Sfx.play("jackpot", 1.2)
			done.call(id)
		b.pressed.connect(pick)
		_picks.append(pick)
		row.add_child(b)


static func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


## End of a run, or confirmation before a voluntary prestige. Lets the player pick the weapons to keep.
func run_over(heading: String, color: Color, lines: Array, confirm: String, done: Callable, cancel := Callable()) -> void:
	_page(0.78)
	_line(heading, 86, color)
	for t in lines:
		_line(t, 24, Color.WHITE)
	var keep := G.lvl("coffre")
	var kept := []
	if keep > 0 and not G.weapons.is_empty():
		_line("Coffre ancestral : choisissez %d arme%s à garder" % [keep, "s" if keep > 1 else ""], 24, UiKit.SOUL)
		var sorted := G.weapons.duplicate()
		sorted.sort_custom(func(a, b): return Weapons.score(a) > Weapons.score(b))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(1100, 330)
		_box.add_child(scroll)
		var row := UiKit.hbox()
		scroll.add_child(row)
		for w in sorted:
			var v := UiKit.vbox(4)
			v.add_child(UiKit.weapon_card(w))
			var b := UiKit.button("Garder", func(): pass)
			b.toggle_mode = true
			b.add_theme_stylebox_override("pressed", UiKit.box(UiKit.GREEN.darkened(0.25)))
			if kept.size() < keep:
				kept.append(w)
				b.set_pressed_no_signal(true)
			b.toggled.connect(func(on):
				if on and kept.size() >= keep:
					b.set_pressed_no_signal(false)
					Sfx.play("nope")
				elif on: kept.append(w)
				else: kept.erase(w))
			v.add_child(b)
			row.add_child(v)
	_button(confirm, func(): done.call(kept), UiKit.SOUL.darkened(0.1), 32)
	_back = cancel
	if cancel.is_valid():
		_button("Annuler", cancel)


func message(heading: String, text: String) -> void:
	_page(0.95)
	_line(heading, 48, UiKit.RED)
	var l := UiKit.label(text, 20)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	_button("Quitter", func(): quit_game.emit())
