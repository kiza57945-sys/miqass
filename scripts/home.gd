extends Control

var main: Control
var t := 0.0

func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 40
	v.offset_right = -40
	v.offset_top = 120
	v.add_theme_constant_override("separation", 22)
	add_child(v)
	var logo := TextureRect.new()
	logo.texture = UI.icon("scissors")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(130, 130)
	logo.modulate = UI.GOLD
	v.add_child(logo)
	v.add_child(UI.label("مِقَصّ", 84))
	v.add_child(UI.label("قُصّ… عدّل… أبهِر", 28, UI.MUTED))
	var gap := Control.new()
	gap.custom_minimum_size.y = 50
	v.add_child(gap)
	var cards := [
		_card("مشروع فيديو", "قص وتجميع، مؤثرات ترند، نصوص وملصقات متحركة، موسيقى", "clapperboard", UI.ACCENT, "video"),
		_card("تعديل صورة", "ضبط الألوان، مسح العناصر، قص، نصوص وملصقات", "image", UI.ACCENT2, "photo"),
	]
	for i in cards.size():
		var c: Control = cards[i]
		v.add_child(c)
		c.modulate.a = 0.0
		c.create_tween().tween_property(c, "modulate:a", 1.0, 0.5).set_delay(0.15 * i)

func _card(title: String, sub: String, icon_name: String, color: Color, kind: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = 210
	for state in ["normal", "hover", "pressed", "focus"]:
		var st := UI.box(color.darkened(0.35), 36)
		st.border_color = color
		st.set_border_width_all(3)
		st.shadow_color = Color(color, 0.45)
		st.shadow_size = 28
		b.add_theme_stylebox_override(state, st)
	b.pressed.connect(func(): Media.pick(kind, func(path): main.open_editor(kind, path)))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 28
	row.offset_right = -28
	row.add_theme_constant_override("separation", 24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := TextureRect.new()
	ic.texture = UI.icon(icon_name)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(110, 110)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l1 := UI.label(title, 40)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var l2 := UI.label(sub, 21, UI.MUTED)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [l1, l2]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	row.add_child(col)
	b.add_child(row)
	return b

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	UI.backdrop(self, size, t)
