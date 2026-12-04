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
const TEXT := Color("#C9CFDB")

## Intro de abertura (lore do Protocolo 96, GDD 01 §0).
const INTRO := """1956. Não existem bombas atômicas. O mundo não queima em fogo
nuclear — ele ferve em alta voltagem.

Nas fronteiras divididas da Europa, o Ígneo vale mais que ouro e a
eletricidade é a única moeda da sobrevivência. Sem energia, seus radares
cegam. Suas defesas morrem. Sua base cai.

As ordens foram dadas. O Protocolo 96 está ativo. Colete o minério,
proteja suas usinas e esmague o comando inimigo."""

## Env vars que indicam rodada automatizada (auto-inicia a partida).
const AUTO_ENVS := [
	"RTS_SMOKE", "RTS_REPRO", "RTS_REPRO_COMBAT", "RTS_REPRO_SHOTS",
	"RTS_DEBUG", "RTS_PATHLOG", "RTS_AUTOBASE", "RTS_SHOT", "RTS_DIFFICULTY",
	"RTS_SURVIVAL", "RTS_CAMPAIGN",
]

var _page_intro: Control
var _page_main: Control
var _page_diff: Control
var _page_factions: Control
var _page_camp: Control
var _page_brief: Control
var _selected := 0   # missão escolhida no briefing
var _selected_camp := "allied"   # campanha escolhida (M16)
var _camp_head: Label = null
var _camp_prog: Label = null
var _camp_list: VBoxContainer = null
var _diff_status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	# voltou da campanha ("Próxima missão") → briefing da próxima direto
	if GameState.menu_page == "camp":
		GameState.menu_page = ""
		_selected_camp = GameState.campaign
		_selected = clampi(GameState.mission_index, 0,
			Missions.count(_selected_camp) - 1)
		_show_brief()
	# RTS_CAMP=soviet mostra a campanha soviética nas capturas (sem auto-start)
	if OS.get_environment("RTS_CAMP") == "soviet":
		GameState.campaign = "soviet"
	# Em modo automático/typo de teste não mostra a intro: direto ao menu.
	if _auto_start():
		_page_intro.visible = false
		_page_main.visible = true
		# deferido: change_scene_to_file não roda bem dentro do _ready da
		# própria cena que está sendo trocada
		call_deferred("_start_game")
	# RTS_MENU_PAGE=diff abre direto na página de dificuldade (capturas)
	# RTS_MENU_PAGE=main mostra o menu sem a intro (2 modos visíveis)
	# RTS_MENU_PAGE=opt mostra o overlay de Opções
	var mp := OS.get_environment("RTS_MENU_PAGE")
	if mp == "diff":
		_show_difficulty()
	elif mp == "main":
		_page_intro.visible = false
		_page_main.visible = true
	elif mp == "opt":
		_page_intro.visible = false
		_page_main.visible = true
		Options.open()
	elif mp == "camp":
		_show_factions()
	elif mp == "list":
		_selected_camp = GameState.campaign
		_show_campaign()
	elif mp == "brief":
		_selected_camp = GameState.campaign
		_selected = clampi(GameState.mission_index, 0,
			Missions.count(_selected_camp) - 1)
		_show_brief()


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

	# emblema do Protocolo 96 (SpriteCook — escudo + raio)
	var emblem := TextureRect.new()
	var etex := load("res://assets/ui/emblem.png") as Texture2D
	if etex != null:
		emblem.texture = etex
		emblem.custom_minimum_size = Vector2(84, 84)
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(emblem)

	var title := Label.new()
	title.text = "PROTOCOLO 96"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var sub := Label.new()
	sub.text = "1956 · Era da Eletro-Metalurgia — RTS 2D top-down vs IA"
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	box.add_child(gap)

	_page_intro = _build_intro_page()
	_page_main = _build_main_page()
	_page_diff = _build_diff_page()
	_page_factions = _build_factions_page()
	_page_camp = _build_campaign_page()
	_page_brief = _build_brief_page()
	box.add_child(_page_intro)
	box.add_child(_page_main)
	box.add_child(_page_diff)
	box.add_child(_page_factions)
	box.add_child(_page_camp)
	box.add_child(_page_brief)
	_page_main.visible = false
	_page_diff.visible = false
	_page_factions.visible = false
	_page_camp.visible = false
	_page_brief.visible = false


