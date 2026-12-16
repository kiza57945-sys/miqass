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
	get_tree().quit()
