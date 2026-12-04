extends Node2D
class_name World
## Mundo: gera o mapa, mantém unidades/prédios/recursos e sistemas globais
## (combate, busca de alvo, colisão espacial, fog de visão).

const W := 128
const H := 96

var grid := Grid.new()
var units: Array = []
var buildings: Array = []

var terrain_sprite: Sprite2D = Sprite2D.new()
var ore_layer := OreLayer.new()
var ghost := GhostLayer.new()

var game = null
## Contador de nascimento de unidades (seed da personalidade — M14).
var spawn_seq := 0
var rng := RandomNumberGenerator.new()
## Seed do mapa (M15): missões da campanha usam seeds próprias; o skirmish
## mantém 20261130. Deve ser ANTES de add_child (o _ready aplica na seed).
var map_seed := 20261130
## Câmera da partida (main.gd) — para o screen shake nas mortes (M11).
var camera = null

var ore_redraw_timer := 0.0
var vis_timer := 0.0
## id de instância → true, para consulta O(1) da visão
var visible_enemies: Dictionary = {}
var regen_timer := 0.0
var pathlog_timer := 5.0

## Fog of war (GDD 05 §5): 0 = nunca visto, 1 = visto (memória)
var seen: PackedByteArray = PackedByteArray()
var vision_img: Image
var vision_tex: ImageTexture
var fog_sprite: Sprite2D = Sprite2D.new()

## célula 0 = fora de visão neste instante
var cell_visible: PackedByteArray = PackedByteArray()

var _bucket_stamp := -1
var _buckets: Dictionary = {}

const COLORS := {
	"grass_a": Color("#3E5C3A"),
	"grass_b": Color("#557A4A"),
	"grass_c": Color("#486B41"),
	"dirt": Color("#8A6A45"),
	"road": Color("#5A5348"),
	"rock": Color("#6B6B6B"),
	"rock_dark": Color("#4E4E4E"),
	"shadow": Color("#33452F"),
}

## materiais de terreno (índice do tile em assets/sprites/terrain/)
const MAT_GRASS := 0
const MAT_DIRT := 1
const MAT_ROAD := 2
const MAT_ROCK := 3
const MAT_NAMES := ["grass", "dirt", "road", "rock"]
## variantes de cor por material (road é uniforme)
const MAT_VARIANTS := [4, 4, 1, 4]

var _tile_cache: Dictionary = {}

## Camada de efeitos (z=12): acima das unidades, abaixo da névoa.
var fx: FxLayer


func _ready() -> void:
	rng.seed = map_seed
	add_child(terrain_sprite)
	terrain_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	terrain_sprite.centered = false
	terrain_sprite.z_index = 0
	add_child(ore_layer)
	ore_layer.world = self
	ore_layer.z_index = 3
	add_child(fog_sprite)
	# LINEAR: borda suave da névoa (bilinear no alfa da máscara em vez de
	# células quadradas com aresta dura — M11, "juice" de névoa)
	fog_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fog_sprite.centered = false
	fog_sprite.z_index = 18
	add_child(ghost)
	ghost.world = self
	ghost.z_index = 30
	fx = FxLayer.new()
	add_child(fx)
	fx.z_index = 12
	z_index = 0


