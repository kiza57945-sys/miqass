extends Control

const Packs := preload("res://scripts/packs.gd")
var edit_page: VBoxContainer
var templates_page: ScrollContainer

var main: Control

func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 36
	v.offset_right = -36
	v.offset_top = 64
	v.offset_bottom = -130
	v.add_theme_constant_override("separation", 30)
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

	edit_page = VBoxContainer.new()
	edit_page.add_theme_constant_override("separation", 30)
	v.add_child(edit_page)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 18)
	cards.add_child(_card("مشروع جديد", "ابدأ من فيديو", "clapperboard", true, "video", ""))
	cards.add_child(_card("تعديل صورة", "من المعرض", "image", false, "photo", ""))
	edit_page.add_child(cards)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var tools := [
		["scissors", "قص سريع", "video", "speed"], ["aperture", "تأثيرات", "video", "fx"],
		["type", "نصوص متحركة", "video", "text"], ["sticker", "ملصقات", "video", "sticker"],
		["sliders-horizontal", "ضبط الصورة", "photo", "adjust"], ["eraser", "مسح عناصر", "photo", "erase"],
		["crop", "قص وتدوير", "photo", "crop"], ["palette", "فلاتر", "video", "filters"],
	]
	for it in tools:
		grid.add_child(UI.tile(it[0], it[1], _pick.bind(it[2], it[3]), 170))
	edit_page.add_child(grid)

	templates_page = _templates()
	v.add_child(templates_page)
	templates_page.hide()

	var nav := UI.tabbar([
		["scissors", "تحرير", _page.bind(false)],
		["clapperboard", "القوالب", _page.bind(true)]])
	nav.anchor_top = 1.0
	nav.anchor_bottom = 1.0
	nav.anchor_right = 1.0
	nav.offset_top = -112
	nav.offset_bottom = -12
	nav.offset_left = 24
	nav.offset_right = -24
	add_child(nav)

func _page(templates: bool) -> void:
	edit_page.visible = not templates
	templates_page.visible = templates

func _templates() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	sc.add_child(col)
	for section in [["صناع المحتوى", Packs.CREATOR], ["التاريخ والوثائقيات", Packs.HISTORY]]:
		col.add_child(UI.label(section[0], 28, UI.GOLD))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		for t in section[1]:
			var b := UI.button(t["t"], _use_template.bind(t))
			b.custom_minimum_size.y = 120
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			grid.add_child(b)
		col.add_child(grid)
	return sc

func _use_template(t: Dictionary) -> void:
	Media.pick("video", func(path):
		main.pending_template = t
		main.open_editor("video", path, "text"))

func _card(title: String, sub: String, icon_name: String, gold: bool, kind: String, tab: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = 240
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UI.GOLD if gold else Color(UI.TEXT, 0.5)
	for state in ["normal", "hover", "pressed", "focus"]:
		var st := UI.box(Color("1c1608") if gold else UI.CARD, 30, col, 2)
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

func _draw() -> void:
	UI.backdrop(self, size)
