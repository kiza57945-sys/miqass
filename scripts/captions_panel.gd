extends VBoxContainer
## قسم «النص الآلي» في محرر الفيديو

const CaptionView := preload("res://scripts/caption_view.gd")
const TARGETS := {"ar": "العربية", "en": "English", "fr": "Français", "es": "Español", "tr": "Türkçe", "de": "Deutsch"}

var editor: Control
var speech_lang := "ar"
var target := "en"
var bar: ProgressBar

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	Speech.changed.connect(_fill)
	_fill()

func _chips(options: Dictionary, chosen: String, pick: Callable) -> ScrollContainer:
	var list := []
	for code in options:
		var label: String = options[code]
		list.append([label, pick.bind(code), "check" if code == chosen else "languages"])
	return UI.strip(list)

func _fill() -> void:
	for c in get_children():
		c.queue_free()
	bar = null
	var names := {}
	for code in Speech.MODELS:
		names[code] = Speech.MODELS[code]["name"]
	add_child(UI.label("لغة الكلام في الفيديو", 20, UI.MUTED))
	add_child(_chips(names, speech_lang, func(c): speech_lang = c; _fill()))
	if Speech.busy != "":
		add_child(UI.label("يحمَّل نموذج %s…" % Speech.MODELS[Speech.busy]["name"], 20))
		bar = ProgressBar.new()
		bar.max_value = 1.0
		bar.custom_minimum_size.y = 24
		add_child(bar)
	elif not Speech.has(speech_lang):
		add_child(UI.button("تحميل نموذج %s · %d MB" % [Speech.MODELS[speech_lang]["name"], Speech.MODELS[speech_lang]["mb"]],
			_download, UI.ACCENT, "cloud-download"))
	else:
		add_child(UI.button("حوّل الكلام إلى نص", func(): editor.make_captions(speech_lang), UI.ACCENT, "captions"))
	add_child(UI.label("الترجمة إلى", 20, UI.MUTED))
	add_child(_chips(TARGETS, target, func(c): target = c; _fill()))
	add_child(UI.strip([["ترجم", func(): editor.translate_captions(speech_lang, target), "languages"],
		["بدون ترجمة", editor.clear_translation, "ban"], ["حذف النص", editor.clear_captions, "trash"]]))
	add_child(UI.button("حمّل الكل للعمل دون إنترنت", func(): Speech.offline_pack(speech_lang, target), UI.CARD, "cloud-download"))
	add_child(UI.label("أول ترجمة للغة تحمّل نموذجها، ثم تعمل بلا إنترنت", 18, UI.MUTED))
	var styles := []
	for i in CaptionView.STYLES.size():
		styles.append([CaptionView.STYLES[i]["n"], editor.caption_style.bind(i), "type-outline"])
	add_child(UI.strip(styles))
	for cap in editor.captions:
		var edit := LineEdit.new()
		edit.text = cap.text
		edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
		edit.text_changed.connect(func(s): cap.text = s; editor.refresh_caption())
		add_child(edit)

func _download() -> void:
	if not Speech.supported():
		UI.toast("هذه الميزة تعمل على أندرويد")
		return
	Speech.download(speech_lang)

func refill() -> void:
	_fill()

func _process(_d: float) -> void:
	if bar:
		bar.value = Speech.progress
