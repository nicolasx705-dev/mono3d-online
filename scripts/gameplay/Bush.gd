extends Node3D

## =============================================================================
## BUSH - Visual only (Client)
## Deterministic generation using class hash method
## -----------------------------------------------------------------------------

var bush_id: int = 0
var cells: Array = []
var center: Vector2 = Vector2(0,0)
var radius: float = 2.0
var blades: Array[Node3D] = []
var time_offset: float = 0.0

@onready var grass_root = $GrassBlades
@onready var flowers_root = $Flowers
@onready var ground_patch = $GroundPatch

var _map_data
var _GW: int = 0
var _CELL: float = 0.0


func _ready():
    var dm = DataManager
    _map_data = dm.get_map_data()
    _GW = _map_data.collision_grid_w
    _CELL = _map_data.collision_cell_size


var _pending_data: Dictionary


func initialize(data: Dictionary):
    _pending_data = data
    if is_inside_tree():
        _do_initialize(data)
    else:
        call_deferred("_do_initialize")


func _do_initialize(data = null):
    if data:
        _pending_data = data
    data = _pending_data

    bush_id = data.id
    cells = data.cells
    center = Vector2(data.cx, data.cz)
    radius = data.rad
    global_position = Vector3(center.x, 0, center.y)

    # Ensure map data is loaded
    var dm = DataManager
    _map_data = dm.get_map_data()
    _GW = _map_data.collision_grid_w
    _CELL = _map_data.collision_cell_size

    _generate_blades()

    time_offset = randf() * 100.0


func _generate_blades():
    var greens = [
        Color(0.12, 0.45, 0.42),
        Color(0.16, 0.55, 0.40),
        Color(0.10, 0.36, 0.45),
        Color(0.20, 0.50, 0.32),
    ]

    for cell_idx in cells:
        var cx = cell_idx % _GW
        var cy = int(cell_idx / _GW)
        var x0 = (cx + 0.5) * _CELL - center.x
        var z0 = (cy + 0.5) * _CELL - center.y

        for j in range(3):
            var ox = (_deterministic_hash(cx, cy, 10 + j) - 0.5) * _CELL
            var oz = (_deterministic_hash(cx, cy, 20 + j) - 0.5) * _CELL
            var hgt = 0.95 + 0.75 * _deterministic_hash(cx, cy, 30 + j)
            var yaw = _deterministic_hash(cx, cy, 40 + j) * 2 * PI
            var tilt = 0.22 + 0.32 * _deterministic_hash(cx, cy, 50 + j)
            var color = greens[int(_deterministic_hash(cx, cy, 60 + j) * greens.size()) % greens.size()]

            var blade = MeshInstance3D.new()
            blade.mesh = BoxMesh.new()
            blade.mesh.size = Vector3(0.17, hgt, 0.05)
            var mat = StandardMaterial3D.new()
            mat.albedo_color = color
            mat.cull_mode = StandardMaterial3D.CULL_DISABLED
            blade.material_override = mat
            blade.position = Vector3(x0 + ox, hgt * 0.5, z0 + oz)
            blade.rotation = Vector3(tilt, yaw, 0)
            grass_root.add_child(blade)
            blades.append(blade)

            var base = MeshInstance3D.new()
            base.mesh = BoxMesh.new()
            base.mesh.size = Vector3(0.19, hgt * 0.24, 0.06)
            var base_mat = StandardMaterial3D.new()
            base_mat.albedo_color = color * Color(0.55, 0.55, 0.7)
            base_mat.cull_mode = StandardMaterial3D.CULL_DISABLED
            base.material_override = base_mat
            base.position = Vector3(x0 + ox, hgt * 0.12, z0 + oz + 0.002)
            base.rotation = Vector3(tilt, yaw, 0)
            grass_root.add_child(base)

        if _deterministic_hash(cx, cy, 99) > 0.82:
            var flower = MeshInstance3D.new()
            flower.mesh = SphereMesh.new()
            flower.mesh.radius = 0.07
            var fmat = StandardMaterial3D.new()
            fmat.albedo_color = Color(0.9, 0.15, 0.22)
            fmat.emission_enabled = true
            fmat.emission_color = Color(0.9, 0.15, 0.22)
            fmat.emission_energy = 0.5
            flower.material_override = fmat
            flower.position = Vector3(x0 + (_deterministic_hash(cx, cy, 98) - 0.5) * _CELL, 0.13, z0 + (_deterministic_hash(cx, cy, 97) - 0.5) * _CELL)
            flowers_root.add_child(flower)


func _process(delta: float):
    var t = (Time.get_ticks_msec() / 1000.0) * 1.7 + time_offset
    for i in range(blades.size()):
        var blade = blades[i]
        if blade and blade.is_inside_tree():
            var idx = int(i / 3)
            var cell_idx = cells[idx] if idx < cells.size() else 0
            var cx = cell_idx % _GW
            var cy = int(cell_idx / _GW)
            var tilt = 0.22 + 0.32 * _deterministic_hash(cx, cy, 50 + (i % 3)) + 0.07 * sin(t + cx * 0.7 + cy * 0.5 + (i % 3))
            blade.rotation.x = tilt


func _deterministic_hash(a: int, b: int, c: int) -> float:
    var h = (abs(a) * 73856093 + abs(b) * 19349663 + abs(c) * 83492791) % 2147483647
    h = (h * 48271) % 2147483647
    h = (h * 48271) % 2147483647
    return h / 2147483647.0