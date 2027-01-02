extends Node
## التصميم الموحد: أسود وأصفر، وأيقونات Lucide، ونافذة التحميل

var BG := Color("0b0b0b")
var BG2 := Color("141414")
var PANEL := Color("111111")
var CARD := Color("1c1c1c")
var CARD2 := Color("282828")
var ACCENT := Color("f2b705")
var ACCENT2 := Color("a87f00")
var GOLD := Color("f2b705")
var GOLD_LIGHT := Color("ffffff")
var INK := Color("0d0d0f")
const TEXT := Color("f2f2f2")
const MUTED := Color("8c8c8c")

const STICKERS := ["heart", "star", "flame", "zap", "crown", "sun", "moon", "gift", "camera",
	"party-popper", "cloud", "flower-2", "ghost", "rocket", "gem", "hand-metal"]
const CREATOR_ICONS := ["bell", "thumbs-up", "message-circle", "share-2", "bookmark", "at-sign", "hash", "eye",
	"mic", "megaphone", "link", "circle-play", "users", "badge-check", "target", "lightbulb", "shopping-bag",
	"dollar-sign", "trophy", "coffee", "tag", "sparkle"]
const HISTORY_ICONS := ["landmark", "scroll", "swords", "castle", "map", "compass", "hourglass", "book-open",
	"newspaper", "shield", "flag", "calendar", "clock", "map-pin", "feather", "mountain", "ship", "church",
	"columns-2", "library", "skull", "anchor", "globe"]
const TOOL_ICONS := ["brain", "scan-line", "rotate-ccw", "zap", "scissors", "image", "video", "plus", "arrow-right", "arrow-left", "undo-2", "redo-2",
	"download", "upload", "sliders-horizontal", "eraser", "type", "crop", "sparkles", "sticker", "play",
	"pause", "rotate-cw", "mirror-rectangular", "audio-lines", "trash", "gauge", "ratio", "wand-sparkles",
	"copy", "layers", "clapperboard", "film", "timer", "check", "x", "palette", "arrow-left-right",
	"zoom-in", "contrast", "crown", "aperture", "lasso-select", "sticker", "save", "captions", "languages", "folder-open", "volume-x",
	"snowflake", "activity", "square", "rectangle-vertical", "rectangle-horizontal", "cloud-download", "type-outline", "ban"]
const DECO_FONTS := ["deco_cinzel", "deco_pacifico", "deco_bebas", "deco_lobster",
	"deco_aref", "deco_lalezar", "deco_reem", "deco_rakkas", "deco_marhey"]
const SWATCHES := [Color("ffffff"), Color("f2b705"), Color("ff5c5c"), Color("5cffb0"),
	Color("5cc8ff"), Color("b57cff"), Color("ff2bd6"), Color("111111")]

## [الاسم، اللون المميز، الخلفية، اللوحة، البطاقة، البطاقة الفاتحة، لون الكتابة فوق المميز]
const THEMES := [
	["ذهبي", "f2b705", "0b0b0b", "111111", "1c1c1c", "282828", "0d0d0f"],
	["سماوي نيون", "19e6ff", "060b12", "0b1420", "111d2c", "1a2a3e", "03121a"],
	["وردي نيون", "ff2bd6", "0d0712", "140a1b", "1d1028", "2a1a3a", "1a0314"],
	["بنفسجي ملكي", "b57cff", "0a0813", "100c1c", "181228", "241b3b", "120a22"],
	["زمردي", "2ee59d", "06110c", "0b1a13", "11261c", "1b392b", "03170e"],
	["ناري", "ff6a2b", "120906", "1b0f0a", "26160e", "382216", "1c0a02"],
	["أحمر", "ff3b4d", "110708", "1a0c0e", "261215", "381d21", "200206"],
]
## خطوط تُحمَّل عند الطلب (قسم القرآن): الملف ← المفتاح
const EXTRA_FONTS := {"AmiriQuran-Regular.ttf": "quran_amiri", "ScheherazadeNew-Regular.ttf": "quran_schz"}
var theme_index := 0
var theme: Theme
var font: FontFile = preload("res://fonts/ui.ttf")
var font_black: FontFile = preload("res://fonts/ui_black.ttf")
var symbols: FontFile = preload("res://fonts/main.ttf")
var fonts := {}

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		theme_index = clampi(int(cfg.get_value("ui", "theme", 0)), 0, THEMES.size() - 1)
	_colors()
	get_tree().node_added.connect(_touch_friendly)
	font.fallbacks = [symbols]
	font_black.fallbacks = [symbols]
	for n in DECO_FONTS:
		var f: FontFile = load("res://fonts/%s.ttf" % n)
		f.fallbacks = [font]
		fonts[n] = f
	theme = Theme.new()
	_build_theme()
	for n in EXTRA_FONTS:
		if FileAccess.file_exists("user://fonts/" + n):
			add_font(EXTRA_FONTS[n], "user://fonts/" + n)

