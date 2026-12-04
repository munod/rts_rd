extends CanvasLayer
class_name InputController
## Seleção, ordens e modos (GDD 05 §6). Desenha a caixa de seleção na UI.

enum Mode { NORMAL, PLACE, ATTACK_MOVE, SELL, REPAIR }

var game = null
var world = null
var camera: RTSCamera = null
var build: BuildSystem = null
var hud = null
var overlay: Control = null

var mode: int = Mode.NORMAL
var drag_active := false
var drag_start_screen := Vector2.ZERO
var drag_current_screen := Vector2.ZERO
var pending_building := ""
var _cursor_shape := -1   # última forma de cursor aplicada (M14/identidade)
var place_dismissed := false

## Override da posição do mouse (usado por testes automatizados; INF = desativado).
var mouse_override := Vector2(INF, INF)

var selection_array: Array = []


func _ready() -> void:
	layer = 20
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	# cursores do Protocolo 96 (SpriteCook) nas formas nativas do Godot:
	# seta normal, mira (modo ataque/posicionamento) e proibido (local inválido)
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(
			preload("res://assets/ui/cursors/arrow.png") as Texture2D,
			Input.CURSOR_ARROW, Vector2(2, 1))
		Input.set_custom_mouse_cursor(
			preload("res://assets/ui/cursors/target.png") as Texture2D,
			Input.CURSOR_CROSS, Vector2(16, 16))
		Input.set_custom_mouse_cursor(
			preload("res://assets/ui/cursors/blocked.png") as Texture2D,
			Input.CURSOR_FORBIDDEN, Vector2(16, 16))
		Input.set_custom_mouse_cursor(
			preload("res://assets/ui/cursors/move.png") as Texture2D,
			Input.CURSOR_MOVE, Vector2(16, 16))


func world_mouse() -> Vector2:
	if mouse_override.x != INF:
		return mouse_override
	return world.get_global_mouse_position()


func screen_mouse() -> Vector2:
	return get_viewport().get_mouse_position()


func _process(_delta: float) -> void:
	# modo de posicionamento automático quando o prédio fica pronto
	var ready := build.ready_building(0)
	if ready != "" and not place_dismissed:
		pending_building = ready
		if mode != Mode.PLACE:
			mode = Mode.PLACE
	elif ready == "" and mode == Mode.PLACE:
		pending_building = ""
		mode = Mode.NORMAL
		place_dismissed = false

	_atualiza_cursor()

	if mode == Mode.PLACE:
		world.ghost.origin = world.grid.cell_of(world_mouse())
		world.ghost.id = pending_building
		world.ghost.queue_redraw()
	elif world.ghost.id != "":
		world.ghost.id = ""
		world.ghost.queue_redraw()

	if drag_active:
		drag_current_screen = screen_mouse()
	overlay.queue_redraw()


## Clique no ícone da sidebar reabre o posicionamento.
func resume_place() -> void:
	place_dismissed = false
	var ready := build.ready_building(0)
	if ready != "":
		pending_building = ready
		mode = Mode.PLACE


## Cursor contextual (identidade Protocolo 96): seta normal; mira em modo
## de ataque/posicionamento; proibido onde o prédio não encaixa.
func _atualiza_cursor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var shape := Input.CURSOR_ARROW
	if pending_building != "":
		shape = Input.CURSOR_CROSS
		var cell: Vector2i = world.grid.cell_of(world_mouse())
		if not world.can_place(pending_building, cell, 0):
			shape = Input.CURSOR_FORBIDDEN
	elif mode != Mode.NORMAL:
		shape = Input.CURSOR_CROSS
	if shape != _cursor_shape:
		_cursor_shape = shape
		Input.set_default_cursor_shape(shape)


func set_mode(m: int) -> void:
	if m != mode and m != Mode.NORMAL:
		match m:
			Mode.ATTACK_MOVE:
				game.notify("Attack-move: clique no destino", "info")
			Mode.SELL:
				game.notify("Modo vender: clique num prédio seu", "info")
			Mode.REPAIR:
				game.notify("Modo reparar: clique num prédio seu", "info")
	mode = m
	if m != Mode.PLACE:
		world.ghost.id = ""
		world.ghost.queue_redraw()


