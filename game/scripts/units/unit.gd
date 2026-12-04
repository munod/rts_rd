extends Node2D
class_name Unit
## Unidade genérica. Desenha placeholder procedural (M8 substitui por sprites).

signal died(unit: Node)

enum S { IDLE, MOVE, ATTACK_MOVE, ATTACK, HARVEST, RETURN, DEAD }

const SEPARATION_RADIUS := 11.0
## Distância mínima do centro do waypoint para considerar "chegou"
## (meia célula). Antes dependia de `delta` e virava 1px a 60 fps.
const ARRIVAL_PX := 6.0
## Tempo (s) sem progresso antes de começar a desviar de um vizinho à frente.
## Desviar antes disso girava o movimento a cada toque e gerava tira-larga.
const DEFLECT_AFTER := 0.25

var def: UnitDef
var owner_id := 0
var hp := 100.0
var state: int = S.IDLE

var path: PackedVector2Array = PackedVector2Array()
var path_index := 0
var move_target := Vector2.ZERO
var attack_target: Node2D = null
var home_pos := Vector2.ZERO

# harvest
var cargo := 0
var cargo_kind := 0
var harvest_cell := Vector2i(-1, -1)
var dock: Node2D = null

var fire_cooldown := 0.0
var acquire_timer := 0.0
var selected := false
var stuck_timer := 0.0
var facing := 1.0
var _harvest_idle_timer := 0.0
var _harvest_acc := 0.0
var _deposit_timer := 0.0
## tentativas de recaminhar antes de desistir da ordem
var _retries := 0
## inércia da direção (evita o sprite girando a todo frame)
var _face_timer := 0.0
## melhor distância ao destino desde o último caminho
var _goal_dist := INF
var _msg_cd := 0.0
var _smoke_t := 0.0
## M14 — personalidade determinística (seed = spawn_seq + pid, reprodutível
## em replays/testes) e veterania por sobrevivência.
var spawn_seq := 0
var trait_id := 1     # 0 cauteloso · 1 disciplinado · 2 agressivo
var vet := 0          # 0..3 níveis
var _vet_time := 0.0


## Traço determinístico a partir da seed de nascimento (M14).
static func trait_for(seq: int, pid: int) -> int:
	return absi(hash(seq * 31 + pid)) % 3


static func trait_name(id: int) -> String:
	match id:
		0:
			return "Cauteloso"
		2:
			return "Agressivo"
	return "Disciplinado"


## Bônus de veterania: +6% de dano por nível (máx. 3 → +18%).
func vet_mult() -> float:
	return 1.0 + 0.06 * float(vet)
## a unidade parou para lutar SAINDO de um attack-move: quando o combate
## acabar, retoma o caminho até `move_target` em vez de virar IDLE
var _resume_atkmove := false

var world = null
var game = null

var _last_pos := Vector2.ZERO
var _wander := Vector2.ZERO


static func create(unit_id: String, pid: int, p_world, p_game) -> Unit:
	var u := Unit.new()
	u.def = p_game.unit_def(unit_id)
	u.owner_id = pid
	u.hp = u.def.max_hp * p_game.hp_mult(pid)
	u.world = p_world
	u.game = p_game
	u.position = Vector2.ZERO
	u.home_pos = u.position
	return u


func _ready() -> void:
	_last_pos = position
	z_index = 10
	queue_redraw()


func is_unit() -> bool:
	return true


func is_building() -> bool:
	return false


func radius() -> float:
	return 7.0 if def.is_infantry else 11.0


func set_selected(v: bool) -> void:
	if selected == v:
		return
	selected = v
	queue_redraw()


func alive() -> bool:
	return state != S.DEAD


func state_name() -> String:
	match state:
		S.IDLE:
			return "IDLE"
		S.MOVE:
			return "MOVE"
		S.ATTACK_MOVE:
			return "ATKMOVE"
		S.ATTACK:
			return "ATK"
		S.HARVEST:
			return "HARVEST"
		S.RETURN:
			return "RETURN"
		S.DEAD:
			return "DEAD"
	return "?"


## Comportamento suspeito para o PathLog ("por que essa unidade parece presa?").
func suspicion() -> String:
	if state == S.DEAD or world == null:
		return ""
	if _retries >= 3:
		if state == S.RETURN or state == S.HARVEST:
			return "coletor tentativas=%d" % _retries
		return "tentativas_esgotadas=%d alvo=(%d,%d)" % [
			_retries, int(move_target.x), int(move_target.y)]
	if (state == S.MOVE or state == S.ATTACK_MOVE) and stuck_timer > 1.5:
		return "sem_progresso=%.1fs path=%d/%d" % [
			stuck_timer, path_index, path.size()]
	if state == S.IDLE and path.is_empty():
		for other in world.neighbor_units(position, radius() + 6.0):
			if other != self and other.alive():
				var gap: float = position.distance_to(other.position)
				if gap < radius() + other.radius() - 3.0:
					return "sobreposta_com=#%d gap=%.1f" % [
						other.get_instance_id() % 1000000, gap]
	return ""

