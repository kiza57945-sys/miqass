extends Node
## تحويل الكلام إلى نص وترجمته على الجهاز. النماذج تُحمَّل مرة واحدة ثم تعمل بلا إنترنت

const BASE := "https://alphacephei.com/vosk/models/"
const MODELS := {
	"ar": {"name": "العربية", "model": "vosk-model-ar-mgb2-0.4", "mb": 318},
	"en": {"name": "English", "model": "vosk-model-small-en-us-0.15", "mb": 40},
	"fr": {"name": "Français", "model": "vosk-model-small-fr-0.22", "mb": 41},
	"es": {"name": "Español", "model": "vosk-model-small-es-0.42", "mb": 39},
	"tr": {"name": "Türkçe", "model": "vosk-model-small-tr-0.3", "mb": 35},
}

signal changed

var busy := "" # رمز اللغة الجاري تحميلها
var progress := 0.0
var _http: HTTPRequest

func dir(lang: String) -> String:
	return "user://speech/" + lang

func has(lang: String) -> bool:
	return DirAccess.dir_exists_absolute(dir(lang))

func supported() -> bool:
	return Media.can("speechTranscribe")

## ينتظر انتهاء عملية الإضافة. يعيد [نجحت، النتيجة]
func wait(on_progress := Callable()) -> Array:
	while true:
		await get_tree().create_timer(0.15).timeout
		var s: Dictionary = JSON.parse_string(Media.plugin.speechStatus())
		if on_progress.is_valid():
			on_progress.call(float(s.progress))
		if s.state != "run":
			return [s.state == "done", s.result]
	return [false, ""]

func download(lang: String) -> void:
	if busy != "":
		UI.toast("هناك تحميل جارٍ")
		return
	busy = lang
	progress = 0.0
	DirAccess.make_dir_recursive_absolute("user://speech")
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.download_chunk_size = 262144
	_http.download_file = dir(lang) + ".zip"
	add_child(_http)
	_http.request_completed.connect(_downloaded.bind(lang))
	if _http.request(BASE + MODELS[lang]["model"] + ".zip") != OK:
		_finish("تعذّر بدء التحميل")
	changed.emit()

func _process(_d: float) -> void:
	if busy != "" and _http:
		var total := _http.get_body_size()
		if total > 0:
			progress = 0.9 * _http.get_downloaded_bytes() / total

func _downloaded(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, lang: String) -> void:
	_http.queue_free()
	_http = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(dir(lang) + ".zip")
		_finish("تعذّر التحميل (%d / %d)" % [result, code])
		return
	Media.plugin.speechUnzip(ProjectSettings.globalize_path(dir(lang) + ".zip"), ProjectSettings.globalize_path(dir(lang)))
	var r: Array = await wait(func(p): progress = 0.9 + 0.1 * p)
	_finish("جاهزة: " + MODELS[lang]["name"] if r[0] else "تعذّر فك الملف: " + str(r[1]))

func _finish(message: String) -> void:
	if _http:
		_http.queue_free()
		_http = null
	busy = ""
	UI.toast(message)
	changed.emit()

## يحمّل كل ما يلزم ليعمل التطبيق بعدها دون إنترنت
func offline_pack(lang: String, target: String) -> void:
	if not supported():
		UI.toast("هذه الميزة تعمل على أندرويد")
		return
	if busy != "" or AI.is_downloading():
		UI.toast("هناك تحميل جارٍ")
		return
	DisplayServer.screen_set_keep_on(true)
	if not AI.has("bg"):
		UI.toast("١. نموذج حذف الخلفية")
		AI.download("bg")
		await AI.finished
	if not has(lang):
		UI.toast("٢. نموذج الكلام")
		download(lang)
		while busy != "":
			await changed
	var ok := has(lang) and AI.has("bg")
	if target != lang:
		UI.toast("٣. نموذج الترجمة")
		if Media.plugin.speechTranslate(lang, target, "[]"):
			var r: Array = await wait()
			ok = ok and r[0]
		else:
			ok = false
	DisplayServer.screen_set_keep_on(false)
	UI.toast("جاهز للعمل دون إنترنت ✓" if ok else "لم يكتمل التحميل، أعد المحاولة")

## يجمع الكلمات في أسطر قصيرة
static func group(path: String, words: Array) -> Array:
	var lines := []
	var cur := []
	for w in words:
		if not cur.is_empty() and (cur.size() >= 6 or float(w.start) - float(cur.back().end) > 0.7):
			lines.append(_line(path, cur))
			cur = []
		cur.append(w)
	if not cur.is_empty():
		lines.append(_line(path, cur))
	return lines

static func _line(path: String, words: Array) -> Dictionary:
	var texts := PackedStringArray()
	var starts := []
	for w in words:
		texts.append(w.word)
		starts.append(float(w.start))
	return {"path": path, "start": float(words.front().start), "end": float(words.back().end),
		"text": " ".join(texts), "starts": starts, "tr": ""}
