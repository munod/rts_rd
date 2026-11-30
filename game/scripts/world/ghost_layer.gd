extends Node2D
class_name GhostLayer
## Ghost de posicionamento: grade branca (válido) / vermelha (inválido) — GDD 05 §3.2

var world = null
var origin := Vector2i.ZERO
var id := ""


func _draw() -> void:
	if id == "" or world == null:
		return
	var d: BuildingDef = game_def()
	if d == null:
		return
	var valid: bool = world.can_place(id, origin)
	var base := Color(0.4, 1.0, 0.5, 0.85) if valid else Color(1.0, 0.3, 0.3, 0.9)
	var fill := Color(0.4, 1.0, 0.5, 0.18) if valid else Color(1.0, 0.3, 0.3, 0.2)

	for x in range(d.size.x):
		for y in range(d.size.y):
			var c := Vector2i(origin.x + x, origin.y + y)
			var cell_ok: bool = world.grid.inside(c) and world.grid.is_walkable(c) \
					and world.grid.is_buildable(c)
			var col := base if (valid and cell_ok) else Color(1.0, 0.3, 0.3, 0.9)
			var r := Rect2(c.x * Grid.CELL, c.y * Grid.CELL, Grid.CELL, Grid.CELL)
			draw_rect(r, fill if cell_ok else Color(1.0, 0.3, 0.3, 0.25), true)
			draw_rect(r, col, false, 1.0)

	# raio de construção ao redor de prédios próprios (referência visual)
	var pid := 0
	for c in _ring_cells(d):
		if not world.grid.inside(c):
			continue
		if world.grid.occupier[world.grid.idx(c.x, c.y)] == pid:
			var r2 := Rect2(c.x * Grid.CELL, c.y * Grid.CELL, Grid.CELL, Grid.CELL)
			draw_rect(r2, Color(0.4, 0.8, 1.0, 0.10), true)


func _ring_cells(d: BuildingDef) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(origin.x - 1, origin.x + d.size.x + 1):
		for y in range(origin.y - 1, origin.y + d.size.y + 1):
			out.append(Vector2i(x, y))
	return out


func game_def() -> BuildingDef:
	if world == null or world.game == null:
		return null
	return world.game.building_def(id)