func faction_color() -> Color:
	return Color("#3D7BD6") if game.player_faction(owner_id) == "allied" else Color("#C63A32")


func sel_color() -> Color:
	return Color("#5FE8FF") if owner_id == 0 else Color("#FFC24D")


# ---------------------------------------------------------------------------
# Ordenas
# ---------------------------------------------------------------------------
func order_move(pos: Vector2) -> void:
	if not alive():
		return
	if owner_id == 0 and game != null:
		game.bark("bark_move")
	PathLog.event("ORDER_MOVE", self, "para=(%d,%d)" % [int(pos.x), int(pos.y)], 0.0)
	_retries = 0
	_resume_atkmove = false
	attack_target = null
	state = S.MOVE
	move_target = pos
	set_path_to(pos)
	stuck_timer = 0.0


func order_attack_move(pos: Vector2) -> void:
	if not alive():
		return
	if owner_id == 0 and game != null:
		game.bark("bark_ataque")
	PathLog.event("ORDER_ATKMOVE", self, "para=(%d,%d)" % [int(pos.x), int(pos.y)], 0.0)
	_retries = 0
	_resume_atkmove = false
	state = S.ATTACK_MOVE
	attack_target = null
	move_target = pos
	set_path_to(pos)
	stuck_timer = 0.0


func order_attack(target: Node2D) -> void:
	if not alive():
		return
	if owner_id == 0 and game != null:
		game.bark("bark_ataque")
	PathLog.event("ORDER_ATK", self, "alvo=" + (target.def.id if target != null and target.has_method("is_unit") else "?"), 0.0)
	_retries = 0
	_resume_atkmove = false
	attack_target = target
	state = S.ATTACK
	stuck_timer = 0.0


func order_stop() -> void:
	if not alive():
		return
	_resume_atkmove = false
	attack_target = null
	path = PackedVector2Array()
	state = S.IDLE


func set_path_to(pos: Vector2) -> void:
	if world == null:
		return
	var from_cell: Vector2i = world.grid.cell_of(position)
	var to_cell: Vector2i = world.grid.cell_of(pos)
	var p: PackedVector2Array = world.grid.find_path(from_cell, to_cell)
	if p.is_empty():
		path = PackedVector2Array()
		path_index = 0
		move_target = pos
		PathLog.event("PATH_FAIL", self,
			"de=(%d,%d) para=(%d,%d)" % [from_cell.x, from_cell.y, to_cell.x, to_cell.y], 0.0)
		return
	# descarta a célula de partida: o 1º waypoint é o centro da própria célula,
	# e a separação empurrava a unidade para longe dele (path_index preso em 0)
	if p.size() > 1 and world.grid.cell_of(p[0]) == from_cell:
		p.remove_at(0)
	path = p
	path_index = 0
	_goal_dist = position.distance_to(p[p.size() - 1])
	PathLog.event("PATH_OK", self,
		"len=%d de=(%d,%d) para=(%d,%d)" % [p.size(), from_cell.x, from_cell.y, to_cell.x, to_cell.y], 0.6)


# ---------------------------------------------------------------------------
# Loop principal
# ---------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	acquire_timer -= delta
	_msg_cd = maxf(0.0, _msg_cd - delta)
	# fumaça quando abaixo de 50% de HP (só veículos — feedback de dano)
	_smoke_t -= delta
	if hp < def.max_hp * 0.5 and not def.is_infantry \
			and world != null and world.fx != null and _smoke_t <= 0.0:
		_smoke_t = 0.45
		world.fx.spawn("smoke", position, 1.2)

	# M14: veterania por sobrevivência (1 nível a cada 120 s, máx. 3)
	_vet_time += delta
	var nv := mini(3, int(_vet_time / 120.0))
	if nv > vet:
		vet = nv
		if owner_id == 0 and game != null:
			game.notify("Veterano ★%d — %s" % [vet, def.display_name], "ok")

	match state:
		S.HARVEST:
			_harvest_tick(delta)
		S.RETURN:
			_return_tick(delta)
		S.IDLE:
			if def.harvests:
				_harvest_idle_timer += delta
				if _harvest_idle_timer > 0.5:
					_harvest_idle_timer = 0.0
					start_harvest()
			_move_tick(delta)
			_combat_tick(delta)
		_:
			_move_tick(delta)
			_combat_tick(delta)

	# separação roda DEPOIS do caminho: o caminho tem prioridade sobre o empurrão
	_apply_separation(delta)
	_track_progress(delta)


