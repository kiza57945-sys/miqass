extends Node
## ذكاء اصطناعي محلي: النماذج اختيارية، تُحمَّل مرة واحدة ثم تعمل بلا إنترنت.
## بدون نموذج: حذف خلفية تقريبي ومَلء محلي بسيط.

const MODELS := {
	"bg": {"name": "حذف الخلفية", "file": "u2netp.onnx", "mb": 5,
		"url": "https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2netp.onnx"},
	"sr": {"name": "تحسين الجودة ×4", "file": "realesr_x4v3.onnx", "mb": 5,
		"url": "https://huggingface.co/EasyImageSharp/EasyImageSharp-models/resolve/main/realesrgan_general_x4v3.onnx",
		"alt": "https://huggingface.co/OwlMaster/AllFilesRope/resolve/main/realesr-general-x4v3.onnx"},
	"erase": {"name": "الممحاة الدقيقة", "file": "lama_fp32.onnx", "mb": 208,
		"url": "https://huggingface.co/Carve/LaMa-ONNX/resolve/main/lama_fp32.onnx"},
}

signal progress(id: String, frac: float)
signal finished(id: String, ok: bool)

var _http: HTTPRequest
var _busy := ""
var _tried := {}

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://models")

func path(id: String) -> String:
	return ProjectSettings.globalize_path("user://models/" + MODELS[id]["file"])

func has(id: String) -> bool:
	var p: String = "user://models/" + MODELS[id]["file"]
	return _size(p) > 1000000

func _size(p: String) -> int:
	var f := FileAccess.open(p, FileAccess.READ)
	return f.get_length() if f else 0

## هل محرك الاستدلال موجود (إضافة أندرويد)؟
func engine() -> bool:
	return Media.plugin != null

func remove_model(id: String) -> void:
	DirAccess.remove_absolute("user://models/" + MODELS[id]["file"])
	finished.emit(id, false)

func download(id: String) -> void:
	if _busy != "":
		UI.toast("هناك تحميل جارٍ")
		return
	_busy = id
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.download_chunk_size = 262144
	_http.max_redirects = 10
	_http.download_file = "user://models/" + MODELS[id]["file"] + ".part"
	add_child(_http)
	_http.request_completed.connect(_on_done.bind(id))
	_tried.erase(id)
	var err := _http.request(MODELS[id]["url"])
	if err != OK:
		_fail(id)
		return
	set_process(true)

func _process(_d: float) -> void:
	if _http == null or _busy == "":
		return
	var total := _http.get_body_size()
	var got := _http.get_downloaded_bytes()
	var frac := float(got) / total if total > 0 else minf(float(got) / (MODELS[_busy]["mb"] * 1048576.0), 0.99)
	progress.emit(_busy, clampf(frac, 0.0, 1.0))

func is_downloading() -> bool:
	return _busy != ""

func _fail(id: String, reason := "") -> void:
	if _http:
		_http.queue_free()
		_http = null
	DirAccess.remove_absolute("user://models/" + MODELS[id]["file"] + ".part")
	_busy = ""
	UI.toast("تعذّر التحميل، تحقق من الاتصال " + reason)
	finished.emit(id, false)

func _on_done(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, id: String) -> void:
	var part: String = "user://models/" + MODELS[id]["file"] + ".part"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or _size(part) < 1000000:
		# رابط بديل إن وُجد
		if MODELS[id].has("alt") and not _tried.has(id):
			_tried[id] = true
			DirAccess.remove_absolute(part)
			if _http.request(MODELS[id]["alt"]) == OK:
				return
		_fail(id, "(%d / %d)" % [result, code])
		return
	DirAccess.rename_absolute(part, "user://models/" + MODELS[id]["file"])
	_http.queue_free()
	_http = null
	_busy = ""
	UI.toast("تم تحميل %s ✓" % MODELS[id]["name"])
	finished.emit(id, true)

## تشغيل دالة ثقيلة في خيط منفصل دون تجميد الواجهة
func run(fn: Callable, tick := Callable()) -> Variant:
	var box := {"done": false, "res": null}
	var t := Thread.new()
	t.start(func():
		box["res"] = fn.call()
		box["done"] = true)
	while not box["done"]:
		if tick.is_valid():
			tick.call()
		await get_tree().process_frame
	t.wait_to_finish()
	return box["res"]

# ───────────── حذف الخلفية ─────────────

## يعيد صورة بخلفية شفافة، والثاني يقول هل استُخدم النموذج
func remove_bg(img: Image) -> Array:
	var use_model := engine() and has("bg")
	var res = await run(func(): return _bg_job(img.duplicate(), use_model))
	return [res, use_model]