func _build_intro_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	var text := Label.new()
	text.text = INTRO
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(720, 0)
	text.add_theme_font_size_override("font_size", 16)
	text.add_theme_color_override("font_color", TEXT)
	text.add_theme_constant_override("line_spacing", 6)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(text)

	var cont := _button("Iniciar Protocolo 96")
	cont.pressed.connect(_show_main)
	v.add_child(cont)
	return v


func _build_main_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	var camp := _button("Campanha")
	camp.pressed.connect(_show_factions)
	v.add_child(camp)

	var cdesc := Label.new()
	cdesc.text = "2 campanhas — %d missões pela guerra pelo Ígneo" % (
		Missions.count("allied") + Missions.count("soviet"))
	cdesc.add_theme_font_size_override("font_size", 13)
	cdesc.add_theme_color_override("font_color", MUTED)
	cdesc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cdesc)

	var play := _button("Jogar")
	play.pressed.connect(_show_difficulty)
	v.add_child(play)

	var surv := _button("Sobrevivência")
	surv.pressed.connect(func():
		GameState.mode = "survival"
		_start_game())
	v.add_child(surv)

	var sdesc := Label.new()
	sdesc.text = "Ondas crescentes do leste · escolha um upgrade a cada onda limpa"
	sdesc.add_theme_font_size_override("font_size", 13)
	sdesc.add_theme_color_override("font_color", MUTED)
	sdesc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sdesc)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	v.add_child(gap)

	var opts := _button("Opções")
	opts.pressed.connect(func(): Options.open())
	v.add_child(opts)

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
		GameState.mode = "skirmish"   # "Jogar" sempre volta ao 1v1 vs IA
		_start_game())
	parent.add_child(b)

	var d := Label.new()
	d.text = desc
	d.add_theme_font_size_override("font_size", 13)
	d.add_theme_color_override("font_color", MUTED)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(d)


# ---------------------------------------------------------------------------
# Campanha (M15): lista de missões → briefing → partida
# ---------------------------------------------------------------------------
func _build_campaign_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	_camp_head = Label.new()
	_camp_head.add_theme_font_size_override("font_size", 24)
	_camp_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_camp_head)

	_camp_prog = Label.new()
	_camp_prog.add_theme_font_size_override("font_size", 13)
	_camp_prog.add_theme_color_override("font_color", MUTED)
	_camp_prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_camp_prog)

	var gap0 := Control.new()
	gap0.custom_minimum_size = Vector2(0, 6)
	v.add_child(gap0)

	_camp_list = VBoxContainer.new()
	_camp_list.add_theme_constant_override("separation", 8)
	v.add_child(_camp_list)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	v.add_child(gap)

	var back := _button("Voltar", 320, 44)
	back.pressed.connect(_show_factions)
	v.add_child(back)
	return v


## Página de escolha de facção (M16): Aliados × Soviéticos.
func _build_factions_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	var head := Label.new()
	head.text = "ESCOLHA A CAMPANHA"
	head.add_theme_font_size_override("font_size", 26)
	head.add_theme_color_override("font_color", ACCENT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)

	for c in Missions.campaigns():
		var b := _button(str(c["title"]).to_upper(), 460, 56)
		b.add_theme_color_override("font_color", Color(str(c["accent"])))
		var camp_id := str(c["id"])
		b.pressed.connect(func():
			_selected_camp = camp_id
			_show_campaign())
		v.add_child(b)

		var d := Label.new()
		d.text = "%s · %d missões" % [str(c["subtitle"]), Missions.count(str(c["id"]))]
		d.add_theme_font_size_override("font_size", 13)
		d.add_theme_color_override("font_color", MUTED)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(d)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	v.add_child(gap)

	var back := _button("Voltar", 320, 44)
	back.pressed.connect(_show_main)
	v.add_child(back)
	return v