func _move_tick(delta: float) -> void:
	if path.is_empty() or path_index >= path.size():
		_on_path_exhausted()
		return

	var goal := path[path_index]
	var to := goal - position
	var dist := to.length()
	var speed := def.speed
	# M13: upgrade "Motores reforçados" (Sobrevivência) — afeta só o jogador
	if owner_id == 0 and game != null and game.surv_speed != 1.0:
		speed *= game.surv_speed
	var step := speed * Grid.CELL * delta

	# Tolerância de chegada INDEPENDENTE do frame-rate.
	# Antes era `dist <= step` (= vel*16*delta): a 60 fps dava 1,07 px, ou
	# seja, a unidade tinha que encostar a 1px do centro do waypoint — e a
	# separação empurrava para longe, então ela nunca chegava, o índice ficava
	# preso e a unidade orbitava (traço do RTS_REPRO: path=1/9 por13 frames).
	var tol := maxf(step, ARRIVAL_PX)
	# Segunda armadilha: outra unidade SENTADA em cima do waypoint. A
	# separação mantém as duas a radius+radius (14 px para infantaria), muito
	# acima dos 6 px de chegada — é geometricamente impossível satisfazer
	# `dist <= ARRIVAL_PX` enquanto o vizinho está lá. O `_blocking_ahead` então
	# gira o movimento 90° todo frame e a unidade contorna o vizinho em
	# círculo (RTS_REPRO_COMBAT: 15 episódios de órbita em 28 s, o pior com
	# -488° de giro e 3,5 s de duração).
	if dist > tol:
		tol = _tolerancia_com_ocupante(goal, tol)
	if dist <= tol:
		if not _can_stand(goal):
			# célula do caminho ficou bloqueada (prédio novo) → recalcula
			PathLog.event("GOAL_BLOCK", self,
				"goal=(%d,%d) idx=%d/%d" % [int(goal.x), int(goal.y), path_index, path.size()], 0.8)
			_repath_or_stop()
			return
		# Ancora no centro do waypoint SÓ na chegada limpa: com ocupante por
		# perto, o snap colocaria a unidade em cima dele.
		if dist <= maxf(step, ARRIVAL_PX):
			position = goal
		path_index += 1
		if path_index >= path.size():
			_retries = 0
			if state == S.MOVE:
				state = S.IDLE
				home_pos = position
			queue_redraw()
	else:
		# Desvio local: se há vizinho sobreposto À FRENTE, gira o movimento
		# para o lado livre em vez de bater nele. Sem isso duas unidades
		# brigavam pelo mesmo waypoint e orbitavam uma na outra (o vídeo do
		# jogador) — a separação empurrava e o caminho puxava de volta.
		#
		# PORÉM: acionar a cada toque lateral gerava tira-larga. Uma unidade
		# que apenas esbarrava num vizinho recebia um chute ~70% perpendicular,
		# saía 30 px do próprio waypoint e tinha que voltar (A/B: 0,9 s de
		# volta, `#814264` (546,1159)→(584,1150)→(569,1128)).
		# Só desvia quando a unidade JÁ está sem progresso — quem está indo bem
		# tem a separação empurrando o vizinho para fora do caminho sozinha.
		var blocker = null
		if stuck_timer > DEFLECT_AFTER:
			blocker = _blocking_ahead(to)
		if blocker != null:
			var perp := Vector2(-to.y, to.x)
			if perp.length_squared() < 0.001:
				perp = Vector2(-to.y, to.x)
			perp = perp.normalized()
			var side := perp
			if not _can_stand(position + side * 8.0):
				side = -side
			to = (to.normalized() * 0.35 + side).normalized() * to.length()
			dist = to.length()
		var next := position + to / dist * step
		if _can_stand(next):
			position = next
		else:
			# corte de canto contra prédio/rocha: desliza no eixo livre
			var slide_x := Vector2(next.x, position.y)
			var slide_y := Vector2(position.x, next.y)
			if _can_stand(slide_x):
				position = slide_x
			elif _can_stand(slide_y):
				position = slide_y
			else:
				PathLog.event("COLLIDE", self,
					"next=(%d,%d) goal=(%d,%d) idx=%d/%d" % [
					int(next.x), int(next.y), int(goal.x), int(goal.y),
					path_index, path.size()], 0.8)
				_repath_or_stop()
				return
		_update_facing(to, delta)

	queue_redraw()


## Tolerância de chegada considerando outra unidade sobre o waypoint.
## Devolve `base` quando não há ninguém em cima; caso contrário devolve
## radius + radius + ARRIVAL_PX, que é a menor distância que a separação
## permite atingir — sem isso o índice nunca avança e a unidade orbita.
func _tolerancia_com_ocupante(goal: Vector2, base: float) -> float:
	if world == null:
		return base
	# neighbor_units(pos, r) devolve quem está a <= r + raio_do_outro.
	for other in world.neighbor_units(goal, ARRIVAL_PX):
		if other == self or not is_instance_valid(other) or not other.alive():
			continue
		if other.position.distance_to(goal) <= ARRIVAL_PX:
			return maxf(base, radius() + other.radius() + ARRIVAL_PX)
	return base


