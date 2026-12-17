extends Control
## خط زمني بصور مصغرة. المؤشر ثابت في المنتصف والمحتوى يتحرك تحته

signal scrubbed(t: float)
signal add_pressed
signal drag_started

const PPS := 64.0
const RULER := 28.0
const CLIP_H := 84.0
const TILE_W := 96.0
const PREVIEW_FPS := 5.0

var clips: Array = []
var current := -1
var scroll := ScrollContainer.new()
var track: Control
var needle: Control
var plus: Button
var _internal := false
var _cache := {}
var _pad := 360.0
var _down := 0.0
var _acc := 0.0

class Track extends Control:
	var tl
	func _draw() -> void:
		tl.draw_track(self)
	func _gui_input(e: InputEvent) -> void:
		tl.track_input(e)

class Needle extends Control:
	func _draw() -> void:
		var x := size.x / 2.0
		draw_line(Vector2(x, 10), Vector2(x, size.y), UI.GOLD, 3.0, true)
		draw_circle(Vector2(x, 8), 8.0, UI.GOLD)

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	custom_minimum_size.y = RULER + CLIP_H + 10
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	track = Track.new()
	track.tl = self
	scroll.add_child(track)
	plus = UI.button("", func(): add_pressed.emit(), UI.ACCENT, "plus")
	plus.size = Vector2(84, CLIP_H)
	track.add_child(plus)
	needle = Needle.new()
	needle.set_anchors_preset(Control.PRESET_FULL_RECT)
	needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(needle)
	scroll.get_h_scroll_bar().value_changed.connect(_on_scroll)
	scroll.scroll_started.connect(func(): drag_started.emit())

func total_length() -> float:
	var s := 0.0
	for c in clips:
		s += (c["out"] - c["in"]) / c["speed"]
	return s

func refresh() -> void:
	_pad = maxf((size.x if size.x > 100.0 else get_viewport_rect().size.x) / 2.0, 150.0)
	var total := total_length()
	track.custom_minimum_size = Vector2(_pad * 2.0 + total * PPS + 130.0, RULER + CLIP_H)
	plus.position = Vector2(_pad + total * PPS + 18.0, RULER)
	track.queue_redraw()

func mark(t: float) -> void:
	var acc := 0.0
	current = clips.size() - 1
	for i in clips.size():
		acc += (clips[i]["out"] - clips[i]["in"]) / clips[i]["speed"]
		if t < acc:
			current = i
			break
	track.queue_redraw()

func set_time(t: float) -> void:
	_internal = true
	scroll.scroll_horizontal = int(t * PPS)
	_internal = false
	mark(t)

func _on_scroll(v: float) -> void:
	track.queue_redraw()
	if _internal:
		return
	var t := clampf(v / PPS, 0.0, total_length())
	mark(t)
	scrubbed.emit(t)

func track_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_acc = 0.0
		elif _acc < 14.0:
			_tap(e.position.x)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_acc += absf(e.relative.x)
		if not DisplayServer.is_touchscreen_available() and _acc > 14.0:
			drag_started.emit()
			scroll.scroll_horizontal -= int(e.relative.x)

func _tap(x: float) -> void:
	var start := 0.0
	for c in clips:
		var l: float = (c["out"] - c["in"]) / c["speed"]
		if x >= _pad + start * PPS and x <= _pad + (start + l) * PPS:
			set_time(start + 0.01)
			scrubbed.emit(start + 0.01)
			return
		start += l

func _thumb(cl: Dictionary, src: float) -> Texture2D:
	var frames: Array = cl["frames"]
	var f: String = frames[clampi(int(src * PREVIEW_FPS), 0, frames.size() - 1)]
	if not _cache.has(f):
		var img := Image.load_from_file(f)
		if img == null:
			return null
		if _cache.size() > 300:
			_cache.clear()
		img.resize(160, maxi(1, int(160.0 * img.get_height() / img.get_width())), Image.INTERPOLATE_BILINEAR)
		_cache[f] = ImageTexture.create_from_image(img)
	return _cache[f]

func draw_track(c: Control) -> void:
	var vis_l := scroll.scroll_horizontal - 150.0
	var vis_r := vis_l + size.x + 300.0
	var total := total_length()
	for s in range(0, int(ceil(total)) + 1):
		var x := _pad + s * PPS
		if x < vis_l or x > vis_r:
			continue
		var big := s % 5 == 0
		c.draw_line(Vector2(x, RULER - (14.0 if big else 8.0)), Vector2(x, RULER - 4.0), Color(UI.MUTED, 0.8), 2.0)
		if big:
			c.draw_string(UI.font, Vector2(x + 6, RULER - 8), "%02d:%02d" % [s / 60, s % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.MUTED)
	var start := 0.0
	for i in clips.size():
		var cl: Dictionary = clips[i]
		var len: float = (cl["out"] - cl["in"]) / cl["speed"]
		var x0 := _pad + start * PPS
		var w := len * PPS
		start += len
		if x0 + w < vis_l or x0 > vis_r:
			continue
		c.draw_rect(Rect2(x0, RULER, w, CLIP_H), UI.CARD2)
		var k0 := maxi(0, int((vis_l - x0) / TILE_W))
		var k1 := mini(int(ceil(w / TILE_W)), int((vis_r - x0) / TILE_W) + 1)
		for k in range(k0, k1):
			var tw := minf(TILE_W, w - k * TILE_W)
			var src: float = cl["in"] + ((k * TILE_W + TILE_W / 2.0) / PPS) * cl["speed"]
			if cl.get("reverse", false):
				src = cl["out"] - (src - cl["in"])
			var tex := _thumb(cl, src)
			if tex == null:
				continue
			var tex_w := float(tex.get_width())
			var tex_h := float(tex.get_height())
			var aspect := TILE_W / CLIP_H
			var region: Rect2
			if tex_w / tex_h >= aspect:
				var rw := tex_h * aspect
				region = Rect2((tex_w - rw) / 2.0, 0.0, rw * tw / TILE_W, tex_h)
			else:
				var rh := tex_w / aspect
				region = Rect2(0.0, (tex_h - rh) / 2.0, tex_w * tw / TILE_W, rh)
			c.draw_texture_rect_region(tex, Rect2(x0 + k * TILE_W, RULER, tw, CLIP_H), region)
		var sel := i == current
		c.draw_rect(Rect2(x0, RULER, w, CLIP_H), UI.GOLD if sel else Color(UI.GOLD, 0.35), false, 4.0 if sel else 1.5)
