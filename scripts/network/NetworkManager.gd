extends Node

## =============================================================================
## NETWORK MANAGER - Multiplayer Listen Server (ENet/WebRTC)
## -----------------------------------------------------------------------------

signal server_created(port: int)
signal server_failed(error: String)
signal client_connected(peer_id: int)
signal client_disconnected(peer_id: int)
signal connection_failed(error: String)
signal game_started(is_host: bool)
signal game_ended
signal player_joined(peer_id: int, hero_id: int, name: String)
signal player_left(peer_id: int)
signal state_received(state: Dictionary)

@export_group("Config")
@export var server_port: int = 7777
@export var max_players: int = 10
@export var tick_rate: int = 20
@export var use_web_rtc: bool = true

var is_host: bool = false
var is_connected_to_server: bool = false
var local_peer_id: int = 1
var peer_names: Dictionary = {}
var peer_heroes: Dictionary = {}
var pending_players: Dictionary = {}

var _tick_timer: float = 0.0
var _game_state_ref = null


func _ready():
	_game_state_ref = get_node("/root/GameState")
	game_started.connect(_on_game_started)

	# Skip menu if running test scene directly (Map.tscn)
	var current = get_tree().current_scene
	if current and str(current.get_path()).contains("Map.tscn"):
		return
	# Menu antigo desativado: o protótipo usa scenes/Proto.tscn
	return


func _show_menu():
	var menu_scene = load("res://scenes/Menu.tscn")
	if menu_scene:
		var menu = menu_scene.instantiate()
		get_tree().root.call_deferred("add_child", menu)


func _on_game_started(_is_host: bool):
	# Remove menu
	for child in get_tree().root.get_children():
		if child.name == "Menu":
			child.queue_free()

	# Load map
	var map_scene = load("res://scenes/Map.tscn")
	if map_scene:
		var map = map_scene.instantiate()
		# Use call_deferred only if not in headless
		if OS.get_name() == "headless":
			get_tree().root.add_child(map)
		else:
			get_tree().root.call_deferred("add_child", map)


## -----------------------------------------------------------------------------
## Host (Listen Server)
## -----------------------------------------------------------------------------
func host_game(player_name: String = "Host") -> void:
	if is_connected_to_server:
		return

	var peer: MultiplayerPeer
	if use_web_rtc and OS.has_feature("web"):
		peer = WebRTCMultiplayerPeer.new()
		push_error("WebRTC signaling não implementado - use ENet local")
		return
	else:
		peer = ENetMultiplayerPeer.new()
		var err = peer.create_server(server_port, max_players)
		if err != OK:
			server_failed.emit("Falha ao criar servidor: " + str(err))
			return

	multiplayer.multiplayer_peer = peer
	is_host = true
	is_connected_to_server = true
	local_peer_id = 1
	peer_names[1] = player_name
	server_created.emit(server_port)

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	print("Servidor criado na porta ", server_port)
	game_started.emit(true)


## -----------------------------------------------------------------------------
## Client
## -----------------------------------------------------------------------------
func join_game(host_ip: String, player_name: String = "Player") -> void:
	if is_connected_to_server:
		return

	var peer: MultiplayerPeer
	if use_web_rtc and OS.has_feature("web"):
		peer = WebRTCMultiplayerPeer.new()
		push_error("WebRTC não implementado - use ENet")
		return
	else:
		peer = ENetMultiplayerPeer.new()
		peer.create_client(host_ip, server_port)

	multiplayer.multiplayer_peer = peer
	is_host = false
	is_connected_to_server = true
	peer_names[1] = player_name

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	print("Conectando a ", host_ip, ":", server_port)


## -----------------------------------------------------------------------------
## Desconectar
## -----------------------------------------------------------------------------
func disconnect_all() -> void:
	if not is_connected_to_server:
		return

	if is_host:
		for peer_id in multiplayer.get_peers():
			if peer_id != 1:
				multiplayer.multiplayer_peer.disconnect_peer(peer_id)

	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	is_connected_to_server = false
	is_host = false
	peer_names.clear()
	peer_heroes.clear()
	pending_players.clear()
	local_peer_id = 1
	game_ended.emit()
	print("Desconectado")


## -----------------------------------------------------------------------------
## Seleção de Herói
## -----------------------------------------------------------------------------
@rpc("any_peer", "reliable", "call_local")
func rpc_select_hero(hero_id: int, player_name: String):
	var sender = multiplayer.get_remote_sender_id()
	if is_host:
		pending_players[sender] = {"hero_id": hero_id, "name": player_name}
		peer_names[sender] = player_name
		rpc_id(sender, "rpc_hero_confirmed", hero_id)
		for pid in multiplayer.get_peers():
			if pid != sender and pid != 1:
				rpc_id(pid, "rpc_player_joined", sender, hero_id, player_name)


@rpc("authority", "reliable")
func rpc_hero_confirmed(hero_id: int):
	pass


@rpc("any_peer", "reliable")
func rpc_player_joined(peer_id: int, hero_id: int, name: String):
	peer_names[peer_id] = name
	peer_heroes[peer_id] = hero_id
	player_joined.emit(peer_id, hero_id, name)


## -----------------------------------------------------------------------------
## Input do Cliente → Host
## -----------------------------------------------------------------------------
@rpc("authority", "unreliable")
func rpc_input(peer_id: int, input_data: Dictionary, tick: int):
	if _game_state_ref:
		_game_state_ref.handle_hero_input(peer_id, input_data)


## -----------------------------------------------------------------------------
## Estado do Jogo (Host → Todos)
## -----------------------------------------------------------------------------
@rpc("authority", "unreliable")
func rpc_game_state(state: Dictionary):
	state_received.emit(state)


