extends Resource
class_name MapData

## =============================================================================
## DADOS DO MAPA - Portado de world.lua + bush.lua
## Escala: 1 unidade 3D = 50 px do 2D
## Desenho do mapa: 1280x1232 px, 1 px = 0.14 unidades
## -----------------------------------------------------------------------------

@export_group("Dimensões")
@export var map_width_px: int = 1280
@export var map_height_px: int = 1232
@export var px_to_unit: float = 0.14
@export var arena_radius: float = 15.5

@export_group("Times")
@export var team1_color: Color = Color(0.75, 0.45, 1.0)
@export var team2_color: Color = Color(1.0, 0.38, 0.68)

@export_group("Lanes (pontos de caminho em px do desenho)")
@export var lanes_top_px: Array[Vector2] = [
	Vector2(120, 616), Vector2(260, 616), Vector2(260, 130),
	Vector2(1020, 130), Vector2(1020, 616), Vector2(1160, 616)
]
@export var lanes_mid_px: Array[Vector2] = [
	Vector2(120, 616), Vector2(260, 616), Vector2(640, 616),
	Vector2(1020, 616), Vector2(1160, 616)
]
@export var lanes_bot_px: Array[Vector2] = [
	Vector2(120, 616), Vector2(260, 616), Vector2(260, 1102),
	Vector2(1020, 1102), Vector2(1020, 616), Vector2(1160, 616)
]

var lanes_top: Array[Vector2] = []
var lanes_mid: Array[Vector2] = []
var lanes_bot: Array[Vector2] = []

@export_group("Torres (px do desenho)")
@export var towers_team1_px: Array[Vector2] = [
	Vector2(260, 130), Vector2(640, 616), Vector2(260, 1102)
]
@export var towers_team2_px: Array[Vector2] = [
	Vector2(1020, 130), Vector2(640, 616), Vector2(1020, 1102)
]

var towers_team1: Array[Vector2] = []
var towers_team2: Array[Vector2] = []

@export_group("Nexus")
@export var nexus_team1_px: Vector2 = Vector2(120, 616)
@export var nexus_team2_px: Vector2 = Vector2(1160, 616)
@export var nexus_hp: int = 5000
@export var nexus_range: float = 8.0
@export var nexus_damage: float = 180

var nexus_team1: Vector2 = Vector2(0,0)
var nexus_team2: Vector2 = Vector2(0,0)

@export_group("Bases (área de spawn/shop)")
@export var base1_rect: Rect2 = Rect2(0, 470*0.14, 270*0.14, 290*0.14)
@export var base2_rect: Rect2 = Rect2(1010*0.14, 470*0.14, 270*0.14, 290*0.14)

@export_group("Minions")
@export var minion_spawn_interval: float = 22.0
@export var minions_per_wave: int = 5
@export var minion_melee_hp: float = 450
@export var minion_melee_damage: float = 35
@export var minion_ranged_hp: float = 300
@export var minion_ranged_damage: float = 50
@export var minion_speed: float = 4.5
@export var minion_xp_value: int = 30
@export var minion_gold_value: int = 20

@export_group("Colisão (grade 160x154 do collision.png)")
@export var collision_grid_w: int = 160
@export var collision_grid_h: int = 154
@export var collision_cell_size: float = 1.12
@export var collision_texture_path: String = "res://assets/textures/collision.png"

var collision_grid: Array[int] = []

@export_group("Matinhos (Bushes) - Gerados deterministicamente")
@export var bush_reveal_time: float = 1.2
var bushes: Array = []
var _bush_seed: int = 0


## -----------------------------------------------------------------------------
## Hash determinístico (método da classe)
## -----------------------------------------------------------------------------
func _deterministic_hash(a: int, b: int, c: int) -> float:
	var h = (abs(a) * 73856093 + abs(b) * 19349663 + abs(c) * 83492791) % 2147483647
	h = (h * 48271) % 2147483647
	h = (h * 48271) % 2147483647
	return h / 2147483647.0


## -----------------------------------------------------------------------------
## Inicialização
## -----------------------------------------------------------------------------
func _init():
	_convert_coordinates()
	_generate_bushes()


