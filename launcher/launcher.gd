extends Control
## Launcher: reads the latest GitHub release, installs it in a "jeu" folder next to itself, starts the game.
## Offline, the installed version still plays. Saves live in the user's profile, so updates never touch them.
##
## Testing flags, after `--`:
##   --api=URL           another release feed, shaped like GitHub's
##   --dir=PATH          where to install
##   --quit-when-ready   exit once the game is ready (0) or on failure (1)
##   --shot=file.png     screenshot when idle, then exit

const REPO := "Thyestee/Un-Contre-Un-Million"
const ASSET := "Un-Contre-Un-Million-windows.zip"
const EXE := "Un-Contre-Un-Million.exe"
const HEADERS := ["User-Agent: Un-Contre-Un-Million-Lanceur", "Accept: application/vnd.github+json"]

const INK := Color("17121f")
const PAPER := Color("f4e7c6")
const GOLD := Color("ffc93c")
const RED := Color("ff8474")

enum State { CHECK, DOWNLOAD, INSTALL, READY, FAILED }

var state := State.CHECK
var api := "https://api.github.com/repos/%s/releases/latest" % REPO
var dir := ""
var installed := ""
var latest := ""
var args := {}
var _asset := {}
var _pid := -1

var _info := HTTPRequest.new()
var _file := HTTPRequest.new()
var _status := Label.new()
var _versions := Label.new()
var _notes := RichTextLabel.new()
var _bar := ProgressBar.new()
var _play := Button.new()
var _again := Button.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else ""
	api = args.get("api", api)
	dir = args.get("dir", _pick_dir())
	installed = _read(dir.path_join("version.txt"))
	_info.timeout = 15.0
	_info.request_completed.connect(_on_info)
	add_child(_info)
	_file.use_threads = true
	_file.download_chunk_size = 262144
	_file.request_completed.connect(_on_file)
	add_child(_file)
	_build_ui()
	check()


func _process(_delta: float) -> void:
	if state == State.DOWNLOAD:
		var total: float = maxf(_file.get_body_size(), _asset.get("size", 1))
		var done := _file.get_downloaded_bytes()
		_bar.value = 100.0 * done / total
		_status.text = "Téléchargement de la version %s : %d / %d Mo" % [latest, done / 1048576.0, total / 1048576.0]
	var running := _pid > 0 and OS.is_process_running(_pid)
	_play.disabled = state != State.READY or running or not _has_game()
	_play.text = "EN COURS" if running else "JOUER"
	_again.disabled = state in [State.CHECK, State.DOWNLOAD, State.INSTALL] or running


# --- Update --------------------------------------------------------------------

func check() -> void:
	_set_state(State.CHECK, "Recherche de mises à jour...")
	if _info.request(api, HEADERS) != OK:
		_give_up("Impossible de lancer la recherche de mises à jour.")


