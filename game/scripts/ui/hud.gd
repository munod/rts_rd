extends CanvasLayer
class_name Hud
## Interface estilo C&C (GDD 06): sidebar, barra de energia, minimapa,
## painel de seleção, mensagens e tela de fim de jogo.

## Medidas fixas da sidebar. O MÍNIMO de largura vem do texto dos botões
## (ex.: "Caminhão Coletor" ≈ 115px + scrollbar), então a sidebar precisa
## de folga: medida = 2*(botão+scrollbar) + power + separações + margens.
const SIDEBAR_W := 292.0
## Altura do painel inferior (a mesma faixa de largura já descontada em
## SIDEBAR_W). A câmera precisa desses dois valores para saber qual parte
## da tela é área jogável — ver RTSCamera.hud_size.
const BOTTOM_H := 92.0
## Fundo dos painéis da HUD. `Panel.new()` sem stylebox herda o padrão do
## tema, que veio translúcido: dava para ver terreno e rochas atravessando a
## sidebar e a barra inferior (medi terreno (57,94,50) -> (34,59,29) = 0,6x,
## degrau exato em y = altura - BOTTOM_H). Opaco e sem depender do tema.
const PANEL_BG := Color("#101116")
const POWER_W := 14.0
const MINIMAP_H := 130.0
const BTN_FONT := 12

var game = null
var world = null
var camera: RTSCamera = null
var build: BuildSystem = null
var input_ctl = null

var root: Control
var side: Panel
var bottom: Panel

var credits_label: Label
var power_bar: PowerBar
var minimap: Minimap
var build_box: VBoxContainer
var unit_box: VBoxContainer
var hbox_row: HBoxContainer
var right_col: VBoxContainer
var grids_row: HBoxContainer
var scroll_build: ScrollContainer
var scroll_unit: ScrollContainer
var side_box: VBoxContainer
var mode_box: HBoxContainer
var btn_repair: Button
var btn_sell: Button
var btn_route: Button
var btn_sab: Button
var sel_box: VBoxContainer
var msg_label: Label
var msg_timer := 0.0
var game_over_panel: Control

var refresh_timer := 0.0
var build_buttons: Dictionary = {}
var unit_buttons: Dictionary = {}
var _low_power := false
var _shown_credits := -1.0
## M13: controlador da Sobrevivência (main.gd injeta) e seu indicador.
var survival = null
var surv_label: Label = null
## M9: tutorial da primeira partida (dicas contextuais no topo).
var hints: OnboardingHints = null
var hint_label: Label = null
## M15: objetivos da missão (campanha).
var obj_box: VBoxContainer = null


func _ready() -> void:
	layer = 10
	_build_ui()
	game.notify_requested.connect(_on_notify)
	game.game_over.connect(_on_game_over)
	game.selection_changed.connect(func(_s):
		_refresh(true)
		if hints != null and _s.size() > 0:
			hints.event("select"))
	game.building_ready.connect(_on_building_ready)


## Pulso visual na barra de energia ao concluir uma usina (M11).
func _on_building_ready(pid: int, building_id: String) -> void:
	if pid != 0:
		return
	var d: BuildingDef = game.building_def(building_id)
	if d != null and d.power > 0 and power_bar != null:
		power_bar.pulse = 1.0