# ---------------------------------------------------------------------------
# Geração do mapa (GDD 09 §2 / 05 §1)
# ---------------------------------------------------------------------------
func generate() -> void:
	grid.setup(W, H)
	_init_fog()

	# material por célula: 0 grama, 1 terra, 2 estrada, 3 rocha
	var mat := PackedByteArray()
	mat.resize(W * H)
	mat.fill(MAT_GRASS)

	var base_fields := [
		{"c": Vector2i(8, 68), "r": 5, "kind": 1},
		{"c": Vector2i(119, 27), "r": 5, "kind": 1},
		{"c": Vector2i(26, 22), "r": 4, "kind": 1},
		{"c": Vector2i(102, 74), "r": 4, "kind": 1},
		{"c": Vector2i(60, 46), "r": 2, "kind": 2},
		{"c": Vector2i(68, 50), "r": 2, "kind": 2},
	]

	var base_centers := [Vector2i(15, 77), Vector2i(112, 15)]

	# 1. estradas em cruz + trilha diagonal
	for x in W:
		for y in [48, 49, 50]:
			mat[grid.idx(x, y)] = MAT_ROAD
	for y in H:
		for x in [64, 65, 66]:
			mat[grid.idx(x, y)] = MAT_ROAD
	for i in range(1, W + H):
		var x2 := i
		var y2 := int(i * 0.35)
		if x2 < W and y2 < H:
			mat[grid.idx(x2, y2)] = MAT_DIRT
	for i in W:
		for j in H:
			# custo menor na estrada (GDD 05 §1)
			if (j >= 48 and j <= 50) or (i >= 64 and i <= 66):
				grid.set_cost(Vector2i(i, j), 0.8)

	# 2. obstáculos (rochas/árvores)
	for i in 420:
		var x := rng.randi_range(1, W - 2)
		var y := rng.randi_range(1, H - 2)
		var cell := Vector2i(x, y)
		if _near_any(cell, base_centers, 22):
			continue
		if _near_fields(cell, base_fields, 7):
			continue
		if not grid.is_walkable(cell):
			continue
		var size := rng.randi_range(1, 3)
		for dx in range(size):
			for dy in range(size):
				var c2 := Vector2i(x + dx, y + dy)
				if not grid.inside(c2) or not grid.is_walkable(c2):
					continue
				if _near_any(c2, base_centers, 20) or _near_fields(c2, base_fields, 6):
					continue
				grid.set_walkable(c2, false)
				grid.set_buildable(c2, false)
				mat[grid.idx(c2.x, c2.y)] = MAT_ROCK

	# 3. campos de recurso (bloqueio lógico, sem pixel)
	for f in base_fields:
		var center: Vector2i = f["c"]
		var radius: int = f["r"]
		var kind: int = f["kind"]
		var amount := 400
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var d2 := dx * dx + dy * dy
				if d2 > radius * radius:
					continue
				if rng.randf() < 0.25:
					continue
				var c := Vector2i(center.x + dx, center.y + dy)
				if not grid.inside(c):
					continue
				if not grid.is_buildable(c):
					continue
				grid.set_resource(c, kind, amount)

	# 4. terreno livre para construção fora dos obstáculos
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			grid.set_buildable(c, grid.is_walkable(c) and grid.resource_at(c) == 0)

	# 5. assa o terreno em resolução cheia (1 px de textura = 1 px de tela)
	_bake_terrain(mat)
	ore_layer.queue_redraw()


func _near_any(cell: Vector2i, centers: Array, radius: int) -> bool:
	for c in centers:
		if (cell - c).length() < radius:
			return true
	return false


func _near_fields(cell: Vector2i, fields: Array, radius: int) -> bool:
	for f in fields:
		var c: Vector2i = f["c"]
		if (cell - c).length() < radius:
			return true
	return false


func world_rect() -> Rect2:
	return Rect2(0, 0, W * Grid.CELL, H * Grid.CELL)


## Cria a textura de névoa (uma imagem RGBA de 1 px por célula, ampliada ×16).
func _init_fog() -> void:
	var n := W * H
	seen = PackedByteArray()
	seen.resize(n)
	seen.fill(0)
	cell_visible = PackedByteArray()
	cell_visible.resize(n)
	cell_visible.fill(0)
	vision_img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	vision_img.fill(Color(0, 0, 0, 0.96))
	vision_tex = ImageTexture.create_from_image(vision_img)
	fog_sprite.texture = vision_tex
	fog_sprite.scale = Vector2(Grid.CELL, Grid.CELL)


## Assa o mapa em resolução cheia: cada célula recebe um tile 16×16 real,
## então a tela mostra textura de verdade em vez de um bloco de cor chapado.
func _bake_terrain(mat: PackedByteArray) -> void:
	var out := Image.create(W * Grid.CELL, H * Grid.CELL, false, Image.FORMAT_RGBA8)
	var cell := Rect2i(0, 0, Grid.CELL, Grid.CELL)
	for y in H:
		var row := y * W
		for x in W:
			var m := mat[row + x]
			var variant := 0
			if m != MAT_ROAD:
				variant = absi(hash(Vector2i(x, y))) % MAT_VARIANTS[m]
			var tile := _tile_image(m, variant)
			if tile != null:
				out.blit_rect(tile, cell, Vector2i(x * Grid.CELL, y * Grid.CELL))
	terrain_sprite.texture = ImageTexture.create_from_image(out)
	terrain_sprite.scale = Vector2.ONE
	terrain_sprite.centered = false


