extends Node

## =============================================================================
## GAME STATE - Estado Autoritativo do Jogo (roda no Host)
## -----------------------------------------------------------------------------

signal hero_spawned(hero_id: int, kit_id: int, team: int, pos: Vector2)
signal hero_died(hero_id: int, killer_id: int)
signal hero_respawned(hero_id: int)
signal minion_spawned(minion_id: int, team: int, lane: String, pos: Vector2)
signal minion_died(minion_id: int, killer_id: int)
signal tower_damaged(tower_id: int, damage: float, remaining_hp: float)
signal tower_destroyed(tower_id: int, team: int)
signal nexus_damaged(team: int, damage: float, remaining_hp: float)
signal game_over(winner_team: int)
signal xp_gained(hero_id: int, amount: int)
signal gold_gained(hero_id: int, amount: int)

@export_group("Config")
@export var max_level: int = 18
@export var respawn_time_base: float = 15.0
@export var respawn_time_per_level: float = 1.5
@export var gold_per_minion: int = 20
@export var xp_per_minion: int = 30
@export var xp_per_hero_kill: int = 150
@export var gold_per_hero_kill: int = 300

## -----------------------------------------------------------------------------
## Estado Interno
## -----------------------------------------------------------------------------
var current_tick: int = 0
var game_phase: String = "waiting"
var winner_team: int = 0

var heroes: Dictionary = {}
var minions: Dictionary = {}
var towers: Dictionary = {}
var nexus: Dictionary = {}
var projectiles: Dictionary = {}
var aoe_effects: Dictionary = {}
var shields: Dictionary = {}

var next_hero_id: int = 1
var next_minion_id: int = 1
var next_projectile_id: int = 1
var next_aoe_id: int = 1
var next_shield_id: int = 1

var wave_timer: float = 0.0
var wave_number: int = 0

var map_data
var hero_data_lib
var ability_sys
var network


## -----------------------------------------------------------------------------
## Inicialização
## -----------------------------------------------------------------------------
func _ready():
    var dm = DataManager
    map_data = dm.get_map_data()
    hero_data_lib = dm.get_all_hero_data()
    ability_sys = AbilitySystem
    network = NetworkManager

    _init_towers()
    _init_nexus()


func _init_towers():
    var tower_hp = 2500
    var tower_damage = 160
    var tower_range = 7.0
    var tid = 0
    for pos in map_data.towers_team1:
        tid += 1
        towers[tid] = {
            "id": tid, "team": 1, "pos": pos, "hp": tower_hp, "max_hp": tower_hp,
            "damage": tower_damage, "range": tower_range, "alive": true, "target": -1
        }
    for pos in map_data.towers_team2:
        tid += 1
        towers[tid] = {
            "id": tid, "team": 2, "pos": pos, "hp": tower_hp, "max_hp": tower_hp,
            "damage": tower_damage, "range": tower_range, "alive": true, "target": -1
        }


func _init_nexus():
    nexus[1] = {
        "team": 1, "pos": map_data.nexus_team1, "hp": map_data.nexus_hp,
        "max_hp": map_data.nexus_hp, "alive": true
    }
    nexus[2] = {
        "team": 2, "pos": map_data.nexus_team2, "hp": map_data.nexus_hp,
        "max_hp": map_data.nexus_hp, "alive": true
    }


## -----------------------------------------------------------------------------
## API Pública (Host Only)
## -----------------------------------------------------------------------------
func start_game():
    game_phase = "playing"
    wave_timer = map_data.minion_spawn_interval
    wave_number = 0
    current_tick = 0
    print("Jogo iniciado!")


