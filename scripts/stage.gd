extends Control
## لوحة المعاينة: SubViewport بدقة التصدير، نفسها تُصوَّر عند الحفظ

const Packs := preload("res://scripts/packs.gd")
const Overlay := preload("res://scripts/overlay.gd")
signal selected(item)

const PRESETS := {
	"أصلي": [0.0, 1.0, 1.0, 0.0, 0.0],
	"سينما": [-0.03, 1.2, 0.85, 0.35, 0.6],
	"حيوي": [0.03, 1.12, 1.5, 0.1, 0.0],
	"أبيض وأسود": [0.0, 1.25, 0.0, 0.0, 0.3],
	"دافئ": [0.02, 1.0, 1.1, 0.8, 0.0],
	"بارد": [0.0, 1.05, 0.95, -0.8, 0.0],
	"قديم": [0.05, 0.85, 0.5, 0.6, 0.7],
	"صيفي": [0.06, 1.08, 1.3, 0.55, 0.0],
	"ناعم": [0.08, 0.88, 0.95, 0.15, 0.0],
	"ليلي": [-0.12, 1.2, 0.8, -0.6, 0.55],
	"باهت": [0.07, 0.8, 0.65, 0.0, 0.0],
	"ذهبي": [0.04, 1.1, 1.15, 1.0, 0.25],
	"تيل وبرتقالي": [0.0, 1.25, 1.35, -0.25, 0.3],
	"صحراء": [0.05, 1.05, 0.85, 0.9, 0.15],
	"غابة": [-0.04, 1.15, 1.25, -0.35, 0.35],
	"نيون": [0.02, 1.35, 1.8, -0.2, 0.2],
	"فجر": [0.09, 0.95, 1.05, 0.45, 0.0],
	"دراما": [-0.08, 1.5, 0.75, 0.1, 0.75],
	"حليبي": [0.14, 0.82, 0.8, 0.2, 0.0],
	"كوداك": [0.03, 1.12, 1.2, 0.65, 0.25],
	"بولارويد": [0.08, 0.9, 0.85, 0.35, 0.3],
	"ليل أزرق": [-0.08, 1.25, 0.9, -0.85, 0.5],
	"وردي": [0.05, 1.0, 1.25, 0.3, 0.1],
	"أبيض ناصع": [0.18, 1.1, 0.9, 0.0, 0.0],
	"سايبربانك": [-0.04, 1.4, 1.6, -0.5, 0.35],
}
const PRESET_PARAMS := ["brightness", "contrast", "saturation", "warmth", "vignette"]
const FX_NAMES := ["بدون", "Glitch", "VHS", "RGB", "بكسل", "وميض", "مرآة", "اهتزاز", "نبض", "فيلم قديم", "زووم ضبابي", "تسريب ضوء", "ثلج", "تموج", "أربع نسخ"]

var vp := SubViewport.new()
var back := ColorRect.new()
const Animated := preload("res://scripts/animated.gd")
const Stickers := preload("res://scripts/stickers.gd")
var captions := preload("res://scripts/caption_view.gd").new()
var decor := preload("res://scripts/decor.gd").new()
var fill := TextureRect.new() # خلفية مموهة تملأ الفراغ حول الفيديو
var media := TextureRect.new()
var mat := ShaderMaterial.new()
var view := TextureRect.new()
var items: Array = []
var current: Node2D
var time := 0.0
var brush := false
var brush_cb := Callable()
var _drag := false
var add_video_cb := Callable()

func _init() -> void:
	# اللوحة دائماً من اليسار لليمين، وإلا عكست الواجهة العربية موضع الصورة وأزاحتها
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	back.layout_direction = Control.LAYOUT_DIRECTION_LTR
	media.layout_direction = Control.LAYOUT_DIRECTION_LTR
	vp.size = Vector2i(720, 1280)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	back.color = Color.BLACK
	mat.shader = load("res://shaders/media.gdshader")
	media.material = mat
	media.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	media.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fill.layout_direction = Control.LAYOUT_DIRECTION_LTR
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fill.modulate = Color(0.55, 0.55, 0.55)
	fill.hide()
	vp.add_child(back)
	vp.add_child(fill)
	vp.add_child(media)
	vp.add_child(captions)
	vp.add_child(decor)
	add_child(vp)
	view.texture = vp.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.gui_input.connect(_input_view)
	add_child(view)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_canvas(Vector2i(720, 1280))

