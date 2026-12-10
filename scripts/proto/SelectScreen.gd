class_name SelectScreen
extends Control

signal chosen(hid: String)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.05, 0.12, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30
	root.offset_right = -30
	root.offset_top = 20
	root.offset_bottom = -20
	root.add_theme_constant_override("separation", 14)
	add_child(root)

	var title := Label.new()
	title.text = "LIGA DOS BABACAS 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.95, 0.85, 1))
	root.add_child(title)

	var sub := Label.new()
	sub.text = "Protótipo 3x3 – escolha seu personagem (os outros dois viram seus aliados bots)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(0.8, 0.75, 0.9))
	root.add_child(sub)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)

	for hid in HeroDB.ids():
		row.add_child(_card(hid))

	var help := Label.new()
	help.text = "Botão direito: mover/atacar   |   Botão esquerdo: atacar/ataque-mover   |   A: ataque-mover   |   S: parar   |   Q W E R: habilidades (miram no mouse)   |   Esc: voltar"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	root.add_child(help)


func _card(hid: String) -> Control:
	var d: Dictionary = HeroDB.get_def(hid)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var tex = load("res://assets/ui/%s_portrait.png" % d.icon)
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(0, 200)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(tr)

	var n := Label.new()
	n.text = "%s – %s" % [d.name, d.title]
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_font_size_override("font_size", 20)
	n.add_theme_color_override("font_color", d.color)
	vb.add_child(n)

	var r := Label.new()
	r.text = d.role
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(r)

	var keys: Array = ["Q", "W", "E", "R"]
	var txt: String = "Passiva: " + d.passive + "\n"
	for i in range(4):
		txt += "\n[%s] %s – %s" % [keys[i], d.skills[i].name, d.skills[i].desc]
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 13)
	vb.add_child(l)

	var b := Button.new()
	b.text = "Jogar de " + d.name
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(func(): chosen.emit(hid))
	vb.add_child(b)
	return panel
