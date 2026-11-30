extends Node2D
class_name OreLayer
## Desenha as células de minério (dourado) e gems (roxo pulsante).

var world = null


func _draw() -> void:
	if world == null:
		return
	var g: Grid = world.grid
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	var cell := float(Grid.CELL)
	for i in g.resource.size():
		var kind := g.resource[i]
		if kind == 0:
			continue
		var amount := g.resource_amount[i]
		if amount <= 0:
			continue
		var x := i % g.width
		var y := int(i / g.width)
		var pos := Vector2(x * cell, y * cell)
		var ratio := clampf(float(amount) / 400.0, 0.1, 1.0)
		if kind == 1:
			var col := Color("#C9A227")
			var inset := (1.0 - ratio) * 3.0
			draw_rect(Rect2(pos + Vector2(1.5, 1.5), Vector2(cell - 3, cell - 3)), col.darkened(0.25), true)
			draw_rect(Rect2(pos + Vector2(3 + inset, 3 + inset),
					Vector2(cell - 6 - inset * 2, cell - 6 - inset * 2)), col, true)
			draw_rect(Rect2(pos + Vector2(1.5, 1.5), Vector2(cell - 3, cell - 3)),
					Color(0, 0, 0, 0.35), false, 1.0)
		else:
			var gcol := Color("#9B4FE0").lerp(Color("#E0B0FF"), pulse * 0.5)
			draw_rect(Rect2(pos + Vector2(2, 2), Vector2(cell - 4, cell - 4)), gcol.darkened(0.3), true)
			draw_rect(Rect2(pos + Vector2(4, 4), Vector2(cell - 8, cell - 8)), gcol, true)
			draw_rect(Rect2(pos + Vector2(6, 6), Vector2(cell - 12, cell - 12)),
					Color(1, 1, 1, 0.35 + pulse * 0.35), true)
