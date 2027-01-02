extends Control
## فوق الفيديو: إطار، شريط تقدم، تلاشي، عد تنازلي

const FRAMES := ["بدون", "أبيض", "أسود", "بولارويد", "زوايا", "مزدوج", "نيون", "سينما", "شريط فيلم", "كاميرا REC", "ملون", "زوايا مدورة", "ظل ناعم", "ذهبي فاخر", "زخرفة", "طابع بريد", "تلفاز قديم", "ألماس"]
var frame := 0
var progress := false
var fade := false
var countdown := false
var tag := "" # شارة المقطع مثل «إعادة»
var time := 0.0
var total := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR

func _draw() -> void:
	var w := size.x
	var h := size.y
	var t := minf(w, h) * 0.035
	match frame:
		1, 2: draw_rect(Rect2(t / 2, t / 2, w - t, h - t), Color.WHITE if frame == 1 else Color.BLACK, false, t)
		3:
			draw_rect(Rect2(t / 2, t / 2, w - t, h - t), Color("f4f1ea"), false, t)
			draw_rect(Rect2(0, h - t * 5, w, t * 5), Color("f4f1ea"))
		4:
			var l := t * 4
			for c in [[Vector2(t, t), 1, 1], [Vector2(w - t, t), -1, 1], [Vector2(t, h - t), 1, -1], [Vector2(w - t, h - t), -1, -1]]:
				draw_line(c[0], c[0] + Vector2(l * c[1], 0), Color.WHITE, t / 3)
				draw_line(c[0], c[0] + Vector2(0, l * c[2]), Color.WHITE, t / 3)
	_frame_extra(w, h, t)
	_frame_more(w, h, t)
	if progress and total > 0.0:
		draw_rect(Rect2(0, h - 10, w, 10), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(0, h - 10, w * clampf(time / total, 0.0, 1.0), 10), UI.GOLD)
	if tag != "":
		var fs := int(minf(w, h) * 0.06)
		var wide := UI.font_black.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * 1.6
		var pill := Rect2(w - wide - fs, fs, wide, fs * 1.8)
		draw_rect(pill, UI.GOLD)
		draw_string(UI.font_black, Vector2(pill.position.x, pill.position.y + fs * 1.3), tag, HORIZONTAL_ALIGNMENT_CENTER, wide, fs, UI.INK)
	if countdown and time < 3.0:
		var fs := int(minf(w, h) * 0.3 * (1.0 + 0.3 * (1.0 - fmod(time, 1.0))))
		var at := Vector2(0, h / 2 + fs * 0.35)
		draw_string_outline(UI.font_black, at, str(3 - int(time)), HORIZONTAL_ALIGNMENT_CENTER, w, fs, 18, Color.BLACK)
		draw_string(UI.font_black, at, str(3 - int(time)), HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE)
	if fade and total > 0.0:
		var a := 1.0 - clampf(minf(time, total - time) / 0.7, 0.0, 1.0)
		if a > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, a))

func _frame_extra(w: float, h: float, t: float) -> void:
	var a: Color = UI.GOLD
	match frame:
		5:
			draw_rect(Rect2(t * 0.5, t * 0.5, w - t, h - t), Color.WHITE, false, t * 0.25)
			draw_rect(Rect2(t * 1.3, t * 1.3, w - t * 2.6, h - t * 2.6), Color.WHITE, false, t * 0.25)
		6:
			for k in 4:
				var g := t * (0.4 + k * 0.5)
				draw_rect(Rect2(g, g, w - g * 2.0, h - g * 2.0), Color(a, 0.16 + 0.1 * (3 - k)), false, t * (1.6 - k * 0.35))
			draw_rect(Rect2(t * 0.6, t * 0.6, w - t * 1.2, h - t * 1.2), Color.WHITE, false, t * 0.18)
		7:
			var bar := h * 0.11
			draw_rect(Rect2(0, 0, w, bar), Color.BLACK)
			draw_rect(Rect2(0, h - bar, w, bar), Color.BLACK)
		8:
			var strip := w * 0.07
			draw_rect(Rect2(0, 0, strip, h), Color("111111"))
			draw_rect(Rect2(w - strip, 0, strip, h), Color("111111"))
			var step := strip * 1.7
			var y := step * 0.3
			while y < h:
				for x in [strip * 0.22, w - strip * 0.78]:
					draw_rect(Rect2(x, y, strip * 0.56, strip * 0.8), Color("f4f1ea"))
				y += step
		9:
			var l := t * 5
			for c in [[Vector2(t * 2, t * 2), 1, 1], [Vector2(w - t * 2, t * 2), -1, 1], [Vector2(t * 2, h - t * 2), 1, -1], [Vector2(w - t * 2, h - t * 2), -1, -1]]:
				draw_line(c[0], c[0] + Vector2(l * c[1], 0), Color.WHITE, t / 2.5)
				draw_line(c[0], c[0] + Vector2(0, l * c[2]), Color.WHITE, t / 2.5)
			var blink := fmod(time, 1.0) < 0.6
			if blink:
				draw_circle(Vector2(t * 4.2, t * 4.6), t * 0.8, Color("e5251b"))
			draw_string(UI.font_black, Vector2(t * 5.6, t * 5.5), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, int(t * 2.2), Color.WHITE)
		10:
			var cols := [Color("ff2bd6"), Color("5cc8ff"), Color("5cffb0"), Color("f2b705")]
			var side := 2.0 * (w + h)
			var seg := side / 24.0
			for i in 24:
				var p0 := fmod(i * seg + time * 120.0, side)
				var col: Color = cols[i % cols.size()]
				_edge_dash(p0, seg * 0.8, w, h, t, col)
		11:
			var st := StyleBoxFlat.new()
			st.draw_center = false
			st.border_color = Color.BLACK
			st.set_border_width_all(int(t * 1.4))
			st.set_corner_radius_all(int(t * 6.0))
			draw_style_box(st, Rect2(Vector2.ZERO, Vector2(w, h)))
		12:
			for k in 10:
				var g := t * k * 0.7
				draw_rect(Rect2(g, g, w - g * 2.0, h - g * 2.0), Color(0, 0, 0, 0.11), false, t * 0.7)
		13:
			draw_rect(Rect2(t * 0.6, t * 0.6, w - t * 1.2, h - t * 1.2), a, false, t * 0.7)
			draw_rect(Rect2(t * 1.6, t * 1.6, w - t * 3.2, h - t * 3.2), Color(a, 0.6), false, t * 0.2)
			for c in [Vector2(t * 0.6, t * 0.6), Vector2(w - t * 0.6, t * 0.6), Vector2(t * 0.6, h - t * 0.6), Vector2(w - t * 0.6, h - t * 0.6)]:
				draw_circle(c, t * 1.1, a)

