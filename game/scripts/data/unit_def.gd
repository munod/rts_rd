@tool
extends Resource
class_name UnitDef
## Definição de uma unidade. Todos os valores de balanceamento vivem aqui.

@export var id: String = ""
@export var display_name: String = ""
## nome curto para o botão da sidebar (caixa estreita)
@export var short_name: String = ""
## "" = compartilhado entre facções
@export var faction: String = ""
## infantry | vehicle | harvester | special
@export var kind: String = "infantry"
@export var role: String = "generic"

@export var cost: int = 100
@export var build_time: float = 3.0
@export var max_hp: float = 50.0
## células por segundo
@export var speed: float = 4.0
@export var sight: float = 5.0

@export var can_attack: bool = true
@export var attack_range: float = 4.0
@export var damage: float = 8.0
## segundos entre disparos
@export var cooldown: float = 1.0
## none | light | heavy
@export var armor: String = "none"
## rifle | rpg | cannon | light_cannon | claws | none
@export var weapon: String = "rifle"
## unidade de infantaria (para kill instantâneo de cães/comandos)
@export var is_infantry: bool = false
## mata infantaria em 1 golpe
@export var anti_infantry_onehit: bool = false
## coleta minério
@export var harvests: bool = false
@export var carry_capacity: int = 500
@export var harvest_rate: float = 25.0