func set_canvas(s: Vector2i) -> void:
	vp.size = s
	back.position = Vector2.ZERO
	back.size = s
	fill.position = Vector2.ZERO
	fill.size = s
	captions.layout(s)
	decor.size = s
	media.position = Vector2.ZERO
	media.size = s
	media.pivot_offset = Vector2(s) / 2

## صورة مصغرة جداً تُكبَّر فتبدو مموهة
func set_fill(image: Image) -> void:
	var small: Image = image.duplicate()
	small.resize(24, maxi(1, 24 * image.get_height() / image.get_width()), Image.INTERPOLATE_LANCZOS)
	fill.texture = ImageTexture.create_from_image(small)

func _param(n: String) -> float:
	var v = mat.get_shader_parameter(n)
	return 0.0 if v == null else float(v)

func set_param(n: String, v) -> void:
	mat.set_shader_parameter(n, v)

func _spawn(it: Node2D) -> Node2D:
	it.base_pos = Vector2(vp.size) / 2
	it.start = time
	vp.add_child(it)
	vp.move_child(captions, -1)
	vp.move_child(decor, -1)
	items.append(it)
	select(it)
	it.apply_time(time)
	return it

func add_item(text: String) -> Node2D:
	var it: Node2D = Overlay.new()
	it.text = text
	it.anim = Overlay.DECOS[0]["anim"]
	return _spawn(it)

## سطر آية: نص ملفوف بخط قرآني يظهر في وقته فقط
func add_quran_line(text: String, start: float, length: float, opt: Dictionary) -> void:
	var it: Node2D = Overlay.new()
	it.text = text
	for i in Overlay.DECOS.size():
		if Overlay.DECOS[i]["n"] == "آية":
			it.style = i
	it.anim = 5
	it.quran = true
	it.qfont = opt["font"]
	it.custom = true
	it.color = opt["color"]
	var k := clampf(1.25 - text.length() / 260.0, 0.5, 1.0) * minf(vp.size.x, vp.size.y * 0.75) / 720.0
	it.base_scale = k
	it.wrap = vp.size.x * 0.86 / k # العرض بوحدات العنصر قبل التكبير
	_spawn(it)
	it.start = start
	it.length = length
	it.base_pos = Vector2(vp.size) / 2.0
	it.apply_time(time)

func remove_quran() -> void:
	for it in items.duplicate():
		if it.quran:
			items.erase(it)
			it.queue_free()
	current = null

func add_template(t: Dictionary) -> Node2D:
	var it: Node2D = Overlay.new()
	it.text = t["t"]
	var idx := 0
	for i in Overlay.DECOS.size():
		if Overlay.DECOS[i]["n"] == t["d"]:
			idx = i
	it.style = idx
	it.anim = t["a"]
	_spawn(it)
	it.base_pos = Vector2(vp.size.x * 0.5, vp.size.y * t["y"])
	it.apply_time(time)
	return it

func add_icon(icon_name: String) -> Node2D:
	var it: Node2D = Overlay.new()
	it.icon_name = icon_name
	if icon_name.begins_with("st:") or icon_name.begins_with("an:"):
		it.color = Color.WHITE
	it.anim = 2
	return _spawn(it)

## يضيف صورة كطبقة فوق الصورة أو الفيديو
func add_image(path: String) -> void:
	var img: Image = Media.load_image(path)
	if img == null:
		UI.toast("تعذر قراءة الصورة")
		return
	var it := add_icon("img:" + _keep_layer(img))
	it.color = Color.WHITE
	it.anim = 0
	it.base_scale = minf(vp.size.x, vp.size.y) * 0.6 / 360.0
	it.refresh()
	it.apply_time(time)

## يضيف فيديو فوق الفيديو أو الصورة، يبدأ عند المؤشر ويدور بصوته
func add_video(path: String, duration: float) -> void:
	var it := add_icon("vid:" + path)
	it.color = Color.WHITE
	it.anim = 0
	it.length = duration
	it.base_scale = minf(vp.size.x, vp.size.y) * 0.5 / 360.0
	it.refresh()
	it.apply_time(time)

