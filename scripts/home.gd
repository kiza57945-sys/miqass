extends Control

const Packs := preload("res://scripts/packs.gd")
const Trends := preload("res://scripts/trends.gd")
const Projects := preload("res://scripts/projects.gd")
var projects_page: ScrollContainer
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

	projects_page = ScrollContainer.new()
	projects_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	projects_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(projects_page)
	_fill_projects()
	projects_page.hide()

	var nav := UI.tabbar([
		["scissors", "تحرير", _page.bind(0)],
		["clapperboard", "القوالب", _page.bind(1)],
		["folder-open", "مشاريعي", _page.bind(2)]])
	nav.anchor_top = 1.0
	nav.anchor_bottom = 1.0
	nav.anchor_right = 1.0
	nav.offset_top = -112
	nav.offset_bottom = -12
	nav.offset_left = 24
	nav.offset_right = -24
	add_child(nav)

func _page(page: int) -> void:
	edit_page.visible = page == 0
	templates_page.visible = page == 1
	projects_page.visible = page == 2

func _fill_projects() -> void:
	for c in projects_page.get_children():
		if not c is ScrollBar:
			c.queue_free()
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	projects_page.add_child(col)
	var ids := Projects.ids()
	if ids.is_empty():
		col.add_child(UI.label("لا توجد مشاريع محفوظة", 26, UI.MUTED))
	for id in ids:
		var data := Projects.read(id)
		if data.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var when := Time.get_datetime_dict_from_unix_time(int(data.get("saved", 0)) + int(Time.get_time_zone_from_system().bias) * 60)
		var kind: String = data.kind
		var open := UI.button("%s  %02d/%02d  %02d:%02d" % ["فيديو" if kind == "video" else "صورة", when.day, when.month, when.hour, when.minute],
			func(): main.open_editor(kind, "", "", id), UI.CARD, "clapperboard" if kind == "video" else "image")
		open.custom_minimum_size.y = 150
		open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var thumb := Image.load_from_file("%s/%s.png" % [Projects.DIR, id])
		if thumb:
			open.icon = ImageTexture.create_from_image(thumb)
			open.add_theme_constant_override("icon_max_width", 120)
			for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
				open.add_theme_color_override(k, Color.WHITE)
		row.add_child(open)
		var trash := UI.icon_button("trash", func(): pass)
		trash.pressed.connect(_confirm_delete.bind(trash, id))
		row.add_child(trash)
		col.add_child(row)

## الضغطة الأولى تطلب التأكيد، والثانية تحذف
func _confirm_delete(button: Button, id: String) -> void:
	if button.text != "":
		Projects.remove(id)
		_fill_projects()
		return
	button.text = "تأكيد الحذف"
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(button):
		button.text = ""

func _templates() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	sc.add_child(col)
	col.add_child(UI.label("الرائجة", 28, UI.GOLD))
	var cards := GridContainer.new()
	cards.columns = 2
	cards.add_theme_constant_override("h_separation", 12)
	cards.add_theme_constant_override("v_separation", 12)
	for t in Trends.LIST:
		var card := UI.button(t["n"], _use_trend.bind(t), UI.CARD)
		card.icon = load("res://templates/%s.jpg" % t["id"])
		card.expand_icon = true
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		card.custom_minimum_size.y = 500
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			card.add_theme_color_override(k, Color.WHITE)
		cards.add_child(card)
	col.add_child(cards)
	for section in [["صناع المحتوى", Packs.CREATOR], ["التاريخ والوثائقيات", Packs.HISTORY]]:
		col.add_child(UI.label(section[0], 28, UI.GOLD))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		for t in section[1]:
			var b := UI.button(t["t"], _use_template.bind(t), UI.CARD, "type")
			b.custom_minimum_size.y = 120
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			grid.add_child(b)
		col.add_child(grid)
	return sc

func _use_trend(t: Dictionary) -> void:
	Media.pick("video", func(path):
		main.pending_trend = t
		main.open_editor("video", path, "edit"))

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
