extends Control
class_name OptionsMenuInstance
## Overlay de OPÇÕES (autoload `Options`): volumes por bus (Geral/Efeitos/
## Vozes/Música), tremor de câmera e tela cheia. Persiste em
## `user://settings.cfg`, aplica na hora e relê no boot.
##
## Abre do menu principal e de dentro da partida (botão "Opções" da barra de
## modo). Em partida pausa a árvore (o overlay roda em PROCESS_MODE_ALWAYS).

const PATH := "user://settings.cfg"
const BUSSES := [
	["Master", "Geral"],
	["SFX", "Efeitos"],
	["EVA", "Vozes (EVA)"],
	["Music", "Música"],
]

## Estado global lido por outros (ex.: camera_rts.shake).
static var shake := true

var _rows: VBoxContainer = null
var _sliders: Dictionary = {}   # nome do bus -> HSlider
var _shake_box: CheckButton = null
var _fs_box: CheckButton = null
var _opened := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build()
	# aplica o salvo no boot (buses já existem — AudioManager._ready roda
	# antes dos autoloads seguintes; garantimos aqui também)
	apply_saved()


static func apply_saved() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for entry in BUSSES:
		var bus: String = entry[0]
		var v := float(cf.get_value("audio", bus, -1.0))
		if v >= 0.0:
			_set_bus(bus, v)
	shake = bool(cf.get_value("video", "shake", true))
	if DisplayServer.get_name() != "headless":
		var fs := bool(cf.get_value("video", "fullscreen", false))
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fs
			else DisplayServer.WINDOW_MODE_WINDOWED)


static func _set_bus(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, -80.0 if linear <= 0.001
		else linear_to_db(clampf(linear, 0.0, 1.0)))


func open() -> void:
	# autoload nasce antes da cena: mover para o fim desenha por cima
	# (call_deferred: a cena ainda está montando filhos neste ponto)
	_move_on_top.call_deferred()
	_refresh_values()
	visible = true
	_opened = true
	if _in_match():
		get_tree().paused = true




func _move_on_top() -> void:
	var root := get_tree().root
	root.move_child(self, root.get_child_count() - 1)


func close() -> void:
	visible = false
	if _opened and _in_match():
		get_tree().paused = false
	_opened = false


func _in_match() -> bool:
	return GameState.world != null


# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------
func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#101116")
	sb.set_corner_radius_all(6)
	sb.border_color = Color("#C63A32")
	sb.set_border_width_all(2)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "OPÇÕES"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#C63A32"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	box.add_child(_rows)

	for entry in BUSSES:
		_add_slider(entry[0], entry[1])

	box.add_child(HSeparator.new())
	_shake_box = _add_check("Tremor de câmera (screen shake)",
		OptionsMenuInstance.shake,
		func(on): OptionsMenuInstance.shake = on; _save("video", "shake", on))
	box.add_child(_shake_box)

	_fs_box = _add_check("Tela cheia", _is_fullscreen(),
		func(on): _set_fullscreen(on); _save("video", "fullscreen", on))
	box.add_child(_fs_box)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	box.add_child(gap)

	var close := Button.new()
	close.text = "Fechar"
	close.custom_minimum_size = Vector2(360, 44)
	close.add_theme_font_size_override("font_size", 18)
	close.pressed.connect(close_menu)
	box.add_child(close)


func _add_slider(bus: String, label: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(130, 0)
	row.add_child(l)

	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 100.0
	s.step = 5.0
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(s)

	var pct := Label.new()
	pct.custom_minimum_size = Vector2(44, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(pct)

	s.value_changed.connect(func(v: float):
		_set_bus(bus, v / 100.0)
		_save("audio", bus, v / 100.0)
		pct.text = "%d%%" % int(v))

	_sliders[bus] = {"slider": s, "pct": pct}
	_rows.add_child(row)


func _add_check(text: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.toggled.connect(cb)
	return c


func _refresh_values() -> void:
	for bus in _sliders:
		var idx := AudioServer.get_bus_index(bus)
		var db := -80.0 if idx == -1 else AudioServer.get_bus_volume_db(idx)
		var lin := 0.0 if db <= -79.0 else minf(1.0, db_to_linear(db))
		var s: HSlider = _sliders[bus]["slider"]
		var pct: Label = _sliders[bus]["pct"]
		var v := roundf(lin * 100.0 / 5.0) * 5.0
		s.set_value_no_signal(v)
		pct.text = "%d%%" % int(v)
	if _shake_box != null:
		_shake_box.set_pressed_no_signal(OptionsMenuInstance.shake)
	if _fs_box != null:
		_fs_box.set_pressed_no_signal(_is_fullscreen())


func close_menu() -> void:
	close()


# ---------------------------------------------------------------------------
func _save(section: String, key: String, value) -> void:
	var cf := ConfigFile.new()
	cf.load(PATH)   # preserva o resto
	cf.set_value(section, key, value)
	cf.save(PATH)


func _is_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func _set_fullscreen(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on
		else DisplayServer.WINDOW_MODE_WINDOWED)
