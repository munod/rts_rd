extends Camera2D
class_name RTSCamera
## Câmera RTS (GDD 05 §6):
##  - rolagem pela borda da tela (ignorando a sidebar/painéis da HUD)
##  - setas do teclado
##  - arrastar com o botão do meio
##  - zoom na roda, ancorado na posição do cursor
## O limite do mundo é aplicado pelos `limit_*` do próprio Camera2D
## (ele sabe centralizar quando a tela de visão é maior que o mapa).

const EDGE_MARGIN := 24.0
const PAN_SPEED := 950.0
const ZOOM_MIN := 0.45
const ZOOM_MAX := 2.2
const ZOOM_STEP := 1.15

var edge_enabled := true
var world_bounds := Rect2()
var target_zoom := Vector2.ONE

var _dragging := false
var _drag_last := Vector2.ZERO
var _anchor_world := Vector2.ZERO
var _anchor_active := false


func _ready() -> void:
	target_zoom = zoom
	make_current()


func set_bounds(rect: Rect2) -> void:
	# Não usamos limit_* do Camera2D: eles só ajustam a renderização e não
	# tocam em `position`, o que fazia a entrada "morrer" na borda.
	# O clamp é feito por nós, interpretando `position` como CENTRO da visão.
	world_bounds = rect
	limit_left = -10000000
	limit_top = -10000000
	limit_right = 10000000
	limit_bottom = 10000000


## Clampa a câmera (centro da visão) dentro do mundo.
func clamp_to_world() -> void:
	if world_bounds.size == Vector2.ZERO:
		return
	var view := get_viewport_rect().size / maxf(zoom.x, 0.05)
	var half := view * 0.5
	var min_pos := world_bounds.position + half
	var max_pos := world_bounds.end - half
	var center := world_bounds.position + world_bounds.size * 0.5
	if max_pos.x <= min_pos.x:
		min_pos.x = center.x
		max_pos.x = center.x
	if max_pos.y <= min_pos.y:
		min_pos.y = center.y
		max_pos.y = center.y
	position.x = clampf(position.x, min_pos.x, max_pos.x)
	position.y = clampf(position.y, min_pos.y, max_pos.y)


func _process(delta: float) -> void:
	var vp := get_viewport_rect().size
	var mouse := get_viewport().get_mouse_position()
	var dir := Vector2.ZERO

	# borda da tela só rola quando o mouse NÃO está sobre um painel da HUD
	if edge_enabled and not _dragging and _mouse_in_viewport(mouse, vp):
		if not _over_hud():
			if mouse.x <= EDGE_MARGIN:
				dir.x -= 1.0
			elif mouse.x >= vp.x - EDGE_MARGIN:
				dir.x += 1.0
			if mouse.y <= EDGE_MARGIN:
				dir.y -= 1.0
			elif mouse.y >= vp.y - EDGE_MARGIN:
				dir.y += 1.0

	if Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0

	if dir != Vector2.ZERO:
		_anchor_active = false
		position += dir.normalized() * PAN_SPEED * delta / maxf(zoom.x, 0.05)

	if not zoom.is_equal_approx(target_zoom):
		zoom = zoom.lerp(target_zoom, minf(14.0 * delta, 1.0))
		if _anchor_active:
			# mantém o ponto do mundo que estava sob o cursor no cursor
			position = _anchor_world - (mouse - vp * 0.5) / maxf(zoom.x, 0.05)
		if zoom.is_equal_approx(target_zoom):
			_anchor_active = false

	clamp_to_world()


func _mouse_in_viewport(mouse: Vector2, vp: Vector2) -> bool:
	return mouse.x >= 0.0 and mouse.y >= 0.0 and mouse.x <= vp.x and mouse.y <= vp.y


func _over_hud() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered == null:
		return false
	return hovered.mouse_filter == Control.MOUSE_FILTER_STOP


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					_start_zoom(1.0 / ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					_start_zoom(ZOOM_STEP)
			MOUSE_BUTTON_MIDDLE:
				_dragging = mb.pressed
				_drag_last = mb.position
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var delta_screen := mm.position - _drag_last
		_drag_last = mm.position
		_anchor_active = false
		position -= delta_screen / maxf(zoom.x, 0.05)
		get_viewport().set_input_as_handled()


func _start_zoom(factor: float) -> void:
	var vp := get_viewport_rect().size
	var mouse := get_viewport().get_mouse_position()
	_anchor_world = position + (mouse - vp * 0.5) / maxf(zoom.x, 0.05)
	_anchor_active = true
	target_zoom = clamp_zoom(target_zoom * Vector2.ONE * factor)
	get_viewport().set_input_as_handled()


func clamp_zoom(z: Vector2) -> Vector2:
	var v := z
	if v.x < ZOOM_MIN or v.y < ZOOM_MIN:
		v = Vector2.ONE * ZOOM_MIN
	if v.x > ZOOM_MAX or v.y > ZOOM_MAX:
		v = Vector2.ONE * ZOOM_MAX
	return v


## Foca num ponto do mundo (já entra clampado).
func focus_on(pos: Vector2) -> void:
	_anchor_active = false
	position = pos
	clamp_to_world()


## Distância da visão atual em células do mundo (para testes).
func view_size() -> Vector2:
	return get_viewport_rect().size / maxf(zoom.x, 0.05)
