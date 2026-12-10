extends Node

## =============================================================================
## DATA MANAGER - Singleton global para dados do jogo
## Carrega HeroData e MapData Resources e disponibiliza globalmente
## -----------------------------------------------------------------------------

var hero_data_lib: Dictionary = {}
var map_data


func _ready():
    _load_hero_data()
    _load_map_data()


func _load_hero_data() -> void:
    var heroes = {}
    var HeroDataResource = preload("res://scripts/core/HeroData.gd")

    var mono = HeroDataResource.new()
    mono.kit_id = 1; mono.nome = "Mono"; mono.modelo_path = "res://assets/models/toothy.glb"
    mono.portrait_path = "res://assets/ui/mono_portrait.png"; mono.glow_color = Color(0.6, 0.3, 1.0)
    mono.hp_base = 620; mono.mana_base = 300; mono.dano_basico = 46; mono.alcance_basico = 3.8
    mono.velocidade = 6.0; mono.intervalo_ataque = 1.1
    mono.skill_names = ["Osso", "Lamento", "Queixada", "Chuva de Góticas"]
    mono.skill_mana = [[40,45,50,55,60], [50,55,60,65,70], [50,55,60,65,70], [80,90,100,110,120]]
    mono.skill_cd = [[6,5.5,5,4.5,4], [14,13,12,11,10], [10,9.5,9,8.5,8], [50,45,40,0,0]]
    mono.skill_damage = [[60,90,120,150,180], [0,0,0,0,0], [70,100,130,160,190], [55,85,115,0,0]]
    mono.skill_range = [5.6, 0, 4.0, 11.0]
    mono.skill_duration = [[0,0,0,0,0], [3,4,5,6,7], [0,0,0,0,0], [0,0,0,0,0]]
    mono.skill_stun = [[0,0,0,0,0], [0,0,0,0,0], [1.2,1.4,1.6,1.8,2.0], [0,0,0,0,0]]
    mono.passive_name = "Góticas"; mono.passive_desc = "A cada 5 ataques, o próximo dispara uma Gótica perfurante."
    mono.ai_aggro_range = 11.2; mono.ai_skill_range = 11.2
    heroes[1] = mono

    var luminha = HeroDataResource.new()
    luminha.kit_id = 2; luminha.nome = "Luminha"; luminha.modelo_path = "res://assets/models/luminha.glb"
    luminha.portrait_path = "res://assets/ui/luminha_portrait.png"; luminha.glow_color = Color(0.3, 1.0, 0.7)
    luminha.hp_base = 520; luminha.mana_base = 350; luminha.dano_basico = 42; luminha.alcance_basico = 4.2
    luminha.velocidade = 6.5; luminha.intervalo_ataque = 1.0
    luminha.skill_names = ["Brilho", "Quadrakill", "Reflexo", "Dimensão"]
    luminha.skill_mana = [[50,55,60,65,70], [60,70,80,90,100], [50,55,60,65,70], [100,110,120,0,0]]
    luminha.skill_cd = [[8,7.5,7,6.5,6], [16,15,14,13,12], [12,11,10,9,8], [60,55,50,0,0]]
    luminha.skill_damage = [[70,105,140,175,210], [40,60,80,100,120], [0,0,0,0,0], [120,180,240,0,0]]
    luminha.skill_range = [6.0, 8.0, 0, 12.0]
    luminha.skill_duration = [[0,0,0,0,0], [2,2.5,3,3.5,4], [1.5,1.75,2,2.25,2.5], [0,0,0,0,0]]
    luminha.skill_stun = [[0,0,0,0,0], [0,0,0,0,0], [0,0,0,0,0], [0,0,0,0,0]]
    luminha.passive_name = "Quadrakill"; luminha.passive_desc = "Abater campeão reseta CDs e dá velocidade."
    luminha.ai_aggro_range = 11.2; luminha.ai_skill_range = 11.2
    heroes[2] = luminha

    var jaj = HeroDataResource.new()
    jaj.kit_id = 3; jaj.nome = "Jaj"; jaj.modelo_path = "res://assets/models/jaj.glb"
    jaj.portrait_path = "res://assets/ui/jaj_portrait.png"; jaj.glow_color = Color(1.0, 0.6, 0.2)
    jaj.hp_base = 580; jaj.mana_base = 280; jaj.dano_basico = 48; jaj.alcance_basico = 3.6
    jaj.velocidade = 5.8; jaj.intervalo_ataque = 1.2
    jaj.skill_names = ["Gole", "Festa", "Escudo", "Ressaca"]
    jaj.skill_mana = [[40,45,50,55,60], [60,65,70,75,80], [50,55,60,65,70], [80,90,100,0,0]]
    jaj.skill_cd = [[7,6.5,6,5.5,5], [13,12,11,10,9], [14,13,12,11,10], [45,40,35,0,0]]
    jaj.skill_damage = [[50,75,100,125,150], [30,45,60,75,90], [0,0,0,0,0], [100,150,200,0,0]]
    jaj.skill_range = [4.0, 5.0, 0, 8.0]
    jaj.skill_duration = [[0,0,0,0,0], [4,5,6,7,8], [3,3.5,4,4.5,5], [0,0,0,0,0]]
    jaj.skill_stun = [[0,0,0,0,0], [0,0,0,0,0], [0,0,0,0,0], [0.5,0.75,1.0,0,0]]
    jaj.passive_name = "Escudo"; jaj.passive_desc = "Troca entre Água (cura) e Cachaça (dano). Escudo passivo ao trocar."
    jaj.ai_aggro_range = 10.0; jaj.ai_skill_range = 10.0
    heroes[3] = jaj

    var masqueico = HeroDataResource.new()
    masqueico.kit_id = 4; masqueico.nome = "Masqueico"; masqueico.modelo_path = "res://assets/models/masqueico.glb"
    masqueico.portrait_path = "res://assets/ui/masqueico_portrait.png"; masqueico.glow_color = Color(1.0, 0.3, 0.5)
    masqueico.hp_base = 650; masqueico.mana_base = 250; masqueico.dano_basico = 52; masqueico.alcance_basico = 3.4
    masqueico.velocidade = 6.2; masqueico.intervalo_ataque = 1.0
    masqueico.skill_names = ["Banana", "Modo TikTok", "Salto", "Abacaxi"]
    masqueico.skill_mana = [[45,50,55,60,65], [70,80,90,100,110], [50,55,60,65,70], [90,100,110,0,0]]
    masqueico.skill_cd = [[5,4.5,4,3.5,3], [18,17,16,15,14], [11,10,9,8,7], [55,50,45,0,0]]
    masqueico.skill_damage = [[55,80,105,130,155], [25,35,45,55,65], [80,115,150,185,220], [130,195,260,0,0]]
    masqueico.skill_range = [6.5, 0, 7.0, 9.0]
    masqueico.skill_duration = [[0,0,0,0,0], [5,6,7,8,9], [0,0,0,0,0], [0,0,0,0,0]]
    masqueico.skill_stun = [[0,0,0,0,0], [0,0,0,0,0], [0,0,0,0,0], [1.0,1.25,1.5,0,0]]
    masqueico.passive_name = "Modo TikTok"; masqueico.passive_desc = "Ataques rápidos geram visualizações; ao máximo, entra no Modo TikTok (velocidade++)."
    masqueico.ai_aggro_range = 11.2; masqueico.ai_skill_range = 11.2
    heroes[4] = masqueico

    hero_data_lib = heroes


func _load_map_data() -> void:
    var MapDataResource = preload("res://scripts/core/MapData.gd")
    map_data = MapDataResource.new()
    var tex = load(map_data.collision_texture_path)
    if tex and tex is Texture2D:
        var img = tex.get_image()
        if img:
            map_data.load_collision_grid(img)
        else:
            push_warning("collision.png - falha ao obter imagem da textura")
    else:
        push_warning("collision.png não encontrado - colisão desativada")


## -----------------------------------------------------------------------------
## API Global
## -----------------------------------------------------------------------------
func get_hero_data(kit_id: int):
    return hero_data_lib.get(kit_id)


func get_all_hero_data() -> Dictionary:
    return hero_data_lib


func get_map_data():
    return map_data