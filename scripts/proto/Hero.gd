class_name Hero
extends Unit

## Herói jogável (Mono / Luma / Masqueico) – controlado pelo jogador ou por bot.

var hid: String = "mono"
var def: Dictionary = {}
var is_player: bool = false

var mana: float = 300.0
var max_mana: float = 300.0
var cds: Array = [0.0, 0.0, 0.0, 0.0]

var order: String = "none"      # none | move | attack | amove
var order_pos: Vector3 = Vector3.ZERO
var order_target: Unit = null
var acquire_range: float = 9.0

var kills: int = 0
var deaths: int = 0
var assists: int = 0
var respawn_t: float = 0.0
var spawn_pos: Vector3 = Vector3.ZERO
var lane_z: float = 0.0

var atk_buff_t: float = 0.0
var atk_buff_pct: float = 0.0
var attack_count: int = 0
var tiktok: int = 0
var tiktok_t: float = 0.0
var dash_t: float = 0.0

var _bot_t: float = 0.0
var retreating: bool = false


func _make_visual() -> void:
	model = game.make_model(def)
	add_child(model)
	height = def.height
	var ring := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.1
	c.bottom_radius = 1.1
	c.height = 0.05
	ring.mesh = c
	var rm := StandardMaterial3D.new()
	rm.albedo_color = game.team_color(team)
	rm.emission_enabled = true
	rm.emission = game.team_color(team)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	ring.position.y = 0.05
	add_child(ring)
	var lbl := Label3D.new()
	lbl.text = disp_name
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.pixel_size = 0.012
	lbl.font_size = 40
	lbl.outline_size = 10
	lbl.modulate = def.color if is_player else Color(1, 1, 1)
	lbl.position = Vector3(0, height + 1.2, 0)
	add_child(lbl)


func configure(game_ref, hid_: String, team_: int, player: bool, spawn: Vector3, lane: float) -> void:
	game = game_ref
	hid = hid_
	def = HeroDB.get_def(hid)
	team = team_
	kind = "hero"
	is_player = player
	disp_name = def.name if player else ("Bot " + def.name)
	max_hp = def.hp
	max_mana = def.mana
	mana = max_mana
	dmg = def.dmg
	atk_range = def.range
	atk_interval = def.interval
	move_speed = def.speed
	ranged = def.ranged
	proj_speed = def.proj_speed
	proj_color = def.color
	radius = 0.8
	yaw_offset = deg_to_rad(def.yaw)
	spawn_pos = spawn
	lane_z = lane
	acquire_range = (atk_range + 3.0) if player else 11.0
	global_position = spawn
	build()


func effective_interval() -> float:
	var bonus: float = (atk_buff_pct if atk_buff_t > 0.0 else 0.0) + tiktok * 0.08
	return atk_interval / (1.0 + bonus)


func effective_damage(_u: Unit) -> float:
	var d: float = dmg
	attack_count += 1
	if hid == "mono" and attack_count % 5 == 0:
		d += 60.0
		game.popup(global_position + Vector3(0, height + 1.6, 0), "GÓTICA!", Color(0.75, 0.5, 1))
	if hid == "masq":
		tiktok = mini(5, tiktok + 1)
		tiktok_t = 4.0
	return d


# ---------------------------------------------------------------- comandos

func cmd_move(p: Vector3) -> void:
	order = "move"
	order_pos = p
	order_target = null
	target = null


func cmd_attack(u: Unit) -> void:
	order = "attack"
	order_target = u


func cmd_amove(p: Vector3) -> void:
	order = "amove"
	order_pos = p
	order_target = null
	target = null


func cmd_stop() -> void:
	order = "none"
	order_target = null
	target = null


# ---------------------------------------------------------------- habilidades

func cast(i: int, aim: Vector3) -> bool:
	if dead or stun_t > 0.0 or dash_t > 0.0:
		return false
	var s: Dictionary = def.skills[i]
	if cds[i] > 0.0 or mana < s.mana:
		return false
	mana -= s.mana
	cds[i] = s.cd
	var dirv: Vector3 = aim - global_position
	dirv.y = 0.0
	if dirv.length() < 0.2:
		dirv = facing
	dirv = dirv.normalized()
	face_dir(dirv)
	match s.type:
		"skillshot":
			game.spawn_skillshot(self, dirv, s)
		"buff":
			if s.has("spd"):
				spd_pct = s.spd
				spd_t = s.t
			if s.has("atk"):
				atk_buff_pct = s.atk
				atk_buff_t = s.t
			if s.has("shield"):
				shield = s.shield
				shield_t = s.t
			if s.has("dr"):
				dr = s.dr
				dr_t = s.t
			game.ring_fx(global_position, 2.0, def.color, 0.5)
			if s.has("radius"):
				game.aoe(self, global_position, s.radius, s.dmg, s, def.color)
		"aoe_self":
			game.aoe(self, global_position, s.radius, s.dmg, s, def.color)
		"aoe_target":
			var p: Vector3 = aim
			var off: Vector3 = p - global_position
			off.y = 0.0
			if off.length() > s.range:
				p = global_position + off.normalized() * s.range
			_cast_ground(p, s)
		"dash":
			var dest: Vector3 = game.clamp_pos(global_position + dirv * minf(s.dist, maxf(2.0, (aim - global_position).length())))
			dash_t = 0.25
			var tw := create_tween()
			tw.tween_property(self, "global_position", dest, 0.25)
			spd_pct = s.spd
			spd_t = s.t
			game.ring_fx(global_position, 1.5, def.color, 0.4)
	return true


