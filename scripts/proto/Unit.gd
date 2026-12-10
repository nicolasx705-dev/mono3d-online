class_name Unit
extends Node3D

## Unidade genérica: minion, torre, nexus (e base do Hero).

var game
var team: int = 1
var kind: String = "minion"   # hero | minion | tower | nexus
var disp_name: String = ""
var max_hp: float = 100.0
var hp: float = 100.0
var dmg: float = 10.0
var atk_range: float = 2.0
var atk_interval: float = 1.0
var move_speed: float = 4.0
var radius: float = 0.6
var ranged: bool = false
var proj_speed: float = 20.0
var height: float = 2.0
var proj_color: Color = Color(1, 0.8, 0.3)

var dead: bool = false
var atk_t: float = 0.0
var target: Unit = null
var last_hit_by: Unit = null

var stun_t: float = 0.0
var slow_t: float = 0.0
var slow_pct: float = 0.0
var spd_t: float = 0.0
var spd_pct: float = 0.0
var shield: float = 0.0
var shield_t: float = 0.0
var dr: float = 0.0
var dr_t: float = 0.0
var pull_t: float = 0.0
var pull_to: Vector3 = Vector3.ZERO

var moving: bool = false
var facing: Vector3 = Vector3.RIGHT
var yaw_offset: float = 0.0
var model: Node3D
var _bar_fill: MeshInstance3D
var _bar_w: float = 1.8
var _scan_t: float = 0.0
var _bob: float = 0.0


func is_structure() -> bool:
	return kind == "tower" or kind == "nexus"


func build() -> void:
	_make_visual()
	_make_bar()
	hp = max_hp


func _make_visual() -> void:
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	var col: Color = game.team_color(team)
	mat.albedo_color = col
	match kind:
		"minion":
			var m := CapsuleMesh.new()
			m.radius = 0.45
			m.height = 1.5
			mi.mesh = m
			mi.position.y = 0.75
			height = 1.6
		"tower":
			var m := CylinderMesh.new()
			m.top_radius = 0.9
			m.bottom_radius = 1.4
			m.height = 5.0
			mi.mesh = m
			mi.position.y = 2.5
			height = 6.0
			var top := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.9
			s.height = 1.8
			top.mesh = s
			top.position.y = 5.4
			var tm := StandardMaterial3D.new()
			tm.albedo_color = col
			tm.emission_enabled = true
			tm.emission = col
			tm.emission_energy_multiplier = 1.5
			top.material_override = tm
			add_child(top)
		"nexus":
			var m := PrismMesh.new()
			m.size = Vector3(4.0, 5.0, 4.0)
			mi.mesh = m
			mi.position.y = 2.5
			height = 6.5
			mat.emission_enabled = true
			mat.emission = col
			mat.emission_energy_multiplier = 1.2
	mi.material_override = mat
	model = mi
	add_child(mi)


func _make_bar() -> void:
	var w: float = 3.0 if is_structure() else (2.2 if kind == "hero" else 1.4)
	_bar_w = w
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w + 0.1, 0.26)
	bg.mesh = q
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0, 0, 0, 0.8)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm.no_depth_test = true
	bm.render_priority = 1
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg.material_override = bm
	bg.position = Vector3(0, height + 0.6, 0)
	add_child(bg)
	_bar_fill = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(w, 0.18)
	_bar_fill.mesh = fq
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.2, 0.85, 0.3) if team == 1 else Color(0.9, 0.2, 0.2)
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.no_depth_test = true
	fm.render_priority = 2
	_bar_fill.material_override = fm
	_bar_fill.position = Vector3(0, height + 0.6, 0)
	add_child(_bar_fill)


func _update_bar() -> void:
	if _bar_fill == null:
		return
	var r: float = clampf(hp / max_hp, 0.0, 1.0)
	(_bar_fill.mesh as QuadMesh).size = Vector2(maxf(0.001, _bar_w * r), 0.18)
	_bar_fill.position.x = -(_bar_w - _bar_w * r) * 0.5


# ---------------------------------------------------------------- utilidades

func gap(u: Unit) -> float:
	var d: Vector3 = u.global_position - global_position
	d.y = 0.0
	return d.length() - u.radius


func speed_mult() -> float:
	var m: float = 1.0
	if slow_t > 0.0:
		m *= (1.0 - slow_pct)
	if spd_t > 0.0:
		m *= (1.0 + spd_pct)
	return m


func face_dir(d: Vector3) -> void:
	d.y = 0.0
	if d.length() > 0.001:
		facing = d.normalized()


func face_to(p: Vector3) -> void:
	face_dir(p - global_position)


func step_toward(p: Vector3, delta: float, stop_dist: float = 0.0) -> bool:
	var d: Vector3 = p - global_position
	d.y = 0.0
	var dist: float = d.length()
	if dist <= stop_dist:
		return true
	var step: float = minf(dist - stop_dist, move_speed * speed_mult() * delta)
	var dirv: Vector3 = d / dist
	global_position = game.clamp_pos(global_position + dirv * step)
	face_dir(dirv)
	moving = true
	return false


