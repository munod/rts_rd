extends Node
## Autoload `GameState` — estado global, dados, seleção e sinais.
## Não desenha nada; só guarda estado e expõe consultas.

signal credits_changed(player: int)
signal power_changed(player: int)
signal selection_changed(selection: Array)
signal notify_requested(text: String, kind: String)
signal building_ready(player: int, building_id: String)
signal game_over(winner: int)

const FACTION_ALLIED := "allied"
const FACTION_SOVIET := "soviet"

## jogador humano por padrão
const HUMAN_PLAYER := 0

var unit_defs: Dictionary = {}
var building_defs: Dictionary = {}

var world = null                    # World (setado pela Main)
var credits: Array[int] = []
var faction: String = ""
var enemy_faction: String = ""

var selection: Array = []
var active_player := 0
var game_finished := false

var elapsed := 0.0
## M12 — energia tática: rota de prioridade do jogador (0/1/2) e sabotagem.
var power_route := 0
var _sab_timer := 0.0
var _sab_cd := 0.0
var _sab_target := 1
var _bark_last: Dictionary = {}   # cooldown por fala (definido em bark())
## M13 — modo de partida (menu define antes de iniciar) e estado da
## Sobrevivência (ondas, pontuação e upgrades acumulativos).
var mode := "skirmish"
var surv_wave := 0
var surv_score := 0
var surv_damage := 1.0
var surv_speed := 1.0
var surv_power := 0
## M15 — campanha: missão atual, debriefing da tela de fim e página que o
## menu deve abrir ao voltar de uma missão ("camp" = briefing da próxima).
var mission_index := 0
var campaign_debrief := ""
var menu_page := ""
## M16: campanha ativa ("allied" | "soviet") — definida na escolha de facção.
var campaign := "allied"

# ---------------------------------------------------------------------------
# Dificuldade (GDD 07 §7) + métricas de partida (M9)
# ---------------------------------------------------------------------------
## Parâmetros da IA por dificuldade. `income`/`hp` multiplicam SÓ o jogador 1;
## o resto afeta timing/decisões do AIController.
const DIFF_PARAMS := {
	"easy": {
		"income": 0.8, "hp": 0.9, "first_attack": 600.0, "wave": 4,
		"reaction": 6.0, "expand": "never",
		"mistake_chance": 0.4, "mistake_delay": 4.0,
	},
	"normal": {
		"income": 1.0, "hp": 1.0, "first_attack": 480.0, "wave": 6,
		"reaction": 3.0, "expand": "phase2",
		"mistake_chance": 0.12, "mistake_delay": 2.0,
	},
	"hard": {
		"income": 1.15, "hp": 1.0, "first_attack": 360.0, "wave": 9,
		"reaction": 1.0, "expand": "aggressive",
		"mistake_chance": 0.02, "mistake_delay": 1.0,
	},
}

## easy | normal | hard — escolhida no menu; `RTS_DIFFICULTY` sobrescreve no
## boot (testes headless). `set_difficulty()` valida o valor.
var difficulty := "normal"

## Renda acumulada (só coleta — não inclui venda/estorno) e instante do 1º
## veículo de cada jogador: alimentam o resumo `[METRICS]`.
var income_total: Array[int] = [0, 0]
var first_vehicle_at: Array[float] = [-1.0, -1.0]

## true enquanto uma partida está ativa (evita imprimir métricas ao sair no
## menu) e flag anti-duplicação do resumo.
var _match_active := false
var _metrics_printed := false


func _ready() -> void:
	unit_defs = Content.units()
	building_defs = Content.buildings()
	for i in 9:
		control_groups.append([])
	var env_dif := OS.get_environment("RTS_DIFFICULTY").to_lower()
	if DIFF_PARAMS.has(env_dif):
		difficulty = env_dif


func set_difficulty(d: String) -> void:
	difficulty = d if DIFF_PARAMS.has(d) else "normal"