func _bg_job(img: Image, use_model: bool) -> Image:
	var mask: Image = null
	if use_model:
		var tin := ProjectSettings.globalize_path("user://ai_in.png")
		var tout := ProjectSettings.globalize_path("user://ai_mask.png")
		var small: Image = img.duplicate()
		var k := minf(1.0, 1024.0 / maxi(small.get_width(), small.get_height()))
		if k < 1.0:
			small.resize(int(small.get_width() * k), int(small.get_height() * k), Image.INTERPOLATE_BILINEAR)
		small.save_png(tin)
		if Media.plugin.aiRemoveBg(path("bg"), tin, tout):
			mask = Image.load_from_file(tout)
	if mask == null:
		mask = _classic_mask(img)
	return _apply_mask(img, mask)

func _apply_mask(img: Image, mask: Image) -> Image:
	mask.convert(Image.FORMAT_L8)
	mask.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_BILINEAR)
	var d := img.get_data()
	var m := mask.get_data()
	var n := m.size()
	for i in n:
		var a := m[i]
		# تقوية التباين قليلاً ليكون الحد أنظف
		a = clampi(int((a - 40) * 1.5), 0, 255)
		d[i * 4 + 3] = mini(d[i * 4 + 3], a)
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)

## بدون نموذج: ملء فيضي من الحواف بلون الخلفية
func _classic_mask(src: Image) -> Image:
	var im: Image = src.duplicate()
	var k := minf(1.0, 384.0 / maxi(im.get_width(), im.get_height()))
	im.resize(maxi(8, int(im.get_width() * k)), maxi(8, int(im.get_height() * k)), Image.INTERPOLATE_BILINEAR)
	im.convert(Image.FORMAT_RGB8)
	var w := im.get_width()
	var h := im.get_height()
	var d := im.get_data()
	var seen := PackedByteArray()
	seen.resize(w * h)
	# لون الخلفية المرجعي: متوسط الإطار
	var sr := 0.0
	var sg := 0.0
	var sb := 0.0
	var cnt := 0
	for x in w:
		for y in [0, h - 1]:
			var o: int = (y * w + x) * 3
			sr += d[o]; sg += d[o + 1]; sb += d[o + 2]; cnt += 1
	for y in h:
		for x in [0, w - 1]:
			var o: int = (y * w + x) * 3
			sr += d[o]; sg += d[o + 1]; sb += d[o + 2]; cnt += 1
	var ref := Vector3(sr, sg, sb) / (cnt * 255.0)
	var stack: Array[int] = []
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var i: int = stack.pop_back()
		if seen[i] != 0:
			continue
		var o := i * 3
		var c := Vector3(d[o], d[o + 1], d[o + 2]) / 255.0
		if c.distance_to(ref) > 0.22:
			continue
		seen[i] = 1
		var x := i % w
		var y := i / w
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if y > 0: stack.append(i - w)
		if y < h - 1: stack.append(i + w)
	var out := PackedByteArray()
	out.resize(w * h)
	for i in w * h:
		out[i] = 0 if seen[i] == 1 else 255
	var m := Image.create_from_data(w, h, false, Image.FORMAT_L8, out)
	return m

# ───────────── إزالة العناصر ─────────────

## mask: صورة L8 بحجم img، الأبيض = يُزال. يعيد [الصورة، هل استُخدم النموذج]
func inpaint(img: Image, mask: Image) -> Array:
	var use_model := engine() and has("erase")
	var res = await run(func(): return _inpaint_job(img.duplicate(), mask.duplicate(), use_model))
	return [res, use_model]

func _inpaint_job(img: Image, mask: Image, use_model: bool) -> Image:
	if use_model:
		var a := ProjectSettings.globalize_path("user://ai_in.png")
		var b := ProjectSettings.globalize_path("user://ai_m.png")
		var c := ProjectSettings.globalize_path("user://ai_out.png")
		img.save_png(a)
		var m: Image = mask.duplicate()
		m.convert(Image.FORMAT_RGB8)
		m.save_png(b)
		if Media.plugin.aiInpaint(path("erase"), a, b, c):
			var out := Image.load_from_file(c)
			if out:
				out.convert(Image.FORMAT_RGBA8)
				return out
	return _diffuse(img, mask)