func _build_ui() -> void:
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_full_rect(root)

	# M13: indicador do modo Sobrevivência (canto superior esquerdo)
	if game.mode == "survival":
		surv_label = Label.new()
		surv_label.add_theme_font_size_override("font_size", 18)
		surv_label.add_theme_color_override("font_color", Color("#FFD54F"))
		surv_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		surv_label.position = Vector2(12, 8)
		root.add_child(surv_label)

	# M9: dicas de onboarding no topo (primeira partida; ver hints.gd)
	hint_label = Label.new()
	hint_label.visible = false
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 15)
	hint_label.add_theme_color_override("font_color", Color("#FFD54F"))
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	hint_label.add_theme_constant_override("outline_size", 5)
	root.add_child(hint_label)
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint_label.position = Vector2(0, 34)
	hints = OnboardingHints.new()
	hints.setup(hint_label)

	# --- sidebar ---------------------------------------------------------
	side = Panel.new()
	side.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(side)
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_top = 0.0
	side.anchor_bottom = 1.0
	side.offset_left = -SIDEBAR_W
	side.offset_right = 0.0
	side.offset_top = 0.0
	side.offset_bottom = 0.0
	side.clip_contents = true
	side.add_theme_stylebox_override("panel", UiStyle.frame())

	side_box = VBoxContainer.new()
	side_box.add_theme_constant_override("separation", 4)
	side.add_child(side_box)
	_full_rect(side_box, 6.0)

	credits_label = Label.new()
	credits_label.add_theme_font_size_override("font_size", 22)
	credits_label.add_theme_color_override("font_color", Color("#FFD54F"))
	credits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side_box.add_child(credits_label)

	hbox_row = HBoxContainer.new()
	hbox_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_row.add_theme_constant_override("separation", 6)
	side_box.add_child(hbox_row)

	power_bar = PowerBar.new()
	power_bar.custom_minimum_size = Vector2(POWER_W, 0)
	power_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	power_bar.game = game
	hbox_row.add_child(power_bar)

	right_col = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 4)
	hbox_row.add_child(right_col)

	minimap = Minimap.new()
	minimap.custom_minimum_size = Vector2(0, MINIMAP_H)
	minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	minimap.game = game
	minimap.world = world
	minimap.camera = camera
	right_col.add_child(minimap)

	grids_row = HBoxContainer.new()
	grids_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grids_row.add_theme_constant_override("separation", 6)
	right_col.add_child(grids_row)

	scroll_build = ScrollContainer.new()
	scroll_build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_build.size_flags_stretch_ratio = 1.0
	scroll_build.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_build.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grids_row.add_child(scroll_build)
	build_box = VBoxContainer.new()
	build_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_box.add_theme_constant_override("separation", 4)
	scroll_build.add_child(build_box)

	scroll_unit = ScrollContainer.new()
	scroll_unit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_unit.size_flags_stretch_ratio = 1.0
	scroll_unit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_unit.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grids_row.add_child(scroll_unit)
	unit_box = VBoxContainer.new()
	unit_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_box.add_theme_constant_override("separation", 4)
	scroll_unit.add_child(unit_box)

	_create_build_buttons()
	_create_unit_buttons()

	mode_box = HBoxContainer.new()
	mode_box.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_box.add_theme_constant_override("separation", 6)
	side_box.add_child(mode_box)
	btn_repair = _mode_button("Reparar", "repair")
	btn_sell = _mode_button("Vender", "sell")
	var btn_stop := Button.new()
	btn_stop.text = "Parar"
	btn_stop.custom_minimum_size = Vector2(62, 26)
	btn_stop.pressed.connect(func():
		for u in game.selected_units():
			u.order_stop())
	mode_box.add_child(btn_stop)

	# 2ª linha da barra de modo: energia, sabotagem e opções (a 1ª linha
	# já ocupa ~200 px dos 292 px da sidebar — na 2ª cabem folgados)
	var mode_row2 := HBoxContainer.new()
	mode_row2.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row2.add_theme_constant_override("separation", 6)
	side_box.add_child(mode_row2)

	# --- M12: energia tática (rota de prioridade) + sabotagem de rede ------
	btn_route = Button.new()
	btn_route.custom_minimum_size = Vector2(74, 26)
	btn_route.add_theme_font_size_override("font_size", 11)
	btn_route.pressed.connect(func():
		game.cycle_power_route()
		AudioManager.play_sfx("ui_click", -6.0))
	btn_route.tooltip_text = \
		"Prioridade da energia quando falta:\n" + \
		"Equilibrado — defesas caem aos 50% de déficit\n" + \
		"Defesas — torres/radar seguram até 75%, produção sofre ×1,35\n" + \
		"Produção — construção leva só ×0,65 do déficit, defesas caem aos 25%"
	mode_row2.add_child(btn_route)

	btn_sab = Button.new()
	btn_sab.text = "Sabotar $%d" % int(Content.SABOTAGE["cost"])
	btn_sab.custom_minimum_size = Vector2(74, 26)
	btn_sab.add_theme_font_size_override("font_size", 11)
	btn_sab.pressed.connect(func():
		var reason: String = game.try_sabotage()
		if reason != "":
			game.notify(reason, "error"))
	btn_sab.tooltip_text = \
		"Blecaute na rede inimiga: %d s sem energia (defesas desligam,\n" % \
		int(Content.SABOTAGE["duration"]) + \
		"produção lenta), recarga %d s. Custo $%d." % [
			int(Content.SABOTAGE["cooldown"]), int(Content.SABOTAGE["cost"])]
	mode_row2.add_child(btn_sab)

	var btn_options := Button.new()
	btn_options.text = "Opções"
	btn_options.custom_minimum_size = Vector2(62, 26)
	btn_options.add_theme_font_size_override("font_size", 11)
	btn_options.pressed.connect(func(): Options.open())
	mode_row2.add_child(btn_options)

	# --- painel inferior ---------------------------------------------------
	bottom = Panel.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bottom)
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 0.0
	bottom.offset_right = -SIDEBAR_W
	bottom.offset_top = -BOTTOM_H
	bottom.offset_bottom = 0.0
	bottom.add_theme_stylebox_override("panel", UiStyle.frame())

	sel_box = VBoxContainer.new()
	bottom.add_child(sel_box)
	_full_rect(sel_box, 8.0)

	# --- mensagens ---------------------------------------------------------
	msg_label = Label.new()
	msg_label.anchor_left = 0.0
	msg_label.anchor_right = 1.0
	msg_label.anchor_top = 0.0
	msg_label.offset_left = 14.0
	msg_label.offset_right = -(SIDEBAR_W + 14.0)
	msg_label.offset_top = 10.0
	msg_label.offset_bottom = 40.0
	msg_label.add_theme_font_size_override("font_size", 17)
	msg_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(msg_label)

	_build_game_over()


