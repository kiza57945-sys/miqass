extends Node2D

const Animated := preload("res://scripts/animated.gd")
## نص مزخرف أو ملصق أيقونة. الحركة دالة في الزمن حتى يطابق التصدير المعاينة

## زخرفات: خط + ألوان + رموز جانبية متحركة + خط زخرفي سفلي + حركة افتراضية
const DECOS := [
	{"n": "Royal", "lang": "en", "sample": "Royal", "font": "deco_cinzel", "color": Color("f2b705"), "outline": Color("2b1a00"), "os": 10, "orn": ["", ""], "flourish": true, "anim": 11, "size": 70},
	{"n": "Script", "lang": "en", "sample": "Script", "font": "deco_pacifico", "color": Color("ffffff"), "outline": Color("000000"), "os": 8, "orn": ["", ""], "flourish": true, "anim": 9, "size": 78},
	{"n": "Impact", "lang": "en", "sample": "IMPACT", "font": "deco_bebas", "color": Color("f2b705"), "outline": Color("000000"), "os": 16, "orn": ["", ""], "flourish": false, "anim": 3, "size": 100},
	{"n": "Classic", "lang": "en", "sample": "Classic", "font": "deco_lobster", "color": Color("ffffff"), "outline": Color("7a4a00"), "os": 12, "orn": ["", ""], "flourish": false, "anim": 12, "size": 78},
	{"n": "ديواني", "lang": "ar", "sample": "ديواني", "font": "deco_aref", "color": Color("f2b705"), "outline": Color("2b1a00"), "os": 10, "orn": ["", ""], "flourish": true, "anim": 2, "size": 84},
	{"n": "لالزار", "lang": "ar", "sample": "مقص", "font": "deco_lalezar", "color": Color("ffffff"), "outline": Color("b98500"), "os": 14, "orn": ["", ""], "flourish": false, "anim": 11, "size": 86},
	{"n": "كوفي", "lang": "ar", "sample": "كوفي", "font": "deco_reem", "color": Color("f2b705"), "outline": Color("000000"), "os": 12, "orn": ["", ""], "flourish": true, "anim": 12, "size": 74},
	{"n": "رقعة", "lang": "ar", "sample": "رقعة", "font": "deco_rakkas", "color": Color("ffffff"), "outline": Color("000000"), "os": 14, "orn": ["", ""], "flourish": false, "anim": 3, "size": 80},
	{"n": "Chapter", "lang": "en", "sample": "Chapter", "font": "deco_cinzel", "color": Color("ffffff"), "outline": Color("000000"), "os": 8, "orn": ["", ""], "flourish": true, "anim": 5, "size": 62},
	{"n": "Cinema", "lang": "en", "sample": "CINEMA", "font": "deco_bebas", "color": Color("f7f2e4"), "outline": Color(0, 0, 0, 0), "os": 0, "orn": ["", ""], "flourish": true, "anim": 12, "size": 90},
	{"n": "مخطوطة", "lang": "ar", "sample": "مخطوطة", "font": "deco_aref", "color": Color("ffffff"), "outline": Color("000000"), "os": 8, "orn": ["", ""], "flourish": true, "anim": 5, "size": 76},
	{"n": "وثائقي", "lang": "ar", "sample": "وثائقي", "font": "deco_reem", "color": Color("ffffff"), "outline": Color("000000"), "os": 10, "orn": ["", ""], "flourish": true, "anim": 12, "size": 70},
	{"n": "مرح", "lang": "ar", "sample": "مرح", "font": "deco_marhey", "color": Color("f2b705"), "outline": Color("000000"), "os": 14, "orn": ["", ""], "flourish": false, "anim": 9, "size": 74},
	{"n": "شريط", "lang": "ar", "sample": "شريط", "font": "deco_reem", "color": Color("ffffff"), "outline": Color(0, 0, 0, 0), "os": 0, "orn": ["", ""], "flourish": false, "anim": 13, "size": 70, "bg": Color(0, 0, 0, 0.8)},
	{"n": "عاجل", "lang": "ar", "sample": "عاجل", "font": "deco_lalezar", "color": Color("ffffff"), "outline": Color(0, 0, 0, 0), "os": 0, "orn": ["", ""], "flourish": false, "anim": 14, "size": 82, "bg": Color("d7261e")},
	{"n": "ملصق", "lang": "ar", "sample": "ملصق", "font": "deco_marhey", "color": Color("111111"), "outline": Color(0, 0, 0, 0), "os": 0, "orn": ["", ""], "flourish": false, "anim": 15, "size": 70, "bg": Color("ffffff")},
	{"n": "Label", "lang": "en", "sample": "LABEL", "font": "deco_bebas", "color": Color("111111"), "outline": Color(0, 0, 0, 0), "os": 0, "orn": ["", ""], "flourish": false, "anim": 14, "size": 92, "bg": Color("f2b705")},
	{"n": "Frame", "lang": "en", "sample": "Frame", "font": "deco_cinzel", "color": Color("ffffff"), "outline": Color("000000"), "os": 6, "orn": ["", ""], "flourish": false, "anim": 5, "size": 68, "bg": Color(0, 0, 0, 0), "border": Color("ffffff")},
	{"n": "بارز", "lang": "ar", "sample": "بارز", "font": "deco_lalezar", "color": Color("ffffff"), "outline": Color("111111"), "os": 8, "orn": ["", ""], "flourish": false, "anim": 14, "size": 92, "depth": Color("d9342b")},
	{"n": "مجسم", "lang": "ar", "sample": "مجسم", "font": "deco_rakkas", "color": Color("f2b705"), "outline": Color("111111"), "os": 8, "orn": ["", ""], "flourish": false, "anim": 13, "size": 90, "depth": Color("111111")},
	{"n": "رياضي", "lang": "ar", "sample": "هدف", "font": "deco_marhey", "color": Color("ffffff"), "outline": Color("0a3d91"), "os": 12, "orn": ["", ""], "flourish": false, "anim": 14, "size": 88, "depth": Color("0a3d91")},
	{"n": "Boom", "lang": "en", "sample": "BOOM", "font": "deco_bebas", "color": Color("f2b705"), "outline": Color("111111"), "os": 12, "orn": ["", ""], "flourish": false, "anim": 14, "size": 120, "depth": Color("b3261e")},
	{"n": "آية", "lang": "ar", "sample": "آية", "font": "deco_aref", "color": Color("ffffff"), "outline": Color("000000"), "os": 8, "orn": ["", ""], "flourish": true, "anim": 5, "size": 66},
	{"n": "Pop", "lang": "en", "sample": "POP", "font": "deco_bebas", "color": Color("ffffff"), "outline": Color("111111"), "os": 10, "orn": ["", ""], "flourish": false, "anim": 9, "size": 110, "depth": Color("1f7a5c")},
]
const ANIMS := ["ثابت", "آلة كاتبة", "نبض", "قفزة", "اهتزاز", "ظهور", "دوران", "قوس قزح", "ومضة", "تموج", "تلألؤ", "ظهور بتكبير", "انزلاق", "صعود", "ضربة", "تمايل"]

