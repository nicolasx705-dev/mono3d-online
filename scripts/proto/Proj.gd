class_name Proj
extends Node3D

var game
var src: Unit
var team: int = 1
var dmg: float = 10.0
var speed: float = 20.0
var dir: Vector3 = Vector3.RIGHT
var max_dist: float = 15.0
var traveled: float = 0.0
var hit_radius: float = 0.8
var pierce: bool = false
var homing: Unit = null
var fx: Dictionary = {}
var _hit: Array = []


func _process(delta: float) -> void:
	if game == null or game.over:
		queue_free()
		return
	if homing != null:
		if homing.dead or not is_instance_valid(homing):
			queue_free()
			return
		var to: Vector3 = homing.global_position + Vector3(0, 1.0, 0) - global_position
		if to.length() <= homing.radius + 0.5:
			_apply(homing)
			queue_free()
			return
		dir = to.normalized()
		global_position += dir * speed * delta
		return
	var step: float = speed * delta
	global_position += dir * step
	traveled += step
	for u in game.units:
		if u.dead or u.team == team or _hit.has(u):
			continue
		var d: Vector3 = u.global_position - global_position
		d.y = 0.0
		if d.length() <= u.radius + hit_radius:
			_hit.append(u)
			_apply(u)
			if not pierce:
				queue_free()
				return
	if traveled >= max_dist:
		queue_free()


func _apply(u: Unit) -> void:
	u.take_damage(dmg, src)
	game.apply_fx(u, fx, src)
	game.hit_fx(global_position)