## إطارات الزخرفة: تُستدعى من _frame_extra
func _frame_more(w: float, h: float, t: float) -> void:
	var a: Color = UI.GOLD
	match frame:
		14:
			draw_rect(Rect2(t, t, w - t * 2.0, h - t * 2.0), a, false, t * 0.3)
			draw_rect(Rect2(t * 1.7, t * 1.7, w - t * 3.4, h - t * 3.4), Color(a, 0.6), false, t * 0.15)
			for c in [Vector2(t, t), Vector2(w - t, t), Vector2(t, h - t), Vector2(w - t, h - t)]:
				var r := t * 1.5
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), a)
				draw_circle(c, t * 0.45, Color.BLACK)
			for p in [Vector2(w / 2, t), Vector2(w / 2, h - t), Vector2(t, h / 2), Vector2(w - t, h / 2)]:
				draw_circle(p, t * 0.6, a)
		15:
			var b := t * 2.2
			draw_rect(Rect2(0, 0, w, b), Color("f4f1ea"))
			draw_rect(Rect2(0, h - b, w, b), Color("f4f1ea"))
			draw_rect(Rect2(0, 0, b, h), Color("f4f1ea"))
			draw_rect(Rect2(w - b, 0, b, h), Color("f4f1ea"))
			var step := t * 2.0
			var x := 0.0
			while x < w:
				draw_circle(Vector2(x, 0), t * 0.55, Color.BLACK)
				draw_circle(Vector2(x, h), t * 0.55, Color.BLACK)
				x += step
			var y := 0.0
			while y < h:
				draw_circle(Vector2(0, y), t * 0.55, Color.BLACK)
				draw_circle(Vector2(w, y), t * 0.55, Color.BLACK)
				y += step
		16:
			var st := StyleBoxFlat.new()
			st.draw_center = false
			st.border_color = Color("1a1a1a")
			st.set_border_width_all(int(t * 1.8))
			st.set_corner_radius_all(int(t * 8.0))
			draw_style_box(st, Rect2(Vector2.ZERO, Vector2(w, h)))
			var y2 := fmod(time * 40.0, 8.0)
			while y2 < h:
				draw_line(Vector2(0, y2), Vector2(w, y2), Color(0, 0, 0, 0.14), 2.0)
				y2 += 8.0
		17:
			var step2 := t * 3.0
			var d := step2 * 0.5
			var x2 := step2 / 2.0
			while x2 < w:
				for yy in [t, h - t]:
					draw_colored_polygon(PackedVector2Array([Vector2(x2, yy - d * 0.6), Vector2(x2 + d * 0.6, yy), Vector2(x2, yy + d * 0.6), Vector2(x2 - d * 0.6, yy)]), a)
				x2 += step2
			var y3 := step2 / 2.0
			while y3 < h:
				for xx in [t, w - t]:
					draw_colored_polygon(PackedVector2Array([Vector2(xx, y3 - d * 0.6), Vector2(xx + d * 0.6, y3), Vector2(xx, y3 + d * 0.6), Vector2(xx - d * 0.6, y3)]), a)
				y3 += step2

## مقطع من إطار متحرك يدور حول الحواف
func _edge_dash(p: float, length: float, w: float, h: float, t: float, col: Color) -> void:
	var steps := 6
	for s in steps:
		var d := fmod(p + length * s / steps, 2.0 * (w + h))
		var pt: Vector2
		if d < w:
			pt = Vector2(d, t * 0.5)
		elif d < w + h:
			pt = Vector2(w - t * 0.5, d - w)
		elif d < 2.0 * w + h:
			pt = Vector2(w - (d - w - h), h - t * 0.5)
		else:
			pt = Vector2(t * 0.5, h - (d - 2.0 * w - h))
		draw_circle(pt, t * 0.6, col)
