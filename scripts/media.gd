extends Node
## المعرض وإضافة أندرويد

var plugin: Object = Engine.get_singleton("MiqassMedia") if Engine.has_singleton("MiqassMedia") else null

func pick(kind: String, cb: Callable) -> void:
	var filters := PackedStringArray(["image/png,image/jpeg,image/webp"])
	if kind == "video":
		filters = PackedStringArray(["video/*"])
	elif kind == "audio":
		filters = PackedStringArray(["audio/mp4,audio/aac"])
	var done := func(ok: bool, paths: PackedStringArray, _filter: int):
		if ok and not paths.is_empty():
			cb.call(paths[0])
	DisplayServer.file_dialog_show("اختر ملفاً", "", "", false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, filters, done)

func load_image(path: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(path)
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
	return img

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