func diff_param(key: String) -> Variant:
	return DIFF_PARAMS[difficulty][key]


## Multiplicador de renda da dificuldade (só a IA; GDD 07 §7).
func income_mult(pid: int) -> float:
	return 1.0 if pid == HUMAN_PLAYER else float(diff_param("income"))


## Multiplicador de HP da dificuldade (só a IA; GDD 07 §7).
func hp_mult(pid: int) -> float:
	return 1.0 if pid == HUMAN_PLAYER else float(diff_param("hp"))


## Renda de coleta: aplica o multiplicador da dificuldade e alimenta a
## métrica de income/min. Estornos/vendas continuam em `add_credits`.
func add_income(pid: int, amount: int) -> void:
	var v := int(round(float(amount) * income_mult(pid)))
	income_total[pid] += maxi(v, 0)
	add_credits(pid, v)


## Registra o instante do 1º veículo (tanque/etc.) do jogador.
func record_first_vehicle(pid: int) -> void:
	if first_vehicle_at[pid] < 0.0:
		first_vehicle_at[pid] = elapsed


## Zera tudo para uma nova partida. A dificuldade é PRESERVADA (é ela que o
## menu escolhe). Chamado pelo `main._ready` — cobre menu, restart e o
## escape hatch `godot --path game res://scenes/main.tscn`.
func reset_match() -> void:
	game_finished = false
	elapsed = 0.0
	world = null
	selection = []
	active_player = HUMAN_PLAYER
	credits = []
	faction = ""
	enemy_faction = ""
	income_total = [0, 0]
	first_vehicle_at = [-1.0, -1.0]
	_storage_warn_cd = 0.0
	_metrics_printed = false
	# M12: estado de energia tática/sabotagem zerado entre partidas
	power_route = 0
	_sab_timer = 0.0
	_sab_cd = 0.0
	_bark_last.clear()
	# M13: estado da Sobrevivência zerado (o mode é do menu, não zera aqui)
	surv_wave = 0
	surv_score = 0
	surv_damage = 1.0
	surv_speed = 1.0
	surv_power = 0
	# M15: o debriefing é por partida; mission_index/menu_page são do menu
	campaign_debrief = ""
	_match_active = true
	for i in control_groups.size():
		control_groups[i] = []


## Chamado pelo menu: sair da partida (não imprime métricas ao fechar no menu).
func leave_match() -> void:
	_match_active = false


## Resumo `[METRICS]` (RTS_DEBUG=1): duração, renda/min e tempo até o 1º
## veículo — a base da validação das dificuldades (M9).
func print_metrics(winner: int) -> void:
	if _metrics_printed:
		return
	_metrics_printed = true
	if OS.get_environment("RTS_DEBUG") != "1":
		return
	var mins := maxf(elapsed / 60.0, 0.001)
	print("[METRICS] dif=%s dur=%.1fs vencedor=%s" % [
		difficulty, elapsed, "?" if winner < 0 else str(winner)])
	print("[METRICS] renda/min jog=%d (total %d) ia=%d (total %d)  1o_veiculo jog=%s ia=%s" % [
		int(income_total[0] / mins), income_total[0],
		int(income_total[1] / mins), income_total[1],
		_fmt_secs(first_vehicle_at[0]), _fmt_secs(first_vehicle_at[1])])


func _fmt_secs(v: float) -> String:
	return "-" if v < 0.0 else "%.1fs" % v


func _exit_tree() -> void:
	# fecha o jogo no meio de uma partida (ex.: --quit-after nos testes)
	if _match_active and not _metrics_printed:
		print_metrics(-1)


# ---------------------------------------------------------------------------
# Grupos de controle (GDD 06 — Ctrl+1..9 / 1..9 / Shift+1..9)
# ---------------------------------------------------------------------------
var control_groups: Array = []


