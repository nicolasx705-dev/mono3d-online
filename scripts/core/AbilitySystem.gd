extends Node

## =============================================================================
## SISTEMA DE HABILIDADES - Q/W/E/R + Passivas + Teteu
## -----------------------------------------------------------------------------

signal ability_used(hero_id: int, skill_idx: int, target_pos: Vector2)
signal projectile_spawned(owner_id: int, proj_type: String, start: Vector2, dir: Vector2, data: Dictionary)
signal aoe_created(center: Vector2, radius: float, damage: float, duration: float, color: Color, owner_id: int)
signal shield_created(target_id: int, radius: float, duration: float)
signal teteu_started(mono_id: int, masqueico_id: int, duration: float)
signal teteu_ended()
signal teteu_popup_request(player_id: int, mono_id: int, masqueico_id: int, duration: float)

@export_group("Config")
@export var max_rank: int = 5
@export var max_r_rank: int = 3

## -----------------------------------------------------------------------------
## Estado de Habilidades por Herói
## -----------------------------------------------------------------------------
class HeroSkillState:
    var hero_id: int = -1
    var kit_id: int = 1
    var ranks: Array = [1, 1, 1, 0]
    var cooldowns: Array = [0, 0, 0, 0]
    var mana_costs: Array = [0, 0, 0, 0]
    var skill_data: Dictionary = {}

    var passive_stacks: int = 0
    var jaj_mode: int = 0
    var teteu_cd: float = 0.0
    var teteu_active: bool = false
    var teteu_partner: int = -1
    var teteu_role: String = ""
    var teteu_end_time: float = 0.0
    var teteu_room_pos: Vector2 = Vector2(0,0)


## -----------------------------------------------------------------------------
## Instância Global (Autoload)
## -----------------------------------------------------------------------------
var hero_states: Dictionary = {}

var _hero_data_lib
var _map_data


func _ready():
    var dm = DataManager
    _hero_data_lib = dm.get_all_hero_data()
    _map_data = dm.get_map_data()


func register_hero(hero_id: int, kit_id: int, hero_data):
    var state = HeroSkillState.new()
    state.hero_id = hero_id
    state.kit_id = kit_id
    state.ranks = [1, 1, 1, 0]
    state.cooldowns = [0, 0, 0, 0]
    for i in range(4):
        state.mana_costs[i] = hero_data.get_skill_mana(i, 1)
    state.skill_data = {
        "names": hero_data.skill_names,
        "ranges": hero_data.skill_range,
        "durations": hero_data.skill_duration,
        "stuns": hero_data.skill_stun,
        "damages": hero_data.skill_damage,
    }
    state.passive_stacks = 0
    state.jaj_mode = 0
    state.teteu_cd = 0
    hero_states[hero_id] = state


func unregister_hero(hero_id: int):
    hero_states.erase(hero_id)


func get_state(hero_id: int):
    return hero_states.get(hero_id)


## -----------------------------------------------------------------------------
## Update Cooldowns (chamado no tick do servidor)
## -----------------------------------------------------------------------------
func update_cooldowns(delta: float):
    for state in hero_states.values():
        for i in range(4):
            if state.cooldowns[i] > 0:
                state.cooldowns[i] = max(0, state.cooldowns[i] - delta)
        if state.teteu_cd > 0:
            state.teteu_cd = max(0, state.teteu_cd - delta)
        if state.teteu_active and Time.get_ticks_msec() / 1000.0 >= state.teteu_end_time:
            end_teteu(state.hero_id)


## -----------------------------------------------------------------------------
## Tentar Usar Habilidade
## -----------------------------------------------------------------------------
func try_use_skill(hero_id: int, skill_idx: int, target_pos: Vector2 = Vector2(0,0), hero_data = null, current_mana: float = 0, current_level: int = 1) -> bool:
    var state = hero_states.get(hero_id)
    if not state:
        return false

    if skill_idx < 0 or skill_idx > 3:
        return false

    var rank = state.ranks[skill_idx]
    if rank <= 0:
        return false

    if state.cooldowns[skill_idx] > 0:
        return false

    var mana_cost = state.mana_costs[skill_idx]
    if current_mana < mana_cost:
        return false

    _execute_skill(hero_id, skill_idx, rank, target_pos, hero_data, current_level)

    state.cooldowns[skill_idx] = hero_data.get_skill_cd(skill_idx, rank)
    ability_used.emit(hero_id, skill_idx, target_pos)
    return true


