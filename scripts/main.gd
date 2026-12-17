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
var pending_trend := {}
var pending_template := {} # قالب اختير من صفحة القوالب

func _ready() -> void:
	theme = UI.theme
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	# المقص يتحرك لحظة ثم تظهر الرئيسية
	await get_tree().create_timer(1.4).timeout
	booting = false
	go_home()

func _process(_delta: float) -> void:
	if booting:
		queue_redraw()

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
