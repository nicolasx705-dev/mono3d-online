extends Node3D

## =============================================================================
## MAP CONTROLLER - Flat arena with characters only (simplified for testing)
## -----------------------------------------------------------------------------

var game_state
var network
var map_data
var hero_data_lib

@onready var heroes_node = $Heroes
@onready var camera_rig = $CameraRig
@onready var camera_pivot = $CameraRig/CameraPivot
@onready var camera = $CameraRig/CameraPivot/Camera3D

var local_hero
var hero_instances: Dictionary = {}

var camera_mode: String = "locked"
var free_camera_pos: Vector3 = Vector3(0, 20, 20)
var free_camera_rot: Vector2 = Vector2(-0.8, 0)
var _last_mouse_rel: Vector2 = Vector2(0, 0)


func _ready():
	game_state = get_node("/root/GameState")
	network = get_node("/root/NetworkManager")
	var dm = DataManager
	map_data = dm.get_map_data()
	hero_data_lib = dm.get_all_hero_data()

	_setup_flat_arena()
	_setup_camera()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Connect signals
	_connect_signals()


func _connect_signals():
	if network.has_signal("peer_connected"):
		network.peer_connected.connect(_on_peer_connected)
	if network.has_signal("peer_disconnected"):
		network.peer_disconnected.connect(_on_peer_disconnected)
	if network.has_signal("game_started"):
		network.game_started.connect(_on_game_started)
	if network.has_signal("game_ended"):
		network.game_ended.connect(_on_game_ended)
	if network.has_signal("state_received"):
		network.state_received.connect(_on_state_received)
	if network.has_signal("player_joined"):
		network.player_joined.connect(_on_player_joined)
	if network.has_signal("player_left"):
		network.player_left.connect(_on_player_left)

	game_state.hero_spawned.connect(_on_hero_spawned)
	game_state.hero_died.connect(_on_hero_died)
	game_state.hero_respawned.connect(_on_hero_respawned)
	game_state.minion_spawned.connect(_on_minion_spawned)
	game_state.minion_died.connect(_on_minion_died)
	game_state.tower_damaged.connect(_on_tower_damaged)
	game_state.tower_destroyed.connect(_on_tower_destroyed)
	game_state.nexus_damaged.connect(_on_nexus_damaged)
	game_state.game_over.connect(_on_game_over)


func _setup_flat_arena():
	# Ground collision
	var ground = get_node_or_null("Ground")
	if ground:
		var col_shape = ground.get_node_or_null("CollisionShape3D")
		if col_shape and not col_shape.shape:
			col_shape.shape = BoxShape3D.new()
			col_shape.shape.size = Vector3(200, 0.1, 200)

	# Ground mesh
	var ground_mesh = ground.get_node_or_null("MeshInstance3D")
	if ground_mesh and not ground_mesh.mesh:
		ground_mesh.mesh = PlaneMesh.new()
		ground_mesh.mesh.size = Vector2(200, 200)
		ground_mesh.mesh.subdivide_width = 50
		ground_mesh.mesh.subdivide_depth = 50
		ground_mesh.mesh.orientation = 1
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.15, 0.2, 0.12, 1)
		ground_mesh.material_override = mat

	# Environment & lights
	if OS.get_name() != "headless":
		var env = WorldEnvironment.new()
		env.environment = load("res://assets/environments/main.tres")
		add_child(env)

		var sky_light = DirectionalLight3D.new()
		sky_light.position = Vector3(0, 30, -20)
		sky_light.rotation = Vector3(-0.8, 0.3, 0)
		sky_light.light_color = Color(0.6, 0.7, 1.0, 1)
		sky_light.light_energy = 1.2
		sky_light.light_size = 0.5
		add_child(sky_light)


func _setup_camera():
	camera.current = true


func _input(event):
	if event is InputEventMouseMotion:
		_last_mouse_rel = event.relative


func _physics_process(delta: float):
	_handle_input()


func _handle_input():
	if Input.is_action_just_pressed("toggle_camera"):
		camera_mode = "free" if camera_mode == "locked" else "locked"
		if camera_mode == "free":
			free_camera_pos = camera_rig.global_position
			free_camera_rot = Vector2(camera_pivot.rotation.x, camera_pivot.rotation.y)
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if camera_mode == "free":
		_handle_free_camera()

	if Input.is_action_just_pressed("open_menu"):
		get_tree().change_scene_to_file("res://scenes/Menu.tscn")


func _handle_free_camera():
	var speed = 20.0
	var move = Vector3(0,0,0)
	if Input.is_action_pressed("move_up"): move.z -= 1
	if Input.is_action_pressed("move_down"): move.z += 1
	if Input.is_action_pressed("move_left"): move.x -= 1
	if Input.is_action_pressed("move_right"): move.x += 1
	if move.length() > 0:
		move = move.normalized() * speed
		var rot = camera_pivot.rotation.y
		var forward = Vector3(sin(rot), 0, cos(rot))
		var right = Vector3(cos(rot), 0, -sin(rot))
		free_camera_pos += forward * move.z + right * move.x
		camera_rig.global_position = free_camera_pos

	if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
		return
	free_camera_rot.y -= _last_mouse_rel.x * 0.002
	free_camera_rot.x -= _last_mouse_rel.y * 0.002
	free_camera_rot.x = clamp(free_camera_rot.x, -1.5, 0.5)
	camera_pivot.rotation = Vector3(free_camera_rot.x, free_camera_rot.y, 0)
	_last_mouse_rel = Vector2(0, 0)


