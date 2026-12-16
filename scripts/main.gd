extends Control
## شاشة البداية (الأيقونة أثناء تحميل الملفات) ثم التنقل

const SCRIPTS := [
	"res://scripts/home.gd", "res://scripts/stage.gd", "res://scripts/overlay.gd",
	"res://scripts/photo_editor.gd", "res://scripts/video_editor.gd", "res://scripts/timeline.gd",
	"res://shaders/media.gdshader",
]
var assets: Array = []
var progress := 0.0
var shown := 0.0
var booting := true
var screen: Control
var pending_template := {} # قالب اختير من صفحة القوالب

func _ready() -> void:
	theme = UI.theme
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	assets = SCRIPTS + UI.all_icon_paths()
	for p in assets:
		ResourceLoader.load_threaded_request(p)

func _process(delta: float) -> void:
	if not booting:
		return
	var done := 0.0
	for p in assets:
		var info := []
		var st := ResourceLoader.load_threaded_get_status(p, info)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			done += 1.0
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			done += info[0]
		else:
			booting = false
			UI.toast("تعذر تحميل: " + p)
			return
	progress = done / assets.size()
	shown = move_toward(shown, progress, delta * 0.9)
	queue_redraw()
	if shown >= 1.0:
		booting = false
		for p in assets:
			ResourceLoader.load_threaded_get(p)
		queue_redraw()
		go_home()

func _draw() -> void:
	UI.backdrop(self, size)
	if booting:
		UI.draw_splash(self, size)

func show_screen(node: Control) -> void:
	if screen:
		screen.queue_free()
	screen = node
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(node)
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, 0.3)

func go_home() -> void:
	var h: Control = load("res://scripts/home.gd").new()
	h.main = self
	show_screen(h)

func open_editor(kind: String, path: String, tab := "", project := "") -> void:
	var file := "photo_editor" if kind == "photo" else "video_editor"
	var e: Control = load("res://scripts/%s.gd" % file).new()
	e.main = self
	e.source = path
	e.start_tab = tab
	e.project_id = project
	show_screen(e)