func add_player(peer_id: int, hero_kit: int, name: String) -> int:
    var hero_id = next_hero_id
    next_hero_id += 1

    var team = 1 if peer_id % 2 == 1 else 2
    var spawn_pos = map_data.get_spawn_points(team)[0]

    var hdata = hero_data_lib[hero_kit]
    var max_hp = hdata.get_max_hp(1)
    var max_mana = hdata.get_max_mana(1)

    heroes[hero_id] = {
        "id": hero_id, "peer_id": peer_id, "kit_id": hero_kit, "team": team,
        "name": name, "pos": spawn_pos, "vel": Vector2(0,0),
        "hp": max_hp, "max_hp": max_hp,
        "mana": max_mana, "max_mana": max_mana,
        "level": 1, "xp": 0, "gold": 500,
        "cooldowns": [0,0,0,0], "ranks": [1,1,1,0],
        "alive": true, "respawn_timer": 0.0,
        "facing": Vector2(1,0) if team == 1 else Vector2(-1,0),
        "attack_timer": 0.0, "passive_stacks": 0,
        "jaj_mode": 0, "teteu_cd": 0, "teteu_active": false
    }

    ability_sys.register_hero(hero_id, hero_kit, hdata)
    hero_spawned.emit(hero_id, hero_kit, team, spawn_pos)
    network.peer_heroes[peer_id] = hero_id

    print(name, " (peer ", peer_id, ") spawnou como ", hdata.nome, " id ", hero_id, " time ", team)
    return hero_id


func remove_player(peer_id: int):
    var hero_id = network.peer_heroes.get(peer_id)
    if hero_id and heroes.has(hero_id):
        heroes[hero_id].alive = false
        heroes.erase(hero_id)
        ability_sys.unregister_hero(hero_id)
        network.peer_heroes.erase(peer_id)


## -----------------------------------------------------------------------------
## Game Loop (Physics Process - 60Hz no Host)
## -----------------------------------------------------------------------------
func _physics_process(delta: float):
    if game_phase != "playing":
        return

    current_tick += 1

    _update_heroes(delta)
    _update_minions(delta)
    _update_towers(delta)
    _update_projectiles(delta)
    _update_aoe_shields(delta)
    _update_waves(delta)
    _check_victory()
    ability_sys.update_cooldowns(delta)


func _update_heroes(delta: float):
    for hero_id in heroes:
        var h = heroes[hero_id]
        if not h.alive:
            h.respawn_timer -= delta
            if h.respawn_timer <= 0:
                _respawn_hero(hero_id)
            continue

        var hdata = hero_data_lib[h.kit_id]
        h.hp = min(h.max_hp, h.hp + hdata.regen_hp * delta)
        h.mana = min(h.max_mana, h.mana + hdata.regen_mana * delta)

        if h.attack_timer > 0:
            h.attack_timer -= delta


func _respawn_hero(hero_id: int):
    var h = heroes[hero_id]
    var hdata = hero_data_lib[h.kit_id]
    var spawn_pos = map_data.get_spawn_points(h.team)[0]
    h.pos = spawn_pos
    h.hp = h.max_hp
    h.mana = h.max_mana
    h.alive = true
    h.respawn_timer = 0
    h.cooldowns = [0,0,0,0]
    hero_respawned.emit(hero_id)


func _update_minions(delta: float):
    var to_remove = []
    for mid in minions:
        var m = minions[mid]
        if m.hp <= 0:
            to_remove.append(mid)
            continue

        var lane_points = map_data.get_lane_points(m.lane)
        if m.path_index < lane_points.size():
            var target = lane_points[m.path_index]
            var dir = (target - m.pos).normalized()
            var speed = map_data.minion_speed * delta
            m.pos += dir * speed
            if m.pos.distance_to(target) < 0.5:
                m.path_index += 1

    for mid in to_remove:
        minions.erase(mid)