## Âncoras full-rect explícitas: o preset do Godot depende do tamanho mínimo
## no momento da chamada e estava gerando medida errada.
func _full_rect(c: Control, margin: float = 0.0) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 0.0
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = margin
	c.offset_top = margin
	c.offset_right = -margin
	c.offset_bottom = -margin


func _apply_margin(c: Control, m: int) -> void:
	c.offset_left = m
	c.offset_top = m
	c.offset_right = -m
	c.offset_bottom = -m


## nome curto do botão (a sidebar é estreita); cai no nome completo.
func _short(d) -> String:
	var s: String = d.short_name
	return d.display_name if s == "" else s


func _mode_button(text: String, kind: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(62, 26)
	b.toggle_mode = true
	b.toggled.connect(func(on):
		AudioManager.play_sfx("ui_click", -6.0)
		if kind == "repair":
			input_ctl.set_mode(input_ctl.Mode.REPAIR if on else input_ctl.Mode.NORMAL)
		else:
			input_ctl.set_mode(input_ctl.Mode.SELL if on else input_ctl.Mode.NORMAL))
	mode_box.add_child(b)
	return b


func _create_build_buttons() -> void:
	for id in Content.build_order():
		var d: BuildingDef = game.building_def(id)
		if d == null or d.id == "conyard":
			continue
		if d.faction != "" and d.faction != game.faction:
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", BTN_FONT)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = SpriteBank.icon_texture(id)
		if b.icon != null:
			b.expand_icon = false
			b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = d.display_name
		b.pressed.connect(_on_build_pressed.bind(id))
		b.gui_input.connect(_on_build_input.bind(id))
		build_box.add_child(b)
		build_buttons[id] = b


func _create_unit_buttons() -> void:
	for id in ["rifle_allied", "rifle_soviet", "rocket", "medic", "engineer",
			"dog", "harvester", "light_tank", "medium_tank", "heavy_tank"]:
		var d: UnitDef = game.unit_def(id)
		if d == null or (d.faction != "" and d.faction != game.faction):
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", BTN_FONT)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = SpriteBank.icon_texture(id)
		if b.icon != null:
			b.expand_icon = false
			b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = d.display_name
		b.pressed.connect(_on_unit_pressed.bind(id))
		b.gui_input.connect(_on_unit_input.bind(id))
		unit_box.add_child(b)
		unit_buttons[id] = b


func _on_build_pressed(id: String) -> void:
	AudioManager.play_sfx("ui_click", -6.0)
	if hints != null:
		hints.event("build")
	var ready := build.ready_building(0)
	if ready == id:
		input_ctl.resume_place()
		return
	if not build.queue_of(0).is_empty() and build.queue_of(0)[0]["id"] == id:
		# clique de novo = cancela e devolve
		build.cancel(0, id)
		return
	var reason := build.request(0, id)
	if reason != "":
		game.notify(reason, "error")


func _on_build_input(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			build.cancel(0, id)
			get_viewport().set_input_as_handled()


func _on_unit_pressed(id: String) -> void:
	AudioManager.play_sfx("ui_click", -6.0)
	var reason := build.request_unit(0, id)
	if reason != "":
		game.notify(reason, "error")


func _on_unit_input(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			build.cancel_unit(0, id)
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if hints != null:
		hints.tick(delta)
	# créditos animados: o número rola até o saldo real (juice de economia)
	var target := float(game.credits_of(0))
	if _shown_credits < 0.0:
		_shown_credits = target
	var diff := target - _shown_credits
	if absf(diff) < 1.0:
		_shown_credits = target
	else:
		_shown_credits += diff * minf(1.0, delta * 6.0)
	credits_label.text = "%d" % int(round(_shown_credits))

	# M13: status da Sobrevivência (onda, pontuação, próxima onda/upgrade)
	if surv_label != null and survival != null:
		var prefix := "MISSÃO" if game.mode == "campaign" else "SOBREVIVÊNCIA"
		var txt := "%s · onda %d · score %d" % [prefix,
			game.surv_wave, game.surv_score]
		if survival._pending:
			txt += "  ·  ESCOLHA UM UPGRADE!"
		else:
			txt += "  ·  próxima em %ds" % int(maxf(0.0, survival.next_in))
		surv_label.text = txt

	if msg_timer > 0.0:
		msg_timer -= delta
		if msg_timer <= 0.0:
			msg_label.text = ""

	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.2
		_refresh()

	btn_repair.set_pressed_no_signal(input_ctl.mode == input_ctl.Mode.REPAIR)
	btn_sell.set_pressed_no_signal(input_ctl.mode == input_ctl.Mode.SELL)

	if OS.get_environment("RTS_DEBUG") == "1":
		_dbg_layout -= delta
		if _dbg_layout <= 0.0:
			_dbg_layout = 5.0
			_dump_layout()


var _dbg_layout := 3.0


func _dump_layout() -> void:
	var parts := []
	parts.append("root=%s" % str(root.size))
	parts.append("side=%s pos=%s" % [str(side.size), str(side.position)])
	parts.append("side_box=%s pos=%s anchors=(%.2f,%.2f) off=(%.0f,%.0f)" % [
		str(side_box.size), str(side_box.position),
		side_box.anchor_left, side_box.anchor_right,
		side_box.offset_left, side_box.offset_right])
	parts.append("hbox=%s" % str(hbox_row.size))
	parts.append("power=%s" % str(power_bar.size))
	parts.append("right=%s" % str(right_col.size))
	parts.append("minimap=%s" % str(minimap.size))
	parts.append("grids=%s" % str(grids_row.size))
	parts.append("scrollB=%s" % str(scroll_build.size))
	parts.append("scrollU=%s" % str(scroll_unit.size))
	if build_box.get_child_count() > 0:
		var b0 := build_box.get_child(0) as Button
		if b0 != null:
			parts.append("btnBuild0=%s min_w=%d" % [
				str(b0.size), int(b0.get_minimum_size().x)])
	if unit_box.get_child_count() > 0:
		var u0 := unit_box.get_child(0) as Button
		if u0 != null:
			parts.append("btnUnit0=%s min_w=%d" % [
				str(u0.size), int(u0.get_minimum_size().x)])
	parts.append("viewport=%s" % str(get_viewport().get_visible_rect().size))
	print("[LAYOUT] " + " | ".join(parts))


func _refresh(force := false) -> void:
	# alerta de energia baixa (borda de estado — só ao cruzar o limiar)
	var deficit: float = game.power_of(0)["deficit"]
	if deficit >= 0.01 and not _low_power:
		_low_power = true
		AudioManager.play_sfx("power_down")
		AudioManager.play_eva("energia_baixa")
	elif deficit < 0.01 and _low_power:
		_low_power = false

	# M12: estado dos botões de rota de energia e sabotagem
	btn_route.text = ["E: Eq", "E: Defesas", "E: Prod"][game.power_route]
	var sab: Dictionary = game.sabotage_state()
	if sab["cooldown"] > 0.0:
		btn_sab.text = "Recarga %ds" % int(ceil(sab["cooldown"]))
		btn_sab.disabled = true
	elif sab["timer"] > 0.0:
		btn_sab.text = "Ativa! %ds" % int(ceil(sab["timer"]))
		btn_sab.disabled = true
	else:
		btn_sab.text = "Sabotar $%d" % int(Content.SABOTAGE["cost"])
		btn_sab.disabled = false

	var q = build.current(0)
	var ready_id := build.ready_building(0)

	for id in build_buttons:
		var b: Button = build_buttons[id]
		var d: BuildingDef = game.building_def(id)
		var reason = game.building_unlocked(0, id)
		var afford = game.credits_of(0) >= d.cost
		var label := "%s\n$%d" % [_short(d), d.cost]
		var active: bool = q != null and q["id"] == id
		if active:
			if q["ready"]:
				label = "%s\nPRONTO" % d.display_name
			else:
				label = "%s\n%2d%%" % [d.display_name, int(build.progress_ratio(0) * 100)]
		b.text = label
		b.disabled = (reason != "" and not active) or (not afford and not active)
		b.modulate = Color.WHITE if afford or active else Color(1, 0.55, 0.55)
		# tooltip com custo, energia gerada/consumida e pré-requisito
		var tip := "%s\n$%d" % [d.display_name, d.cost]
		if d.power != 0:
			tip += "\nEnergia %s%d MW" % ["+" if d.power > 0 else "", d.power]
		if reason != "" and not active:
			tip += "\n" + String(reason)
		b.tooltip_text = tip
		_queue_overlay(b, build.progress_ratio(0) if active else 0.0, active)

	for id in unit_buttons:
		var b2: Button = unit_buttons[id]
		var d2: UnitDef = game.unit_def(id)
		var unlocked = game.unit_unlocked(0, id)
		var afford2 = game.credits_of(0) >= d2.cost
		var n := build.queued_count(0, id)
		var label2 := "%s\n$%d" % [_short(d2), d2.cost]
		if n > 0:
			label2 = "%s ×%d\n$%d" % [_short(d2), n, d2.cost]
		b2.text = label2
		b2.disabled = not unlocked or not afford2
		b2.modulate = Color.WHITE if afford2 else Color(1, 0.55, 0.55)
		var active2: bool = q != null and q["id"] == id
		var tip2 := "%s\n$%d · HP %d" % [d2.display_name, d2.cost, int(d2.max_hp)]
		if not unlocked:
			tip2 += "\nIndisponível"
		b2.tooltip_text = tip2
		_queue_overlay(b2, build.progress_ratio(0) if active2 else 0.0, active2)

	_refresh_selection()


## Barra de progresso de produção no rodapé do botão (relógio C&C em faixa).
func _queue_overlay(b: Button, ratio: float, active: bool) -> void:
	var prog := b.get_node_or_null("Prog") as ColorRect
	if not active:
		if prog != null:
			prog.visible = false
		return
	if prog == null:
		prog = ColorRect.new()
		prog.name = "Prog"
		prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prog.color = Color(1, 1, 1, 0.28)
		b.add_child(prog)
	prog.visible = true
	var w := b.size.x * clampf(ratio, 0.0, 1.0)
	prog.size = Vector2(w, 4.0)
	prog.position = Vector2(b.size.x - w, b.size.y - 4.0)


func _refresh_selection() -> void:
	for c in sel_box.get_children():
		c.queue_free()

	var sel = game.selection
	if sel.is_empty():
		var l := Label.new()
		l.text = "Nada selecionado — arraste para selecionar unidades"
		l.add_theme_color_override("font_color", Color("#9E9E9E"))
		sel_box.add_child(l)
		return

	if sel.size() == 1:
		var e = sel[0]
		if not is_instance_valid(e):
			return
		var l2 := Label.new()
		var hp_txt := ""
		if e.has_method("is_unit") and e.is_unit():
			hp_txt = "HP %d/%d  ·  Vel %d  ·  Dano %d" % [int(e.hp), int(e.def.max_hp),
					int(e.def.speed), int(e.def.damage)]
		else:
			hp_txt = "HP %d/%d  ·  Energia %+d" % [int(e.hp), int(e.def.max_hp), e.def.power]
		l2.text = "%s\n%s" % [e.def.display_name, hp_txt]
		# M14: traço e veterania visíveis (nunca escondido do jogador)
		if e.has_method("is_unit") and e.is_unit():
			var extra := "\nTraço: %s" % Unit.trait_name(e.trait_id)
			if e.vet > 0:
				extra += "  ·  Veterano %s" % "★".repeat(e.vet)
			l2.text += extra
		l2.add_theme_font_size_override("font_size", 16)
		sel_box.add_child(l2)
		var bar := HBoxContainer.new()
		sel_box.add_child(bar)
		_add_hp_bar(bar, e)
		if e.has_method("is_building") and e.is_building() and not e.queue.is_empty():
			var l3 := Label.new()
			var ud: UnitDef = game.unit_def(e.queue[0])
			var total: float = ud.build_time
			l3.text = "Produzindo: %s (%d%%)" % [ud.display_name, int(clampf(e.progress / total, 0, 1) * 100)]
			l3.add_theme_color_override("font_color", Color("#FFB300"))
			sel_box.add_child(l3)
		return

	# múltiplas unidades: grades de mini retratos
	var grid := GridContainer.new()
	grid.columns = 12
	sel_box.add_child(grid)
	var counts := {}
	for e in sel:
		if not is_instance_valid(e):
			continue
		if e.has_method("is_unit") and e.is_unit():
			counts[e.def.id] = counts.get(e.def.id, 0) + 1
			var mini_btn := Button.new()
			mini_btn.custom_minimum_size = Vector2(30, 30)
			mini_btn.text = str(counts[e.def.id])
			mini_btn.tooltip_text = e.def.display_name
			mini_btn.pressed.connect(func(): game.set_selection([e]))
			grid.add_child(mini_btn)
	_add_multi_bars(sel_box, sel)


func _add_hp_bar(parent: Control, e) -> void:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(220, 14)
	bar.show_percentage = false
	bar.max_value = e.def.max_hp
	bar.value = e.hp
	var ratio := clampf(e.hp / e.def.max_hp, 0.0, 1.0)
	var col := Color("#4CAF50") if ratio > 0.5 else (Color("#FFC107") if ratio > 0.25 else Color("#F44336"))
	bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.55)))
	bar.add_theme_stylebox_override("fill", _flat(col))
	parent.add_child(bar)