func separate() -> void:
	for u in game.units:
		if u == self or u.dead:
			continue
		var d: Vector3 = global_position - u.global_position
		d.y = 0.0
		var m: float = radius + u.radius
		var l: float = d.length()
		if l < m:
			if l < 0.001:
				d = Vector3(randf() - 0.5, 0, randf() - 0.5)
				l = maxf(d.length(), 0.001)
			var k: float = 1.0 if u.is_structure() else 0.5
			global_position = game.clamp_pos(global_position + d / l * (m - l) * k)


# ---------------------------------------------------------------- combate / status

func take_damage(amount: float, src: Unit = null) -> void:
	if dead or amount <= 0.0:
		return
	var a: float = amount
	if dr_t > 0.0:
		a *= (1.0 - dr)
	if shield > 0.0:
		var ab: float = minf(shield, a)
		shield -= ab
		a -= ab
	if src != null:
		last_hit_by = src
	if a > 0.0:
		hp -= a
		game.popup(global_position + Vector3(0, height + 0.9, 0), str(int(round(a))), Color(1, 0.9, 0.4))
	if hp <= 0.0:
		die(src)


func heal(a: float) -> void:
	hp = minf(max_hp, hp + a)


func stun(t: float) -> void:
	if is_structure():
		return
	stun_t = maxf(stun_t, t)


func slow(t: float, pct: float) -> void:
	if is_structure():
		return
	slow_t = maxf(slow_t, t)
	slow_pct = maxf(slow_pct, pct)


func charm(t: float, toward: Vector3) -> void:
	if is_structure():
		return
	stun_t = maxf(stun_t, t)
	pull_t = t
	pull_to = toward


func die(killer: Unit) -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	game.unit_died(self, killer)
	if kind != "hero":
		game.remove_unit(self)
		if is_structure():
			visible = false
		else:
			queue_free()


func effective_interval() -> float:
	return atk_interval


func effective_damage(_u: Unit) -> float:
	return dmg


func do_attack(u: Unit) -> void:
	face_to(u.global_position)
	atk_t = effective_interval()
	var d: float = effective_damage(u)
	if ranged:
		game.spawn_basic(self, u, d)
	else:
		u.take_damage(d, self)
		game.hit_fx(u.global_position + Vector3(0, 1.0, 0))


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if game == null or game.over:
		return
	if dead:
		dead_tick(delta)
		return
	if stun_t > 0.0: stun_t -= delta
	if slow_t > 0.0: slow_t -= delta
	if spd_t > 0.0: spd_t -= delta
	if dr_t > 0.0: dr_t -= delta
	if shield_t > 0.0:
		shield_t -= delta
		if shield_t <= 0.0:
			shield = 0.0
	atk_t = maxf(0.0, atk_t - delta)
	moving = false
	if pull_t > 0.0:
		pull_t -= delta
		var d: Vector3 = pull_to - global_position
		d.y = 0.0
		if d.length() > 1.5:
			global_position = game.clamp_pos(global_position + d.normalized() * 10.0 * delta)
			moving = true
	elif stun_t <= 0.0:
		think(delta)
	if kind == "minion" or kind == "hero":
		separate()
	post_tick(delta)
	_animate(delta)
	_update_bar()


func dead_tick(_delta: float) -> void:
	pass


func post_tick(_delta: float) -> void:
	pass


func _animate(delta: float) -> void:
	if model == null or kind != "minion":
		return
	_bob += delta * (12.0 if moving else 3.0)
	model.position.y = 0.75 + absf(sin(_bob)) * (0.15 if moving else 0.03)


func think(delta: float) -> void:
	if kind == "minion":
		_think_minion(delta)
	elif kind == "tower":
		_think_tower(delta)


func _think_minion(delta: float) -> void:
	_scan_t -= delta
	if target == null or target.dead or gap(target) > 10.0:
		target = null
		if _scan_t <= 0.0:
			_scan_t = 0.3
			target = game.find_target(self, 8.0, true)
	if target != null:
		if gap(target) <= atk_range:
			face_to(target.global_position)
			if atk_t <= 0.0:
				do_attack(target)
		else:
			step_toward(target.global_position, delta, atk_range + target.radius - 0.2)
	else:
		var goal: Vector3 = game.nexus[3 - team].global_position
		step_toward(Vector3(goal.x, 0, goal.z), delta, 1.0)


func _think_tower(delta: float) -> void:
	_scan_t -= delta
	if target == null or target.dead or gap(target) > atk_range:
		target = null
		if _scan_t <= 0.0:
			_scan_t = 0.3
			target = game.find_target(self, atk_range, true)
	if target != null and atk_t <= 0.0:
		do_attack(target)
