extends Node
class_name AIController
## IA do oponente (GDD 07): macro build order, produção, ondas e defesa.
## Parâmetros de dificuldade vêm de `GameState.diff_param` (GDD 07 §7).

const TICK := 1.0

var game = null
var world = null
var build: BuildSystem = null

var timer := 0.0
## segundos até a 1ª onda (diff: 600/480/360 = 10/8/6 min)
var wave_timer := 480.0
## força mínima para sair (diff: 4/6/9)
var min_force := 6
## reação a ataque na base (diff: 6/3/1 s)
var reaction_delay := 3.0
## erros intencionais: chance de atrasar uma ordem em 1..N s (GDD 07 §7)
var mistake_chance := 0.12
var mistake_delay := 2.0
## expansão: "never" | "phase2" | "aggressive"
var expansion := "phase2"
var plan_index := 0
var _spot_fail := 0
var _diag_tank_next := 0.0   # M9: janela do diagnóstico do 1º blindado
var attack_target := Vector2.ZERO
var scouting_done := false
## timer da reação de defesa (começa negativo = sem ameaça pendente)
var _reaction_timer := -1.0

var PLAN := [
	"warfactory", "power", "barracks", "refinery", "silo", "power",
	"flametower", "warfactory", "radar", "refinery", "apower", "tesla",
]


func _ready() -> void:
	timer = 2.0
	# puxa os parâmetros da dificuldade escolhida (GDD 07 §7)
	wave_timer = float(game.diff_param("first_attack"))
	min_force = int(game.diff_param("wave"))
	reaction_delay = float(game.diff_param("reaction"))
	mistake_chance = float(game.diff_param("mistake_chance"))
	mistake_delay = float(game.diff_param("mistake_delay"))
	expansion = String(game.diff_param("expand"))
	# variantes de plano por expansão (GDD 07 §7): Fácil nunca expande
	# (sem refinarias extras), Difícil encaixa a 2ª refinaria o quanto antes
	# (~3:00), Normal mantém o plano original (2ª fase).
	if expansion == "never":
		PLAN = [
			"warfactory", "power", "barracks", "silo", "power",
			"flametower", "warfactory", "radar", "apower", "tesla",
		]
	elif expansion == "aggressive":
		# Fábrica primeiro (destrava coletor/tanque) e a 2ª refinaria logo
		# em seguida — a janela de economia de 2000 precisa acontecer COM a
		# Fábrica já ativa, senão o coletor fica bloqueado e a IA fica mais
		# fraca que a Normal (inversão detectada na validação da sessão 4)
		PLAN = [
			"warfactory", "refinery", "power", "barracks", "silo",
			"power", "flametower", "warfactory", "radar", "apower", "tesla",
		]


func _process(delta: float) -> void:
	if game.game_finished:
		return
	# onda conta em tempo REAL (independe dos erros intencionais abaixo)
	wave_timer -= delta
	timer -= delta
	if timer > 0.0:
		return
	timer = TICK
	if OS.get_environment("RTS_DEBUG") == "1":
		print("[AI] tick cr=%d harv<3=%s" % [game.credits_of(1),
			str(world.units_of(1).filter(func(u): return is_instance_valid(u) and u.def.harvests).size() < 3)])
	# erros intencionais (GDD 07 §7): atrasa ordens de build/produção para
	# parecer humano — defesa e ondas continuam no tempo certo
	if mistake_chance > 0.0 and randf() < mistake_chance:
		timer = randf_range(1.0, mistake_delay)
	else:
		_macro()
		_produce()
	_defense_check()
	_attack_waves()


func _enemy_faction() -> String:
	return game.enemy_faction


## Custo da próxima construção pendente do plano (para a IA poupar dinheiro).
func _next_plan_cost() -> int:
	if plan_index >= PLAN.size():
		return 0
	var id: String = PLAN[plan_index]
	if game.building_unlocked(1, id) != "":
		return 0
	return game.building_def(id).cost


## Exército de combate (sem coletores).
func _army_size() -> int:
	var n := 0
	for u in world.units_of(1):
		if is_instance_valid(u) and u.def.can_attack:
			n += 1
	return n


## Reserva de caixa: baixa enquanto o exército for pequeno (defesa primeiro),
## alta quando há forças suficientes (hora de poupar para expandir).
func _reserve() -> int:
	if _army_size() < 8:
		return 500
	return _next_plan_cost()