## يحمّل خطاً محفوظاً على الجهاز ويضعه في قائمة الخطوط
func add_font(key: String, file: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(file)
	if bytes.size() < 1000:
		return false
	var f := FontFile.new()
	f.data = bytes
	f.fallbacks = [font]
	fonts[key] = f
	return true

func _colors() -> void:
	var t: Array = THEMES[theme_index]
	GOLD = Color(t[1])
	ACCENT = GOLD
	ACCENT2 = GOLD.darkened(0.35)
	BG = Color(t[2])
	BG2 = BG.lightened(0.05)
	PANEL = Color(t[3])
	CARD = Color(t[4])
	CARD2 = Color(t[5])
	INK = Color(t[6])

## يغير الثيم ويحفظه. الشاشات الحية تُعاد بناؤها بعد الاستدعاء
func apply_theme(i: int) -> void:
	theme_index = clampi(i, 0, THEMES.size() - 1)
	_colors()
	_build_theme()
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "theme", theme_index)
	cfg.save("user://settings.cfg")

func _build_theme() -> void:
	theme.default_font = font
	theme.default_font_size = 24
	theme.set_stylebox("normal", "Button", box(CARD, 22, Color(GOLD, 0.22), 1))
	theme.set_stylebox("hover", "Button", box(CARD2, 22, Color(GOLD, 0.4), 1))
	theme.set_stylebox("pressed", "Button", box(ACCENT2, 22))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("normal", "LineEdit", box(CARD, 22, Color(GOLD, 0.3), 1))
	theme.set_stylebox("focus", "LineEdit", box(CARD2, 22, GOLD, 2))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "LineEdit", TEXT)
	var track := StyleBoxFlat.new()
	track.bg_color = CARD2
	track.set_corner_radius_all(6)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := track.duplicate()
	fill.bg_color = GOLD
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	theme.set_icon("grabber", "HSlider", _dot(GOLD_LIGHT))
	theme.set_icon("grabber_highlight", "HSlider", _dot(Color.WHITE))
	theme.set_icon("grabber_disabled", "HSlider", _dot(MUTED))
	theme.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	for g in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(g, "VScrollBar", box(Color(0, 0, 0, 0), 4))

## يجعل السحب فوق الأزرار يمرر القائمة، ويبدأ الأشرطة الأفقية من اليمين
func _touch_friendly(n: Node) -> void:
	if n is BaseButton or n is PanelContainer:
		n.mouse_filter = Control.MOUSE_FILTER_PASS
	if n is ScrollContainer:
		var start := func():
			await get_tree().process_frame
			await get_tree().process_frame
			if is_instance_valid(n) and n.is_inside_tree() and n.is_layout_rtl() \
					and n.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
				n.scroll_horizontal = 100000
		n.ready.connect(start, CONNECT_ONE_SHOT)

func _dot(c: Color) -> Texture2D:
	var d := 40
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d / 2.0
	for y in d:
		for x in d:
			if Vector2(x + 0.5 - r, y + 0.5 - r).length() <= r - 1.0:
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

var _layers := {}

## صورة طبقة: "img:المسار" وقد يتبعه "#circle" أو "#round" أو "#frame"
func layer(n: String) -> Texture2D:
	if _layers.has(n):
		return _layers[n]
	var parts := n.substr(4).split("#")
	var img := Image.load_from_file(parts[0])
	if img == null:
		return load("res://icons/image.svg")
	img.convert(Image.FORMAT_RGBA8)
	var shape: String = parts[1] if parts.size() > 1 else ""
	if shape == "circle":
		var side := mini(img.get_width(), img.get_height())
		img = img.get_region(Rect2i((img.get_width() - side) / 2, (img.get_height() - side) / 2, side, side))
	var w := img.get_width()
	var h := img.get_height()
	if shape == "circle" or shape == "round":
		var r := mini(w, h) * (0.5 if shape == "circle" else 0.12)
		var data := img.get_data()
		for y in h:
			var dy := maxf(maxf(r - y - 0.5, y + 0.5 - (h - r)), 0.0)
			for x in w:
				var dx := maxf(maxf(r - x - 0.5, x + 0.5 - (w - r)), 0.0)
				if dx > 0.0 or dy > 0.0:
					var cover := clampf(r - sqrt(dx * dx + dy * dy) + 0.5, 0.0, 1.0)
					var at := (y * w + x) * 4 + 3
					data[at] = int(data[at] * cover)
		img = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	elif shape == "frame":
		var b := maxi(4, mini(w, h) / 22)
		var framed := Image.create(w + b * 2, h + b * 2, false, Image.FORMAT_RGBA8)
		framed.fill(Color.WHITE)
		framed.blend_rect(img, Rect2i(0, 0, w, h), Vector2i(b, b))
		img = framed
	_layers[n] = ImageTexture.create_from_image(img)
	return _layers[n]

