extends Node
## اختبار سريع: تحسين الجودة وإطارات الصور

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
	for i in 200:
		if main.screen != null:
			break
		await _wait(0.1)
	var pe: Control
	var f: FileAccess
	# تحسين الجودة وإطارات الصور
	var tiny := Image.create(200, 150, false, Image.FORMAT_RGBA8)
	for y in 150:
		tiny.fill_rect(Rect2i(0, y, 200, 1), Color("ffb347").lerp(Color("1a1a40"), y / 150.0))
	tiny.save_png(dir + "/tiny.png")
	FileAccess.open("user://models/" + AI.MODELS["sr"]["file"], FileAccess.WRITE).store_buffer(PackedByteArray(range(0)))
	main.open_editor("photo", dir + "/tiny.png", "ai")
	await _wait(1.0)
	pe = main.screen
	var big := PackedByteArray()
	big.resize(1100000)
	f = FileAccess.open("user://models/" + AI.MODELS["sr"]["file"], FileAccess.WRITE)
	f.store_buffer(big)
	f.close()
	await pe._ai_enhance()
	print("ENHANCE size=", pe.img.get_size())
	pe._auto_fix()
	await _wait(0.4)
	await _save("enhance")
	pe._tab("fx")
	for fr in [14, 15, 16, 17]:
		pe._frame(fr)
		await _wait(0.4)
		await _save("pframe%d" % fr)
	DirAccess.remove_absolute("user://models/" + AI.MODELS["sr"]["file"])
	get_tree().quit()