# =============================================================================
## Network Signal Handlers
# =============================================================================

func _on_peer_connected(peer_id: int):
	print("Peer conectado no mapa: ", peer_id)


func _on_peer_disconnected(peer_id: int):
	var hero_id = network.get_peer_hero(peer_id)
	if hero_id and hero_instances.has(hero_id):
		hero_instances[hero_id].queue_free()
		hero_instances.erase(hero_id)


func _on_game_started(is_host: bool):
	print("Jogo iniciado! Host: ", is_host)
	if is_host:
		game_state.start_game()


func _on_game_ended():
	print("Jogo finalizado")
	for h in hero_instances.values():
		h.queue_free()
	hero_instances.clear()


func _on_state_received(state: Dictionary):
	for hero_id in state.heroes:
		var hdata = state.heroes[hero_id]
		if hero_instances.has(hero_id):
			var hero = hero_instances[hero_id]
			if not hero.is_local_player:
				hero.update_from_server(hdata)


func _on_player_joined(peer_id: int, hero_id: int, name: String):
	print("Jogador entrou: ", name, " (hero ", hero_id, ")")


func _on_player_left(peer_id: int):
	var hero_id = network.get_peer_hero(peer_id)
	if hero_id and hero_instances.has(hero_id):
		hero_instances[hero_id].queue_free()
		hero_instances.erase(hero_id)


func _on_hero_spawned(hero_id: int, kit_id: int, team: int, pos: Vector2):
	var hero_scene = load("res://scenes/Hero.tscn")
	var hero = hero_scene.instantiate()
	var is_local = (network.is_host and network.local_peer_id == game_state.heroes[hero_id].peer_id) or \
				   (not network.is_host and network.local_peer_id == game_state.heroes[hero_id].peer_id)

	hero.initialize(hero_id, kit_id, team, game_state.heroes[hero_id].name, pos, is_local)
	heroes_node.add_child(hero)
	hero_instances[hero_id] = hero

	if is_local:
		local_hero = hero
		_attach_camera(hero)


func _on_hero_died(hero_id: int, killer_id: int):
	if hero_instances.has(hero_id):
		hero_instances[hero_id].die(killer_id)
		if hero_id == local_hero.hero_id:
			_enter_spectate_mode()


func _on_hero_respawned(hero_id: int):
	if hero_instances.has(hero_id):
		hero_instances[hero_id].respawn()
		if hero_id == local_hero.hero_id:
			_exit_spectate_mode()


func _on_minion_spawned(minion_id: int, team: int, lane: String, pos: Vector2):
	pass  # Not used in flat arena


func _on_minion_died(minion_id: int, killer_id: int):
	pass


func _on_tower_damaged(tower_id: int, damage: float, remaining_hp: float):
	pass


func _on_tower_destroyed(tower_id: int, team: int):
	pass


func _on_nexus_damaged(team: int, damage: float, remaining_hp: float):
	pass


func _on_game_over(winner_team: int):
	print("Fim de jogo! Vencedor: Time ", winner_team)


func _attach_camera(hero):
	camera_rig.global_position = hero.global_position
	camera_pivot.global_position = hero.global_position + Vector3(0, 1.5, 0)


func _enter_spectate_mode():
	camera_mode = "spectate"
	_find_spectate_target()


func _exit_spectate_mode():
	camera_mode = "locked"
	if local_hero:
		_attach_camera(local_hero)


func _find_spectate_target():
	var best = -1
	var best_dist = 1e9
	for hid in hero_instances:
		var hero = hero_instances[hid]
		if hero.team == local_hero.team and hero != local_hero and not hero.dead:
			var d = local_hero.global_position.distance_to(hero.global_position)
			if d < best_dist:
				best_dist = d
				best = hid
	if best != -1:
		camera_rig.global_position = hero_instances[best].global_position


# RPCs for visual effects
@rpc("any_peer", "reliable")
func rpc_show_projectile(proj_type: String, start: Vector3, dir: Vector3, data: Dictionary):
	var proj_scene = load("res://scenes/Projectile.tscn")
	var proj = proj_scene.instantiate()
	proj.initialize(proj_type, start, dir, data)
	add_child(proj)


@rpc("any_peer", "reliable")
func rpc_show_aoe(center: Vector3, radius: float, damage: float, duration: float, color: Color, extra: Dictionary):
	var aoe_scene = load("res://scenes/AoEEffect.tscn")
	var aoe = aoe_scene.instantiate()
	aoe.initialize(center, radius, damage, duration, color, extra)
	add_child(aoe)


@rpc("any_peer", "reliable")
func rpc_show_shield(target_id: int, radius: float, duration: float):
	if hero_instances.has(target_id):
		hero_instances[target_id].show_shield(radius, duration)