## ملء محلي: نشر ألوان الحواف إلى الداخل (غير ذكي، يصلح للعناصر الصغيرة)
func _diffuse(img: Image, mask: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var md := mask.get_data()
	var x0 := w
	var y0 := h
	var x1 := -1
	var y1 := -1
	for i in w * h:
		if md[i] > 127:
			var x := i % w
			var y := i / w
			x0 = mini(x0, x); x1 = maxi(x1, x)
			y0 = mini(y0, y); y1 = maxi(y1, y)
	if x1 < 0:
		return img
	var pad := maxi(12, (x1 - x0 + y1 - y0) / 6)
	var r := Rect2i(maxi(0, x0 - pad), maxi(0, y0 - pad), 0, 0)
	r.end = Vector2i(mini(w, x1 + pad), mini(h, y1 + pad))
	var crop := img.get_region(r)
	var cm := mask.get_region(r)
	var k := minf(1.0, 160.0 / maxi(r.size.x, r.size.y))
	var sw := maxi(4, int(r.size.x * k))
	var sh := maxi(4, int(r.size.y * k))
	var small: Image = crop.duplicate()
	small.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
	var sm: Image = cm.duplicate()
	sm.resize(sw, sh, Image.INTERPOLATE_NEAREST)
	var f := PackedFloat32Array()
	f.resize(sw * sh * 3)
	var sd := small.get_data()
	var smd := sm.get_data()
	var hole := PackedByteArray()
	hole.resize(sw * sh)
	var sum := Vector3.ZERO
	var kn := 0
	for i in sw * sh:
		f[i * 3] = sd[i * 4] / 255.0
		f[i * 3 + 1] = sd[i * 4 + 1] / 255.0
		f[i * 3 + 2] = sd[i * 4 + 2] / 255.0
		if smd[i] > 127:
			hole[i] = 1
		else:
			sum += Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
			kn += 1
	var avg := sum / maxf(kn, 1.0)
	for i in sw * sh:
		if hole[i] == 1:
			f[i * 3] = avg.x; f[i * 3 + 1] = avg.y; f[i * 3 + 2] = avg.z
	for _it in 140:
		for y in sh:
			for x in sw:
				var i := y * sw + x
				if hole[i] == 0:
					continue
				var l := i - 1 if x > 0 else i
				var rr := i + 1 if x < sw - 1 else i
				var u := i - sw if y > 0 else i
				var dn := i + sw if y < sh - 1 else i
				for c in 3:
					f[i * 3 + c] = (f[l * 3 + c] + f[rr * 3 + c] + f[u * 3 + c] + f[dn * 3 + c]) * 0.25
	var fd := PackedByteArray()
	fd.resize(sw * sh * 4)
	for i in sw * sh:
		fd[i * 4] = clampi(int(f[i * 3] * 255.0), 0, 255)
		fd[i * 4 + 1] = clampi(int(f[i * 3 + 1] * 255.0), 0, 255)
		fd[i * 4 + 2] = clampi(int(f[i * 3 + 2] * 255.0), 0, 255)
		fd[i * 4 + 3] = 255
	var filled := Image.create_from_data(sw, sh, false, Image.FORMAT_RGBA8, fd)
	filled.resize(r.size.x, r.size.y, Image.INTERPOLATE_BILINEAR)
	var fdata := filled.get_data()
	var cd := crop.get_data()
	var cmd := cm.get_data()
	for i in r.size.x * r.size.y:
		if cmd[i] > 127:
			cd[i * 4] = fdata[i * 4]
			cd[i * 4 + 1] = fdata[i * 4 + 1]
			cd[i * 4 + 2] = fdata[i * 4 + 2]
	img.blit_rect(Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGBA8, cd), Rect2i(Vector2i.ZERO, r.size), r.position)
	return img

# ───────────── تحسين الجودة ─────────────

## يكبّر الصورة ×4 بنموذج Real-ESRGAN. المدخل يُصغَّر إلى 1024 كحد أقصى حفاظاً على الذاكرة.
## يعيد [الصورة أو null، هل استُخدم النموذج]
func upscale(img: Image, on_progress: Callable) -> Array:
	if not (engine() and has("sr") and Media.can("aiUpscale")):
		return [null, false]
	var tick := func(): on_progress.call(Media.plugin.aiProgress())
	var res = await run(func(): return _upscale_job(img.duplicate()), tick)
	return [res, res != null]

func _upscale_job(img: Image) -> Image:
	var k := minf(1.0, 1024.0 / maxi(img.get_width(), img.get_height()))
	if k < 1.0:
		img.resize(maxi(8, int(img.get_width() * k)), maxi(8, int(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGB8)
	var a := ProjectSettings.globalize_path("user://ai_sr_in.png")
	var b := ProjectSettings.globalize_path("user://ai_sr_out.png")
	img.save_png(a)
	if not Media.plugin.aiUpscale(path("sr"), a, b):
		return null
	var out := Image.load_from_file(b)
	if out == null:
		return null
	out.convert(Image.FORMAT_RGBA8)
	DirAccess.remove_absolute(a)
	DirAccess.remove_absolute(b)
	return out
