extends Control
## خط زمني متعدد المقاطع. المعاينة من إطارات مستخرجة، والتصدير إطاراً بإطار

const Stage := preload("res://scripts/stage.gd")
const Timeline := preload("res://scripts/timeline.gd")
const Trends := preload("res://scripts/trends.gd")
const Projects := preload("res://scripts/projects.gd")
const Smart := preload("res://scripts/smart.gd")
const MusicPanel := preload("res://scripts/music_panel.gd")
const CaptionsPanel := preload("res://scripts/captions_panel.gd")
const QuranPanel := preload("res://scripts/quran_panel.gd")
var project_id := ""
var captions: Array = [] # {path, start, end, text, starts, tr} بزمن المصدر
var cap_panel: Control
const PREVIEW_FPS := 5.0
const FPS := 30
const TRANSITIONS := [["بدون", "x"], ["تلاشي", "contrast"], ["زووم", "zoom-in"], ["بياض", "zap"],
	["انزلاق يمين", "arrow-right"], ["انزلاق يسار", "arrow-left"], ["صعود", "arrow-up-from-line"],
	["دوران", "rotate-cw"], ["ضبابي", "droplet"], ["تشويش", "activity"]]
## [الاسم، طول اللقطة بالثواني]
const MONTAGE := [["إيقاع سريع", 1.0], ["متوسط", 2.0], ["سينمائي هادئ", 3.5]]
## منحنيات السرعة: سرعات نسبية لأجزاء متساوية من المقطع، ومدته لا تتغير
const CURVES := [["ثابتة", []], ["بطل المونتاج", [2.2, 2.2, 0.35, 0.35, 2.2, 2.2]], ["تسارع", [0.3, 0.6, 1.0, 1.6, 2.5]],
	["تباطؤ", [2.5, 1.6, 1.0, 0.6, 0.3]], ["ومضة", [0.4, 3.0, 0.4, 3.0, 0.4]], ["لقطة بطيئة", [3.0, 3.0, 0.2, 0.2, 3.0, 3.0]]]
var bpm := 120.0
var smart := Smart.new()

var main: Control
var source := ""
var start_tab := ""
var stage := Stage.new()
var clips: Array = [] # {path, in, out, speed, frames, fx, trans}
var time := 0.0
var playing := false
var music := ""
var music_vol := 1.0
var music_fade := true
var quran: Array = [] # {path, at, dur}: تلاوة الآيات
var quran_vol := 1.0
var _mix_file := ""
var _mix_sig := ""
var _live := {} # الإطار الحي المطلوب: {path, ms}
var _audio_check := 0.0
var busy := false
var info := UI.label("00:00 / 00:00", 24, UI.TEXT)
var panel := VBoxContainer.new()
var timeline := Timeline.new()
var play_btn: Button
var badge: Label
var cats: HBoxContainer
var _shown := ""
var _hist: Array = []
var _redo: Array = []
var _thumbs: Array[TextureRect] = []
const MOTIONS := ["بدون", "تقريب", "ابتعاد", "تحرك يمين", "تحرك يسار", "نبضة", "اهتزاز", "ميلان"]
var _cat_ids := ["edit", "smart", "audio", "quran", "captions", "text", "sticker", "fx", "filters", "adjust", "ratio"]

func _ready() -> void:
	stage.add_video_cb = _add_video_layer
	if Media.plugin == null:
		UI.toast("الفيديو يحتاج إضافة أندرويد: راجع README")
		main.go_home.call_deferred()
		return
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 34
	v.offset_left = 12
	v.offset_right = -12
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	var top := HBoxContainer.new()
	top.add_child(UI.icon_button("arrow-right", _leave))
	var title := UI.label("تحرير الفيديو", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UI.icon_button("save", save_project.bind(true)))
	top.add_child(UI.button("تصدير", _export, UI.ACCENT, "upload"))
	v.add_child(top)

	v.add_child(stage)
	stage.layout_direction = Control.LAYOUT_DIRECTION_LTR
	badge = UI.label("HD 9:16", 20, UI.GOLD)
	badge.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0.6), 12, UI.GOLD, 1))
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.offset_left = -130
	badge.offset_right = -14
	badge.offset_top = 14
	badge.offset_bottom = 54
	stage.add_child(badge)

	var bar := HBoxContainer.new()
	bar.layout_direction = Control.LAYOUT_DIRECTION_LTR
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0), 0))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(info)
	play_btn = UI.icon_button("play", _toggle_play, UI.ACCENT)
	play_btn.custom_minimum_size = Vector2(110, 76)
	bar.add_child(play_btn)
	var right := HBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(UI.icon_button("undo-2", _undo))
	right.add_child(UI.icon_button("redo-2", _redo_step))
	bar.add_child(right)
	v.add_child(bar)

	timeline.scrubbed.connect(func(t): _audio_key = ""; _seek(t, true))
	timeline.add_pressed.connect(func(): Media.pick("video", _import))
	timeline.drag_started.connect(func(): _set_playing(false))
	v.add_child(timeline)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UI.sheet())
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	sheet.add_child(inner)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 190
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	inner.add_child(scroll)
	cats = UI.tabbar([
		["scissors", "تعديل", _tab.bind("edit")],
		["wand-sparkles", "ذكي", _tab.bind("smart")],
		["audio-lines", "الصوت", _tab.bind("audio")],
		["book-open", "قرآن", _tab.bind("quran")],
		["captions", "نص آلي", _tab.bind("captions")],
		["type", "النص", _tab.bind("text")],
		["sticker", "ملصقات", _tab.bind("sticker")],
		["aperture", "المؤثرات", _tab.bind("fx")],
		["palette", "الفلاتر", _tab.bind("filters")],
		["sliders-horizontal", "الضبط", _tab.bind("adjust")],
		["ratio", "المقاس", _tab.bind("ratio")]])
	# كل الأقسام تظهر دون تمرير
	cats.add_theme_constant_override("separation", 2)
	for b in cats.get_children():
		b.add_theme_font_size_override("font_size", 15)
		b.clip_text = true
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var st: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
			st.content_margin_left = 2
			st.content_margin_right = 2
			b.add_theme_stylebox_override(state, st)
	inner.add_child(cats)
	v.add_child(sheet)
	var first := start_tab if start_tab != "" else "edit"
	var idx := _cat_ids.find(first)
	if idx >= 0:
		UI.select_tab(cats, idx)
	_tab(first)
	if project_id != "":
		_load_project()
		return
	project_id = Projects.new_id()
	await _import(source)
	if not main.pending_template.is_empty() and not clips.is_empty():
		stage.add_template(main.pending_template)
		main.pending_template = {}
	if not main.pending_trend.is_empty() and not clips.is_empty():
		apply_trend(main.pending_trend)
		main.pending_trend = {}

func apply_trend(t: Dictionary) -> void:
	if t.has("shot"):
		_auto_montage(t["shot"])
	for c in clips:
		if not t.has("shot"):
			c["motion"] = t["motion"]
			c["trans"] = t["trans"]
		if t.has("curve") and not c.get("freeze", false):
			c["curve"] = t["curve"]
	Trends.apply(stage, t)
	_rebuild()
	_seek(0.0)

func _draw() -> void:
	UI.backdrop(self, size)

# ---------- التبويبات ----------

func _tab(tab: String) -> void:
	for c in panel.get_children():
		c.hide()
	var box: Control = panel.get_node_or_null(tab)
	if box == null:
		box = _make_tab(tab)
		box.name = tab
		panel.add_child(box)
	box.show()

## صفحة فرعية داخل قسم «تعديل»
func _show_sub(tab: String) -> void:
	_tab(tab)