func _keep_layer(img: Image) -> String:
	var k := 1024.0 / maxi(img.get_width(), img.get_height())
	if k < 1.0:
		img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute("user://layers")
	var file := "user://layers/%d.png" % Time.get_ticks_usec()
	img.save_png(file)
	return file

func _selected_image() -> bool:
	if current and current.icon_name.begins_with("img:"):
		return true
	UI.toast("اضغط على الصورة المضافة أولاً")
	return false

func _shape(shape: String) -> void:
	if not _selected_image():
		return
	current.icon_name = current.icon_name.get_slice("#", 0) + ("" if shape == "" else "#" + shape)
	current.refresh()
	current.apply_time(time)

func _cutout() -> void:
	if not _selected_image():
		return
	var it := current
	var source := Image.load_from_file(it.icon_name.substr(4).get_slice("#", 0))
	source.convert(Image.FORMAT_RGBA8)
	UI.toast("نزيل الخلفية…")
	var res: Array = await AI.remove_bg(source)
	if is_instance_valid(it) and res[0]:
		it.icon_name = "img:" + _keep_layer(res[0])
		it.refresh()
		it.apply_time(time)

## أزرار الصور المضافة
func image_tools(video := false) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(UI.strip([
		["صورة من المعرض", func(): Media.pick("image", add_image), "image"],
		["صورة من المكتبة", func(): get_tree().current_scene.open_library(add_image), "library-big"]]))
	if video and add_video_cb.is_valid():
		box.add_child(UI.strip([["فيديو فوق الفيديو", func(): Media.pick("video", add_video_cb), "film"]]))
		box.add_child(UI.slider("صوت الفيديو المضاف", 0.0, 2.0, 1.0, func(v): _change("vol", v)))
	box.add_child(UI.strip([["أصلية", _shape.bind(""), "square"], ["دائرية", _shape.bind("circle"), "target"],
		["حواف ناعمة", _shape.bind("round"), "square"], ["إطار أبيض", _shape.bind("frame"), "square"],
		["إزالة الخلفية", _cutout, "scan-line"]]))
	if video:
		box.add_child(UI.strip([["أضف مفتاح حركة", _add_key, "plus"], ["مسح المفاتيح", _clear_keys, "trash"]]))
		var hint := UI.label("للتحريك: ضع العنصر وأضف مفتاحاً، ثم قدّم الزمن وانقله وأضف مفتاحاً آخر", 18, UI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hint)
	return box

func _add_key() -> void:
	if current:
		current.add_key(time)
		UI.toast("مفتاح %d" % current.kf.size())
	else:
		UI.toast("اضغط على العنصر أولاً")

func _clear_keys() -> void:
	if current:
		current.kf = []

func select(it: Node2D) -> void:
	current = it
	for o in items:
		o.selected = o == it
		o.queue_redraw()
	selected.emit(it)

func remove_current() -> void:
	if current:
		items.erase(current)
		current.queue_free()
		current = null

func set_time(t: float) -> void:
	time = t
	mat.set_shader_parameter("t", t)
	decor.time = t
	decor.queue_redraw()
	for it in items:
		it.apply_time(t)

## تحويل لمسة الشاشة إلى إحداثيات اللوحة
func to_canvas(p: Vector2) -> Vector2:
	var s := Vector2(vp.size)
	var k := minf(view.size.x / s.x, view.size.y / s.y)
	return (p - (view.size - s * k) / 2) / k