func _rifle_id() -> String:
	return "rifle_soviet" if _enemy_faction() == "soviet" else "rifle_allied"


# ---------------------------------------------------------------------------
func _macro() -> void:
	# posiciona prédio pronto
	var ready := build.ready_building(1)
	if ready != "":
		var origin := _find_spot(ready)
		if origin.x >= 0:
			world.spawn_building(ready, 1, origin, false)
			build.place(1)
			_spot_fail = 0
		else:
			# válvula de escape: sem lugar, devolve o dinheiro e segue o plano
			_spot_fail += 1
			if _spot_fail > 12:
				_spot_fail = 0
				build.discard(1)
		return

	if not build.queue_of(1).is_empty():
		return

	# consome o plano até achar algo viável
	for i in range(plan_index, PLAN.size()):
		var id: String = PLAN[i]
		if game.building_unlocked(1, id) != "":
			continue
		if game.credits_of(1) < game.building_def(id).cost:
			# não avança: espera dinheiro
			return
		if build.request(1, id) == "":
			plan_index = i + 1
			return
	# plano terminou: mantém construindo usina/refinaria extras
	if game.credits_of(1) > 1200:
		var filler := "refinery"
		if expansion == "never":
			# Fácil não expande: gasta em silo (armazenamento) no lugar
			filler = "silo"
		if game.power_of(1)["ratio"] < 1.2:
			filler = "power"
		if game.building_unlocked(1, filler) == "":
			build.request(1, filler)