## Mede o progresso DEPOIS da separação. Antes media-se dentro de _move_tick,
## antes do empurrão: se a separação cancelava o movimento, a posição via
## `position + move` batia com `_last_pos` e o detector ficava cego — ou,
## pior, marcava como "presa" uma unidade que simplesmente não tinha como
## andar (empurrão contra o caminho).
func _track_progress(delta: float) -> void:
	if state == S.DEAD or not _wants_progress() or path.is_empty():
		_last_pos = position
		stuck_timer = 0.0
		return

	# Métrica: aproximação do DESTINO FINAL (não do waypoint atual).
	# Medir só "a posição mudou" era cego: duas unidades brigando pelo mesmo
	# waypoint orbitavam uma na outra (o vídeo do jogador mostra exatamente
	# isso: (196,1287)↔(203,1288) a cada frame) e passavam por "andando".
	var goal: Vector2 = path[path.size() - 1]
	var dg := position.distance_to(goal)
	if dg < _goal_dist - 2.0:
		_goal_dist = dg
		stuck_timer = 0.0
		_retries = 0
	else:
		stuck_timer += delta
		_last_pos = position
		# Limiar PROGRESSIVO: rápido na 1ª detecção (é o bug visível de
		# unidades orbitando), paciente nas seguintes (deixa a multidão
		# resolver sozinha antes de recaminhar de novo).
		if stuck_timer > 1.2 * float(_retries + 1):
			_repath_or_stop()

## A unidade QUER andar? (uma que está em alcance atirando parou de propósito)
func _wants_progress() -> bool:
	match state:
		S.MOVE, S.ATTACK_MOVE:
			return true
		S.ATTACK:
			if attack_target == null or not is_instance_valid(attack_target):
				return false
			return not _in_reach()
	return false


## Está ao alcance do próprio alvo? (não é travamento, é combate)
func _in_reach() -> bool:
	if attack_target == null or not is_instance_valid(attack_target):
		return false
	var reach := def.attack_range * Grid.CELL + radius() + _target_radius()
	return position.distance_to(attack_target.position) <= reach


## Vira o sprite com INÉRCIA.
## Bug reportado: unidades "girando" e virando juntas quando o inimigo aparecia.
## Causa: o limiar era de meio pixel — andando na vertical (ou empurradas
## lateralmente pela separação) o `to.x` oscilava entre +0,6 e −0,6 e o sprite
## espelhava a cada frame. Como todas miravam no mesmo alvo, viravam juntas.
## Agora: exige deslocamento horizontal relevante (>4px) E que a nova direção
## se sustente por 320 ms antes de virar.
func _update_facing(to: Vector2, delta: float) -> void:
	var want := facing
	var lateral := to.x
	# em combate a direção do caminho oscila: olha para o alvo
	if attack_target != null and is_instance_valid(attack_target):
		lateral = attack_target.position.x - position.x
	if absf(lateral) > 4.0:
		want = signf(lateral)
	if want == facing:
		_face_timer = 0.0
		return
	_face_timer += delta
	if _face_timer >= 0.32:
		facing = want
		_face_timer = 0.0
		PathLog.event("FACE", self,
			"vira para " + ("direita" if want > 0.0 else "esquerda"), 2.0)


## Há alguma unidade sobreposta e à frente da direção desejada?
func _blocking_ahead(dir: Vector2):
	if world == null:
		return null
	var d: Vector2 = dir.normalized()
	for other in world.neighbor_units(position, SEPARATION_RADIUS * 2.0):
		if other == self or not other.alive():
			continue
		var rel: Vector2 = other.position - position
		var dist: float = rel.length()
		if dist >= radius() + other.radius():
			continue
		if dist > 0.001 and rel.dot(d) <= 0.0:
			continue
		return other
	return null


## O centro da unidade só pode estar em célula andável (sem atravessar paredes).
func _can_stand(pos: Vector2) -> bool:
	return world.grid.is_walkable(world.grid.cell_of(pos))


## Caminho acabou/falhou: em MOVE tenta de novo e, se desistir, volta a IDLE.
func _on_path_exhausted() -> void:
	match state:
		S.MOVE:
			_repath_or_stop()
		S.ATTACK_MOVE:
			# o caminho pode ter sido substituído por uma PERSEGUIÇÃO (alvo
			# adquirido no caminho): se estamos longe do destino original,
			# retoma a ordem em vez de virar IDLE no meio do mapa
			if move_target != Vector2.ZERO \
					and position.distance_to(move_target) > ARRIVAL_PX * 4.0:
				set_path_to(move_target)
				if not path.is_empty():
					return
			# chegou ao destino: vira guarda
			state = S.IDLE
		S.ATTACK:
			# recalcula SÓ se o alvo saiu de alcance — senão para e atira
			# (antes recalculava sempre: o "para em alcance" durava 1 frame e a
			# unidade voltava a andar até encostar no alvo)
			if attack_target != null and is_instance_valid(attack_target) \
					and not _in_reach():
				set_path_to(attack_target.position)


