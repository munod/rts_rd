extends Camera2D
class_name RTSCamera
## Câmera RTS: rolagem por borda da tela + zoom com roda (GDD 05 §6).

const EDGE_MARGIN := 24.0
const EDGE_SPEED := 850.0
const KEY_SPEED := 850.0
const ZOOM_MIN := 0.45
const ZOOM_MAX := 2.2
const ZOOM_STEP := 1.15

var edge_enabled := true
var world_bounds := Rect2()
var target_zoom := Vector2.ONE


func _ready() -> void:
	target_zoom = zoom
	make_current()


func set_bounds(rect: Rect2) -> void:
	world_bounds = rect
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)


func _process(delta: float) -> void:
	var vp := get_viewport_rect().size
	var mouse := get_viewport().get_mouse_position()
	var dir := Vector2.ZERO

	if edge_enabled and mouse.x >= 0.0 and mouse.y >= 0.0 \
			and mouse.x <= vp.x and mouse.y <= vp.y:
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
		position += dir.normalized() * KEY_SPEED * delta / zoom.x

	if not zoom.is_equal_approx(target_zoom):
		zoom = zoom.lerp(target_zoom, minf(12.0 * delta, 1.0))

	clamp_to_world()


func clamp_to_world() -> void:
	if world_bounds.size == Vector2.ZERO:
		return
	var view := get_viewport_rect().size / zoom
	var min_pos := world_bounds.position
	var max_pos := world_bounds.end - view
	if max_pos.x < min_pos.x:
		min_pos.x = (world_bounds.position.x + world_bounds.end.x - view.x) * 0.5
		max_pos.x = min_pos.x
	if max_pos.y < min_pos.y:
		min_pos.y = (world_bounds.position.y + world_bounds.end.y - view.y) * 0.5
		max_pos.y = min_pos.y
	position.x = clampf(position.x, min_pos.x, max_pos.x)
	position.y = clampf(position.y, min_pos.y, max_pos.y)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				target_zoom = clamp_zoom(target_zoom * ZOOM_STEP)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				target_zoom = clamp_zoom(target_zoom / ZOOM_STEP)
				get_viewport().set_input_as_handled()


func clamp_zoom(z: Vector2) -> Vector2:
	var v := z
	if v.x < ZOOM_MIN or v.y < ZOOM_MIN:
		v = Vector2.ONE * ZOOM_MIN
	if v.x > ZOOM_MAX or v.y > ZOOM_MAX:
		v = Vector2.ONE * ZOOM_MAX
	return v


## Foca num ponto do mundo, com suavização.
func focus_on(pos: Vector2) -> void:
	position = pos
	clamp_to_world()