func _execute_skill(hero_id: int, skill_idx: int, rank: int, target_pos: Vector2, hero_data, level: int):
    var state = hero_states[hero_id]
    var kit = state.kit_id
    var damage = hero_data.get_skill_damage(skill_idx, rank)
    var range = hero_data.get_skill_range(skill_idx)
    var duration = hero_data.skill_duration[skill_idx][rank - 1] if hero_data.skill_duration[skill_idx].size() >= rank else 0
    var stun = hero_data.skill_stun[skill_idx][rank - 1] if hero_data.skill_stun[skill_idx].size() >= rank else 0

    match kit:
        1: _exec_mono(hero_id, skill_idx, rank, target_pos, damage, range, duration, stun, state)
        2: _exec_luminha(hero_id, skill_idx, rank, target_pos, damage, range, duration, stun, state)
        3: _exec_jaj(hero_id, skill_idx, rank, target_pos, damage, range, duration, stun, state)
        4: _exec_masqueico(hero_id, skill_idx, rank, target_pos, damage, range, duration, stun, state)


# =============================================================================
## MONO (1)
# =============================================================================
func _exec_mono(hero_id: int, skill_idx: int, rank: int, target_pos: Vector2, damage: float, range: float, duration: float, stun: float, state):
    match skill_idx:
        0:
            projectile_spawned.emit(hero_id, "piercing", Vector2(0,0), Vector2(1,0), {"damage": damage})
        1:
            pass
        2:
            var dir = (target_pos - Vector2(0,0)).normalized()
            if dir.length() == 0: dir = Vector2(1, 0)
            projectile_spawned.emit(hero_id, "dash", Vector2(0,0), dir, {"damage": damage, "stun": stun, "range": range})
        3:
            aoe_created.emit(target_pos, 5.5, damage, 2.0, Color(0.6, 0.3, 1.0), hero_id)


# =============================================================================
## LUMINHA (2)
# =============================================================================
func _exec_luminha(hero_id: int, skill_idx: int, rank: int, target_pos: Vector2, damage: float, range: float, duration: float, stun: float, state):
    match skill_idx:
        0:
            projectile_spawned.emit(hero_id, "explosive", Vector2(0,0), Vector2(1,0), {"damage": damage})
        1:
            pass
        2:
            shield_created.emit(hero_id, 2.0, duration)
        3:
            aoe_created.emit(target_pos, 6.0, damage, 1.5, Color(0.3, 1.0, 0.7), hero_id)


# =============================================================================
## JAJ (3)
# =============================================================================
func _exec_jaj(hero_id: int, skill_idx: int, rank: int, target_pos: Vector2, damage: float, range: float, duration: float, stun: float, state):
    match skill_idx:
        0:
            var proj_type = "basic" if state.jaj_mode == 0 else "explosive"
            projectile_spawned.emit(hero_id, proj_type, Vector2(0,0), Vector2(1,0), {"damage": damage, "heal": state.jaj_mode == 0})
        1:
            aoe_created.emit(target_pos, 4.0, 0, duration, Color(1.0, 0.6, 0.2), hero_id, {"speed_boost": 0.3, "heal_per_sec": 15})
        2:
            shield_created.emit(hero_id, 2.5, duration)
        3:
            aoe_created.emit(target_pos, 5.0, damage, 1.0, Color(0.8, 0.3, 0.1), hero_id, {"slow": 0.5, "cone_angle": 90})