func icon(n: String) -> Texture2D:
	if n.begins_with("img:"):
		return layer(n)
	if n.begins_with("an:"):
		var frame := AtlasTexture.new()
		frame.atlas = load("res://stickers/anim/%s.webp" % n.substr(3))
		frame.region = Rect2(0, 0, 128, 128)
		return frame
	if n.begins_with("st:"):
		return load("res://stickers/%s.webp" % n.substr(3))
	return load("res://icons/%s.svg" % n)

func all_icon_paths() -> Array:
	var out := []
	for n in TOOL_ICONS + STICKERS + CREATOR_ICONS + HISTORY_ICONS:
		out.append("res://icons/%s.svg" % n)
	return out

## خلفية سادة
func backdrop(ci: CanvasItem, size: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, size), BG)

func box(c: Color, radius := 22, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(14)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s

## زر. اللون ACCENT يعطي زراً ذهبياً بنص أسود
func button(text: String, cb: Callable, color := CARD, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(88 if text == "" else (170 if icon_name != "" else 100), 76)
	var gold := color == ACCENT
	var n := box(color, 22) if gold else box(color, 22, Color(GOLD, 0.22), 1)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", box(color.lightened(0.1), 22, Color(GOLD, 0.4), 0 if gold else 1))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.25), 22))
	if gold:
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
				"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(k, INK)
	if icon_name != "":
		b.icon = icon(icon_name)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if text == "" else HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 36)
		b.add_theme_constant_override("h_separation", 12)
		if not gold:
			for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
				b.add_theme_color_override(k, GOLD)
	b.pressed.connect(cb)
	return b

func icon_button(icon_name: String, cb: Callable, color := CARD) -> Button:
	return button("", cb, color, icon_name)

## مربع أداة: أيقونة فوق نص
func tile(icon_name: String, text: String, cb: Callable, height := 130) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon(icon_name)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 48)
	b.add_theme_constant_override("h_separation", 0)
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size = Vector2(96, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(k, GOLD)
	b.add_theme_stylebox_override("normal", box(CARD, 22, Color(GOLD, 0.25), 1))
	b.pressed.connect(cb)
	return b

func label(text: String, size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _hscroll(height: float) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = height
	return sc

## شريط عناصر يتمرر أفقياً: [نص، دالة، أيقونة اختيارية]
func strip(items: Array) -> ScrollContainer:
	var sc := _hscroll(90)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	for it in items:
		row.add_child(button(it[0], it[1], CARD, it[2] if it.size() > 2 else ""))
	return sc

## صف أدوات بأيقونات: [أيقونة، نص، دالة]
func toolrow(items: Array) -> ScrollContainer:
	var sc := _hscroll(112)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	for it in items:
		var t := tile(it[0], it[1], it[2], 106)
		t.custom_minimum_size.x = 116
		row.add_child(t)
	return sc

## شبكة أدوات تظهر كلها دون تمرير: [أيقونة، نص، دالة]
func toolgrid(items: Array, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for it in items:
		grid.add_child(tile(it[0], it[1], it[2], 90))
	return grid

func swatches(cb: Callable) -> ScrollContainer:
	var sc := _hscroll(70)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	sc.add_child(row)
	for c in SWATCHES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(60, 60)
		var st := box(c, 30, TEXT, 3)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, st)
		b.pressed.connect(cb.bind(c))
		row.add_child(b)
	return sc

## شريط تبويبات: [أيقونة، نص، دالة]
func tabbar(items: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	var group := ButtonGroup.new()
	for i in items.size():
		var it: Array = items[i]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.text = it[1]
		b.icon = icon(it[0])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 34)
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size = Vector2(0, 92)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on := box(Color(GOLD, 0.14), 20, GOLD, 2)
		var off := box(Color(0, 0, 0, 0), 20)
		b.add_theme_stylebox_override("normal", off)
		b.add_theme_stylebox_override("hover", off)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("font_color", MUTED)
		b.add_theme_color_override("icon_normal_color", MUTED)
		for k in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(k, GOLD)
		b.pressed.connect(it[2])
		row.add_child(b)
	if items.size() > 0:
		row.get_child(0).button_pressed = true
	return row

func select_tab(bar: HBoxContainer, index: int) -> void:
	if index >= 0 and index < bar.get_child_count():
		bar.get_child(index).button_pressed = true

## خلفية اللوحة السفلية
func sheet() -> StyleBoxFlat:
	var s := box(PANEL, 0)
	s.corner_radius_top_left = 34
	s.corner_radius_top_right = 34
	s.border_width_top = 2
	s.border_color = Color(GOLD, 0.4)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 20
	s.content_margin_bottom = 22
	return s

func slider(title: String, lo: float, hi: float, value: float, cb: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := label(title, 21, MUTED)
	l.custom_minimum_size.x = 170
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 48
	s.value_changed.connect(cb)
	row.add_child(s)
	return row

func toast(text: String) -> void:
	var l := label(text, 24)
	l.theme = theme
	l.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0.9), 20, GOLD, 1))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.z_index = 200
	var vp := get_viewport().get_visible_rect().size
	l.custom_minimum_size.x = vp.x - 80
	get_tree().root.add_child(l)
	l.size = Vector2(vp.x - 80, 0)
	l.position = Vector2(40, vp.y * 0.12)
	var tw := l.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