## ملصقات التفاعل: [النص، النص بعد الضغط، الأيقونة، اللون]
const CTA := {
	"follow": ["متابعة", "تتابعه", "user-plus", "d7261e"],
	"subscribe": ["اشترك", "تم الاشتراك", "circle-play", "d7261e"],
	"bell": ["فعّل الجرس", "تم التفعيل", "bell", "f2b705"],
	"like": ["إعجاب", "أعجبك", "thumbs-up", "1877f2"],
	"share": ["مشاركة", "شكراً لك", "share-2", "1f7a5c"],
	"comment": ["علّق برأيك", "بانتظارك", "message-circle", "222222"],
}
var opacity := 1.0
var quran := false
var qfont := ""
var wrap := 0.0
var vol := 1.0
var vid_in := 0.0
var vid_tex: ImageTexture
var _vid_key := ""
var kf: Array = [] # مفاتيح الحركة: [الزمن، س، ص، الحجم، الدوران]
var _kf_t := -1.0

## ينقل العنصر بين المفاتيح. يعمل فقط عند تغير الزمن حتى يبقى السحب ممكناً
func _follow_keys(t: float) -> void:
	if kf.is_empty() or is_equal_approx(t, _kf_t):
		return
	_kf_t = t
	var a: Array = kf[0]
	var b: Array = kf[-1]
	for k in kf:
		if k[0] <= t:
			a = k
		if k[0] >= t:
			b = k
			break
	var w := 0.0 if b[0] <= a[0] else smoothstep(0.0, 1.0, clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0))
	base_pos = Vector2(a[1], a[2]).lerp(Vector2(b[1], b[2]), w)
	base_scale = lerpf(a[3], b[3], w)
	base_rot = lerp_angle(a[4], b[4], w)

