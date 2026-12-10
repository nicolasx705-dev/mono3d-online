extends CharacterBody3D

## =============================================================================
## HERO CONTROLLER - Cliente + Servidor
## -----------------------------------------------------------------------------

signal health_changed(current: float, max: float)
signal mana_changed(current: float, max: float)
signal level_up(new_level: int)
signal died(killer_id: int)
signal respawned
signal skill_used(skill_idx: int)
signal basic_attack_performed

@export_group("Config")
@export var hero_id: int = -1
@export var is_local_player: bool = false
@export var prediction_enabled: bool = true

@export_group("Referências")
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var mesh: Node3D = $Mesh
@onready var camera_pivot: Node3D = $CameraPivot
@onready var health_bar: Control = $HealthBar
@onready var skill_icons: HBoxContainer = $SkillIcons

var kit_id: int = 1
var team: int = 1
var hero_name: String = ""
var max_hp: float = 620
var current_hp: float = 620
var max_mana: float = 300
var current_mana: float = 300
var level: int = 1
var xp: int = 0
var gold: int = 500
var skill_ranks: Array[int] = [1,1,1,0]
var skill_cooldowns: Array[float] = [0,0,0,0]
var facing_dir: Vector2 = Vector2(1, 0)
var attack_timer: float = 0.0
var passive_stacks: int = 0
var jaj_mode: int = 0
var teteu_active: bool = false
var teteu_role: String = ""
var dead: bool = false
var respawn_timer: float = 0.0

var pending_inputs: Array[Dictionary] = []
var last_ack_tick: int = 0
var server_pos: Vector3 = Vector3.ZERO
var server_vel: Vector3 = Vector3.ZERO

var game_state
var ability_sys
var network
var map_data
var hero_data

var _pending_init_data: Dictionary


func _ready():
	game_state = GameState
	ability_sys = AbilitySystem
	network = NetworkManager
	var dm = DataManager
	map_data = dm.get_map_data()

	# Defer initialization until in tree
	if _pending_init_data:
		_do_initialize(_pending_init_data)


func initialize(hero_id_: int, kit_id_: int, team_: int, name_: String, pos_: Vector2, is_local: bool):
	_pending_init_data = {
		"hero_id": hero_id_,
		"kit_id": kit_id_,
		"team": team_,
		"name": name_,
		"pos": pos_,
		"is_local": is_local
	}

	if is_inside_tree():
		_do_initialize(_pending_init_data)
	else:
		call_deferred("_do_initialize")


func _do_initialize(data = null):
	if data:
		_pending_init_data = data
	data = _pending_init_data

	hero_id = data.hero_id
	kit_id = data.kit_id
	team = data.team
	hero_name = data.name
	is_local_player = data.is_local

	var dm = DataManager
	var hdata = dm.get_all_hero_data().get(kit_id)
	hero_data = hdata

	max_hp = hdata.get_max_hp(1)
	current_hp = max_hp
	max_mana = hdata.get_max_mana(1)
	current_mana = max_mana
	level = 1
	skill_ranks = [1,1,1,0]
	skill_cooldowns = [0,0,0,0]
	facing_dir = Vector2(1, 0) if team == 1 else Vector2(-1, 0)

	global_position = Vector3(data.pos.x, 1.0, data.pos.y)
	server_pos = global_position

	dead = false
	respawn_timer = 0.0

	_load_model()
	_update_health_bar()
	_update_skill_ui()
	_apply_team_color()

	if is_local_player:
		_setup_camera()


func _load_model():
	if not hero_data:
		return
	var model_path = hero_data.modelo_path
	if ResourceLoader.exists(model_path):
		var scene = ResourceLoader.load(model_path)
		if scene:
			var instance = scene.instantiate()
			mesh.add_child(instance)
			var anim_player = instance.get_node_or_null("AnimationPlayer")
			if anim_player:
				animation_player = anim_player
	else:
		var capsule = MeshInstance3D.new()
		capsule.mesh = CapsuleMesh.new()
		capsule.mesh.height = 2.0
		capsule.mesh.radius = 0.5
		mesh.add_child(capsule)

	# Create collision shape if not in scene
	var collision_shape = get_node_or_null("CollisionShape3D")
	if collision_shape and not collision_shape.shape:
		collision_shape.shape = CapsuleShape3D.new()
		collision_shape.shape.radius = 0.5
		collision_shape.shape.height = 2.0


func _setup_camera():
	pass


func _apply_team_color():
	var dm = DataManager
	var mdata = dm.get_map_data()
	var color = mdata.team1_color if team == 1 else mdata.team2_color
	for child in mesh.get_children():
		if child is MeshInstance3D:
			var mat = child.mesh.surface_get_material(0)
			if mat and mat is StandardMaterial3D:
				mat.albedo_color = color


