extends RefCounted
## حفظ المشاريع على الجهاز: ملف JSON وصورة مصغرة لكل مشروع

const DIR := "user://projects"
const PARAMS := ["brightness", "contrast", "saturation", "warmth", "vignette", "blur", "bars", "grain", "fx", "chroma", "chroma_blue"]
const ITEM_KEYS := ["text", "icon_name", "style", "anim", "custom", "base_scale", "base_rot", "start", "length", "opacity", "kf"]

static func new_id() -> String:
	return str(int(Time.get_unix_time_from_system() * 1000.0))

static func write(id: String, data: Dictionary, thumb: Image) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open("%s/%s.json" % [DIR, id], FileAccess.WRITE)
	if f == null:
		return false
	data["saved"] = int(Time.get_unix_time_from_system())
	f.store_string(JSON.stringify(data))
	if thumb:
		var small: Image = thumb.duplicate()
		var k := 320.0 / maxi(small.get_width(), small.get_height())
		small.resize(maxi(1, int(small.get_width() * k)), maxi(1, int(small.get_height() * k)))
		small.save_png("%s/%s.png" % [DIR, id])
	return true

static func read(id: String) -> Dictionary:
	var file := "%s/%s.json" % [DIR, id]
	if not FileAccess.file_exists(file):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(file))
	return data if data is Dictionary else {}

static func ids() -> Array:
	var out := []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	out.reverse()
	return out

## الفيديوهات والإطارات التي يستخدمها المشروع داخل مجلد التطبيق
static func _files(id: String) -> Array:
	var out := []
	var small: Dictionary = read(id).get("pip", {})
	if not small.is_empty():
		if str(small.path).begins_with(ProjectSettings.globalize_path("user://media/")):
			out.append(small.path)
		for f in small.frames:
			if str(f).begins_with("user://frames_"):
				out.append(f)
	var mine := ProjectSettings.globalize_path("user://media/")
	for c in read(id).get("clips", []):
		if str(c.path).begins_with(mine):
			out.append(c.path)
		for f in c.frames:
			if str(f).begins_with("user://frames_"):
				out.append(f)
	for it in read(id).get("stage", {}).get("items", []):
		var icon := str(it.get("icon_name", ""))
		if icon.begins_with("img:user://layers/"):
			out.append(icon.substr(4).get_slice("#", 0))
	return out

static func remove(id: String) -> void:
	var unused := {}
	for f in _files(id):
		unused[f] = true
	# لا نحذف ملفاً يستخدمه مشروع آخر
	for other in ids():
		if other != id:
			for f in _files(other):
				unused.erase(f)
	for f in unused:
		DirAccess.remove_absolute(f)
		if f.begins_with("user://frames_"):
			DirAccess.remove_absolute(f.get_base_dir()) # ينجح فقط إذا فرغ المجلد
	for ext in ["json", "png", "source.png"]:
		DirAccess.remove_absolute("%s/%s.%s" % [DIR, id, ext])

static func stage_data(stage: Control) -> Dictionary:
	var items := []
	for it in stage.items:
		var d := {"x": it.base_pos.x, "y": it.base_pos.y, "color": it.color.to_html()}
		for k in ITEM_KEYS:
			d[k] = it.get(k)
		items.append(d)
	var params := {}
	for k in PARAMS:
		var v = stage.mat.get_shader_parameter(k)
		if v != null:
			params[k] = v
	return {"items": items, "params": params, "canvas": [stage.vp.size.x, stage.vp.size.y], "blur_fill": stage.fill.visible,
		"back": stage.back.color.to_html(), "decor": [stage.decor.frame, stage.decor.progress, stage.decor.fade, stage.decor.countdown]}

static func apply_stage(stage: Control, data: Dictionary) -> void:
	for k in data.get("params", {}):
		var v = data.params[k]
		stage.set_param(k, int(v) if k == "fx" else v)
	stage.fill.visible = data.get("blur_fill", false)
	stage.back.color = Color(data.get("back", "000000"))
	var dc: Array = data.get("decor", [0, false, false, false])
	stage.decor.frame = int(dc[0])
	stage.decor.progress = dc[1]
	stage.decor.fade = dc[2]
	stage.decor.countdown = dc[3]
	for d in data.get("items", []):
		var it: Node2D = stage.Overlay.new()
		for k in ITEM_KEYS:
			it.set(k, int(d[k]) if k in ["style", "anim"] else d.get(k, [] if k == "kf" else 1.0))
		it.color = Color(d.color)
		it.base_pos = Vector2(d.x, d.y)
		stage.vp.add_child(it)
		stage.items.append(it)
		it.apply_time(stage.time)