func _remove_music() -> void:
	music = ""
	UI.toast("أزيلت الموسيقى")

func _thumb_tile(title: String, params: Dictionary, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(124, 156)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, UI.box(UI.CARD, 20, Color(UI.GOLD, 0.3), 1))
	b.pressed.connect(cb)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 9
	col.offset_top = 9
	col.offset_right = -9
	col.offset_bottom = -4
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(104, 104)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/media.gdshader")
	m.set_shader_parameter("t", 0.35)
	for k in params:
		m.set_shader_parameter(k, params[k])
	tr.material = m
	tr.texture = stage.media.texture
	_thumbs.append(tr)
	col.add_child(tr)
	var l := UI.label(title, 19)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	b.add_child(col)
	return b

func _thumb_row(tiles: Array) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = 164
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	for t in tiles:
		row.add_child(t)
	return sc

func _make_tab(tab: String) -> Control:
	var box := VBoxContainer.new()
	match tab:
		"smart":
			var epic := UI.button("مونتاج كامل بضغطة", _epic, UI.ACCENT, "wand-sparkles")
			epic.mouse_filter = Control.MOUSE_FILTER_PASS
			box.add_child(epic)
			box.add_child(UI.label("يحذف الجمود، ويضيف تشويقة وحلقة وشريط تقدم", 17, UI.MUTED))
			box.add_child(UI.strip([["زووم مع الكلام", _talk_zoom, "captions"], ["احفظ غلاف", _cover, "image"]]))
			for t in [["مدة مضبوطة", "يختصر فيديوك ويبقي أكثر اللقطات حركة", "timer", null],
					["احذف الجمود", "يقص اللحظات التي لا يتحرك فيها شيء", "scissors", _cut_still],
					["إعادة اللقطة", "يعيد آخر لحظة ببطء ويقرّب على مكان الحركة", "rotate-ccw", _replay],
					["تشويقة البداية", "يضع ثلاث ومضات من أقوى اللحظات أول الفيديو", "zap", _teaser],
					["حلقة بلا نهاية", "يجعل النهاية تعود إلى البداية دون قفزة", "rotate-cw", _seamless]]:
				if t[3] == null:
					var head := UI.label(t[0] + " — " + t[1], 20, UI.GOLD)
					box.add_child(head)
					box.add_child(UI.strip([["15 ثانية", _fit.bind(15.0), "timer"], ["30 ثانية", _fit.bind(30.0), "timer"],
						["60 ثانية", _fit.bind(60.0), "timer"]]))
					continue
				var b := UI.button(t[0], t[3], UI.CARD, t[2])
				b.mouse_filter = Control.MOUSE_FILTER_PASS
				box.add_child(b)
				var hint := UI.label(t[1], 17, UI.MUTED)
				box.add_child(hint)
		"edit":
			box.add_child(UI.toolgrid([
				["clapperboard", "مونتاج", _show_sub.bind("montage")],
				["scissors", "تقسيم", _split],
				["gauge", "السرعة", _show_sub.bind("speed")],
				["arrow-left-right", "الانتقالات", _show_sub.bind("trans")],
				["trash", "حذف", _delete],
				["copy", "تكرار", _duplicate],
				["mirror-rectangular", "عكس", _mirror],
				["activity", "الحركة", _show_sub.bind("motion")],
				["rotate-cw", "تدوير", _turn],
				["mirror-rectangular", "قلب رأسي", _vflip],
				["zoom-in", "تكبير", _show_sub.bind("zoom")],
				["arrow-right", "تقديم", _move_left],
				["arrow-left", "تأخير", _move_right],
				["plus", "فيديو", func(): Media.pick("video", _import)],
				["volume-x", "كتم", _mute],
				["snowflake", "تجميد", _freeze]], 5))
		"montage":
			box.add_child(UI.toolgrid([
				["image", "إضافة صورة", func(): Media.pick("image", _import_image)],
				["layers", "صورة فوق", func(): Media.pick("image", stage.add_image)],
				["film", "فيديو فوق", func(): Media.pick("video", _add_video_layer)],
				["rotate-cw", "بوميرانغ", _boomerang],
				["check", "التأثير للكل", _look_all],
				["arrow-right", "قص ما قبل", _trim.bind(true)],
				["arrow-left", "قص ما بعد", _trim.bind(false)],
				["rotate-ccw", "عكس الزمن", _reverse],
				["layers", "انتقال للكل", _trans_all],
				["library-big", "المكتبة", func(): main.open_library(_import_image)]], 5))
			box.add_child(UI.label("مونتاج تلقائي بضغطة", 20, UI.MUTED))
			var list := []
			for p in MONTAGE:
				list.append([p[0], _auto_montage.bind(p[1]), "wand-sparkles"])
			box.add_child(UI.strip(list))
			box.add_child(UI.label("مونتاج على إيقاع الأغنية", 20, UI.MUTED))
			box.add_child(UI.slider("BPM", 60.0, 180.0, bpm, func(v): bpm = v))
			box.add_child(UI.button("قطّع على الإيقاع", _beat_montage, UI.ACCENT, "drum"))
			box.add_child(UI.slider("مدة الصورة", 0.5, 10.0, 3.0, _still_length))
		"motion":
			var list := []
			for i in MOTIONS.size():
				list.append([MOTIONS[i], _set_clip.bind("motion", i), "activity"])
			box.add_child(UI.strip(list))
		"zoom":
			box.add_child(UI.slider("تكبير المقطع", 1.0, 3.0, 1.0, _zoom_clip))
		"audio":
			box.add_child(UI.toolrow([
				["audio-lines", "إضافة موسيقى", func(): Media.pick("audio", _set_music)],
				["trash", "إزالة الموسيقى", _remove_music]]))
			box.add_child(UI.label("من جهازك: أي صيغة صوت", 18, UI.MUTED))
			box.add_child(UI.slider("صوت المقطع", 0.0, 2.0, 1.0, _clip_vol))
			box.add_child(UI.slider("صوت الموسيقى", 0.0, 2.0, music_vol, func(v): music_vol = v))
			var fade := CheckButton.new()
			fade.text = "تلاشي الموسيقى في البداية والنهاية"
			fade.button_pressed = music_fade
			fade.toggled.connect(func(on): music_fade = on)
			box.add_child(fade)
			var online := MusicPanel.new()
			online.editor = self
			box.add_child(online)
		"quran":
			var q := QuranPanel.new()
			q.editor = self
			q.vol = quran_vol
			return q
		"captions":
			cap_panel = CaptionsPanel.new()
			cap_panel.editor = self
			return cap_panel
		"text":
			return stage.text_tools(true)
		"sticker":
			return stage.sticker_tools(true)
		"adjust":
			return stage.adjust_tools()
		"fx":
			var tiles := []
			for i in Stage.FX_NAMES.size():
				tiles.append(_thumb_tile(Stage.FX_NAMES[i], {"fx": i}, _set_clip.bind("fx", i)))
			box.add_child(_thumb_row(tiles))
			box.add_child(stage.look_tools())
		"trans":
			var list := []
			for i in TRANSITIONS.size():
				list.append([TRANSITIONS[i][0], _set_clip.bind("trans", i), TRANSITIONS[i][1]])
			var tools := []
			for it in list:
				tools.append([it[2], it[0], it[1]])
			box.add_child(UI.toolrow(tools))
			box.add_child(UI.label("الانتقال يُطبّق في بداية المقطع الحالي", 20, UI.MUTED))
		"filters":
			var tiles := []
			for n in Stage.PRESETS:
				var vals: Array = Stage.PRESETS[n]
				var params := {}
				for i in 5:
					params[Stage.PRESET_PARAMS[i]] = vals[i]
				tiles.append(_thumb_tile(n, params, _apply_filter.bind(vals)))
			box.add_child(_thumb_row(tiles))
		"speed":
			var list := []
			for sp in [0.25, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0]:
				list.append(["%sx" % sp, _set_clip.bind("speed", sp), "gauge"])
			box.add_child(UI.strip(list))
			box.add_child(UI.label("منحنيات السرعة", 20, UI.MUTED))
			var curves := []
			for i in CURVES.size():
				curves.append([CURVES[i][0], _set_curve.bind(i), "spline"])
			box.add_child(UI.strip(curves))
			box.add_child(UI.label("الصوت يتبع السرعة دون تغيّر طبقته", 20, UI.MUTED))
		_:
			var list := []
			for r in [["9:16", Vector2i(720, 1280), "rectangle-vertical"], ["1:1", Vector2i(720, 720), "square"], ["16:9", Vector2i(1280, 720), "rectangle-horizontal"]]:
				list.append([r[0], _ratio.bind(r[1]), r[2]])
			box.add_child(UI.strip(list))
			box.add_child(UI.label("لون الخلفية", 20, UI.MUTED))
			box.add_child(UI.swatches(func(c): stage.back.color = c))
			box.add_child(UI.label("الإطار", 20, UI.MUTED))
			var frames := []
			for i in stage.decor.FRAMES.size():
				frames.append([stage.decor.FRAMES[i], _decor.bind("frame", i), "square"])
			box.add_child(UI.strip(frames))
			for d in [["progress", "شريط التقدم"], ["fade", "تلاشي البداية والنهاية"], ["countdown", "عد تنازلي 3 2 1"]]:
				var check := CheckButton.new()
				check.text = d[1]
				check.button_pressed = stage.decor.get(d[0])
				check.toggled.connect(func(on): _decor(d[0], on))
				box.add_child(check)
			var blur_bg := CheckButton.new()
			blur_bg.text = "خلفية مموهة"
			blur_bg.toggled.connect(func(on): stage.fill.visible = on)
			box.add_child(blur_bg)
	return box

