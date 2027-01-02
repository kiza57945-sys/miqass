extends Control

const Stage := preload("res://scripts/stage.gd")
const Projects := preload("res://scripts/projects.gd")
var project_id := ""
var main: Control
var source := ""
var start_tab := ""
var tabs: HBoxContainer
var _ids := ["adjust", "erase", "ai", "layers", "text", "sticker", "crop", "fx"]
var stage := Stage.new()
var img: Image
var tex: ImageTexture
var undo: Array[Image] = []
var original: ImageTexture
var before_view := ColorRect.new()
var mode := 0 # 0 لا شيء، 1 ممحاة، 2 إزالة سريعة، 3 إزالة عنصر
var mask: Image
var backup: Image
var ai_box: VBoxContainer
var _bars := {}
const MASK_COLOR := Color(0.95, 0.2, 0.15)
var radius := 30.0
var panel := VBoxContainer.new()
var _last_brush := 0

func _ready() -> void:
	if project_id == "":
		project_id = Projects.new_id()
		img = Media.load_image(source)
	else:
		img = Media.load_image("%s/%s.source.png" % [Projects.DIR, project_id])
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
	top.add_child(UI.icon_button("arrow-right", _leave))
	var title := UI.label("تعديل الصورة", 24)
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UI.icon_button("undo-2", _undo))
	var compare := UI.icon_button("eye", func(): pass)
	compare.button_down.connect(before_view.show)
	compare.button_up.connect(before_view.hide)
	top.add_child(compare)
	top.add_child(UI.icon_button("save", save_project.bind(true)))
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
		["sparkles", "ذكاء", _tab.bind("ai")],
		["image", "صور", _tab.bind("layers")],
		["type", "نص", _tab.bind("text")],
		["sticker", "ملصقات", _tab.bind("sticker")],
		["crop", "قص", _tab.bind("crop")],
		["aperture", "مؤثرات", _tab.bind("fx")]])
	inner.add_child(tabs)
	v.add_child(sheet)
	stage.brush_cb = _brush
	# «قبل»: الصورة الأصلية فوق المعاينة ما دام زر العين مضغوطاً
	original = ImageTexture.create_from_image(img)
	before_view.color = UI.BG
	before_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	before_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	var before := TextureRect.new()
	before.texture = original
	before.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	before.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	before.set_anchors_preset(Control.PRESET_FULL_RECT)
	before_view.add_child(before)
	before_view.hide()
	stage.add_child(before_view)
	AI.progress.connect(_on_ai_progress)
	AI.finished.connect(func(_i, _ok): _fill_ai())
	_show_image()
	var data := Projects.read(project_id)
	if not data.is_empty():
		Projects.apply_stage(stage, data.get("stage", {}))
	var first := start_tab if _ids.has(start_tab) else "adjust"
	UI.select_tab(tabs, _ids.find(first))
	_tab(first)

func save_project(notify := false) -> void:
	if img == null or _busy:
		return
	DirAccess.make_dir_recursive_absolute(Projects.DIR)
	var ok := img.save_png("%s/%s.source.png" % [Projects.DIR, project_id]) == OK
	ok = ok and Projects.write(project_id, {"kind": "photo", "stage": Projects.stage_data(stage)}, img)
	if notify:
		UI.toast("حُفظ المشروع ✓" if ok else "تعذّر الحفظ")

func _leave() -> void:
	# لا نحفظ صورة لم يُعدَّل عليها شيء
	if not undo.is_empty() or not stage.items.is_empty() or FileAccess.file_exists("%s/%s.json" % [Projects.DIR, project_id]):
		save_project()
	main.go_home()