func _input_view(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
		if e.pressed and not brush:
			var p := to_canvas(e.position)
			for i in range(items.size() - 1, -1, -1):
				var it: Node2D = items[i]
				if it.visible and Rect2(it.position - it.half_size(), it.half_size() * 2).has_point(p):
					select(it)
					break
		elif e.pressed and brush:
			brush_cb.call(to_canvas(e.position))
	elif e is InputEventMouseMotion and _drag:
		if brush:
			brush_cb.call(to_canvas(e.position))
		elif current:
			current.base_pos = to_canvas(e.position)
			current.apply_time(time)

func snapshot() -> Image:
	for o in items:
		o.selected = false
		o.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	if current:
		current.selected = true
		current.queue_redraw()
	return img

func _anim_strip() -> ScrollContainer:
	var anims := []
	for i in Overlay.ANIMS.size():
		anims.append([Overlay.ANIMS[i], _change.bind("anim", i), "activity"])
	return UI.strip(anims)

func _timing_items(video: bool) -> Array:
	var list := [["حذف", remove_current, "trash"]]
	if video:
		list += [["يبدأ هنا", _mark_start, "timer"], ["ينتهي هنا", _mark_end, "timer"]]
	return list

func _size_sliders(box: VBoxContainer) -> void:
	box.add_child(UI.slider("الحجم", 0.3, 4.0, 1.0, func(v): _change("base_scale", v)))
	box.add_child(UI.slider("التدوير", -PI, PI, 0.0, func(v): _change("base_rot", v)))

func _deco_strip(lang: String) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = 96
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	for i in Overlay.DECOS.size():
		var d: Dictionary = Overlay.DECOS[i]
		if d["lang"] != lang:
			continue
		var b := UI.button(d["sample"], _change.bind("style", i))
		b.custom_minimum_size = Vector2(190, 84)
		b.add_theme_font_override("font", UI.fonts[d["font"]])
		b.add_theme_font_size_override("font_size", 38)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, d["color"])
		row.add_child(b)
	return sc

## أدوات النص: زخرفات إنجليزية وعربية متحركة
func text_tools(video := false) -> VBoxContainer:
	var box := VBoxContainer.new()
	var edit := LineEdit.new()
	edit.placeholder_text = "اكتب النص هنا"
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.custom_minimum_size.y = 70
	edit.text_changed.connect(func(s): _change("text", s))
	box.add_child(edit)
	selected.connect(func(it): edit.text = it.text)
	box.add_child(UI.strip([["نص جديد", func(): add_item("Miqass"), "plus"]] + _timing_items(video)))
	box.add_child(UI.label("زخرفات إنجليزية", 20, UI.MUTED))
	box.add_child(_deco_strip("en"))
	box.add_child(UI.label("زخرفات عربية", 20, UI.MUTED))
	box.add_child(_deco_strip("ar"))
	box.add_child(UI.label("قوالب صناع المحتوى", 20, UI.MUTED))
	box.add_child(_template_strip(Packs.CREATOR))
	box.add_child(UI.label("قوالب التاريخ والوثائقيات", 20, UI.MUTED))
	box.add_child(_template_strip(Packs.HISTORY))
	box.add_child(UI.label("حركة النص", 20, UI.MUTED))
	box.add_child(_anim_strip())
	box.add_child(UI.label("اللون", 20, UI.MUTED))
	box.add_child(UI.swatches(func(c): _set_color(c)))
	_size_sliders(box)
	box.add_child(_item_tools())
	return box

## أدوات العنصر المحدد
func _sticker_grid(codes: Array, kind: String) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 6
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for code in codes:
		var b := Button.new()
		b.icon = UI.icon(kind + code)
		b.expand_icon = true
		b.flat = true
		b.custom_minimum_size = Vector2(104, 96)
		for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(k, Color.WHITE)
		b.pressed.connect(add_icon.bind(kind + code))
		grid.add_child(b)
	return grid

## أدوات العنصر المحدد
func _item_tools() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_child(UI.strip([["تكرار العنصر", _clone, "copy"], ["للأمام", _front, "layers"], ["توسيط", _center, "target"]]))
	box.add_child(UI.slider("الشفافية", 0.1, 1.0, 1.0, func(v): _change("opacity", v)))
	return box

func _clone() -> void:
	if current == null:
		return
	var src := current
	var it: Node2D = Overlay.new()
	for k in ["text", "icon_name", "style", "anim", "custom", "color", "base_scale", "base_rot", "start", "length", "opacity", "vol", "vid_in", "quran", "qfont", "wrap"]:
		it.set(k, src.get(k))
	it.kf = src.kf.duplicate(true)
	_spawn(it)
	it.base_pos = src.base_pos + Vector2(40, 40)
	it.apply_time(time)