func _apply_filter(vals: Array) -> void:
	for i in 5:
		stage.set_param(Stage.PRESET_PARAMS[i], vals[i])

func _ratio(s: Vector2i) -> void:
	stage.set_canvas(s)
	badge.text = "HD %s" % ("9:16" if s.x < s.y else ("1:1" if s.x == s.y else "16:9"))
	for it in stage.items:
		it.base_pos = it.base_pos.clamp(Vector2.ZERO, Vector2(s))

func _set_music(path: String) -> void:
	music = path
	UI.toast("أضيفت الموسيقى، وتُسمع في المعاينة والتصدير")

## يضع آيات وتلاوتها: نص في وقته وصوت متتابع، ويضبط طول الفيديو على التلاوة
func quran_place(lines: Array, opt: Dictionary) -> void:
	quran_clear()
	quran_vol = opt["vol"]
	var t := 0.5
	for l in lines:
		quran.append({"path": l["path"], "at": t, "dur": l["dur"]})
		stage.add_quran_line(l["text"], t, l["dur"] + 0.25, opt)
		t += l["dur"] + 0.3
	t += 0.5
	if not clips.is_empty():
		_snap()
		_fit_length(t)
		if opt["mute"]:
			for c in clips:
				c["mute"] = true
		stage.set_param("brightness", -opt["dim"])
		_rebuild()
		_mix_sig = ""
	UI.toast("أُضيفت %d آية. المدة %.0f ثانية" % [lines.size(), t] if not clips.is_empty() else "أضف خلفية ثم أعد الضغط ليضبط طول الفيديو")

func quran_clear() -> void:
	quran = []
	stage.remove_quran()
	_mix_sig = ""

## يطيل الخلفية بالتكرار أو يقصّها حتى تساوي مدة التلاوة
func _fit_length(total: float) -> void:
	if clips.size() == 1 and clips[0].get("image", false) and _length(clips[0]) < total:
		clips[0]["out"] = clips[0]["in"] + total * clips[0]["speed"]
	else:
		var base := _copy_clips(clips)
		var guard := 0
		while _total() < total - 0.01 and guard < 300:
			for c in base:
				var d: Dictionary = c.duplicate()
				d["trans"] = 0
				clips.append(d)
			guard += 1
	var at := _locate(total - 0.001)
	if at[0] >= 0 and _total() > total + 0.01:
		var parts := _cut(clips[at[0]], at[1] + 0.001)
		if _length(parts[0]) >= 0.05:
			clips[at[0]] = parts[0]
			clips.resize(at[0] + 1)

func _clip_vol(v: float) -> void:
	var i: int = _locate(time)[0]
	if i >= 0:
		clips[i]["vol"] = v

## فيديو فوق الفيديو: ننسخه إلى التطبيق ثم نضعه طبقة تبدأ عند المؤشر
func _add_video_layer(path: String) -> void:
	if clips.is_empty():
		UI.toast("أضف فيديو أولاً")
		return
	if Media.can("importCopy"):
		DirAccess.make_dir_recursive_absolute("user://media")
		var local := ProjectSettings.globalize_path("user://media/%d.mp4" % Time.get_ticks_usec())
		if Media.plugin.importCopy(path, local):
			path = local
	var meta = JSON.parse_string(Media.plugin.probe(path))
	if not (meta is Dictionary) or float(meta.get("duration", 0)) <= 0:
		UI.toast("تعذر قراءة الفيديو")
		return
	stage.add_video(path, minf(float(meta.duration) / 1000.0, 180.0))
	UI.toast("أُضيف الفيديو فوق المشهد. اسحبه وغيّر حجمه")

# ---------- التراجع والإعادة ----------

func _copy_clips(arr: Array) -> Array:
	var out := []
	for c in arr:
		out.append(c.duplicate())
	return out

func _snap() -> void:
	_hist.append(_copy_clips(clips))
	if _hist.size() > 30:
		_hist.pop_front()
	_redo.clear()

func _undo() -> void:
	if _hist.is_empty():
		return
	_redo.append(_copy_clips(clips))
	clips = _hist.pop_back()
	_rebuild()

func _redo_step() -> void:
	if _redo.is_empty():
		return
	_hist.append(_copy_clips(clips))
	clips = _redo.pop_back()
	_rebuild()

# ---------- الاستيراد ----------

func _import(path: String) -> void:
	busy = true
	_set_playing(false)
	if Media.can("importCopy"):
		var wait := UI.loading("ننسخ الفيديو", false)
		await get_tree().process_frame
		await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute("user://media")
		var local := ProjectSettings.globalize_path("user://media/%d.mp4" % Time.get_ticks_usec())
		if Media.plugin.importCopy(path, local):
			path = local
		wait.queue_free()
	var meta = JSON.parse_string(Media.plugin.probe(path))
	if not (meta is Dictionary) or float(meta.get("duration", 0)) <= 0:
		busy = false
		UI.toast("تعذر قراءة الفيديو")
		return
	var dur := minf(float(meta.duration) / 1000.0, 180.0)
	var dir := "user://frames_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var ld := UI.loading("نجهّز الفيديو")
	var total := int(ceil(dur * PREVIEW_FPS))
	var frames: Array[String] = []
	for i in total:
		var file := "%s/%05d.jpg" % [dir, i]
		if Media.plugin.frame(path, int(i * 1000.0 / PREVIEW_FPS), 640, ProjectSettings.globalize_path(file)):
			frames.append(file)
		elif not frames.is_empty():
			frames.append(frames.back())
		ld.set_progress(float(i + 1) / total, "إطار %d من %d" % [i + 1, total])
		await get_tree().process_frame
		if ld.cancelled or not is_inside_tree():
			break
	var ok := not ld.cancelled and not frames.is_empty()
	ld.queue_free()
	busy = false
	if ok:
		_snap()
		clips.append({"path": path, "in": 0.0, "out": dur, "speed": 1.0, "frames": frames, "fx": 0, "trans": 0, "flip": false, "mute": false, "freeze": false})
		if clips.size() == 1:
			_fit_canvas(frames[0])
		_rebuild()

