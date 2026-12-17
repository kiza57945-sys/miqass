extends Control
## فوق الفيديو: إطار، شريط تقدم، تلاشي، عد تنازلي

const FRAMES := ["بدون", "أبيض", "أسود", "بولارويد", "زوايا"]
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
