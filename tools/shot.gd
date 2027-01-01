extends Node
## يلتقط صوراً حقيقية للتطبيق أثناء التشغيل (للاختبار في CI)

var dir := OS.get_environment("SHOTS_DIR")

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])

func _ready() -> void:
	Media.plugin = load("res://tools/fake_media.gd").new()
	var main: Control = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.45)
	await _save("1_boot")
	for i in 200:
		if main.screen != null:
			break
		await _wait(0.1)
	await _wait(1.2)
	await _save("2_home")

	main.open_editor("video", "fake.mp4", "fx")
	var ed: Control = main.screen
	for i in 300:
		if not ed.clips.is_empty():
			break
		await _wait(0.1)
	await _wait(0.5)
	ed._seek(4.0)
	await _wait(0.6)
	await _save("3_video_fx")
	ed._tab("text")
	var t1: Node2D = ed.stage.add_item("Miqass")
	t1.base_pos = Vector2(360, 330)
	t1.base_scale = 1.3
	t1.start = 0.0
	var t2: Node2D = ed.stage.add_item("مقص")
	t2.style = 5
	t2.anim = 2
	t2.refresh()
	t2.base_pos = Vector2(360, 560)
	t2.start = 0.0
	ed._seek(4.4)
	await _wait(0.6)
	await _save("4_video_text")
	ed._tab("filters")
	UI.select_tab(ed.cats, 5)
	await _wait(0.4)
	await _save("5_video_filters")
	ed._tab("trans")
	ed._seek(7.0)
	ed._split()
	await _wait(0.6)
	await _save("6_video_trans_split")
	ed._tab("sticker")
	await _wait(0.4)
	await _save("7_video_sticker")

	var l := UI.loading("جارٍ التصدير")
	l.set_progress(0.6, "إطار 36 من 60")
	await _wait(0.6)
	await _save("8_loading")
	l.queue_free()

	var img := Image.create(720, 960, false, Image.FORMAT_RGBA8)
	for y in 960:
		img.fill_rect(Rect2i(0, y, 720, 1), Color("ffb347").lerp(Color("1a1a40"), y / 960.0))
	img.save_png(dir + "/test.png")
	main.open_editor("photo", dir + "/test.png", "text")
	await _wait(1.0)
	var pe: Control = main.screen
	var t3: Node2D = pe.stage.add_item("Royal")
	t3.base_pos = Vector2(360, 400)
	t3.base_scale = 1.4
	await _wait(0.6)
	await _save("9_photo")

	# ── اختبار المسح وإزالة العناصر ──
	var obj := Image.create(720, 960, false, Image.FORMAT_RGBA8)
	for y in 960:
		obj.fill_rect(Rect2i(0, y, 720, 1), Color("0e2a5a").lerp(Color("2a7fbf"), y / 960.0))
	for y in range(380, 620):
		for x in range(200, 520):
			if Vector2(x - 360, y - 500).length() < 120:
				obj.set_pixel(x, y, Color("e23b3b"))
	obj.fill_rect(Rect2i(60, 700, 140, 140), Color("37d67a"))
	obj.save_png(dir + "/obj.png")
	main.open_editor("photo", dir + "/obj.png", "erase")
	await _wait(1.0)
	pe = main.screen
	pe.radius = 22
	pe._set_mode(1)
	for i in 12:
		pe._brush(Vector2(120 + i * 9, 770 + i * 3))
	await _wait(0.3)
	await _save("10_erase")
	pe._set_mode(3)
	for i in 14:
		pe._brush(Vector2(330 + i * 6, 470 + i * 4))
	await _wait(0.3)
	await _save("11_ai_mask")
	var t0 := Time.get_ticks_msec()
	await pe._ai_apply()
	print("INPAINT_MS ", Time.get_ticks_msec() - t0)
	await _wait(0.4)
	await _save("12_ai_removed")
	pe._tab("ai")
	UI.select_tab(pe.tabs, 2)
	await _wait(0.4)
	await _save("13_ai_tab")
	t0 = Time.get_ticks_msec()
	await pe._ai_bg()
	print("BG_MS ", Time.get_ticks_msec() - t0)
	await _wait(0.4)
	await _save("14_bg_removed")
	main.open_editor("video", "fake.mp4", "text")
	ed = main.screen
	for i in 300:
		if not ed.clips.is_empty():
			break
		await _wait(0.1)
	ed._seek(2.0)
	ed.stage.add_template(load("res://scripts/packs.gd").HISTORY[3])
	ed.stage.add_template(load("res://scripts/packs.gd").CREATOR[1])
	ed._tab("text")
	await _wait(0.6)
	await _save("15_templates")
	ed._tab("sticker")
	await _wait(0.4)
	await _save("16_stickers_packs")
	# الميزات الجديدة: خلفية مموهة وعكس وترتيب
	ed._tab("ratio")
	ed._ratio(Vector2i(720, 1280))
	ed.stage.fill.show()
	ed._seek(1.0)
	ed._split()
	ed._mirror()
	ed._move_right()
	await _wait(0.6)
	await _save("17_blur_fill")
	main.go_home()
	await _wait(1.0)
	await _save("18_home_new")
	main.screen._page(1)
	await _wait(0.4)
	await _save("19_templates_page")
	main.open_editor("video", "fake.mp4")
	ed = main.screen
	await _wait(3.0)
	await _save("20_editor_sections")
	# الحفظ ثم الفتح، والنص الآلي، والمؤثرات الجديدة
	ed._tab("captions")
	UI.select_tab(ed.cats, 2)
	ed.captions = load("res://scripts/speech.gd").group("fake.mp4", [{"word": "مرحبا", "start": 0.2, "end": 0.6}, {"word": "بكم", "start": 0.7, "end": 1.0}, {"word": "في", "start": 1.1, "end": 1.3}, {"word": "القناة", "start": 1.4, "end": 2.6}])
	ed.clips[0]["path"] = "fake.mp4"
	ed.captions[0].tr = "Welcome to the channel"
	ed.cap_panel.refill()
	var deco: Node2D = ed.stage.add_item("عاجل")
	deco.style = load("res://scripts/overlay.gd").DECOS.size() - 4
	deco.refresh()
	deco.base_pos = Vector2(640, 160)
	deco.start = 0.0
	ed.stage.set_param("fx", 0)
	ed._seek(1.2)
	await _wait(0.8)
	await _save("21_captions")
	ed.save_project()
	var saved: String = ed.project_id
	main.go_home()
	await _wait(0.6)
	main.screen._page(2)
	await _wait(0.5)
	await _save("22_projects")
	main.open_editor("video", "", "fx", saved)
	ed = main.screen
	await _wait(1.0)
	ed._seek(1.2)
	await _wait(0.6)
	await _save("23_reopened")
	print("REOPEN clips=", ed.clips.size(), " captions=", ed.captions.size(), " items=", ed.stage.items.size())
	for i in [10, 11, 12, 14, 15]:
		ed.clips[ed._locate(ed.time)[0]]["fx"] = i
		ed._seek(1.25)
		await _wait(0.3)
		await _save("fx%d" % i)
	ed.clips[0]["motion"] = 1
	ed._tab("sticker")
	var sticker: Node2D = ed.stage.add_icon("st:1f525")
	sticker.start = 0.0
	var big: Node2D = ed.stage.add_item("BOOM")
	big.style = load("res://scripts/overlay.gd").DECOS.size() - 2
	big.refresh()
	big.base_pos = Vector2(640, 520)
	big.start = 0.0
	ed._seek(2.0)
	await _wait(0.8)
	await _save("24_new")
	main.go_home()
	await _wait(0.6)
	main.screen._page(1)
	await _wait(0.5)
	await _save("25_trends")
	main.pending_trend = load("res://scripts/trends.gd").LIST[4]
	main.open_editor("video", "fake.mp4", "sticker")
	ed = main.screen
	await _wait(3.5)
	ed.clips[0]["turn"] = 1
	ed._seek(2.2)
	await _wait(0.6)
	await _save("26_trend_applied")
	main._notification(NOTIFICATION_APPLICATION_PAUSED)
	main._back()
	await _wait(0.8)
	var P = load("res://scripts/projects.gd")
	var before: int = P.ids().size()
	for id in P.ids():
		P.remove(id)
	print("REOPEN back_home=", not main.screen.has_method("_leave"), " deleted=", before, " left=", P.ids().size())
	main.open_editor("video", "fake.mp4", "sticker")
	ed = main.screen
	await _wait(3.0)
	var moving: Node2D = ed.stage.add_icon("an:" + load("res://scripts/animated.gd").LIST.keys()[0])
	moving.start = 0.0
	ed._seek(1.0)
	await _wait(0.8)
	await _save("27_anim_a")
	ed._seek(1.5)
	await _wait(0.5)
	await _save("28_anim_b")
	# أدوات المونتاج
	ed._tab("edit")
	UI.select_tab(ed.cats, 0)
	await _wait(0.5)
	await _save("29_edit_tools")
	ed._tab("montage")
	var total: float = ed._total()
	ed._auto_montage(2.0)
	assert(ed.clips.size() > 3 and absf(ed._total() - total) < 0.01)
	print("MONTAGE shots=", ed.clips.size())
	ed._seek(2.05)
	await _wait(0.6)
	await _save("30_montage")
	ed._undo()
	ed._seek(4.0)
	ed._reverse()
	assert(ed._source_time(ed.clips[0], 0.0) > ed._source_time(ed.clips[0], 1.0))
	ed._trim(true)
	assert(absf(ed._total() - (total - 4.0)) < 0.01)
	ed._seek(1.0)
	ed._trim(false)
	assert(absf(ed._total() - 1.0) < 0.01)
	ed._import_image(dir + "/obj.png")
	assert(ed.clips.size() == 2 and ed.clips[1]["image"])
	ed._still_length(5.0)
	assert(absf(ed._total() - 6.0) < 0.01)
	print("MONTAGE checks done total=", ed._total())
	await _wait(0.6)
	await _save("31_image_clip")
	ed._tab("trans")
	for i in range(4, 10):
		ed.clips[1]["trans"] = i
		ed._seek(1.15)
		await _wait(0.3)
		await _save("trans%d" % i)
	# المنحنيات والكروما والإيقاع
	ed._tab("edit")
	ed._import_image(dir + "/obj.png")
	ed._seek(1.0)
	var n: int = ed._locate(ed.time)[0]
	for i in ed.CURVES.size():
		var probe_clip := {"in": 2.0, "out": 8.0, "speed": 1.0, "curve": i}
		assert(absf(ed._source_time(probe_clip, 0.0) - 2.0) < 0.01 and absf(ed._source_time(probe_clip, 6.0) - 8.0) < 0.01)
	ed.stage.back.color = Color("b57cff")
	ed.stage.set_param("chroma", 0.9)
	ed._tab("fx")
	await _wait(0.6)
	await _save("32_chroma")
	ed.stage.set_param("chroma", 0.0)
	ed._tab("speed")
	await _wait(0.4)
	await _save("33_curves")
	ed.bpm = 90.0
	ed._beat_montage()
	ed._tab("montage")
	await _wait(0.4)
	await _save("34_beat")
	for t in load("res://scripts/trends.gd").LIST.slice(8):
		ed.apply_trend(t)
		ed._seek(1.0)
		await _wait(0.2)
	await _save("35_new_trend")
	print("TRENDS ok clips=", ed.clips.size(), " chroma_index=", n)
	# المكتبة: خلفيات دون إنترنت ثم بحث حقيقي
	main.go_home()
	await _wait(1.0)
	await _save("36_home")
	main.open_library(func(path): print("PICKED ", path))
	await _wait(0.5)
	main.library.show_backgrounds()
	await _wait(0.6)
	await _save("37_backgrounds")
	main.library.find("desert")
	await _wait(12.0)
	print("SEARCH results=", main.library.results, " status=", main.library.status.text)
	await _save("38_search")
	if main.library.results > 0:
		main.library.grid.get_child(0).pressed.emit()
		await _wait(12.0)
	print("SAVED files=", DirAccess.get_files_at("user://library").size())
	main.open_library(func(path): print("PICKED ", path))
	await _wait(0.5)
	main.library.toggle_source()
	main.library.find("desert")
	await _wait(20.0)
	print("COMMONS results=", main.library.results, " status=", main.library.status.text)
	await _save("39_commons")
	if main.library.results > 0:
		main.library.grid.get_child(0).pressed.emit()
		await _wait(14.0)
	print("SAVED after commons=", DirAccess.get_files_at("user://library").size())
	# تنزيل المكتبة ثم البحث دون إنترنت (عنوان لا يستجيب)
	main.open_library(func(path): print("PICKED ", path))
	await _wait(0.5)
	await main.library.download_pack()
	await _wait(0.5)
	print("PACK status=", main.library.status.text, " files=", main.library._local("").size())
	await _save("40_pack")
	main.library.api = "http://127.0.0.1:9/?q="
	for q in ["صحراء", "قهوه", "Sky"]:
		main.library.find(q)
		await _wait(2.0)
		print("OFFLINE ", q, " results=", main.library.results, " status=", main.library.status.text)
	await _save("41_offline")
	# ثيمات وإطارات جديدة
	main.open_editor("video", "fake.mp4", "ratio")
	ed = main.screen
	await _wait(3.0)
	for f in range(5, ed.stage.decor.FRAMES.size()):
		ed._decor("frame", f)
		ed._seek(1.0)
		await _wait(0.25)
		await _save("frame%d" % f)
	main.go_home()
	await _wait(0.8)
	for i in [1, 2, 4]:
		UI.apply_theme(i)
		main.go_home()
		await _wait(0.9)
		await _save("theme%d" % i)
	UI.apply_theme(0)
	get_tree().quit()
