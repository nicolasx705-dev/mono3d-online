extends Node3D

## Controlador do protótipo jogável: arena 3x3 com nexus, torres, minions e bots.

const ARENA_X := 40.0
const ARENA_Z := 15.0

var units: Array = []
var heroes: Array = []
var nexus: Dictionary = {1: null, 2: null}
var towers: Dictionary = {1: null, 2: null}
var kills: Dictionary = {1: 0, 2: 0}
var player: Hero
var hud: Hud
var cam: Camera3D
var select: SelectScreen
var over: bool = false
var started: bool = false
var time: float = 0.0
var wave_t: float = 4.0
var _models: Dictionary = {}
var _auto_hid: String = ""


func _ready() -> void:
	_build_world()
	select = SelectScreen.new()
	var ui := CanvasLayer.new()
	ui.add_child(select)
	add_child(ui)
	select.chosen.connect(func(hid: String):
		ui.queue_free()
		start_match(hid))
	_auto_hid = OS.get_environment("PROTO_AUTOTEST")
	if _auto_hid != "":
		ui.queue_free()
		start_match(_auto_hid)


func restart() -> void:
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- mundo

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.6, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.8)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-60), deg_to_rad(30), 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ARENA_X * 2 + 20, ARENA_Z * 2 + 14)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.22, 0.4, 0.2)
	ground.material_override = gm
	add_child(ground)

	# faixa central (lane)
	var lane := MeshInstance3D.new()
	var lm := PlaneMesh.new()
	lm.size = Vector2(ARENA_X * 2, 12.0)
	lane.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.5, 0.42, 0.3)
	lane.material_override = lmat
	lane.position.y = 0.01
	add_child(lane)

	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 300
	add_child(cam)
	cam.global_position = Vector3(0, 24, 16)
	cam.look_at(Vector3.ZERO, Vector3.UP)


func team_color(t: int) -> Color:
	return Color(0.25, 0.5, 1.0) if t == 1 else Color(1.0, 0.3, 0.3)


func make_model(def: Dictionary) -> Node3D:
	var root := Node3D.new()
	var mesh = load("res://assets/models/heroes/%s.obj" % def.model)
	if mesh is Mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		var base = load("res://assets/models/heroes/%s_basecolor.jpg" % def.model)
		if base:
			mat.albedo_texture = base
		var nrm = load("res://assets/models/heroes/%s_normal.%s" % [def.model, def.normal_ext])
		if nrm:
			mat.normal_enabled = true
			mat.normal_texture = nrm
		mat.roughness = 0.8
		mi.material_override = mat
		mi.scale = Vector3.ONE * float(def.height)
		root.add_child(mi)
	else:
		var c := MeshInstance3D.new()
		c.mesh = CapsuleMesh.new()
		c.position.y = 1.0
		root.add_child(c)
	return root


func clamp_pos(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -ARENA_X, ARENA_X), p.y, clampf(p.z, -ARENA_Z, ARENA_Z))


# ---------------------------------------------------------------- partida

func _mk(kind: String, team: int, pos: Vector3) -> Unit:
	var u := Unit.new()
	u.game = self
	u.team = team
	u.kind = kind
	match kind:
		"minion":
			u.max_hp = 280.0
			u.dmg = 20.0
			u.atk_range = 2.2
			u.atk_interval = 1.0
			u.move_speed = 4.0
			u.radius = 0.6
		"tower":
			u.max_hp = 1600.0
			u.dmg = 75.0
			u.atk_range = 13.0
			u.atk_interval = 1.1
			u.ranged = true
			u.proj_speed = 30.0
			u.radius = 1.5
			u.proj_color = Color(1, 0.6, 0.2)
		"nexus":
			u.max_hp = 3200.0
			u.radius = 2.4
	add_child(u)
	u.global_position = pos
	u.build()
	units.append(u)
	return u


func start_match(hid: String) -> void:
	started = true
	for t in [1, 2]:
		var s: float = -1.0 if t == 1 else 1.0
		nexus[t] = _mk("nexus", t, Vector3(s * 35.0, 0, 0))
		towers[t] = _mk("tower", t, Vector3(s * 17.0, 0, 0))
	var all: Array = HeroDB.ids()
	var allies: Array = all.duplicate()
	allies.erase(hid)
	var zs: Array = [-4.0, 0.0, 4.0]
	# time azul
	var blue: Array = [hid] + allies
	for i in range(3):
		_spawn_hero(blue[i], 1, i == 0, Vector3(-31.0, 0, zs[i]), zs[i])
	for i in range(3):
		_spawn_hero(all[i], 2, false, Vector3(31.0, 0, zs[i]), zs[i])
	hud = Hud.new()
	add_child(hud)
	hud.setup(self, player)
	hud.msg("Destrua o Nexus inimigo!")