## يختار مقاس اللوحة الأقرب لشكل الفيديو حتى يظهر دون فراغات كبيرة
func _fit_canvas(file: String) -> void:
	var first := Image.load_from_file(file)
	if first == null:
		return
	var a := float(first.get_width()) / first.get_height()
	if a > 1.3:
		_ratio(Vector2i(1280, 720))
	elif a > 0.8:
		_ratio(Vector2i(720, 720))
	else:
		_ratio(Vector2i(720, 1280))

# ---------- المقاطع والزمن ----------

func _length(c: Dictionary) -> float:
	return (c["out"] - c["in"]) / c["speed"]

func _total() -> float:
	var s := 0.0
	for c in clips:
		s += _length(c)
	return s

## يعيد [رقم المقطع، الزمن داخله]
func _locate(t: float) -> Array:
	for i in clips.size():
		var l := _length(clips[i])
		if t < l or i == clips.size() - 1:
			return [i, clampf(t, 0.0, l)]
		t -= l
	return [-1, 0.0]

func _rebuild() -> void:
	stage.decor.total = _total()
	timeline.clips = clips
	timeline.refresh()
	_shown = ""
	_seek(minf(time, _total()))
	timeline.set_time.call_deferred(minf(time, _total()))

## حركة كاميرا على الصورة نفسها، تظهر في المعاينة والتصدير
func _apply_motion(kind: int, local: float, length: float) -> void:
	var m: TextureRect = stage.media
	var u := clampf(local / length, 0.0, 1.0)
	var zoom := 1.0
	var shift := Vector2.ZERO
	var angle := 0.0
	match kind:
		1: zoom = 1.0 + 0.25 * u
		2: zoom = 1.25 - 0.25 * u
		3, 4:
			zoom = 1.2
			shift.x = m.size.x * 0.09 * (u * 2.0 - 1.0) * (1.0 if kind == 3 else -1.0)
		5: zoom = 1.0 + 0.12 * pow(1.0 - fmod(local * 2.0, 1.0), 3.0)
		6:
			zoom = 1.08
			shift = Vector2(sin(local * 47.0), cos(local * 39.0)) * m.size.x * 0.012
		7:
			zoom = 1.15
			angle = sin(local * 2.2) * 0.05
	m.pivot_offset = m.size / 2.0
	m.scale = Vector2(zoom, zoom)
	m.position = shift
	m.rotation = angle

func _turn() -> void:
	var i: int = _locate(time)[0]
	if i >= 0:
		_set_clip("turn", (int(clips[i].get("turn", 0)) + 1) % 4)

func _vflip() -> void:
	var i: int = _locate(time)[0]
	if i >= 0:
		_set_clip("vflip", not clips[i].get("vflip", false))

func _zoom_clip(v: float) -> void:
	var i: int = _locate(time)[0]
	if i >= 0:
		clips[i]["zoom"] = v
		_seek(time)

## يضاف فوق حركة المقطع
func _apply_transform(c: Dictionary) -> void:
	var m: TextureRect = stage.media
	m.flip_v = c.get("vflip", false)
	var turn := int(c.get("turn", 0))
	var k: float = c.get("zoom", 1.0)
	if turn % 2 == 1 and m.texture:
		var t := m.texture.get_size()
		var fit := minf(m.size.x / t.x, m.size.y / t.y)
		var shown := t * fit
		k *= minf(m.size.x / shown.y, m.size.y / shown.x)
	m.scale *= k
	m.rotation += turn * PI / 2.0
	if c.has("focus") and m.texture: # تقريب على مكان الحركة دون إظهار حواف
		var t := m.texture.get_size()
		var shown := t * minf(m.size.x / t.x, m.size.y / t.y)
		var off := Vector2(float(c["focus"][0]) - 0.5, float(c["focus"][1]) - 0.5) * shown
		if c["flip"]:
			off.x = -off.x
		if m.flip_v:
			off.y = -off.y
		var room := shown * maxf(0.0, m.scale.x - 1.0) / 2.0
		m.position += (-off * m.scale.x).clamp(-room, room)

func _decor(prop: String, value) -> void:
	stage.decor.set(prop, value)
	stage.decor.queue_redraw()

func _source_time(c: Dictionary, local: float) -> float:
	if c.get("freeze", false):
		return c["in"]
	var passed: float = local * c["speed"]
	var curve := int(c.get("curve", 0))
	if curve > 0:
		var span: float = c["out"] - c["in"]
		passed = span * _warp(clampf(passed / span, 0.0, 1.0), CURVES[curve][1])
	if c.get("reverse", false):
		return maxf(c["in"], c["out"] - passed - 0.001)
	return c["in"] + passed

## نسبة ما مضى من المصدر عند النسبة u من مدة المقطع
func _warp(u: float, profile: Array) -> float:
	var total := 0.0
	var done := 0.0
	for i in profile.size():
		total += profile[i]
		done += profile[i] * clampf(u * profile.size() - i, 0.0, 1.0)
	return done / total

## الصوت يُحذف من الصور والمقاطع المجمدة والمكتومة فقط
func _silent(c: Dictionary) -> bool:
	return c.get("mute", false) or c.get("freeze", false)

## يقسم المقطع بعد local ثانية من بدايته إلى [الأول، الثاني] بترتيب العرض
func _cut(c: Dictionary, local: float) -> Array:
	var first := c.duplicate()
	var second := c.duplicate()
	if c.get("freeze", false): # اللقطة الثابتة نفسها في الجزأين
		first["out"] = c["in"] + local
		second["out"] = c["out"] - local
		return [first, second]
	var at := _source_time(c, local)
	first.erase("curve") # المنحنى يخص المقطع كاملاً
	second.erase("curve")
	if c.get("reverse", false):
		first["in"] = at
		second["out"] = at
	else:
		first["out"] = at
		second["in"] = at
	return [first, second]

func _caption_at(path: String, src: float) -> Dictionary:
	for cap in captions:
		if cap.path == path and src >= cap.start - 0.05 and src <= cap.end + 0.35:
			return cap
	return {}

func _apply_clip(i: int, local: float) -> void:
	var c: Dictionary = clips[i]
	stage.set_param("fx", c["fx"])
	stage.media.flip_h = c["flip"]
	if stage.decor.tag != c.get("tag", ""):
		stage.decor.tag = c.get("tag", "")
		stage.decor.queue_redraw()
	_apply_motion(int(c.get("motion", 0)), local, maxf(0.1, _length(c)))
	_apply_transform(c)
	var at_src := _source_time(c, local)
	stage.captions.show_line(_caption_at(c["path"], at_src), at_src)
	var k := clampf(local / 0.5, 0.0, 1.0)
	_apply_transition(int(c["trans"]), k)

