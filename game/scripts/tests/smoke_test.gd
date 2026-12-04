extends Node
class_name SmokeTest
## Smoke test headless (RTS_SMOKE=1): valida seleção, ordens e construção
## através do código real do jogo. Imprime PASS/FAIL por etapa e sai com
## código 0 (tudo OK) ou 1 (alguma falha).

var main = null
var game = null

var step := 0
var timer := 0.6
var retries := 0
var passed := 0
var failed := 0
var _move_target := Vector2.ZERO

var _steps: Array[String] = [
	"s0_transformada", "s0a_fog", "s0b_cam_begin", "s0c_cam_pan",
	"s0d_hud_area",
	"s1_select", "s1b_groups", "s2_move", "s2b_progress",
	"s3_build", "s4_wait_build", "s5_place", "s6_sell",
	"s6b_energy_tactics",
	"s12_spacing", "s13_evac", "s14_unstuck", "s14b_unstuck_check",
	"s15_spread_begin", "s15_spread_check",
	"s16_hold_begin", "s16_hold_cross", "s16_hold_check",
	"s17_facing",
	"s18_vehicle_begin", "s18_vehicle_check",
	"s19_personalidade",
	"s7_victory", "s8_done",
]
var _target_world := Vector2.ZERO
var _start_dist := 0.0
var _placed_origin := Vector2i(-1, -1)
var _cam_start := Vector2.ZERO
var _test_unit = null
var _spread_target := Vector2.ZERO
var _hold_units: Array = []
var _hold_start: Array = []
var _mover = null
var _hold_cross_x := 0.0
var _cam_key_sent := false


func _press_key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)


func _process(delta: float) -> void:
	timer -= delta
	if timer > 0.0:
		return
	timer = 0.5
	if step >= _steps.size():
		return
	var ok: bool = call(_steps[step])
	if ok:
		step += 1
		retries = 0
	else:
		retries += 1
		timer = 1.0
		if retries > 45:
			_check(_steps[step] + "_timeout", false, "desistiu após 45 tentativas")
			step += 1
			retries = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("[SMOKE] PASS %s %s" % [label, detail])
	else:
		failed += 1
		print("[SMOKE] FAIL %s %s" % [label, detail])


func _screen_of(world_pos: Vector2) -> Vector2:
	return main.world.get_canvas_transform() * world_pos