# =============================================================================
## MASQUEICO (4)
# =============================================================================
func _exec_masqueico(hero_id: int, skill_idx: int, rank: int, target_pos: Vector2, damage: float, range: float, duration: float, stun: float, state):
    match skill_idx:
        0:
            projectile_spawned.emit(hero_id, "bounce", Vector2(0,0), Vector2(1,0), {"damage": damage, "bounces": 2})
        1:
            pass
        2:
            var dir = (target_pos - Vector2(0,0)).normalized()
            if dir.length() == 0: dir = Vector2(1, 0)
            projectile_spawned.emit(hero_id, "leap", Vector2(0,0), dir, {"damage": damage, "invuln": true, "range": range})
        3:
            projectile_spawned.emit(hero_id, "abacaxi", Vector2(0,0), Vector2(1,0), {"damage": damage, "radius": 2.0})


## -----------------------------------------------------------------------------
## TETEU - Passiva Secreta
## -----------------------------------------------------------------------------
func try_teteu(mono_id: int, masqueico_id: int, mono_data, current_time: float) -> bool:
    var mono_state = hero_states.get(mono_id)
    var masq_state = hero_states.get(masqueico_id)
    if not mono_state or not masq_state:
        return false
    if mono_state.teteu_cd > 0 or mono_state.teteu_active or masq_state.teteu_active:
        return false

    var duration = 5.0
    mono_state.teteu_active = true
    mono_state.teteu_partner = masqueico_id
    mono_state.teteu_role = "mono"
    mono_state.teteu_end_time = current_time + duration
    mono_state.teteu_cd = 240.0

    masq_state.teteu_active = true
    masq_state.teteu_partner = mono_id
    masq_state.teteu_role = "masq"
    masq_state.teteu_end_time = current_time + duration

    var room_x = _map_data.map_width_px * _map_data.px_to_unit + 18
    var room_z = _map_data.map_height_px * _map_data.px_to_unit * 0.5
    mono_state.teteu_room_pos = Vector2(room_x - 0.28, room_z - 0.28)
    masq_state.teteu_room_pos = Vector2(room_x, room_z)

    teteu_started.emit(mono_id, masqueico_id, duration)
    teteu_popup_request.emit(-1, mono_id, masqueico_id, duration)
    return true


func teteu_choose(player_id: int, choice: String):
    match choice:
        "ajudar": pass
        "participar": pass
        "nao": pass


func end_teteu(hero_id: int):
    var state = hero_states.get(hero_id)
    if not state or not state.teteu_active:
        return

    state.teteu_active = false
    state.teteu_partner = -1
    state.teteu_role = ""
    state.teteu_end_time = 0

    var partner_state = hero_states.get(state.teteu_partner)
    if partner_state and partner_state.teteu_active:
        partner_state.teteu_active = false
        partner_state.teteu_partner = -1
        partner_state.teteu_role = ""
        partner_state.teteu_end_time = 0

    teteu_ended.emit()


## -----------------------------------------------------------------------------
## Level Up / Rank Up
## -----------------------------------------------------------------------------
func level_up_skill(hero_id: int, skill_idx: int) -> bool:
    var state = hero_states.get(hero_id)
    if not state: return false
    if skill_idx < 0 or skill_idx > 3: return false
    var max_r = max_rank if skill_idx < 3 else max_r_rank
    if state.ranks[skill_idx] >= max_r: return false
    state.ranks[skill_idx] += 1
    var hero_data = _hero_data_lib[state.kit_id]
    if hero_data:
        state.mana_costs[skill_idx] = hero_data.get_skill_mana(skill_idx, state.ranks[skill_idx])
    return true


func can_level_up_skill(hero_id: int, skill_idx: int, current_level: int) -> bool:
    var state = hero_states.get(hero_id)
    if not state: return false
    if skill_idx == 3:
        return current_level >= 6 and state.ranks[3] < max_r_rank
    return state.ranks[skill_idx] < max_rank


## -----------------------------------------------------------------------------
## Passivas
## -----------------------------------------------------------------------------
func on_basic_attack(hero_id: int, is_kill: bool = false):
    var state = hero_states.get(hero_id)
    if not state: return

    match state.kit_id:
        1:
            state.passive_stacks += 1
            if state.passive_stacks >= 5:
                state.passive_stacks = 0
        2:
            if is_kill:
                for i in range(4):
                    state.cooldowns[i] = 0
        3:
            pass
        4:
            state.passive_stacks += 1
            if state.passive_stacks >= 100:
                state.passive_stacks = 0