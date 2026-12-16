extends VBoxContainer
## النص المكتوب أسفل الفيديو: كل كلمة تظهر وقت نطقها، وتحتها الترجمة

const STYLES := [
	{"n": "أصفر", "spoken": "ffc629", "rest": "ffffff", "bg": Color(0, 0, 0, 0)},
	{"n": "شريط أسود", "spoken": "ffffff", "rest": "8d8878", "bg": Color(0, 0, 0, 0.75)},
	{"n": "كتابة تدريجية", "spoken": "ffffff", "rest": "00000000", "bg": Color(0, 0, 0, 0)},
]
var style := 0
var line := RichTextLabel.new()
var sub := Label.new()
var _key := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	alignment = BoxContainer.ALIGNMENT_END
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(line)
	add_child(sub)
	hide()

func layout(canvas: Vector2i) -> void:
	var fs := int(mini(canvas.x, canvas.y) * 0.062)
	position = Vector2(canvas.x * 0.05, canvas.y * 0.55)
	size = Vector2(canvas.x * 0.9, canvas.y * 0.38)
	line.add_theme_font_override("normal_font", UI.font_black)
	line.add_theme_font_size_override("normal_font_size", fs)
	line.add_theme_constant_override("outline_size", int(fs * 0.22))
	line.add_theme_color_override("font_outline_color", Color.BLACK)
	sub.add_theme_font_size_override("font_size", int(fs * 0.72))
	sub.add_theme_constant_override("outline_size", int(fs * 0.18))
	sub.add_theme_color_override("font_outline_color", Color.BLACK)
	sub.add_theme_color_override("font_color", UI.GOLD_LIGHT)
	_key = ""

func show_line(cap: Dictionary, src: float) -> void:
	if cap.is_empty():
		hide()
		return
	var words: PackedStringArray = cap.text.split(" ", false)
	var spoken := 0
	if words.size() == cap.starts.size():
		for s in cap.starts:
			if src >= float(s):
				spoken += 1
	else: # عُدِّل النص يدوياً: توزيع متساوٍ
		spoken = int(ceil(words.size() * clampf((src - cap.start) / maxf(0.1, cap.end - cap.start), 0.0, 1.0)))
	show()
	var key := "%s|%d|%d|%s" % [cap.text, spoken, style, cap.tr]
	if key == _key:
		return
	_key = key
	var st: Dictionary = STYLES[style]
	var parts := PackedStringArray()
	for i in words.size():
		var hidden: bool = i >= spoken and st.rest == "00000000"
		var color: String = st.spoken if i < spoken else st.rest
		var word := words[i].replace("[", "[lb]")
		parts.append("[color=#%s]%s%s[/color]" % [color, "[outline_color=#00000000]" if hidden else "", word + ("[/outline_color]" if hidden else "")])
	line.text = "[center]" + " ".join(parts) + "[/center]"
	var box := StyleBoxFlat.new()
	box.bg_color = st.bg
	box.set_corner_radius_all(16)
	box.set_content_margin_all(10)
	line.add_theme_stylebox_override("normal", box)
	sub.text = cap.tr
	sub.visible = cap.tr != ""