## Carrega (com cache) um tile 16×16; se o PNG faltar, devolve um fallback liso.
func _tile_image(m: int, variant: int) -> Image:
	var path := "res://assets/sprites/terrain/%s_%d.png" % [MAT_NAMES[m], variant]
	if _tile_cache.has(path):
		return _tile_cache[path]
	var img: Image = null
	if ResourceLoader.exists(path):
		var tex = load(path)
		if tex != null:
			img = tex.get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
	if img == null:
		img = Image.create(Grid.CELL, Grid.CELL, false, Image.FORMAT_RGBA8)
		var fallback: Color = COLORS["grass_a"]
		match m:
			MAT_DIRT:
				fallback = COLORS["dirt"]
			MAT_ROAD:
				fallback = COLORS["road"]
			MAT_ROCK:
				fallback = COLORS["rock"]
		img.fill(fallback)
	_tile_cache[path] = img
	return img


# ---------------------------------------------------------------------------
# Spawn
# ---------------------------------------------------------------------------
func spawn_unit(unit_id: String, pid: int, cell: Vector2i, silent := false) -> Unit:
	if not grid.is_walkable(cell):
		cell = grid.nearest_walkable(cell, 6)
		if cell.x < 0:
			return null
	var u := Unit.create(unit_id, pid, self, game)
	add_child(u)
	# M14: seed de nascimento determinística → traço da unidade
	u.spawn_seq = spawn_seq
	spawn_seq += 1
	u.trait_id = Unit.trait_for(u.spawn_seq, pid)
	u.position = grid.center(cell)
	u.home_pos = u.position
	units.append(u)
	if u.def.kind == "vehicle":
		game.record_first_vehicle(pid)
	if not silent and pid == 0:
		game.notify("Unidade pronta: " + u.def.display_name, "ok")
		AudioManager.play_eva("unidade_pronta")
		AudioManager.play_sfx("build_done", -4.0, 0.08)
	return u


func spawn_building(building_id: String, pid: int, origin: Vector2i, complete: bool) -> Building:
	var b := Building.create(building_id, pid, origin, self, game)
	add_child(b)
	buildings.append(b)
	_mark_occupied(b)
	evacuate_units(b.rect_cells())
	if complete:
		b.state = Building.S.ATIVO
		b.hp = b.def.max_hp * game.hp_mult(pid)
	game.building_ready.emit(pid, building_id)
	return b


## Desloca para fora qualquer unidade que esteja dentro do footprint novo.
## Evita erguer prédio em cima de uma unidade parada (ela nasceria presa).
func evacuate_units(rect: Rect2i) -> void:
	for u in units:
		if not is_instance_valid(u) or not u.alive():
			continue
		if not rect.has_point(grid.cell_of(u.position)):
			continue
		var spot := grid.nearest_walkable(grid.cell_of(u.position), 8)
		if spot.x < 0:
			PathLog.event("EVAC_FAIL", u, "sem celula livre perto de " + str(rect), 0.0)
			continue
		PathLog.event("EVAC", u, "%s -> cel(%d,%d)" % [str(rect), spot.x, spot.y], 0.0)
		u.position = grid.center(spot)
		u.home_pos = u.position
		match u.state:
			Unit.S.MOVE:
				u.order_move(u.move_target)
			Unit.S.ATTACK_MOVE:
				u.order_attack_move(u.move_target)
			Unit.S.ATTACK:
				if u.attack_target != null and is_instance_valid(u.attack_target):
					u.order_attack(u.attack_target)
				else:
					u.order_stop()
			_:
				u.path = PackedVector2Array()
				u.path_index = 0


