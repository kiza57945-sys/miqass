extends Node
## اختبار قسم القرآن بلا إنترنت: نمرّر سطوراً جاهزة إلى المحرر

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
	main.open_editor("video", "fake.mp4", "quran")
	var ed: Control = main.screen
	for i in 300:
		if not ed.clips.is_empty():
			break
		await _wait(0.1)
	await _wait(1.0)
	await _save("q_panel")
	var lines := [
		{"text": "نص تجريبي قصير", "path": "/tmp/a.mp3", "dur": 3.0},
		{"text": "نص تجريبي أطول قليلاً ليظهر الالتفاف على أكثر من سطر داخل الإطار ويتأكد أن الحجم مناسب للقراءة على الهاتف", "path": "/tmp/b.mp3", "dur": 5.0}]
	ed.quran_place(lines, {"font": "deco_aref", "color": Color.WHITE, "dim": 0.25, "vol": 1.0, "numbers": false, "mute": true})
	print("QURAN total=", ed._total(), " pieces=", ed._mix_pieces().size(), " items=", ed.stage.items.size())
	ed._seek(1.5)
	await _wait(0.8)
	await _save("q_line1")
	ed._seek(6.0)
	await _wait(0.8)
	await _save("q_line2")
	ed.save_project()
	var id: String = ed.project_id
	main.go_home()
	await _wait(0.6)
	main.open_editor("video", "", "quran", id)
	ed = main.screen
	await _wait(1.0)
	print("REOPEN quran=", ed.quran.size(), " items=", ed.stage.items.size(), " wrap=", ed.stage.items[1].wrap)
	get_tree().quit()