## k من 0 إلى 1 خلال أول نصف ثانية من المقطع
func _apply_transition(kind: int, k: float) -> void:
	var m: TextureRect = stage.media
	var rest := pow(1.0 - k, 2)
	var tint := 1.0
	var soft := 0.0
	match kind:
		1: tint = k
		2: m.scale *= 1.0 + 0.45 * rest
		3: tint = 1.0 + 4.0 * (1.0 - k)
		4: m.position.x -= m.size.x * rest
		5: m.position.x += m.size.x * rest
		6: m.position.y += m.size.y * rest
		7:
			m.rotation += rest * 1.4
			m.scale *= 1.0 + 0.4 * rest
		8: soft = 5.0 * (1.0 - k)
		9:
			if k < 1.0:
				stage.set_param("fx", 1)
	stage.set_param("tint", tint)
	stage.set_param("soft", soft)

func _show_texture(file: String) -> void:
	if file != _shown:
		_shown = file
		var image := Image.load_from_file(file)
		if image:
			stage.media.texture = ImageTexture.create_from_image(image)
			stage.set_fill(image)
			for t in _thumbs:
				t.texture = stage.media.texture

func _fmt(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]

func _seek(t: float, from_user := false) -> void:
	time = t
	info.text = "%s / %s" % [_fmt(t), _fmt(_total())]
	if not from_user:
		timeline.set_time(t)
	var at := _locate(t)
	if at[0] < 0:
		stage.media.texture = null
		stage.fill.texture = null
		_live = {}
		return
	var c: Dictionary = clips[at[0]]
	_apply_clip(at[0], at[1])
	var src := _source_time(c, at[1])
	var frames: Array = c["frames"]
	_show_texture(frames[clampi(int(src * PREVIEW_FPS), 0, frames.size() - 1)])
	if not c.get("image", false) and Media.can("previewFrame"):
		_live = {"path": c["path"], "ms": int(src * 1000.0)}
	else:
		_live = {}
	stage.set_time(t)

## إطار حي من المشفّر بدل الصور المستخرجة: معاينة سلسة
func _show_raw(raw: PackedByteArray) -> void:
	var w := raw.decode_s32(0)
	var h := raw.decode_s32(4)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw.slice(8))
	var tex := stage.media.texture
	if tex is ImageTexture and _shown == "live" and tex.get_size() == Vector2(w, h):
		tex.update(img)
	else:
		stage.media.texture = ImageTexture.create_from_image(img)
		for t in _thumbs:
			t.texture = stage.media.texture
	_shown = "live"
	if Engine.get_process_frames() % 6 == 0:
		stage.set_fill(img)

func _live_poll() -> void:
	if _live.is_empty() or busy:
		return
	var raw: PackedByteArray = Media.plugin.previewFrame("main", _live["path"], _live["ms"], 640)
	if raw.size() > 8:
		_show_raw(raw)

func _toggle_play() -> void:
	if playing:
		_set_playing(false)
		return
	if busy or clips.is_empty():
		return
	busy = true
	await _prepare_mix()
	busy = false
	_set_playing(true)

func _set_playing(on: bool) -> void:
	playing = on
	_stop_audio()
	if play_btn:
		play_btn.icon = UI.icon("pause" if on else "play")

func _process(delta: float) -> void:
	_live_poll()
	if playing and not busy and not clips.is_empty():
		var next := fmod(time + delta, _total())
		if next < time: # عاد إلى البداية
			_audio_key = ""
		_seek(next)
		_sync_audio()
		_audio_check += delta
		if _audio_check > 1.0:
			_audio_check = 0.0
			_drift_fix()

var _audio_key := ""

## قطع الصوت: كل مقطع فيديو، والموسيقى، وأصوات الفيديوهات المضافة فوق
func _mix_pieces() -> Array:
	var out := []
	var start := 0.0
	for c in clips:
		var dur := _length(c)
		if not _silent(c) and not c.get("image", false):
			var n := maxi(2, int(ceil(dur / 0.1)) + 1)
			var map := []
			for k in n:
				map.append(snappedf(_source_time(c, dur * k / (n - 1)), 0.001))
			out.append({"path": c["path"], "at": start, "dur": dur, "vol": c.get("vol", 1.0), "map": map})
		start += dur
	var total := start
	if music != "" and music_vol > 0.0:
		out.append({"path": music, "at": 0.0, "dur": total, "vol": music_vol, "map": [],
			"fi": 1.5 if music_fade else 0.0, "fo": 2.5 if music_fade else 0.0})
	for q in quran:
		if q["at"] < total:
			out.append({"path": q["path"], "at": q["at"], "dur": minf(q["dur"], total - q["at"]), "vol": quran_vol,
				"map": [0.0, q["dur"]]})
	for it in stage.items:
		if it.icon_name.begins_with("vid:") and it.vol > 0.0 and it.start < total:
			var dur := minf(it.length, total - it.start)
			if dur > 0.1:
				out.append({"path": it.icon_name.substr(4), "at": it.start, "dur": dur, "vol": it.vol, "map": [it.vid_in, it.vid_in + dur]})
	return out

## يمزج الصوت في ملف WAV بالخلفية. يعيد مساره أو فارغاً إن لم يوجد صوت
func _make_mix(file: String, ld = null) -> String:
	var json := JSON.stringify(_mix_pieces())
	if json == "[]":
		return ""
	var path := ProjectSettings.globalize_path(file)
	Media.plugin.mixStart(json, _total(), path)
	var waited := 0.0
	while Media.plugin.mixState() == 0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if ld:
			ld.set_progress(1.0 - 1.0 / (1.0 + waited * 0.35), "نمزج الصوت")
	return path if Media.plugin.mixState() == 1 else ""

## قبل التشغيل: نعيد المزج فقط إن تغير شيء
func _prepare_mix() -> void:
	if not Media.can("mixStart"):
		return
	var sig := JSON.stringify(_mix_pieces()) + str(_total())
	if sig == _mix_sig:
		return
	var ld := UI.loading("نجهّز الصوت", false)
	_mix_file = await _make_mix("user://preview_mix.wav", ld)
	_mix_sig = sig
	ld.queue_free()

func _sync_audio() -> void:
	if _mix_file == "" or not Media.can("audioPlay") or _audio_key == _mix_file:
		return
	_audio_key = _mix_file
	Media.plugin.audioPlay(_mix_file, int(time * 1000.0))

## الصوت والصورة بساعتين مختلفتين: نعيد المزامنة إن ابتعدا
func _drift_fix() -> void:
	if _mix_file == "" or not Media.can("audioPos"):
		return
	var p: int = Media.plugin.audioPos()
	if p >= 0 and absf(p / 1000.0 - time) > 0.15:
		Media.plugin.audioPlay(_mix_file, int(time * 1000.0))

func _stop_audio() -> void:
	_audio_key = ""
	if Media.can("audioStop"):
		Media.plugin.audioStop()

func _exit_tree() -> void:
	_stop_audio()

## المقطع تحت المؤشر إن كان القص بعيداً بما يكفي عن طرفيه، وإلا فارغ
func _cut_here() -> Array:
	var at := _locate(time)
	if at[0] < 0:
		return []
	var parts := _cut(clips[at[0]], at[1])
	if _length(parts[0]) < 0.2 or _length(parts[1]) < 0.2:
		UI.toast("المكان قريب جداً من طرف المقطع")
		return []
	return [at[0], parts]

func _split() -> void:
	var cut := _cut_here()
	if cut.is_empty():
		return
	_snap()
	clips[cut[0]] = cut[1][0]
	clips.insert(cut[0] + 1, cut[1][1])
	_rebuild()

## يحذف جزء المقطع قبل المؤشر أو بعده
func _trim(before: bool) -> void:
	var cut := _cut_here()
	if cut.is_empty():
		return
	_snap()
	var start := 0.0
	for i in cut[0]:
		start += _length(clips[i])
	clips[cut[0]] = cut[1][1 if before else 0]
	if before:
		time = start
	_rebuild()

