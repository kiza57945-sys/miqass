extends Control
## مكتبة الصور: بحث في صور الملك العام (Openverse وويكيميديا كومنز)، وخلفيات ومحفوظات تعمل دون إنترنت

const DIR := "user://library"
const API := "https://api.openverse.org/v1/images/?license=cc0,pdm&page_size=12&mature=false&q="
## الملك العام و CC0 فقط: لا تحتاج إذناً ولا نسبة
const COMMONS := "https://commons.wikimedia.org/w/api.php?action=query&format=json&generator=search&gsrnamespace=6&gsrlimit=12&prop=imageinfo&iiprop=url&iiurlwidth=330&gsrsearch="
const COMMONS_FILTER := " filetype:bitmap haswbstatement:P275=Q6938433|P6216=Q19652"
const INDEX := DIR + "/index.json" # اسم الملف ← كلمات البحث
const PER_IDEA := 6
const HEADERS := ["User-Agent: Miqass/1.1 (+https://github.com/kiza57945-sys/miqass)"]
const IDEAS := [["طبيعة", "nature"], ["سماء", "sky"], ["مدينة", "city"], ["ورد", "flowers"], ["صحراء", "desert"], ["قهوة", "coffee"]]
const GRADIENTS := [["ffb347", "1a1a40"], ["ff5f9e", "2b1055"], ["00c6a7", "0b1d3a"], ["f2b705", "0b0b0b"], ["7f7fd5", "91eae4"], ["d7261e", "1a0505"]]

var on_pick := Callable()
var closed := Callable()
var source := "openverse" # أو commons
var _source_button: Button
var results := 0 # عدد نتائج آخر بحث
var api := API
var commons := COMMONS
var search := LineEdit.new()
var grid := GridContainer.new()
var status := UI.label("", 20, UI.MUTED)
var _request: HTTPRequest
var _generation := 0
var _busy := false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 20
	v.offset_right = -20
	v.offset_top = 40
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var top := HBoxContainer.new()
	top.add_child(UI.icon_button("arrow-right", close))
	var title := UI.label("مكتبة الصور", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UI.button("من هاتفي", _from_phone, UI.CARD, "image-plus"))
	v.add_child(top)

	var bar := HBoxContainer.new()
	search.placeholder_text = "ابحث عن صورة"
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.custom_minimum_size.y = 76
	search.text_submitted.connect(func(t): find(t))
	bar.add_child(search)
	bar.add_child(UI.button("", func(): find(search.text), UI.ACCENT, "search"))
	v.add_child(bar)

	var ideas := []
	for i in IDEAS:
		ideas.append([i[0], find.bind(i[1])])
	v.add_child(UI.strip(ideas))
	v.add_child(UI.button("حمّل المكتبة للبحث دون إنترنت", download_pack, UI.ACCENT, "cloud-download"))
	var tools := UI.strip([
		["محفوظاتي", show_saved, "folder-open"],
		["خلفيات", show_backgrounds, "palette"],
		["المصدر: Openverse", toggle_source, "globe"]])
	_source_button = tools.get_child(0).get_child(2)
	v.add_child(tools)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(status)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	v.add_child(sc)
	show_saved()

func _draw() -> void:
	UI.backdrop(self, size)

func close() -> void:
	_generation += 1
	if closed.is_valid():
		closed.call()
	queue_free()

func _clear(message: String) -> void:
	_generation += 1
	for c in grid.get_children():
		c.queue_free()
	status.text = message

func _cell(texture: Texture2D, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 230)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.icon = texture
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(k, Color.WHITE)
	b.pressed.connect(cb)
	grid.add_child(b)
	return b

func _choose(path: String) -> void:
	var cb := on_pick
	close()
	if cb.is_valid():
		cb.call(path)

## يحفظ الصورة في المكتبة حتى تبقى متاحة دون إنترنت
func _keep(img: Image, tags: Array = []) -> String:
	var k := 1920.0 / maxi(img.get_width(), img.get_height())
	if k < 1.0:
		img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	var file := "%s/%d.jpg" % [DIR, Time.get_ticks_usec() + int(Time.get_unix_time_from_system()) * 1000000]
	if img.save_jpg(file, 0.92) != OK:
		return ""
	if not tags.is_empty():
		var index := _index()
		index[file.get_file()] = tags
		var f := FileAccess.open(INDEX, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(index))
	return file