func _update_towers(delta: float):
    for tid in towers:
        var t = towers[tid]
        if not t.alive:
            continue

        var best_target = -1
        var best_dist = t.range

        for hid in heroes:
            var h = heroes[hid]
            if h.team != t.team and h.alive:
                var d = h.pos.distance_to(t.pos)
                if d < best_dist:
                    best_dist = d
                    best_target = hid

        for mid in minions:
            var m = minions[mid]
            if m.team != t.team:
                var d = m.pos.distance_to(t.pos)
                if d < best_dist:
                    best_dist = d
                    best_target = mid

        if best_target != -1:
            t.target = best_target
        else:
            t.target = -1


func _update_projectiles(delta: float):
    var to_remove = []
    for pid in projectiles:
        var p = projectiles[pid]
        p.lifetime -= delta
        if p.lifetime <= 0:
            to_remove.append(pid)
            continue
        p.pos += p.dir * p.speed * delta

        for hid in heroes:
            var h = heroes[hid]
            if h.team == get_owner_team(p.owner) or not h.alive:
                continue
            if p.pos.distance_to(h.pos) < p.radius + 0.5:
                _apply_damage(hid, p.damage, p.owner, p.data)
                if not p.data.get("pierce", false):
                    to_remove.append(pid)
                break

    for pid in to_remove:
        projectiles.erase(pid)


func _update_aoe_shields(delta: float):
    var current_t = current_tick / 60.0
    var to_remove = []

    for aid in aoe_effects:
        var a = aoe_effects[aid]
        var elapsed = current_t - a.tick_created / 60.0
        if elapsed >= a.duration:
            to_remove.append(aid)
        else:
            var progress = elapsed / a.duration
            var cur_radius = a.radius * progress
            for hid in heroes:
                var h = heroes[hid]
                if h.team == get_owner_team(a.owner) or not h.alive:
                    continue
                if h.pos.distance_to(a.center) < cur_radius:
                    _apply_damage(hid, a.damage * delta * 2, a.owner, a.extra)
    for aid in to_remove:
        aoe_effects.erase(aid)

    to_remove.clear()
    for sid in shields:
        var s = shields[sid]
        var elapsed = current_t - s.tick_created / 60.0
        if elapsed >= s.duration:
            to_remove.append(sid)
    for sid in to_remove:
        shields.erase(sid)


func _update_waves(delta: float):
    wave_timer -= delta
    if wave_timer <= 0:
        _spawn_wave()
        wave_timer = map_data.minion_spawn_interval
        wave_number += 1


func _spawn_wave():
    for team in [1, 2]:
        for lane in ["top", "mid", "bot"]:
            var lane_points = map_data.get_lane_points(lane)
            var spawn_pos = lane_points[0] if team == 1 else lane_points[-1]

            for i in range(3):
                _spawn_minion(team, lane, spawn_pos, "melee", i * 0.5)
            for i in range(2):
                _spawn_minion(team, lane, spawn_pos, "ranged", 1.5 + i * 0.5)


func _spawn_minion(team: int, lane: String, base_pos: Vector2, type: String, offset: float):
    var mid = next_minion_id
    next_minion_id += 1
    var lane_points = map_data.get_lane_points(lane)
    var start_idx = 0 if team == 1 else lane_points.size() - 1

    var hp = map_data.minion_melee_hp if type == "melee" else map_data.minion_ranged_hp
    var dmg = map_data.minion_melee_damage if type == "melee" else map_data.minion_ranged_damage

    minions[mid] = {
        "id": mid, "team": team, "type": type, "lane": lane,
        "pos": base_pos + Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)),
        "hp": hp, "max_hp": hp, "damage": dmg,
        "path_index": start_idx, "target": -1, "attack_timer": 0.0
    }
    minion_spawned.emit(mid, team, lane, minions[mid].pos)
    network.rpc_minion_spawned(mid, team, lane, minions[mid].pos)


func _check_victory():
    if not nexus[1].alive:
        _end_game(2)
    elif not nexus[2].alive:
        _end_game(1)


func _end_game(winner: int):
    game_phase = "game_over"
    winner_team = winner
    game_over.emit(winner)
    network.rpc_game_over(winner)
    print("Fim de jogo! Time ", winner, " venceu!")


