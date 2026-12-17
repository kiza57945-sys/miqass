extends Control
## يرسم صور معاينة القوالب: godot res://tools/previews.tscn

const Stage := preload("res://scripts/stage.gd")
const Trends := preload("res://scripts/trends.gd")

func _scene(i: int) -> Image:
	var img := Image.create(360, 640, false, Image.FORMAT_RGBA8)
	var tops := [Color("20305a"), Color("12323a"), Color("5aa7d6"), Color("7a4a55"), Color("1d1d28"), Color("8a6a40"), Color("2f7fb5"), Color("7fb0b8")]
	var lows := [Color("e0703a"), Color("c98a4b"), Color("f2d9a0"), Color("e8a870"), Color("5b6b80"), Color("e2c48a"), Color("bfe0e8"), Color("f0d8c0")]
	for y in 640:
		img.fill_rect(Rect2i(0, y, 360, 1), tops[i % 8].lerp(lows[i % 8], clampf(y / 460.0, 0.0, 1.0)))
	for x in 360:
		var far := int(430 - 90 * absf(sin(x * 0.013 + i)) - 20 * sin(x * 0.05))
		var near := int(520 - 60 * absf(sin(x * 0.009 + i * 2.3)))
		img.fill_rect(Rect2i(x, far, 1, 640 - far), lows[i % 8].darkened(0.45))
		img.fill_rect(Rect2i(x, near, 1, 640 - near), tops[i % 8].darkened(0.55))
	var sun := Vector2(90 + (i * 47) % 200, 250)
	for y in range(-45, 46):
		var half := int(sqrt(45.0 * 45.0 - y * y))
		img.fill_rect(Rect2i(int(sun.x) - half, int(sun.y) + y, half * 2, 1), Color("fff1c9"))
	return img

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://templates")
	for i in Trends.LIST.size():
		var t: Dictionary = Trends.LIST[i]
		var stage := Stage.new()
		add_child(stage)
		stage.media.texture = ImageTexture.create_from_image(_scene(i))
		stage.time = 1.2
		stage.decor.total = 4.0
		stage.decor.time = 1.2
		Trends.apply(stage, t)
		stage.decor.countdown = false
		stage.decor.fade = false
		for it in stage.items:
			it.selected = false
			it.queue_redraw()
		stage.current = null
		var img: Image = await stage.snapshot()
		img.resize(270, 480, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg("res://templates/%s.jpg" % t["id"], 0.88)
		stage.queue_free()
	get_tree().quit()