## Recalcula até 3 vezes; se falhar, larga a ordem em vez de ficar travada.
func _repath_or_stop() -> void:
	stuck_timer = 0.0
	path = PackedVector2Array()
	path_index = 0

	# O coletor tem lógica própria: move_target dele é (0,0) (nunca definido),
	# então recaminhar com ele mandava a unidade para o canto do mapa.
	# Peguei exatamente isso no PathLog: "RETURN ... alvo=(0,0)".
	if state == S.RETURN or state == S.HARVEST:
		_retries += 1
		if state == S.RETURN:
			_begin_return()
		else:
			harvest_cell = Vector2i(-1, -1)
			start_harvest()
		# mesma paciência do resto: 3 sem rota, 8 sem progresso
		var limit := 3 if path.is_empty() else 8
		PathLog.event("REPATH", self, "coletor tentativa %d/%d" % [_retries, limit], 0.0)
		if _retries < limit:
			return
		_retries = 0
		state = S.IDLE
		return

	if state == S.ATTACK and attack_target != null and is_instance_valid(attack_target):
		set_path_to(attack_target.position)
	elif move_target != Vector2.ZERO:
		set_path_to(move_target)

	if path.is_empty():
		# sem rota nenhuma: falha real, conta rápido
		_retries += 1
		PathLog.event("PATH_RETRY", self, "sem caminho (%d/3)" % _retries, 0.0)
		if _retries < 3:
			return
	else:
		# rota existe mas não há progresso (multidão / canto de parede):
		# na pesquisa em RTS, desistir no meio de uma coluna PIORA o atasco,
		# então só desiste depois de bem mais tempo
		_retries += 1
		PathLog.event("STALL", self, "rota ok, sem progresso (%d/8)" % _retries, 0.0)
		if _retries < 8:
			return

	_retries = 0
	path = PackedVector2Array()
	path_index = 0
	state = S.IDLE
	PathLog.event("GIVEUP", self,
		"alvo=(%d,%d)" % [int(move_target.x), int(move_target.y)], 0.0)
	if owner_id == 0 and _msg_cd <= 0.0 and game != null:
		_msg_cd = 6.0
		game.notify("Não consigo chegar ao destino", "error")

	# O contador NÃO zera quando um caminho novo é aceito: ele zera só quando a
	# unidade realmente anda. Sem isso, "caminho novo mas sem progresso" ficava
	# num laço infinito e a unidade nunca desistia da ordem.
	if _retries < 3:
		_retries += 1
		PathLog.event("REPATH", self, "tentativa %d/3 retries=%d" % [_retries, _retries], 0.0)
		if state == S.ATTACK and attack_target != null and is_instance_valid(attack_target):
			set_path_to(attack_target.position)
		elif move_target != Vector2.ZERO:
			set_path_to(move_target)
		if not path.is_empty():
			if _retries < 3:
				return
	# esgotou as tentativas
	PathLog.event("GIVEUP", self,
		"move_target=(%d,%d)" % [int(move_target.x), int(move_target.y)], 0.0)
	_retries = 0
	path = PackedVector2Array()
	path_index = 0
	state = S.IDLE
	if owner_id == 0 and _msg_cd <= 0.0 and game != null:
		_msg_cd = 6.0
		game.notify("Não consigo chegar ao destino", "error")


func _combat_tick(delta: float) -> void:
	# Alvo inválido? limpa
	if attack_target != null and not is_instance_valid(attack_target):
		attack_target = null
	if attack_target != null and attack_target.has_method("alive") and not attack_target.alive():
		attack_target = null

	if attack_target == null and def.can_attack:
		if acquire_timer <= 0.0:
			acquire_timer = 0.35
			attack_target = world.acquire_target(self)
		if attack_target == null:
			if state == S.ATTACK:
				# Parou para lutar saindo de um attack-move? Terminou o
				# combate → retoma o caminho em vez de esquecer a ordem.
				if _resume_atkmove and move_target != Vector2.ZERO:
					_resume_atkmove = false
					state = S.ATTACK_MOVE
					set_path_to(move_target)
				else:
					state = S.IDLE
			return

	if not def.can_attack or attack_target == null:
		return

	var dist := position.distance_to(attack_target.position)
	var reach := def.attack_range * Grid.CELL + radius() + _target_radius()

	if dist > reach:
		# persegue — mas NÃO a ordem simples (MOVE): quem recebeu ordem de
		# movimento segue o destino atirando só de passagem (decisão do jogador)
		if state != S.MOVE:
			if path.is_empty() or path_index >= path.size() or randf() < 0.02:
				# preserva o destino da ordem: set_path_to() sobrescreve
				# move_target em falha, e a perseguição usaria a posição do
				# alvo como novo destino (quebrando a retomada do attack-move)
				var keep := move_target
				set_path_to(attack_target.position)
				move_target = keep
		return

	# em alcance: para de andar e atira. Só o ATTACK_MOVE para — a ordem
	# simples (MOVE) segue o caminho atirando de passagem (decisão do jogador).
	# O guard `not attack_target.has_method("is_building")` era SEMPRE false
	# (Unit E Building definem is_building()), então o ramo nunca executava:
	# unidades atravessavam o inimigo e viravam IDLE em pleno combate.
	if state == S.ATTACK_MOVE:
		path = PackedVector2Array()
		state = S.ATTACK
		_resume_atkmove = true
	elif state == S.ATTACK or state == S.IDLE:
		# perseguia até aqui (caminho aponta para o centro do alvo): limpa,
		# senão continua andando até encostar — o alcance da arma é 78 px,
		# mas a mediana medida era 47 px (colada no alvo)
		if not path.is_empty():
			path = PackedVector2Array()
			path_index = 0

	if attack_target != null and is_instance_valid(attack_target):
		_update_facing(attack_target.position - position, delta)
	if fire_cooldown <= 0.0:
		fire_cooldown = def.cooldown
		world.perform_attack(self, attack_target, def.weapon, def.damage, 0.0)


