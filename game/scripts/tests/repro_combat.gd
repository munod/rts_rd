extends Node
class_name ReproCombat
## Variante do RTS_REPRO COMBATE (RTS_REPRO_COMBAT=1).
##
## Motivo: o RTS_REPRO original só manda mover para um canto de prédio SEM
## inimigo em alcance, então nunca entra em ATK/ATKMOVE — e é exatamente
## lá que o orbitamento esporádico relatado pelo jogador acontece
## (task_plan.md → "Pendências em aberto" §1).
##
## O que este cenário faz:
##  1. monta um pelotão de 10 unidades do jogador;
##  2. planta um grupo inimigo ~8 células à frente (dentro do `sight` = 5
##     células, para o `acquire_target` enganar na hora);
##  3. dá ORDENS DE ATAQUE-MOVE sucessivas atravessando os inimigos, com
##     o destino atrás de uma área apertada — força perseguição, repath
##     (`_combat_tick` repassa o caminho a cada 2%) e empurrão da separação;
##  4. segue o centróide do grupo com a câmera e grava 1 traço POR FRAME.
##
## Uso:
##   RTS_REPRO_COMBAT=1 snap run godot-4 --path game \
##     --write-movie <abs>/game/recordings/combat.avi --fixed-fps 60 --quit-after 1500

const DIR := "res://recordings"
const TRACE := "res://recordings/trace_combat.txt"

## segundos por fase (o vídeo segue a soma)
const T_ORDER_1 := 1.0
const T_ORDER_2 := 11.0
const T_ORDER_3 := 20.0
const T_END := 28.0

## força do pelotão e dos inimigos por fase (mantém o combate CONTÍNUO:
## sem reforço o pelotão morria em 9 s e o vídeo não mostrava nada)
const SQUAD := 10
const FOES := 5

var main = null
var game = null

var _file: FileAccess = null
var _sel: Array = []
var _t := 0.0
var _frame := 0
var _phase := 0
var _done_orders := 0


func _ready() -> void:
	# O comportamento de chegada depende do delta (step = vel*CELL*delta).
	# Sem capar, o repro podia rodar a 112 fps e mascarar o bug.
	Engine.max_fps = 60


func _process(delta: float) -> void:
	_t += delta
	_frame += 1
	_follow_camera()
	_trace()

	match _phase:
		0:
			if _t >= T_ORDER_1:
				_begin()
				_phase = 1
		1:
			if _t >= T_ORDER_2:
				_reinforce(SQUAD)
				_spawn_foes(Vector2i(26, 66), FOES)
				_order(Vector2i(17, 66))
				_phase = 2
		2:
			if _t >= T_ORDER_3:
				_reinforce(SQUAD)
				_spawn_foes(Vector2i(33, 74), FOES)
				_order(Vector2i(33, 74))
				_phase = 3
		3:
			if _t >= T_END:
				_finish()


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------
func _begin() -> void:
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	if FileAccess.file_exists(ProjectSettings.globalize_path(TRACE)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TRACE))
	_file = FileAccess.open(TRACE, FileAccess.WRITE)
	if _file != null:
		_file.store_line("frame\tt\tid\testado\tpos\tpath_idx/path_len\talvo\tsusp\tgoal\tdgoal")
		_file.flush()

	# A névoa cobre (z=18) as unidades (z=10): inimigo fora da visão some do
	# vídeo. Para DIAGNÓSTICO visual ela só atrapalha — some com ela.
	if main.world.fog_sprite != null:
		main.world.fog_sprite.visible = false

	# --- pelotão do jogador -------------------------------------------------
	_reinforce(SQUAD)

	if _sel.size() < 3:
		print("[REPRO-COMBAT] poucas unidades: %d" % _sel.size())
		return

	game.set_selection(_sel)
	main.camera.zoom = Vector2.ONE * 2.0
	main.camera.target_zoom = Vector2.ONE * 2.0
	_spawn_foes(Vector2i(31, 71), 6)
	_order(Vector2i(44, 63))
	print("[REPRO-COMBAT] %d unidades vs 6 inimigos" % _sel.size())


