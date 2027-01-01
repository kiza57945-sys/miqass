extends Node
## المعرض وإضافة أندرويد

## true أثناء التصدير: الإطارات تُقرأ بدقة وبانتظار
var exact := false
var plugin: Object = Engine.get_singleton("MiqassMedia") if Engine.has_singleton("MiqassMedia") else null

func pick(kind: String, cb: Callable) -> void:
	var filters := PackedStringArray(["image/png,image/jpeg,image/webp"])
	if kind == "video":
		filters = PackedStringArray(["video/*"])
	elif kind == "audio":
		filters = PackedStringArray(["audio/*"])
	var done := func(ok: bool, paths: PackedStringArray, _filter: int):
		if ok and not paths.is_empty():
			cb.call(paths[0])
	DisplayServer.file_dialog_show("اختر ملفاً", "", "", false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, filters, done)

func load_image(path: String) -> Image:
	return decode_image(FileAccess.get_file_as_bytes(path))

func decode_image(bytes: PackedByteArray) -> Image:
	if bytes.size() < 12:
		return null
	var img := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0x89:
		err = img.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF:
		err = img.load_jpg_from_buffer(bytes)
	elif bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = img.load_webp_from_buffer(bytes)
	if err != OK:
		return null
	img.convert(Image.FORMAT_RGBA8)
	if bytes[0] == 0xFF:
		_orient(img, _exif_orientation(bytes))
	return img

## صور الكاميرا تحفظ اتجاهها في EXIF، وبدون تطبيقه تظهر مقلوبة أو نائمة
func _exif_orientation(b: PackedByteArray) -> int:
	var i := 2
	while i + 4 <= b.size() and b[i] == 0xFF:
		var marker := b[i + 1]
		var length := (b[i + 2] << 8) | b[i + 3]
		if marker == 0xDA:
			break
		if marker == 0xE1 and i + 18 <= b.size() and b.slice(i + 4, i + 8).get_string_from_ascii() == "Exif":
			var tiff: int = i + 10
			var le := b[tiff] == 0x49
			var u16 := func(o: int) -> int:
				if o < 0 or o + 2 > b.size():
					return 0
				return b[o] | (b[o + 1] << 8) if le else (b[o] << 8) | b[o + 1]
			var first: int = u16.call(tiff + 4) | (u16.call(tiff + 6) << 16) if le else (u16.call(tiff + 4) << 16) | u16.call(tiff + 6)
			var ifd: int = tiff + first
			for n in u16.call(ifd):
				var entry: int = ifd + 2 + int(n) * 12
				if u16.call(entry) == 0x0112:
					return u16.call(entry + 8)
			break
		i += 2 + length
	return 1

func _orient(img: Image, o: int) -> void:
	match o:
		2: img.flip_x()
		3: img.rotate_180()
		4: img.flip_y()
		5:
			img.rotate_90(CLOCKWISE)
			img.flip_x()
		6: img.rotate_90(CLOCKWISE)
		7:
			img.rotate_90(COUNTERCLOCKWISE)
			img.flip_x()
		8: img.rotate_90(COUNTERCLOCKWISE)

func save_photo(img: Image) -> void:
	var tmp := "user://miqass_%d.png" % int(Time.get_unix_time_from_system())
	img.save_png(tmp)
	if plugin:
		var ok: bool = plugin.saveToGallery(ProjectSettings.globalize_path(tmp), false)
		UI.toast("حُفظت في المعرض ✓" if ok else "فشل الحفظ")
		return
	var done := func(ok: bool, paths: PackedStringArray, _f: int):
		if ok and not paths.is_empty():
			var f := FileAccess.open(paths[0], FileAccess.WRITE)
			if f:
				f.store_buffer(img.save_png_to_buffer())
				UI.toast("تم الحفظ ✓")
	DisplayServer.file_dialog_show("حفظ الصورة", "", "miqass.png", false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["image/png"]), done)

## وظائف إضافة أندرويد لا يراها has_method، لذلك نسألها بـ has_java_method
func can(method: String) -> bool:
	if plugin == null:
		return false
	if plugin.has_method("has_java_method"):
		return plugin.has_java_method(method)
	return plugin.has_method(method)