func _target_radius() -> float:
	if attack_target != null and attack_target.has_method("radius"):
		return attack_target.radius()
	return 10.0


# ---------------------------------------------------------------------------
# Separação entre unidades (GDD 05 §2.2)
# ---------------------------------------------------------------------------
func _apply_separation(_delta: float) -> void:
	if world == null:
		return
	var push := Vector2.ZERO
	var me_r := radius()
	for other in world.neighbor_units(position, SEPARATION_RADIUS * 2.0):
		if other == self or not other.alive():
			continue
		var d := position.distance_to(other.position)
		var min_d: float = me_r + other.radius()
		if d >= min_d:
			continue
		# (a) responsabilidade de quem desvia: unidade PARADA não se move para
		#     dar passagem — quem tem caminho é que desvia. Pesquisa em RTS:
		#     unidades em posição não devem ser arrastadas por quem passa.
		#     Só cede se estiverem bem sobrepostas (precisam mesmo separar).
		var strength := 1.0
		if state == S.IDLE and path.is_empty():
			# Duas paradas e sobrepostas → separam normalmente (ninguém está
			# "passando", então não há ninguém para ceder passagem).
			var both_idle: bool = other.state == S.IDLE and other.path.is_empty()
			if not both_idle and d >= min_d * 0.5:
				# parada sendo atropelada por quem passa: cede DEVAGAR em vez
				# de nunca — o log mostrava unidades paradas encostadas no
				# coletor (gap 13 vs min 18) para sempre
				strength = 0.3
		if d < 0.001:
			# empilhadas no MESMO ponto: direção própria por unidade, senão
			# todas recebem o mesmo empurrão e nunca se separam
			var seed: float = float(get_instance_id() % 360)
			var ang0: float = seed * PI / 180.0
			push += Vector2(cos(ang0), sin(ang0)) * (min_d * 0.5) * strength
		else:
			push += (position - other.position).normalized() * (min_d - d) * 0.5 * strength
	if push == Vector2.ZERO:
		return

	# (b) com caminho ativo, projeta a evitação na PERPENDICULAR da direção
	#     desejada → desviam de lado em vez de brigar para trás (evita
	#     oscilação/tug-of-war entre "ir para o alvo" e "não encostar")
	if not path.is_empty() and path_index < path.size():
		var desired := path[path_index] - position
		if desired.length_squared() > 1.0:
			var dir := desired.normalized()
			var along := push.dot(dir)
			if along < 0.0:
				# O empurrão aponta CONTRA o caminho (vizinho logo à frente).
				# Removê-lo só (projeção perpendicular) deixava a força ~zero e
				# a unidade não desviava; mantê-lo gerava o "tug-of-war" que
				# cancelava o movimento todo frame. converte em desvio lateral:
				var back := -along
				var side := Vector2(-dir.y, dir.x)
				if not _can_stand(position + side * 6.0):
					side = -side
				push = (push - dir * along) + side * back

	if push == Vector2.ZERO:
		return
	var mag := minf(push.length(), SEPARATION_RADIUS)
	# A direção ideal pode apontar para dentro do prédio (unidade encostada no
	# canto). Gira em passos de 45° até achar célula andável — nunca 180°,
	# para não empurrar para cima do vizinho.
	for i in [0.0, 0.25, -0.25, 0.5, -0.5, 0.75, -0.75]:
		var ang: float = atan2(push.y, push.x) + PI * float(i)
		var np := position + Vector2(cos(ang), sin(ang)) * mag
		if _can_stand(np):
			if np != position:
				position = np
				queue_redraw()
			return
	# nenhuma direção livre: fica onde está — é um sintoma, registra
	PathLog.event("SEP_BLOCK", self,
		"push=(%d,%d) mag=%.1f" % [int(push.x), int(push.y), mag], 1.0)