func assign_group(idx: int, items: Array) -> void:
	var g := []
	for it in items:
		if is_instance_valid(it) and it.has_method("is_unit") and it.is_unit() \
				and it.owner_id == HUMAN_PLAYER and it.alive():
			g.append(it)
	control_groups[idx] = g
	notify("Grupo %d: %d unidade(s)" % [idx + 1, g.size()], "info")


## Retorna só as unidades do grupo que ainda estão vivas (e limpa a lista).
func group_units(idx: int) -> Array:
	var out := []
	for it in control_groups[idx]:
		if is_instance_valid(it) and it.has_method("alive") and it.alive():
			out.append(it)
	control_groups[idx] = out
	return out


func select_group(idx: int, additive: bool) -> void:
	var units := group_units(idx)
	if units.is_empty():
		notify("Grupo %d vazio — selecione e use Ctrl+%d" % [idx + 1, idx + 1], "error")
		return
	if additive:
		var sel := selection.duplicate()
		for u in units:
			if not sel.has(u):
				sel.append(u)
		set_selection(sel)
	else:
		set_selection(units)


func _process(delta: float) -> void:
	elapsed += delta
	_storage_warn_cd = maxf(0.0, _storage_warn_cd - delta)
	_sab_timer = maxf(0.0, _sab_timer - delta)
	_sab_cd = maxf(0.0, _sab_cd - delta)
	for k in _bark_last.keys():
		_bark_last[k] = maxf(0.0, float(_bark_last[k]) - delta)


## M14 — fala curta de unidade ("barks") com cooldown POR FALA (A):
## "Estamos sob fogo!" não repete a cada hit (8 s), enquanto move/ataque
## podem voltar em 1,5–2 s. A prioridade de canal (C) fica em
## AudioManager.play_eva — barks cedem espaço para alertas da EVA.
const BARK_COOLDOWNS := {
	"bark_fogo": 8.0,
	"bark_sim": 1.5,
	"bark_move": 1.5,
	"bark_ataque": 2.0,
}

func bark(id: String) -> void:
	if game_finished:
		return
	if float(_bark_last.get(id, 0.0)) > 0.0:
		return
	_bark_last[id] = float(BARK_COOLDOWNS.get(id, 1.5))
	AudioManager.play_eva(id)


# ---------------------------------------------------------------------------
# Jogadores
# ---------------------------------------------------------------------------
func setup_players(player_faction: String) -> void:
	faction = player_faction
	enemy_faction = Content.FACTION_SOVIET if player_faction == Content.FACTION_ALLIED else Content.FACTION_ALLIED
	credits = [0, 0]
	# Capacidade inicial = 1 Refinaria (2000). Começa com 1500: força a
	# primeira janela de renda antes da Fábrica de Guerra (2000).
	credits[0] = 1500
	credits[1] = 1500


func player_faction(pid: int) -> String:
	return faction if pid == 0 else enemy_faction


# ---------------------------------------------------------------------------
# Créditos / energia
# ---------------------------------------------------------------------------
func credits_of(pid: int) -> int:
	return credits[pid]


func add_credits(pid: int, amount: int) -> void:
	# Armazenamento: excedente além da capacidade é queimado (GDD 03 §5).
	var cap := storage_of(pid)
	var value := credits[pid] + amount
	if cap > 0:
		if value > cap:
			value = cap
			_warn_storage(pid)
	elif amount > 0:
		value = credits[pid]
	credits[pid] = maxi(value, 0)
	credits_changed.emit(pid)


var _storage_warn_cd := 0.0


func _warn_storage(pid: int) -> void:
	if pid != 0:
		return
	if _storage_warn_cd > 0.0:
		return
	_storage_warn_cd = 12.0
	notify("Armazenamento insuficiente — construa um Silo", "error")


func spend(pid: int, amount: int) -> bool:
	if credits[pid] < amount:
		return false
	credits[pid] -= amount
	credits_changed.emit(pid)
	return true


func refund(pid: int, amount: int) -> void:
	add_credits(pid, amount)


