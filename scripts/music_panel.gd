extends VBoxContainer
## موسيقى مجانية من الإنترنت (ملك عام). ما تحمّله يبقى ويعمل دون إنترنت

const API := "https://api.openverse.org/v1/audio/?license=cc0,pdm&page_size=10&mature=false&q="
const IDEAS := [["حماسية", "upbeat"], ["هادئة", "calm piano"], ["سينمائية", "cinematic"], ["لوفي", "lofi"], ["شرقية", "oud"], ["مؤثرات", "whoosh"]]
const DIR := "user://music"
const HEADERS := ["User-Agent: Miqass/1.1 (+https://github.com/kiza57945-sys/miqass)"]

var editor: Control
var search := LineEdit.new()
var results := VBoxContainer.new()
var saved := VBoxContainer.new()
var _busy := false

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	add_child(UI.label("موسيقى من الإنترنت · مجانية وتعمل بعد التحميل دون اتصال", 19, UI.GOLD))
	search.placeholder_text = "ابحث بالإنجليزية ثم اضغط إدخال"
	search.custom_minimum_size.y = 64
	search.alignment = HORIZONTAL_ALIGNMENT_CENTER
	search.text_submitted.connect(find)
	add_child(search)
	var ideas := []
	for i in IDEAS:
		ideas.append([i[0], find.bind(i[1]), "audio-lines"])
	add_child(UI.strip(ideas))
	add_child(results)
	add_child(saved)
	_fill_saved()

func _row(list: VBoxContainer, title: String, cb: Callable, icon_name: String) -> void:
	var b := UI.button(title.left(34), cb, UI.CARD, icon_name)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(b)

func _clear(list: VBoxContainer) -> void:
	for c in list.get_children():
		c.queue_free()

func _fill_saved() -> void:
	_clear(saved)
	var index := _index()
	if index.is_empty():
		return
	saved.add_child(UI.label("المحمّلة (دون إنترنت)", 19, UI.MUTED))
	for file in index:
		_row(saved, index[file], _use.bind(DIR + "/" + file, index[file]), "check")

func _index() -> Dictionary:
	var f := FileAccess.open(DIR + "/index.json", FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text()) if f else null
	return data if data is Dictionary else {}

func _request(url: String, to_file := "") -> Array:
	var h := HTTPRequest.new()
	h.timeout = 90.0
	h.max_redirects = 8
	h.body_size_limit = 30 * 1024 * 1024
	h.download_file = to_file
	add_child(h)
	if h.request(url, HEADERS) != OK:
		h.queue_free()
		return []
	var r: Array = await h.request_completed
	h.queue_free()
	return r if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else []

func find(query: String) -> void:
	if _busy or query.strip_edges() == "":
		return
	_busy = true
	_clear(results)
	results.add_child(UI.label("نبحث…", 19, UI.MUTED))
	var r: Array = await _request(API + query.uri_encode())
	_busy = false
	_clear(results)
	if r.is_empty():
		results.add_child(UI.label("تعذّر الاتصال. المحمّلة تعمل دون إنترنت", 19, UI.MUTED))
		return
	show_results(JSON.parse_string(r[3].get_string_from_utf8()))

func show_results(data) -> void:
	var list: Array = data.get("results", []) if data is Dictionary else []
	if list.is_empty():
		results.add_child(UI.label("لا نتائج، جرّب كلمة أخرى", 19, UI.MUTED))
	for item in list:
		var ms = item.get("duration")
		var title := str(item.get("title", "music"))
		if ms != null:
			title = "%s · %d ث" % [title.left(26), int(float(ms) / 1000.0)]
		_row(results, title, _download.bind(str(item.get("url", "")), title), "cloud-download")

func _download(url: String, title: String) -> void:
	if _busy or url == "":
		return
	_busy = true
	DirAccess.make_dir_recursive_absolute(DIR)
	UI.toast("نحمّل المقطع…")
	var base := "%s/%d" % [DIR, url.hash()]
	var raw := base + ".part"
	var r: Array = await _request(url, raw)
	if r.is_empty():
		DirAccess.remove_absolute(raw)
		_busy = false
		UI.toast("تعذّر التحميل")
		return
	# التصدير يحتاج AAC، فنحوّل الملف مرة واحدة
	var out := base + ".m4a"
	var ok := false
	if Media.can("audioToAac") and Media.plugin.audioToAac(ProjectSettings.globalize_path(raw), ProjectSettings.globalize_path(out)):
		ok = (await Speech.wait())[0]
	DirAccess.remove_absolute(raw)
	_busy = false
	if not ok:
		DirAccess.remove_absolute(out)
		UI.toast("تعذّر تجهيز المقطع، جرّب غيره")
		return
	var index := _index()
	index[out.get_file()] = title
	FileAccess.open(DIR + "/index.json", FileAccess.WRITE).store_string(JSON.stringify(index))
	_fill_saved()
	_use(out, title)

func _use(path: String, title: String) -> void:
	editor._set_music(ProjectSettings.globalize_path(path))
	UI.toast("أضيفت: " + title)
