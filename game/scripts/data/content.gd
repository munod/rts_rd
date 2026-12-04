extends RefCounted
class_name Content
## Tabela única de balanceamento (GDD 04-unidades-estruturas.md).
## Editar aqui = editar o jogo. Nenhum valor de balanceamento espalhado em lógica.

const FACTION_ALLIED := "allied"
const FACTION_SOVIET := "soviet"

# ---------------------------------------------------------------------------
# M12 — Energia tática: rotas de prioridade e sabotagem de rede
# ---------------------------------------------------------------------------
# Rotas: quem NÃO tem energia suficiente perde primeiro. O jogador escolhe
# o que é sacrificado (só afeta o jogador; a IA segue equilibrada).
#   0 Equilibrado → limiar de defesas 0,50 · déficit da produção ×1,00
#   1 Defesas     → limiar de defesas 0,75 · déficit da produção ×1,35
#   2 Produção    → limiar de defesas 0,25 · déficit da produção ×0,65
const POWER_ROUTES := ["Equilibrado", "Defesas", "Produção"]

## Sabotagem de rede (blecaute temporário no inimigo — GDD 03 §6.4).
const SABOTAGE := {
	"cost": 750,          # créditos por uso
	"duration": 12.0,     # segundos de blecaute no alvo
	"cooldown": 60.0,     # segundos de recarga
}

# ---------------------------------------------------------------------------
# Matriz de dano: multiplicador por tipo de armadura (GDD 04 §1.3)
# ---------------------------------------------------------------------------
const DAMAGE_MATRIX := {
	"rifle":         {"none": 1.0,  "light": 0.35, "heavy": 0.15, "building": 0.40},
	"rpg":           {"none": 0.75, "light": 1.0,  "heavy": 1.50, "building": 1.00},
	"cannon":        {"none": 0.60, "light": 1.0,  "heavy": 1.00, "building": 1.25},
	"light_cannon":  {"none": 0.60, "light": 1.0,  "heavy": 0.75, "building": 1.00},
	"flame":         {"none": 2.00, "light": 0.50, "heavy": 0.25, "building": 0.60},
	"tesla":         {"none": 1.50, "light": 1.50, "heavy": 1.00, "building": 1.50},
	"claws":         {"none": 1.00, "light": 0.0,  "heavy": 0.0,  "building": 0.0},
	"none":          {"none": 0.0,  "light": 0.0,  "heavy": 0.0,  "building": 0.0},
}


static func multiplier(weapon: String, armor: String) -> float:
	var row: Variant = DAMAGE_MATRIX.get(weapon, DAMAGE_MATRIX["none"])
	return float(row.get(armor, 1.0))


