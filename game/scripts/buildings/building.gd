extends Node2D
class_name Building
## Estrutura. Posição = centro do retângulo de células que ocupa.

signal produced(building: Building, unit_id: String)
signal died(building: Node)

enum S { ERIGINDO, ATIVO, VENDENDO, DEAD }

const ERECT_TIME := 1.5

var def: BuildingDef
var owner_id := 0
var hp := 100.0
var state: int = S.ERIGINDO
var cell_origin := Vector2i.ZERO
var is_selected := false

var rally := Vector2.ZERO
var queue: Array[String] = []
var progress := 0.0
var _smoke_t := 0.0

var fire_cooldown := 0.0
var acquire_timer := 0.0
var target: Node2D = null

var sell_timer := 0.0
var repairing := false

var world = null
var game = null

var _cells: Array[Vector2i] = []


static func create(building_id: String, pid: int, origin: Vector2i, p_world, p_game) -> Building:
	var b := Building.new()
	b.def = p_game.building_def(building_id)
	b.owner_id = pid
	b.hp = b.def.max_hp * p_game.hp_mult(pid)
	b.cell_origin = origin
	b.world = p_world
	b.game = p_game
	return b


func _ready() -> void:
	z_index = 5
	compute_cells()
	position = world.grid.center(cell_origin + def.size / 2) if world != null else position
	rally = position + Vector2(0, 24)
	queue_redraw()


func compute_cells() -> void:
	_cells.clear()
	for x in range(def.size.x):
		for y in range(def.size.y):
			_cells.append(Vector2i(cell_origin.x + x, cell_origin.y + y))


func cells() -> Array[Vector2i]:
	return _cells


func rect_cells() -> Rect2i:
	return Rect2i(cell_origin, def.size)


func rect_px() -> Rect2:
	var topLeft := Vector2(cell_origin.x * Grid.CELL, cell_origin.y * Grid.CELL)
	return Rect2(topLeft, Vector2(def.size) * float(Grid.CELL))


func is_unit() -> bool:
	return false


func is_building() -> bool:
	return true


func alive() -> bool:
	return state != S.DEAD


func is_active() -> bool:
	return state == S.ATIVO


func radius() -> float:
	return float(maxi(def.size.x, def.size.y)) * Grid.CELL * 0.5


func set_selected(v: bool) -> void:
	if is_selected == v:
		return
	is_selected = v
	queue_redraw()


## Ponto de saída (unidades nascem aqui) — GDD 05 §3.1
func exit_position() -> Vector2:
	var ex := cell_origin.x + int(def.size.x / 2)
	var ey := cell_origin.y + def.size.y
	if not world.grid.is_walkable(Vector2i(ex, ey)):
		ey = cell_origin.y + def.size.y - 1
		ex = cell_origin.x + def.size.x
	return world.grid.center(Vector2i(ex, ey))


## Ponto onde coletores descarregam
func dock_position() -> Vector2:
	var c := Vector2i(cell_origin.x - 1, cell_origin.y + def.size.y)
	if world.grid.is_walkable(c):
		return world.grid.center(c)
	c = Vector2i(cell_origin.x + def.size.x, cell_origin.y + def.size.y - 1)
	if world.grid.is_walkable(c):
		return world.grid.center(c)
	return exit_position()


# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if state == S.DEAD:
		return

	if state == S.ERIGINDO:
		progress += delta
		queue_redraw()
		if progress >= ERECT_TIME:
			state = S.ATIVO
			progress = 0.0
			if owner_id == 0:
				game.notify("Construção concluída: " + def.display_name, "ok")
				AudioManager.play_sfx("build_done")
				AudioManager.play_eva("construcao_pronta")
			game.building_ready.emit(owner_id, def.id)
			queue_redraw()
		return

	if state == S.VENDENDO:
		sell_timer += delta
		if sell_timer >= 2.0:
			world.on_building_died(self, true)
			state = S.DEAD
			queue_free()
		return

	# fumaça quando abaixo de 50% de HP (prédio danificado)
	_smoke_t -= delta
	if hp < def.max_hp * 0.5 and world != null and world.fx != null \
			and _smoke_t <= 0.0:
		_smoke_t = 0.6
		world.fx.spawn("smoke", position, 1.4)

	_combat_tick(delta)
	_production_tick(delta)

	if repairing and hp < def.max_hp:
		var amount: float = minf(30.0 * delta, def.max_hp - hp)
		var cost := amount * 0.5
		if game.credits_of(owner_id) >= cost:
			game.spend(owner_id, int(ceil(cost)))
			hp = minf(def.max_hp, hp + amount)
			queue_redraw()
		else:
			repairing = false


