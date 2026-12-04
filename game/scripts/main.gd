extends Node2D
## Cena principal: monta mundo, câmera, sistemas, HUD, IA e as bases iniciais.

var world: World
var camera: RTSCamera
var build: BuildSystem
var input_ctl: InputController
var hud: Hud
var ai: AIController
var survival: SurvivalController


func _ready() -> void:
	var game = GameState
	# zera estado de partida anterior (restart/menu): sem isso game_finished
	# ficava true para sempre e a IA morria depois do "Reiniciar"
	game.reset_match()
	# RTS_SURVIVAL=1 força o modo Sobrevivência fora do menu (testes)
	if OS.get_environment("RTS_SURVIVAL") != "":
		game.mode = "survival"
	game.setup_players(Content.FACTION_ALLIED)

	world = World.new()
	world.game = game
	add_child(world)
	world.generate()
	game.world = world

	camera = RTSCamera.new()
	add_child(camera)
	camera.set_bounds(world.world_rect())
	world.camera = camera

	build = BuildSystem.new()
	build.game = game
	build.world = world
	add_child(build)
	build.setup()

	# M13: no Sobrevivência não existe IA macro — as ondas são do
	# SurvivalController (a base inimiga continua como alvo estático)
	if game.mode != "survival":
		ai = AIController.new()
		ai.game = game
		ai.world = world
		ai.build = build
		add_child(ai)

	input_ctl = InputController.new()
	input_ctl.game = game
	input_ctl.world = world
	input_ctl.camera = camera
	input_ctl.build = build
	add_child(input_ctl)

	hud = Hud.new()
	hud.game = game
	hud.world = world
	hud.camera = camera
	hud.build = build
	hud.input_ctl = input_ctl
	add_child(hud)
	input_ctl.hud = hud
	# a câmera precisa saber quanto da tela a HUD cobre para tratar o resto
	# como área jogável (senão o canto do mapa vai embaixo da sidebar)
	camera.hud_size = Hud.hud_size()

	_spawn_bases()
	camera.focus_on(Vector2(17, 78) * Grid.CELL)
	game.set_selection([])
	world.check_victory()
	if DisplayServer.get_name() != "headless":
		AudioManager.set_ambience("amb_wind")
		AudioManager.set_music("theme_loop")

	# M13: Sobrevivência — controlador de ondas + upgrade entre ondas
	if game.mode == "survival":
		survival = SurvivalController.new()
		survival.main = self
		survival.game = game
		survival.world = world
		add_child(survival)
		hud.survival = survival

	if OS.get_environment("RTS_SMOKE") == "1":
		var smoke: Node = SmokeTest.new()
		smoke.main = self
		smoke.game = game
		add_child(smoke)

	if OS.get_environment("RTS_REPRO") == "1":
		var repro: Node = ReproSpin.new()
		repro.main = self
		repro.game = game
		add_child(repro)

	if OS.get_environment("RTS_REPRO_COMBAT") == "1":
		var repro_c: Node = ReproCombat.new()
		repro_c.main = self
		repro_c.game = game
		add_child(repro_c)


func _spawn_bases() -> void:
	_spawn_base(0, Vector2i(15, 76))
	_spawn_base(1, Vector2i(111, 14))


# --- telemetria de teste (RTS_DEBUG=1) --------------------------------------
var _dbg_timer := 1.0
var _shot_delay := -1.0