# ---------------------------------------------------------------------------
# Unidades
# ---------------------------------------------------------------------------
static func units() -> Dictionary:
	var u := {}

	# --- Compartilhadas -----------------------------------------------------
	u["engineer"] = _unit({
		"id": "engineer", "short_name": "Engenheiro", "display_name": "Engenheiro", "kind": "special",
		"role": "engineer", "cost": 500, "build_time": 5.0, "max_hp": 75.0,
		"speed": 4.0, "sight": 5.0, "can_attack": false, "weapon": "none",
		"armor": "none", "is_infantry": true,
	})

	u["rocket"] = _unit({
		"id": "rocket", "short_name": "Rocket", "display_name": "Soldado Rocket", "kind": "infantry",
		"role": "anti_tank", "cost": 300, "build_time": 6.0, "max_hp": 50.0,
		"speed": 3.0, "sight": 5.0, "can_attack": true,
		"attack_range": 6.0, "damage": 30.0, "cooldown": 4.0,
		"weapon": "rpg", "armor": "none", "is_infantry": true,
	})

	u["harvester"] = _unit({
		"id": "harvester", "short_name": "Coletor", "display_name": "Caminhão Coletor", "kind": "harvester",
		"role": "harvester", "cost": 900, "build_time": 12.0, "max_hp": 500.0,
		"speed": 6.0, "sight": 5.0, "can_attack": false, "weapon": "none",
		"armor": "heavy", "harvests": true, "carry_capacity": 500,
		"harvest_rate": 25.0,
	})

	# --- Aliados ------------------------------------------------------------
	u["rifle_allied"] = _unit({
		"id": "rifle_allied", "short_name": "Fuzileiro", "display_name": "Fuzileiro", "faction": FACTION_ALLIED,
		"kind": "infantry", "role": "rifleman", "cost": 100, "build_time": 3.0,
		"max_hp": 50.0, "speed": 4.0, "sight": 5.0, "can_attack": true,
		"attack_range": 4.0, "damage": 8.0, "cooldown": 1.0,
		"weapon": "rifle", "armor": "none", "is_infantry": true,
	})

	u["medic"] = _unit({
		"id": "medic", "short_name": "Médico", "display_name": "Médico", "faction": FACTION_ALLIED,
		"kind": "infantry", "role": "support", "cost": 800, "build_time": 8.0,
		"max_hp": 60.0, "speed": 3.0, "sight": 5.0, "can_attack": false,
		"weapon": "none", "armor": "none", "is_infantry": true,
	})

	u["light_tank"] = _unit({
		"id": "light_tank", "short_name": "Tq. Leve", "display_name": "Tanque Leve", "faction": FACTION_ALLIED,
		"kind": "vehicle", "role": "scout_tank", "cost": 700, "build_time": 8.0,
		"max_hp": 300.0, "speed": 9.0, "sight": 6.0, "can_attack": true,
		"attack_range": 5.0, "damage": 25.0, "cooldown": 2.5,
		"weapon": "light_cannon", "armor": "light",
	})

	u["medium_tank"] = _unit({
		"id": "medium_tank", "short_name": "Tq. Médio", "display_name": "Tanque Médio", "faction": FACTION_ALLIED,
		"kind": "vehicle", "role": "main_tank", "cost": 800, "build_time": 10.0,
		"max_hp": 400.0, "speed": 8.0, "sight": 6.0, "can_attack": true,
		"attack_range": 5.0, "damage": 40.0, "cooldown": 3.5,
		"weapon": "cannon", "armor": "heavy",
	})

	# --- Soviéticos ---------------------------------------------------------
	u["rifle_soviet"] = _unit({
		"id": "rifle_soviet", "short_name": "Fuzileiro", "display_name": "Fuzileiro", "faction": FACTION_SOVIET,
		"kind": "infantry", "role": "rifleman", "cost": 100, "build_time": 3.0,
		"max_hp": 50.0, "speed": 4.0, "sight": 5.0, "can_attack": true,
		"attack_range": 4.0, "damage": 10.0, "cooldown": 1.1,
		"weapon": "rifle", "armor": "none", "is_infantry": true,
	})

	u["dog"] = _unit({
		"id": "dog", "short_name": "Cão", "display_name": "Cão de Ataque", "faction": FACTION_SOVIET,
		"kind": "infantry", "role": "anti_infantry", "cost": 200, "build_time": 4.0,
		"max_hp": 40.0, "speed": 6.0, "sight": 6.0, "can_attack": true,
		"attack_range": 1.0, "damage": 0.0, "cooldown": 1.5,
		"weapon": "claws", "armor": "none", "is_infantry": true,
		"anti_infantry_onehit": true,
	})

	u["heavy_tank"] = _unit({
		"id": "heavy_tank", "short_name": "Tq. Pesado", "display_name": "Tanque Pesado", "faction": FACTION_SOVIET,
		"kind": "vehicle", "role": "main_tank", "cost": 950, "build_time": 14.0,
		"max_hp": 600.0, "speed": 6.0, "sight": 6.0, "can_attack": true,
		"attack_range": 5.0, "damage": 55.0, "cooldown": 4.5,
		"weapon": "cannon", "armor": "heavy",
	})

	return u


