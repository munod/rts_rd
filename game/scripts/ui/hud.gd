extends CanvasLayer
class_name Hud
## Interface estilo C&C (GDD 06): sidebar, barra de energia, minimapa,
## painel de seleção, mensagens e tela de fim de jogo.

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
var mode_box: HBoxContainer
var btn_repair: Button
var btn_sell: Button
var sel_box: VBoxContainer
var msg_label: Label
var msg_timer := 0.0
var game_over_panel: Control

var refresh_timer := 0.0
var build_buttons: Dictionary = {}
var unit_buttons: Dictionary = {}


func _ready() -> void:
	layer = 10
	_build_ui()
	game.notify_requested.connect(_on_notify)
	game.game_over.connect(_on_game_over)
	game.selection_changed.connect(func(_s): _refresh(true))


func _build_ui() -> void:
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# --- sidebar ---------------------------------------------------------
	side = Panel.new()
	side.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(side)
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_top = 0.0
	side.anchor_bottom = 1.0
	side.offset_left = -212.0
	side.offset_right = 0.0
	side.offset_top = 0.0
	side.offset_bottom = 0.0

	var side_box := VBoxContainer.new()
	side_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side_box.add_theme_constant_override("separation", 4)
	side.add_child(side_box)
	_apply_margin(side_box, 6)

	credits_label = Label.new()
	credits_label.add_theme_font_size_override("font_size", 22)
	credits_label.add_theme_color_override("font_color", Color("#FFD54F"))
	credits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side_box.add_child(credits_label)

	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 6)
	side_box.add_child(hbox)

	power_bar = PowerBar.new()
	power_bar.custom_minimum_size = Vector2(20, 0)
	power_bar.game = game
	hbox.add_child(power_bar)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	hbox.add_child(right)

	minimap = Minimap.new()
	minimap.custom_minimum_size = Vector2(178, 134)
	minimap.game = game
	minimap.world = world
	minimap.camera = camera
	right.add_child(minimap)

	var grids := HBoxContainer.new()
	grids.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grids.add_theme_constant_override("separation", 6)
	right.add_child(grids)

	var scroll_b := ScrollContainer.new()
	scroll_b.custom_minimum_size = Vector2(86, 0)
	scroll_b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_b.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grids.add_child(scroll_b)
	build_box = VBoxContainer.new()
	build_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_box.add_theme_constant_override("separation", 4)
	scroll_b.add_child(build_box)

	var scroll_u := ScrollContainer.new()
	scroll_u.custom_minimum_size = Vector2(86, 0)
	scroll_u.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_u.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grids.add_child(scroll_u)
	unit_box = VBoxContainer.new()
	unit_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_box.add_theme_constant_override("separation", 4)
	scroll_u.add_child(unit_box)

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

	# --- painel inferior ---------------------------------------------------
	bottom = Panel.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bottom)
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 0.0
	bottom.offset_right = -212.0
	bottom.offset_top = -92.0
	bottom.offset_bottom = 0.0

	sel_box = VBoxContainer.new()
	sel_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_margin(sel_box, 8)
	bottom.add_child(sel_box)

	# --- mensagens ---------------------------------------------------------
	msg_label = Label.new()
	msg_label.anchor_left = 0.0
	msg_label.anchor_right = 1.0
	msg_label.anchor_top = 0.0
	msg_label.offset_left = 14.0
	msg_label.offset_right = -226.0
	msg_label.offset_top = 10.0
	msg_label.offset_bottom = 40.0
	msg_label.add_theme_font_size_override("font_size", 17)
	msg_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(msg_label)

	_build_game_over()


func _apply_margin(c: Control, m: int) -> void:
	c.offset_left = m
	c.offset_top = m
	c.offset_right = -m
	c.offset_bottom = -m