# ---------------------------------------------------------------------------
# Dano
# ---------------------------------------------------------------------------
func take_damage(amount: float, weapon: String, attacker: Node2D) -> void:
	if not alive():
		return
	# M14: bark "sob fogo" (cooldown global em GameState — só jogador)
	if owner_id == 0 and game != null:
		game.bark("bark_fogo")
	var mult := Content.multiplier(weapon, def.armor)
	if OS.get_environment("RTS_DEBUG") == "1":
		var who := "null"
		if attacker != null and attacker.has_method("is_unit"):
			who = "%s(dono %d)" % [attacker.def.id, attacker.owner_id]
		print("[DANO] %s(dono %d) <- '%s' dmg=%.1f x%.2f alvo=%s alvoEstado=%d" % [
			def.id, owner_id, weapon, amount, mult, who, state])
	# kill instantâneo de infantaria (cão/comandão)
	if def.is_infantry and attacker != null and attacker.has_method("one_hit_infantry") and attacker.one_hit_infantry():
		if def.kind == "infantry":
			_die()
			return
	hp -= amount * mult
	queue_redraw()
	if hp <= 0.0:
		if OS.get_environment("RTS_DEBUG") == "1":
			var who := "?"
			if attacker != null and attacker.has_method("is_unit"):
				who = "%s(dono %d)" % [attacker.def.id, attacker.owner_id]
			print("[DANO] %s(dono %d) morre de '%s' dano=%.1f mult=%.2f atacante=%s" % [
				def.id, owner_id, weapon, amount, mult, who])
		_die()
		return
	# retaliação básica: ataca quem bateu se estiver armada
	if def.can_attack and attack_target == null and state != S.HARVEST and state != S.RETURN:
		if attacker is Node2D and attacker.has_method("alive") and attacker.alive():
			attack_target = attacker
			# veio de um attack-move? ao terminar a briga, retoma o caminho
			if state == S.ATTACK_MOVE:
				_resume_atkmove = true
			state = S.ATTACK


func one_hit_infantry() -> bool:
	return def != null and def.anti_infantry_onehit


func _die() -> void:
	state = S.DEAD
	world.on_unit_died(self)
	died.emit(self)
	if selected:
		game.set_selection([])
	queue_free()


# ---------------------------------------------------------------------------
# Combate: utilitários
# ---------------------------------------------------------------------------
func is_vehicle() -> bool:
	return def != null and def.kind == "vehicle"


# ---------------------------------------------------------------------------
# Economia do coletor (GDD 03 §3)
# ---------------------------------------------------------------------------
func start_harvest() -> void:
	if not def.harvests or not alive():
		return
	if dock == null or not is_instance_valid(dock) or not dock.alive():
		dock = world.find_dock(owner_id, position)
		if dock == null:
			state = S.IDLE
			return
	if cargo >= def.carry_capacity:
		_begin_return()
		return
	if harvest_cell.x < 0 or world.grid.resource_amount_at(harvest_cell) <= 0:
		harvest_cell = world.best_resource_cell(position)
		if harvest_cell.x < 0:
			if cargo > 0:
				_begin_return()
			else:
				state = S.IDLE
			return
		state = S.HARVEST
		set_path_to(world.grid.center(harvest_cell))
		return
	state = S.HARVEST


func _harvest_tick(delta: float) -> void:
	if cargo >= def.carry_capacity:
		_begin_return()
		return
	if harvest_cell.x < 0 or world.grid.resource_amount_at(harvest_cell) <= 0:
		var next = world.best_resource_cell(position)
		if next.x < 0:
			if cargo > 0:
				_begin_return()
			else:
				state = S.IDLE
			return
		harvest_cell = next
		set_path_to(world.grid.center(harvest_cell))
		return

	var cell_center = world.grid.center(harvest_cell)
	if position.distance_to(cell_center) > Grid.CELL * 0.75:
		if path.is_empty() or path_index >= path.size():
			set_path_to(cell_center)
		_move_tick(delta)
		return

	# colhendo
	var cell_resource = world.grid.resource_at(harvest_cell)
	if cargo_kind == 0:
		cargo_kind = cell_resource
	elif cargo_kind != cell_resource:
		_begin_return()
		return
	_harvest_acc += def.harvest_rate * delta
	var want := int(_harvest_acc)
	if want > 0:
		_harvest_acc -= float(want)
		var taken = world.grid.take_resource(harvest_cell, want)
		cargo += taken
		if taken > 0:
			world.queue_ore_redraw()
	queue_redraw()


func _begin_return() -> void:
	if dock == null or not is_instance_valid(dock) or not dock.alive():
		dock = world.find_dock(owner_id, position)
		if dock == null:
			state = S.IDLE
			return
	state = S.RETURN
	set_path_to(dock.dock_position())


