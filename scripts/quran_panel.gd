extends VBoxContainer
## أدوات القرآن: القارئ والسورة والآيات والخط، وتُوضع الآيات نصاً وصوتاً على الفيديو.
## النص من alquran.cloud (الرسم العثماني) والتلاوة من everyayah.com، ويُحفظان على الجهاز بعد أول استخدام.

const SURAHS := ["الفاتحة", "البقرة", "آل عمران", "النساء", "المائدة", "الأنعام", "الأعراف", "الأنفال", "التوبة", "يونس",
	"هود", "يوسف", "الرعد", "إبراهيم", "الحجر", "النحل", "الإسراء", "الكهف", "مريم", "طه", "الأنبياء", "الحج", "المؤمنون",
	"النور", "الفرقان", "الشعراء", "النمل", "القصص", "العنكبوت", "الروم", "لقمان", "السجدة", "الأحزاب", "سبأ", "فاطر", "يس",
	"الصافات", "ص", "الزمر", "غافر", "فصلت", "الشورى", "الزخرف", "الدخان", "الجاثية", "الأحقاف", "محمد", "الفتح", "الحجرات",
	"ق", "الذاريات", "الطور", "النجم", "القمر", "الرحمن", "الواقعة", "الحديد", "المجادلة", "الحشر", "الممتحنة", "الصف",
	"الجمعة", "المنافقون", "التغابن", "الطلاق", "التحريم", "الملك", "القلم", "الحاقة", "المعارج", "نوح", "الجن", "المزمل",
	"المدثر", "القيامة", "الإنسان", "المرسلات", "النبأ", "النازعات", "عبس", "التكوير", "الانفطار", "المطففين", "الانشقاق",
	"البروج", "الطارق", "الأعلى", "الغاشية", "الفجر", "البلد", "الشمس", "الليل", "الضحى", "الشرح", "التين", "العلق", "القدر",
	"البينة", "الزلزلة", "العاديات", "القارعة", "التكاثر", "العصر", "الهمزة", "الفيل", "قريش", "الماعون", "الكوثر",
	"الكافرون", "النصر", "المسد", "الإخلاص", "الفلق", "الناس"]
const COUNTS := [7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135, 112, 78, 118,
	64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62,
	55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36,
	25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6]
## [الاسم، مجلد everyayah]. تُصفّى عند الاتصال بحسب القائمة الحية
const RECITERS := [
	["مشاري العفاسي", "Alafasy_128kbps"], ["عبد الباسط (مرتل)", "Abdul_Basit_Murattal_192kbps"],
	["عبد الباسط (مجوّد)", "Abdul_Basit_Mujawwad_128kbps"], ["عبد الرحمن السديس", "Abdurrahmaan_As-Sudais_192kbps"],
	["سعود الشريم", "Saood_ash-Shuraym_128kbps"], ["ماهر المعيقلي", "Maher_AlMuaiqly_128kbps"],
	["المنشاوي (مرتل)", "Minshawy_Murattal_128kbps"], ["المنشاوي (مجوّد)", "Minshawy_Mujawwad_192kbps"],
	["محمود الحصري", "Husary_128kbps"], ["علي الحذيفي", "Hudhaify_128kbps"], ["سعد الغامدي", "Ghamadi_40kbps"],
	["أبو بكر الشاطري", "Abu_Bakr_Ash-Shaatree_128kbps"], ["أحمد العجمي", "Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaatv"],
	["ناصر القطامي", "Nasser_Alqatami_128kbps"], ["ياسر الدوسري", "Yasser_Ad-Dussary_128kbps"],
	["هاني الرفاعي", "Hani_Rifai_192kbps"], ["عبد الله بصفر", "Abdullah_Basfar_192kbps"], ["محمد أيوب", "Muhammad_Ayyoub_128kbps"]]
