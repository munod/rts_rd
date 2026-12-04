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
## Faixa da tela ocupada pela HUD (sidebar à direita + painel inferior).
## Vem de Hud.hud_size(); com ZERO a câmera se comporta como antes.
var hud_size := Vector2.ZERO

var _dragging := false
var _drag_last := Vector2.ZERO
var _anchor_world := Vector2.ZERO
var _anchor_active := false
var _shake := 0.0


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
	var z := maxf(zoom.x, 0.05)
	var vp := get_viewport_rect().size
	# Distância do CENTRO da visão até cada borda da ÁREA JOGÁVEL.
	# A visão é a tela inteira, mas a sidebar cobre a direita e o painel
	# inferior cobre o embaixo. Sem descontar, o canto do mundo parava
	# embaixo da HUD — invisível e sem clique — porque o clamp alinhava a
	# borda do mundo com a borda da TELA.
	var half_l := vp * 0.5 / z
	var half_r := (vp * 0.5 - hud_size) / z
	var min_pos := world_bounds.position + half_l
	var max_pos := world_bounds.end - half_r
	var center := world_bounds.position + world_bounds.size * 0.5
	if max_pos.x <= min_pos.x:
		min_pos.x = center.x
		max_pos.x = center.x
	if max_pos.y <= min_pos.y:
		min_pos.y = center.y
		max_pos.y = center.y
	position.x = clampf(position.x, min_pos.x, max_pos.x)
	position.y = clampf(position.y, min_pos.y, max_pos.y)


## Retângulo da tela que não está coberto pela HUD (origem em 0,0).
func play_size() -> Vector2:
	var vp := get_viewport_rect().size
	return Vector2(maxf(vp.x - hud_size.x, 1.0), maxf(vp.y - hud_size.y, 1.0))


## Direção de rolagem pela borda, já limitada à área jogável.
## Função pura (sem estado) para poder ser testada.
##
## Por que não usar a borda da TELA: a borda direita é sempre a sidebar e a
## borda de baixo é sempre o painel inferior — ambos `MOUSE_FILTER_STOP`, e
## `_over_hud()` devolvia `true` em cima deles, então a rolagem para direita
## e para baixo simplesmente nunca acontecia (só esquerda e cima funcionavam).
func edge_scroll_dir(mouse: Vector2) -> Vector2:
	var play := play_size()
	if mouse.x < 0.0 or mouse.y < 0.0 or mouse.x > play.x or mouse.y > play.y:
		return Vector2.ZERO
	var dir := Vector2.ZERO
	if mouse.x <= EDGE_MARGIN:
		dir.x = -1.0
	elif mouse.x >= play.x - EDGE_MARGIN:
		dir.x = 1.0
	if mouse.y <= EDGE_MARGIN:
		dir.y = -1.0
	elif mouse.y >= play.y - EDGE_MARGIN:
		dir.y = 1.0
	return dir


func _process(delta: float) -> void:
	var vp := get_viewport_rect().size
	var mouse := get_viewport().get_mouse_position()
	var dir := Vector2.ZERO

	# borda da área jogável só rola quando o mouse NÃO está sobre um painel
	# da HUD. `edge_scroll_dir` já devolve ZERO fora da área jogável, então
	# rolar para direita/baixo voltou a funcionar (a borda da TELA estava
	# sempre sob a sidebar/painel inferior).
	if edge_enabled and not _dragging and _mouse_in_viewport(mouse, vp):
		if not _over_hud():
			dir += edge_scroll_dir(mouse)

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

	# screen shake (M11): decai ~0,1 s e zera o offset ao terminar
	if _shake > 0.01:
		_shake = maxf(0.0, _shake - delta * 14.0)
		offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO


## Treme a câmera (px). Chamado nas mortes — intensidade proporcional.
## Desligável nas Opções (Tremor de câmera).
func shake(amount: float) -> void:
	if not OptionsMenuInstance.shake:
		return
	_shake = maxf(_shake, amount)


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