func _add_multi_bars(parent: Control, sel: Array) -> void:
	var valid := []
	for e in sel:
		if is_instance_valid(e):
			valid.append(e)
	if valid.is_empty():
		return
	var avg := 0.0
	for e in valid:
		avg += clampf(e.hp / e.def.max_hp, 0.0, 1.0)
	avg /= valid.size()
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(220, 12)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.value = avg
	var col := Color("#4CAF50") if avg > 0.5 else (Color("#FFC107") if avg > 0.25 else Color("#F44336"))
	bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.55)))
	bar.add_theme_stylebox_override("fill", _flat(col))
	parent.add_child(bar)


## Tamanho da faixa ocupada pela HUD (sidebar à direita + painel inferior).
## A câmera subtrai isso da viewport para tratar como área jogável.
static func hud_size() -> Vector2:
	return Vector2(SIDEBAR_W, BOTTOM_H)


func _flat(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(2)
	return s


# ---------------------------------------------------------------------------
func _on_notify(text: String, kind: String) -> void:
	msg_label.text = text
	msg_timer = 3.0
	# M9: eventos do tutorial (dica avança quando o jogador faz a ação)
	if hints != null:
		if text.begins_with("Attack-move"):
			hints.event("atkmove")
		elif text.begins_with("Unidade pronta"):
			hints.event("unit")
	match kind:
		"error":
			msg_label.add_theme_color_override("font_color", Color("#FF5252"))
			AudioManager.play_sfx("ui_error", -4.0, 0.0)
			if text.begins_with("Armazenamento"):
				AudioManager.play_eva("silos")
		"danger":
			msg_label.add_theme_color_override("font_color", Color("#FF8A65"))
			if text.begins_with("Base sob ataque"):
				AudioManager.play_eva("base_ataque")
			elif text.begins_with("O inimigo"):
				AudioManager.play_eva("ataque_inimigo")
			elif text.begins_with("Prédio destruído") or text.begins_with("Unidade perdida"):
				AudioManager.play_eva("perdida")
		_:
			msg_label.add_theme_color_override("font_color", Color("#A5D6A7"))


func _build_game_over() -> void:
	game_over_panel = Control.new()
	game_over_panel.visible = false
	game_over_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(game_over_panel)
	_full_rect(game_over_panel)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	game_over_panel.add_child(dim)
	_full_rect(dim)

	var center := CenterContainer.new()
	game_over_panel.add_child(center)
	_full_rect(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.name = "Title"
	title.add_theme_font_size_override("font_size", 54)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var sub := Label.new()
	sub.name = "Sub"
	sub.add_theme_font_size_override("font_size", 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var restart := Button.new()
	restart.text = "Reiniciar"
	restart.custom_minimum_size = Vector2(220, 44)
	restart.pressed.connect(func():
		GameState.reset_match()
		get_tree().reload_current_scene())
	box.add_child(restart)

	var to_menu := Button.new()
	to_menu.text = "Menu principal"
	to_menu.custom_minimum_size = Vector2(220, 44)
	to_menu.pressed.connect(_go_to_menu)
	box.add_child(to_menu)


func _go_to_menu() -> void:
	GameState.leave_match()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_game_over(winner: int) -> void:
	game_over_panel.visible = true
	if hints != null:
		hints.abort()
	AudioManager.stop_ambience()
	AudioManager.play_eva("vitoria" if winner == 0 else "derrota")
	# M15: o MissionController conecta o sinal DEPOIS da HUD — preenche o
	# debriefing aqui se ele ainda não rodou (ordem de conexão do signal)
	if game.mode == "campaign" and game.campaign_debrief == "":
		var m := Missions.at(game.campaign, game.mission_index)
		game.campaign_debrief = str(m.get(
			"debrief_victory" if winner == 0 else "debrief_defeat", ""))
	var box := _find_vbox(game_over_panel)
	if box == null:
		return
	var t: Label = box.get_node("Title")
	var s: Label = box.get_node("Sub")
	if winner == 0:
		t.text = "VITÓRIA"
		t.add_theme_color_override("font_color", Color("#4CAF50"))
		s.text = "A base soviética foi destruída."
	else:
		t.text = "DERROTA"
		t.add_theme_color_override("font_color", Color("#F44336"))
		s.text = "Sua base foi aniquilada."
	s.text += "  ·  Tempo: %s" % _fmt_time(game.elapsed)

	# M15 — campanha: debriefing da missão + navegação (próxima/menu)
	if game.mode == "campaign":
		if game.campaign_debrief != "":
			s.text = game.campaign_debrief + "\n\nTempo: %s" % _fmt_time(game.elapsed)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.custom_minimum_size = Vector2(620, 0)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		if winner == 0 and game.mission_index + 1 < Missions.count(game.campaign):
			var nxt := Button.new()
			nxt.text = "Próxima missão ▸"
			nxt.custom_minimum_size = Vector2(240, 46)
			nxt.add_theme_font_size_override("font_size", 18)
			nxt.pressed.connect(func():
				game.mission_index += 1
				game.menu_page = "camp"
				get_tree().change_scene_to_file("res://scenes/menu.tscn"))
			row.add_child(nxt)
		var back := Button.new()
		back.text = "Menu principal"
		back.custom_minimum_size = Vector2(200, 46)
		back.add_theme_font_size_override("font_size", 18)
		back.pressed.connect(func():
			game.mode = "skirmish"
			game.menu_page = ""
			get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		row.add_child(back)


## M15 — lista de objetivos da missão (canto superior esquerdo).
func set_objectives(lines: Array) -> void:
	if obj_box == null:
		obj_box = VBoxContainer.new()
		obj_box.position = Vector2(12, 66)
		obj_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		obj_box.add_theme_constant_override("separation", 2)
		root.add_child(obj_box)
	for c in obj_box.get_children():
		c.queue_free()
	if lines.is_empty():
		obj_box.visible = false
		return
	var head := Label.new()
	head.text = "OBJETIVOS"
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", Color("#FFD54F"))
	head.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	head.add_theme_constant_override("outline_size", 4)
	obj_box.add_child(head)
	for line in lines:
		var l := Label.new()
		l.text = str(line)
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", 4)
		if str(line).begins_with("✓"):
			l.add_theme_color_override("font_color", Color("#7EE787"))
		elif str(line).begins_with("▸"):
			l.add_theme_color_override("font_color", Color("#E6EDF3"))
		else:
			l.add_theme_color_override("font_color", Color("#9AA4B2"))
		obj_box.add_child(l)
	obj_box.visible = true


func _find_vbox(n: Node) -> VBoxContainer:
	for c in n.get_children():
		if c is VBoxContainer:
			return c
		var r := _find_vbox(c)
		if r != null:
			return r
	return null


func _fmt_time(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	return "%02d:%02d" % [m, s]


# ===========================================================================
# Controles desenhados
# ===========================================================================
class PowerBar extends Control:
	var game = null
	var pulse := 0.0

	func _process(d: float) -> void:
		pulse = maxf(0.0, pulse - d * 1.6)
		queue_redraw()

	func _draw() -> void:
		var p: Dictionary = game.power_of(0)
		var ratio: float = p["ratio"]
		var deficit: float = p["deficit"]
		var col := Color("#4CAF50")
		if deficit >= 0.01:
			col = Color("#FF9800")
		if deficit >= 0.25:
			col = Color("#FF5252")
		if deficit >= 0.50:
			col = Color("#F44336")
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6), true)
		# altura = fração da demanda atendida
		var h := size.y * clampf(ratio, 0.0, 1.0)
		draw_rect(Rect2(0, size.y - h, size.x, h), col, true)
		# marca de 100% da demanda
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.25), false, 1.0)
		# pulso ao construir uma usina (fade-out branco + brilho da borda)
		if pulse > 0.0:
			var a := pulse * 0.35
			draw_rect(Rect2(0, size.y - h, size.x, h), Color(1, 1, 1, a), true)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 1.0, 0.7, pulse * 0.9),
				false, 2.0)