func _index() -> Dictionary:
	if not FileAccess.file_exists(INDEX):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	return data if data is Dictionary else {}

## يوحد أشكال الحروف حتى يطابق «صحرا» و«صحراء» و«قهوه» و«قهوة»
func _plain(text: String) -> String:
	var t := text.strip_edges().to_lower()
	for pair in [["أ", "ا"], ["إ", "ا"], ["آ", "ا"], ["ة", "ه"], ["ى", "ي"], ["ء", ""]]:
		t = t.replace(pair[0], pair[1])
	return t.trim_prefix("ال")

## الملفات المحفوظة المطابقة، الأحدث أولاً. البحث الفارغ يعيد الكل
func _local(query: String) -> Array:
	var q := _plain(query)
	var index := _index()
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(f):
		if not f.ends_with(".jpg"):
			return false
		return q == "" or index.get(f, []).any(func(tag): return _plain(str(tag)).contains(q)))
	files.sort()
	files.reverse()
	return files

func _show_files(files: Array) -> void:
	for f in files.slice(0, 90):
		var path: String = "%s/%s" % [DIR, f]
		var img := Image.load_from_file(path)
		if img:
			img.resize(240, maxi(1, 240 * img.get_height() / img.get_width()))
			_cell(ImageTexture.create_from_image(img), _choose.bind(path))

func _offline(query: String) -> void:
	var files := _local(query)
	results = files.size()
	if files.is_empty():
		status.text = "لا إنترنت، ولا نتيجة في المكتبة المحملة. حمّلها وأنت متصل"
	else:
		status.text = "دون إنترنت: %d صورة من مكتبتك" % files.size()
	_show_files(files)

## ينزّل صوراً لكل قسم مع كلمات بحثها، ويتخطى ما سبق تنزيله
func download_pack() -> void:
	if _busy:
		return
	_busy = true
	_generation += 1
	var ld := UI.loading("نحمّل المكتبة")
	var have := {}
	for tags in _index().values():
		for tag in tags:
			have[str(tag)] = true
	var added := 0
	var failed := false
	for i in IDEAS.size():
		if ld.cancelled or not is_inside_tree():
			break
		var h := HTTPRequest.new()
		h.timeout = 20.0
		add_child(h)
		var r: Array = []
		if h.request(api + IDEAS[i][1], HEADERS) == OK:
			r = await h.request_completed
		h.queue_free()
		if r.is_empty() or r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
			failed = true
			break
		var data = JSON.parse_string(r[3].get_string_from_utf8())
		var list: Array = data.get("results", []) if data is Dictionary else []
		var got := 0
		for item in list:
			if got >= PER_IDEA or ld.cancelled:
				break
			var id := "id:%s" % item.get("id", item.get("url", ""))
			if have.has(id):
				got += 1
				continue
			var img := await _fetch(str(item.get("thumbnail", item.get("url", ""))), 3000000)
			if img == null:
				continue
			var tags: Array = [IDEAS[i][0], IDEAS[i][1], str(item.get("title", "")), id]
			for t in item.get("tags", []):
				tags.append(str(t.get("name", "")))
			if _keep(img, tags) != "":
				got += 1
				added += 1
				have[id] = true
			ld.set_progress((i + float(got) / PER_IDEA) / IDEAS.size(), "%s: %d" % [IDEAS[i][0], got])
	ld.queue_free()
	_busy = false
	show_saved()
	if failed:
		status.text = "انقطع التحميل (%d صورة جديدة). تحقق من الإنترنت ثم أعد المحاولة" % added
	else:
		status.text = "أضيفت %d صورة. ابحث فيها الآن ولو دون إنترنت" % added

func show_saved() -> void:
	_clear("")
	var files := _local("")
	if files.is_empty():
		status.text = "ما تحفظه من البحث أو من هاتفك يظهر هنا ويعمل دون إنترنت"
	_show_files(files)

