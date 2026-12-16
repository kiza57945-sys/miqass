extends Node
## التصميم الموحد: أسود وأصفر ملكي، وأيقونات Lucide، ونافذة التحميل

const BG := Color("070708")
const BG2 := Color("17130a")
const PANEL := Color("0f0f11")
const CARD := Color("1a1a1e")
const CARD2 := Color("25252a")
const ACCENT := Color("ffc629")
const ACCENT2 := Color("b98500")
const GOLD := Color("ffc629")
const GOLD_LIGHT := Color("ffe9a0")
const INK := Color("0d0d0f")
const TEXT := Color("f7f2e4")
const MUTED := Color("8d8878")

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
	"zoom-in", "contrast", "crown"]
const DECO_FONTS := ["deco_cinzel", "deco_monoton", "deco_pacifico", "deco_bebas", "deco_lobster",
	"deco_aref", "deco_lalezar", "deco_reem", "deco_rakkas", "deco_marhey"]
const SWATCHES := [Color("ffffff"), Color("ffc629"), Color("ff5c5c"), Color("5cffb0"),
	Color("5cc8ff"), Color("b57cff"), Color("ff2bd6"), Color("111111")]

var theme: Theme
var font: FontFile = preload("res://fonts/ui.ttf")
var font_black: FontFile = preload("res://fonts/ui_black.ttf")
var symbols: FontFile = preload("res://fonts/main.ttf")
var fonts := {}

func _ready() -> void:
	font.fallbacks = [symbols]
	font_black.fallbacks = [symbols]
	for n in DECO_FONTS:
		var f: FontFile = load("res://fonts/%s.ttf" % n)
		f.fallbacks = [font]
		fonts[n] = f
	theme = Theme.new()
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

func _dot(c: Color) -> Texture2D:
	var d := 40
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d / 2.0
	for y in d:
		for x in d:
			if Vector2(x + 0.5 - r, y + 0.5 - r).length() <= r - 1.0:
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func icon(n: String) -> Texture2D:
	return load("res://icons/%s.svg" % n)

func all_icon_paths() -> Array:
	var out := []
	for n in TOOL_ICONS + STICKERS + CREATOR_ICONS + HISTORY_ICONS:
		out.append("res://icons/%s.svg" % n)
	return out

## الخلفية: أسود مع توهج ذهبي هادئ
func backdrop(ci: CanvasItem, size: Vector2, t: float) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([BG, BG, BG2, BG2]))
	for i in 3:
		var p := Vector2(size.x * (0.1 + 0.4 * i) + sin(t * 0.5 + i * 2.0) * 70.0,
			size.y * (0.15 + 0.3 * i) + cos(t * 0.4 + i) * 60.0)
		for r in range(6, 0, -1):
			ci.draw_circle(p, r * 40.0, Color(GOLD, 0.014))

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
	if gold:
		n.shadow_color = Color(GOLD, 0.3)
		n.shadow_size = 14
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
	get_tree().root.add_child(l)
	var vp := get_viewport().get_visible_rect().size
	l.size = Vector2(vp.x - 80, 0)
	l.position = Vector2(40, vp.y * 0.12)
	var tw := l.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

## نافذة تحميل بمقص، تتقدم مع العمل الفعلي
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
		var t := Time.get_ticks_msec() / 1000.0
		UI.backdrop(self, size, t)
		var c := Vector2(size.x / 2, size.y * 0.42)
		UI.draw_scissors(self, c, t, progress)
		_center(title, c.y + 190, 36, UI.GOLD)
		_center("%d%%   %s" % [int(progress * 100), note], c.y + 245, 24, UI.MUTED)

	func _center(txt: String, y: float, fs: int, col: Color) -> void:
		draw_string(UI.font, Vector2(0, y), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)

## مقص ذهبي متحرك يقص خطاً بطول نسبة التحميل، وتتساقط منه شظايا
func draw_scissors(ci: CanvasItem, c: Vector2, t: float, progress: float) -> void:
	var half := 240.0
	var x := c.x - half + half * 2.0 * progress
	var pivot := Vector2(x, c.y)
	# الخط: المتبقي منقط، والمقصوص ذهبي متوهج
	for i in 25:
		var px := c.x - half + i * 20.0
		if px > x + 10.0:
			ci.draw_line(Vector2(px, c.y), Vector2(px + 10, c.y), Color(MUTED, 0.55), 3.0)
	ci.draw_line(Vector2(c.x - half, c.y), Vector2(x, c.y), Color(GOLD, 0.25), 14.0, true)
	ci.draw_line(Vector2(c.x - half, c.y), Vector2(x, c.y), GOLD, 5.0, true)
	# شظايا تسقط من مكان القص
	for i in 9:
		var ph := fmod(t * 1.3 + i * 0.37, 1.0)
		var sp := pivot + Vector2(-26.0 - i * 9.0 - ph * 30.0, 6.0 + ph * 90.0)
		var a := (1.0 - ph) * 0.9
		var rot := t * 3.0 + i
		var d := Vector2(7, 3).rotated(rot)
		ci.draw_colored_polygon(PackedVector2Array([sp + d, sp + d.orthogonal(), sp - d, sp - d.orthogonal()]), Color(GOLD_LIGHT if i % 2 == 0 else GOLD, a))
	for r in range(5, 0, -1):
		ci.draw_circle(pivot, r * 16.0, Color(GOLD, 0.03))
	var open := 0.10 + 0.34 * (0.5 + 0.5 * sin(t * 8.0))
	for side in [-1.0, 1.0]:
		var rot: float = open * side
		var blade := PackedVector2Array()
		for q in [Vector2(-10, 0), Vector2(-10, -15), Vector2(38, -16), Vector2(150, -5), Vector2(176, 0)]:
			blade.append(pivot + Vector2(q.x, q.y * side).rotated(rot))
		var base := GOLD if side < 0 else Color("e0a300")
		ci.draw_colored_polygon(blade, base)
		# لمعة معدنية على ظهر النصل
		var shine := PackedVector2Array()
		for q in [Vector2(10, -13), Vector2(40, -14), Vector2(140, -5), Vector2(140, -8), Vector2(40, -11)]:
			shine.append(pivot + Vector2(q.x, q.y * side).rotated(rot))
		ci.draw_colored_polygon(shine, Color(GOLD_LIGHT, 0.85))
		ci.draw_polyline(blade, Color(INK, 0.55), 1.5, true)
		# الذراع والحلقة
		var arm := pivot + Vector2(-70.0, 34.0 * -side).rotated(rot * 0.6)
		ci.draw_line(pivot, arm, base, 15.0, true)
		ci.draw_line(pivot, arm, Color(GOLD_LIGHT, 0.35), 4.0, true)
		var ring := arm + Vector2(-26.0, 22.0 * -side)
		ci.draw_arc(ring, 30.0, 0, TAU, 48, base, 12.0, true)
		ci.draw_arc(ring, 30.0, PI * 1.1, PI * 1.7, 16, Color(GOLD_LIGHT, 0.9), 4.0, true)
		ci.draw_arc(ring, 36.5, 0, TAU, 48, Color(INK, 0.5), 1.5, true)
	# مسمار المحور
	ci.draw_circle(pivot, 12.0, Color("8a6200"))
	ci.draw_circle(pivot, 9.0, GOLD_LIGHT)
	ci.draw_circle(pivot, 3.5, INK)