func _process(delta: float) -> void:
	_screenshot_tick(delta)
	_autobase_tick(delta)
	if OS.get_environment("RTS_DEBUG") != "1":
		return
	_dbg_timer -= delta
	if _dbg_timer > 0.0:
		return
	_dbg_timer = 15.0
	var g = GameState
	var u0 := world.units_of(0).size()
	var u1 := world.units_of(1).size()
	var b0 := world.buildings_of(0).size()
	var b1 := world.buildings_of(1).size()
	var harv0 := 0
	var harv1 := 0
	for u in world.units_of(0):
		if u.def.harvests:
			harv0 += 1
	for u in world.units_of(1):
		if u.def.harvests:
			harv1 += 1
	var q = build.current(1)
	var qtxt := "-"
	if q != null:
		qtxt = str(q["id"]) + (" READY" if q["ready"] else "")
	var hs := ""
	for u in world.units_of(1):
		if is_instance_valid(u) and u.def.harvests:
			hs = "st=%d cargo=%d cell=%s pos=(%d,%d) dock=%s" % [
				u.state, u.cargo, str(u.harvest_cell),
				int(u.position.x), int(u.position.y),
				"sim" if u.dock != null else "nao"]
	var stuck_n := 0
	for u in world.units:
		if is_instance_valid(u) and u.state == Unit.S.MOVE and u.path.is_empty():
			stuck_n += 1
	print("[t=%5.1f] cr=%5d/%5d  pw=%3d/%3d  ud=%2d/%2d bd=%2d/%2d  harv=%d/%d  presas=%d  aiQ=%s  ore_left=%d" % [
		g.elapsed, g.credits_of(0), g.credits_of(1),
		g.power_of(0)["available"], g.power_of(1)["available"],
		u0, u1, b0, b1, harv0, harv1, stuck_n, qtxt,
		_world_resources()])
	if hs != "":
		print("        AIcoletor: " + hs)


func _spawn_base(pid: int, origin: Vector2i) -> void:
	var layout := {
		"conyard": origin,
		"power": origin + Vector2i(3, 0),
		"refinery": origin + Vector2i(0, 3),
		"barracks": origin + Vector2i(3, 3),
	}
	for id in layout:
		world.spawn_building(id, pid, layout[id], true)

	# refinaria entrega 1 coletor de graça (GDD 04 §4)
	var refinery = null
	for b in world.buildings_of(pid):
		if b.def.id == "refinery":
			refinery = b
			break
	if refinery != null:
		world.spawn_unit("harvester", pid, world.grid.cell_of(refinery.exit_position()), true)

	# tropa inicial: 4 fuzileiros (longe do ponto de acostagem da refinaria)
	var rifle := "rifle_soviet" if GameState.player_faction(pid) == "soviet" else "rifle_allied"
	for i in 4:
		var c := Vector2i(origin.x - 2 + i, origin.y + 6)
		world.spawn_unit(rifle, pid, c, true)


func _world_resources() -> int:
	var total := 0
	var g = GameState.world
	for i in g.grid.resource.size():
		if g.grid.resource[i] != 0:
			total += g.grid.resource_amount[i]
	return total


# --- verificação visual de espaçamento (RTS_AUTOBASE=1) ----------------------
var _ab_delay := 2.0
var _ab_ids := ["pillbox", "turret", "silo", "barracks"]


func _autobase_tick(delta: float) -> void:
	if OS.get_environment("RTS_AUTOBASE") != "1":
		return
	_ab_delay -= delta
	if _ab_delay > 0.0:
		return
	_ab_delay = 0.4
	if _ab_ids.is_empty():
		return
	var id: String = _ab_ids.pop_front()
	var home := Vector2i(15, 76)
	for r in range(1, 24):
		var found := false
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var c := Vector2i(home.x + dx, home.y + dy)
				if world.can_place(id, c, 0):
					world.spawn_building(id, 0, c, true)
					found = true
					break
			if found:
				break
		if found:
			break


# --- captura de tela (RTS_SHOT=/caminho.png) ---------------------------------
var _shot_done := false


func _screenshot_tick(delta: float) -> void:
	if _shot_done:
		return
	var path := OS.get_environment("RTS_SHOT")
	if path == "":
		return
	if _shot_delay < 0.0:
		_shot_delay = 3.0
	_shot_delay -= delta
	if _shot_delay > 0.0:
		return
	_shot_done = true
	var tex = get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	img.save_png(path)
	print("[SHOT] salvo em " + path)
	get_tree().quit()