func _reverse() -> void:
	var i: int = _locate(time)[0]
	if i < 0 or clips[i].get("freeze", false):
		UI.toast("اختر مقطع فيديو")
		return
	var on: bool = not clips[i].get("reverse", false)
	_set_clip("reverse", on)
	UI.toast("المقطع معكوس" if on else "عاد الاتجاه الطبيعي")

func _trans_all() -> void:
	var i: int = _locate(time)[0]
	if i < 0:
		return
	_snap()
	var kind: int = clips[i]["trans"]
	for c in clips:
		c["trans"] = kind
	_rebuild()
	UI.toast("طُبّق انتقال المقطع الحالي على الكل")

## يقطع كل المقاطع إلى لقطات قصيرة وينوّع الحركة والانتقال بينها
func _auto_montage(shot: float) -> void:
	if clips.is_empty():
		return
	_set_playing(false)
	_snap()
	var out := []
	for c in clips:
		var rest: Dictionary = c.duplicate()
		while not rest.get("image", false) and _length(rest) > shot * 1.5:
			var parts := _cut(rest, shot)
			if _length(parts[0]) < 0.1 or _length(parts[1]) < 0.1:
				break
			out.append(parts[0])
			rest = parts[1]
		out.append(rest)
	var moves := [1, 3, 2, 4, 5]
	var links := [2, 4, 8, 5, 3] if shot < 2.0 else [1, 2, 1, 8, 1]
	for i in out.size():
		out[i]["motion"] = moves[i % moves.size()]
		out[i]["trans"] = 0 if i == 0 else links[(i - 1) % links.size()]
	clips = out
	time = 0.0
	_rebuild()
	UI.toast("مونتاج جاهز: %d لقطة. زر التراجع يعيد الأصل" % clips.size())

func _set_curve(i: int) -> void:
	var at := _locate(time)
	if at[0] < 0 or clips[at[0]].get("freeze", false):
		UI.toast("اختر مقطع فيديو")
		return
	_set_clip("curve", i)
	if i > 0:
		UI.toast("منحنى «%s»" % CURVES[i][0])

## لقطة كل ضربتين من إيقاع الأغنية
func _beat_montage() -> void:
	_auto_montage(120.0 / bpm)

# ---------- الصور ----------

func _import_image(path: String) -> void:
	var img: Image = Media.load_image(path)
	if img == null:
		UI.toast("تعذر قراءة الصورة")
		return
	var k := 1280.0 / maxi(img.get_width(), img.get_height())
	if k < 1.0:
		img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	var dir := "user://frames_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var file := dir + "/00000.jpg"
	if img.save_jpg(file, 0.92) != OK:
		UI.toast("تعذر حفظ الصورة")
		return
	_snap()
	var still := {"path": file, "in": 0.0, "out": 3.0, "speed": 1.0, "frames": [file], "fx": 0, "trans": 1, "motion": 1,
		"flip": false, "mute": true, "freeze": true, "image": true}
	var i: int = _locate(time)[0]
	clips.insert(i + 1, still)
	var start := 0.0
	for n in i + 1:
		start += _length(clips[n])
	time = start + 0.6
	_rebuild()

## مدة الصورة أو اللقطة المجمدة
func _still_length(v: float) -> void:
	var i: int = _locate(time)[0]
	if i < 0 or not clips[i].get("freeze", false):
		return
	clips[i]["out"] = clips[i]["in"] + v
	_rebuild()

## المقطع ثم نسخته معكوسة
func _boomerang() -> void:
	var i: int = _locate(time)[0]
	if i < 0:
		return
	_snap()
	var back: Dictionary = clips[i].duplicate(true)
	back["reverse"] = not back.get("reverse", false)
	clips.insert(i + 1, back)
	_rebuild()
	UI.toast("أضيف الارتداد")

## ينسخ المؤثر والحركة والتكبير من المقطع الحالي إلى البقية
func _look_all() -> void:
	var i: int = _locate(time)[0]
	if i < 0:
		return
	_snap()
	for c in clips:
		for k in ["fx", "motion", "zoom", "curve"]:
			if clips[i].has(k) and not (k == "curve" and c.get("freeze", false)):
				c[k] = clips[i][k]
	_seek(time)
	UI.toast("طُبّق على كل المقاطع")

# ---------- المونتاج الذكي ----------

## يقيس الحركة مع شاشة انتظار حتى لا يبدو التطبيق متوقفاً
func _think() -> Control:
	_set_playing(false)
	busy = true
	var wait := UI.loading("نحلل اللقطات", false)
	await get_tree().process_frame
	await get_tree().process_frame
	return wait

func _finish(wait: Control, message: String) -> void:
	wait.queue_free()
	busy = false
	time = 0.0
	_rebuild()
	_seek(0.0)
	UI.toast(message)

func _video(c: Dictionary) -> bool:
	return not c.get("freeze", false)

## 1: يصل إلى المدة المطلوبة بإبقاء أنشط جزء من كل مقطع، دون تغيير سرعة الصوت
func _fit(target: float) -> void:
	if clips.is_empty() or busy:
		return
	var total := _total()
	if absf(total - target) < 0.3:
		UI.toast("المدة مناسبة أصلاً")
		return
	var wait: Control = await _think()
	_snap()
	var ratio := target / total
	for i in clips.size():
		var c: Dictionary = clips[i].duplicate()
		var length := _length(c)
		if ratio < 1.0:
			var keep := maxf(0.2, length * ratio)
			if _video(c):
				c.erase("curve")
				var span: float = keep * c["speed"]
				c["in"] = smart.best_window(c, span)[0]
				c["out"] = c["in"] + span
			else:
				c["out"] = c["in"] + keep
		elif _video(c): # أقصر من المطلوب: إبطاء حتى النصف
			c["speed"] = c["speed"] * maxf(0.5, 1.0 / ratio)
		else:
			c["out"] = c["in"] + length * ratio
		clips[i] = c
	_finish(wait, "المدة الآن %.1f ثانية" % _total())

## 2: يحذف الفترات الثابتة التي تزيد على ثانية
func _cut_still() -> void:
	if clips.is_empty() or busy:
		return
	var wait: Control = await _think()
	var before := _total()
	var out := []
	for c in clips:
		if not _video(c) or c.get("reverse", false) or int(c.get("curve", 0)) > 0:
			out.append(c)
			continue
		var m: Array = smart.motion(c)
		var from: float = c["in"]
		var quiet := -1
		var first := true
		for i in m.size() + 1:
			if i < m.size() and m[i] < 0.006:
				if quiet < 0:
					quiet = i
				continue
			if quiet >= 0 and i - quiet >= 6:
				var a: float = c["in"] + (quiet + 1) / Smart.FPS
				var b: float = c["in"] + (i - 1) / Smart.FPS
				if a - from > 0.3:
					var part: Dictionary = c.duplicate()
					part["in"] = from
					part["out"] = a
					if not first:
						part["trans"] = 0
					out.append(part)
					first = false
				from = b
			quiet = -1
		if c["out"] - from > 0.3:
			var rest: Dictionary = c.duplicate()
			rest["in"] = from
			if not first:
				rest["trans"] = 0
			out.append(rest)
	var length := 0.0
	for c in out:
		length += _length(c)
	if out.is_empty() or before - length < 0.4:
		wait.queue_free()
		busy = false
		UI.toast("لا توجد لحظات جامدة طويلة")
		return
	_snap()
	clips = out
	_finish(wait, "حذفنا %.1f ثانية جامدة. التراجع يعيدها" % (before - length))

