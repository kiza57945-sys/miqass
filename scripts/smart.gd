extends RefCounted
## أدوات المونتاج الذكي: تقرأ إطارات المعاينة وتقيس الحركة فيها

const FPS := 5.0
const SIDE := 32

var _thumbs := {}

func _thumb(path: String) -> PackedByteArray:
	if not _thumbs.has(path):
		var img := Image.load_from_file(path)
		if img == null:
			_thumbs[path] = PackedByteArray()
		else:
			img.resize(SIDE, SIDE, Image.INTERPOLATE_BILINEAR)
			img.convert(Image.FORMAT_L8)
			_thumbs[path] = img.get_data()
	return _thumbs[path]

## الفرق بين إطارين من 0 إلى 1
func diff(a: String, b: String) -> float:
	var x := _thumb(a)
	var y := _thumb(b)
	if x.size() != y.size() or x.is_empty():
		return 1.0
	var sum := 0
	for i in x.size():
		sum += absi(x[i] - y[i])
	return sum / (255.0 * x.size())

## حركة كل إطار من إطارات المقطع (الفهرس صفر يقابل أول إطار في المجال)
func motion(c: Dictionary) -> Array:
	var f: Array = c["frames"]
	var first := clampi(int(c["in"] * FPS), 0, f.size() - 1)
	var last := clampi(int(ceil(c["out"] * FPS)) - 1, first, f.size() - 1)
	var out := []
	for i in range(first, last + 1):
		out.append(diff(f[maxi(i - 1, 0)], f[i]) if i > 0 else 0.0)
	return out

## أنشط نافذة طولها length ثانية داخل المقطع: [بداية المصدر، درجة الحركة]
func best_window(c: Dictionary, length: float) -> Array:
	var m := motion(c)
	var span: float = c["out"] - c["in"]
	var n := mini(maxi(1, int(round(length * FPS))), m.size())
	var best := -1.0
	var at := 0
	for i in m.size() - n + 1:
		var s := 0.0
		for j in n:
			s += m[i + j]
		if s / n > best:
			best = s / n
			at = i
	return [c["in"] + clampf(at / FPS, 0.0, maxf(0.0, span - length)), best]

## مركز الحركة داخل الصورة [س، ص] من 0 إلى 1
func focus(c: Dictionary, from: float, to: float) -> Array:
	var f: Array = c["frames"]
	var heat := PackedFloat32Array()
	heat.resize(SIDE * SIDE)
	for i in range(maxi(1, int(from * FPS)), mini(f.size(), int(ceil(to * FPS)))):
		var a := _thumb(f[i - 1])
		var b := _thumb(f[i])
		if a.size() != heat.size() or b.size() != heat.size():
			continue
		for p in heat.size():
			var d := absi(a[p] - b[p])
			if d > 18:
				heat[p] += d
	var sum := 0.0
	var at := Vector2.ZERO
	for p in heat.size():
		sum += heat[p]
		at += Vector2(p % SIDE + 0.5, p / SIDE + 0.5) * heat[p]
	if sum <= 0.0:
		return [0.5, 0.5]
	at /= sum * SIDE
	return [at.x, at.y]
