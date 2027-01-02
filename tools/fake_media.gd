extends RefCounted
## بديل وهمي لإضافة أندرويد، لاختبار واجهة الفيديو في CI فقط

func probe(_path: String) -> String:
	return '{"duration": 14000}'

func frame(_path: String, ms: int, _max_side: int, out: String) -> bool:
	var w := 640
	var h := 360
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var k := float(ms) / 14000.0
	for y in h:
		var f := y / float(h)
		img.fill_rect(Rect2i(0, y, w, 1), Color.from_hsv(fmod(0.06 + k * 0.6 + f * 0.08, 1.0), 0.65, 0.95 - f * 0.6))
	img.fill_rect(Rect2i(0, 250, w, 110), Color(0.05, 0.05, 0.08))
	var cx := int(80 + k * 480)
	for y in range(-40, 40):
		var half := int(sqrt(1600.0 - y * y))
		img.fill_rect(Rect2i(cx - half, 170 + y, half * 2, 1), Color(1.0, 0.85, 0.35))
	img.save_jpg(out, 0.85)
	return true

func previewFrame(_key: String, _path: String, _ms: int, _side: int) -> PackedByteArray:
	return PackedByteArray()

func frameRaw(_key: String, path: String, ms: int, side: int) -> PackedByteArray:
	var out := "user://fake_raw.jpg"
	frame(path, ms, side, ProjectSettings.globalize_path(out))
	var img := Image.load_from_file(out)
	img.convert(Image.FORMAT_RGBA8)
	var raw := PackedByteArray()
	raw.resize(8)
	raw.encode_s32(0, img.get_width())
	raw.encode_s32(4, img.get_height())
	raw.append_array(img.get_data())
	return raw

func mixStart(_pieces: String, _total: float, _out: String) -> void:
	pass

func mixState() -> int:
	return 2

func audioPos() -> int:
	return -1

func aiUpscale(_m: String, input: String, out: String) -> bool:
	var img := Image.load_from_file(input)
	img.resize(img.get_width() * 4, img.get_height() * 4, Image.INTERPOLATE_LANCZOS)
	return img.save_png(out) == OK

func aiProgress() -> float:
	return 0.5
