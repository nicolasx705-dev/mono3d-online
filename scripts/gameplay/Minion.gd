extends CharacterBody3D

## =============================================================================
## MINION - Visual representation only (Client)
## Server logic is in GameState
## -----------------------------------------------------------------------------

@export var minion_id: int = 0
@export var team: int = 1
@export var type: String = "melee"
@export var lane: String = "mid"

var max_hp: float = 450
var current_hp: float = 450
var damage: float = 35
var attack_range: float = 1.5
var speed: float = 4.5

var _server_pos: Vector3 = Vector3.ZERO
var _target_pos: Vector3 = Vector3.ZERO
var _is_local: bool = false

@onready var mesh_root = $Mesh
@onready var health_bar = $HealthBar
@onready var hp_bar = $HealthBar/BarBg/Bar


func initialize(mid: int, team_: int, lane_: String, pos: Vector2):
    minion_id = mid
    team = team_
    lane = lane_
    global_position = Vector3(pos.x, 0.6, pos.y)
    _server_pos = global_position
    _target_pos = global_position

    var dm = DataManager
    var map_data = dm.get_map_data()
    if type == "melee":
        max_hp = map_data.minion_melee_hp
        damage = map_data.minion_melee_damage
        attack_range = 1.5
    else:
        max_hp = map_data.minion_ranged_hp
        damage = map_data.minion_ranged_damage
        attack_range = 5.0
    current_hp = max_hp

    # Create collision shape
    var collision_shape = get_node_or_null("CollisionShape3D")
    if collision_shape and not collision_shape.shape:
        collision_shape.shape = CapsuleShape3D.new()
        collision_shape.shape.radius = 0.35
        collision_shape.shape.height = 1.2

    var model_name = "minion_" + type + "_team" + str(team)
    var model_path = "res://assets/models/" + model_name + ".glb"
    if not ResourceLoader.exists(model_path):
        model_path = "res://assets/models/minion.glb"
    if ResourceLoader.exists(model_path):
        var scene = ResourceLoader.load(model_path)
        if scene:
            var instance = scene.instantiate()
            mesh_root.add_child(instance)

    var color = map_data.team1_color if team == 1 else map_data.team2_color
    for child in mesh_root.get_children():
        if child is MeshInstance3D:
            var mat = child.mesh.surface_get_material(0)
            if mat and mat is StandardMaterial3D:
                mat.albedo_color = color

    _update_hp_bar()


func _physics_process(delta: float):
    if current_hp <= 0:
        return

    _interpolate_position(delta)


func _interpolate_position(delta: float):
    global_position = global_position.lerp(_server_pos, 15.0 * delta)


func update_from_server(state: Dictionary):
    _server_pos = Vector3(state.pos.x, 0.6, state.pos.y)
    current_hp = state.hp
    max_hp = state.max_hp
    _update_hp_bar()


func take_damage(damage: float, source_id: int):
    current_hp -= damage
    if current_hp <= 0:
        current_hp = 0
        queue_free()
    _update_hp_bar()


func _update_hp_bar():
    if hp_bar:
        hp_bar.value = current_hp / max_hp if max_hp > 0 else 0