func _front() -> void:
	if current:
		vp.move_child(current, -1)
		vp.move_child(captions, -1)
		vp.move_child(decor, -1)
		items.erase(current)
		items.append(current)

func _center() -> void:
	if current:
		current.base_pos = Vector2(vp.size) / 2.0
		current.apply_time(time)

func _template_strip(pack: Array) -> ScrollContainer:
	var list := []
	for t in pack:
		list.append([t["t"], add_template.bind(t)])
	var sc := UI.strip(list)
	for b in sc.get_child(0).get_children():
		b.custom_minimum_size.x = 200
		b.add_theme_font_size_override("font_size", 22)
	return sc

func _icon_strip(names: Array) -> ScrollContainer:
	var list := []
	for n in names:
		list.append(["", add_icon.bind(n), n])
	return UI.strip(list)

## ملصقات الأيقونات
func sticker_tools(video := false) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	if video:
		box.add_child(image_tools(true))
	box.add_child(UI.label("تفاعل متحرك", 20, UI.MUTED))
	var ctas := []
	for k in Overlay.CTA:
		ctas.append([Overlay.CTA[k][0], add_icon.bind("cta:" + k), Overlay.CTA[k][2]])
	box.add_child(UI.strip(ctas))
	box.add_child(UI.label("متحركة", 20, UI.MUTED))
	box.add_child(_sticker_grid(Animated.LIST.keys(), "an:"))
	for group in Stickers.GROUPS:
		box.add_child(UI.label(group, 20, UI.MUTED))
		box.add_child(_sticker_grid(Stickers.GROUPS[group], "st:"))
	box.add_child(_item_tools())
	box.add_child(UI.label("Fluent Emoji © Microsoft", 16, UI.MUTED))
	return box

func look_tools() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_child(UI.slider("ضبابية", 0.0, 3.0, _param("blur"), func(v): set_param("blur", v)))
	box.add_child(UI.slider("شريط سينمائي", 0.0, 0.2, _param("bars"), func(v): set_param("bars", v)))
	box.add_child(UI.slider("حبيبات", 0.0, 0.4, _param("grain"), func(v): set_param("grain", v)))
	box.add_child(UI.slider("إزالة الخلفية الخضراء (كروما)", 0.0, 1.0, _param("chroma"), func(v): set_param("chroma", v)))
	box.add_child(UI.strip([["شاشة خضراء", func(): set_param("chroma_blue", 0.0), "pipette"], ["شاشة زرقاء", func(): set_param("chroma_blue", 1.0), "pipette"]]))
	return box

func _set_color(c: Color) -> void:
	if current:
		current.custom = true
		current.color = c
		current.refresh()

func _change(prop: String, value) -> void:
	if current:
		if prop == "style":
			current.custom = false
			current.anim = Overlay.DECOS[value]["anim"]
		current.set(prop, value)
		current.refresh()
		current.apply_time(time)

func _preset(values: Array, sliders: Array) -> void:
	for i in sliders.size():
		sliders[i].value = values[i]

func _mark_start() -> void:
	if current:
		current.start = time
		current.length = 9999.0
		current.apply_time(time)

func _mark_end() -> void:
	if current and time > current.start:
		current.length = time - current.start

## ضبط الألوان والفلاتر
func adjust_tools() -> VBoxContainer:
	var box := VBoxContainer.new()
	var presets := PRESETS
	var names := ["brightness", "contrast", "saturation", "warmth", "vignette"]
	var sliders: Array = []
	var list := []
	for p in presets:
		list.append([p, _preset.bind(presets[p], sliders)])
	box.add_child(UI.strip(list))
	var titles := ["السطوع", "التباين", "التشبع", "الدفء", "التعتيم"]
	var ranges := [[-0.5, 0.5], [0.5, 1.8], [0.0, 2.0], [-1.0, 1.0], [0.0, 1.0]]
	for i in 5:
		var def: float = presets["أصلي"][i]
		var key: String = names[i]
		var saved = mat.get_shader_parameter(key)
		var row := UI.slider(titles[i], ranges[i][0], ranges[i][1], def if saved == null else saved, func(v): set_param(key, v))
		var s: HSlider = row.get_child(1)
		sliders.append(s)
		box.add_child(row)
	return box