# ---------------------------------------------------------------------------
# Estruturas
# ---------------------------------------------------------------------------
static func buildings() -> Dictionary:
	var b := {}

	b["conyard"] = _building({
		"id": "conyard", "short_name": "QG", "display_name": "QG de Construção", "kind": "base",
		"cost": 2500, "build_time": 0.0, "max_hp": 1000.0, "power": 0,
		"size": Vector2i(2, 2), "sight": 6.0, "requires": [],
		"produces": [], "production_speed": 1.0,
	})

	b["power"] = _building({
		"id": "power", "short_name": "Usina", "display_name": "Usina de Energia", "kind": "base",
		"cost": 300, "build_time": 8.0, "max_hp": 400.0, "power": 100,
		"size": Vector2i(2, 2), "sight": 4.0, "requires": ["conyard"],
	})

	b["apower"] = _building({
		"id": "apower", "short_name": "Usina Av.", "display_name": "Usina Avançada", "kind": "base",
		"cost": 500, "build_time": 13.0, "max_hp": 700.0, "power": 200,
		"size": Vector2i(3, 2), "sight": 4.0, "requires": ["power"],
	})

	b["refinery"] = _building({
		"id": "refinery", "short_name": "Refinaria", "display_name": "Refinaria", "kind": "base",
		"cost": 2000, "build_time": 25.0, "max_hp": 900.0, "power": -30,
		"size": Vector2i(2, 2), "sight": 6.0, "requires": ["power"],
		"storage": 2000,
	})

	b["barracks"] = _building({
		"id": "barracks", "short_name": "Barracas", "display_name": "Barracas", "kind": "base",
		"cost": 300, "build_time": 8.0, "max_hp": 800.0, "power": -20,
		"size": Vector2i(2, 2), "sight": 5.0, "requires": ["power"],
		"produces": ["rifle_allied", "rifle_soviet", "rocket", "medic", "engineer"],
	})

	b["warfactory"] = _building({
		"id": "warfactory", "short_name": "Fábrica", "display_name": "Fábrica de Guerra", "kind": "base",
		"cost": 2000, "build_time": 25.0, "max_hp": 1000.0, "power": -30,
		"size": Vector2i(2, 2), "sight": 4.0, "requires": ["refinery"],
		"produces": ["harvester", "light_tank", "medium_tank", "heavy_tank"],
	})

	b["radar"] = _building({
		"id": "radar", "short_name": "Radar", "display_name": "Radar Dome", "kind": "base",
		"cost": 1000, "build_time": 18.0, "max_hp": 1000.0, "power": -40,
		"size": Vector2i(2, 2), "sight": 8.0, "requires": ["refinery"],
	})

	b["silo"] = _building({
		"id": "silo", "short_name": "Silo", "display_name": "Silo de Ígneo", "kind": "base",
		"cost": 150, "build_time": 4.0, "max_hp": 300.0, "power": -10,
		"size": Vector2i(2, 2), "sight": 4.0, "requires": ["refinery"],
		"storage": 1500,
	})

	b["kennel"] = _building({
		"id": "kennel", "short_name": "Canil", "display_name": "Canil", "faction": FACTION_SOVIET,
		"kind": "base", "cost": 200, "build_time": 5.0, "max_hp": 400.0,
		"power": -10, "size": Vector2i(2, 2), "sight": 4.0,
		"requires": ["barracks"], "produces": ["dog"],
	})

	# --- Defesas ------------------------------------------------------------
	b["pillbox"] = _building({
		"id": "pillbox", "short_name": "Pillbox", "display_name": "Pillbox", "faction": FACTION_ALLIED,
		"kind": "defense", "cost": 400, "build_time": 10.0, "max_hp": 400.0,
		"power": -15, "size": Vector2i(2, 2), "sight": 5.0,
		"requires": ["barracks"], "is_defense": true,
		"attack_range": 5.0, "damage": 12.0, "cooldown": 0.6,
		"weapon": "rifle",
	})

	b["turret"] = _building({
		"id": "turret", "short_name": "Turret", "display_name": "Turret", "faction": FACTION_ALLIED,
		"kind": "defense", "cost": 600, "build_time": 15.0, "max_hp": 400.0,
		"power": -40, "size": Vector2i(2, 2), "sight": 6.0,
		"requires": ["barracks"], "is_defense": true,
		"attack_range": 6.0, "damage": 40.0, "cooldown": 3.5,
		"weapon": "cannon",
	})

	b["flametower"] = _building({
		"id": "flametower", "short_name": "Chamas", "display_name": "Torre de Chamas", "faction": FACTION_SOVIET,
		"kind": "defense", "cost": 600, "build_time": 15.0, "max_hp": 400.0,
		"power": -20, "size": Vector2i(2, 2), "sight": 5.0,
		"requires": ["barracks"], "is_defense": true,
		"attack_range": 4.0, "damage": 30.0, "cooldown": 1.5,
		"weapon": "flame", "splash": 1.5,
	})

	b["tesla"] = _building({
		"id": "tesla", "short_name": "Tesla", "display_name": "Tesla Coil", "faction": FACTION_SOVIET,
		"kind": "defense", "cost": 1200, "build_time": 30.0, "max_hp": 400.0,
		"power": -75, "size": Vector2i(2, 2), "sight": 7.0,
		"requires": ["radar"], "is_defense": true,
		"attack_range": 7.0, "damage": 90.0, "cooldown": 5.0,
		"weapon": "tesla", "splash": 1.0,
	})

	return b


# --- ordem da sidebar (GDD 06 §2.4) ---------------------------------------
static func build_order() -> Array:
	return ["power", "apower", "refinery", "silo", "barracks", "warfactory",
		"radar", "pillbox", "turret", "kennel", "flametower", "tesla"]


static func produce_order(building_id: String) -> Array:
	match building_id:
		"barracks":
			return ["rifle_allied", "rifle_soviet", "rocket", "medic", "engineer"]
		"warfactory":
			return ["harvester", "light_tank", "medium_tank", "heavy_tank"]
		"kennel":
			return ["dog"]
	return []


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
static func _unit(d: Dictionary) -> UnitDef:
	var r := UnitDef.new()
	for k in d:
		r.set(k, d[k])
	return r


static func _building(d: Dictionary) -> BuildingDef:
	var r := BuildingDef.new()
	for k in d:
		var v = d[k]
		# Array[String] precisa de conversão explícita (set() não converte)
		if k == "requires" or k == "produces":
			v = Array(v, TYPE_STRING, "", null)
		r.set(k, v)
	return r


static func faction_of(unit_id: String) -> String:
	var all := units()
	if all.has(unit_id):
		return (all[unit_id] as UnitDef).faction
	return ""


static func building_faction(building_id: String) -> String:
	var all := buildings()
	if all.has(building_id):
		return (all[building_id] as BuildingDef).faction
	return ""
