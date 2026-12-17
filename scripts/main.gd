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
var library: Control
const Library := preload("res://scripts/library.gd")
var pending_trend := {}
var pending_template := {} # قالب اختير من صفحة القوالب

func _ready() -> void:
	theme = UI.theme
	get_tree().quit_on_go_back = false
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	# المقص يتحرك لحظة ثم تظهر الرئيسية
	await get_tree().create_timer(1.4).timeout
	booting = false
	go_home()

func _process(_delta: float) -> void:
	if booting:
		queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and screen and screen.has_method("_leave"):
		screen.save_project() # حتى لا يضيع العمل إن أغلق النظام التطبيق

## زر الرجوع في الهاتف: من المحرر إلى الرئيسية مع الحفظ، ومن الرئيسية يخرج
func _back() -> void:
	if booting or screen == null:
		return
	if is_instance_valid(library) and not library.is_queued_for_deletion():
		library.close()
		return
	if not screen.has_method("_leave"):
		get_tree().quit()
	elif not (screen.get("busy") == true or screen.get("_busy") == true):
		screen._leave()

func _draw() -> void:
	UI.backdrop(self, size)
	if booting:
		UI.draw_scissors(self, size / 2.0, 210.0)

func show_screen(node: Control) -> void:
	if screen:
		screen.queue_free()
	screen = node
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(node)
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, 0.3)

## تفتح فوق الشاشة الحالية حتى لا يضيع ما في المحرر
func open_library(on_pick: Callable) -> void:
	library = Library.new()
	library.on_pick = on_pick
	library.set_anchors_preset(Control.PRESET_FULL_RECT)
	var under := screen
	under.hide()
	library.closed = func():
		if is_instance_valid(under):
			under.show()
	add_child(library)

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
