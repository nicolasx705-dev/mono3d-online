extends CharacterBody3D

## =============================================================================
## TOWER - Visual representation only (Client)
## Server logic is in GameState
## -----------------------------------------------------------------------------

@export var tower_id: int = 0
@export var team: int = 1
var max_hp: float = 2500
var current_hp: float = 2500
var damage: float = 160
var range: float = 7.0

var _pending_data: Dictionary

@onready var mesh_root = $Mesh
@onready var range_indicator = $RangeIndicator
@onready var health_bar = $HealthBar
@onready var hp_bar = $HealthBar/BarBg/Bar


func initialize(tid: int, data: Dictionary):
    tower_id = tid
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
    damage = data.damage
    range = data.range
    global_position = Vector3(data.pos.x, 3.0, data.pos.y)

    # Create collision shape
    var collision_shape = get_node_or_null("CollisionShape3D")
    if collision_shape and not collision_shape.shape:
        collision_shape.shape = CylinderShape3D.new()
        collision_shape.shape.radius = 1.2
        collision_shape.shape.height = 6.0

    var model_path = "res://assets/models/tower_team" + str(team) + ".glb"
    if not ResourceLoader.exists(model_path):
        model_path = "res://assets/models/tower.glb"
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

    # Create range indicator
    if range_indicator:
        range_indicator.mesh = CylinderMesh.new()
        range_indicator.mesh.height = 0.1
        range_indicator.mesh.top_radius = range
        range_indicator.mesh.bottom_radius = range
        var range_mat = StandardMaterial3D.new()
        range_mat.albedo_color = Color(0.8, 0.3, 0.3, 0.15)
        range_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        range_mat.render_priority = 1
        range_indicator.material_override = range_mat
        range_indicator.visible = false
        range_indicator.scale = Vector3(1, 1, 1)

    _update_hp_bar()


func _physics_process(delta: float):
    pass  # Server handles logic, client just shows visuals


func update_from_server(state: Dictionary):
    current_hp = state.hp
    max_hp = state.max_hp
    _update_hp_bar()


func take_damage(damage: float, remaining_hp: float):
    current_hp = remaining_hp
    _update_hp_bar()
    _flash(Color(1, 0.2, 0.2))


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
                await get_tree().create_timer(0.1).timeout
                mat.albedo_color = orig


func destroy():
    queue_free()