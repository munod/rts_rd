extends RefCounted
class_name Grid
## Grid lógico do mundo (GDD 05 §1): 1 célula = 16 px.
## Pathfinding com AStarGrid2D; unidades NÃO são sólidas (separação por steering).

const CELL := 16

var width: int = 0
var height: int = 0

## 1 = andável
var walkable: PackedByteArray = PackedByteArray()
## 1 = terreno livre para construção (sem prédio/obstáculo)
var buildable: PackedByteArray = PackedByteArray()
## custo por célula (1.0 normal, 0.8 estrada)
var cost: PackedFloat32Array = PackedFloat32Array()
## dono do prédio que ocupa a célula, -1 se livre
var occupier: PackedInt32Array = PackedInt32Array()
## 0 = nada, 1 = minério, 2 = gem
var resource: PackedByteArray = PackedByteArray()
var resource_amount: PackedInt32Array = PackedInt32Array()

var astar: AStarGrid2D = AStarGrid2D.new()


func setup(w: int, h: int) -> void:
	width = w
	height = h
	var n := w * h
	walkable = PackedByteArray()
	walkable.resize(n)
	walkable.fill(1)
	buildable = PackedByteArray()
	buildable.resize(n)
	buildable.fill(1)
	cost = PackedFloat32Array()
	cost.resize(n)
	cost.fill(1.0)
	occupier = PackedInt32Array()
	occupier.resize(n)
	occupier.fill(-1)
	resource = PackedByteArray()
	resource.resize(n)
	resource.fill(0)
	resource_amount = PackedInt32Array()
	resource_amount.resize(n)

	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, w, h)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	astar.update()


func idx(x: int, y: int) -> int:
	return y * width + x


func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / CELL)), int(floor(pos.y / CELL)))


func center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * CELL + CELL * 0.5, cell.y * CELL + CELL * 0.5)


func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func is_walkable(cell: Vector2i) -> bool:
	if not inside(cell):
		return false
	return walkable[idx(cell.x, cell.y)] == 1


func is_buildable(cell: Vector2i) -> bool:
	if not inside(cell):
		return false
	return buildable[idx(cell.x, cell.y)] == 1


func set_walkable(cell: Vector2i, value: bool) -> void:
	if not inside(cell):
		return
	walkable[idx(cell.x, cell.y)] = 1 if value else 0
	astar.set_point_solid(cell, not value)


func set_buildable(cell: Vector2i, value: bool) -> void:
	if not inside(cell):
		return
	buildable[idx(cell.x, cell.y)] = 1 if value else 0


func set_cost(cell: Vector2i, value: float) -> void:
	if not inside(cell):
		return
	cost[idx(cell.x, cell.y)] = value
	astar.set_point_weight_scale(cell, value)


func set_resource(cell: Vector2i, kind: int, amount: int) -> void:
	if not inside(cell):
		return
	var i := idx(cell.x, cell.y)
	resource[i] = kind
	resource_amount[i] = amount


func resource_at(cell: Vector2i) -> int:
	if not inside(cell):
		return 0
	return resource[idx(cell.x, cell.y)]


func resource_amount_at(cell: Vector2i) -> int:
	if not inside(cell):
		return 0
	return resource_amount[idx(cell.x, cell.y)]


func take_resource(cell: Vector2i, amount: int) -> int:
	if not inside(cell):
		return 0
	var i := idx(cell.x, cell.y)
	var available := resource_amount[i]
	var taken: int = mini(amount, available)
	resource_amount[i] = available - taken
	return taken


func regen_resources(per_cell: int) -> void:
	# Minério regenera até o máximo inicial (400); gems não (GDD 03 §2).
	for i in resource.size():
		if resource[i] == 1 and resource_amount[i] > 0:
			resource_amount[i] = mini(resource_amount[i] + per_cell, 400)


# ---------------------------------------------------------------------------
# Pathfinding
# ---------------------------------------------------------------------------

## Caminho do centro de `from` ao centro de `to` em coordenadas de mundo.
func find_path(from: Vector2i, to: Vector2i) -> PackedVector2Array:
	var start := from
	var goal := to
	if not is_walkable(goal):
		goal = nearest_walkable(goal, 6)
		if goal.x < 0:
			return PackedVector2Array()
	if not is_walkable(start):
		start = nearest_walkable(start, 3)
		if start.x < 0:
			return PackedVector2Array()
	if start == goal:
		return PackedVector2Array([center(goal)])

	var cells := astar.get_id_path(start, goal)
	if cells.is_empty():
		# destino inalcançável (bolsão/plantação bloqueada): tenta vizinhança
		for alt in alternative_goals(goal, 6):
			cells = astar.get_id_path(start, alt)
			if not cells.is_empty():
				PathLog.note("PATH_ALT  goal=(%d,%d) inalcancavel -> usou (%d,%d) len=%d" % [
					goal.x, goal.y, alt.x, alt.y, cells.size()])
				break
		if cells.is_empty():
			PathLog.note("PATH_DEAD de=(%d,%d) goal=(%d,%d) — sem rota em nenhum candidato" % [
				start.x, start.y, goal.x, goal.y])
			return PackedVector2Array()
	var out := PackedVector2Array()
	for c in cells:
		out.append(center(c))
	return out


## Células andáveis próximas do destino, da mais próxima para a mais distante.
func alternative_goals(goal: Vector2i, max_candidates: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in range(1, 7):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var c := Vector2i(goal.x + dx, goal.y + dy)
				if is_walkable(c):
					out.append(c)
					if out.size() >= max_candidates:
						return out
	return out


## Retorna célula andável mais próxima ou Vector2i(-1,-1).
func nearest_walkable(cell: Vector2i, max_radius: int) -> Vector2i:
	if is_walkable(cell):
		return cell
	for r in range(1, max_radius + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var c := Vector2i(cell.x + dx, cell.y + dy)
				if is_walkable(c):
					return c
	return Vector2i(-1, -1)


## Células andáveis ao redor de um prédio (para desembarcar unidades).
func cells_around(rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(rect.position.x - 1, rect.end.x + 1):
		for y in range(rect.position.y - 1, rect.end.y + 1):
			var c := Vector2i(x, y)
			if c.x == rect.position.x and c.y == rect.position.y:
				continue
			if not inside(c):
				continue
			if not rect.has_point(c) and is_walkable(c):
				out.append(c)
	return out


func any_resource_left() -> bool:
	for i in resource.size():
		if resource[i] != 0 and resource_amount[i] > 0:
			return true
	return false