# --- produção de unidades ---------------------------------------------------
func _production_tick(delta: float) -> void:
	if queue.is_empty() or not is_active():
		return
	if not game.has_power(owner_id) and def.produces.size() > 0:
		# déficit grave: produção quase parada (aplicado pelo multiplicador)
		pass
	var speed_mult: float = game.power_speed_mult(owner_id)
	var total: float = game.unit_def(queue[0]).build_time
	progress += delta * speed_mult
	if progress >= total:
		progress = 0.0
		var unit_id: String = queue.pop_front()
		var u = world.spawn_unit(unit_id, owner_id, world.grid.cell_of(exit_position()))
		if u != null:
			u.order_move(rally)
		produced.emit(self, unit_id)
		queue_redraw()


func enqueue_unit(unit_id: String) -> bool:
	queue.append(unit_id)
	queue_redraw()
	return true


func cancel_last_unit() -> void:
	if queue.is_empty():
		return
	var id: String = queue.pop_back()
	game.add_credits(owner_id, game.unit_def(id).cost)
	queue_redraw()


## Unidade que este prédio sabe produzir
func can_produce(unit_id: String) -> bool:
	return def.produces.has(unit_id)


# --- combate de defesa ------------------------------------------------------
func _combat_tick(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta
	acquire_timer -= delta

	if not def.is_defense or not is_active():
		return
	if not game.has_power(owner_id):
		return
	if target != null and (not is_instance_valid(target) or not target.alive() or target == self):
		target = null

	if target == null and acquire_timer <= 0.0:
		acquire_timer = 0.3
		target = world.acquire_target(self)

	if target == null:
		return

	var reach := (def.attack_range * Grid.CELL) + radius() + _target_radius()
	if position.distance_to(target.position) > reach:
		return
	if fire_cooldown <= 0.0:
		fire_cooldown = def.cooldown
		world.perform_attack(self, target, def.weapon, def.damage, def.splash)


func _target_radius() -> float:
	if target != null and target.has_method("radius"):
		return target.radius()
	return 10.0


# --- dano / morte -----------------------------------------------------------
func take_damage(amount: float, weapon: String, attacker: Node2D) -> void:
	if not alive():
		return
	hp -= amount * Content.multiplier(weapon, "building")
	queue_redraw()
	if owner_id == 0 and randf() < 0.15:
		game.notify("Base sob ataque!", "danger")
	if hp <= 0.0:
		world.on_building_died(self, false)
		state = S.DEAD
		died.emit(self)
		if is_selected:
			game.set_selection([])
		queue_free()


func one_hit_infantry() -> bool:
	return false


func start_sell() -> void:
	if state != S.ATIVO and state != S.ERIGINDO:
		return
	state = S.VENDENDO
	sell_timer = 0.0
	game.refund(owner_id, int(def.cost * 0.5))
	queue_redraw()


# ---------------------------------------------------------------------------
func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * a)


