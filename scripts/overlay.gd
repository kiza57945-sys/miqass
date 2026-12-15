extends Node2D
## نص مزخرف أو ملصق أيقونة. الحركة دالة في الزمن حتى يطابق التصدير المعاينة

const STYLES := [
	["نيون", Color("ffffff"), Color("ff2bd6"), 14],
	["ذهبي", Color("ffd86b"), Color("5a3200"), 12],
	["ترند", Color("fff200"), Color("000000"), 18],
	["ثلج", Color("e8fbff"), Color("2277ff"), 12],
	["ناعم", Color("ffffff"), Color(0, 0, 0, 0), 0],
	["ناري", Color("ff8a00"), Color("7a0000"), 16],
	["سايبر", Color("00ffd5"), Color("2a0a5e"), 14],
	["وردي", Color("ffd1ec"), Color("d6006f"), 14],
	["أسود", Color("111111"), Color("ffffff"), 12],
]
const ANIMS := ["ثابت", "آلة كاتبة", "نبض", "قفزة", "اهتزاز", "ظهور", "دوران", "قوس قزح", "ومضة", "تموج"]

var text := "نص جديد"
var icon_name := ""
var style := 0
var anim := 0
var custom := false
var color := Color.WHITE
var base_pos := Vector2.ZERO
var base_scale := 1.0
var base_rot := 0.0
var start := 0.0
var length := 9999.0
var selected := false
var body: Control
var label: Label

func _ready() -> void:
	refresh()

func refresh() -> void:
	if body:
		body.queue_free()
	var s: Array = STYLES[style]
	var tint: Color = color if custom else s[1]
	if icon_name != "":
		var t := TextureRect.new()
		t.texture = UI.icon(icon_name)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(160, 160)
		t.size = Vector2(160, 160)
		t.modulate = tint
		body = t
		label = null
	else:
		var l := Label.new()
		var ls := LabelSettings.new()
		ls.font = UI.font
		ls.font_size = 72
		ls.font_color = tint
		ls.outline_color = s[2]
		ls.outline_size = s[3]
		ls.shadow_color = Color(s[2], 0.6) if style == 0 else Color(0, 0, 0, 0.55)
		ls.shadow_size = 24 if style == 0 else 6
		ls.shadow_offset = Vector2.ZERO if style == 0 else Vector2(5, 7)
		l.label_settings = ls
		l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		l.text = text
		l.reset_size()
		body = l
		label = l
	add_child(body)
	body.position = -body.size / 2
	queue_redraw()

func half_size() -> Vector2:
	return body.size * base_scale / 2 if body else Vector2(50, 50)

func _draw() -> void:
	if selected and body:
		draw_rect(Rect2(-body.size / 2 - Vector2(12, 12), body.size + Vector2(24, 24)), UI.ACCENT, false, 4.0)

func apply_time(t: float) -> void:
	var u := t - start
	visible = u >= 0.0 and u <= length
	position = base_pos
	rotation = base_rot
	scale = Vector2.ONE * base_scale
	modulate = Color.WHITE
	if label:
		label.visible_ratio = 1.0
	match anim:
		1:
			if label:
				label.visible_ratio = clampf(u / 1.5, 0.0, 1.0)
		2: scale *= 1.0 + 0.12 * sin(u * 8.0)
		3: position.y -= absf(sin(u * 5.0)) * 50.0
		4: position += Vector2(sin(u * 60.0), cos(u * 47.0)) * 7.0
		5:
			var k := clampf(u / 0.6, 0.0, 1.0)
			modulate.a = k
			scale *= 0.4 + 0.6 * ease(k, 0.3)
		6: rotation += u * 2.0
		7: modulate = Color.from_hsv(fmod(u * 0.5, 1.0), 0.6, 1.0)
		8: modulate.a = 0.3 + 0.7 * absf(sin(u * 6.0))
		9:
			rotation += sin(u * 5.0) * 0.12
			position.y += sin(u * 4.0) * 18.0
