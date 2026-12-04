extends Node
class_name SurvivalController
## Modo Sobrevivência (M13 — ciclo Protocolo 96).
##
## Ondas progressivas vindas da borda leste + escolha de 1 upgrade entre 3
## aleatórios quando a onda é limpa. Reaproveita o combate, a formação e a
## névoa do mundo; a IA macro (AIController) fica de fora — quem ataca é
## este controlador. Em headless a escolha é automática (primeira opção),
## então o modo é testável de ponta a ponta.
##
## Habilitado com `GameState.mode == "survival"` (menu) ou `RTS_SURVIVAL=1`.

const FIRST_DELAY := 60.0
const UPGRADE_WINDOW := 20.0

## Pool de upgrades (sorteio de 3). Efeitos em GameState (surv_*).
const UPGRADES := [
	{"id": "damage", "nome": "Munição perfurante",
		"desc": "+15% de dano das suas unidades (acumulativo)"},
	{"id": "speed", "nome": "Motores reforçados",
		"desc": "+12% de velocidade das suas unidades (acumulativo)"},
	{"id": "power", "nome": "Rede reforçada",
		"desc": "+100 MW de energia base para a sua rede"},
	{"id": "credits", "nome": "Bônus de guerra",
		"desc": "+$700 de créditos imediatos"},
	{"id": "heal", "nome": "Reparo de campo",
		"desc": "Repara todas as suas unidades para o máximo de HP"},
]

var main = null   # set por main.gd
var game = null
var world = null
## M15: >0 = total fixo de ondas (campanha) — depois da última, não agenda.
var fixed_waves := 0

var wave := 0
var next_in := FIRST_DELAY
var _wave_units: Array = []
var _offered_wave := 0        # onda cujo upgrade já foi oferecido
var _pending := false         # upgrade esperando escolha
var _pending_deadline := 0.0
var _choices: Array = []
var _rng := RandomNumberGenerator.new()
var _panel: Control = null
var _selftest_runs := 0


func _process(delta: float) -> void:
	if game == null or world == null or game.game_finished:
		return

	# onda limpa → oferece o upgrade da onda (uma vez por onda)
	if wave > _offered_wave and wave > 0 and _alive_count() == 0 and not _pending:
		_offer_upgrade()

	if _pending:
		_pending_deadline -= delta
		if _pending_deadline <= 0.0:
			_apply_upgrade(_choices[0])   # timeout = primeira opção

	next_in -= delta
	if next_in <= 0.0:
		_spawn_wave()


# ---------------------------------------------------------------------------
# Ondas
# ---------------------------------------------------------------------------
func _spawn_wave() -> void:
	wave += 1
	game.surv_wave = wave
	_offered_wave = max(_offered_wave, wave - 1)
	# intervalo cai com a onda; dificuldade ajusta (Fácil +15 s / Difícil −10 s)
	var gap := maxf(25.0, 45.0 - float(wave) * 1.5)
	match game.difficulty:
		"easy":
			gap += 15.0
		"hard":
			gap -= 10.0
	next_in = gap
	if fixed_waves > 0 and wave >= fixed_waves:
		next_in = 999999.0   # campanha: última onda — quem vence é a missão

	var n := mini(3 + wave * 2, 26)
	var roster := _roster_for_wave()
	var spawns: Array = []
	for i in n:
		var cell := _spawn_cell()
		spawns.append([roster[i % roster.size()], cell])

	_wave_units.clear()
	for entry in spawns:
		var u = world.spawn_unit(entry[0], 1, entry[1], true)
		if u != null:
			_wave_units.append(u)

	# alvo: primeira construção do jogador viva (ou o centro-sul, sem base)
	var target := Vector2(17, 77) * Grid.CELL
	var mine: Array = world.buildings_of(0)
	if not mine.is_empty():
		target = mine[0].position
	var alive: Array = []
	for u in _wave_units:
		if is_instance_valid(u):
			alive.append(u)
	if not alive.is_empty():
		world.order_formation(alive, target, true)

	game.surv_score += 0
	game.notify("Onda %d — %d inimigos!" % [wave, n], "danger")
	AudioManager.play_eva("ataque_inimigo")
	print("[SURVIVAL] onda %d: %d unidade(s), próxima em %.0f s" % [wave, n, gap])

	# RTS_SURVTEST=1: auto-teste dirigido — limpa a onda na hora para
	# exercitar o ciclo limpa→upgrade→próxima onda sem esperar combate.
	if OS.get_environment("RTS_SURVTEST") == "1":
		_selftest_clear_wave()