## خطوط مضمّنة، وخطوط تُحمَّل مرة واحدة: [الاسم، المفتاح، الملف، الروابط]
const FONTS := [
	["ديواني", "deco_aref", "", []], ["كوفي", "deco_reem", "", []], ["رقعة", "deco_rakkas", "", []],
	["أميري قرآن", "quran_amiri", "AmiriQuran-Regular.ttf",
		["https://github.com/google/fonts/raw/main/ofl/amiriquran/AmiriQuran-Regular.ttf",
		"https://raw.githubusercontent.com/google/fonts/main/ofl/amiriquran/AmiriQuran-Regular.ttf"]],
	["شهرزاد", "quran_schz", "ScheherazadeNew-Regular.ttf",
		["https://github.com/google/fonts/raw/main/ofl/scheherazadenew/ScheherazadeNew-Regular.ttf",
		"https://raw.githubusercontent.com/google/fonts/main/ofl/scheherazadenew/ScheherazadeNew-Regular.ttf"]]]
const DIR := "user://quran"
const HEADERS := ["User-Agent: Miqass/1.2 (+https://github.com/kiza57945-sys/miqass)"]
const GAP := 0.3

var editor: Control
var reciters: Array = RECITERS.duplicate()
var reciter := 0
var surah := 1
var from_ayah := 1
var to_ayah := 7
var font_key := "deco_aref"
var color := Color.WHITE
var dim := 0.25
var vol := 1.0
var bismillah := true
var numbers := false
var mute_bg := true
var _busy := false
var _surah_label: Label
var _from: HSlider
var _to: HSlider
var _reciter_box: HBoxContainer
var _font_box: HBoxContainer

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	add_theme_constant_override("separation", 8)
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		var saved := str(cfg.get_value("quran", "reciter", ""))
		for i in reciters.size():
			if reciters[i][1] == saved:
				reciter = i
	add_child(UI.label("القرآن الكريم · النص والتلاوة على الفيديو", 20, UI.GOLD))
	add_child(UI.label("القارئ", 20, UI.MUTED))
	var rs := UI.strip([])
	_reciter_box = rs.get_child(0)
	add_child(rs)
	_fill_reciters()
	add_child(UI.label("السورة والآيات", 20, UI.MUTED))
	_surah_label = UI.label("", 26, UI.TEXT)
	add_child(_surah_label)
	var s := UI.slider("السورة", 1, 114, surah, _set_surah)
	s.get_child(1).step = 1
	add_child(s)
	var f := UI.slider("من آية", 1, COUNTS[0], 1, func(v): _set_range(int(v), to_ayah))
	_from = f.get_child(1)
	_from.step = 1
	add_child(f)
	var t := UI.slider("إلى آية", 1, COUNTS[0], COUNTS[0], func(v): _set_range(from_ayah, int(v)))
	_to = t.get_child(1)
	_to.step = 1
	add_child(t)
	_refresh_label()
	for o in [["بسملة قبل أول آية", "bismillah"], ["رقم الآية ﴿١﴾", "numbers"], ["كتم صوت الخلفية", "mute_bg"]]:
		var c := CheckButton.new()
		c.text = o[0]
		c.button_pressed = get(o[1])
		c.toggled.connect(func(on): set(o[1], on))
		add_child(c)
	add_child(UI.label("الخط", 20, UI.MUTED))
	var fs := UI.strip([])
	_font_box = fs.get_child(0)
	add_child(fs)
	_fill_fonts()
	add_child(UI.label("لون الآيات", 20, UI.MUTED))
	add_child(UI.swatches(func(c): color = c))
	add_child(UI.slider("تعتيم الخلفية", 0.0, 0.6, dim, func(v): dim = v))
	add_child(UI.slider("صوت التلاوة", 0.0, 2.0, vol, func(v): vol = v; editor.quran_vol = v))
	add_child(UI.label("الخلفية", 20, UI.MUTED))
	add_child(UI.strip([["صورة من المكتبة", func(): editor.main.open_library(editor._import_image), "library-big"],
		["صورة من المعرض", func(): Media.pick("image", editor._import_image), "image"],
		["فيديو من المعرض", func(): Media.pick("video", editor._import), "film"]]))
	var go := UI.button("أضف الآيات والتلاوة", _build, UI.ACCENT, "book-open")
	go.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(go)
	add_child(UI.strip([["إزالة التلاوة", func(): editor.quran_clear(); UI.toast("أُزيلت الآيات والتلاوة"), "trash"]]))
	var hint := UI.label("أول مرة تحتاج إنترنت لتنزيل النص والتلاوة، وبعدها تعمل بلا اتصال", 17, UI.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(hint)
	_sync_reciters()

func _chips(box: HBoxContainer, items: Array, selected: int, cb: Callable) -> void:
	for c in box.get_children():
		c.queue_free()
	for i in items.size():
		var on := i == selected
		var b := UI.button(items[i], cb.bind(i), UI.ACCENT if on else UI.CARD)
		b.custom_minimum_size.x = 170
		box.add_child(b)

func _fill_reciters() -> void:
	var names := []
	for r in reciters:
		names.append(r[0])
	_chips(_reciter_box, names, reciter, func(i):
		reciter = i
		var cfg := ConfigFile.new()
		cfg.load("user://settings.cfg")
		cfg.set_value("quran", "reciter", reciters[i][1])
		cfg.save("user://settings.cfg")
		_fill_reciters())

func _font_ready(f: Array) -> bool:
	return f[2] == "" or UI.fonts.has(f[1])

func _fill_fonts() -> void:
	var names := []
	var selected := 0
	for i in FONTS.size():
		var f: Array = FONTS[i]
		names.append(f[0] if _font_ready(f) else "⬇ " + f[0])
		if f[1] == font_key:
			selected = i
	_chips(_font_box, names, selected, _pick_font)

func _pick_font(i: int) -> void:
	var f: Array = FONTS[i]
	if not _font_ready(f):
		await _download_font(f)
		if not _font_ready(f):
			return
	font_key = f[1]
	_fill_fonts()

func _download_font(f: Array) -> void:
	UI.toast("نحمّل الخط…")
	DirAccess.make_dir_recursive_absolute("user://fonts")
	var file: String = "user://fonts/" + f[2]
	for url in f[3]:
		var r: Array = await _request(url, file)
		if not r.is_empty() and FileAccess.get_file_as_bytes(file).size() > 50000 and UI.add_font(f[1], file):
			_fill_fonts()
			UI.toast("تم تحميل الخط ✓")
			return
		DirAccess.remove_absolute(file)
	UI.toast("تعذّر تحميل الخط، تحقق من الاتصال")

# ───────────── الاختيار ─────────────

func _set_surah(v: float) -> void:
	surah = int(v)
	var n: int = COUNTS[surah - 1]
	_from.max_value = n
	_to.max_value = n
	_from.set_value_no_signal(1)
	_to.set_value_no_signal(mini(n, 7))
	from_ayah = 1
	to_ayah = mini(n, 7)
	_refresh_label()

func _set_range(a: int, b: int) -> void:
	from_ayah = a
	to_ayah = maxi(a, b)
	if to_ayah != int(_to.value):
		_to.set_value_no_signal(to_ayah)
	_refresh_label()

func _refresh_label() -> void:
	_surah_label.text = "سورة %s · الآيات %d – %d من %d" % [SURAHS[surah - 1], from_ayah, to_ayah, COUNTS[surah - 1]]

## القائمة الحية من everyayah: نحذف ما لا وجود له ونضيف قراءات أخرى
func _sync_reciters() -> void:
	var r: Array = await _request("https://everyayah.com/data/recitations.js")
	if r.is_empty():
		return
	var data = JSON.parse_string(r[3].get_string_from_utf8())
	if not (data is Dictionary):
		return
	var live := {}
	for k in data:
		if data[k] is Dictionary and data[k].has("subfolder"):
			live[str(data[k]["subfolder"])] = str(data[k].get("name", ""))
	if live.is_empty():
		return
	var chosen: String = reciters[reciter][1]
	var out := []
	for x in RECITERS:
		if live.has(x[1]):
			out.append(x)
			live.erase(x[1])
	for folder in live:
		out.append([live[folder], folder])
	reciters = out
	reciter = 0
	for i in out.size():
		if out[i][1] == chosen:
			reciter = i
	_fill_reciters()

# ───────────── الشبكة ─────────────

func _request(url: String, to_file := "") -> Array:
	var h := HTTPRequest.new()
	h.timeout = 60.0
	h.max_redirects = 8
	h.body_size_limit = 40 * 1024 * 1024
	h.download_file = to_file
	add_child(h)
	if h.request(url, HEADERS) != OK:
		h.queue_free()
		return []
	var r: Array = await h.request_completed
	h.queue_free()
	return r if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else []

static func digits(n: int) -> String:
	var out := ""
	for ch in str(n):
		out += char(0x0660 + int(ch))
	return out

static func _plain(s: String) -> String:
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if not ((c >= 0x064B and c <= 0x065F) or c == 0x0670 or c == 0x0640):
			out += ch
	return out

## نص السورة كاملاً، من الذاكرة أو الإنترنت. كل عنصر آية بلا بسملة
func texts(n: int) -> Array:
	var file := "%s/text_%d.json" % [DIR, n]
	var cached = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	if cached is Array and cached.size() == COUNTS[n - 1]:
		return cached
	var r: Array = await _request("https://api.alquran.cloud/v1/surah/%d/quran-uthmani" % n)
	if r.is_empty():
		return []
	var data = JSON.parse_string(r[3].get_string_from_utf8())
	if not (data is Dictionary) or not data.has("data"):
		return []
	var out := []
	for a in data["data"]["ayahs"]:
		var t := str(a["text"])
		if a["numberInSurah"] == 1 and n != 1 and n != 9:
			# الواجهة تضع البسملة في أول آية: نحذف الكلمات الأربع الأولى
			var words := t.split(" ", false)
			if words.size() > 4 and _plain(words[0]) == "بسم":
				t = " ".join(words.slice(4))
		out.append(t)
	if out.size() != COUNTS[n - 1]:
		return []
	FileAccess.open(file, FileAccess.WRITE).store_string(JSON.stringify(out))
	return out

func audio(folder: String, n: int, a: int) -> String:
	var dir := "%s/%s" % [DIR, folder]
	DirAccess.make_dir_recursive_absolute(dir)
	var name := "%03d%03d.mp3" % [n, a]
	var file := "%s/%s" % [dir, name]
	if FileAccess.file_exists(file) and FileAccess.get_file_as_bytes(file).size() > 2000:
		return ProjectSettings.globalize_path(file)
	var r: Array = await _request("https://everyayah.com/data/%s/%s" % [folder, name], file)
	if r.is_empty() or FileAccess.get_file_as_bytes(file).size() < 2000:
		DirAccess.remove_absolute(file)
		return ""
	return ProjectSettings.globalize_path(file)

func _build() -> void:
	if _busy or editor.busy:
		return
	_busy = true
	var ld := UI.loading("نجهّز الآيات", true)
	var lines := await _gather(ld)
	ld.queue_free()
	_busy = false
	if lines.is_empty():
		return
	editor.quran_place(lines, {"font": font_key, "color": color, "dim": dim, "vol": vol,
		"numbers": numbers, "mute": mute_bg})

## يعيد [{text, path, dur}] أو فارغاً عند الفشل أو الإلغاء
func _gather(ld) -> Array:
	var folder: String = reciters[reciter][1]
	var all: Array = await texts(surah)
	if all.is_empty():
		UI.toast("تعذّر تحميل النص، تحقق من الاتصال")
		return []
	var jobs := []
	if bismillah and surah != 1 and surah != 9 and from_ayah == 1:
		var fatiha: Array = await texts(1) # البسملة هي الآية الأولى من الفاتحة
		jobs.append([1, 1, fatiha[0] if not fatiha.is_empty() else "بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ", true])
	for a in range(from_ayah, to_ayah + 1):
		jobs.append([surah, a, all[a - 1], false])
	var lines := []
	for i in jobs.size():
		var j: Array = jobs[i]
		ld.set_progress(float(i) / jobs.size(), "آية %d من %d" % [i + 1, jobs.size()])
		var file: String = await audio(folder, j[0], j[1])
		if ld.cancelled:
			return []
		if file == "":
			UI.toast("تعذّر تحميل التلاوة. جرّب قارئاً آخر أو تحقق من الاتصال")
			return []
		var meta = JSON.parse_string(Media.plugin.probe(file))
		var ms := float(meta.get("duration", 0)) if meta is Dictionary else 0.0
		if ms <= 0.0:
			UI.toast("تعذّر قراءة ملف التلاوة")
			return []
		var text: String = j[2]
		if numbers and not j[3]:
			text += " \uFD3F%s\uFD3E" % digits(j[1])
		lines.append({"text": text, "path": file, "dur": ms / 1000.0})
	return lines
