extends Node
## PathLog — log de diagnóstico de caminhos e posicionamento.
## Ativa com RTS_PATHLOG=1. Escreve em <projeto>/logs/pathlog-<data>.txt
## e imprime no console com prefixo [PATH].
##
## Objetivo: quando uma unidade "travar", o log diz exatamente qual foi a
## sequência — ordem dada, caminho calculado, colisão, tentativa de repath
## e desistência — em vez de só vermos ela parada na tela.

var enabled := false
var file_path := ""

var _file: FileAccess = null
var _last: Dictionary = {}
var _count := 0


func _ready() -> void:
	enabled = OS.get_environment("RTS_PATHLOG") == "1"
	if not enabled:
		return
	var dir := ProjectSettings.globalize_path("res://") + "logs"
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := Time.get_date_string_from_system() + "_" \
		+ Time.get_time_string_from_system().replace(":", "")
	file_path = dir + "/pathlog-" + stamp + ".txt"
	_file = FileAccess.open(file_path, FileAccess.WRITE)
	if _file == null:
		push_warning("PathLog: não conseguiu abrir " + file_path)
		enabled = false
		return
	_file.store_line("# RTS path log — " + Time.get_datetime_string_from_system())
	_file.store_line("# cols: t(ms)  evento  unidade  estado  pos  detalhe")
	_file.flush()
	print("[PATH] log em " + file_path)


func is_enabled() -> bool:
	return enabled


## Registra um evento de uma unidade (com throttle para não inundar o arquivo).
func event(kind: String, unit, detail: String = "", throttle_sec := 0.4) -> void:
	if not enabled:
		return
	var key := kind
	if unit != null:
		key += "#" + str(unit.get_instance_id())
	var now := Time.get_ticks_msec() * 0.001
	if _last.has(key) and now - float(_last[key]) < throttle_sec:
		return
	_last[key] = now
	_write(kind, unit, detail)


## Registra um evento sem unidade e sem throttle.
func note(text: String) -> void:
	if not enabled:
		return
	_write(text, null, "")


func _write(kind: String, unit, detail: String) -> void:
	var t := Time.get_ticks_msec()
	var who := "-"
	var st := "-"
	var pos := "-"
	if unit != null and is_instance_valid(unit):
		who = "#" + str(unit.get_instance_id() % 1000000)
		if unit.has_method("state_name"):
			st = unit.state_name()
		pos = "(%d,%d)" % [int(unit.position.x), int(unit.position.y)]
	var line := "%7d  %-12s %-9s %-13s %-15s %s" % [t, kind, who, st, pos, detail]
	if _file != null:
		_file.store_line(line)
		_count += 1
		if _count % 40 == 0:
			_file.flush()
	print("[PATH] " + line)


## Varredura periódica: lista as unidades que estão em comportamento suspeito.
func snapshot(units: Array, elapsed: float) -> void:
	if not enabled:
		return
	var suspicious := []
	for u in units:
		if not is_instance_valid(u) or not u.has_method("suspicion"):
			continue
		var why: String = u.suspicion()
		if why != "":
			suspicious.append("#%d %s %s" % [u.get_instance_id() % 1000000, u.state_name(), why])
	if suspicious.is_empty():
		return
	_write("SUSPEITAS(%d)" % suspicious.size(), null,
		"t=%.0fs  " % elapsed + " | ".join(suspicious))


func summary() -> String:
	return "PathLog: %d linhas em %s" % [_count, file_path]