## Busca célula válida em espiral ao redor do QG (GDD 05 §3.2).
func _find_spot(building_id: String) -> Vector2i:
	var yards = world.buildings_of(1)
	var home := Vector2i(112, 15)
	if not yards.is_empty():
		home = yards[0].cell_origin
	var d: BuildingDef = game.building_def(building_id)
	for r in range(1, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var origin := Vector2i(home.x + dx, home.y + dy)
				if _fits(origin, building_id):
					return origin
	return Vector2i(-1, -1)


func _fits(origin: Vector2i, building_id: String) -> bool:
	# usa a MESMA validação do jogador (footprint + build radius + anel de 1
	# célula livre + nenhuma unidade em cima) — GDD 05 §3.2
	return world.can_place(building_id, origin, 1)


# ---------------------------------------------------------------------------
func _produce() -> void:
	if game.credits_of(1) < 250:
		return

	# coletores: manter 3 (só gasta o que sobra acima de uma reserva FIXA —
	# sem ela a reserva do plano, de 2000, bloqueava o coletor de 900 para
	# sempre com cap de armazenamento 2000 e a IA ficava com 1 coletor só)
	var harvesters = world.units_of(1).filter(
		func(u): return is_instance_valid(u) and u.def.harvests)
	if harvesters.size() < 3 and _spend_ok("harvester", 500):
		if build.request_unit(1, "harvester") == "":
			return

	# infantaria (escalão base)
	var infantry = world.units_of(1).filter(
		func(u): return is_instance_valid(u) and u.def.is_infantry and not u.def.harvests)

	# blindados ANTES do teto de infantaria: com o escalão formado (≥6) a
	# proporção 1:3 puxa o 1º veículo para ~3–4 min (GDD 01 §6). Antes a IA
	# fazia 14 fuzileiros primeiro e o 1º tanque só saía ~1 min atrasado.
	var tanks = world.units_of(1).filter(
		func(u): return is_instance_valid(u) and u.def.kind == "vehicle" and not u.def.harvests)
	# M9: diagnóstico do portão do 1º blindado (RTS_DEBUG=1)
	if OS.get_environment("RTS_DEBUG") == "1" and tanks.is_empty() \
			and game.elapsed >= _diag_tank_next:
		_diag_tank_next = game.elapsed + 30.0
		print("[DIAG-TANK] t=%.0f cred=%d resv=%d inf=%d plan=%d[%s] unlock='%s' spend=%s" % [
			game.elapsed, game.credits_of(1), _reserve(), infantry.size(),
			plan_index, str(PLAN[min(plan_index, PLAN.size() - 1)]),
			str(game.unit_unlocked(1, "medium_tank")), str(_spend_ok("medium_tank"))])
	if tanks.size() < 8 and infantry.size() >= 6 \
			and tanks.size() * 3 < infantry.size():
		var tid := "heavy_tank" if _enemy_faction() == "soviet" else "medium_tank"
		if game.unit_unlocked(1, tid) and _spend_ok(tid, 500):
			var r := build.request_unit(1, tid)
			if OS.get_environment("RTS_DEBUG") == "1":
				print("[DIAG-TANK] FILA t=%.0f inf=%d -> '%s'" % [
					game.elapsed, infantry.size(), r])
			return

	if infantry.size() < 14:
		var id := _rifle_id()
		if randf() < 0.45:
			id = "rocket"
		if game.unit_unlocked(1, id) and _spend_ok(id):
			build.request_unit(1, id)
			return


## Só compra unidade se sobrar a reserva. Por padrão é a reserva do plano
## (próxima construção); `forced_reserve` sobrescreve para itens com reserva
## própria (coletor = investimento de economia, GDD 03 §4).
func _spend_ok(unit_id: String, forced_reserve := -1) -> bool:
	var d: UnitDef = game.unit_def(unit_id)
	if d == null:
		return false
	var reserve := _reserve() if forced_reserve < 0 else forced_reserve
	return game.credits_of(1) - d.cost >= reserve


# ---------------------------------------------------------------------------
func _defense_check() -> void:
	var threat = null
	var best_d := 16.0 * Grid.CELL
	for u in world.units:
		# só unidades inimigas (dono 0) contam como ameaça
		if not is_instance_valid(u) or u.owner_id == 1 or not u.alive():
			continue
		for b in world.buildings_of(1):
			if not is_instance_valid(b):
				continue
			var d = u.position.distance_to(b.position)
			if d < best_d:
				best_d = d
				threat = u
	var base_threat := threat != null
	# coletor atacado tem prioridade
	if threat == null:
		for h in world.units_of(1):
			if not is_instance_valid(h) or not h.def.harvests:
				continue
			for u in world.units:
				if not is_instance_valid(u) or u.owner_id != 0 or not u.alive():
					continue
				if u.position.distance_to(h.position) < 8.0 * Grid.CELL:
					threat = u
					break
			if threat != null:
				break
	if threat == null:
		_reaction_timer = -1.0
		return

	# reação a ataque NA BASE respeita o atraso da dificuldade; defesa de
	# coletor é imediata (é a economia — GDD 07 §7 fala só em "ataque na base")
	if base_threat:
		if _reaction_timer < 0.0:
			_reaction_timer = reaction_delay
		_reaction_timer -= TICK
		if _reaction_timer > 0.0:
			return

	var done := 0
	for u in world.units_of(1):
		if not is_instance_valid(u) or u.def.harvests or not u.def.can_attack:
			continue
		if u.state != Unit.S.ATTACK and u.state != Unit.S.ATTACK_MOVE:
			u.order_attack(threat)
			done += 1
		if done >= 8:
			break


# ---------------------------------------------------------------------------
func _attack_waves() -> void:
	# wave_timer decai em _process (tempo real) — aqui só dispara

	# M12: sob blecaute a IA se recolhe (sem energia para defesa, não ataca)
	if game.sabotaged(1):
		return

	if attack_target == Vector2.ZERO:
		var pbuildings = world.buildings_of(0)
		if pbuildings.is_empty():
			attack_target = Vector2(15, 77) * Grid.CELL
		else:
			attack_target = pbuildings[0].position

	# unidades livres prontas para atacar
	var ready := []
	for u in world.units_of(1):
		if not is_instance_valid(u) or not u.def.can_attack or u.def.harvests:
			continue
		if u.state == Unit.S.IDLE:
			ready.append(u)

	if ready.size() >= min_force and wave_timer <= 0.0:
		# Formação, não "todas no mesmo ponto" — era garantia de empilhamento
		world.order_formation(ready, attack_target, true)
		wave_timer = 35.0
		if randf() < 0.5:
			game.notify("O inimigo está montando um ataque!", "danger")
		return

	# unidade isolada volta para a base
	if ready.size() > 0 and wave_timer > 20.0:
		var yard = world.buildings_of(1)
		if not yard.is_empty():
			for u in ready:
				if u.position.distance_to(yard[0].position) > 30.0 * Grid.CELL:
					u.order_move(yard[0].position)
