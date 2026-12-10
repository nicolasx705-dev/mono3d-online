extends Node

## =============================================================================
## TEST SCRIPT - Auto-spawns Mono + Masqueico in Treino mode
## Attach to any node in Map.tscn and run (F6) to test
## =============================================================================

@export var auto_start: bool = true

var game_state
var map_data
var heroes_node


func _ready():
	if not auto_start:
		return

	await get_tree().process_frame  # Wait one frame

	game_state = get_node("/root/GameState")
	map_data = get_node("/root/DataManager").get_map_data()

	# Get or create Heroes node as child of Map (parent of TestGame)
	var map_node = get_parent()
	heroes_node = map_node.get_node_or_null("Heroes")
	if not heroes_node:
		heroes_node = Node3D.new()
		heroes_node.name = "Heroes"
		map_node.add_child(heroes_node)

	_spawn_test_heroes()


func _spawn_test_heroes():
	var hero_scene = load("res://scenes/Hero.tscn")
	if not hero_scene:
		push_error("Hero.tscn not found!")
		return

	# Mono - Team 1 (Player controlled)
	var mono = hero_scene.instantiate()
	var mono_pos = map_data.get_spawn_points(1)[0]
	mono.initialize(1, 1, 1, "Mono", mono_pos, true)
	heroes_node.add_child(mono)

	# Masqueico - Team 2 (AI/other side)
	var masqueico = hero_scene.instantiate()
	var masq_pos = map_data.get_spawn_points(2)[0]
	masqueico.initialize(2, 4, 2, "Masqueico", masq_pos, false)
	heroes_node.add_child(masqueico)

	# Register with GameState for logic
	game_state.add_player(1, 1, "Mono")
	game_state.add_player(2, 4, "Masqueico")
	game_state.start_game()

	print("=== TEST MODE ACTIVE ===")
	print("Mono (Team 1) - YOU (WASD, Q/W/E/R, LClick)")
	print("Masqueico (Team 2) - Enemy")
	print("F = Jaj toggle (not on these heroes)")
	print("T = Teteu secret (Mono + Masqueico)")
	print("ESC = Back to menu")

	# Setup camera AFTER both heroes are added and in tree
	await get_tree().process_frame
	_setup_camera(mono)


func _setup_camera(mono):
	var map_node = get_parent()
	var camera_rig = map_node.get_node_or_null("CameraRig")
	if not camera_rig:
		push_error("CameraRig not found in Map node!")
		return

	# Position camera rig at character position
	camera_rig.global_position = mono.global_position

	var cam_pivot = camera_rig.get_node_or_null("CameraPivot")
	if cam_pivot:
		# Camera pivot at head height
		cam_pivot.global_position = mono.global_position + Vector3(0, 1.7, 0)

	var camera3d = camera_rig.get_node_or_null("CameraPivot/Camera3D")
	if not camera3d:
		push_error("Camera3D not found in CameraPivot!")
		return

	# Make sure this is the current camera
	camera3d.current = true

	# Position camera behind and above character (local to pivot)
	camera3d.position = Vector3(0, 0, 10)  # 10 units behind
	camera3d.rotation = Vector3(-0.3, 0, 0)  # Slight downward angle

	# Debug: print camera info
	print("=== CAMERA DEBUG ===")
	print("Mono global_pos: ", mono.global_position)
	print("CameraRig global_pos: ", camera_rig.global_position)
	print("CameraPivot global_pos: ", cam_pivot.global_position if cam_pivot else "NULL")
	print("Camera3D global_pos: ", camera3d.global_position)
	print("Camera3D position (local): ", camera3d.position)
	print("Camera3D current: ", camera3d.current)
	print("Viewport camera: ", get_viewport().get_camera_3d())

	# Force camera to look at mono
	camera3d.look_at(mono.global_position + Vector3(0, 1.5, 0), Vector3.UP)
	print("Camera looking at: ", mono.global_position + Vector3(0, 1.5, 0))


func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/Menu.tscn")