func _spawn_hero(hid: String, team: int, is_p: bool, pos: Vector3, lane: float) -> void:
	var h := Hero.new()
	add_child(h)
	h.configure(self, hid, team, is_p, pos, lane)
	units.append(h)
	heroes.append(h)
	if is_p:
		player = h
		h.cmd_stop()


func _spawn_wave() -> void:
	for t in [1, 2]:
		var s: float = -1.0 if t == 1 else 1.0
		for i in range(3):
			_mk("minion", t, Vector3(s * (28.0 - i * 1.2), 0, (i - 1) * 1.8))


func remove_unit(u: Unit) -> void:
	units.erase(u)


func unit_died(victim: Unit, killer: Unit) -> void:
	if victim.kind == "hero":
		var vt: int = victim.team
		var kt: int = 3 - vt
		kills[kt] += 1
		if killer != null and killer is Hero:
			var kh: Hero = killer
			kh.kills += 1
			if kh.hid == "luma":
				kh.cds = [0.0, 0.0, 0.0, 0.0]
				kh.spd_pct = 0.4
				kh.spd_t = 3.0
				popup(kh.global_position + Vector3(0, 4, 0), "QUADRAKILL!", Color(0.4, 1, 0.8))
		if hud:
			var kn: String = killer.disp_name if killer != null else "?"
			hud.msg("%s abateu %s" % [kn, victim.disp_name])
	elif victim.kind == "tower":
		if hud:
			hud.msg("Torre %s destruída!" % ("azul" if victim.team == 1 else "vermelha"))
	elif victim.kind == "nexus":
		over = true
		if hud:
			hud.show_end(victim.team == 2)
		print("FIM: vencedor time ", 3 - victim.team)


# ---------------------------------------------------------------- consultas

func find_target(me: Unit, rng: float, minion_first: bool) -> Unit:
	var best: Unit = null
	var best_s: float = 1e9
	for u in units:
		if u.dead or u.team == me.team:
			continue
		var g: float = me.gap(u)
		if g > rng:
			continue
		var sc: float = g
		if minion_first:
			if u.kind == "hero": sc += 3.0
			elif u.is_structure(): sc += 6.0
		else:
			if u.kind == "hero": sc -= 2.0
			elif u.is_structure(): sc += 4.0
		if sc < best_s:
			best_s = sc
			best = u
	return best


func nearest_enemy_hero(me: Unit, rng: float) -> Unit:
	var best: Unit = null
	var bd: float = rng
	for h in heroes:
		if h.dead or h.team == me.team:
			continue
		var g: float = me.gap(h)
		if g < bd:
			bd = g
			best = h
	return best


func tower_of(team: int) -> Unit:
	return towers[team]


func has_ally_minion_near(me: Unit, r: float) -> bool:
	for u in units:
		if u.kind == "minion" and u.team == me.team and not u.dead and me.gap(u) < r:
			return true
	return false


# ---------------------------------------------------------------- efeitos / projéteis

func spawn_basic(src: Unit, tgt: Unit, d: float) -> void:
	var p := Proj.new()
	p.game = self
	p.src = src
	p.team = src.team
	p.dmg = d
	p.speed = src.proj_speed
	p.homing = tgt
	_orb(p, src.proj_color, 0.25)
	add_child(p)
	p.global_position = src.global_position + Vector3(0, src.height * 0.6, 0)


func spawn_skillshot(src: Unit, dirv: Vector3, s: Dictionary) -> void:
	var p := Proj.new()
	p.game = self
	p.src = src
	p.team = src.team
	p.dmg = s.dmg
	p.speed = s.speed
	p.dir = dirv
	p.max_dist = s.range
	p.hit_radius = s.radius
	p.pierce = bool(s.get("pierce", false))
	p.fx = s
	_orb(p, src.proj_color, maxf(0.35, s.radius * 0.5))
	add_child(p)
	p.global_position = src.global_position + Vector3(0, src.height * 0.55, 0) + dirv


func _orb(p: Node3D, c: Color, r: float) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 2.0
	m.material_override = mat
	p.add_child(m)


func apply_fx(u: Unit, s: Dictionary, src: Unit) -> void:
	if s.has("stun"):
		u.stun(s.stun)
	if s.has("slow"):
		u.slow(s.get("slow_t", 1.5), s.slow)
	if s.has("charm") and src != null:
		u.charm(s.charm, src.global_position)


