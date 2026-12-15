extends Control
## خط زمني متعدد المقاطع. المعاينة من إطارات مستخرجة، والتصدير إطاراً بإطار

const Stage := preload("res://scripts/stage.gd")
const PREVIEW_FPS := 5.0
const FPS := 30
const TRANSITIONS := ["بدون", "تلاشي", "زووم", "بياض"]

var main: Control
var source := ""
var stage := Stage.new()
var clips: Array = [] # {path, in, out, speed, frames, fx, trans, start_src}
var time := 0.0
var playing := false
var music := ""
var busy := false
var timeline := HSlider.new()
var info := UI.label("", 22, UI.MUTED)
var panel := VBoxContainer.new()
var clip_row := HBoxContainer.new()
var _shown := ""
var play_btn: Button

func _ready() -> void:
	if Media.plugin == null:
		UI.toast("الفيديو يحتاج إضافة أندرويد: راجع README")
		main.go_home.call_deferred()
		return
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 36
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := HBoxContainer.new()
	top.add_child(UI.icon_button("arrow-right", main.go_home))
	var title := UI.label("مشروع فيديو", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UI.button("تصدير", _export, UI.ACCENT, "download"))
	v.add_child(top)
	v.add_child(stage)
	var bar := HBoxContainer.new()
	play_btn = UI.icon_button("play", _toggle_play, UI.ACCENT2)
	bar.add_child(play_btn)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(info)
	v.add_child(bar)
	timeline.layout_direction = Control.LAYOUT_DIRECTION_LTR
	timeline.step = 0.01
	timeline.custom_minimum_size.y = 50
	timeline.value_changed.connect(_seek)
	v.add_child(timeline)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 80
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	clip_row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	sc.add_child(clip_row)
	v.add_child(sc)
	v.add_child(UI.strip([["قص", _split, "scissors"], ["حذف", _delete, "trash"], ["تكرار", _duplicate, "copy"],
		["تقديم", _move_left, "layers"], ["فيديو", func(): Media.pick("video", _import), "plus"],
		["موسيقى", func(): Media.pick("audio", _set_music), "audio-lines"]]))
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UI.sheet())
	var inner := VBoxContainer.new()
	sheet.add_child(inner)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 230
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	inner.add_child(scroll)
	inner.add_child(UI.tabbar([
		["type", "نص", _tab.bind("text")],
		["sparkles", "ملصقات", _tab.bind("sticker")],
		["sliders-horizontal", "ألوان", _tab.bind("adjust")],
		["wand-sparkles", "ترند", _tab.bind("fx")],
		["gauge", "سرعة", _tab.bind("speed")],
		["ratio", "المقاس", _tab.bind("ratio")]]))
	v.add_child(sheet)
	_tab("text")
	_import(source)

func _draw() -> void:
	UI.backdrop(self, size, 0.0)

func _toggle_play() -> void:
	_set_playing(not playing)

func _set_playing(on: bool) -> void:
	playing = on
	if play_btn:
		play_btn.icon = UI.icon("pause" if on else "play")

func _tab(tab: String) -> void:
	for c in panel.get_children():
		c.hide()
	var box: Control = panel.get_node_or_null(tab)
	if box == null:
		box = _make_tab(tab)
		box.name = tab
		panel.add_child(box)
	box.show()

func _make_tab(tab: String) -> Control:
	if tab == "text":
		return stage.text_tools(true)
	if tab == "sticker":
		return stage.sticker_tools(true)
	if tab == "adjust":
		return stage.adjust_tools()
	var box := VBoxContainer.new()
	var list := []
	if tab == "fx":
		for i in Stage.FX_NAMES.size():
			list.append([Stage.FX_NAMES[i], _set_clip.bind("fx", i)])
		box.add_child(UI.strip(list))
		var tr := []
		for i in TRANSITIONS.size():
			tr.append(["انتقال: " + TRANSITIONS[i], _set_clip.bind("trans", i)])
		box.add_child(UI.strip(tr))
		box.add_child(stage.look_tools())
	elif tab == "speed":
		for sp in [0.3, 0.5, 1.0, 1.5, 2.0, 4.0]:
			list.append(["%sx" % sp, _set_clip.bind("speed", sp)])
		box.add_child(UI.strip(list))
		box.add_child(UI.label("تغيير السرعة يكتم صوت المقطع", 20, UI.MUTED))
	else:
		for r in [["9:16", Vector2i(720, 1280)], ["1:1", Vector2i(720, 720)], ["16:9", Vector2i(1280, 720)]]:
			list.append([r[0], _ratio.bind(r[1])])
		box.add_child(UI.strip(list))
	return box