class Minimap extends Control:
	var game = null
	var world = null
	var camera = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _process(_d: float) -> void:
		queue_redraw()

	## escala uniforme: o minimapa é letterboxed e nunca distorce o mapa
	func _map_scale() -> float:
		return minf(size.x / float(World.W), size.y / float(World.H))

	func _map_offset() -> Vector2:
		var s := _map_scale()
		return Vector2((size.x - World.W * s) * 0.5, (size.y - World.H * s) * 0.5)

	func _world_at(pos: Vector2) -> Vector2:
		var s := _map_scale()
		return ((pos - _map_offset()) / s) * Grid.CELL

	func _draw() -> void:
		if world == null:
			return
		var s := _map_scale()
		var off := _map_offset()
		draw_rect(Rect2(Vector2.ZERO, size), Color("#1B2A19"), true)
		# terreno escurecido
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.16, 0.1, 0.5), true)
		# recursos
		var g: Grid = world.grid
		for i in g.resource.size():
			if g.resource[i] == 0 or g.resource_amount[i] <= 0:
				continue
			var x := i % g.width
			var y := int(i / g.width)
			var col := Color("#C9A227") if g.resource[i] == 1 else Color("#C77DFF")
			var rs := maxf(s * 1.4, 1.0)
			draw_rect(Rect2(off + Vector2(x, y) * s, Vector2(rs, rs)), col, true)
		# prédios
		for b in world.buildings:
			if not is_instance_valid(b) or not b.alive():
				continue
			if not world.is_visible_to_player(b):
				continue
			var col2 := Color("#4D90FE") if b.owner_id == 0 else Color("#EF5350")
			var o: Vector2i = b.cell_origin
			draw_rect(Rect2(off + Vector2(o.x, o.y) * s, Vector2(b.def.size) * s), col2, true)
		# unidades
		for u in world.units:
			if not is_instance_valid(u) or not u.alive():
				continue
			if not world.is_visible_to_player(u):
				continue
			var cell = u.position / Grid.CELL
			var col3 := Color("#4D90FE") if u.owner_id == 0 else Color("#EF5350")
			draw_rect(Rect2(off + cell * s, Vector2.ONE * maxf(s * 2.0, 1.5)), col3, true)
		# retângulo da câmera — só a área jogável (a sidebar e a barra
		# inferior cobrem o resto da tela, então desenhar o viewport inteiro
		# mentia sobre o que dá para ver). O canto superior esquerdo é
		# posição - metade da visão, não a posição.
		if camera != null:
			var vp_full: Vector2 = get_viewport_rect().size
			var play: Vector2 = camera.play_size()
			var tl_world: Vector2 = camera.position - vp_full * 0.5 / camera.zoom
			var tl_cell: Vector2 = tl_world / Grid.CELL
			draw_rect(Rect2(off + tl_cell * s, play / Grid.CELL * s),
					Color(1, 1, 1, 0.8), false, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.8), false, 1.0)

	func _gui_input(event: InputEvent) -> void:
		if camera == null or world == null:
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				camera.focus_on(_world_at(mb.position))
				accept_event()
		elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			camera.focus_on(_world_at(event.position))
