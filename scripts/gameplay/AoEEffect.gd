extends Node3D

## =============================================================================
## AOE EFFECT - Visual only (Client)
## Server handles damage in GameState
## -----------------------------------------------------------------------------

var center: Vector3 = Vector3.ZERO
var max_radius: float = 4.0
var damage: float = 30.0
var duration: float = 0.5
var color: Color = Color(1, 1, 1)
var extra: Dictionary = {}
var start_time: float = 0.0

@onready var ring = $Ring
@onready var particles = $Particles


func initialize(c: Vector3, radius: float, dmg: float, dur: float, clr: Color, extra_data: Dictionary):
    center = c
    max_radius = radius
    damage = dmg
    duration = dur
    color = clr
    extra = extra_data
    start_time = Time.get_ticks_msec() / 1000.0
    global_position = center

    _setup_visual()


func _setup_visual():
    if ring:
        var mat = ring.material_override.duplicate()
        if mat and mat is StandardMaterial3D:
            mat.albedo_color = color
            mat.emission_enabled = true
            mat.emission_color = color
            mat.emission_energy = 1.0
            ring.material_override = mat
        # Use CylinderMesh as ring (thin cylinder)
        var cylinder = CylinderMesh.new()
        cylinder.height = 0.02
        cylinder.top_radius = max_radius
        cylinder.bottom_radius = max_radius
        ring.mesh = cylinder

    if particles:
        particles.color = color
        var grad = Gradient.new()
        grad.set_color(0, color)
        grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
        particles.color_ramp = grad


func _process(delta: float):
    var elapsed = Time.get_ticks_msec() / 1000.0 - start_time
    var progress = elapsed / duration

    if progress >= 1.0:
        queue_free()
        return

    if ring:
        var mat = ring.material_override
        if mat and mat is StandardMaterial3D:
            var cur_radius = max_radius * progress
            var inner_radius = cur_radius - max_radius * 0.15
            # CylinderMesh uses top_radius and bottom_radius
            ring.mesh.top_radius = cur_radius
            ring.mesh.bottom_radius = cur_radius
            # Create ring effect by scaling a thin cylinder
            ring.scale = Vector3(cur_radius / max_radius, 1.0, cur_radius / max_radius)
            var alpha = (1.0 - progress) * 0.8
            mat.albedo_color = Color(color.r, color.g, color.b, alpha)
            mat.emission_color = Color(color.r, color.g, color.b, alpha)