func _motion(screen_pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = screen_pos
	ev.global_position = screen_pos
	Input.parse_input_event(ev)


# --- 0: transformada tela ⇄ mundo --------------------------------------------
func s0_transformada() -> bool:
	var w := Vector2(17, 78) * Grid.CELL
	var s := _screen_of(w)
	var back: Vector2 = main.world.get_canvas_transform().affine_inverse() * s
	_check("transformada_tela_mundo", back.distance_to(w) < 1.0,
		"world=%s screen=%s back=%s" % [str(w), str(s), str(back)])
	return true


# --- 0a: névoa de guerra (memória + ocultação da base inimiga) -----------------
func s0a_fog() -> bool:
	var n: int = main.world.seen_count()
	_check("fog_tem_memoria", n > 0, "celulas_vistas=" + str(n))
	var idx: int = main.world.grid.idx(112, 16)
	var base_seen: bool = main.world.seen[idx] != 0
	_check("base_inimiga_oculta", not base_seen, "vista=" + str(base_seen))
	return true


# --- 0b/0c: a câmera realmente se move com as setas ----------------------------
func s0b_cam_begin() -> bool:
	# em headless o mouse fica em (0,0) e a rolagem por borda empurraria a
	# câmera para o canto; desliga durante o teste das setas
	main.camera.edge_enabled = false
	_cam_start = main.camera.position
	_check("camera_pos_inicial", _cam_start != Vector2.ZERO, "pos=" + str(_cam_start))
	return true


func s0c_cam_pan() -> bool:
	if not _cam_key_sent:
		_cam_key_sent = true
		_press_key(KEY_RIGHT, true)
	var dx: float = main.camera.position.x - _cam_start.x
	if dx > 30.0:
		_press_key(KEY_RIGHT, false)
		_cam_key_sent = false
		_check("camera_pan_setas", true, "dx=%.0f" % dx)
		return true
	return false


# --- 0d: a HUD não é transparente e a área jogável desconta a HUD --------------
func s0d_hud_area() -> bool:
	# (1) painéis opacos — `Panel.new()` sem stylebox herda o padrão do tema,
	#     que veio translúcido: dava para ver terreno atravessando a sidebar.
	_check("sidebar_opaca", _painel_opaco(main.hud.side),
		_painel_alpha(main.hud.side))
	_check("barra_opaca", _painel_opaco(main.hud.bottom),
		_painel_alpha(main.hud.bottom))

	var cam = main.camera
	var saved: Vector2 = cam.position
	var vp: Vector2 = cam.get_viewport_rect().size
	var play: Vector2 = cam.play_size()
	var bounds: Rect2 = cam.world_bounds

	# (2) o canto do mundo precisa caber DENTRO da área jogável depois do
	#     clamp. Antes o clamp alinhava a borda do mundo com a borda da
	#     TELA, então o canto parava embaixo da sidebar — invisível e sem
	#     clique (o bug relatado pelo jogador).
	cam.position = bounds.end + Vector2(100000.0, 100000.0)
	cam.clamp_to_world()
	var canto_tela: Vector2 = (bounds.end - cam.position) * cam.zoom + vp * 0.5
	_check("canto_do_mapa_visivel",
		canto_tela.x <= play.x + 1.0 and canto_tela.y <= play.y + 1.0,
		"canto_tela=(%.0f,%.0f) jogavel=(%.0f,%.0f)" % [
			canto_tela.x, canto_tela.y, play.x, play.y])
	cam.position = saved
	cam.clamp_to_world()

	# (3) rolagem por borda nas4 direções da ÁREA JOGÁVEL. Antes usava a
	#     borda da TELA, que está sempre sob a sidebar/painel inferior, e
	#     `_over_hud()` bloqueava: só esquerda e cima funcionavam.
	var meio := Vector2(play.x * 0.5, play.y * 0.5)
	_check("edge_scroll_esquerda", cam.edge_scroll_dir(Vector2(5.0, meio.y)).x < 0.0,
		str(cam.edge_scroll_dir(Vector2(5.0, meio.y))))
	_check("edge_scroll_direita",
		cam.edge_scroll_dir(Vector2(play.x - 5.0, meio.y)).x > 0.0,
		str(cam.edge_scroll_dir(Vector2(play.x - 5.0, meio.y))))
	_check("edge_scroll_cima", cam.edge_scroll_dir(Vector2(meio.x, 5.0)).y < 0.0,
		str(cam.edge_scroll_dir(Vector2(meio.x, 5.0))))
	_check("edge_scroll_baixo",
		cam.edge_scroll_dir(Vector2(meio.x, play.y - 5.0)).y > 0.0,
		str(cam.edge_scroll_dir(Vector2(meio.x, play.y - 5.0))))
	_check("edge_scroll_fora_da_jogavel",
		cam.edge_scroll_dir(Vector2(play.x + 40.0, meio.y)) == Vector2.ZERO,
		str(cam.edge_scroll_dir(Vector2(play.x + 40.0, meio.y))))
	return true


func _painel_opaco(p) -> bool:
	var sb = p.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		return (sb as StyleBoxFlat).bg_color.a >= 0.99
	# M14/identidade: moldura 9-slice assada sobre fundo sólido (RGB sem
	# alpha em panel_bg.png) — opaca por construção
	if sb is StyleBoxTexture:
		return (sb as StyleBoxTexture).texture != null
	return false


func _painel_alpha(p) -> String:
	var sb = p.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		var c: Color = (sb as StyleBoxFlat).bg_color
		return "alpha=%.2f cor=%s" % [c.a, c.to_html()]
	if sb is StyleBoxTexture:
		var t := (sb as StyleBoxTexture).texture
		return "moldura=%s" % ("ok" if t != null else "SEM TEXTO")
	return "stylebox=" + sb.get_class()


# --- 1: seleção por banda -----------------------------------------------------
func s1_select() -> bool:
	var a := _screen_of(Vector2(8, 68) * Grid.CELL)
	var b := _screen_of(Vector2(28, 94) * Grid.CELL)
	main.input_ctl._marquee_select(a, b)
	var sel: Array = game.selected_units()
	_check("marquee_seleciona", sel.size() >= 4, "n=%d" % sel.size())
	return sel.size() >= 4


# --- 1b: grupos de controle (Ctrl+1..9) ----------------------------------------
func s1b_groups() -> bool:
	var before: int = game.selected_units().size()
	if before == 0:
		_check("grupos_ctrl", false, "nada selecionado no passo anterior")
		return true
	game.assign_group(0, game.selection)
	game.clear_selection()
	game.select_group(0, false)
	var after: int = game.selected_units().size()
	_check("grupos_ctrl", after == before, "antes=%d depois=%d" % [before, after])
	return after == before


# --- 2: ordem de movimento (botão direito) ------------------------------------
func s2_move() -> bool:
	_target_world = Vector2(24, 86) * Grid.CELL
	main.input_ctl.mouse_override = _target_world
	_motion(_screen_of(_target_world))
	main.input_ctl._on_right_press()
	main.input_ctl.mouse_override = Vector2(INF, INF)
	var moving := 0
	var dist := 0.0
	for u in game.selected_units():
		if u.state != Unit.S.IDLE:
			moving += 1
		dist += u.position.distance_to(_target_world)
	_start_dist = dist
	_check("ordem_de_movimento", moving > 0, "em_movimento=%d" % moving)
	return true


# --- 2b: as unidades realmente se aproximam do destino ------------------------
func s2b_progress() -> bool:
	var units: Array = game.selected_units()
	if units.is_empty():
		_check("aproxima_destino", false, "seleção vazia")
		return true
	var dist := 0.0
	for u in units:
		dist += u.position.distance_to(_target_world)
	var ok: bool = dist < _start_dist * 0.9
	_check("aproxima_destino", ok,
		"inicio=%.0f atual=%.0f" % [_start_dist, dist])
	return true


# --- 3: solicitar construção ---------------------------------------------------
func s3_build() -> bool:
	var before: int = main.build.queue_of(0).size()
	var reason: String = main.build.request(0, "power")
	var after: int = main.build.queue_of(0).size()
	var ok := after == before + 1
	_check("fila_de_construcao", ok, "reason=" + reason)
	return ok


# --- 4: espera a construção ficar pronta ---------------------------------------
func s4_wait_build() -> bool:
	var ready: String = main.build.ready_building(0)
	if ready != "power":
		return false
	main.input_ctl.resume_place()
	var mode_ok: bool = main.input_ctl.mode == InputController.Mode.PLACE
	_check("modo_place", mode_ok, "mode=" + str(main.input_ctl.mode))
	return true


# --- 5: posiciona o prédio -----------------------------------------------------
func s5_place() -> bool:
	main.world.ghost.id = "power"
	var origin := Vector2i(-1, -1)
	var home := Vector2i(15, 76)
	for r in range(1, 20):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var c := Vector2i(home.x + dx, home.y + dy)
				if main.world.can_place("power", c, 0):
					origin = c
					break
			if origin.x >= 0:
				break
		if origin.x >= 0:
			break
	if origin.x < 0:
		_check("achou_local_valido", false, "nenhum lugar válido perto do QG")
		return true

	var count_before: int = main.world.buildings_of(0).size()
	var center: Vector2 = main.world.grid.center(origin)
	main.input_ctl.mouse_override = center
	_motion(_screen_of(center))
	main.input_ctl._on_left_press()
	main.input_ctl.mouse_override = Vector2(INF, INF)
	var placed := false
	for b in main.world.buildings_of(0):
		if b.def.id == "power" and b.cell_origin == origin:
			placed = true
	var count_after: int = main.world.buildings_of(0).size()
	_placed_origin = origin
	_check("predio_posicionado", placed and count_after == count_before + 1,
		"origin=" + str(origin) + " antes=" + str(count_before) + " depois=" + str(count_after)
		+ " fila=" + str(main.build.queue_of(0).size()))
	return true


# --- 6: venda de prédio (reembolso 50%) ---------------------------------------
var _sell_target = null
var _sell_started := false
var _sell_before := 0

func s6_sell() -> bool:
	if not _sell_started:
		for b in main.world.buildings_of(0):
			if b.def.id == "power" and b.cell_origin == _placed_origin:
				_sell_target = b
		if _sell_target == null:
			_check("vende_predio", false, "prédio colocado não encontrado")
			return true
		_sell_started = true
		_sell_before = main.world.buildings_of(0).size()
		_sell_target.start_sell()
		_check("vende_predio_inicia", _sell_target.state == Building.S.VENDENDO,
			"state=" + str(_sell_target.state))
		return false
	var count_now: int = main.world.buildings_of(0).size()
	if count_now < _sell_before:
		_check("vende_predio_remove", true,
			"antes=" + str(_sell_before) + " agora=" + str(count_now))
		return true
	return false


# --- M12: energia tática (rotas) + sabotagem de rede --------------------------
func s6b_energy_tactics() -> bool:
	# --- rotas de prioridade: invariantes de limiar (Def ≥ Eq ≥ Produção) ---
	game.set_power_route(0)
	var base: bool = game.has_power(0)
	var m0: float = game.power_speed_mult(0)
	game.set_power_route(1)
	var up1: bool = game.has_power(0)
	var m1: float = game.power_speed_mult(0)
	game.set_power_route(2)
	var up2: bool = game.has_power(0)
	var m2: float = game.power_speed_mult(0)
	game.set_power_route(0)
	_check("rota_limiares",
		(not base or up1) and (not up2 or base)
			and m1 <= m0 + 0.001 and m2 + 0.001 >= m0,
		"def_base=%s up1=%s up2=%s m=%.2f/%.2f/%.2f" % [
			str(base), str(up1), str(up2), m0, m1, m2])

	# --- sabotagem: gasta, ativa blecaute e zera a geração inimiga ---
	var before: int = game.credits_of(0)
	var cost := int(Content.SABOTAGE["cost"])
	var reason: String = game.try_sabotage()
	var d: Dictionary = game.power_of(1)
	_check("sabotagem_ativa",
		reason == "" and game.sabotaged(1)
			and float(d["deficit"]) >= 0.99 and not game.has_power(1)
			and game.credits_of(0) == before - cost,
		"reason=%s deficit=%.2f saldo=%d" % [reason, d["deficit"], game.credits_of(0)])

	# --- recarga: segundo uso no mesmo segundo é recusado ---
	_check("sabotagem_recarga", game.try_sabotage() != "",
		"segundo uso deve falhar")

	# limpa estado para os próximos testes (vitoria etc.)
	game._sab_timer = 0.0
	game._sab_cd = 0.0
	game.power_route = 0
	game.refund(0, cost)
	return true


# --- 12: prédio encostado no vizinho é recusado -------------------------------
func s12_spacing() -> bool:
	# (13,77) tem footprint livre e está no raio do QG, mas o anel encostaria
	# no QG (15,76)-(16,77) -> a regra do gap de 1 célula deve recusar.
	var reason: String = main.world.placement_issue("power", Vector2i(13, 77), 0)
	_check("espacamento_recusa_encostado", reason != "" and reason != "Fora do mapa",
		"motivo=" + reason)
	var free_ok: bool = main.world.placement_issue("power", Vector2i(13, 77), 0) == ""
	_check("espacamento_nao_libera_encostado", not free_ok, "")
	return true


# --- 13: construir em cima de unidade desloca a unidade ------------------------
func s13_evac() -> bool:
	var spot: Vector2i = main.world.grid.nearest_walkable(Vector2i(40, 60), 12)
	if spot.x < 0:
		_check("evacuacao_unidade", false, "sem célula livre de teste")
		return true
	var victims: Array = []
	for u in main.world.units_of(0):
		if is_instance_valid(u) and u.alive():
			victims.append(u)
			u.position = main.world.grid.center(spot)
			break
	if victims.is_empty():
		_check("evacuacao_unidade", false, "sem unidade de teste")
		return true
	var u = victims[0]
	main.world.spawn_building("power", 0, spot, true)
	var cell_now: Vector2i = main.world.grid.cell_of(u.position)
	var moved: bool = not Rect2i(spot, Vector2i(2, 2)).has_point(cell_now)
	var standing: bool = main.world.grid.is_walkable(cell_now)
	_check("evacuacao_unidade", moved and standing,
		"célula=" + str(spot) + " -> " + str(cell_now))
	return moved and standing


# --- 14: unidade em MOVE com caminho vazio nunca fica presa -------------------
func s14_unstuck() -> bool:
	var units: Array = main.world.units_of(0)
	for u in units:
		if is_instance_valid(u) and u.alive() and not u.def.harvests:
			_test_unit = u
			break
	if _test_unit == null:
		_check("anti_travamento", false, "sem unidade de combate")
		return true
	# simula o estado que causava o bug: ordem de move sem caminho
	_test_unit.path = PackedVector2Array()
	_test_unit.path_index = 0
	_test_unit.state = Unit.S.MOVE
	_test_unit.move_target = _test_unit.position + Vector2(320, 0)
	return true


func s14b_unstuck_check() -> bool:
	if not is_instance_valid(_test_unit):
		return true
	var trapped: bool = _test_unit.state == Unit.S.MOVE and _test_unit.path.is_empty()
	if trapped:
		return false   # ainda presa -> tenta de novo no próximo tick
	_check("anti_travamento", true, "state=" + str(_test_unit.state))
	return true


# --- 15: grupo mandado para o canto de um prédio tem que se espalhar ----------
# Reproduz o relato do jogador: 3 fuzileiros empilhados no canto da construção.
func s15_spread_begin() -> bool:
	var sel := []
	for u in main.world.units_of(0):
		if is_instance_valid(u) and u.alive() and not u.def.harvests:
			sel.append(u)
		if sel.size() >= 4:
			break
	if sel.size() < 3:
		_check("espalhamento", false, "unidades insuficientes")
		return true
	var b = main.world.buildings_of(0)[0]
	var rect: Rect2 = b.rect_px()
	_spread_target = rect.position + Vector2(-6, -6)
	game.set_selection(sel)
	main.input_ctl.mouse_override = _spread_target
	main.input_ctl._on_right_press()
	main.input_ctl.mouse_override = Vector2(INF, INF)
	return true


func s15_spread_check() -> bool:
	var sel: Array = game.selected_units()
	if sel.size() < 3:
		_check("espalhamento", false, "selecao perdida")
		return true
	var worst := INF
	for i in sel.size():
		for j in range(i + 1, sel.size()):
			worst = minf(worst, sel[i].position.distance_to(sel[j].position))
	if worst < 10.0:
		return false   # ainda amontoadas -> tenta de novo
	_check("espalhamento", true, "menor distancia=%.1f" % worst)
	return true


# --- 16: unidade em posição NÃO deve ser arrastada por quem passa -------------
# É o relato do jogador ("elas se empurram"): 3 paradas em linha, uma
# atravessa — as paradas têm que ficar onde estão.
func s16_hold_begin() -> bool:
	var spot: Vector2i = main.world.grid.nearest_walkable(Vector2i(40, 60), 12)
	if spot.x < 0:
		_check("posicao_mantida", false, "sem area livre")
		return true
	var pool: Array = []
	for u in main.world.units_of(0):
		if is_instance_valid(u) and u.alive() and not u.def.harvests:
			pool.append(u)
	if pool.size() < 4:
		_check("posicao_mantida", false, "unidades insuficientes: %d" % pool.size())
		return true

	_hold_units = []
	_hold_start = []
	for i in 3:
		var c := Vector2i(spot.x, spot.y + i * 2)
		if not main.world.grid.is_walkable(c):
			continue
		var u = pool[i]
		u.order_stop()
		u.position = main.world.grid.center(c)
		u.path = PackedVector2Array()
		u.path_index = 0
		u.state = Unit.S.IDLE
		_hold_units.append(u)
		_hold_start.append(u.position)
	if _hold_units.size() < 3:
		_check("posicao_mantida", false, "nao deu para posicionar 3")
		return true

	_hold_cross_x = main.world.grid.center(spot).x
	_mover = pool[3]
	_mover.position = main.world.grid.center(Vector2i(spot.x - 4, spot.y + 2))
	_mover.order_move(main.world.grid.center(Vector2i(spot.x + 4, spot.y + 2)))
	return true


func s16_hold_cross() -> bool:
	if not is_instance_valid(_mover):
		return true
	return _mover.position.x > _hold_cross_x or _mover.state == Unit.S.IDLE


func s16_hold_check() -> bool:
	var max_drift := 0.0
	var alive := 0
	for i in _hold_units.size():
		var u = _hold_units[i]
		if not is_instance_valid(u):
			continue
		alive += 1
		max_drift = maxf(max_drift, u.position.distance_to(_hold_start[i]))
	if alive < 3:
		_check("posicao_mantida", false, "unidade parada desapareceu")
		return true
	if max_drift >= 6.0:
		_check("posicao_mantida", false, "arrastada %.1fpx" % max_drift)
		return true
	_check("posicao_mantida", true, "desvio_max=%.1fpx (limite 6)" % max_drift)
	return true


# --- 17: o sprite NÃO pode girar com oscilação de meio pixel ------------------
# Bug reportado: unidades "girando" e virando juntas quando o inimigo aparecia.
func s17_facing() -> bool:
	var u = null
	for x in main.world.units_of(0):
		if is_instance_valid(x) and x.alive() and not x.def.harvests:
			u = x
			break
	if u == null:
		_check("facing_estavel", false, "sem unidade")
		return true
	u.attack_target = null
	u.facing = 1.0
	u._face_timer = 0.0
	var before: float = u.facing

	# oscilação lateral de 2px (o caso real: andar na vertical / separação)
	for i in 60:
		var lateral := 2.0 if i % 2 == 0 else -2.0
		u._update_facing(Vector2(lateral, 8.0), 0.016)
	if u.facing != before:
		_check("facing_estavel", false, "girou com oscilacao de 2px")
		return true

	# direção horizontal forte e sustentada DEVE virar
	for i in 60:
		u._update_facing(Vector2(-10.0, 2.0), 0.016)
	if u.facing == before:
		_check("facing_estavel", false, "nao virou em direcao sustentada")
		return true

	_check("facing_estavel", true,
		"oscilacao 2px ignorada; virou %.0f -> %.0f" % [before, u.facing])
	return true


# --- 18: veículos em formação não podem se sobrepor ---------------------------
# Slots a 1 célula (16px) ficavam MENORES que o min_d dos veículos (22px):
# tanques em formação se empurravam para sempre.
var _veh: Array = []
var _veh_target := Vector2.ZERO

func s18_vehicle_begin() -> bool:
	var spot: Vector2i = main.world.grid.nearest_walkable(Vector2i(60, 45), 14)
	if spot.x < 0:
		_check("formacao_veiculos", false, "sem area livre")
		return true
	_veh = []
	for i in 3:
		var c := Vector2i(spot.x + i * 3, spot.y + 10)
		if not main.world.grid.is_walkable(c):
			continue
		var u = main.world.spawn_unit("heavy_tank", 0, c, true)
		if u != null:
			_veh.append(u)
	if _veh.size() < 3:
		_check("formacao_veiculos", false, "nao deu para criar 3 tanques (%d)" % _veh.size())
		_veh = []
		return true
	game.set_selection(_veh)
	_veh_target = main.world.grid.center(spot)
	main.input_ctl.mouse_override = _veh_target
	main.input_ctl._on_right_press()
	main.input_ctl.mouse_override = Vector2(INF, INF)
	return true


func s18_vehicle_check() -> bool:
	if _veh.size() < 3:
		return true
	var worst := INF
	var arrived := 0
	for i in _veh.size():
		var a = _veh[i]
		if not is_instance_valid(a):
			continue
		if a.state == Unit.S.IDLE:
			arrived += 1
		for j in range(i + 1, _veh.size()):
			var b = _veh[j]
			if not is_instance_valid(b):
				continue
			worst = minf(worst, a.position.distance_to(b.position))
	if arrived < 3:
		return false   # ainda viajando → tenta de novo
	if worst < 20.0:
		_check("formacao_veiculos", false, "sobrepostos: menor dist=%.1f" % worst)
	else:
		_check("formacao_veiculos", true, "menor dist=%.1f (min_d=22)" % worst)
	return true


# --- 7: condição de vitória ---------------------------------------------------
# --- M14: personalidade determinística + veterania ----------------------------
func s19_personalidade() -> bool:
	var units: Array = main.world.units_of(0)
	if units.is_empty():
		_check("personalidade_sem_unidade", false, "nenhuma unidade do jogador")
		return true
	var u = units[0]
	# determinismo: o traço é função pura da seed (spawn_seq, pid)
	_check("traito_deterministico",
		u.trait_id == Unit.trait_for(u.spawn_seq, u.owner_id)
			and u.trait_id >= 0 and u.trait_id <= 2,
		"seq=%d trait=%d (%s)" % [u.spawn_seq, u.trait_id, Unit.trait_name(u.trait_id)])
	# veterania: nível 2 = +12% de dano; zera para não vazar nos próximos
	var m0: float = u.vet_mult()
	u.vet = 2
	_check("veterania_bonus",
		u.vet_mult() > m0 and absf(u.vet_mult() - 1.12) < 0.001,
		"mult=%.2f (antes %.2f)" % [u.vet_mult(), m0])
	u.vet = 0
	# barks: cooldown POR FALA — "sob fogo" (8 s) não repete a cada hit
	game._bark_last.clear()
	game.bark("bark_fogo")
	var cd1: float = float(game._bark_last.get("bark_fogo", 0.0))
	game._bark_last["bark_fogo"] = 3.0
	game.bark("bark_fogo")   # bloqueado: deve permanecer 3,0 (não resetar p/ 8)
	var cd2: float = float(game._bark_last.get("bark_fogo", 0.0))
	_check("bark_cooldown", absf(cd1 - 8.0) < 0.001 and absf(cd2 - 3.0) < 0.001,
		"cd1=%.1f depois=%.1f (2º chamado bloqueado)" % [cd1, cd2])
	game._bark_last.clear()
	return true


func s7_victory() -> bool:
	if game.game_finished:
		_check("condicao_vitoria", false, "jogo já tinha terminado")
		return true
	var enemies: Array = main.world.buildings_of(1)
	_check("tem_base_inimiga", enemies.size() > 0, "n=" + str(enemies.size()))
	for b in enemies:
		b.take_damage(999999.0, "cannon", null)
	var ok: bool = game.game_finished
	_check("condicao_vitoria", ok, "game_finished=" + str(game.game_finished))
	return true


# --- 8: resumo -----------------------------------------------------------------
func s8_done() -> bool:
	if _cam_key_sent:
		_press_key(KEY_RIGHT, false)
		_cam_key_sent = false
	main.camera.edge_enabled = true
	var alive := 0
	for u in main.world.units_of(0):
		if u.alive():
			alive += 1
	_check("unidades_vivas", alive >= 4, "n=" + str(alive))
	print("[SMOKE] RESULTADO: %d passaram, %d falharam" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
	return true