## Valida a colocação. Devolve "" quando é possível, senão o motivo.
## Regra central do MVP (GDD 05 §3.2):
##  1. footprint livre (mapa, construção, recurso, terreno)
##  2. dentro do build radius (≤1 célula de prédio próprio)
##  3. ANEL de 1 célula ao redor andável -> sempre dá para contornar
##  (unidades no footprint não bloqueiam: são deslocadas — evacuate_units)
func placement_issue(building_id: String, origin: Vector2i, pid: int) -> String:
	var d: BuildingDef = game.building_def(building_id)
	if d == null:
		return "desconhecido"
	var footprint: Array[Vector2i] = _rect_cells(origin, d.size)

	for c in footprint:
		if not grid.inside(c):
			return "Fora do mapa"
		if grid.occupier[grid.idx(c.x, c.y)] != -1:
			return "Bloqueado por construção"
		if grid.resource_at(c) != 0:
			return "Bloqueado por recurso"
		if not grid.is_walkable(c):
			return "Bloqueado por terreno"

	# âncora: prédio próprio a até 2 células. Precisa ser 2 (não 1) porque o
	# anel de 1 célula já está exigido livre — com raio 1 as duas regras se
	# contradiziam e nada era colocável. Gap de 1 célula = âncora no 2º anel.
	var in_radius := false
	for c in _rect_cells(origin - Vector2i(2, 2), d.size + Vector2i(4, 4)):
		if not grid.inside(c):
			continue
		if grid.occupier[grid.idx(c.x, c.y)] == pid:
			in_radius = true
			break
	if not in_radius:
		return "Fora do alcance de construção"

	# anel: 1 célula livre ao redor (fora do mapa é permitido — borda)
	for c in _ring_cells(origin, d.size):
		if not grid.inside(c):
			continue
		if not grid.is_walkable(c):
			return "Sem espaço ao redor"

	# unidades no footprint NÃO recusam a construção: evacuate_units() as
	# desloca para o anel após o spawn (decisão do projeto: deslocar, não rejeitar)
	return ""


func can_place(building_id: String, origin: Vector2i, pid: int = 0) -> bool:
	return placement_issue(building_id, origin, pid) == ""


func placement_reason(origin: Vector2i, pid: int) -> String:
	return placement_issue(ghost.id, origin, pid)