## -----------------------------------------------------------------------------
## Combate / Habilidades
## -----------------------------------------------------------------------------
func _apply_damage(target_id: int, damage: float, source_id: int, extra: Dictionary):
    var target = heroes.get(target_id)
    if not target or not target.alive:
        return

    for sid in shields:
        var s = shields[sid]
        if s.target == target_id:
            return

    target.hp -= damage
    if target.hp <= 0:
        target.hp = 0
        _kill_hero(target_id, source_id)
    else:
        network.rpc_hero_damaged(target_id, damage, Vector2(0,0), source_id)


func _kill_hero(victim_id: int, killer_id: int):
    var victim = heroes[victim_id]
    victim.alive = false
    victim.respawn_timer = respawn_time_base + respawn_time_per_level * victim.level
    hero_died.emit(victim_id, killer_id)
    network.rpc_hero_died(victim_id, killer_id)

    if killer_id != -1 and heroes.has(killer_id):
        var killer = heroes[killer_id]
        killer.xp += xp_per_hero_kill
        killer.gold += gold_per_hero_kill
        _check_level_up(killer_id)
        xp_gained.emit(killer_id, xp_per_hero_kill)
        gold_gained.emit(killer_id, gold_per_hero_kill)


func _check_level_up(hero_id: int):
    var h = heroes[hero_id]
    var hdata = hero_data_lib[h.kit_id]
    var xp_needed = h.level * 100
    while h.xp >= xp_needed and h.level < max_level:
        h.xp -= xp_needed
        h.level += 1
        h.max_hp = hdata.get_max_hp(h.level)
        h.max_mana = hdata.get_max_mana(h.level)
        h.hp = h.max_hp
        h.mana = h.max_mana
        if h.level == 6 and h.ranks[3] == 0:
            h.ranks[3] = 1
        xp_needed = h.level * 100


## -----------------------------------------------------------------------------
## RPC Handlers (chamados pelo NetworkManager)
## -----------------------------------------------------------------------------
func handle_hero_input(hero_id: int, input_data: Dictionary):
    var h = heroes.get(hero_id)
    if not h or not h.alive:
        return

    var move = input_data.get("move", Vector2(0,0))
    if move.length() > 0:
        move = move.normalized()
        var hdata = hero_data_lib[h.kit_id]
        h.pos += move * hdata.velocidade * (1.0/60.0)
        h.facing = move

        if not map_data.is_walkable(h.pos.x, h.pos.y):
            h.pos -= move * hdata.velocidade * (1.0/60.0)

    var skills = input_data.get("skills", [])
    for i in range(skills.size()):
        if skills[i]:
            var target = input_data.get("mouse_pos", Vector2(0,0))
            ability_sys.try_use_skill(hero_id, i, target, hero_data_lib[h.kit_id], h.mana, h.level)

    if input_data.get("basic_attack", false) and h.attack_timer <= 0:
        _try_basic_attack(hero_id)
        var hdata = hero_data_lib[h.kit_id]
        h.attack_timer = hdata.intervalo_ataque

    if input_data.get("drink_toggle", false) and h.kit_id == 3:
        h.jaj_mode = 1 - h.jaj_mode
        shields[next_shield_id] = {"target": hero_id, "radius": 2.5, "duration": 2.0, "tick_created": current_tick}
        next_shield_id += 1
        network.rpc_shield_created(hero_id, 2.5, 2.0)

    if input_data.get("secret_t", false) and h.kit_id == 1:
        _try_teteu(hero_id)


