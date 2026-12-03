extends Control
## Menu principal: título → seleção de dificuldade → partida.
##
## Em modo automático (headless, `--quit-after`/`--write-movie` ou qualquer
## env `RTS_*` de teste) ele pula direto para a partida — assim os comandos
## de smoke/sim/repro documentados continuam funcionando sem mudança.
## Escape hatch manual: `godot --path game res://scenes/main.tscn`.

const BG := Color("#14161B")
const PANEL := Color("#101116")
const ACCENT := Color("#C63A32")   # vermelho soviético (Red Alert)
const BLUE := Color("#3D7BD6")     # azul aliado
const MUTED := Color("#8A93A6")

## Env vars que indicam rodada automatizada (auto-inicia a partida).
const AUTO_ENVS := [
	"RTS_SMOKE", "RTS_REPRO", "RTS_REPRO_COMBAT", "RTS_REPRO_SHOTS",
	"RTS_DEBUG", "RTS_PATHLOG", "RTS_AUTOBASE", "RTS_SHOT", "RTS_DIFFICULTY",
]

var _page_main: Control
var _page_diff: Control
var _diff_status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	# RTS_MENU_PAGE=diff abre direto na página de dificuldade (capturas)
	if OS.get_environment("RTS_MENU_PAGE") == "diff":
		_show_difficulty()
	if _auto_start():
		# deferido: change_scene_to_file não roda bem dentro do _ready da
		# própria cena que está sendo trocada
		call_deferred("_start_game")


## Captura do menu (RTS_MENU_SHOT=/caminho.png): o ambiente do teste é
## Wayland sem screencopy, então o próprio Godot grava — mesma ideia do
## RTS_SHOT do main.gd.
var _shot_delay := -1.0
var _shot_done := false


func _process(delta: float) -> void:
	if _shot_done:
		return
	var path := OS.get_environment("RTS_MENU_SHOT")
	if path == "":
		return
	if _shot_delay < 0.0:
		_shot_delay = 2.0
	_shot_delay -= delta
	if _shot_delay > 0.0:
		return
	_shot_done = true
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	img.save_png(path)
	print("[MENU-SHOT] salvo em " + path)
	get_tree().quit()


# ---------------------------------------------------------------------------
# Auto-start (testes/headless)
# ---------------------------------------------------------------------------
func _auto_start() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	for a in OS.get_cmdline_args():
		if a == "--quit-after" or a == "--write-movie":
			return true
	for a in OS.get_cmdline_user_args():
		if a == "--quit-after" or a == "--write-movie":
			return true
	for ev in AUTO_ENVS:
		if OS.get_environment(ev) != "":
			return true
	return false


func _start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------
func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title := Label.new()
	title.text = "RED ALERT RTS"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var sub := Label.new()
	sub.text = "Vertical slice 1v1 vs IA — pixel art top-down"
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	box.add_child(gap)

	_page_main = _build_main_page()
	_page_diff = _build_diff_page()
	box.add_child(_page_main)
	box.add_child(_page_diff)
	_page_diff.visible = false


func _build_main_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	var play := _button("Jogar")
	play.pressed.connect(_show_difficulty)
	v.add_child(play)

	var quit := _button("Sair")
	quit.pressed.connect(func(): get_tree().quit())
	v.add_child(quit)
	return v


func _build_diff_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	var head := Label.new()
	head.text = "Selecione a dificuldade"
	head.add_theme_font_size_override("font_size", 24)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)

	_diff_status = Label.new()
	_diff_status.add_theme_font_size_override("font_size", 14)
	_diff_status.add_theme_color_override("font_color", MUTED)
	_diff_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_diff_status)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	v.add_child(gap)

	_add_difficulty(v, "easy", "Fácil",
		"IA lenta: renda reduzida, 1º ataque aos 10 min, erros frequentes.")
	_add_difficulty(v, "normal", "Normal",
		"Equilíbrio padrão do vertical slice (1º ataque aos 8 min).")
	_add_difficulty(v, "hard", "Difícil",
		"IA agressiva: renda ampliada, ondas grandes, 1º ataque aos 6 min.")

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	v.add_child(gap2)

	var back := _button("Voltar", 320.0, 44.0)
	back.pressed.connect(_show_main)
	v.add_child(back)
	return v


func _add_difficulty(parent: VBoxContainer, key: String, label: String, desc: String) -> void:
	var text := label if GameState.difficulty != key else label + "  —  ✓ selecionada"
	var b := _button(text)
	b.pressed.connect(func():
		GameState.set_difficulty(key)
		_start_game())
	parent.add_child(b)

	var d := Label.new()
	d.text = desc
	d.add_theme_font_size_override("font_size", 13)
	d.add_theme_color_override("font_color", MUTED)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(d)


func _show_difficulty() -> void:
	_diff_status.text = "Dificuldade atual: " + _diff_name(GameState.difficulty)
	_page_main.visible = false
	_page_diff.visible = true


func _show_main() -> void:
	_page_diff.visible = false
	_page_main.visible = true


func _diff_name(key: String) -> String:
	match key:
		"easy":
			return "Fácil"
		"hard":
			return "Difícil"
	return "Normal"


func _button(text: String, w := 340.0, h := 52.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_corner_radius_all(6)
	sb.border_color = BLUE
	sb.set_border_width_all(1)
	b.add_theme_stylebox_override("normal", sb)
	var hov := (sb.duplicate() as StyleBoxFlat)
	hov.bg_color = Color("#1A1D24")
	b.add_theme_stylebox_override("hover", hov)
	var press := (sb.duplicate() as StyleBoxFlat)
	press.bg_color = BLUE
	b.add_theme_stylebox_override("pressed", press)
	return b