func storage_of(pid: int) -> int:
	var total := 0
	if world == null:
		return 0
	for b in world.buildings_of(pid):
		var d: BuildingDef = b.def
		total += d.storage
	return total


func power_of(pid: int) -> Dictionary:
	var produced := 0
	var consumed := 0
	if world != null:
		for b in world.buildings_of(pid):
			var d: BuildingDef = b.def
			if not b.is_active():
				continue
			if d.power >= 0:
				produced += d.power
			else:
				consumed += -d.power
	# M13: bônus de energia dos upgrades da Sobrevivência (só do jogador)
	if pid == HUMAN_PLAYER and surv_power > 0:
		produced += surv_power
	# M12: blecaute de sabotagem zera a GERAÇÃO do alvo (déficit = 100%;
	# a demanda continua contando, senão deficit viraria 0 por consumed=0)
	if sabotaged(pid):
		produced = 0
	var available := produced - consumed
	# ratio: oferta / demanda (>=1.0 = energia ok)
	var ratio := 1.0
	if consumed > 0:
		ratio = float(produced) / float(consumed)
	# deficit: fração da demanda NÃO atendida (0 = tudo funcionando)
	var deficit := 0.0
	if consumed > 0:
		deficit = clampf(1.0 - float(produced) / float(consumed), 0.0, 1.0)
	return {
		"produced": produced, "consumed": consumed,
		"available": available, "ratio": ratio, "deficit": deficit,
	}


## Multiplicador de velocidade de produção devido à energia (GDD 03 §6.2).
func power_speed_mult(pid: int) -> float:
	var deficit: float = power_of(pid)["deficit"]
	# M12 — rota de energia do jogador: produção sofre mais (Defesas) ou
	# menos (Produção) com o mesmo déficit bruto.
	if pid == HUMAN_PLAYER:
		match power_route:
			1:
				deficit = clampf(deficit * 1.35, 0.0, 1.0)
			2:
				deficit = clampf(deficit * 0.65, 0.0, 1.0)
	if deficit < 0.01:
		return 1.0
	if deficit < 0.25:
		return 0.75    # 1-24% da demanda insatisfeita → construção -25%
	if deficit < 0.50:
		return 0.40    # 25-49% → construção -60%
	return 0.15        # >=50% → construção -85%


## Defesas e radar só funcionam com < 50% de déficit (GDD 03 §6.2).
func has_power(pid: int) -> bool:
	var deficit: float = power_of(pid)["deficit"]
	var limiar := 0.50
	# M12 — rota de energia: "Defesas" segura até 75%, "Produção" cai aos 25%
	if pid == HUMAN_PLAYER:
		match power_route:
			1:
				limiar = 0.75
			2:
				limiar = 0.25
	return deficit < limiar


# ---------------------------------------------------------------------------
# M12 — Energia tática: rotas de prioridade e sabotagem de rede
# ---------------------------------------------------------------------------
## Cicla a rota de energia do jogador: Equilibrado → Defesas → Produção.
func cycle_power_route() -> void:
	set_power_route((power_route + 1) % 3)


func set_power_route(route: int) -> void:
	if route == power_route:
		return
	power_route = route
	power_changed.emit(HUMAN_PLAYER)
	notify("Energia — prioridade: " + Content.POWER_ROUTES[route], "ok")


## True enquanto o `pid` está sob blecaute de sabotagem.
func sabotaged(pid: int) -> bool:
	return pid == _sab_target and _sab_timer > 0.0


func sabotage_state() -> Dictionary:
	return {"timer": _sab_timer, "cooldown": _sab_cd}