func _return_tick(delta: float) -> void:
	if dock == null or not is_instance_valid(dock) or not dock.alive():
		dock = world.find_dock(owner_id, position)
		if dock == null:
			state = S.IDLE
			return
	if cargo <= 0:
		state = S.IDLE
		return

	var target = dock.dock_position()
	# tolerância de acostagem: chega se estiver encostado no prédio
	var docked: bool = dock.rect_px().grow(float(Grid.CELL)).has_point(position)
	if not docked and position.distance_to(target) > Grid.CELL * 1.6:
		if path.is_empty() or path_index >= path.size():
			set_path_to(target)
		_move_tick(delta)
		_deposit_timer = 0.0
		return

	_deposit_timer += delta
	if _deposit_timer < 0.25:
		return
	_deposit_timer = 0.0
	# deposita um lote (GDD 03 §2: minério = 1 cr/unid, gem = 2 cr/unid)
	var batch: int = mini(cargo, 250)
	var value_per_unit := 2 if cargo_kind == 2 else 1
	cargo -= batch
	game.add_income(owner_id, batch * value_per_unit)
	queue_redraw()
	if cargo <= 0:
		cargo_kind = 0
		state = S.IDLE


# ---------------------------------------------------------------------------
# Desenho (placeholder — M8 troca por sprite)
# ---------------------------------------------------------------------------
func _draw() -> void:
	if state == S.DEAD:
		return
	# inimigos fora da visão não são desenhados (GDD 05 §5)
	if world != null and not world.is_visible_to_player(self):
		return
	var col := faction_color()
	var r := radius()

	# sombra projetada: elipse deslocada p/ baixo-direita (profundidade)
	draw_set_transform(Vector2(3, 4), 0.0, Vector2(1.4, 0.75))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- corpo: sprite pixel art quando disponível (senão, placeholder) -------
	var tex := SpriteBank.unit_texture(def.id)
	var vis_r := r
	if tex != null:
		var tsize := tex.get_size()
		vis_r = maxf(r, SpriteBank.content_half_extent(tex))
		var rect := Rect2(-tsize * 0.5, tsize)
		if facing < 0.0:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect(tex, rect, false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(tex, rect, false)
	else:
		if def.is_infantry:
			draw_circle(Vector2.ZERO, r, col)
			draw_arc(Vector2.ZERO, r, 0, TAU, 12, Color(0, 0, 0, 0.65), 1.5, true)
			if def.role == "support":
				draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
			if def.anti_infantry_onehit:
				draw_circle(Vector2.ZERO, 3.0, Color("#E8E8E8"))
		else:
			var w := r * 2.0
			var h := r * 1.5
			draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), col, true)
			draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), Color(0, 0, 0, 0.7), false, 1.5)
			var turret_dir := Vector2(facing, 0)
			if attack_target != null and is_instance_valid(attack_target):
				turret_dir = (attack_target.position - position).normalized()
			draw_line(Vector2.ZERO, turret_dir * r * 1.1, Color(0, 0, 0, 0.75), 3.0)
			draw_circle(Vector2.ZERO, r * 0.42, Color(col).lightened(0.18))

	# seleção
	if selected:
		draw_arc(Vector2.ZERO, vis_r + 3.0, 0, TAU, 20, sel_color(), 1.5, true)
		# alcance da arma: borda do círculo = distância em que a BORDA do
		# inimigo fica a attack_range da minha borda (fuzileiro: 64+7=71px,
		# centróide do alvo a 78px = reach exato vs outro fuzileiro)
		if def.can_attack:
			var rr := def.attack_range * Grid.CELL + radius()
			var ac := sel_color()
			ac.a = 0.35
			draw_arc(Vector2.ZERO, rr, 0, TAU, 40, ac, 1.0, true)

	# barra de vida
	if hp < def.max_hp or selected:
		var w := maxf(vis_r * 2.0, 16.0)
		var y := -vis_r - 7.0
		draw_rect(Rect2(-w * 0.5, y, w, 3.0), Color(0, 0, 0, 0.6), true)
		var ratio := clampf(hp / def.max_hp, 0.0, 1.0)
		var hcol := Color("#4CAF50") if ratio > 0.5 else (Color("#FFC107") if ratio > 0.25 else Color("#F44336"))
		draw_rect(Rect2(-w * 0.5, y, w * ratio, 3.0), hcol, true)

	# M14: insígnia de veterania (1–3 estrelas douradas acima da barra de HP)
	if vet > 0:
		var sy := -vis_r - 12.0
		for i in vet:
			var sx := float(vet - 1 - i * 2) * 3.0
			draw_circle(Vector2(sx, sy), 1.8, Color(1.0, 0.84, 0.32, 0.95))

	# carga do coletor
	if def.harvests and cargo > 0:
		var ratio := clampf(float(cargo) / float(def.carry_capacity), 0.0, 1.0)
		draw_rect(Rect2(-8, vis_r + 3, 16 * ratio, 3.0), Color("#C9A227"), true)