func _convert_coordinates():
	var DU = px_to_unit
	for pt in lanes_top_px: lanes_top.append(Vector2(pt.x * DU, pt.y * DU))
	for pt in lanes_mid_px: lanes_mid.append(Vector2(pt.x * DU, pt.y * DU))
	for pt in lanes_bot_px: lanes_bot.append(Vector2(pt.x * DU, pt.y * DU))
	for pt in towers_team1_px: towers_team1.append(Vector2(pt.x * DU, pt.y * DU))
	for pt in towers_team2_px: towers_team2.append(Vector2(pt.x * DU, pt.y * DU))
	nexus_team1 = Vector2(nexus_team1_px.x * DU, nexus_team1_px.y * DU)
	nexus_team2 = Vector2(nexus_team2_px.x * DU, nexus_team2_px.y * DU)


## -----------------------------------------------------------------------------
## Helpers para _generate_bushes (métodos da classe)
## -----------------------------------------------------------------------------
func _in_base_rect(u: float, v: float) -> bool:
	return v > 470 and v < 760 and (u < 270 or u > 1010)


func _clump(x: float, z: float, rcells: float, seed_val: int, GW: int, GH: int, CELL: float, WALL: Array[int], BUSH: Dictionary) -> bool:
	var ccx = x / CELL
	var ccy = z / CELL
	var R = int(rcells * 1.4) + 1
	var found = []
	for oy in range(-R, R + 1):
		for ox in range(-R, R + 1):
			var cx = int(ccx) + ox
			var cy = int(ccy) + oy
			if cx >= 0 and cy >= 0 and cx < GW and cy < GH:
				var idx = cy * GW + cx
				if idx < WALL.size() and WALL[idx] == 0:
					var d = sqrt(pow(cx + 0.5 - ccx, 2) + pow(cy + 0.5 - ccy, 2))
					if d < rcells * (0.75 + 0.5 * _deterministic_hash(cx, cy, seed_val)):
						found.append(idx)
	if found.size() < 8:
		return false
	for idx in found:
		BUSH[idx] = 1
	return true


func _w2try(u: float, v: float, r: float, GW: int, GH: int, CELL: float, WALL: Array[int], DU: float, map_width_px: int, map_height_px: int, BUSH: Dictionary) -> bool:
	_bush_seed += 1
	if _in_base_rect(u, v) or u < 0 or v < 0 or u > map_width_px or v > map_height_px:
		return false
	return _clump(u * DU, v * DU, r, _bush_seed, GW, GH, CELL, WALL, BUSH)