func _gradient(i: int, w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var a := Color(GRADIENTS[i][0])
	var b := Color(GRADIENTS[i][1])
	for y in h:
		img.fill_rect(Rect2i(0, y, w, 1), a.lerp(b, y / float(h)))
	return img

func show_backgrounds() -> void:
	_clear("خلفيات جاهزة دون إنترنت")
	for i in GRADIENTS.size():
		_cell(ImageTexture.create_from_image(_gradient(i, 90, 160)), func(): _choose(_keep(_gradient(i, 720, 1280))))

func _from_phone() -> void:
	Media.pick("image", func(path):
		var img: Image = Media.load_image(path)
		if img == null:
			UI.toast("تعذر قراءة الصورة")
			return
		_keep(img)
		show_saved())

func toggle_source() -> void:
	source = "commons" if source == "openverse" else "openverse"
	_source_button.text = "المصدر: %s" % ("ويكيميديا" if source == "commons" else "Openverse")
	if search.text.strip_edges() != "":
		find(search.text)

## يوحد شكل نتائج المصدرين: [{url, thumbnail}]
func _parse(data) -> Array:
	if not data is Dictionary:
		return []
	if source == "openverse":
		return data.get("results", [])
	var out := []
	for page in data.get("query", {}).get("pages", {}).values():
		var info: Array = page.get("imageinfo", [])
		if info.is_empty() or not info[0].has("thumburl"):
			continue
		var small: String = info[0]["thumburl"]
		# نسخة بعرض 1280 بدل الأصل الضخم، والأصل احتياط
		out.append({"thumbnail": small, "url": small.replace("/330px-", "/1280px-"), "original": info[0]["url"]})
	return out

func find(query: String) -> void:
	query = query.strip_edges()
	if query == "":
		return
	search.text = query
	results = 0
	_clear("نبحث…")
	var gen := _generation
	if _request:
		_request.cancel_request()
		_request.queue_free()
	_request = HTTPRequest.new()
	_request.timeout = 20.0
	add_child(_request)
	# الأقسام الجاهزة تُرسل بالإنجليزية لأن نتائجها أغزر
	var term := query
	for idea in IDEAS:
		if _plain(idea[0]) == _plain(query):
			term = idea[1]
	var url := api + term.uri_encode()
	if source == "commons":
		url = commons + (term + COMMONS_FILTER).uri_encode()
	var r: Array = []
	var busy := false
	# بحث ويكيميديا يردّ أحياناً بأنه مشغول، فنعيد المحاولة
	for attempt in 5:
		if _request.request(url, HEADERS) != OK:
			_offline(query)
			return
		r = await _request.request_completed
		if gen != _generation:
			return
		busy = source == "commons" and r[3].get_string_from_utf8().contains("cirrussearch-too-busy")
		if not busy:
			break
		await get_tree().create_timer(2.0).timeout
		if gen != _generation:
			return
	if busy:
		status.text = "ويكيميديا مشغولة الآن. حاول ثانية أو اختر Openverse"
		return
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		_offline(query)
		if r[1] == 429:
			status.text = "بلغت حد البحث المجاني، هذه نتائج مكتبتك"
		return
	var data = JSON.parse_string(r[3].get_string_from_utf8())
	var list := _parse(data)
	if list.is_empty():
		status.text = "لا نتائج. جرّب كلمة بالإنجليزية"
		return
	results = list.size()
	status.text = "صور ملك عام من %s، لا تحتاج إذناً" % ("ويكيميديا كومنز" if source == "commons" else "Openverse")
	for item in list:
		var cell := _cell(UI.icon("image"), _download.bind(item))
		_thumb(cell, str(item.get("thumbnail", item.get("url", ""))), gen)

func _fetch(url: String, limit: int) -> Image:
	var h := HTTPRequest.new()
	h.timeout = 30.0
	h.body_size_limit = limit
	add_child(h)
	var img: Image = null
	if h.request(url, HEADERS) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
			img = Media.decode_image(r[3])
	h.queue_free()
	return img

func _thumb(cell: Button, url: String, gen: int) -> void:
	var img := await _fetch(url, 3000000)
	if img and gen == _generation and is_instance_valid(cell):
		cell.icon = ImageTexture.create_from_image(img)

func _download(item: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	status.text = "ننزّل الصورة…"
	var gen := _generation
	var img := await _fetch(str(item.get("url", "")), 15000000)
	if img == null and item.has("original"):
		img = await _fetch(str(item["original"]), 15000000)
	if img == null: # المصدر الأصلي كبير أو بصيغة أخرى
		img = await _fetch(str(item.get("thumbnail", "")), 3000000)
	_busy = false
	if gen != _generation:
		return
	if img == null:
		status.text = "تعذر تنزيل الصورة"
		return
	var path := _keep(img, [search.text, str(item.get("title", ""))])
	if path != "":
		_choose(path)
