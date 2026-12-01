extends Node
class_name ReproSpin
## Reproduz o cenário do vídeo do jogador (RTS_REPRO=1):
## 1. seleciona as unidades do jogador
## 2. dá ordem de move para um ponto ABERTO perto das construções
## 3. por 2 s, salva CADA frame em /tmp/repro/ e registra id/estado/posição/
##    índice de caminho de cada unidade em /tmp/repro/trace.txt
## Assim dá para distinguir "sprite girando" de "unidade orbitando" sem palpite.

var main = null
var game = null

const DIR := "/tmp/repro"

var phase := 0
var t := 0.0
var frame := 0
var _file: FileAccess = null
var _sel: Array = []


func _ready() -> void:
	# O jogo janela roda com vsync (60 fps) e é EXATAMENTE o frame-rate que
	# define a tolerância de chegada (step = vel*16*delta). Sem capar, o
	# repro ia a 112 fps e não reproduzia as condições do jogador.
	Engine.max_fps = 60


func _process(delta: float) -> void:
	t += delta
	match phase:
		0:
			if t < 1.0:
				return
			_begin()
			phase = 1
			t = 0.0
		1:
			frame += 1
			# Captura de PNG é lenta e derruba o jogo para ~11 fps — e é
			# JUSTO o frame-rate que muda a tolerância de chegada (o bug
			# só aparece a 60 fps). Só grava imagem se pedir explicitamente.
			if OS.get_environment("RTS_REPRO_SHOTS") == "1" and frame % 3 == 0:
				_capture()
			_trace()
			if t > 6.0:
				_finish()
				phase = 2


func _begin() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for n in ["f_000.png", "trace.txt"]:
		var p: String = DIR + "/" + str(n)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	_file = FileAccess.open(DIR + "/trace.txt", FileAccess.WRITE)
	_file.store_line("frame\tt\tid\testado\tpos\tpath_idx/path_len\talvo")

	# Cenário mais próximo do do jogador: um GRUPO grande colado num prédio.
	var alvo := Vector2i(-1, -1)
	for u in main.world.units_of(0):
		if is_instance_valid(u) and u.alive() and not u.def.harvests:
			_sel.append(u)
	# completa com tropas novas para formar um pelotão de verdade
	var rifle := "rifle_soviet" if game.player_faction(0) == "soviet" else "rifle_allied"
	var home := Vector2i(15, 76)
	for i in range(0, 14):
		if _sel.size() >= 10:
			break
		var c := Vector2i(home.x + (i % 5) - 4, home.y + 7 + int(i / 5))
		if not main.world.grid.is_walkable(c):
			continue
		var u = main.world.spawn_unit(rifle, 0, c, true)
		if u != null:
			_sel.append(u)
	if _sel.size() < 3:
		print("[REPRO] poucas unidades: %d" % _sel.size())
		return
	game.set_selection(_sel)

	# destino: colado no canto de um prédio (é onde as unidades se apertam)
	var b = main.world.buildings_of(0)[0]
	var dest: Vector2 = b.rect_px().position + Vector2(-34, -34)
	main.input_ctl.mouse_override = dest
	main.input_ctl._on_right_press()
	main.input_ctl.mouse_override = Vector2(INF, INF)
	print("[REPRO] %d unidades ordenadas para %s" % [_sel.size(), str(dest)])


func _capture() -> void:
	var tex = main.get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	img.save_png("%s/f_%03d.png" % [DIR, frame])


func _trace() -> void:
	if _file == null:
		return
	for u in _sel:
		if not is_instance_valid(u):
			continue
		_file.store_line("%d\t%.3f\t#%d\t%s\t(%d,%d)\t%d/%d\t%s" % [
			frame, t, u.get_instance_id() % 1000000, u.state_name(),
			int(u.position.x), int(u.position.y),
			u.path_index, u.path.size(),
			"-" if u.attack_target == null else str(u.attack_target.position)])


func _finish() -> void:
	if _file != null:
		_file.flush()
		_file = null
	print("[REPRO] %d frames em %s" % [frame, DIR])
	get_tree().quit(0)