## نافذة تحميل، تتقدم مع العمل الفعلي
func loading(title: String, cancel := true) -> Loader:
	var l := Loader.new()
	l.title = title
	l.can_cancel = cancel
	l.theme = theme
	get_tree().root.add_child(l)
	return l

class Loader extends Control:
	var title := ""
	var progress := 0.0
	var note := ""
	var cancelled := false
	var can_cancel := true

	func _ready() -> void:
		position = Vector2.ZERO
		size = get_viewport_rect().size
		z_index = 100
		mouse_filter = Control.MOUSE_FILTER_STOP
		if can_cancel:
			var cancel := UI.button("إلغاء", func(): cancelled = true)
			add_child(cancel)
			cancel.position = Vector2(size.x / 2 - 100, size.y * 0.72)
			cancel.size = Vector2(200, 76)

	func set_progress(p: float, text := "") -> void:
		progress = clampf(p, 0.0, 1.0)
		note = text

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		UI.backdrop(self, size)
		var c := Vector2(size.x / 2, size.y * 0.40)
		UI.draw_logo(self, c, progress)
		_center(title, c.y + 200, 30, UI.TEXT)
		_center("%d%%   %s" % [int(progress * 100), note], c.y + 250, 22, UI.MUTED)

	func _center(txt: String, y: float, fs: int, col: Color) -> void:
		draw_string(UI.font, Vector2(0, y), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)

## مقص الأيقونة دون أي إطار، نصلاه ينفتحان وينغلقان حول المسمار
func draw_scissors(ci: CanvasItem, c: Vector2, size: float) -> void:
	var k := size / 24.0
	var close := 0.34 * (0.5 - 0.5 * cos(Time.get_ticks_msec() / 1000.0 * TAU * 1.4))
	var w := 2.1 * k
	for half in [
			[-close, Vector2(6, 6), [[Vector2(8.12, 8.12), Vector2(12, 12)], [Vector2(12, 12), Vector2(20, 20)]]],
			[close, Vector2(6, 18), [[Vector2(8.12, 15.88), Vector2(20, 4)]]]]:
		var at := func(p: Vector2) -> Vector2:
			return c + (p - Vector2(12, 12)).rotated(half[0]) * k
		ci.draw_arc(at.call(half[1]), 3.0 * k, 0.0, TAU, 48, GOLD, w, true)
		for line in half[2]:
			var a: Vector2 = at.call(line[0])
			var b: Vector2 = at.call(line[1])
			ci.draw_line(a, b, GOLD, w, true)
			ci.draw_circle(a, w / 2.0, GOLD)
			ci.draw_circle(b, w / 2.0, GOLD)
	ci.draw_circle(c, 0.7 * k, BG)

## المقص وتحته خط تقدم رفيع (للتجهيز والتصدير)
func draw_logo(ci: CanvasItem, c: Vector2, progress: float) -> void:
	draw_scissors(ci, c, 170.0)
	var y := c.y + 124.0
	ci.draw_rect(Rect2(c.x - 90, y, 180, 4), CARD2)
	ci.draw_rect(Rect2(c.x - 90, y, 180.0 * clampf(progress, 0.0, 1.0), 4), TEXT)