## Sabota a rede do inimigo (M12). Retorna "" em sucesso ou o motivo.
func try_sabotage() -> String:
	var s := Content.SABOTAGE
	if _sab_cd > 0.0:
		return "Sabotagem em recarga (%d s)" % int(ceil(_sab_cd))
	if not spend(HUMAN_PLAYER, int(s["cost"])):
		return "Créditos insuficientes para sabotar (%d)" % int(s["cost"])
	_sab_timer = float(s["duration"])
	_sab_cd = float(s["cooldown"])
	notify("Rede inimiga sabotada! %d s sem energia." % int(s["duration"]), "ok")
	AudioManager.play_sfx("power_down")
	AudioManager.play_eva("sabotagem")
	return ""


# ---------------------------------------------------------------------------
# Consultas de construção
# ---------------------------------------------------------------------------
func buildings_of_id(pid: int, building_id: String) -> Array:
	if world == null:
		return []
	var out := []
	for b in world.buildings_of(pid):
		if b.def.id == building_id and b.is_active:
			out.append(b)
	return out


func has_building(pid: int, building_id: String) -> bool:
	return not buildings_of_id(pid, building_id).is_empty()


func count_building(pid: int, building_id: String) -> int:
	return buildings_of_id(pid, building_id).size()


func unit_def(id: String) -> UnitDef:
	return unit_defs.get(id) as UnitDef


func building_def(id: String) -> BuildingDef:
	return building_defs.get(id) as BuildingDef


## A unidade é desta facção (ou compartilhada) e algum prédio sabe produzi-la?
func unit_unlocked(pid: int, unit_id: String) -> bool:
	var d := unit_def(unit_id)
	if d == null:
		return false
	if d.faction != "" and d.faction != player_faction(pid):
		return false
	return _produced_by_other(pid, unit_id)


func _produced_by_other(pid: int, unit_id: String) -> bool:
	for b in world.buildings_of(pid):
		if b.def.produces.has(unit_id) and b.is_active:
			return true
	return false


## O prédio pode ser construído? Devolve motivo da negação ("" se pode).
func building_unlocked(pid: int, building_id: String) -> String:
	var d := building_def(building_id)
	if d == null:
		return "desconhecido"
	if d.faction != "" and d.faction != player_faction(pid):
		return "outra facção"
	for r in d.requires:
		if not has_building(pid, r):
			return "requer " + (building_def(r).display_name if building_def(r) else r)
	return ""


## Unidades que este prédio pode produzir, já filtradas pela facção.
func producible_units(pid: int, building_id: String) -> Array:
	var out := []
	for uid in Content.produce_order(building_id):
		var d := unit_def(uid)
		if d == null:
			continue
		if d.faction != "" and d.faction != player_faction(pid):
			continue
		out.append(uid)
	return out


# ---------------------------------------------------------------------------
# Seleção
# ---------------------------------------------------------------------------
func set_selection(items: Array) -> void:
	for old in selection:
		if is_instance_valid(old) and old.has_method("set_selected"):
			old.set_selected(false)
	selection = items.duplicate()
	for item in selection:
		if is_instance_valid(item) and item.has_method("set_selected"):
			item.set_selected(true)
	selection_changed.emit(selection)
	if not selection.is_empty():
		AudioManager.play_sfx("ui_select", -6.0)
		# M14: bark de resposta ao selecionar uma unidade única (jogador)
		if selection.size() == 1 and selection[0].has_method("is_unit") \
				and selection[0].owner_id == 0:
			bark("bark_sim")


func clear_selection() -> void:
	set_selection([])


func selected_units() -> Array:
	var out := []
	for item in selection:
		if is_instance_valid(item) and item.has_method("is_unit") and item.is_unit():
			out.append(item)
	return out


func selected_building():
	for item in selection:
		if is_instance_valid(item) and item.has_method("is_building") and item.is_building():
			return item
	return null


# ---------------------------------------------------------------------------
# Notificações / fim de jogo
# ---------------------------------------------------------------------------
func notify(text: String, kind: String = "info") -> void:
	notify_requested.emit(text, kind)


func end_game(winner: int) -> void:
	if game_finished:
		return
	game_finished = true
	print_metrics(winner)
	game_over.emit(winner)