func _draw() -> void:
	if state == S.DEAD:
		return
	# inimigos fora da visão não são desenhados (GDD 05 §5)
	if world != null and not world.is_visible_to_player(self):
		return
	var col := Color("#3D7BD6") if game.player_faction(owner_id) == "allied" else Color("#C63A32")
	var rect := Rect2(-rect_px().size * 0.5, rect_px().size)
	var alpha := 1.0
	if state == S.ERIGINDO:
		alpha = clampf(progress / ERECT_TIME, 0.25, 1.0)
	elif state == S.VENDENDO:
		alpha = 0.45 + 0.35 * sin(sell_timer * 22.0)

	var base := _c(col.darkened(0.25), alpha)
	var body := _c(col.lightened(0.05), alpha)
	var tex := SpriteBank.building_texture(def.id)

	# sombra projetada deslocada (profundidade no top-down)
	var shadow := rect.grow(3.0)
	shadow.position += Vector2(5, 6)
	draw_rect(shadow, Color(0, 0, 0, 0.30 * alpha), true)
	# sombra + planta do terreno (marca o footprint e a facção)
	draw_rect(rect.grow(2.0), Color(0, 0, 0, 0.35 * alpha), true)
	draw_rect(rect, _c(col.darkened(0.6), alpha * 0.6), true)
	draw_rect(rect, _c(col, alpha * 0.9), false, 1.0)

	if tex != null:
		# sprite centrado no footprint, sem esticar (3×2 mantém 32px centrais)
		var tsize := tex.get_size()
		draw_texture_rect(tex, Rect2(-tsize * 0.5, tsize), false, Color(1, 1, 1, alpha))
	else:
		# placeholder procedural (usado quando o PNG ainda não existe)
		draw_rect(rect, body, true)
		draw_rect(rect, Color(0, 0, 0, 0.75 * alpha), false, 2.0)
		draw_rect(rect.grow(-5.0), base, true)
		match def.id:
			"power", "apower":
				draw_circle(Vector2.ZERO, rect.size.x * 0.16, _c(Color("#FFB300"), alpha))
				draw_circle(Vector2.ZERO, rect.size.x * 0.09, _c(Color("#FFF176"), alpha))
			"refinery":
				draw_rect(Rect2(-rect.size.x * 0.3, -rect.size.y * 0.1, rect.size.x * 0.6, rect.size.y * 0.25), _c(Color("#C9A227"), alpha), true)
			"silo":
				draw_circle(Vector2.ZERO, rect.size.x * 0.22, _c(Color("#C9A227"), alpha))
			"radar":
				draw_arc(Vector2.ZERO, rect.size.x * 0.24, 0, TAU, 16, _c(Color("#8ED8FF"), alpha), 2.0, true)
			"tesla":
				draw_polyline(PackedVector2Array([Vector2(0, -10), Vector2(-5, 4), Vector2(5, -3), Vector2(0, 10)]),
					_c(Color("#8ED8FF"), alpha), 2.0)
			"pillbox", "turret", "flametower":
				draw_circle(Vector2.ZERO, rect.size.x * 0.2, Color(0, 0, 0, 0.5 * alpha))
			_:
				draw_rect(Rect2(-rect.size.x * 0.22, -rect.size.y * 0.22, rect.size.x * 0.44, rect.size.y * 0.44),
					Color(0, 0, 0, 0.35 * alpha), true)

	# defesa desligada por energia
	if def.is_defense and is_active() and not game.has_power(owner_id):
		draw_rect(rect, Color(1, 0.85, 0.2, 0.5), false, 3.0)

	# barras
	if is_selected:
		var r := rect.grow(4.0)
		draw_rect(r, Color(0, 0, 0, 0.8), false, 1.5)
		var sel := Color("#5FE8FF") if owner_id == 0 else Color("#FFC24D")
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), sel, true)
		# alcance da torre (só defesas têm attack_range > 0)
		if def.attack_range > 0.0:
			var rr := def.attack_range * Grid.CELL + radius()
			var ac := Color("#5FE8FF") if owner_id == 0 else Color("#FFC24D")
			ac.a = 0.35
			draw_arc(Vector2.ZERO, rr, 0, TAU, 40, ac, 1.0, true)

	if hp < def.max_hp or is_selected:
		var w := rect.size.x
		var y := -rect.size.y * 0.5 - 9.0
		draw_rect(Rect2(-w * 0.5, y, w, 4.0), Color(0, 0, 0, 0.6), true)
		var ratio := clampf(hp / def.max_hp, 0.0, 1.0)
		var hcol := Color("#4CAF50") if ratio > 0.5 else (Color("#FFC107") if ratio > 0.25 else Color("#F44336"))
		draw_rect(Rect2(-w * 0.5, y, w * ratio, 4.0), hcol, true)

	if state == S.ERIGINDO:
		var w := rect.size.x
		var y := -rect.size.y * 0.5 - 15.0
		draw_rect(Rect2(-w * 0.5, y, w, 4.0), Color(0, 0, 0, 0.6), true)
		draw_rect(Rect2(-w * 0.5, y, w * clampf(progress / ERECT_TIME, 0, 1), 4.0), Color("#FFB300"), true)

	# dano
	if hp < def.max_hp * 0.3 and is_active():
		draw_circle(Vector2(rect.size.x * 0.25, -rect.size.y * 0.2), 4.0, Color(1, 0.5, 0.1, 0.7))

	# fila de produção
	if queue.size() > 0 and is_active():
		var total: float = game.unit_def(queue[0]).build_time
		var w := rect.size.x
		var y := rect.size.y * 0.5 + 4.0
		draw_rect(Rect2(-w * 0.5, y, w, 4.0), Color(0, 0, 0, 0.6), true)
		draw_rect(Rect2(-w * 0.5, y, w * clampf(progress / total, 0, 1), 4.0), Color("#FFB300"), true)

	# rally point
	if is_selected and not queue.is_empty():
		draw_circle(rally - position, 4.0, Color("#5FE8FF"))
		draw_line(position, rally, _c(Color("#5FE8FF"), 0.35), 1.0)