func _show_campaign() -> void:
	_hide_all_pages()
	var c := Missions.campaign(_selected_camp)
	_camp_head.text = "CAMPANHA — " + str(c["title"]).to_upper()
	_camp_head.add_theme_color_override("font_color", Color(str(c["accent"])))
	_camp_prog.text = "Missões concluídas: %d/%d" % [
		maxi(0, Missions.progress(_selected_camp) + 1),
		Missions.count(_selected_camp)]
	_rebuild_camp_list()
	_page_camp.visible = true


func _rebuild_camp_list() -> void:
	for child in _camp_list.get_children():
		child.queue_free()
	for i in Missions.count(_selected_camp):
		var unlocked: bool = Missions.is_unlocked(_selected_camp, i)
		var done: bool = i <= Missions.progress(_selected_camp)
		var label := "%d. %s" % [i + 1, str(Missions.at(_selected_camp, i)["title"])]
		if done:
			label += "   ✓"
		elif not unlocked:
			label = "%d.  — bloqueada —" % (i + 1)
		var b := _button(label, 440, 44)
		b.disabled = not unlocked
		if unlocked:
			var idx := i
			b.pressed.connect(func():
				_selected = idx
				_show_brief())
		_camp_list.add_child(b)


func _build_brief_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	var t := Label.new()
	t.name = "BriefTitle"
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	var body := Label.new()
	body.name = "BriefBody"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(720, 0)
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", TEXT)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)

	var obj := Label.new()
	obj.name = "BriefObj"
	obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj.custom_minimum_size = Vector2(720, 0)
	obj.add_theme_font_size_override("font_size", 13)
	obj.add_theme_color_override("font_color", Color("#FFD54F"))
	obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(obj)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	v.add_child(gap)

	var go := _button("Iniciar missão", 340, 48)
	go.pressed.connect(func():
		GameState.mode = "campaign"
		GameState.campaign = _selected_camp
		GameState.mission_index = _selected
		_start_game())
	v.add_child(go)

	var back := _button("Voltar", 320, 44)
	back.pressed.connect(_show_campaign)
	v.add_child(back)
	return v


func _show_brief() -> void:
	_hide_all_pages()
	var m := Missions.at(_selected_camp, _selected)
	_page_brief.get_node("BriefTitle").text = "MISSÃO %d — %s" % [
		_selected + 1, str(m["title"])]
	_page_brief.get_node("BriefBody").text = str(m["briefing"])
	var lines: Array = []
	for o in m["objectives"]:
		var mark := "Principal" if bool(o["primary"]) else "Secundária"
		lines.append("▸ %s: %s" % [mark, str(o["text"])])
	_page_brief.get_node("BriefObj").text = "\n".join(lines)
	_page_brief.visible = true


func _show_factions() -> void:
	_hide_all_pages()
	_page_factions.visible = true


func _hide_all_pages() -> void:
	_page_intro.visible = false
	_page_main.visible = false
	_page_diff.visible = false
	_page_factions.visible = false
	_page_factions.visible = false
	_page_camp.visible = false
	_page_brief.visible = false


func _show_difficulty() -> void:
	_diff_status.text = "Dificuldade atual: " + _diff_name(GameState.difficulty)
	_hide_all_pages()
	_page_diff.visible = true


func _show_main() -> void:
	_hide_all_pages()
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
	b.add_theme_stylebox_override("normal", UiStyle.frame())
	b.add_theme_stylebox_override("hover", UiStyle.frame(true))
	var press := StyleBoxFlat.new()   # pressionado: azul chapado (transitório)
	press.bg_color = BLUE
	press.set_corner_radius_all(6)
	b.add_theme_stylebox_override("pressed", press)
	return b