## Células ao redor do footprint (o próprio footprint é excluído).
func _ring_cells(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var inner := Rect2i(origin, size)
	var out: Array[Vector2i] = []
	for c in _rect_cells(origin - Vector2i.ONE, size + Vector2i(2, 2)):
		if inner.has_point(c):
			continue
		out.append(c)
	return out


func _rect_cells(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(size.x):
		for y in range(size.y):
			out.append(Vector2i(origin.x + x, origin.y + y))
	return out


func _mark_occupied(b: Building) -> void:
	for c in b.cells():
		grid.set_walkable(c, false)
		grid.set_buildable(c, false)
		grid.occupier[grid.idx(c.x, c.y)] = b.owner_id


func _clear_occupied(b: Building) -> void:
	for c in b.cells():
		grid.set_walkable(c, true)
		grid.set_buildable(c, grid.resource_at(c) == 0)
		grid.occupier[grid.idx(c.x, c.y)] = -1


## Formação em espiral compartilhada pelo comando do jogador e pelas ondas
## da IA (GDD 05 §2.3).
## - ordena por distância ao centro (evita cruzamento)
## - espaçamento em células proporcional ao MAIOR raio do grupo: 1 célula
##   (16px) serve para infantaria (min_d 14) mas NÃO para veículos (min_d 22),
##   que ficariam sobrepostos e orbitando
## - slots filtrados por célula andável e distinta
func order_formation(units: Array, center: Vector2, attack: bool) -> void:
	if units.is_empty():
		return
	if units.size() == 1:
		_order_one(units[0], center, attack)
		return

	var sorted := units.duplicate()
	sorted.sort_custom(func(a, b):
		return a.position.distance_to(center) < b.position.distance_to(center))

	var max_r := 0.0
	for u in sorted:
		if is_instance_valid(u) and u.has_method("radius"):
			max_r = maxf(max_r, u.radius())
	var spacing := maxi(1, int(ceil(max_r * 2.0 / float(Grid.CELL))))

	var origin := grid.cell_of(center)
	var slots: Array[Vector2i] = []
	var ring := 0
	while slots.size() < sorted.size() and ring < 14:
		var side := ring * 2 + 1
		for dy in range(side):
			for dx in range(side):
				if ring > 0 and dx != 0 and dx != side - 1 and dy != 0 and dy != side - 1:
					continue
				var c := Vector2i(origin.x + (dx - ring) * spacing,
					origin.y + (dy - ring) * spacing)
				if grid.is_walkable(c) and not slots.has(c):
					slots.append(c)
		ring += 1

	for i in sorted.size():
		var dest := center
		if i < slots.size():
			dest = grid.center(slots[i])
		_order_one(sorted[i], dest, attack)


func _order_one(u, dest: Vector2, attack: bool) -> void:
	if not is_instance_valid(u) or not u.alive():
		return
	if attack:
		u.order_attack_move(dest)
	else:
		u.order_move(dest)


func buildings_of(pid: int) -> Array:
	var out := []
	for b in buildings:
		if is_instance_valid(b) and b.owner_id == pid:
			out.append(b)
	return out


func units_of(pid: int) -> Array:
	var out := []
	for u in units:
		if is_instance_valid(u) and u.owner_id == pid:
			out.append(u)
	return out


# ---------------------------------------------------------------------------
# Consulta espacial (buckets)
# ---------------------------------------------------------------------------
func _rebuild_buckets() -> void:
	var stamp := Time.get_ticks_msec()
	if stamp == _bucket_stamp:
		return
	_bucket_stamp = stamp
	_buckets.clear()
	for u in units:
		if not is_instance_valid(u):
			continue
		var key := _bucket_key(u.position)
		if not _buckets.has(key):
			_buckets[key] = []
		_buckets[key].append(u)


func _bucket_key(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x) / 64, int(pos.y) / 64)


func neighbor_units(pos: Vector2, radius: float) -> Array:
	_rebuild_buckets()
	var out := []
	var center := _bucket_key(pos)
	var span := int(ceil(radius / 64.0)) + 1
	for dx in range(-span, span + 1):
		for dy in range(-span, span + 1):
			var key := Vector2i(center.x + dx, center.y + dy)
			var bucket = _buckets.get(key)
			if bucket == null:
				continue
			for u in bucket:
				if is_instance_valid(u) and u.position.distance_to(pos) <= radius + u.radius():
					out.append(u)
	return out


# ---------------------------------------------------------------------------
# Visão (GDD 05 §5 — escopo reduzido do MVP)
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	vis_timer -= delta
	if vis_timer <= 0.0:
		vis_timer = 0.25
		_refresh_visibility()

	if PathLog.is_enabled():
		pathlog_timer -= delta
		if pathlog_timer <= 0.0:
			pathlog_timer = 5.0
			PathLog.snapshot(units, GameState.elapsed)

	ore_redraw_timer -= delta
	if ore_redraw_timer <= 0.0:
		ore_redraw_timer = 0.4
		ore_layer.queue_redraw()

	regen_timer += delta
	if regen_timer >= 1.0:
		regen_timer = 0.0
		grid.regen_resources(2)

	_update_effects(delta)


func _refresh_visibility() -> void:
	visible_enemies.clear()
	var sources := []
	for u in units:
		if is_instance_valid(u) and u.owner_id == 0:
			sources.append(u)
	for b in buildings:
		if is_instance_valid(b) and b.owner_id == 0 and b.is_active():
			sources.append(b)

	for e in units:
		if not is_instance_valid(e) or e.owner_id == 0:
			continue
		if _in_vision(sources, e):
			visible_enemies[e.get_instance_id()] = true
	for b in buildings:
		if not is_instance_valid(b) or b.owner_id == 0:
			continue
		if _in_vision(sources, b):
			visible_enemies[b.get_instance_id()] = true

	_rebuild_fog(sources)


func _in_vision(sources: Array, e) -> bool:
	for s in sources:
		var reach: float = s.def.sight * Grid.CELL + radius_of(s) + radius_of(e) + 4.0
		if s.position.distance_to(e.position) <= reach:
			return true
	return false


## Névoa (GDD 05 §5): nunca visto = 90% preto; visto mas sem unidade = 45%
## (memória, pode estar desatualizado); visível = transparente.
func _rebuild_fog(sources: Array) -> void:
	if vision_img == null:
		return
	cell_visible.fill(0)
	for s in sources:
		var c := grid.cell_of(s.position)
		var r := int(round(s.def.sight))
		var r2 := r * r
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy > r2:
					continue
				var cc := Vector2i(c.x + dx, c.y + dy)
				if not grid.inside(cc):
					continue
				var i := grid.idx(cc.x, cc.y)
				cell_visible[i] = 1
				seen[i] = 1

	var unseen := Color(0, 0, 0, 0.96)
	var memory := Color(0, 0, 0, 0.45)
	var clear := Color(0, 0, 0, 0)
	for y in H:
		var row := y * W
		for x in W:
			var i := row + x
			if seen[i] == 0:
				vision_img.set_pixel(x, y, unseen)
			elif cell_visible[i] == 0:
				vision_img.set_pixel(x, y, memory)
			else:
				vision_img.set_pixel(x, y, clear)
	vision_tex.update(vision_img)


func radius_of(e) -> float:
	return e.radius() if e.has_method("radius") else 8.0


func is_visible_to_player(e) -> bool:
	if e.owner_id == 0:
		return true
	return visible_enemies.has(e.get_instance_id())


## Quantidade de células já exploradas (para testes).
func seen_count() -> int:
	var n := 0
	for v in seen:
		if v != 0:
			n += 1
	return n


# ---------------------------------------------------------------------------
# Combate
# ---------------------------------------------------------------------------
## Escolhe alvo com prioridade de ameaça (GDD 07 §4 / 05 §4.1).
func acquire_target(entity) -> Node2D:
	if entity == null:
		return null
	var reach: float = entity.def.sight * Grid.CELL + radius_of(entity) + 16.0
	var best: Node2D = null
	var best_score := -1.0
	var pid: int = entity.owner_id

	var candidates := []
	for u in units:
		if not is_instance_valid(u) or u.owner_id == pid or not u.alive():
			continue
		candidates.append(u)
	for b in buildings:
		if not is_instance_valid(b) or b.owner_id == pid or not b.alive():
			continue
		candidates.append(b)

	for c in candidates:
		var d: float = entity.position.distance_to(c.position)
		if d > reach:
			continue
		var threat := 1.0
		if c.has_method("is_unit") and c.is_unit():
			threat = 2.5 if c.def.can_attack else 1.0
		else:
			threat = 0.6
		# prioriza quem causa mais dano por distância
		var score := threat * 100.0 / maxf(d, 1.0)
		if c.has_method("is_building") and c.is_building() and c.def.is_defense:
			if entity.has_method("is_unit") and entity.is_unit():
				score *= 0.8
		# M14 — traço da unidade como peso na prioridade de alvo. Só vale
		# aqui (alvo autônomo): ordem explícita de ataque não passa por este
		# caminho — comando do jogador sempre vence.
		if entity.has_method("is_unit") and entity.is_unit():
			match entity.trait_id:
				0:   # cauteloso: engaja menos ameaças à distância
					score *= 0.78
				2:   # agressivo: prioriza quem pode bater de volta
					score *= 1.3 if threat >= 2.5 else 1.05
		if score > best_score:
			best_score = score
			best = c
	if best != null and best.owner_id == entity.owner_id \
			and OS.get_environment("RTS_DEBUG") == "1":
		print("[BUG-ALVO] %s(dono %d) mirou amigável %s" % [
			entity.def.id, entity.owner_id, best.def.id])
	return best


## Aplica dano com multiplicadores de armadura, área e efeitos visuais.
func perform_attack(attacker, target, weapon: String, damage: float, splash: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive():
		return
	var col := Color("#FFE082") if weapon == "rifle" else Color("#FFCC66")
	if weapon == "tesla":
		col = Color("#8ED8FF")
	elif weapon == "flame":
		col = Color("#FF7043")

	# traçante hitscan + clarão na boca do canão + flash no alvo — tudo na
	# FxLayer (z=12), acima dos sprites (antes desenhava em z=0, debaixo)
	if fx != null:
		fx.spawn_tracer(attacker.position, target.position, col)
		var dir: Vector2 = target.position - attacker.position
		if dir.length_squared() > 1.0:
			dir = dir.normalized()
			fx.spawn_muzzle(attacker.position + dir * (radius_of(attacker) + 4.0),
				dir, col)
		fx.spawn_hit(target.position)
	AudioManager.play_sfx(_shot_sound(weapon))

	# M13: bônus de dano dos upgrades da Sobrevivência
	if attacker.owner_id == 0 and game.surv_damage != 1.0:
		damage *= game.surv_damage
	# M14: veterania de quem atira (+6% por nível)
	if attacker.has_method("vet_mult"):
		damage *= attacker.vet_mult()

	target.take_damage(damage, weapon, attacker)

	if splash > 0.0:
		var r := splash * Grid.CELL
		for u in neighbor_units(target.position, r):
			if u == target or not u.alive():
				continue
			u.take_damage(damage * 0.4, weapon, attacker)


func find_dock(pid: int, from: Vector2):
	var best = null
	var best_d := INF
	for b in buildings_of(pid):
		if b.def.id != "refinery" or not b.is_active():
			continue
		var d = b.position.distance_to(from)
		if d < best_d:
			best_d = d
			best = b
	return best


## Célula de recurso mais valiosa e próxima (GDD 03 §3.1).
func best_resource_cell(from: Vector2) -> Vector2i:
	var origin := grid.cell_of(from)
	var best := Vector2i(-1, -1)
	var best_score := -INF
	for r in range(0, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var c := Vector2i(origin.x + dx, origin.y + dy)
				if not grid.inside(c):
					continue
				var amount := grid.resource_amount_at(c)
				if amount <= 0:
					continue
				var kind := grid.resource_at(c)
				var value := amount * (2 if kind == 2 else 1)
				var score := float(value) / float(maxf(1.0, r * 8.0))
				if score > best_score:
					best_score = score
					best = c
		if best.x >= 0:
			return best
	return best


func queue_ore_redraw() -> void:
	ore_layer.queue_redraw()


# --- Vitória (GDD 05 §7) ----------------------------------------------------
func check_victory() -> void:
	if game.game_finished:
		return
	for pid in [0, 1]:
		var has_conyard := false
		var has_production := false
		for b in buildings_of(pid):
			if not is_instance_valid(b) or not b.alive():
				continue
			if b.def.id == "conyard":
				has_conyard = true
			if b.def.id in ["barracks", "warfactory", "kennel"]:
				has_production = true
		# derrota: sem QG e sem produção
		if not has_conyard and not has_production:
			game.end_game(1 - pid)
			return


func _update_effects(delta: float) -> void:
	if fx != null:
		fx.tick(delta)


## SFX por arma (identidade sonora: Aliados secos/diesel, Soviéticos elétricos).
func _shot_sound(weapon: String) -> String:
	match weapon:
		"light_cannon":
			return "shot_light"
		"cannon":
			return "shot_cannon"
		"rpg":
			return "shot_rocket"
		"tesla":
			return "shot_tesla"
		"flame":
			return "shot_flame"
		"claws":
			return "shot_claws"
	return "shot_rifle"


func on_unit_died(unit) -> void:
	units.erase(unit)
	spawn_fx("boom", unit.position, 0.45)
	# destroços: queimadura permanente no chão + faíscas
	if fx != null:
		fx.add_decal("scorch", unit.position)
		for i in 3:
			fx.spawn("spark", unit.position
				+ Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10)),
				0.3 + 0.1 * float(i))
	if unit.def.is_infantry:
		AudioManager.play_sfx("explode_small", -10.0, 0.2)
	else:
		AudioManager.play_sfx("explode_small", 0.0, 0.1)
	if camera != null:
		camera.shake(1.5 if unit.def.is_infantry else 2.5)
	# M13: pontuação da Sobrevivência (inimigos abatidos valem seu custo/10)
	if game.mode == "survival" and unit.owner_id == 1:
		game.surv_score += maxi(10, int(unit.def.cost / 10))
	if OS.get_environment("RTS_DEBUG") == "1":
		print("[MORTE] %s (dono %d) em %.1f,%.1f hp=%.0f" % [
			unit.def.id, unit.owner_id, unit.position.x, unit.position.y, unit.hp])
	if unit.owner_id == 0:
		game.notify("Unidade perdida: " + unit.def.display_name, "danger")
	check_victory()


func on_building_died(building, sold: bool) -> void:
	buildings.erase(building)
	_clear_occupied(building)
	spawn_fx("crater", building.position, 2.0)
	if not sold:
		AudioManager.play_sfx("explode_big")
		if fx != null:
			fx.add_decal("crater_decal", building.position)
		if camera != null:
			camera.shake(6.0)
	if not sold:
		if building.owner_id == 0:
			game.notify("Prédio destruído: " + building.def.display_name, "danger")
	check_victory()


func spawn_fx(kind: String, pos: Vector2, life: float) -> void:
	if fx != null:
		fx.spawn(kind, pos, life)


# --- placeholder removido (implementado logo abaixo) ------------------------