func _draw() -> void:
	UI.backdrop(self, size)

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
		"layers":
			var layers: VBoxContainer = stage.image_tools()
			layers.add_child(stage._item_tools())
			return layers
		"text": return stage.text_tools()
		"sticker": return stage.sticker_tools()
		"ai": return _ai_tab()
	var box := VBoxContainer.new()
	if tab == "erase":
		box.add_child(UI.strip([["ممحاة شفافة", _set_mode.bind(1), "eraser"],
			["إزالة سريعة", _set_mode.bind(2), "zap"], ["إزالة عنصر", _set_mode.bind(3), "lasso-select"]]))
		box.add_child(UI.slider("حجم الفرشاة", 8, 90, radius, func(x): radius = x))
		box.add_child(UI.strip([["طبّق الإزالة", _ai_apply, "check"], ["مسح التحديد", _clear_mask, "rotate-ccw"]]))
		var hint := UI.label("«إزالة عنصر»: لوّن العنصر ثم اضغط «طبّق الإزالة»", 20, UI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hint)
	elif tab == "crop":
		box.add_child(UI.strip([["تدوير", _rotate, "rotate-cw"], ["عكس", _flip, "mirror-rectangular"], ["1:1", _crop.bind(1.0), "square"],
			["9:16", _crop.bind(9.0 / 16.0), "rectangle-vertical"], ["16:9", _crop.bind(16.0 / 9.0), "rectangle-horizontal"], ["4:5", _crop.bind(0.8), "rectangle-vertical"]]))
	else:
		var list := []
		for i in Stage.FX_NAMES.size():
			list.append([Stage.FX_NAMES[i], stage.set_param.bind("fx", i), "aperture"])
		box.add_child(UI.strip(list))
		box.add_child(UI.label("الإطارات", 20, UI.MUTED))
		var frames := []
		for i in stage.decor.FRAMES.size():
			frames.append([stage.decor.FRAMES[i], _frame.bind(i), "square"])
		box.add_child(UI.strip(frames))
		box.add_child(stage.look_tools())
	return box

func _frame(i: int) -> void:
	stage.decor.frame = i
	stage.decor.queue_redraw()

func _set_mode(m: int) -> void:
	mode = m
	stage.brush = true

func _push_undo() -> void:
	undo.append(img.duplicate())
	if undo.size() > 8:
		undo.pop_front()

func _undo() -> void:
	if backup != null:
		_clear_mask()
		return
	if not undo.is_empty():
		img = undo.pop_back()
		_show_image()

func _brush(p: Vector2) -> void:
	if _busy:
		return
	if mode == 3:
		_paint_mask(p)
		return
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

func _paint_mask(p: Vector2) -> void:
	if mask == null or mask.get_size() != img.get_size():
		mask = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_L8)
		backup = img.duplicate()
	var r := int(radius * maxf(1.0, img.get_width() / 720.0))
	var c := Vector2i(p)
	var bounds := Rect2i(Vector2i.ZERO, img.get_size())
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var q := c + Vector2i(x, y)
			if x * x + y * y > r * r or not bounds.has_point(q):
				continue
			if mask.get_pixelv(q).r > 0.5:
				continue
			mask.set_pixelv(q, Color.WHITE)
			img.set_pixelv(q, img.get_pixelv(q).lerp(MASK_COLOR, 0.5))
	tex.update(img)

func _clear_mask() -> void:
	if backup != null:
		img = backup
		_show_image()
	mask = null
	backup = null

var _busy := false

func _wait(text: String) -> Node:
	_busy = true
	var l := UI.loading(text, false)
	var tw := l.create_tween()
	tw.tween_method(l.set_progress.bind("يعمل على جهازك"), 0.0, 0.95, 12.0)
	return l

func _ai_apply() -> void:
	if _busy:
		return
	if mask == null or backup == null:
		UI.toast("لوّن العنصر بالفرشاة أولاً (إزالة عنصر)")
		return
	var src := backup
	var m := mask
	mask = null
	backup = null
	img = src
	_push_undo()
	var l := _wait("إزالة العنصر")
	var res: Array = await AI.inpaint(src, m)
	l.queue_free()
	_busy = false
	img = res[0]
	_show_image()
	UI.toast("تمت الإزالة ✓" if res[1] else "إزالة تقريبية، حمّل حزمة الممحاة لنتيجة أدق")

func _ai_bg() -> void:
	if _busy:
		return
	_clear_mask()
	_push_undo()
	var l := _wait("حذف الخلفية")
	var res: Array = await AI.remove_bg(img)
	l.queue_free()
	_busy = false
	img = res[0]
	_show_image()
	UI.toast("تم حذف الخلفية ✓" if res[1] else "حذف تقريبي، حمّل حزمة الخلفية لنتيجة أدق")