func _cast_ground(p: Vector3, s: Dictionary) -> void:
	var ticks: int = int(s.get("ticks", 1))
	var delay: float = float(s.get("delay", 0.0))
	var interval: float = float(s.get("interval", 0.0))
	game.ring_fx(p, s.radius, def.color, maxf(0.4, delay + interval * ticks))
	if delay > 0.0:
		await game.get_tree().create_timer(delay).timeout
	for n in range(ticks):
		if not is_instance_valid(self) or game.over:
			return
		game.aoe(self, p, s.radius, s.dmg, s, def.color, bool(s.get("exec", false)))
		if n < ticks - 1:
			await game.get_tree().create_timer(interval).timeout


# ---------------------------------------------------------------- loop

func post_tick(delta: float) -> void:
	for i in range(4):
		if cds[i] > 0.0:
			cds[i] = maxf(0.0, cds[i] - delta)
	mana = minf(max_mana, mana + delta * 3.0)
	hp = minf(max_hp, hp + delta * 2.0)
	if atk_buff_t > 0.0:
		atk_buff_t -= delta
	if tiktok_t > 0.0:
		tiktok_t -= delta
		if tiktok_t <= 0.0:
			tiktok = 0
	if dash_t > 0.0:
		dash_t -= delta
	# fonte: cura perto do nexus aliado
	var nx: Unit = game.nexus[team]
	if nx != null and not nx.dead and gap(nx) < 8.0:
		hp = minf(max_hp, hp + max_hp * 0.12 * delta)
		mana = minf(max_mana, mana + max_mana * 0.12 * delta)


func dead_tick(delta: float) -> void:
	respawn_t -= delta
	if respawn_t <= 0.0:
		dead = false
		hp = max_hp
		mana = max_mana
		cds = [0.0, 0.0, 0.0, 0.0]
		visible = true
		global_position = spawn_pos
		order = "none"
		target = null
		retreating = false
		if is_player:
			game.hud.msg("Você renasceu!")


func die(killer: Unit) -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	deaths += 1
	respawn_t = 6.0 + game.time / 40.0
	visible = false
	order = "none"
	game.unit_died(self, killer)


func think(delta: float) -> void:
	if not is_player:
		_bot_t -= delta
		if _bot_t <= 0.0:
			_bot_t = 0.25
			_think_bot()
	if dash_t > 0.0:
		return
	match order:
		"move":
			if step_toward(order_pos, delta, 0.15):
				order = "none"
		"attack":
			if order_target == null or order_target.dead:
				order = "none"
			else:
				_engage(order_target, delta)
		"amove":
			_scan_t -= delta
			if target == null or target.dead or gap(target) > acquire_range + 2.0:
				target = null
				if _scan_t <= 0.0:
					_scan_t = 0.2
					target = game.find_target(self, acquire_range, false)
			if target != null:
				_engage(target, delta)
			elif step_toward(order_pos, delta, 0.6):
				order = "none"
		_:
			_scan_t -= delta
			if target == null or target.dead or gap(target) > atk_range:
				target = null
				if _scan_t <= 0.0:
					_scan_t = 0.2
					target = game.find_target(self, atk_range, false)
			if target != null:
				face_to(target.global_position)
				if atk_t <= 0.0:
					do_attack(target)


func _engage(u: Unit, delta: float) -> void:
	if gap(u) <= atk_range:
		face_to(u.global_position)
		if atk_t <= 0.0:
			do_attack(u)
	else:
		step_toward(u.global_position, delta, atk_range + u.radius - 0.2)


# ---------------------------------------------------------------- IA dos bots

func _think_bot() -> void:
	var hpr: float = hp / max_hp
	if retreating:
		if hpr > 0.85:
			retreating = false
		else:
			cmd_move(spawn_pos)
			return
	elif hpr < 0.3:
		retreating = true
		var back: Vector3 = game.clamp_pos(global_position + (spawn_pos - global_position).normalized() * 8.0)
		_bot_skills(true, back)
		cmd_move(spawn_pos)
		return
	var foe: Unit = game.nearest_enemy_hero(self, 15.0)
	if foe != null:
		_bot_skills(false, foe.global_position)
	var enemy_tower: Unit = game.tower_of(3 - team)
	var goal: Vector3 = game.nexus[3 - team].global_position
	goal = Vector3(goal.x, 0, lane_z)
	var unsafe: bool = false
	if enemy_tower != null and not enemy_tower.dead and gap(enemy_tower) < enemy_tower.atk_range + 2.0:
		if not game.has_ally_minion_near(self, 9.0):
			unsafe = true
	if unsafe:
		var dir_back: float = -1.0 if team == 1 else 1.0
		cmd_move(Vector3(enemy_tower.global_position.x + dir_back * (enemy_tower.atk_range + 4.0), 0, lane_z))
	elif order != "amove" or order_pos.distance_to(goal) > 1.0:
		cmd_amove(goal)


func _bot_skills(escape: bool, p: Vector3) -> void:
	if randf() > 0.6:
		return
	var d: float = p.distance_to(global_position)
	for i in range(4):
		var s: Dictionary = def.skills[i]
		if cds[i] > 0.0 or mana < s.mana:
			continue
		var ok: bool = false
		match s.type:
			"skillshot": ok = (not escape) and d < s.range * 0.85
			"aoe_self": ok = (not escape) and d < s.radius
			"aoe_target": ok = (not escape) and d < s.range
			"buff": ok = d < 11.0 or (escape and s.has("shield"))
			"dash": ok = escape
		if ok:
			cast(i, p)
			return