func add_key(t: float) -> void:
	kf = kf.filter(func(k): return absf(k[0] - t) > 0.15)
	kf.append([t, base_pos.x, base_pos.y, base_scale, base_rot])
	kf.sort_custom(func(x, y): return x[0] < y[0])
	_kf_t = t
var _cta_icon: TextureRect
var _cta_done := false
var text := "اكتب هنا"
var icon_name := ""
var style := 0
var anim := 11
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
var orn_l: Label
var orn_r: Label
var flourish := false
var _tint := Color.WHITE

func _ready() -> void:
	refresh()

func _settings(d: Dictionary, size: int, font: Font, tint: Color) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = font
	ls.font_size = size
	ls.font_color = tint
	ls.outline_color = d["outline"]
	ls.outline_size = d["os"]
	ls.shadow_color = Color(0, 0, 0, 0.55)
	ls.shadow_size = 6
	ls.shadow_offset = Vector2(5, 7)
	return ls

func refresh() -> void:
	if body:
		body.queue_free()
	body = Control.new()
	body.layout_direction = Control.LAYOUT_DIRECTION_LTR
	orn_l = null
	orn_r = null
	label = null
	flourish = false
	var d: Dictionary = DECOS[style]
	_tint = color if custom else d["color"]
	_cta_icon = null
	if icon_name.begins_with("cta:"):
		_build_cta()
	elif icon_name.begins_with("vid:"):
		var photo := TextureRect.new()
		if vid_tex == null:
			_pull(vid_in, true)
		photo.texture = vid_tex if vid_tex else UI.icon("film")
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var real := photo.texture.get_size()
		photo.size = real * (360.0 / maxf(real.x, real.y))
		body.size = photo.size
		body.add_child(photo)
		set_process(true)
	elif icon_name.begins_with("img:"):
		var photo := TextureRect.new()
		photo.texture = UI.icon(icon_name)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var real := photo.texture.get_size()
		photo.size = real * (360.0 / maxf(real.x, real.y))
		body.size = photo.size
		body.add_child(photo)
	elif icon_name != "":
		_tint = color if custom else UI.GOLD
		var t := TextureRect.new()
		t.texture = UI.icon(icon_name)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = Vector2(160, 160)
		t.modulate = _tint
		body.size = t.size
		body.add_child(t)
	else:
		label = Label.new()
		var fnt: Font = UI.fonts[d["font"]]
		if qfont != "" and UI.fonts.has(qfont):
			fnt = UI.fonts[qfont]
		label.label_settings = _settings(d, d["size"], fnt, _tint)
		label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		label.text = text
		if wrap > 0.0:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.custom_minimum_size.x = wrap
			var block := fnt.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wrap, d["size"], -1,
				TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
			label.size = Vector2(wrap, maxf(block.y + 12.0, label.get_minimum_size().y))
		else:
			label.reset_size()
		var gap := 20.0
		var w := label.size.x
		var h := label.size.y
		var orn: Array = d["orn"]
		var os := int(d["size"] * 0.7)
		var od := d.duplicate()
		od["os"] = int(d["os"] * 0.6)
		if orn[0] != "":
			orn_l = _orn(orn[0], od, os)
			w += orn_l.size.x + gap
			h = maxf(h, orn_l.size.y)
		if orn[1] != "":
			orn_r = _orn(orn[1], od, os)
			w += orn_r.size.x + gap
			h = maxf(h, orn_r.size.y)
		var x := 0.0
		if orn_l:
			orn_l.position = Vector2(x, (h - orn_l.size.y) / 2.0)
			x += orn_l.size.x + gap
		label.position = Vector2(x, (h - label.size.y) / 2.0)
		x += label.size.x + gap
		if orn_r:
			orn_r.position = Vector2(x, (h - orn_r.size.y) / 2.0)
		flourish = d["flourish"]
		body.size = Vector2(w, h + (30.0 if flourish else 0.0))
		for n in [orn_l, label, orn_r]:
			if n:
				body.add_child(n)
	add_child(body)
	body.position = -body.size / 2
	queue_redraw()

