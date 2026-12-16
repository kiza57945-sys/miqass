extends Control

const Stage := preload("res://scripts/stage.gd")
var main: Control
var source := ""
var start_tab := ""
var tabs: HBoxContainer
var _ids := ["adjust", "erase", "text", "sticker", "crop", "fx"]
var stage := Stage.new()
var img: Image
var tex: ImageTexture
var undo: Array[Image] = []
var mode := 0 # 0 لا شيء، 1 ممحاة، 2 إزالة عنصر
var radius := 30.0
var panel := VBoxContainer.new()
var _last_brush := 0

func _ready() -> void:
	img = Media.load_image(source)
	if img == null:
		UI.toast("الصيغ المدعومة: PNG و JPG و WEBP")
		main.go_home.call_deferred()
		return
	var k := minf(1.0, 2048.0 / maxi(img.get_width(), img.get_height()))
	if k < 1.0:
		img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 36
	v.offset_left = 12
	v.offset_right = -12
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := HBoxContainer.new()
	top.add_child(UI.icon_button("arrow-right", main.go_home))
	var title := UI.label("تعديل الصورة", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UI.icon_button("undo-2", _undo))
	top.add_child(UI.button("تصدير", _export, UI.ACCENT, "download"))
	v.add_child(top)
	v.add_child(stage)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UI.sheet())
	var inner := VBoxContainer.new()
	sheet.add_child(inner)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 340
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	inner.add_child(scroll)
	tabs = UI.tabbar([
		["sliders-horizontal", "ضبط", _tab.bind("adjust")],
		["eraser", "مسح", _tab.bind("erase")],
		["type", "نص", _tab.bind("text")],
		["sparkles", "ملصقات", _tab.bind("sticker")],
		["crop", "قص", _tab.bind("crop")],
		["wand-sparkles", "مؤثرات", _tab.bind("fx")]])
	inner.add_child(tabs)
	v.add_child(sheet)
	stage.brush_cb = _brush
	_show_image()
	var first := start_tab if _ids.has(start_tab) else "adjust"
	UI.select_tab(tabs, _ids.find(first))
	_tab(first)

func _draw() -> void:
	UI.backdrop(self, size, 0.0)

func _show_image() -> void:
	tex = ImageTexture.create_from_image(img)
	stage.media.texture = tex
	stage.set_canvas(img.get_size())

func _tab(tab: String) -> void:
	stage.brush = false
	for c in panel.get_children():
		c.hide()
	var box: Control = panel.get_node_or_null(tab)
	if box == null:
		box = _make_tab(tab)
		box.name = tab
		panel.add_child(box)
	box.show()
	stage.brush = tab == "erase" and mode > 0

func _make_tab(tab: String) -> Control:
	match tab:
		"adjust": return stage.adjust_tools()
		"text": return stage.text_tools()
		"sticker": return stage.sticker_tools()
	var box := VBoxContainer.new()
	if tab == "erase":
		box.add_child(UI.strip([["ممحاة شفافة", _set_mode.bind(1), "eraser"], ["إزالة عنصر", _set_mode.bind(2), "wand-sparkles"]]))
		box.add_child(UI.slider("حجم الفرشاة", 8, 90, radius, func(x): radius = x))
		box.add_child(UI.label("«إزالة عنصر» تملأ المكان من محيطه، وتناسب العناصر الصغيرة", 20, UI.MUTED))
	elif tab == "crop":
		box.add_child(UI.strip([["تدوير", _rotate, "rotate-cw"], ["عكس", _flip, "mirror-rectangular"], ["1:1", _crop.bind(1.0)],
			["9:16", _crop.bind(9.0 / 16.0)], ["16:9", _crop.bind(16.0 / 9.0)], ["4:5", _crop.bind(0.8)]]))
	else:
		var list := []
		for i in Stage.FX_NAMES.size():
			list.append([Stage.FX_NAMES[i], stage.set_param.bind("fx", i)])
		box.add_child(UI.strip(list))
		box.add_child(stage.look_tools())
	return box

func _set_mode(m: int) -> void:
	mode = m
	stage.brush = true

func _push_undo() -> void:
	undo.append(img.duplicate())
	if undo.size() > 8:
		undo.pop_front()

func _undo() -> void:
	if not undo.is_empty():
		img = undo.pop_back()
		_show_image()

func _brush(p: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_brush > 400:
		_push_undo()
	_last_brush = now
	var r := int(radius * maxf(1.0, img.get_width() / 720.0))
	var c := Vector2i(p)
	var bounds := Rect2i(Vector2i.ZERO, img.get_size())
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var q := c + Vector2i(x, y)
			if x * x + y * y > r * r or not bounds.has_point(q):
				continue
			if mode == 1:
				img.set_pixelv(q, Color(0, 0, 0, 0))
				continue
			# ملء بمزج لونَي حافتي الدائرة أفقياً وعمودياً
			var w := int(sqrt(r * r - y * y)) + 2
			var h := int(sqrt(r * r - x * x)) + 2
			var a := _px(c.x - w, q.y).lerp(_px(c.x + w, q.y), float(x + w) / (2 * w))
			var b := _px(q.x, c.y - h).lerp(_px(q.x, c.y + h), float(y + h) / (2 * h))
			img.set_pixelv(q, a.lerp(b, 0.5))
	tex.update(img)

func _px(x: int, y: int) -> Color:
	return img.get_pixel(clampi(x, 0, img.get_width() - 1), clampi(y, 0, img.get_height() - 1))

func _rotate() -> void:
	_push_undo()
	img.rotate_90(CLOCKWISE)
	_show_image()

func _flip() -> void:
	_push_undo()
	img.flip_x()
	tex.update(img)

func _crop(ratio: float) -> void:
	_push_undo()
	var w := img.get_width()
	var h := img.get_height()
	var nw := mini(w, int(h * ratio))
	var nh := mini(h, int(w / ratio))
	img = img.get_region(Rect2i((w - nw) / 2, (h - nh) / 2, nw, nh))
	_show_image()

func _process(_d: float) -> void:
	stage.set_time(Time.get_ticks_msec() / 1000.0)

func _export() -> void:
	set_process(false)
	# الملصقات المتحركة تُلتقط في وضعها المكتمل
	for it in stage.items:
		it.start = 0.0
	stage.set_time(100.0 if stage.mat.get_shader_parameter("fx") != 5 else 100.4)
	stage.back.hide()
	stage.vp.transparent_bg = true
	var out := await stage.snapshot()
	stage.back.show()
	stage.vp.transparent_bg = false
	set_process(true)
	Media.save_photo(out)