## Mata a onda recém-nascida (auto-teste) e encerra após 3 ondas.
func _selftest_clear_wave() -> void:
	var killer = null
	var mine: Array = world.units_of(0)
	if not mine.is_empty():
		killer = mine[0]
	for u in _wave_units:
		if is_instance_valid(u) and u.alive():
			u.take_damage(1000000.0, "rifle", killer)
	_selftest_runs += 1
	if _selftest_runs >= 3:
		print("[SVTEST] RESULTADO wave=%d score=%d dmg=%.2f spd=%.2f pow=%d" % [
			wave, game.surv_score, game.surv_damage, game.surv_speed,
			game.surv_power])
		get_tree().quit()


func _roster_for_wave() -> Array:
	if wave <= 2:
		return ["rifle_allied", "rifle_allied", "rocket"]
	if wave <= 4:
		return ["rifle_allied", "rocket", "light_tank"]
	if wave <= 6:
		return ["rocket", "light_tank", "medium_tank"]
	return ["rocket", "light_tank", "medium_tank", "heavy_tank"]


## Célula de spawn na borda leste (longe da base do jogador, a oeste).
func _spawn_cell() -> Vector2i:
	for tries in 30:
		var x := _rng.randi_range(118, 125)
		var y := _rng.randi_range(30, 92)
		var c := Vector2i(x, y)
		if world.grid.is_walkable(c):
			return c
	return Vector2i(124, 60)


func _alive_count() -> int:
	var n := 0
	for u in _wave_units:
		if is_instance_valid(u) and u.alive():
			n += 1
	return n


# ---------------------------------------------------------------------------
# Upgrades
# ---------------------------------------------------------------------------
func _offer_upgrade() -> void:
	_offered_wave = wave
	_pending = true
	_pending_deadline = UPGRADE_WINDOW
	_choices = UPGRADES.duplicate()
	_choices.shuffle()
	_choices = _choices.slice(0, 3)
	if DisplayServer.get_name() == "headless":
		# testes: escolha automática (primeira opção sorteada)
		_apply_upgrade(_choices[0])
		return
	_build_panel()


func _apply_upgrade(choice: Dictionary) -> void:
	_pending = false
	_close_panel()
	match choice["id"]:
		"damage":
			game.surv_damage *= 1.15
		"speed":
			game.surv_speed *= 1.12
		"power":
			game.surv_power += 100
		"credits":
			game.refund(0, 700)
		"heal":
			for u in world.units_of(0):
				if is_instance_valid(u) and u.alive():
					u.hp = u.def.max_hp
					if u.has_method("queue_redraw"):
						u.queue_redraw()
	game.notify("Upgrade: " + choice["nome"], "ok")
	AudioManager.play_sfx("build_done")
	print("[SURVIVAL] upgrade onda %d: %s" % [wave, choice["id"]])


## Painel de escolha (3 botões) no centro da tela — fica sobre a HUD.
func _build_panel() -> void:
	_close_panel()
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	main.hud.root.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)

	var head := Label.new()
	head.text = "ONDA %d LIMPA — escolha um upgrade" % wave
	head.add_theme_font_size_override("font_size", 26)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)

	for choice in _choices:
		var b := Button.new()
		b.text = "%s\n%s" % [choice["nome"], choice["desc"]]
		b.custom_minimum_size = Vector2(460, 56)
		b.tooltip_text = "Escolha em %d s (padrão: a primeira)" % int(UPGRADE_WINDOW)
		b.pressed.connect(_on_choice.bind(choice))
		box.add_child(b)


func _on_choice(choice: Dictionary) -> void:
	if _pending:
		_apply_upgrade(choice)


func _close_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