func _build_cta() -> void:
	var c: Array = CTA[icon_name.substr(4)]
	var ink := Color.BLACK if c[3] == "f2b705" else Color.WHITE
	label = Label.new()
	label.add_theme_font_override("font", UI.font_black)
	label.add_theme_font_size_override("font_size", 52)
	label.add_theme_color_override("font_color", ink)
	label.text = c[1] if _cta_done else c[0]
	label.reset_size()
	_cta_icon = TextureRect.new()
	_cta_icon.texture = UI.icon("check" if _cta_done and c[2] != "bell" else c[2])
	_cta_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cta_icon.size = Vector2(60, 60)
	_cta_icon.pivot_offset = Vector2(30, 6)
	_cta_icon.modulate = ink
	var wide := UI.font_black.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x
	label.size.x = wide
	body.size = Vector2(wide + 150, 100)
	_cta_icon.position = Vector2(body.size.x - 88, 20)
	label.position = Vector2(34, (100 - label.size.y) / 2.0)
	body.add_child(label)
	body.add_child(_cta_icon)

func _orn(glyph: String, d: Dictionary, size: int) -> Label:
	var l := Label.new()
	l.label_settings = _settings(d, size, UI.symbols, _tint)
	l.text = glyph
	l.reset_size()
	l.pivot_offset = l.size / 2.0
	return l

func half_size() -> Vector2:
	return body.size * base_scale / 2 if body else Vector2(50, 50)

func _draw() -> void:
	if body == null:
		return
	if icon_name.begins_with("cta:"):
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color("555555") if _cta_done and icon_name != "cta:bell" else Color(CTA[icon_name.substr(4)][3])
		pill.set_corner_radius_all(50)
		pill.shadow_color = Color(0, 0, 0, 0.4)
		pill.shadow_size = 8
		draw_style_box(pill, Rect2(body.position, body.size))
	var deco: Dictionary = DECOS[style]
	if icon_name == "" and deco.has("bg"):
		var box := StyleBoxFlat.new()
		box.bg_color = deco["bg"]
		box.set_corner_radius_all(18)
		if deco.has("border"):
			box.border_color = deco["border"]
			box.set_border_width_all(5)
		draw_style_box(box, Rect2(body.position - Vector2(28, 8), body.size + Vector2(56, 16)))
	if flourish:
		var y := body.position.y + body.size.y - 12.0
		var w := body.size.x * 0.42
		draw_line(Vector2(-w, y), Vector2(-16, y), _tint, 4.0, true)
		draw_line(Vector2(16, y), Vector2(w, y), _tint, 4.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 9), Vector2(9, y), Vector2(0, y + 9), Vector2(-9, y)]), _tint)
	if selected:
		draw_rect(Rect2(body.position - Vector2(12, 12), body.size + Vector2(24, 24)), UI.GOLD, false, 4.0)

func _ready_vid() -> bool:
	return icon_name.begins_with("vid:") and Media.can("previewFrame")