func aoe(src: Unit, center: Vector3, radius: float, d: float, s: Dictionary, color: Color, exec: bool = false) -> void:
	ring_fx(center, radius, color, 0.4)
	for u in units.duplicate():
		if u.dead or u.team == src.team:
			continue
		var v: Vector3 = u.global_position - center
		v.y = 0.0
		if v.length() <= radius + u.radius:
			var dd: float = d
			if exec and u.hp / u.max_hp < 0.35:
				dd *= 1.5
			u.take_damage(dd, src)
			apply_fx(u, s, src)


func ring_fx(pos: Vector3, radius: float, color: Color, dur: float) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 0.06
	c.radial_segments = 32
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	add_child(m)
	m.global_position = Vector3(pos.x, 0.1, pos.z)
	m.scale = Vector3(0.3, 1, 0.3)
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE, dur * 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(m.queue_free)


func hit_fx(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.4
	s.height = 0.8
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 0.7, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	add_child(m)
	m.global_position = pos
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * 2.0, 0.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	tw.chain().tween_callback(m.queue_free)


func popup(pos: Vector3, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.014
	l.font_size = 44
	l.outline_size = 10
	l.modulate = color
	add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", pos.y + 1.5, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(l.queue_free)


# ---------------------------------------------------------------- loop / input

func _process(delta: float) -> void:
	if not started or over:
		return
	time += delta
	wave_t -= delta
	if wave_t <= 0.0:
		wave_t = 18.0
		_spawn_wave()
	if player != null:
		var tp: Vector3 = player.global_position + Vector3(0, 24, 15)
		cam.global_position = cam.global_position.lerp(tp, minf(1.0, 8.0 * delta))
		cam.look_at(cam.global_position - Vector3(0, 24, 15), Vector3.UP)
	if _auto_hid != "":
		_autotest(delta)


func mouse_ground() -> Vector3:
	var mp: Vector2 = get_viewport().get_mouse_position()
	var o: Vector3 = cam.project_ray_origin(mp)
	var d: Vector3 = cam.project_ray_normal(mp)
	if absf(d.y) < 0.0001:
		return player.global_position
	var t: float = -o.y / d.y
	return clamp_pos(o + d * t)


func pick_enemy(p: Vector3) -> Unit:
	var best: Unit = null
	var bd: float = 2.0
	for u in units:
		if u.dead or u.team == player.team:
			continue
		var v: Vector3 = u.global_position - p
		v.y = 0.0
		var d: float = v.length() - u.radius
		if d < bd:
			bd = d
			best = u
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not started or over or player == null:
		return
	if event is InputEventMouseButton and event.pressed:
		var g: Vector3 = mouse_ground()
		var e: Unit = pick_enemy(g)
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if player.dead:
				return
			if e != null:
				player.cmd_attack(e)
			else:
				player.cmd_move(g)
				ring_fx(g, 0.8, Color(0.4, 1, 0.4), 0.4)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if player.dead:
				return
			if e != null:
				player.cmd_attack(e)
			else:
				player.cmd_amove(g)
				ring_fx(g, 0.8, Color(1, 0.5, 0.3), 0.4)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Q: player.cast(0, mouse_ground())
			KEY_W: player.cast(1, mouse_ground())
			KEY_E: player.cast(2, mouse_ground())
			KEY_R: player.cast(3, mouse_ground())
			KEY_A: player.cmd_amove(mouse_ground())
			KEY_S: player.cmd_stop()
			KEY_ESCAPE: restart()


# ---------------------------------------------------------------- autoteste (headless)

var _at_t: float = 0.0
var _at_log: float = 0.0

func _autotest(delta: float) -> void:
	_at_t -= delta
	_at_log -= delta
	if _at_t <= 0.0 and not player.dead:
		_at_t = 0.7
		var e: Unit = nearest_enemy_hero(player, 20.0)
		if e == null:
			player.cmd_amove(Vector3(nexus[2].global_position.x, 0, 0))
		else:
			for i in range(4):
				player.cast(i, e.global_position)
	if _at_log <= 0.0:
		_at_log = 10.0
		print("t=%d units=%d kills=%s player hp=%d K/D=%d/%d  towers=%s nexus=%d/%d" % [int(time), units.size(), kills, player.hp, player.kills, player.deaths,
			[towers[1].dead, towers[2].dead], nexus[1].hp, nexus[2].hp])
