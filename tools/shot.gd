extends Node
## يلتقط صوراً حقيقية للتطبيق أثناء التشغيل (للاختبار في CI)

var dir := OS.get_environment("SHOTS_DIR")

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])

func _ready() -> void:
	var main: Control = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.5)
	await _save("1_boot")
	for i in 200:
		if main.screen != null:
			break
		await _wait(0.1)
	await _wait(1.2)
	await _save("2_home")

	var img := Image.create(720, 960, false, Image.FORMAT_RGBA8)
	for y in 960:
		img.fill_rect(Rect2i(0, y, 720, 1), Color("ff9a5c").lerp(Color("5b3cff"), y / 960.0))
	img.fill_rect(Rect2i(0, 660, 720, 300), Color("14213d"))
	for y in range(-110, 110):
		var w := int(sqrt(110.0 * 110.0 - y * y))
		img.fill_rect(Rect2i(360 - w, 520 + y, w * 2, 1), Color("ffe08a"))
	img.save_png(dir + "/test.png")

	main.open_editor("photo", dir + "/test.png")
	await _wait(1.0)
	var ed: Control = main.screen
	var t: Node2D = ed.stage.add_item("مِقَصّ")
	t.base_scale = 1.5
	t.base_pos = Vector2(360, 200)
	t.apply_time(0.0)
	var h: Node2D = ed.stage.add_icon("heart")
	h.custom = true
	h.color = UI.ACCENT
	h.anim = 2
	h.refresh()
	h.base_pos = Vector2(360, 800)
	ed.stage.set_param("vignette", 0.5)
	ed.stage.set_param("contrast", 1.15)
	await _wait(0.8)
	await _save("3_photo_adjust")
	ed._tab("sticker")
	await _wait(0.4)
	await _save("4_photo_stickers")
	ed._tab("text")
	await _wait(0.4)
	await _save("5_photo_text")
	ed._tab("fx")
	ed.stage.set_param("fx", 7)
	ed.stage.set_param("grain", 0.12)
	await _wait(0.6)
	await _save("6_photo_neon")

	var l := UI.loading("جارٍ التصدير")
	l.set_progress(0.6, "إطار 36 من 60")
	await _wait(0.6)
	await _save("7_loading")
	get_tree().quit()