## يقرأ إطار الفيديو الفوقي: متزامن أثناء التصدير، وفي الخلفية أثناء المعاينة
func _pull(src: float, sync := false) -> void:
	if not _ready_vid():
		return
	if _vid_key == "":
		_vid_key = "ov%d" % get_instance_id()
	var ms := int(maxf(src, 0.0) * 1000.0)
	var path := icon_name.substr(4)
	var raw: PackedByteArray
	if sync or Media.exact:
		raw = Media.plugin.frameRaw(_vid_key + "x", path, ms, 360)
	else:
		raw = Media.plugin.previewFrame(_vid_key, path, ms, 360)
	if raw.size() <= 8:
		return
	var w := raw.decode_s32(0)
	var h := raw.decode_s32(4)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw.slice(8))
	if vid_tex and vid_tex.get_size() == Vector2(w, h):
		vid_tex.update(img)
	else:
		vid_tex = ImageTexture.create_from_image(img)
		if body and body.get_child_count() > 0 and body.get_child(0) is TextureRect:
			body.get_child(0).texture = vid_tex

var _want := 0.0

func _process(_d: float) -> void:
	if visible and _ready_vid() and not Media.exact:
		_pull(_want)

func apply_time(t: float) -> void:
	var u := t - start
	if icon_name.begins_with("vid:"):
		_want = vid_in + clampf(u, 0.0, length)
		if Media.exact and visible:
			_pull(_want)
	if icon_name.begins_with("an:") and body and body.get_child_count() > 0:
		var a: Array = Animated.LIST[icon_name.substr(3)]
		var i := int(maxf(u, 0.0) * a[1]) % int(a[0])
		(body.get_child(0).texture as AtlasTexture).region = Rect2(i % 6 * 128, i / 6 * 128, 128, 128)
	if _cta_icon != null or icon_name.begins_with("cta:"):
		# بعد ثانية ونصف «يُضغط» الزر وتتغير حالته
		var done := fmod(maxf(u, 0.0), 4.0) > 1.5
		if done != _cta_done:
			_cta_done = done
			refresh()
	_follow_keys(t)
	visible = u >= 0.0 and u <= length
	position = base_pos
	rotation = base_rot
	scale = Vector2.ONE * base_scale
	modulate = Color.WHITE
	if label:
		label.visible_ratio = 1.0
	if orn_l:
		orn_l.rotation = sin(u * 4.0) * 0.3
		orn_l.scale = Vector2.ONE * (1.0 + 0.15 * sin(u * 6.0))
	if orn_r:
		orn_r.rotation = -sin(u * 4.0) * 0.3
		orn_r.scale = Vector2.ONE * (1.0 + 0.15 * sin(u * 6.0 + 1.5))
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
		10:
			modulate.a = 0.8 + 0.2 * sin(u * 7.0)
			scale *= 1.0 + 0.04 * sin(u * 3.0)
		11:
			var k := clampf(u / 0.6, 0.0, 1.0) - 1.0
			scale *= 1.0 + 2.70158 * k * k * k + 1.70158 * k * k
			modulate.a = clampf(u / 0.2, 0.0, 1.0)
		12:
			var k := ease(clampf(u / 0.7, 0.0, 1.0), 0.25)
			position.x -= (1.0 - k) * 320.0
			modulate.a = k
		13:
			var k := ease(clampf(u / 0.5, 0.0, 1.0), 0.25)
			position.y += (1.0 - k) * 220.0
			modulate.a = k
		14:
			var k := clampf(u / 0.25, 0.0, 1.0)
			scale *= 1.0 + 1.6 * (1.0 - k) * (1.0 - k)
			modulate.a = k
		15: rotation += sin(u * 2.5) * 0.07
	if icon_name.begins_with("cta:"):
		var press := absf(fmod(maxf(u, 0.0), 4.0) - 1.5)
		if press < 0.15:
			scale *= 0.88 + 0.8 * press
		if icon_name == "cta:bell" and _cta_icon:
			_cta_icon.rotation = sin(u * 18.0) * 0.45 * maxf(0.0, sin(u * 2.5))
	modulate.a *= opacity
