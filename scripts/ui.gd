extends Node
## التصميم الموحد + الأيقونات (Lucide) + نافذة التحميل

const BG := Color("0b0913")
const BG2 := Color("1d1038")
const PANEL := Color("15112a")
const CARD := Color("261f45")
const ACCENT := Color("ff5c7a")
const ACCENT2 := Color("8b5cff")
const GOLD := Color("ffc857")
const TEXT := Color("f4f1ff")
const MUTED := Color("9a93b8")

const STICKERS := ["heart", "star", "flame", "zap", "crown", "sun", "moon", "gift", "camera",
	"party-popper", "cloud", "flower-2", "ghost", "rocket", "gem", "hand-metal"]
const TOOL_ICONS := ["scissors", "image", "video", "plus", "arrow-right", "undo-2", "download",
	"sliders-horizontal", "eraser", "type", "crop", "sparkles", "play", "pause", "rotate-cw",
	"mirror-rectangular", "audio-lines", "trash", "gauge", "ratio", "wand-sparkles", "copy",
	"layers", "clapperboard", "film", "timer", "check", "x"]
const SWATCHES := [Color("ffffff"), Color("ff5c7a"), Color("ffc857"), Color("5cffb0"),
	Color("5cc8ff"), Color("8b5cff"), Color("ff2bd6"), Color("111111")]

var theme: Theme
var font: Font = preload("res://fonts/main.ttf")

func _ready() -> void:
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 24
	theme.set_stylebox("normal", "Button", box(CARD))
	theme.set_stylebox("hover", "Button", box(CARD.lightened(0.08)))
	theme.set_stylebox("pressed", "Button", box(ACCENT2))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("normal", "LineEdit", box(CARD))
	theme.set_stylebox("focus", "LineEdit", box(CARD.lightened(0.1)))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "LineEdit", TEXT)
	var track := StyleBoxFlat.new()
	track.bg_color = CARD
	track.set_corner_radius_all(6)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := track.duplicate()
	fill.bg_color = ACCENT2
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	theme.set_icon("grabber", "HSlider", _dot(GOLD))
	theme.set_icon("grabber_highlight", "HSlider", _dot(GOLD.lightened(0.3)))
	theme.set_icon("grabber_disabled", "HSlider", _dot(MUTED))
	theme.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	theme.set_stylebox("grabber", "VScrollBar", box(Color(MUTED, 0.0), 4))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(Color(MUTED, 0.0), 4))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(Color(MUTED, 0.0), 4))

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
	for n in TOOL_ICONS + STICKERS:
		out.append("res://icons/%s.svg" % n)
	return out

## رسم الخلفية المتدرجة مع توهجات متحركة
func backdrop(ci: CanvasItem, size: Vector2, t: float) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([BG, BG, BG2, BG2]))
	for i in 3:
		var p := Vector2(size.x * (0.15 + 0.35 * i) + sin(t * 0.6 + i * 2.0) * 70.0,
			size.y * (0.2 + 0.3 * i) + cos(t * 0.5 + i) * 60.0)
		var col: Color = ACCENT if i % 2 == 0 else ACCENT2
		for r in range(6, 0, -1):
			ci.draw_circle(p, r * 38.0, Color(col, 0.022))

func box(c: Color, radius := 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(14)
	return s

func button(text: String, cb: Callable, color := CARD, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(88 if text == "" else (170 if icon_name != "" else 100), 76)
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.25)))
	if icon_name != "":
		b.icon = icon(icon_name)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if text == "" else HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 36)
		b.add_theme_constant_override("h_separation", 12)
	b.pressed.connect(cb)
	return b

func icon_button(icon_name: String, cb: Callable, color := CARD) -> Button:
	return button("", cb, color, icon_name)

func label(text: String, size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

## شريط عناصر يتمرر أفقياً: [نص، دالة، أيقونة اختيارية]
func strip(items: Array) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = 90
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	for it in items:
		row.add_child(button(it[0], it[1], CARD, it[2] if it.size() > 2 else ""))
	return sc

## ألوان للاختيار
func swatches(cb: Callable) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = 70
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	sc.add_child(row)
	for c in SWATCHES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(60, 60)
		var st := box(c, 30)
		st.border_color = TEXT
		st.set_border_width_all(3)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, st)
		b.pressed.connect(cb.bind(c))
		row.add_child(b)
	return sc

## شريط تبويبات سفلي بأيقونات: [أيقونة، نص، دالة]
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
		b.add_theme_constant_override("icon_max_width", 38)
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size = Vector2(0, 100)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on := box(Color(ACCENT2, 0.30), 20)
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
		if i == 0:
			b.set_pressed_no_signal(true)
	return row

## خلفية اللوحة السفلية
func sheet() -> StyleBoxFlat:
	var s := box(PANEL, 0)
	s.corner_radius_top_left = 34
	s.corner_radius_top_right = 34
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 20
	s.content_margin_bottom = 26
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
	l.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0.88)))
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
func loading(title: String) -> Loader:
	var l := Loader.new()
	l.title = title
	l.theme = theme
	get_tree().root.add_child(l)
	return l

class Loader extends Control:
	var title := ""
	var progress := 0.0
	var note := ""
	var cancelled := false

	func _ready() -> void:
		position = Vector2.ZERO
		size = get_viewport_rect().size
		z_index = 100
		var cancel := UI.button("إلغاء", func(): cancelled = true)
		add_child(cancel)
		var vp := get_viewport_rect().size
		cancel.position = Vector2(vp.x / 2 - 100, vp.y * 0.72)
		cancel.size = Vector2(200, 76)

	func set_progress(p: float, text := "") -> void:
		progress = clampf(p, 0.0, 1.0)
		note = text

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		UI.backdrop(self, size, Time.get_ticks_msec() / 1000.0)
		var c := Vector2(size.x / 2, size.y * 0.42)
		UI.draw_scissors(self, c, Time.get_ticks_msec() / 1000.0, progress)
		_center(title, c.y + 190, 34, UI.TEXT)
		_center("%d%%   %s" % [int(progress * 100), note], c.y + 245, 24, UI.MUTED)

	func _center(t: String, y: float, fs: int, col: Color) -> void:
		draw_string(UI.font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)

## مقص متحرك يقص خطاً بطول نسبة التحميل
func draw_scissors(ci: CanvasItem, c: Vector2, t: float, progress: float) -> void:
	var half := 230.0
	var x := c.x - half + half * 2.0 * progress
	for i in 24:
		var px := c.x - half + i * 20.0
		if px > x:
			ci.draw_line(Vector2(px, c.y), Vector2(px + 10, c.y), MUTED, 3.0)
	ci.draw_line(Vector2(c.x - half, c.y), Vector2(x, c.y), GOLD, 6.0, true)
	var open := 0.12 + 0.38 * absf(sin(t * 7.0))
	var pivot := Vector2(x, c.y)
	for side in [-1.0, 1.0]:
		var dir := Vector2.RIGHT.rotated(open * side)
		var n := dir.orthogonal() * 9.0
		var col := ACCENT if side < 0 else ACCENT2
		ci.draw_colored_polygon(PackedVector2Array([pivot + n, pivot + dir * 120.0, pivot - n]), col)
		var ring := pivot - dir * 70.0
		ci.draw_line(pivot, ring, col, 14.0, true)
		ci.draw_arc(ring - dir * 30.0, 30.0, 0, TAU, 40, col, 13.0, true)
	ci.draw_circle(pivot, 9.0, TEXT)