## -----------------------------------------------------------------------------
## Eventos de Gameplay
## -----------------------------------------------------------------------------
@rpc("authority", "reliable")
func rpc_hero_damaged(target_id: int, damage: float, knockback: Vector2, source_id: int):
	pass

@rpc("authority", "reliable")
func rpc_hero_healed(target_id: int, amount: float):
	pass

@rpc("authority", "reliable")
func rpc_hero_died(hero_id: int, killer_id: int):
	pass

@rpc("authority", "reliable")
func rpc_hero_respawned(hero_id: int):
	pass

@rpc("authority", "reliable")
func rpc_skill_used(hero_id: int, skill_idx: int, target_pos: Vector2, extra: Dictionary):
	pass

@rpc("authority", "reliable")
func rpc_projectile_spawned(proj_id: int, owner_id: int, proj_type: String, start: Vector2, dir: Vector2, data: Dictionary):
	pass

@rpc("authority", "reliable")
func rpc_aoe_created(center: Vector2, radius: float, damage: float, duration: float, color: Color, owner_id: int, extra: Dictionary):
	pass

@rpc("authority", "reliable")
func rpc_shield_created(target_id: int, radius: float, duration: float):
	pass

@rpc("authority", "reliable")
func rpc_minion_spawned(minion_id: int, team: int, lane: String, pos: Vector2):
	pass

@rpc("authority", "reliable")
func rpc_tower_damaged(tower_id: int, damage: float):
	pass

@rpc("authority", "reliable")
func rpc_tower_destroyed(tower_id: int):
	pass

@rpc("authority", "reliable")
func rpc_nexus_damaged(team: int, damage: float):
	pass

@rpc("authority", "reliable")
func rpc_game_over(winner_team: int):
	pass

@rpc("authority", "reliable")
func rpc_teteu_started(mono_id: int, masqueico_id: int, duration: float):
	pass

@rpc("authority", "reliable")
func rpc_teteu_ended():
	pass

@rpc("authority", "reliable")
func rpc_teteu_popup(player_id: int, mono_id: int, masqueico_id: int, duration: float):
	pass

@rpc("authority", "reliable")
func rpc_teteu_choice(player_id: int, choice: String):
	pass


## -----------------------------------------------------------------------------
## Chat / Ping
## -----------------------------------------------------------------------------
@rpc("any_peer", "reliable")
func rpc_chat_message(sender_id: int, message: String):
	pass

@rpc("authority", "unreliable")
func rpc_ping(client_time: int):
	rpc_id(multiplayer.get_remote_sender_id(), "rpc_pong", client_time, Time.get_ticks_msec())


## -----------------------------------------------------------------------------
## Callbacks Internos
## -----------------------------------------------------------------------------
func _on_peer_connected(peer_id: int):
	print("Peer conectado: ", peer_id)
	client_connected.emit(peer_id)
	if is_host:
		for pid in peer_names:
			if pid != peer_id:
				rpc_id(peer_id, "rpc_player_joined", pid, peer_heroes.get(pid, 0), peer_names[pid])


func _on_peer_disconnected(peer_id: int):
	print("Peer desconectado: ", peer_id)
	peer_names.erase(peer_id)
	peer_heroes.erase(peer_id)
	pending_players.erase(peer_id)
	client_disconnected.emit(peer_id)
	player_left.emit(peer_id)
	if is_host:
		for pid in multiplayer.get_peers():
			if pid != peer_id:
				rpc_id(pid, "rpc_player_left", peer_id)


func _on_connected_to_server():
	print("Conectado ao servidor!")
	local_peer_id = multiplayer.get_unique_id()
	rpc_id(1, "rpc_select_hero", pending_players.get(local_peer_id, {"hero_id": 1}).hero_id, peer_names.get(local_peer_id, "Player"))


func _on_connection_failed():
	connection_failed.emit("Falha na conexão")
	disconnect_all()


func _on_server_disconnected():
	print("Servidor desconectou")
	disconnect_all()


## -----------------------------------------------------------------------------
## Loop de Tick (Host Only)
## -----------------------------------------------------------------------------
func _physics_process(delta: float):
	if not is_host or not is_connected_to_server:
		return

	_tick_timer += delta
	var tick_interval = 1.0 / tick_rate
	if _tick_timer >= tick_interval:
		_tick_timer = 0.0
		_send_game_state()


func _send_game_state():
	if _game_state_ref:
		var state = _game_state_ref.get_network_state()
		if state:
			state.tick = Engine.get_physics_frames()
			state.timestamp = Time.get_ticks_msec()
			rpc_game_state(state)


## -----------------------------------------------------------------------------
## Helpers
## -----------------------------------------------------------------------------
func get_ping(peer_id: int) -> int:
	return 0

func is_peer_host(peer_id: int) -> bool:
	return peer_id == 1

func get_peer_name(peer_id: int) -> String:
	return peer_names.get(peer_id, "Player_" + str(peer_id))

func get_peer_hero(peer_id: int) -> int:
	return peer_heroes.get(peer_id, 0)

func rpc_start_game(hero_id: int, player_name: String, is_map: bool):
	if is_host and _game_state_ref:
		_game_state_ref.add_player(local_peer_id, hero_id, player_name)
		for pid in multiplayer.get_peers():
			if pid != 1:
				rpc_id(pid, "rpc_start_game_client", hero_id, player_name, is_map)

@rpc("authority", "reliable")
func rpc_start_game_client(hero_id: int, player_name: String, is_map: bool):
	pass


func _on_rpc_player_left(peer_id: int):
	peer_names.erase(peer_id)
	peer_heroes.erase(peer_id)
