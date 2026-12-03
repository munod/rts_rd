extends Node2D
class_name FxLayer
## Camada de efeitos de combate (traçante, impacto, clarão de disparo, morte).
##
## Vive em z=12: ACIMA das unidades (z=10) e dos prédios (z=5), ABAIXO da
## névoa (z=18). Antes os efeitos eram desenhados no _draw do world (z=0),
## debaixo dos sprites — o impacto some sob o alvo e o traçante era quase
## invisível.

var effects: Array = []
var _rng := RandomNumberGenerator.new()


func spawn(kind: String, pos: Vector2, life: float) -> void:
	effects.append({"kind": kind, "pos": pos, "t": 0.0, "life": life,
		"seed": _rng.randf()})
	queue_redraw()


## Traçante de ataque à distância (hitscan — GDD 05 §4.2).
func spawn_tracer(a: Vector2, b: Vector2, color: Color) -> void:
	effects.append({"kind": "tracer", "pos": a, "t": 0.0, "life": 0.16,
		"seed": _rng.randf(), "a": a, "b": b, "color": color})
	queue_redraw()


## Clarão na boca do canão a cada disparo (unidade ou torre).
func spawn_muzzle(pos: Vector2, dir: Vector2, color: Color) -> void:
	effects.append({"kind": "muzzle", "pos": pos, "t": 0.0, "life": 0.07,
		"seed": _rng.randf(), "dir": dir, "color": color})
	queue_redraw()


## Flash branco no alvo atingido.
func spawn_hit(pos: Vector2) -> void:
	effects.append({"kind": "hit", "pos": pos, "t": 0.0, "life": 0.1,
		"seed": _rng.randf()})
	queue_redraw()


func tick(delta: float) -> void:
	var changed := false
	for fx in effects:
		fx["t"] += delta
		if fx["t"] >= fx["life"]:
			effects.erase(fx)
			changed = true
			continue
	if changed or not effects.is_empty():
		queue_redraw()


func _draw() -> void:
	for fx in effects:
		var p: Vector2 = fx["pos"]
		var t: float = fx["t"] / fx["life"]
		match fx["kind"]:
			"tracer":
				var a: Vector2 = fx["a"]
				var b: Vector2 = fx["b"]
				var col: Color = fx["color"]
				var c2 := Color(col.r, col.g, col.b, (1.0 - t) * 0.9)
				draw_line(a, b, c2, 3.0, true)
				# núcleo branco para o traçante se destacar sobre o terreno
				var c3 := Color(1, 1, 1, (1.0 - t) * 0.7)
				draw_line(a, b, c3, 1.0, true)
			"muzzle":
				var dir: Vector2 = fx["dir"]
				var col: Color = fx["color"]
				var a := 1.0 - t
				# 4 raios curtos em leque na direção do tiro
				for i in 4:
					var ang := -0.45 + 0.3 * float(i)
					var d := dir.rotated(ang)
					draw_line(p, p + d * (5.0 + 4.0 * a), Color(col, a), 2.0, true)
				draw_circle(p, 2.5 + 1.5 * a, Color(1, 1, 0.9, a))
			"hit":
				var a := 1.0 - t
				draw_circle(p, 4.0 + 3.0 * t, Color(1, 1, 1, a * 0.85))
				draw_arc(p, 6.0 + 6.0 * t, 0, TAU, 10, Color(1, 0.85, 0.4, a), 1.5, true)
			"impact":
				var r := 6.0 + t * 10.0
				draw_arc(p, r, 0, TAU, 12, Color(1, 0.75, 0.3, 1.0 - t), 2.0, true)
			"boom":
				var r := 4.0 + t * 22.0
				draw_circle(p, r * (1.0 - t * 0.5), Color(1, 0.55, 0.1, (1.0 - t) * 0.85))
				draw_circle(p, r * 0.5, Color(1, 0.9, 0.4, (1.0 - t) * 0.9))
			"crater":
				var r := 14.0 + t * 30.0
				draw_circle(p, r, Color(0.2, 0.18, 0.16, (1.0 - t) * 0.6))
			"spark":
				var rr := 3.0 + t * 16.0
				draw_arc(p, rr, 0, TAU, 8, Color(0.6, 0.85, 1.0, 1.0 - t), 1.5, true)