## 3: إعادة بطيئة للحظة التي قبل المؤشر مع تقريب على مكان الحركة
func _replay() -> void:
	var at := _locate(time)
	if at[0] < 0 or busy or not _video(clips[at[0]]):
		UI.toast("ضع المؤشر بعد اللحظة التي تريد إعادتها")
		return
	var i: int = at[0]
	var local: float = at[1]
	if local < 0.6: # في أول المقطع: نعيد ما بعد المؤشر
		local = minf(_length(clips[i]), local + 1.2)
	var wait: Control = await _think()
	_snap()
	var c: Dictionary = clips[i]
	var again: Dictionary = c.duplicate()
	var x := _source_time(c, maxf(0.0, local - 1.2))
	var y := _source_time(c, local)
	again["in"] = minf(x, y)
	again["out"] = maxf(x, y)
	again.erase("curve")
	again["speed"] = 0.5
	again["trans"] = 3
	again["motion"] = 0
	again["zoom"] = 1.5
	again["focus"] = smart.focus(c, again["in"], again["out"])
	again["tag"] = "إعادة"
	if local > 0.2 and _length(c) - local > 0.2:
		var parts := _cut(c, local)
		parts[1]["trans"] = 3
		clips[i] = parts[0]
		clips.insert(i + 1, again)
		clips.insert(i + 2, parts[1])
	else:
		clips.insert(i + 1, again)
	_finish(wait, "أضيفت الإعادة البطيئة")

## 4: ثلاث ومضات من أقوى اللحظات في أول الفيديو
func _teaser() -> void:
	if busy:
		return
	var base := clips.filter(func(c): return not c.get("hook", false))
	var length := 0.0
	for c in base:
		length += _length(c)
	if length < 4.0:
		UI.toast("تحتاج التشويقة فيديو أطول من 4 ثوانٍ")
		return
	var wait: Control = await _think()
	var found := [] # [الحركة، المقطع، بداية المصدر]
	for n in base.size():
		var c: Dictionary = base[n]
		if not _video(c):
			continue
		var m: Array = smart.motion(c)
		for i in m.size() - 2:
			found.append([m[i] + m[i + 1] + m[i + 2], n, c["in"] + i / Smart.FPS])
	found.sort_custom(func(a, b): return a[0] > b[0])
	var picked := []
	for f in found:
		if picked.size() < 3 and picked.all(func(p): return p[1] != f[1] or absf(p[2] - f[2]) > 1.2):
			picked.append(f)
	if picked.is_empty():
		wait.queue_free()
		busy = false
		UI.toast("لا يوجد فيديو لأخذ اللقطات منه")
		return
	_snap()
	picked.sort_custom(func(a, b): return a[1] < b[1] if a[1] != b[1] else a[2] < b[2])
	var hooks := []
	for p in picked:
		var h: Dictionary = base[p[1]].duplicate()
		h["in"] = p[2]
		h["out"] = minf(h["out"], p[2] + 0.6)
		h["speed"] = 1.0
		h["reverse"] = false
		h["trans"] = 0 if hooks.is_empty() else 3
		h["motion"] = 5
		h["hook"] = true
		h.erase("curve")
		h.erase("tag")
		hooks.append(h)
	base[0] = base[0].duplicate()
	base[0]["trans"] = 3
	clips = hooks + base
	_finish(wait, "أضيفت تشويقة من %d لقطات" % hooks.size())

## 5: تنتهي الحلقة عند الإطار الأشبه بأول الفيديو
func _seamless() -> void:
	if clips.is_empty() or busy:
		return
	var wait: Control = await _think()
	var head: Dictionary = clips[0]
	var opening: String = head["frames"][clampi(int(_source_time(head, 0.0) * Smart.FPS), 0, head["frames"].size() - 1)]
	var tail: Dictionary = clips[-1].duplicate()
	var best := 1.0
	var end := 0.0
	if _video(tail) and not tail.get("reverse", false) and int(tail.get("curve", 0)) == 0:
		var f: Array = tail["frames"]
		# نبحث في النصف الأخير من المقطع الأخير
		var from: float = lerpf(tail["in"], tail["out"], 0.5)
		if clips.size() == 1:
			from = maxf(from, tail["in"] + 1.0)
		for i in range(int(ceil(from * Smart.FPS)), mini(f.size(), int(tail["out"] * Smart.FPS))):
			var d: float = smart.diff(opening, f[i])
			if d < best:
				best = d
				end = i / Smart.FPS
	_snap()
	head["trans"] = 0
	if best < 0.05:
		tail["out"] = end
		clips[-1] = tail
		_finish(wait, "صارت الحلقة متصلة")
		return
	# لا يوجد إطار مشابه: ختام قصير يتلاشى إلى أول لقطة
	var closing: Dictionary = {"path": opening, "in": 0.0, "out": 0.6, "speed": 1.0, "frames": [opening], "fx": head["fx"], "trans": 1,
		"flip": head["flip"], "mute": true, "freeze": true, "image": true}
	clips.append(closing)
	_finish(wait, "أضفنا ختاماً يتلاشى إلى البداية")

## كل أدوات المونتاج دفعة واحدة، وتراجع واحد يلغيها
func _epic() -> void:
	if clips.is_empty() or busy:
		return
	var before := _copy_clips(clips)
	var depth := _hist.size()
	await _cut_still()
	await _teaser()
	await _seamless()
	while _hist.size() > depth:
		_hist.pop_back()
	_hist.append(before)
	stage.decor.progress = true
	stage.decor.queue_redraw()
	UI.toast("جاهز. زر التراجع يعيد الفيديو كما كان")

## تقريب متناوب مع كل سطر كلام، كأسلوب مقاطع المذيعين
func _talk_zoom() -> void:
	if busy:
		return
	if captions.is_empty():
		UI.toast("حوّل الكلام إلى نص أولاً من قسم «نص آلي»")
		return
	_snap()
	var out := []
	var line := 0
	for c in clips:
		if not _video(c) or c.get("reverse", false) or int(c.get("curve", 0)) > 0:
			out.append(c)
			continue
		var marks := [float(c["in"])]
		for cap in captions:
			if cap.path == c["path"] and cap.start > marks[-1] + 0.5 and cap.start < c["out"] - 0.5:
				marks.append(float(cap.start))
		marks.append(float(c["out"]))
		for i in marks.size() - 1:
			var part: Dictionary = c.duplicate()
			part["in"] = marks[i]
			part["out"] = marks[i + 1]
			part["zoom"] = 1.25 if line % 2 == 1 else 1.0
			if i > 0:
				part["trans"] = 0
			out.append(part)
			line += 1
	clips = out
	time = 0.0
	_rebuild()
	_seek(0.0)
	UI.toast("طُبّق التقريب على %d جزء" % line)

## يحفظ اللقطة الحالية صورةً مع نصوصها وملصقاتها
func _cover() -> void:
	if clips.is_empty() or busy:
		return
	_set_playing(false)
	Media.save_photo(await stage.snapshot())

func _duplicate() -> void:
	var at := _locate(time)
	if at[0] >= 0:
		_snap()
		clips.insert(at[0] + 1, clips[at[0]].duplicate())
		_rebuild()

func _delete() -> void:
	var at := _locate(time)
	if at[0] >= 0:
		_snap()
		clips.remove_at(at[0])
		_rebuild()

func _move_left() -> void:
	var i: int = _locate(time)[0]
	if i > 0:
		_snap()
		var c = clips.pop_at(i)
		clips.insert(i - 1, c)
		_rebuild()

func _move_right() -> void:
	var i: int = _locate(time)[0]
	if i >= 0 and i < clips.size() - 1:
		_snap()
		var c = clips.pop_at(i)
		clips.insert(i + 1, c)
		_rebuild()

