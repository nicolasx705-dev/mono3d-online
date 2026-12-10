extends Node3D

## =============================================================================
## PROJECTILE - Visual only (Client)
## Server handles collision in GameState
## -----------------------------------------------------------------------------

var proj_type: String = "basic"
var owner_id: int = -1
var velocity: Vector3 = Vector3.ZERO
var speed: float = 14.4
var damage: float = 15.0
var radius: float = 0.3
var lifetime: float = 3.0
var explosive: bool = false

@onready var mesh = $Mesh
@onready var trail = $Trail


func initialize(type: String, start: Vector3, dir: Vector3, data: Dictionary):
    proj_type = type
    owner_id = data.get("owner", -1)
    damage = data.get("damage", 15.0)
    speed = data.get("speed", 14.4)
    radius = data.get("radius", 0.3)
    lifetime = data.get("lifetime", 3.0)
    explosive = data.get("explosive", false)

    global_position = start
    velocity = dir.normalized() * speed

    _setup_visual(type)


func _setup_visual(type: String):
    var color = Color(1, 1, 0.3)
    var trail_color = Color(1, 1, 0.3)
    var mesh_size = 0.3

    match type:
        "basic":
            color = Color(0.9, 0.9, 0.3)
            trail_color = Color(0.9, 0.9, 0.3, 0.8)
        "explosive":
            color = Color(1, 0.5, 0.1)
            trail_color = Color(1, 0.5, 0.1, 0.8)
            mesh_size = 0.5
        "piercing":
            color = Color(0.5, 0.9, 1)
            trail_color = Color(0.5, 0.9, 1, 0.8)
        "homing":
            color = Color(1, 0.3, 0.8)
            trail_color = Color(1, 0.3, 0.8, 0.8)
        "bounce":
            color = Color(1, 0.8, 0.2)
            trail_color = Color(1, 0.8, 0.2, 0.8)
        "abacaxi":
            color = Color(1, 0.6, 0.1)
            trail_color = Color(1, 0.6, 0.1, 0.8)
            mesh_size = 0.8
        "tower":
            color = Color(0.9, 0.3, 0.3)
            trail_color = Color(0.9, 0.3, 0.3, 0.8)
        "nexus":
            color = Color(0.9, 0.3, 0.9)
            trail_color = Color(0.9, 0.3, 0.9, 0.8)
        "minion":
            color = Color(0.7, 0.7, 0.7)
            trail_color = Color(0.7, 0.7, 0.7, 0.6)
        "dash":
            color = Color(0.6, 0.3, 1.0)
            trail_color = Color(0.6, 0.3, 1.0, 0.8)
        "leap":
            color = Color(1, 0.5, 0.8)
            trail_color = Color(1, 0.5, 0.8, 0.8)

    if mesh:
        mesh.mesh = SphereMesh.new()
        mesh.mesh.radius = mesh_size
        var mat = StandardMaterial3D.new()
        mat.albedo_color = color
        mat.emission_enabled = true
        mat.emission_color = color
        mat.emission_energy = 2.0
        mesh.material_override = mat

    if trail:
        trail.color = trail_color
        var grad = Gradient.new()
        grad.set_color(0, trail_color)
        grad.set_color(1, Color(trail_color.r, trail_color.g, trail_color.b, 0.0))
        trail.color_ramp = grad


func _physics_process(delta: float):
    lifetime -= delta
    if lifetime <= 0:
        _destroy()
        return

    global_position += velocity * delta


func _destroy():
    if explosive:
        _explode()
    queue_free()


func _explode():
    var aoe_scene = load("res://scenes/AoEEffect.tscn")
    if aoe_scene:
        var aoe = aoe_scene.instantiate()
        aoe.initialize(global_position, 3.0, damage * 0.8, 0.5, Color(1, 0.5, 0.1), {})
        get_tree().root.add_child(aoe)