extends Control
## شاشة البداية (مقص يتحرك أثناء تحميل الملفات فعلاً) ثم التنقل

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
	var t := Time.get_ticks_msec() / 1000.0
	UI.backdrop(self, size, t)
	if not booting:
		return
	var cx := size.x / 2.0
	draw_texture_rect(UI.icon("crown"), Rect2(cx - 62, size.y * 0.14, 124, 124), false, UI.GOLD)
	draw_string(UI.fonts["deco_cinzel"], Vector2(0, size.y * 0.35), "Miqass", HORIZONTAL_ALIGNMENT_CENTER, size.x, 104, UI.GOLD)
	draw_string(UI.font, Vector2(0, size.y * 0.35 + 56), "Edit  ·  Create  ·  Inspire", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, UI.TEXT)
	draw_string(UI.font, Vector2(0, size.y * 0.35 + 106), "أطلق إبداعك بلا حدود", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, UI.GOLD_LIGHT)
	var c := Vector2(cx, size.y * 0.62)
	UI.draw_scissors(self, c, t, shown)
	draw_string(UI.font, Vector2(0, c.y + 130), "Loading…  %d%%" % int(shown * 100), HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, UI.TEXT)
	var items := [["wand-sparkles", "Effects"], ["type", "Text"], ["upload", "Export"]]
	for i in items.size():
		var x := size.x * (0.2 + 0.3 * i)
		draw_texture_rect(UI.icon(items[i][0]), Rect2(x - 20, size.y * 0.86, 40, 40), false, UI.GOLD)
		draw_string(UI.font, Vector2(x - 80, size.y * 0.86 + 74), items[i][1], HORIZONTAL_ALIGNMENT_CENTER, 160, 22, UI.MUTED)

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

func open_editor(kind: String, path: String, tab := "") -> void:
	var file := "photo_editor" if kind == "photo" else "video_editor"
	var e: Control = load("res://scripts/%s.gd" % file).new()
	e.main = self
	e.source = path
	e.start_tab = tab
	show_screen(e)