func cancel_mode() -> void:
	if mode == Mode.PLACE:
		place_dismissed = true
		pending_building = ""
	mode = Mode.NORMAL
	world.ghost.id = ""
	world.ghost.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed:
			return
		if k.keycode >= KEY_1 and k.keycode <= KEY_9:
			var gi := int(k.keycode) - int(KEY_1)
			if k.ctrl_pressed:
				game.assign_group(gi, game.selection)
			else:
				game.select_group(gi, k.shift_pressed)
			get_viewport().set_input_as_handled()
			return

		match k.keycode:
			KEY_ESCAPE:
				cancel_mode()
				game.clear_selection()
			KEY_A:
				if not game.selected_units().is_empty():
					set_mode(Mode.ATTACK_MOVE)
			KEY_S:
				for u in game.selected_units():
					u.order_stop()
				set_mode(Mode.NORMAL)
			KEY_H:
				var yard = game.buildings_of_id(0, "conyard")
				if not yard.is_empty():
					camera.focus_on(yard[0].position)
			KEY_R:
				set_mode(Mode.REPAIR if mode != Mode.REPAIR else Mode.NORMAL)
			KEY_X:
				set_mode(Mode.SELL if mode != Mode.SELL else Mode.NORMAL)
			KEY_E:
				if not game.selected_units().is_empty():
					for u in game.selected_units():
						if u.def.role == "engineer":
							pass
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_on_left_press()
			else:
				_on_left_release()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_on_right_press()


# ---------------------------------------------------------------------------
func _on_left_press() -> void:
	match mode:
		Mode.PLACE:
			_try_place()
		Mode.SELL:
			var b = _pick_building(world_mouse())
			if b != null and b.owner_id == 0:
				b.start_sell()
			set_mode(Mode.NORMAL)
		Mode.REPAIR:
			var b2 = _pick_building(world_mouse())
			if b2 != null and b2.owner_id == 0:
				b2.repairing = true
			set_mode(Mode.NORMAL)
		Mode.ATTACK_MOVE:
			_issue_attack_move()
			set_mode(Mode.NORMAL)
		_:
			drag_active = true
			drag_start_screen = screen_mouse()
			drag_current_screen = drag_start_screen


func _on_left_release() -> void:
	if not drag_active:
		return
	drag_active = false
	var a := drag_start_screen
	var b := screen_mouse()
	if (a - b).length() < 6.0:
		_click_select(world_mouse())
	else:
		_marquee_select(a, b)


func _on_right_press() -> void:
	match mode:
		Mode.PLACE:
			cancel_mode()
		Mode.ATTACK_MOVE:
			_issue_attack_move()
			set_mode(Mode.NORMAL)
		_:
			_issue_order()


# ---------------------------------------------------------------------------
func _click_select(pos: Vector2) -> void:
	var hit = _pick(pos)
	if hit == null:
		game.clear_selection()
		return
	var ctrl := Input.is_physical_key_pressed(KEY_SHIFT)
	if ctrl:
		var sel = game.selection.duplicate()
		if sel.has(hit):
			sel.erase(hit)
		else:
			sel.append(hit)
		game.set_selection(sel)
	else:
		game.set_selection([hit])


func _marquee_select(a_screen: Vector2, b_screen: Vector2) -> void:
	var ct = world.get_canvas_transform()
	var ra = ct.affine_inverse() * a_screen
	var rb = ct.affine_inverse() * b_screen
	var rect := Rect2(Vector2(minf(ra.x, rb.x), minf(ra.y, rb.y)),
			Vector2(absf(ra.x - rb.x), absf(ra.y - rb.y)))
	if rect.size.x < 3.0 or rect.size.y < 3.0:
		return

	var picked := []
	for u in world.units:
		if not is_instance_valid(u) or not u.alive():
			continue
		if u.owner_id != 0:
			continue
		if rect.has_point(u.position):
			picked.append(u)
	if picked.is_empty():
		# prédios: só seleção unitária
		var b = _pick(rect.position)
		if b != null and b.owner_id == 0:
			game.set_selection([b])
		return
	if Input.is_physical_key_pressed(KEY_SHIFT):
		for p in picked:
			if not game.selection.has(p):
				game.selection.append(p)
		game.set_selection(game.selection)
	else:
		game.set_selection(picked)