func _mirror() -> void:
	var i: int = _locate(time)[0]
	if i >= 0:
		_set_clip("flip", not clips[i]["flip"])

func _mute() -> void:
	var i: int = _locate(time)[0]
	if i >= 0:
		var on: bool = not clips[i].get("mute", false)
		_set_clip("mute", on)
		UI.toast("المقطع مكتوم في التصدير" if on else "عاد صوت المقطع")

## يضيف ثانيتين من اللقطة الحالية ثابتة
func _freeze() -> void:
	var at := _locate(time)
	if at[0] < 0:
		return
	_snap()
	var still: Dictionary = clips[at[0]].duplicate()
	still["in"] = _source_time(still, at[1])
	still["out"] = still["in"] + 2.0
	still["speed"] = 1.0
	still["freeze"] = true
	clips.insert(at[0] + 1, still)
	_rebuild()

# ---------- النص الآلي ----------

func make_captions(lang: String) -> void:
	if busy or clips.is_empty():
		return
	busy = true
	_set_playing(false)
	var paths := []
	for c in clips:
		if not c.get("image", false) and not paths.has(c["path"]):
			paths.append(c["path"])
	var ld := UI.loading("نكتب الكلام", false)
	ld.set_progress(0.0, "تجهيز النموذج قد يستغرق دقيقة")
	DisplayServer.screen_set_keep_on(true)
	var found := []
	var error := ""
	for i in paths.size():
		if not Media.plugin.speechTranscribe(ProjectSettings.globalize_path(Speech.dir(lang)), paths[i]):
			error = "هناك عملية جارية"
			break
		var r: Array = await Speech.wait(func(p): ld.set_progress((i + p) / paths.size()))
		if not r[0]:
			error = str(r[1])
			continue
		found.append_array(Speech.group(paths[i], JSON.parse_string(r[1])))
	ld.queue_free()
	busy = false
	DisplayServer.screen_set_keep_on(false)
	if not found.is_empty():
		captions = found
		cap_panel.refill()
		_seek(found[0].start)
		UI.toast("تمت كتابة %d سطر" % found.size())
	else:
		UI.toast("تعذّر: " + error if error != "" else "لم يُعثر على كلام")

func translate_captions(from: String, to: String) -> void:
	if busy:
		return
	if captions.is_empty():
		UI.toast("حوّل الكلام إلى نص أولاً")
		return
	if not Speech.supported():
		return
	if from == to:
		UI.toast("اختر لغة مختلفة")
		return
	busy = true
	var lines := []
	for cap in captions:
		lines.append(cap.text)
	var ld := UI.loading("نترجم", false)
	Media.plugin.speechTranslate(from, to, JSON.stringify(lines))
	var r: Array = await Speech.wait(func(p): ld.set_progress(p, "أول مرة تحتاج إنترنت"))
	ld.queue_free()
	busy = false
	if r[0]:
		var out: Array = JSON.parse_string(r[1])
		for i in mini(out.size(), captions.size()):
			captions[i].tr = out[i]
		refresh_caption()
	else:
		UI.toast("تعذّرت الترجمة: " + str(r[1]))

func clear_translation() -> void:
	for cap in captions:
		cap.tr = ""
	refresh_caption()

func clear_captions() -> void:
	captions = []
	cap_panel.refill()
	refresh_caption()

func caption_style(i: int) -> void:
	stage.captions.style = i
	refresh_caption()

func refresh_caption() -> void:
	if not clips.is_empty():
		_seek(time)

# ---------- الحفظ ----------

func save_project(notify := false) -> void:
	if clips.is_empty() or busy:
		return
	var data := {"kind": "video", "clips": clips, "captions": captions, "music": music, "music_vol": music_vol, "music_fade": music_fade, "quran": quran, "quran_vol": quran_vol,
		"caption_style": stage.captions.style, "stage": Projects.stage_data(stage)}
	var thumb := Image.load_from_file(clips[0]["frames"][0])
	var ok := Projects.write(project_id, data, thumb)
	if notify:
		UI.toast("حُفظ المشروع ✓" if ok else "تعذّر الحفظ")

func _leave() -> void:
	save_project()
	main.go_home()

func _load_project() -> void:
	var data := Projects.read(project_id)
	clips = data.get("clips", [])
	for c in clips:
		for k in ["fx", "trans"]:
			c[k] = int(c[k])
	captions = data.get("captions", [])
	music = data.get("music", "")
	music_vol = float(data.get("music_vol", 1.0))
	music_fade = data.get("music_fade", true)
	quran = data.get("quran", [])
	quran_vol = float(data.get("quran_vol", 1.0))
	stage.captions.style = int(data.get("caption_style", 0))
	var st: Dictionary = data.get("stage", {})
	var size_px: Array = st.get("canvas", [720, 1280])
	_ratio(Vector2i(int(size_px[0]), int(size_px[1])))
	Projects.apply_stage(stage, st)
	_rebuild()

func _set_clip(key: String, value) -> void:
	var at := _locate(time)
	if at[0] >= 0:
		_snap()
		clips[at[0]][key] = value
		_rebuild()

# ---------- التصدير ----------

func _export() -> void:
	if clips.is_empty() or busy:
		return
	busy = true
	_set_playing(false)
	var out := ProjectSettings.globalize_path("user://export_%d.mp4" % int(Time.get_unix_time_from_system()))
	var size_px: Vector2i = stage.vp.size
	if not Media.plugin.encodeBegin(out, size_px.x, size_px.y, FPS):
		busy = false
		UI.toast("تعذر بدء التصدير")
		return
	var ld := UI.loading("جارٍ التصدير")
	var total := maxi(1, int(_total() * FPS))
	var src_file := ProjectSettings.globalize_path("user://export_frame.jpg")
	var ok := true
	Media.exact = true
	var live := Media.can("frameRaw")
	for n in total:
		var t := float(n) / FPS
		var at := _locate(t)
		var c: Dictionary = clips[at[0]]
		_apply_clip(at[0], at[1])
		if c.get("image", false):
			_show_texture(c["frames"][0])
		elif live:
			var raw: PackedByteArray = Media.plugin.frameRaw("export", c["path"], int(_source_time(c, at[1]) * 1000.0), maxi(size_px.x, size_px.y))
			if raw.size() > 8:
				_show_raw(raw)
		elif Media.plugin.frame(c["path"], int(_source_time(c, at[1]) * 1000.0), maxi(size_px.x, size_px.y), src_file):
			_shown = ""
			_show_texture(src_file)
		stage.set_time(t)
		var img := await stage.snapshot()
		ok = Media.plugin.encodeFrame(img.get_data())
		ld.set_progress(float(n + 1) / total, "إطار %d من %d" % [n + 1, total])
		if not ok or ld.cancelled or not is_inside_tree():
			break
	Media.exact = false
	var cancelled := ld.cancelled
	var wav := ""
	if ok and not cancelled:
		ld.set_progress(1.0, "نمزج الصوت")
		wav = await _make_mix("user://export_mix.wav", ld)
	var finished: bool = Media.plugin.encodeEnd(wav)
	if wav != "":
		DirAccess.remove_absolute(wav)
	if ok and finished and not cancelled:
		ok = Media.plugin.saveToGallery(out, true)
		UI.toast("الفيديو في المعرض ✓" if ok else "فشل الحفظ في المعرض")
	else:
		UI.toast("أُلغي التصدير" if cancelled else "فشل التصدير")
	DirAccess.remove_absolute(out)
	ld.queue_free()
	busy = false
	_shown = ""
	_seek(time)
