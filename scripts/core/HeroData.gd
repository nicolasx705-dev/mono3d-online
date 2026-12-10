extends Resource
class_name HeroData

## =============================================================================
## DADOS DOS HERÓIS - Portado de abilities.lua + aidata.lua
## =============================================================================

@export_group("Identificação")
@export var kit_id: int = 1
@export var nome: String = "Mono"
@export var modelo_path: String = "res://assets/models/toothy.glb"
@export var portrait_path: String = "res://assets/ui/mono_portrait.png"
@export var glow_color: Color = Color(0.6, 0.3, 1.0)

@export_group("Atributos Base (Rank 1)")
@export var hp_base: float = 620.0
@export var mana_base: float = 300.0
@export var regen_hp: float = 2.5
@export var regen_mana: float = 1.8
@export var dano_basico: float = 46.0
@export var alcance_basico: float = 3.8
@export var velocidade: float = 6.0
@export var intervalo_ataque: float = 1.1

@export_group("Atributos por Nível")
@export var hp_por_nivel: float = 95.0
@export var mana_por_nivel: float = 45.0
@export var dano_por_nivel: float = 3.5
@export var regen_hp_por_nivel: float = 0.3
@export var regen_mana_por_nivel: float = 0.2

@export_group("Habilidades - Q W E R")
@export var skill_names: Array = ["Osso", "Lamento", "Queixada", "Chuva de Góticas"]
@export var skill_mana: Array = [[40, 45, 50, 55, 60], [50, 55, 60, 65, 70], [50, 55, 60, 65, 70], [80, 90, 100, 110, 120]]
@export var skill_cd: Array = [[6.0, 5.5, 5.0, 4.5, 4.0], [14.0, 13.0, 12.0, 11.0, 10.0], [10.0, 9.5, 9.0, 8.5, 8.0], [50.0, 45.0, 40.0, 0.0, 0.0]]
@export var skill_damage: Array = [[60, 90, 120, 150, 180], [0, 0, 0, 0, 0], [70, 100, 130, 160, 190], [55, 85, 115, 0, 0]]
@export var skill_range: Array = [5.6, 0.0, 4.0, 11.0]
@export var skill_duration: Array = [[0,0,0,0,0], [3.0, 4.0, 5.0, 6.0, 7.0], [0,0,0,0,0], [0,0,0,0,0]]
@export var skill_stun: Array = [[0,0,0,0,0], [0,0,0,0,0], [1.2, 1.4, 1.6, 1.8, 2.0], [0,0,0,0,0]]

@export_group("Passiva")
@export var passive_name: String = "Góticas"
@export var passive_desc: String = "A cada 5 ataques básicos, o próximo dispara uma Gótica que perfura inimigos."

@export_group("IA (para bots)")
@export var ai_aggro_range: float = 11.2
@export var ai_skill_range: float = 11.2
@export var ai_recall_hp_pct: float = 0.30
@export var ai_return_hp_pct: float = 0.85
@export var ai_secret_wait: float = 60.0
@export var ai_secret_range: float = 7.0
@export var ai_secret_participate_chance: float = 0.4
@export var ai_secret_help_chance: float = 0.3


## -----------------------------------------------------------------------------
## Helpers
## -----------------------------------------------------------------------------
func get_max_hp(level: int) -> float:
    return hp_base + hp_por_nivel * (level - 1)

func get_max_mana(level: int) -> float:
    return mana_base + mana_por_nivel * (level - 1)

func get_basic_damage(level: int) -> float:
    return dano_basico + dano_por_nivel * (level - 1)

func get_skill_mana(skill_idx: int, rank: int) -> int:
    rank = clamp(rank, 1, skill_mana[skill_idx].size()) - 1
    return skill_mana[skill_idx][rank]

func get_skill_cd(skill_idx: int, rank: int) -> float:
    rank = clamp(rank, 1, skill_cd[skill_idx].size()) - 1
    return skill_cd[skill_idx][rank]

func get_skill_damage(skill_idx: int, rank: int) -> float:
    rank = clamp(rank, 1, skill_damage[skill_idx].size()) - 1
    return skill_damage[skill_idx][rank]

func get_skill_range(skill_idx: int) -> float:
    return skill_range[skill_idx]

func is_skill_rankable(skill_idx: int, rank: int) -> bool:
    return rank <= skill_cd[skill_idx].size()