func _ratio(s: Vector2i) -> void:
	stage.set_canvas(s)
	for it in stage.items:
		it.base_pos = it.base_pos.clamp(Vector2.ZERO, Vector2(s))

func _set_music(path: String) -> void:
	music = path
	UI.toast("أضيفت الموسيقى، وتُسمع في الملف المصدَّر")

## تحميل حقيقي: استخراج إطارات المعاينة
func _import(path: String) -> void:
	busy = true
	_set_playing(false)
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
		clips.append({"path": path, "in": 0.0, "out": dur, "speed": 1.0, "frames": frames, "fx": 0, "trans": 0})
		_rebuild()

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
	timeline.max_value = maxf(_total(), 0.01)
	for c in clip_row.get_children():
		c.queue_free()
	for i in clips.size():
		var start := 0.0
		for j in i:
			start += _length(clips[j])
		var b := UI.button("%d • %.1fث" % [i + 1, _length(clips[i])], func(): timeline.value = start + 0.01, UI.ACCENT2)
		b.custom_minimum_size.x = clampf(_length(clips[i]) * 30.0, 130, 600)
		clip_row.add_child(b)
	_shown = ""
	_seek(minf(time, _total()))

func _apply_clip(i: int, local: float) -> void:
	var c: Dictionary = clips[i]
	stage.set_param("fx", c["fx"])
	var k := clampf(local / 0.5, 0.0, 1.0)
	stage.zoom = 1.0
	var tint := 1.0
	match c["trans"]:
		1: tint = k
		2: stage.zoom = 1.0 + 0.45 * pow(1.0 - k, 2)
		3: tint = 1.0 + 4.0 * (1.0 - k)
	stage.set_param("tint", tint)

func _show_texture(file: String) -> void:
	if file != _shown:
		_shown = file
		var image := Image.load_from_file(file)
		if image:
			stage.media.texture = ImageTexture.create_from_image(image)

func _seek(t: float) -> void:
	time = t
	timeline.set_value_no_signal(t)
	var at := _locate(t)
	info.text = "%.1f / %.1f ثانية" % [t, _total()]
	if at[0] < 0:
		stage.media.texture = null
		return
	var c: Dictionary = clips[at[0]]
	_apply_clip(at[0], at[1])
	var src: float = c["in"] + at[1] * c["speed"]
	var frames: Array = c["frames"]
	_show_texture(frames[clampi(int(src * PREVIEW_FPS), 0, frames.size() - 1)])
	stage.set_time(t)

func _process(delta: float) -> void:
	if playing and not busy and not clips.is_empty():
		_seek(fmod(time + delta, _total()))

func _split() -> void:
	var at := _locate(time)
	if at[0] < 0:
		return
	var c: Dictionary = clips[at[0]]
	var cut: float = c["in"] + at[1] * c["speed"]
	if cut - c["in"] < 0.2 or c["out"] - cut < 0.2:
		UI.toast("المكان قريب جداً من طرف المقطع")
		return
	var second := c.duplicate()
	second["in"] = cut
	c["out"] = cut
	clips.insert(at[0] + 1, second)
	_rebuild()

func _duplicate() -> void:
	var at := _locate(time)
	if at[0] >= 0:
		clips.insert(at[0] + 1, clips[at[0]].duplicate())
		_rebuild()

func _delete() -> void:
	var at := _locate(time)
	if at[0] >= 0:
		clips.remove_at(at[0])
		_rebuild()

func _move_left() -> void:
	var i: int = _locate(time)[0]
	if i > 0:
		var c = clips.pop_at(i)
		clips.insert(i - 1, c)
		_rebuild()

func _set_clip(key: String, value) -> void:
	var at := _locate(time)
	if at[0] >= 0:
		clips[at[0]][key] = value
		_rebuild()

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
	for n in total:
		var t := float(n) / FPS
		var at := _locate(t)
		var c: Dictionary = clips[at[0]]
		_apply_clip(at[0], at[1])
		if Media.plugin.frame(c["path"], int((c["in"] + at[1] * c["speed"]) * 1000.0), maxi(size_px.x, size_px.y), src_file):
			_shown = ""
			_show_texture(src_file)
		stage.set_time(t)
		var img := await stage.snapshot()
		ok = Media.plugin.encodeFrame(img.get_data())
		ld.set_progress(float(n + 1) / total, "إطار %d من %d" % [n + 1, total])
		if not ok or ld.cancelled or not is_inside_tree():
			break
	var segments := []
	for c in clips:
		segments.append({"path": c["path"], "in": c["in"], "out": c["out"], "speed": c["speed"]})
	var cancelled := ld.cancelled
	ld.set_progress(1.0, "دمج الصوت")
	await get_tree().process_frame
	var finished: bool = Media.plugin.encodeEnd(JSON.stringify(segments), music)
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
