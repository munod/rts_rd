extends Node
class_name BuildSystem
## Fila única de construção de prédios (GDD 05 §3.1) + produção por facção.

signal building_completed(pid: int, building_id: String)

var game = null
var world = null

## por jogador: Array de { id: String, progress: float, ready: bool }
var queues: Array = []


func setup() -> void:
	queues = [[], []]


func queue_of(pid: int) -> Array:
	return queues[pid]


func current(pid: int):
	var q = queues[pid]
	if q.is_empty():
		return null
	return q[0]


func ready_building(pid: int) -> String:
	var c = current(pid)
	if c != null and c["ready"]:
		return c["id"]
	return ""


## Enfileira um prédio. Devolve motivo da falha ("" se ok).
func request(pid: int, building_id: String) -> String:
	var reason = game.building_unlocked(pid, building_id)
	if reason != "":
		return reason
	if not queues[pid].is_empty() and not queues[pid][0]["ready"]:
		return "fila ocupada"
	var d: BuildingDef = game.building_def(building_id)
	if not game.spend(pid, d.cost):
		return "Créditos insuficientes"
	queues[pid].append({"id": building_id, "progress": 0.0, "ready": false})
	return ""


func cancel(pid: int, building_id: String) -> void:
	var q = queues[pid]
	for i in range(q.size() - 1, -1, -1):
		if q[i]["id"] == building_id and not q[i]["ready"]:
			game.refund(pid, game.building_def(building_id).cost)
			q.remove_at(i)
			return


func _process(delta: float) -> void:
	for pid in queues.size():
		var q: Array = queues[pid]
		if q.is_empty():
			continue
		var item: Dictionary = q[0]
		if item["ready"]:
			continue
		var d: BuildingDef = game.building_def(item["id"])
		var yards: int = maxi(game.count_building(pid, "conyard"), 1)
		var speed: float = game.power_speed_mult(pid) * float(mini(yards, 4)) * d.production_speed
		item["progress"] = float(item["progress"]) + delta * speed
		if float(item["progress"]) >= d.build_time:
			item["ready"] = true
			item["progress"] = d.build_time
			if pid == 0:
				game.notify("Posicione: " + d.display_name, "ok")
			building_completed.emit(pid, item["id"])


## Descarta o prédio pronto devolvendo o dinheiro (sem lugar para posicionar).
func discard(pid: int) -> void:
	var q: Array = queues[pid]
	if q.is_empty():
		return
	var id: String = q[0]["id"]
	game.refund(pid, game.building_def(id).cost)
	q.remove_at(0)
	game.notify("Sem espaço para " + game.building_def(id).display_name, "error")


## Chamado quando o jogador confirmou o posicionamento.
func place(pid: int) -> void:
	var q = queues[pid]
	if not q.is_empty() and q[0]["ready"]:
		q.remove_at(0)


func progress_ratio(pid: int) -> float:
	var c = current(pid)
	if c == null:
		return 0.0
	var d: BuildingDef = game.building_def(c["id"])
	if d.build_time <= 0.0:
		return 1.0
	return clampf(float(c["progress"]) / d.build_time, 0.0, 1.0)


# ---------------------------------------------------------------------------
# Produção de unidades (fila por prédio produtor — GDD 05 §3.1)
# ---------------------------------------------------------------------------
func producer_for(pid: int, unit_id: String):
	for b in world.buildings_of(pid):
		if not is_instance_valid(b) or not b.alive() or not b.is_active():
			continue
		if b.can_produce(unit_id):
			return b
	return null


func request_unit(pid: int, unit_id: String) -> String:
	if not game.unit_unlocked(pid, unit_id):
		if OS.get_environment("RTS_DEBUG") == "1":
			print("[REQ-FAIL] %s: desbloqueado=false (jogador %d)" % [unit_id, pid])
		return "Requer prédio produtor"
	var producer = producer_for(pid, unit_id)
	if producer == null:
		if OS.get_environment("RTS_DEBUG") == "1":
			print("[REQ-FAIL] %s: sem prédio produtor" % unit_id)
		return "Sem prédio produtor"
	var d: UnitDef = game.unit_def(unit_id)
	if not game.spend(pid, d.cost):
		if OS.get_environment("RTS_DEBUG") == "1" and pid == 1:
			print("[REQ-FAIL] %s: sem créditos (tem %d, custa %d)" % [unit_id, game.credits_of(pid), d.cost])
		return "Créditos insuficientes"
	producer.enqueue_unit(unit_id)
	return ""


func cancel_unit(pid: int, unit_id: String) -> void:
	var producer = producer_for(pid, unit_id)
	if producer == null:
		return
	for i in range(producer.queue.size() - 1, -1, -1):
		if producer.queue[i] == unit_id:
			producer.queue.remove_at(i)
			game.refund(pid, game.unit_def(unit_id).cost)
			return


## Conta quantas unidades desse tipo estão em produção (para mostrar ×N).
func queued_count(pid: int, unit_id: String) -> int:
	var total := 0
	for b in world.buildings_of(pid):
		if not is_instance_valid(b):
			continue
		for q in b.queue:
			if q == unit_id:
				total += 1
	return total