func _physics_process(delta: float):
	if dead:
		_process_death(delta)
		return

	if is_local_player and network.is_connected:
		_process_local_input(delta)
	elif not is_local_player:
		_interpolate_to_server(delta)

	_update_cooldowns_visual(delta)
	_update_animation(delta)


func _process_local_input(delta: float):
	var input_data = _get_input_dict()

	var move = input_data.get("move", Vector2(0,0))
	if move.length() > 0:
		move = move.normalized()
		facing_dir = move
		velocity = Vector3(move.x, 0, move.y) * hero_data.velocidade
		move_and_slide()
	else:
		velocity = Vector3.ZERO
		move_and_slide()

	var tick = Engine.get_physics_frames()
	input_data["tick"] = tick
	pending_inputs.append(input_data.duplicate(true))
	network.rpc_input(network.local_peer_id, input_data, tick)

	var skills = input_data.get("skills", [])
	for i in range(skills.size()):
		if skills[i]:
			_try_use_skill_local(i, input_data.get("mouse_pos", Vector2(0,0)))

	if input_data.get("basic_attack", false) and attack_timer <= 0:
		_try_basic_attack_local()

	if input_data.get("drink_toggle", false) and kit_id == 3:
		_toggle_jaj_mode()

	if input_data.get("secret_t", false) and kit_id == 1:
		_try_teteu_local()

	if input_data.get("rank_up", false):
		_try_rank_up(0)


func _get_input_dict() -> Dictionary:
	var move = Vector2(0,0)
	if Input.is_action_pressed("move_up"): move.y -= 1
	if Input.is_action_pressed("move_down"): move.y += 1
	if Input.is_action_pressed("move_left"): move.x -= 1
	if Input.is_action_pressed("move_right"): move.x += 1

	var skills = []
	skills.append(Input.is_action_just_pressed("skill_q"))
	skills.append(Input.is_action_just_pressed("skill_w"))
	skills.append(Input.is_action_just_pressed("skill_e"))
	skills.append(Input.is_action_just_pressed("skill_r"))

	return {
		"move": move,
		"skills": skills,
		"basic_attack": Input.is_action_just_pressed("basic_attack"),
		"mouse_pos": _get_mouse_world_pos(),
		"drink_toggle": Input.is_action_just_pressed("drink_toggle"),
		"secret_t": Input.is_action_just_pressed("secret_t"),
		"rank_up": Input.is_action_just_pressed("rank_up"),
		"rank_down": Input.is_action_just_pressed("rank_down"),
	}


func _get_mouse_world_pos() -> Vector2:
	var viewport = get_viewport()
	var camera = viewport.get_camera_3d()
	if not camera:
		return Vector2(0,0)
	var mouse_pos = viewport.get_mouse_position()
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	var result = space_state.intersect_ray(query)
	if result:
		return Vector2(result.position.x, result.position.z)
	return Vector2(0,0)


func _interpolate_to_server(delta: float):
	global_position = global_position.lerp(server_pos, 15.0 * delta)
	var target_rot = atan2(facing_dir.y, facing_dir.x)
	rotation.y = lerp_angle(rotation.y, target_rot, 10.0 * delta)


func _process_death(delta: float):
	respawn_timer -= delta
	if respawn_timer <= 0:
		_respawn()


func _respawn():
	dead = false
	respawn_timer = 0
	current_hp = max_hp
	current_mana = max_mana
	skill_cooldowns = [0,0,0,0]
	var spawn_pos = map_data.get_spawn_points(team)[0]
	global_position = Vector3(spawn_pos.x, 1.0, spawn_pos.y)
	server_pos = global_position
	_update_health_bar()
	respawned.emit()
	if is_local_player:
		pass


func _try_use_skill_local(skill_idx: int, target_pos: Vector2):
	if skill_idx < 0 or skill_idx > 3:
		return
	if skill_ranks[skill_idx] <= 0:
		return
	if skill_cooldowns[skill_idx] > 0:
		return

	var mana_cost = hero_data.get_skill_mana(skill_idx, skill_ranks[skill_idx])
	if current_mana < mana_cost:
		return

	_play_skill_animation(skill_idx)
	skill_used.emit(skill_idx)


func _try_basic_attack_local():
	var hdata = hero_data
	if attack_timer > 0:
		return
	attack_timer = hdata.intervalo_ataque

	animation_player.play("attack")
	basic_attack_performed.emit()

	if kit_id == 1:
		passive_stacks += 1
		if passive_stacks >= 5:
			passive_stacks = 0


func _toggle_jaj_mode():
	jaj_mode = 1 - jaj_mode
	_show_shield_effect(2.5, 2.0)
	_update_skill_ui()


func _try_teteu_local():
	pass