func _try_basic_attack(hero_id: int):
    var h = heroes[hero_id]
    var hdata = hero_data_lib[h.kit_id]
    var range = hdata.alcance_basico
    var damage = hdata.get_basic_damage(h.level)

    var best_target = -1
    var best_dist = range

    for tid in heroes:
        var t = heroes[tid]
        if t.team != h.team and t.alive:
            var d = h.pos.distance_to(t.pos)
            if d < best_dist:
                best_dist = d
                best_target = tid

    for mid in minions:
        var m = minions[mid]
        if m.team != h.team:
            var d = m.pos.distance_to(h.pos)
            if d < best_dist:
                best_dist = d
                best_target = mid

    if best_target != -1:
        if heroes.has(best_target):
            _apply_damage(best_target, damage, hero_id, {})
            ability_sys.on_basic_attack(hero_id, false)
        else:
            minions[best_target].hp -= damage
            if minions[best_target].hp <= 0:
                _kill_minion(best_target, hero_id)
            ability_sys.on_basic_attack(hero_id, false)


func _kill_minion(minion_id: int, killer_id: int):
    var m = minions[minion_id]
    minion_died.emit(minion_id, killer_id)
    if heroes.has(killer_id):
        var h = heroes[killer_id]
        h.xp += xp_per_minion
        h.gold += gold_per_minion
        _check_level_up(killer_id)
        xp_gained.emit(killer_id, xp_per_minion)
        gold_gained.emit(killer_id, gold_per_minion)
    minions.erase(minion_id)


func _try_teteu(mono_id: int):
    var mono = heroes.get(mono_id)
    if not mono or mono.kit_id != 1 or mono.teteu_cd > 0 or mono.teteu_active:
        return

    var best_masq = -1
    var best_dist = 9.0
    for hid in heroes:
        var h = heroes[hid]
        if h.kit_id == 4 and h.alive and h.id != mono_id:
            var d = mono.pos.distance_to(h.pos)
            if d < best_dist:
                best_dist = d
                best_masq = hid

    if best_masq != -1:
        ability_sys.try_teteu(mono_id, best_masq, hero_data_lib[1], current_tick / 60.0)


## -----------------------------------------------------------------------------
## Network State Serialization
## -----------------------------------------------------------------------------
func get_network_state() -> Dictionary:
    var state = {
        "tick": current_tick,
        "phase": game_phase,
        "heroes": {},
        "minions": {},
        "towers": {},
        "nexus": {},
        "projectiles": {},
        "aoe": {},
        "shields": {}
    }

    for hid in heroes:
        var h = heroes[hid]
        state.heroes[hid] = {
            "id": hid, "kit": h.kit_id, "team": h.team,
            "pos": h.pos, "hp": h.hp, "max_hp": h.max_hp,
            "mana": h.mana, "max_mana": h.max_mana,
            "level": h.level, "alive": h.alive,
            "cooldowns": h.cooldowns, "ranks": h.ranks,
            "facing": h.facing, "jaj_mode": h.jaj_mode,
            "teteu_active": h.teteu_active, "teteu_role": h.teteu_role
        }

    for mid in minions:
        var m = minions[mid]
        state.minions[mid] = {
            "id": mid, "team": m.team, "type": m.type,
            "pos": m.pos, "hp": m.hp, "max_hp": m.max_hp
        }

    for tid in towers:
        var t = towers[tid]
        if t.alive:
            state.towers[tid] = {
                "id": tid, "team": t.team, "pos": t.pos,
                "hp": t.hp, "max_hp": t.max_hp
            }

    for team in nexus:
        var n = nexus[team]
        if n.alive:
            state.nexus[team] = {"hp": n.hp, "max_hp": n.max_hp}

    for pid in projectiles:
        var p = projectiles[pid]
        state.projectiles[pid] = {
            "id": pid, "owner": p.owner, "type": p.type,
            "pos": p.pos, "dir": p.dir
        }

    return state


## -----------------------------------------------------------------------------
## Helpers
## -----------------------------------------------------------------------------
func get_owner_team(owner_id: int) -> int:
    var h = heroes.get(owner_id)
    return h.team if h else 0


func get_hero(hero_id: int) -> Dictionary:
    return heroes.get(hero_id, {})