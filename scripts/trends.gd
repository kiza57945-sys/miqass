extends RefCounted
## قوالب جاهزة: حركة وألوان ومؤثر ونص وملصق معاً
## look: [سطوع، تباين، تشبع، دفء، أطراف]

const Decor := preload("res://scripts/decor.gd")
const LIST := [
	{"id": "velocity", "n": "سرعة وإيقاع", "motion": 5, "trans": 1, "fx": 3, "look": [0.0, 1.2, 1.25, 0.0, 0.2], "text": "VELOCITY", "style": "Boom"},
	{"id": "cinema", "n": "سينمائي", "motion": 1, "trans": 0, "fx": 0, "look": [-0.04, 1.15, 0.85, 0.25, 0.55], "bars": 0.11, "fade": true, "text": "CINEMA", "style": "Cinema"},
	{"id": "vlog", "n": "يومياتي", "motion": 3, "trans": 0, "fx": 0, "look": [0.06, 1.05, 1.2, 0.4, 0.0], "text": "يومياتي", "style": "ملصق", "cta": "follow", "progress": true},
	{"id": "retro", "n": "ريترو", "motion": 6, "trans": 0, "fx": 2, "look": [0.05, 0.9, 0.7, 0.55, 0.5], "text": "ذكريات", "style": "شريط", "frame": 3},
	{"id": "news", "n": "خبر عاجل", "motion": 1, "trans": 0, "fx": 0, "look": [0.0, 1.1, 1.0, 0.0, 0.0], "text": "عاجل", "style": "عاجل", "cta": "bell", "progress": true},
	{"id": "story", "n": "قصة تاريخية", "motion": 2, "trans": 0, "fx": 9, "look": [0.0, 1.1, 0.35, 0.6, 0.65], "fade": true, "text": "حكاية", "style": "ديواني"},
	{"id": "sport", "n": "أهداف", "motion": 7, "trans": 0, "fx": 10, "look": [0.02, 1.2, 1.35, 0.0, 0.25], "text": "هدف", "style": "رياضي", "countdown": true},
	{"id": "calm", "n": "هدوء", "motion": 1, "trans": 0, "fx": 11, "look": [0.08, 0.9, 0.95, 0.2, 0.15], "text": "لحظة هدوء", "style": "مخطوطة", "frame": 4, "cta": "like"},
]

static func apply(stage: Control, t: Dictionary) -> void:
	var keys := ["brightness", "contrast", "saturation", "warmth", "vignette"]
	for i in keys.size():
		stage.set_param(keys[i], t["look"][i])
	stage.set_param("fx", t["fx"])
	stage.set_param("bars", t.get("bars", 0.0))
	stage.decor.frame = t.get("frame", 0)
	stage.decor.progress = t.get("progress", false)
	stage.decor.fade = t.get("fade", false)
	stage.decor.countdown = t.get("countdown", false)
	var title: Node2D = stage.add_template({"t": t["text"], "d": t["style"], "a": 11, "y": 0.2})
	title.start = 0.0
	if t.has("cta"):
		var c: Node2D = stage.add_icon("cta:" + t["cta"])
		c.base_pos = Vector2(stage.vp.size.x * 0.5, stage.vp.size.y * 0.8)
		c.start = 0.0
	stage.set_time(stage.time)
