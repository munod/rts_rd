extends Node
class_name MissionController
## Controlador da missão (campanha — M15): avalia objetivos primários e
## secundários por frame, falha em "proteger X", vence quando todos os
## primários estão cumpridos e grava o progresso em `user://campaign.cfg`.
##
## Instanciado pelo main.gd quando `GameState.mode == "campaign"`.
## `RTS_MISSION_TEST=1` força a vitória aos 8 s (validação headless).

var main = null
var game = null
var world = null
var hud = null
var survival = null   # preenchido quando a missão é "waves" (M13 reutilizado)

var mission: Dictionary = {}
var index := 0            # índice na campanha (progresso)
var _states: Array = []     # bool por objetivo (mesma ordem de mission)
var _finished := false
var _test_fired := false


func setup(m: Dictionary, idx: int = 0) -> void:
	mission = m
	index = idx
	_states.clear()
	for _o in mission["objectives"]:
		_states.append(false)


func _ready() -> void:
	# cobre QUALQUER caminho de fim (inclusive o check_victory padrão do
	# world, que dispara antes deste controller processar)
	game.game_over.connect(_on_result)
	call_deferred("_publish")


func _on_result(winner: int) -> void:
	if _finished:
		return
	_finished = true
	if winner == 0:
		game.campaign_debrief = str(mission.get("debrief_victory", ""))
		var camp: String = game.campaign
		Missions.set_progress(camp, maxi(Missions.progress(camp), index))
		print("[MISSION] vitória: %s (progresso %s → %d)" % [
			str(mission.get("title", "?")), camp, Missions.progress(camp)])
	else:
		game.campaign_debrief = str(mission.get("debrief_defeat", ""))
		print("[MISSION] derrota: %s" % str(mission.get("title", "?")))


func _publish() -> void:
	if hud != null:
		hud.set_objectives(_lines())


func _process(delta: float) -> void:
	if game == null or _finished or game.game_finished:
		return

	# validação headless: força o fluxo de vitória
	if OS.get_environment("RTS_MISSION_TEST") == "1" \
			and not _test_fired and game.elapsed > 8.0:
		_test_fired = true
		for i in _states.size():
			_states[i] = bool(mission["objectives"][i]["primary"])
		_publish()
		_win()
		return

	var failed := false
	var all_primary := true
	for i in mission["objectives"].size():
		var obj: Dictionary = mission["objectives"][i]
		var done: bool = _states[i]
		match obj["kind"]:
			"destroy":
				if not done and _count_buildings(obj["who"], obj["building"]) == 0:
					done = true
					_notify_obj(obj, true)
			"protect":
				if not done and _count_buildings(obj["who"], obj["building"]) == 0:
					if bool(obj["primary"]):
						failed = true
					else:
						_notify_obj(obj, false)   # secundária perdida
						_states[i] = true
						continue
			"survive_waves":
				if not done and survival != null \
						and survival.wave >= int(obj["count"]) \
						and survival._alive_count() == 0:
					done = true
					_notify_obj(obj, true)
			"survive_time":
				# M16: resistir N segundos (emergência / cerco)
				if not done and game.elapsed >= float(obj["time"]):
					done = true
					_notify_obj(obj, true)
			"reach":
				# M16: levar qualquer unidade viva de `who` até a zona (raids)
				if not done:
					var c := Vector2i(int(obj["x"]), int(obj["y"]))
					var alvo: Vector2 = world.grid.center(c)
					var r := float(obj.get("radius", 4)) * Grid.CELL
					for u in world.units_of(int(obj.get("who", 0))):
						if is_instance_valid(u) and u.alive() \
								and u.position.distance_to(alvo) <= r:
							done = true
							_notify_obj(obj, true)
							break
		if bool(obj["primary"]) and not done:
			all_primary = false
		_states[i] = done

	if failed:
		_lose("Objetivo primário perdido: " + _first_failed_text())
		return
	if all_primary:
		_win()


func _win() -> void:
	game.end_game(0)


func _lose(motivo: String) -> void:
	print("[MISSION] objetivo primário perdido: %s" % motivo)
	game.end_game(1)


func _count_buildings(pid: int, id: String) -> int:
	var n := 0
	for b in world.buildings_of(pid):
		if is_instance_valid(b) and b.alive() and b.def.id == id:
			n += 1
	return n


func _first_failed_text() -> String:
	for i in mission["objectives"].size():
		var obj: Dictionary = mission["objectives"][i]
		if bool(obj["primary"]) and obj["kind"] == "protect" and not _states[i]:
			return str(obj["text"])
	return ""


func _notify_obj(obj: Dictionary, ok: bool) -> void:
	game.notify(("✔ " if ok else "✘ ") + str(obj["text"]),
		"ok" if ok else "danger")
	if ok:
		AudioManager.play_sfx("build_done", -4.0)


func _lines() -> Array:
	var out: Array = []
	for i in mission["objectives"].size():
		var obj: Dictionary = mission["objectives"][i]
		var mark := "✓" if _states[i] else ("▸" if bool(obj["primary"]) else "○")
		out.append("%s %s" % [mark, str(obj["text"])])
	return out
