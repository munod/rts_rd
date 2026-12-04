extends Node2D
class_name FxLayer
## Camada de efeitos de combate (traçante, impacto, clarão de disparo, morte).
##
## Vive em z=12: ACIMA das unidades (z=10) e dos prédios (z=5), ABAIXO da
## névoa (z=18). Antes os efeitos eram desenhados no _draw do world (z=0),
## debaixo dos sprites — o impacto some sob o alvo e o traçante era quase
## invisível.

var effects: Array = []
var decals: Array = []   # marcas persistentes (crateras, queimaduras)
const MAX_DECALS := 40
var _rng := RandomNumberGenerator.new()


func spawn(kind: String, pos: Vector2, life: float) -> void:
	effects.append({"kind": kind, "pos": pos, "t": 0.0, "life": life,
		"seed": _rng.randf()})
	queue_redraw()


## Marca permanente no terreno (cratera de prédio, chão queimado de unidade).
func add_decal(kind: String, pos: Vector2) -> void:
	decals.append({"kind": kind, "pos": pos, "seed": _rng.randf()})
	if decals.size() > MAX_DECALS:
		decals.pop_front()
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
	# decals primeiro (no chão, sob todos os efeitos)
	for d in decals:
		var dp: Vector2 = d["pos"]
		var s: float = d["seed"]
		if d["kind"] == "crater_decal":
			draw_circle(dp, 16.0 + s * 6.0, Color(0.13, 0.11, 0.10, 0.55))
			draw_arc(dp, 17.0 + s * 6.0, 0, TAU, 12, Color(0.32, 0.26, 0.2, 0.5), 3.0, true)
			# destroços: 4-5 pedregulhos irregulares
			for i in 4 + int(s * 3.0):
				var ang := s * 6.283 + i * 1.7
				var rr := (12.0 + s * 8.0) * (0.4 + 0.6 * float((i * 7) % 5) / 5.0)
				draw_circle(dp + Vector2(cos(ang), sin(ang)) * rr,
					2.0 + float((i * 3) % 3), Color(0.25, 0.23, 0.21, 0.7))
		elif d["kind"] == "scorch":
			draw_circle(dp, 8.0 + s * 5.0, Color(0.1, 0.09, 0.08, 0.35))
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
			"smoke":
				# fumaça subindo — unidade/prédio abaixo de 50% de HP
				var rise := t * 14.0
				var a := (1.0 - t) * 0.45
				draw_circle(p + Vector2(0, -rise), 4.0 + t * 7.0,
					Color(0.22, 0.22, 0.24, a))
				draw_circle(p + Vector2(2, -rise * 1.2), 3.0 + t * 5.0,
					Color(0.35, 0.34, 0.36, a * 0.7))
