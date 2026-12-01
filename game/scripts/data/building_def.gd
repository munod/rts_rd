@tool
extends Resource
class_name BuildingDef
## Definição de uma estrutura. Todos os valores de balanceamento vivem aqui.

@export var id: String = ""
@export var display_name: String = ""
## nome curto para o botão da sidebar (caixa estreita)
@export var short_name: String = ""
@export var faction: String = ""          # "" = compartilhado
@export var kind: String = "base"         # base | defense | wall

@export var cost: int = 300
@export var build_time: float = 8.0
@export var max_hp: float = 400.0
## positivo = gera energia, negativo = consome
@export var power: int = 0
## células (largura, altura)
@export var size: Vector2i = Vector2i(2, 2)
@export var sight: float = 5.0

## id das construções que precisam existir antes
@export var requires: Array[String] = []
## unidade que precisa existir antes (ex.: Radar Dome para Turret)
@export var requires_unit: String = ""

## unidades que este prédio produz
@export var produces: Array[String] = []
## capacidade de armazenamento de créditos
@export var storage: int = 0
## bonus de velocidade de produção (1 = normal)
@export var production_speed: float = 1.0

@export var is_defense: bool = false
@export var attack_range: float = 0.0
@export var damage: float = 0.0
@export var cooldown: float = 3.0
@export var weapon: String = "none"
## dano em área (raio em células)
@export var splash: float = 0.0
@export var can_attack_air: bool = false
