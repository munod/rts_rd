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


func _ready() -> void:
	unit_defs = Content.units()
	building_defs = Content.buildings()
	for i in 9:
		control_groups.append([])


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
	if deficit < 0.01:
		return 1.0
	if deficit < 0.25:
		return 0.75    # 1-24% da demanda insatisfeita → construção -25%
	if deficit < 0.50:
		return 0.40    # 25-49% → construção -60%
	return 0.15        # >=50% → construção -85%


## Defesas e radar só funcionam com < 50% de déficit (GDD 03 §6.2).
func has_power(pid: int) -> bool:
	return power_of(pid)["deficit"] < 0.50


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
	game_over.emit(winner)
