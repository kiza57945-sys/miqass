extends Control

var main: Control
var t := 0.0
var play_icon: TextureRect

func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 36
	v.offset_right = -36
	v.offset_top = 64
	v.offset_bottom = -30
	v.add_theme_constant_override("separation", 22)
	add_child(v)

	var head := HBoxContainer.new()
	head.layout_direction = Control.LAYOUT_DIRECTION_LTR
	head.add_theme_constant_override("separation", 14)
	var logo := TextureRect.new()
	logo.texture = UI.icon("scissors")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(54, 54)
	logo.modulate = UI.GOLD
	head.add_child(logo)
	var name_label := Label.new()
	name_label.text = "Miqass"
	name_label.add_theme_font_override("font", UI.fonts["deco_cinzel"])
	name_label.add_theme_font_size_override("font_size", 48)
	name_label.add_theme_color_override("font_color", UI.GOLD)
	head.add_child(name_label)
	v.add_child(head)

	v.add_child(_hero())

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 18)
	cards.add_child(_card("مشروع جديد", "ابدأ من فيديو", "clapperboard", true, "video", ""))
	cards.add_child(_card("تعديل صورة", "من المعرض", "image", false, "photo", ""))
	v.add_child(cards)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var tools := [
		["scissors", "قص سريع", "video", "speed"], ["wand-sparkles", "تأثيرات", "video", "fx"],
		["type", "نصوص متحركة", "video", "text"], ["sticker", "ملصقات", "video", "sticker"],
		["sliders-horizontal", "ضبط الصورة", "photo", "adjust"], ["eraser", "مسح عناصر", "photo", "erase"],
		["crop", "قص وتدوير", "photo", "crop"], ["palette", "فلاتر", "video", "filters"],
	]
	for it in tools:
		grid.add_child(UI.tile(it[0], it[1], _pick.bind(it[2], it[3]), 140))
	v.add_child(grid)

	for c in [v.get_child(1), cards, grid]:
		c.modulate.a = 0.0
	var i := 0
	for c in [v.get_child(1), cards, grid]:
		c.create_tween().tween_property(c, "modulate:a", 1.0, 0.5).set_delay(0.12 * i)
		i += 1

func _hero() -> Control:
	var p := PanelContainer.new()
	var st := UI.box(UI.CARD, 34, Color(UI.GOLD, 0.55), 2)
	st.bg_color = Color("1c1608")
	st.shadow_color = Color(UI.GOLD, 0.18)
	st.shadow_size = 30
	st.set_content_margin_all(26)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size.y = 290
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	var l1 := UI.label("صمم فيديوهات", 38)
	var l2 := UI.label("احترافية", 64, UI.GOLD)
	l2.add_theme_font_override("font", UI.font_black)
	var l3 := UI.label("بأدوات متطورة", 24, UI.MUTED)
	for l in [l1, l2, l3]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(l)
	var go := UI.button("ابدأ الآن", _pick.bind("video", ""), UI.ACCENT, "arrow-left")
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	col.add_child(go)
	row.add_child(col)
	var art := Control.new()
	art.custom_minimum_size = Vector2(230, 230)
	var film := TextureRect.new()
	film.texture = UI.icon("film")
	film.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	film.set_anchors_preset(Control.PRESET_FULL_RECT)
	film.modulate = Color(UI.GOLD, 0.28)
	art.add_child(film)
	play_icon = TextureRect.new()
	play_icon.texture = UI.icon("play")
	play_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	play_icon.custom_minimum_size = Vector2(96, 96)
	play_icon.size = Vector2(96, 96)
	play_icon.position = Vector2(67, 67)
	play_icon.pivot_offset = Vector2(48, 48)
	play_icon.modulate = UI.GOLD
	art.add_child(play_icon)
	var tw := play_icon.create_tween().set_loops()
	tw.tween_property(play_icon, "scale", Vector2(1.15, 1.15), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(play_icon, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	row.add_child(art)
	p.add_child(row)
	return p

func _card(title: String, sub: String, icon_name: String, gold: bool, kind: String, tab: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = 200
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UI.GOLD if gold else Color(UI.TEXT, 0.5)
	for state in ["normal", "hover", "pressed", "focus"]:
		var st := UI.box(Color("1c1608") if gold else UI.CARD, 30, col, 2)
		st.shadow_color = Color(UI.GOLD, 0.25) if gold else Color(0, 0, 0, 0.4)
		st.shadow_size = 22
		b.add_theme_stylebox_override(state, st)
	b.pressed.connect(_pick.bind(kind, tab))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := TextureRect.new()
	ic.texture = UI.icon(icon_name)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(84, 84)
	ic.modulate = UI.GOLD if gold else UI.TEXT
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	var l1 := UI.label(title, 32)
	var l2 := UI.label(sub, 21, UI.MUTED)
	for l in [l1, l2]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	b.add_child(v)
	return b

func _pick(kind: String, tab: String) -> void:
	Media.pick(kind, func(path): main.open_editor(kind, path, tab))

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	UI.backdrop(self, size, t)