func _generate_bushes():
	var GW = collision_grid_w
	var GH = collision_grid_h
	var CELL = collision_cell_size
	var WALL = collision_grid
	var DU = px_to_unit

	var BUSH = {}
	var BUSHES = []
	_bush_seed = 0

	_w2try(380, 280, 3.5 + _deterministic_hash(100, 1, 23), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(900, 280, 3.5 + _deterministic_hash(100, 2, 23), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(380, 952, 3.5 + _deterministic_hash(101, 1, 23), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(900, 952, 3.5 + _deterministic_hash(101, 2, 23), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)

	var side_coords = [300, 424, 520, 712, 808, 932]
	for k in range(side_coords.size()):
		var v = side_coords[k]
		_w2try(308, v, 2.7 + _deterministic_hash(300, k, 51) * 0.5, GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
		_w2try(972, v, 2.7 + _deterministic_hash(301, k, 51) * 0.5, GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	var mid_coords = [444, 836]
	for k in range(mid_coords.size()):
		var u = mid_coords[k]
		_w2try(u, 184, 2.7 + _deterministic_hash(302, k, 53) * 0.5, GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
		_w2try(u, 1048, 2.7 + _deterministic_hash(303, k, 53) * 0.5, GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)

	_w2try(320, 220, 2.8 + _deterministic_hash(200, 1, 41), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(960, 220, 2.8 + _deterministic_hash(200, 2, 41), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(480, 480, 3.0 + _deterministic_hash(201, 1, 43), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(800, 480, 3.0 + _deterministic_hash(201, 2, 43), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(480, 752, 3.0 + _deterministic_hash(202, 1, 43), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(800, 752, 3.0 + _deterministic_hash(202, 2, 43), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(320, 1012, 2.8 + _deterministic_hash(203, 1, 47), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)
	_w2try(960, 1012, 2.8 + _deterministic_hash(203, 2, 47), GW, GH, CELL, WALL, DU, map_width_px, map_height_px, BUSH)

	var seen = {}
	var id = 0
	for cy in range(GH):
		for cx in range(GW):
			var i0 = cy * GW + cx
			if BUSH.has(i0) and not seen.has(i0):
				var b = {"cells": [], "cx": 0.0, "cz": 0.0}
				var q = [i0]
				seen[i0] = true
				while q.size() > 0:
					var i = q.pop_front()
					b["cells"].append(i)
					var x = i % GW
					var y = int(i / GW)
					for nb in [[x-1,y], [x+1,y], [x,y-1], [x,y+1]]:
						if nb[0] >= 0 and nb[1] >= 0 and nb[0] < GW and nb[1] < GH:
							var j = nb[1] * GW + nb[0]
							if BUSH.has(j) and not seen.has(j):
								seen[j] = true
								q.append(j)
				if b["cells"].size() < 8:
					for i in b["cells"]:
						BUSH.erase(i)
				else:
					id += 1
					var sum_x = 0.0
					var sum_z = 0.0
					for i in b["cells"]:
						var cx_i = (i % GW + 0.5) * CELL
						var cz_i = (int(i / GW) + 0.5) * CELL
						sum_x += cx_i
						sum_z += cz_i
					b["cx"] = sum_x / b["cells"].size()
					b["cz"] = sum_z / b["cells"].size()
					var rad = 0.0
					for i in b["cells"]:
						var cx_i = (i % GW + 0.5) * CELL
						var cz_i = (int(i / GW) + 0.5) * CELL
						rad = max(rad, sqrt(pow(cx_i - b["cx"], 2) + pow(cz_i - b["cz"], 2)))
					b["rad"] = rad + CELL
					b["id"] = id
					BUSHES.append(b)
					for i in b["cells"]:
						BUSH[i] = id

	bushes = BUSHES


## -----------------------------------------------------------------------------
## API Pública
## -----------------------------------------------------------------------------
func load_collision_grid(texture: Image) -> void:
	collision_grid_w = texture.get_width()
	collision_grid_h = texture.get_height()
	collision_grid.resize(collision_grid_w * collision_grid_h)
	for y in range(collision_grid_h):
		for x in range(collision_grid_w):
			var v = texture.get_pixel(x, y).r
			var idx = y * collision_grid_w + x
			if v > 0.8:
				collision_grid[idx] = 1
			elif v > 0.3:
				collision_grid[idx] = 2
			elif v > 0.1:
				collision_grid[idx] = 3
			else:
				collision_grid[idx] = 0
	collision_cell_size = (map_width_px * px_to_unit) / collision_grid_w
	_generate_bushes()


func is_walkable(x: float, z: float) -> bool:
	var cx = int(x / collision_cell_size)
	var cz = int(z / collision_cell_size)
	if cx < 0 or cz < 0 or cx >= collision_grid_w or cz >= collision_grid_h:
		return false
	var idx = cz * collision_grid_w + cx
	return idx < collision_grid.size() and collision_grid[idx] == 0


func get_bush_id_at(x: float, z: float) -> int:
	var cx = int(x / collision_cell_size)
	var cz = int(z / collision_cell_size)
	if cx < 0 or cz < 0 or cx >= collision_grid_w or cz >= collision_grid_h:
		return 0
	var idx = cz * collision_grid_w + cx
	if idx >= collision_grid.size():
		return 0
	for b in bushes:
		if idx in b["cells"]:
			return b["id"]
	return 0


func is_inside_bush(x: float, z: float) -> int:
	return get_bush_id_at(x, z)


func get_bush_center(bush_id: int) -> Vector2:
	for b in bushes:
		if b["id"] == bush_id:
			return Vector2(b["cx"], b["cz"])
	return Vector2(0, 0)


func get_spawn_points(team: int) -> Array[Vector2]:
	if team == 1:
		return [Vector2(base1_rect.position.x + base1_rect.size.x * 0.5, base1_rect.position.y + base1_rect.size.y * 0.5)]
	else:
		return [Vector2(base2_rect.position.x + base2_rect.size.x * 0.5, base2_rect.position.y + base2_rect.size.y * 0.5)]


func get_lane_points(lane: String) -> Array[Vector2]:
	match lane:
		"top": return lanes_top
		"mid": return lanes_mid
		"bot": return lanes_bot
	return []


func get_tower_positions(team: int) -> Array[Vector2]:
	return towers_team1 if team == 1 else towers_team2


func get_nexus_position(team: int) -> Vector2:
	return nexus_team1 if team == 1 else nexus_team2


func world_to_grid(x: float, z: float) -> Vector2i:
	return Vector2i(int(x / collision_cell_size), int(z / collision_cell_size))


func grid_to_world(gx: int, gz: int) -> Vector2:
	return Vector2((gx + 0.5) * collision_cell_size, (gz + 0.5) * collision_cell_size)