func _mode_button(text: String, kind: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(62, 26)
	b.toggle_mode = true
	b.toggled.connect(func(on):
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
		b.custom_minimum_size = Vector2(80, 42)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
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
		b.custom_minimum_size = Vector2(80, 34)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_on_unit_pressed.bind(id))
		b.gui_input.connect(_on_unit_input.bind(id))
		unit_box.add_child(b)
		unit_buttons[id] = b


func _on_build_pressed(id: String) -> void:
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
	credits_label.text = "%d" % game.credits_of(0)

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


func _refresh(force := false) -> void:
	var q = build.current(0)
	var ready_id := build.ready_building(0)

	for id in build_buttons:
		var b: Button = build_buttons[id]
		var d: BuildingDef = game.building_def(id)
		var reason = game.building_unlocked(0, id)
		var afford = game.credits_of(0) >= d.cost
		var label := "%s\n$%d" % [d.display_name, d.cost]
		if q != null and q["id"] == id:
			if q["ready"]:
				label = "%s\nPRONTO" % d.display_name
			else:
				label = "%s\n%2d%%" % [d.display_name, int(build.progress_ratio(0) * 100)]
		b.text = label
		b.disabled = (reason != "" and (q == null or q["id"] != id)) or (not afford and (q == null or q["id"] != id))
		b.modulate = Color.WHITE if afford or (q != null and q["id"] == id) else Color(1, 0.55, 0.55)

	for id in unit_buttons:
		var b2: Button = unit_buttons[id]
		var d2: UnitDef = game.unit_def(id)
		var unlocked = game.unit_unlocked(0, id)
		var afford2 = game.credits_of(0) >= d2.cost
		var n := build.queued_count(0, id)
		var label2 := "%s\n$%d" % [d2.display_name, d2.cost]
		if n > 0:
			label2 = "%s ×%d\n$%d" % [d2.display_name, n, d2.cost]
		b2.text = label2
		b2.disabled = not unlocked or not afford2
		b2.modulate = Color.WHITE if afford2 else Color(1, 0.55, 0.55)

	_refresh_selection()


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


func _flat(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(2)
	return s


# ---------------------------------------------------------------------------
func _on_notify(text: String, kind: String) -> void:
	msg_label.text = text
	msg_timer = 3.0
	match kind:
		"error":
			msg_label.add_theme_color_override("font_color", Color("#FF5252"))
		"danger":
			msg_label.add_theme_color_override("font_color", Color("#FF8A65"))
		_:
			msg_label.add_theme_color_override("font_color", Color("#A5D6A7"))


func _build_game_over() -> void:
	game_over_panel = Control.new()
	game_over_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_over_panel.visible = false
	game_over_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(game_over_panel)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_over_panel.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_over_panel.add_child(center)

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
	restart.pressed.connect(func(): get_tree().reload_current_scene())
	box.add_child(restart)


func _on_game_over(winner: int) -> void:
	game_over_panel.visible = true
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

	func _process(_d: float) -> void:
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


class Minimap extends Control:
	var game = null
	var world = null
	var camera = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _process(_d: float) -> void:
		queue_redraw()

	func _map_scale() -> Vector2:
		return Vector2(size.x / float(World.W), size.y / float(World.H))

	func _draw() -> void:
		if world == null:
			return
		var s := _map_scale()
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
			draw_rect(Rect2(Vector2(x, y) * s, s * 1.4), col, true)
		# prédios
		for b in world.buildings:
			if not is_instance_valid(b) or not b.alive():
				continue
			if not world.is_visible_to_player(b):
				continue
			var col2 := Color("#4D90FE") if b.owner_id == 0 else Color("#EF5350")
			var o: Vector2i = b.cell_origin
			draw_rect(Rect2(Vector2(o.x, o.y) * s, Vector2(b.def.size) * s), col2, true)
		# unidades
		for u in world.units:
			if not is_instance_valid(u) or not u.alive():
				continue
			if not world.is_visible_to_player(u):
				continue
			var cell = u.position / Grid.CELL
			var col3 := Color("#4D90FE") if u.owner_id == 0 else Color("#EF5350")
			draw_rect(Rect2(cell * s, Vector2.ONE * 2.0), col3, true)
		# retângulo da câmera
		if camera != null:
			var vp = get_viewport_rect().size / camera.zoom
			var tl = camera.position / Grid.CELL
			draw_rect(Rect2(tl * s, vp / Grid.CELL * s), Color(1, 1, 1, 0.8), false, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.8), false, 1.0)

	func _gui_input(event: InputEvent) -> void:
		if camera == null or world == null:
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				var rel := mb.position / size
				var cell := Vector2(rel.x * World.W, rel.y * World.H)
				camera.focus_on(cell * Grid.CELL)
				accept_event()
		elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var rel2 = event.position / size
			camera.focus_on(Vector2(rel2.x * World.W, rel2.y * World.H) * Grid.CELL)