func _pick(pos: Vector2):
	# unidades primeiro (menor área)
	var best = null
	var best_d := INF
	for u in world.units:
		if not is_instance_valid(u) or not u.alive():
			continue
		if u.owner_id != 0 and not world.is_visible_to_player(u):
			continue
		var d := pos.distance_to(u.position)
		if d <= u.radius() + 6.0 and d < best_d:
			best = u
			best_d = d
	if best != null:
		return best
	for b in world.buildings:
		if not is_instance_valid(b) or not b.alive():
			continue
		if b.owner_id != 0 and not world.is_visible_to_player(b):
			continue
		if b.rect_px().has_point(pos):
			return b
	return null


func _pick_building(pos: Vector2):
	for b in world.buildings:
		if not is_instance_valid(b) or not b.alive():
			continue
		if b.owner_id != 0 and not world.is_visible_to_player(b):
			continue
		if b.rect_px().has_point(pos):
			return b
	return null


# ---------------------------------------------------------------------------
func _issue_order() -> void:
	var units_sel = game.selected_units()
	if units_sel.is_empty():
		var b = game.selected_building()
		if b != null and b.owner_id == 0:
			# rally point do prédio
			b.rally = world_mouse()
			b.queue_redraw()
		return

	var pos := world_mouse()
	var target = _pick(pos)

	# sobre inimigo → atacar
	if target != null:
		var enemy = target.owner_id != 0
		if enemy:
			for u in units_sel:
				u.order_attack(target)
			return

	# Destino bloqueado (prédio/rocha) é ajustado UMA vez, aqui. Sem isso cada
	# unidade reajustava sozinha e todas convergiam para a mesma célula →
	# empilhada no canto do prédio.
	var cell: Vector2i = world.grid.cell_of(pos)
	if not world.grid.is_walkable(cell):
		var alt: Vector2i = world.grid.nearest_walkable(cell, 10)
		if alt.x >= 0:
			pos = world.grid.center(alt)

	# sobre coletor parado → limpa a coleta para ele voltar a buscar
	for u in units_sel:
		if u.def.harvests:
			u.dock = null
			u.harvest_cell = Vector2i(-1, -1)
	_formation_order(units_sel, pos)


## Formação em espiral a partir do ponto (GDD 05 §2.3) — delegada ao World
## para o jogador e a IA usarem a MESMA lógica (espaçamento por tamanho).
func _formation_order(units_sel: Array, pos: Vector2, attack := false) -> void:
	if units_sel.is_empty():
		return
	world.order_formation(units_sel, pos, attack)

func _issue_attack_move() -> void:
	var units_sel = game.selected_units()
	if units_sel.is_empty():
		return
	var pos := world_mouse()
	var target = _pick(pos)
	if target != null and target.owner_id != 0:
		for u in units_sel:
			u.order_attack(target)
		return

	# Mesmo ajuste de destino do move normal (uma única vez)…
	var cell: Vector2i = world.grid.cell_of(pos)
	if not world.grid.is_walkable(cell):
		var alt: Vector2i = world.grid.nearest_walkable(cell, 10)
		if alt.x >= 0:
			pos = world.grid.center(alt)

	# …e FORMAÇÃO também no attack-move. Sem isso todas as unidades apontavam
	# para o mesmo ponto e chegavam amontoadas — era aí que nascia o empilhamento.
	_formation_order(units_sel, pos, true)


func _try_place() -> void:
	var origin = world.grid.cell_of(world_mouse())
	var reason = world.placement_reason(origin, 0)
	if reason != "":
		game.notify(reason, "error")
		return
	if not world.can_place(pending_building, origin):
		game.notify("Não é possível construir aqui", "error")
		return
	world.spawn_building(pending_building, 0, origin, false)
	build.place(0)
	AudioManager.play_sfx("place_build")
	pending_building = ""
	mode = Mode.NORMAL
	world.ghost.id = ""
	world.ghost.queue_redraw()


# ---------------------------------------------------------------------------
# Desenho da caixa de seleção (espaço de tela)
# ---------------------------------------------------------------------------
func _draw_overlay() -> void:
	if not drag_active:
		return
	var a := drag_start_screen
	var b := drag_current_screen
	var rect := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)),
			Vector2(absf(a.x - b.x), absf(a.y - b.y)))
	overlay.draw_rect(rect, Color(0.37, 0.91, 1.0, 0.12), true)
	overlay.draw_rect(rect, Color(0.37, 0.91, 1.0, 0.9), false, 1.5)
