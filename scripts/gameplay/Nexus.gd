extends CharacterBody3D

## =============================================================================
## NEXUS - Visual representation only (Client)
## Server logic is in GameState
## -----------------------------------------------------------------------------

@export var team: int = 1
var max_hp: float = 5000
var current_hp: float = 5000

var _pending_data: Dictionary

@onready var mesh_root = $Mesh
@onready var health_bar = $HealthBar
@onready var hp_bar = $HealthBar/BarBg/Bar


func initialize(team_: int, data: Dictionary):
    # Store data for deferred init
    _pending_data = data
    if is_inside_tree():
        _do_initialize(data)
    else:
        call_deferred("_do_initialize")


func _do_initialize(data = null):
    if data:
        _pending_data = data
    data = _pending_data

    team = data.team
    max_hp = data.max_hp
    current_hp = data.hp
    global_position = Vector3(data.pos.x, 4.0, data.pos.y)

    var model_path = "res://assets/models/nexus_team" + str(team) + ".glb"
    if not ResourceLoader.exists(model_path):
        model_path = "res://assets/models/nexus.glb"
    if ResourceLoader.exists(model_path):
        var scene = ResourceLoader.load(model_path)
        if scene:
            var instance = scene.instantiate()
            mesh_root.add_child(instance)

    var dm = DataManager
    var map_data = dm.get_map_data()
    var color = map_data.team1_color if team == 1 else map_data.team2_color
    for child in mesh_root.get_children():
        if child is MeshInstance3D:
            var mat = child.mesh.surface_get_material(0)
            if mat and mat is StandardMaterial3D:
                mat.albedo_color = color

    _update_hp_bar()


func _physics_process(delta: float):
    pass  # Server handles logic


func update_from_server(state: Dictionary):
    current_hp = state.hp
    max_hp = state.max_hp
    _update_hp_bar()


func take_damage(damage: float, remaining_hp: float):
    current_hp = remaining_hp
    _update_hp_bar()
    _flash(Color(1, 0.2, 0.6))


func _update_hp_bar():
    if hp_bar:
        hp_bar.value = current_hp / max_hp if max_hp > 0 else 0


func _flash(color: Color):
    for child in mesh_root.get_children():
        if child is MeshInstance3D:
            var mat = child.mesh.surface_get_material(0)
            if mat and mat is StandardMaterial3D:
                var orig = mat.albedo_color
                mat.albedo_color = color
                await get_tree().create_timer(0.15).timeout
                mat.albedo_color = orig