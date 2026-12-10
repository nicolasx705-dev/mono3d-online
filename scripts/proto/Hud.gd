class_name Hud
extends CanvasLayer

var game
var hero: Hero
var _top: Label
var _msg: Label
var _name: Label
var _hp: ProgressBar
var _mp: ProgressBar
var _hp_l: Label
var _slots: Array = []
var _cd_labels: Array = []
var _dead_l: Label
var _end: Control
var _end_l: Label
var _msg_t: float = 0.0


func setup(g, h: Hero) -> void:
	game = g
	hero = h
	_build()


func _build() -> void:
	_top = Label.new()
	_top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_top.offset_left = -300
	_top.offset_right = 300
	_top.offset_top = 8
	_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top.add_theme_font_size_override("font_size", 22)
	_top.add_theme_color_override("font_outline_color", Color.BLACK)
	_top.add_theme_constant_override("outline_size", 6)
	add_child(_top)

	_msg = Label.new()
	_msg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg.offset_left = -400
	_msg.offset_right = 400
	_msg.offset_top = 70
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_font_size_override("font_size", 28)
	_msg.add_theme_color_override("font_outline_color", Color.BLACK)
	_msg.add_theme_constant_override("outline_size", 8)
	add_child(_msg)

	_dead_l = Label.new()
	_dead_l.set_anchors_preset(Control.PRESET_CENTER)
	_dead_l.offset_left = -300
	_dead_l.offset_right = 300
	_dead_l.offset_top = -40
	_dead_l.offset_bottom = 40
	_dead_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dead_l.add_theme_font_size_override("font_size", 36)
	_dead_l.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
	_dead_l.add_theme_color_override("font_outline_color", Color.BLACK)
	_dead_l.add_theme_constant_override("outline_size", 8)
	_dead_l.visible = false
	add_child(_dead_l)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -8
	add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	panel.add_child(hb)

	var tex = load("res://assets/ui/%s_portrait.png" % hero.def.icon)
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(96, 96)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(tr)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(260, 0)
	hb.add_child(vb)
	_name = Label.new()
	_name.text = hero.def.name
	_name.add_theme_color_override("font_color", hero.def.color)
	vb.add_child(_name)
	_hp = ProgressBar.new()
	_hp.custom_minimum_size = Vector2(260, 22)
	_hp.modulate = Color(0.4, 1, 0.5)
	vb.add_child(_hp)
	_mp = ProgressBar.new()
	_mp.custom_minimum_size = Vector2(260, 14)
	_mp.show_percentage = false
	_mp.modulate = Color(0.4, 0.6, 1)
	vb.add_child(_mp)
	_hp_l = Label.new()
	_hp_l.add_theme_font_size_override("font_size", 12)
	vb.add_child(_hp_l)

	var keys: Array = ["Q", "W", "E", "R"]
	for i in range(4):
		var s: Dictionary = hero.def.skills[i]
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(84, 84)
		slot.tooltip_text = "%s\n%s" % [s.name, s.desc]
		var icon = load("res://assets/ui/%s_%s.png" % [hero.def.icon, keys[i].to_lower()])
		if icon:
			var t := TextureRect.new()
			t.texture = icon
			t.set_anchors_preset(Control.PRESET_FULL_RECT)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			slot.add_child(t)
		var kl := Label.new()
		kl.text = keys[i]
		kl.position = Vector2(4, 0)
		kl.add_theme_font_size_override("font_size", 18)
		kl.add_theme_color_override("font_outline_color", Color.BLACK)
		kl.add_theme_constant_override("outline_size", 6)
		slot.add_child(kl)
		var nl := Label.new()
		nl.text = s.name
		nl.position = Vector2(2, 64)
		nl.size = Vector2(80, 20)
		nl.clip_text = true
		nl.add_theme_font_size_override("font_size", 10)
		nl.add_theme_color_override("font_outline_color", Color.BLACK)
		nl.add_theme_constant_override("outline_size", 5)
		slot.add_child(nl)
		var cl := Label.new()
		cl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cl.add_theme_font_size_override("font_size", 28)
		cl.add_theme_color_override("font_outline_color", Color.BLACK)
		cl.add_theme_constant_override("outline_size", 8)
		slot.add_child(cl)
		hb.add_child(slot)
		_slots.append(slot)
		_cd_labels.append(cl)

	_end = ColorRect.new()
	(_end as ColorRect).color = Color(0, 0, 0, 0.7)
	_end.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end.visible = false
	add_child(_end)
	var ev := VBoxContainer.new()
	ev.set_anchors_preset(Control.PRESET_CENTER)
	ev.offset_left = -200
	ev.offset_right = 200
	ev.offset_top = -80
	ev.offset_bottom = 80
	ev.add_theme_constant_override("separation", 16)
	_end.add_child(ev)
	_end_l = Label.new()
	_end_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_l.add_theme_font_size_override("font_size", 48)
	ev.add_child(_end_l)
	var b := Button.new()
	b.text = "Jogar de novo"
	b.custom_minimum_size = Vector2(0, 50)
	b.pressed.connect(func(): game.restart())
	ev.add_child(b)


func msg(t: String) -> void:
	if _msg == null:
		return
	_msg.text = t
	_msg_t = 3.0


func show_end(win: bool) -> void:
	_end.visible = true
	_end_l.text = "VITÓRIA!" if win else "DERROTA"
	_end_l.add_theme_color_override("font_color", Color(0.5, 1, 0.5) if win else Color(1, 0.4, 0.4))


func _process(delta: float) -> void:
	if hero == null:
		return
	var t: int = int(game.time)
	_top.text = "Azul %d  x  %d Vermelho    %02d:%02d    (K/D/A: %d/%d/%d)" % [game.kills[1], game.kills[2], t / 60, t % 60, hero.kills, hero.deaths, hero.assists]
	_hp.max_value = hero.max_hp
	_hp.value = hero.hp
	_mp.max_value = hero.max_mana
	_mp.value = hero.mana
	var sh: String = ("  (+%d escudo)" % int(hero.shield)) if hero.shield > 0.0 else ""
	_hp_l.text = "HP %d/%d   Mana %d/%d%s" % [hero.hp, hero.max_hp, hero.mana, hero.max_mana, sh]
	for i in range(4):
		var cd: float = hero.cds[i]
		_cd_labels[i].text = "" if cd <= 0.0 else str(int(ceil(cd)))
		var ready: bool = cd <= 0.0 and hero.mana >= hero.def.skills[i].mana
		_slots[i].modulate = Color(1, 1, 1) if ready else Color(0.45, 0.45, 0.5)
	if _msg_t > 0.0:
		_msg_t -= delta
		if _msg_t <= 0.0:
			_msg.text = ""
	_dead_l.visible = hero.dead and not game.over
	if hero.dead:
		_dead_l.text = "Renascendo em %d..." % int(ceil(hero.respawn_t))