func _try_rank_up(skill_idx: int):
	if skill_idx == 3 and level < 6:
		return
	if skill_ranks[skill_idx] >= (5 if skill_idx < 3 else 3):
		return
	skill_ranks[skill_idx] += 1
	_update_skill_ui()


func _play_skill_animation(skill_idx: int):
	var anim_names = ["skill_q", "skill_w", "skill_e", "skill_r"]
	if animation_player.has_animation(anim_names[skill_idx]):
		animation_player.play(anim_names[skill_idx])


func _show_shield_effect(radius: float, duration: float):
	pass


func update_from_server(state: Dictionary):
	server_pos = Vector3(state.pos.x, 1.0, state.pos.y)
	current_hp = state.hp
	current_mana = state.mana
	level = state.level
	skill_cooldowns = state.cooldowns
	skill_ranks = state.ranks
	dead = not state.alive
	facing_dir = state.facing
	jaj_mode = state.jaj_mode
	teteu_active = state.teteu_active
	teteu_role = state.teteu_role

	if dead and not dead:
		respawn_timer = state.respawn_timer

	_update_health_bar()
	_update_skill_ui()


func take_damage(damage: float, knockback: Vector2, source_id: int):
	if dead:
		return
	current_hp -= damage
	if current_hp <= 0:
		current_hp = 0
		die(source_id)
	_update_health_bar()
	velocity += Vector3(knockback.x, 0, knockback.y)
	move_and_slide()


func die(killer_id: int):
	dead = true
	respawn_timer = 15.0 + 1.5 * level
	died.emit(killer_id)
	animation_player.play("death")


func heal(amount: float):
	current_hp = min(max_hp, current_hp + amount)
	_update_health_bar()


func add_mana(amount: float):
	current_mana = min(max_mana, current_mana + amount)
	mana_changed.emit(current_mana, max_mana)


func add_xp(amount: int):
	xp += amount
	var needed = level * 100
	while xp >= needed and level < 18:
		xp -= needed
		level += 1
		max_hp = hero_data.get_max_hp(level)
		max_mana = hero_data.get_max_mana(level)
		current_hp = max_hp
		current_mana = max_mana
		if level == 6 and skill_ranks[3] == 0:
			skill_ranks[3] = 1
		level_up.emit(level)
		needed = level * 100


func add_gold(amount: int):
	gold += amount


func _update_health_bar():
	if health_bar:
		var bar = health_bar.get_node_or_null("BarBg/Bar")
		if bar:
			bar.value = current_hp / max_hp


func _update_skill_ui():
	if not skill_icons:
		return
	var keys = ["Q", "W", "E", "R"]
	for i in range(4):
		if i < skill_icons.get_child_count():
			var btn = skill_icons.get_child(i)
			if btn and btn is Button:
				btn.text = keys[i]
				var mana_cost = hero_data.get_skill_mana(i, skill_ranks[i])
				btn.tooltip_text = "%s: Rank %d/%d | CD: %.1fs | Mana: %d" % [
					hero_data.skill_names[i], skill_ranks[i],
					5 if i < 3 else 3, skill_cooldowns[i],
					mana_cost
				]
				btn.disabled = skill_cooldowns[i] > 0 or skill_ranks[i] <= 0


func _update_cooldowns_visual(delta: float):
	for i in range(4):
		if skill_cooldowns[i] > 0:
			skill_cooldowns[i] = max(0, skill_cooldowns[i] - delta)
	_update_skill_ui()


func _update_animation(delta: float):
	var speed = velocity.length()
	if speed > 0.5:
		animation_player.play("walk")
	else:
		animation_player.play("idle")

	var target_rot = atan2(facing_dir.y, facing_dir.x)
	mesh.rotation.y = lerp_angle(mesh.rotation.y, target_rot, 10.0 * delta)


@rpc("any_peer", "reliable")
func rpc_show_projectile(proj_type: String, start: Vector3, dir: Vector3, data: Dictionary):
	pass

@rpc("any_peer", "reliable")
func rpc_show_aoe(center: Vector3, radius: float, damage: float, duration: float, color: Color):
	pass

@rpc("any_peer", "reliable")
func rpc_show_shield(target_id: int, radius: float, duration: float):
	if target_id == hero_id:
		_show_shield_effect(radius, duration)

@rpc("any_peer", "reliable")
func rpc_teteu_started(mono_id: int, masqueico_id: int, duration: float):
	if hero_id == mono_id:
		teteu_active = true
		teteu_role = "mono"
	elif hero_id == masqueico_id:
		teteu_active = true
		teteu_role = "masq"

@rpc("any_peer", "reliable")
func rpc_teteu_ended():
	teteu_active = false
	teteu_role = ""

@rpc("any_peer", "reliable")
func rpc_teteu_popup(mono_id: int, masqueico_id: int, duration: float):
	pass