func _on_info(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_give_up("GitHub est injoignable. Vérifiez votre connexion.")
		return
	if code != 200:
		_give_up("Aucune version n'est encore publiée." if code == 404 else "GitHub a répondu par une erreur (%d). Réessayez plus tard." % code)
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary:
		_give_up("La réponse de GitHub est illisible.")
		return
	latest = str(data.get("tag_name", ""))
	var body_text = data.get("body")
	_notes.text = "%s\n\n%s" % [data.get("name", latest), str(body_text).strip_edges() if body_text else ""]
	_asset = {}
	for a in data.get("assets", []):
		if a is Dictionary and a.get("name") == ASSET:
			_asset = a
	if _asset.is_empty():
		_give_up("La version %s ne contient pas le jeu." % latest)
	elif latest == installed and _has_game():
		_ready_to_play("Le jeu est à jour.")
	else:
		_set_state(State.DOWNLOAD, "")
		_bar.value = 0
		DirAccess.make_dir_recursive_absolute(dir.get_base_dir())
		_file.download_file = _zip()
		if _file.request(str(_asset.browser_download_url), [HEADERS[0]]) != OK:
			_give_up("Impossible de lancer le téléchargement.")


func _on_file(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	var error := ""
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		error = "Le téléchargement a échoué."
	else:
		_set_state(State.INSTALL, "Installation de la version %s..." % latest)
		await get_tree().process_frame
		await get_tree().process_frame
		error = _install()
	if FileAccess.file_exists(_zip()):
		DirAccess.remove_absolute(_zip())
	if error != "":
		_give_up(error)
		return
	installed = latest
	_ready_to_play("Version %s installée." % latest)


## Checks the download, unpacks it aside, then swaps folders: a failed update never breaks the installed game.
func _install() -> String:
	var digest := str(_asset.get("digest", ""))
	if digest.begins_with("sha256:") and FileAccess.get_sha256(_zip()) != digest.trim_prefix("sha256:"):
		return "Le fichier téléchargé est abîmé. Réessayez."
	var zip := ZIPReader.new()
	if zip.open(_zip()) != OK:
		return "Le fichier téléchargé n'est pas une archive valide."
	var fresh := dir + ".nouveau"
	var old := dir + ".ancien"
	_remove(fresh)
	DirAccess.make_dir_recursive_absolute(fresh)
	for path in zip.get_files():
		if path.is_absolute_path() or ":" in path or ".." in path.replace("\\", "/").split("/"):
			zip.close()
			_remove(fresh)
			return "L'archive contient un chemin interdit."
		if path.ends_with("/"):
			continue
		var target := fresh.path_join(path)
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		if not _write(target, zip.read_file(path)):
			zip.close()
			_remove(fresh)
			return "Impossible d'écrire %s. Le disque est-il plein ?" % path
	zip.close()
	if not FileAccess.file_exists(fresh.path_join(EXE)):
		_remove(fresh)
		return "L'archive ne contient pas le jeu."
	_write(fresh.path_join("version.txt"), latest.to_utf8_buffer())
	_remove(old)
	if DirAccess.dir_exists_absolute(dir) and DirAccess.rename_absolute(dir, old) != OK:
		_remove(fresh)
		return "L'ancienne version est encore ouverte. Fermez le jeu puis réessayez."
	if DirAccess.rename_absolute(fresh, dir) != OK:
		DirAccess.rename_absolute(old, dir)
		return "Impossible de mettre la nouvelle version en place."
	_remove(old)
	return ""


func _give_up(reason: String) -> void:
	if _has_game():
		_ready_to_play("%s Vous pouvez jouer avec la version %s." % [reason, installed], true)
	else:
		_set_state(State.FAILED, reason, true)
		if args.has("quit-when-ready"):
			get_tree().quit(1)


func _ready_to_play(text: String, warn := false) -> void:
	_set_state(State.READY, text, warn)
	if args.has("quit-when-ready"):
		get_tree().quit()


func _set_state(s: State, text: String, warn := false) -> void:
	state = s
	_status.text = text
	_status.add_theme_color_override("font_color", RED if warn else PAPER)
	_bar.visible = s == State.DOWNLOAD or s == State.INSTALL
	_versions.text = "Version installée : %s" % (installed if installed != "" else "aucune")
	print("[lanceur] ", text if text != "" else "téléchargement de " + latest)
	if args.has("shot") and s in [State.READY, State.FAILED]:
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png(args.shot)
		get_tree().quit()


func play() -> void:
	_pid = OS.create_process(dir.path_join(EXE), [])
	if _pid <= 0:
		_set_state(State.READY, "Le jeu n'a pas pu démarrer.", true)
	else:
		get_window().mode = Window.MODE_MINIMIZED


# --- Files ---------------------------------------------------------------------

func _has_game() -> bool:
	return FileAccess.file_exists(dir.path_join(EXE))


func _zip() -> String:
	return dir + ".zip"


## Next to the launcher when that folder is writable, otherwise in the user's profile.
func _pick_dir() -> String:
	if not OS.has_feature("editor"):
		var here := OS.get_executable_path().get_base_dir()
		var probe := here.path_join(".essai")
		if _write(probe, PackedByteArray([1])):
			DirAccess.remove_absolute(probe)
			return here.path_join("jeu")
	return ProjectSettings.globalize_path("user://jeu")


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path).strip_edges() if FileAccess.file_exists(path) else ""


func _write(path: String, bytes: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	var ok := f.get_error() == OK
	f.close()
	return ok


func _remove(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.include_hidden = true
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_remove(path.path_join(sub))
	DirAccess.remove_absolute(path)


# --- Look ----------------------------------------------------------------------

func _box(color: Color, border := INK, width := 4, margin := 14) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(10)
	b.set_content_margin_all(margin)
	return b


func _title(text: String, size: int, color: Color) -> Label:
	var base := SystemFont.new()
	base.font_names = PackedStringArray(["Impact", "Arial Black", "DejaVu Sans"])
	var font := FontVariation.new()
	font.base_font = base
	font.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.14, 1), Vector2.ZERO)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", int(size * 0.28))
	return l


func _style(b: Button, color: Color, text: Color) -> void:
	b.focus_mode = FOCUS_NONE
	b.add_theme_stylebox_override("normal", _box(color))
	b.add_theme_stylebox_override("hover", _box(color.lightened(0.2)))
	b.add_theme_stylebox_override("pressed", _box(color.darkened(0.2)))
	b.add_theme_stylebox_override("disabled", _box(Color("4a4453")))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, text)


func _build_ui() -> void:
	var t := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Trebuchet MS", "Verdana", "DejaVu Sans"])
	t.default_font = f
	t.default_font_size = 17
	theme = t
	var art := TextureRect.new()
	art.texture = preload("res://fond.jpg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(art)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 26)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	v.add_child(_title("UN CONTRE", 40, PAPER))
	v.add_child(_title("UN MILLION", 82, GOLD))

	_notes.custom_minimum_size = Vector2(440, 0)
	_notes.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_notes.size_flags_vertical = SIZE_EXPAND_FILL
	_notes.add_theme_stylebox_override("normal", _box(Color(INK, 0.82), INK, 0))
	_notes.add_theme_color_override("default_color", PAPER)
	_notes.text = "Les nouveautés s'afficheront ici."
	v.add_child(_notes)

	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", _box(Color("2b2338")))
	v.add_child(foot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	foot.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_status)
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 18)
	_bar.add_theme_stylebox_override("background", _box(INK, INK, 3, 0))
	_bar.add_theme_stylebox_override("fill", _box(GOLD, INK, 3, 0))
	info.add_child(_bar)
	_versions.add_theme_color_override("font_color", Color("b8abc8"))
	_versions.add_theme_font_size_override("font_size", 14)
	info.add_child(_versions)
	_again.text = "Vérifier"
	_style(_again, Color("5b4a78"), PAPER)
	_again.size_flags_vertical = SIZE_SHRINK_CENTER
	_again.pressed.connect(check)
	row.add_child(_again)
	_play.text = "JOUER"
	_play.custom_minimum_size = Vector2(210, 70)
	_play.add_theme_font_size_override("font_size", 30)
	_style(_play, GOLD, INK)
	_play.pressed.connect(play)
	row.add_child(_play)