## Real-ESRGAN: يوضّح الصور الصغيرة أو الضعيفة ويكبّرها
func _ai_enhance() -> void:
	if _busy:
		return
	if not AI.has("sr"):
		UI.toast("حمّل حزمة «تحسين الجودة» من الأسفل أولاً (5 MB)")
		return
	_clear_mask()
	var before := img.duplicate()
	_busy = true
	var l := UI.loading("تحسين الجودة", false)
	var res: Array = await AI.upscale(img, func(p): l.set_progress(p, "يعمل على جهازك"))
	l.queue_free()
	_busy = false
	if res[0] == null:
		UI.toast("تعذّر التحسين، جرّب صورة أصغر")
		return
	undo.append(before)
	img = res[0]
	var big := maxi(img.get_width(), img.get_height())
	if big > 3072:
		var k := 3072.0 / big
		img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
	_show_image()
	UI.toast("صارت الصورة %d×%d ✓" % [img.get_width(), img.get_height()])

## يقيس السطوع والتباين ويضبط الفلاتر تلقائياً
func _auto_fix() -> void:
	var small: Image = img.duplicate()
	small.resize(64, maxi(1, 64 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	var d := small.get_data()
	var n := d.size() / 4
	var sum := 0.0
	var sq := 0.0
	var sat := 0.0
	for i in n:
		var r := d[i * 4] / 255.0
		var g := d[i * 4 + 1] / 255.0
		var b := d[i * 4 + 2] / 255.0
		var y := 0.299 * r + 0.587 * g + 0.114 * b
		sum += y
		sq += y * y
		sat += maxf(r, maxf(g, b)) - minf(r, minf(g, b))
	var mean := sum / n
	var sd := sqrt(maxf(sq / n - mean * mean, 0.0))
	stage.set_param("brightness", clampf((0.48 - mean) * 0.6, -0.2, 0.25))
	stage.set_param("contrast", clampf(1.0 + (0.24 - sd) * 1.6, 0.9, 1.4))
	stage.set_param("saturation", clampf(1.15 - (sat / n - 0.25) * 0.8, 0.95, 1.4))
	var old: Node = panel.get_node_or_null("adjust")
	if old:
		old.queue_free()
		old.name = "adjust_old"
	UI.toast("طُبّق التحسين التلقائي. عدّله من «ضبط»")

func _ai_tab() -> Control:
	ai_box = VBoxContainer.new()
	ai_box.add_theme_constant_override("separation", 10)
	_fill_ai()
	return ai_box

func _fill_ai() -> void:
	if ai_box == null or not is_instance_valid(ai_box):
		return
	for c in ai_box.get_children():
		c.queue_free()
	_bars.clear()
	ai_box.add_child(UI.strip([["تحسين الجودة ×4", _ai_enhance, "sparkles"], ["تحسين تلقائي", _auto_fix, "wand-sparkles"]]))
	ai_box.add_child(UI.strip([["حذف الخلفية", _ai_bg, "scan-line"], ["إزالة عنصر", func(): UI.select_tab(tabs, 1); _tab("erase"); _set_mode(3), "lasso-select"]]))
	for id in AI.MODELS:
		var m: Dictionary = AI.MODELS[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UI.box(UI.CARD, 20, Color(UI.GOLD, 0.25), 1))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UI.label("حزمة " + m["name"], 24))
		var ready: bool = AI.has(id)
		var status := "جاهز · يعمل بلا إنترنت" if ready else "غير محمّل · %d MB" % m["mb"]
		col.add_child(UI.label(status, 19, UI.GOLD if ready else UI.MUTED))
		h.add_child(col)
		if ready:
			h.add_child(UI.button("حذف", AI.remove_model.bind(id), UI.CARD2))
		elif AI.is_downloading():
			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(150, 20)
			bar.max_value = 1.0
			bar.show_percentage = false
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_bars[id] = bar
			h.add_child(bar)
		else:
			h.add_child(UI.button("تحميل", AI.download.bind(id), UI.ACCENT, "download"))
		ai_box.add_child(card)
	if not AI.engine():
		ai_box.add_child(UI.label("الأدوات الدقيقة تعمل على أندرويد فقط", 19, UI.MUTED))
	else:
		ai_box.add_child(UI.label("الحزم اختيارية، تُحمَّل مرة واحدة ثم تعمل بلا إنترنت", 19, UI.MUTED))

func _on_ai_progress(id: String, frac: float) -> void:
	if _bars.has(id) and is_instance_valid(_bars[id]):
		_bars[id].value = frac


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