func _player_rifle() -> String:
	return "rifle_soviet" if game.player_faction(0) == "soviet" else "rifle_allied"


## Repõe o pelotão até SQUAD unidades vivas (as perdas da fase anterior).
func _reinforce(n: int) -> void:
	var vivas := 0
	for u in _sel:
		if is_instance_valid(u) and u.alive():
			vivas += 1
	if vivas >= n:
		return
	var home := Vector2i(22, 74)
	var faltam := n - vivas
	var i := 0
	while faltam > 0 and i < 24:
		var c := Vector2i(home.x + (i % 5), home.y + int(i / 5))
		var u = main.world.spawn_unit(_player_rifle(), 0, c, true)
		if u != null:
			_sel.append(u)
			faltam -= 1
		i += 1


## Planta um grupo inimigo novo (dentro do `sight` = 5 células).
func _spawn_foes(at: Vector2i, n: int) -> void:
	for i in n:
		var c := Vector2i(at.x + (i % 4), at.y + int(i / 4))
		main.world.spawn_unit("rifle_soviet", 1, c, true)


## Ordem de ataque-move do pelotão para uma célula.
func _order(cell: Vector2i) -> void:
	var alive: Array = []
	for u in _sel:
		if is_instance_valid(u) and u.alive():
			alive.append(u)
	if alive.is_empty():
		return
	var dest: Vector2 = main.world.grid.center(cell)
	main.world.order_formation(alive, dest, true)
	_done_orders += 1
	print("[REPRO-COMBAT] ordem #%d -> célula %s (%d unidades)" % [
		_done_orders, str(cell), alive.size()])


## Mantém a ação enquadrada: segue o centróide das unidades vivas.
func _follow_camera() -> void:
	if main == null or main.camera == null:
		return
	var sum := Vector2.ZERO
	var n := 0
	for u in _sel:
		if is_instance_valid(u) and u.alive():
			sum += u.position
			n += 1
	if n > 0:
		main.camera.focus_on(sum / float(n))


# ---------------------------------------------------------------------------
# Traço por frame
# ---------------------------------------------------------------------------
func _trace() -> void:
	if _file == null:
		return
	for u in _sel:
		if not is_instance_valid(u):
			continue
		# Distância ao waypoint atual: é ELA que precisa ficar <= ARRIVAL_PX
		# (6 px) para o path_index avançar. Se outro vizinho estiver sentado
		# em cima do waypoint, a separação (min 14 px) impede a chegada e o
		# índice fica preso — que é o que a órbita faz.
		var goal := Vector2.INF
		var dgoal := -1.0
		if not u.path.is_empty() and u.path_index < u.path.size():
			goal = u.path[u.path_index]
			dgoal = u.position.distance_to(goal)
		_file.store_line("%d\t%.3f\t#%d\t%s\t(%d,%d)\t%d/%d\t%s\t%s\t%s\t%.1f" % [
			_frame, _t, u.get_instance_id() % 1000000, u.state_name(),
			int(u.position.x), int(u.position.y),
			u.path_index, u.path.size(),
			"-" if u.attack_target == null else str(u.attack_target.position),
			u.suspicion(),
			"-" if goal == Vector2.INF else "(%d,%d)" % [int(goal.x), int(goal.y)],
			dgoal])
	if _frame % 30 == 0:
		_file.flush()


func _finish() -> void:
	if _file != null:
		_file.flush()
		_file = null
	var states := {}
	for u in _sel:
		if is_instance_valid(u) and u.alive():
			states[u.state_name()] = int(states.get(u.state_name(), 0)) + 1
	print("[REPRO-COMBAT] %d frames, estados finais %s, traço em %s" % [
		_frame, str(states), ProjectSettings.globalize_path(TRACE)])
	get_tree().quit(0)
