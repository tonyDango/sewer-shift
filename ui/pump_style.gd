extends RefCounted

# Cartoon ink kit for the pump station: hand-wobbled shapes, thick ink
# outlines, hard offset shadows and a marker swash for focus. Every page and
# every button draws through these helpers so the whole game shares one hand.

const FACE := preload("res://ui/type/MaokenAssortedSans.ttf")
const INK := Color("#081110")
const NIGHT := Color("#0b1211")
const SLATE := Color("#14302b")
const PANEL := Color("#163530f4")
const PANEL_DEEP := Color("#102722f4")
const IRON := Color("#28322e")
const LINE := Color("#4a554e")
const CREAM := Color("#f7eed6")
const BONE := Color("#ded3b6")
const DIM := Color("#a9b0a0")
const FAINT := Color("#6f7b72")
const BRASS := Color("#f3b84a")
const MARKER := Color("#f3b84ae8")
const RUST := Color("#b8532f")
const ENAMEL := Color("#1c4c44")
const ENAMEL_DEEP := Color("#113530")
const WATER := Color("#76e8cf")
# Reserved for move warnings. Nothing else on screen uses these two.
const TELL_RED := Color("#ff4a26")
const TELL_BLUE := Color("#33c8ff")
const BRUISE := Color("#4a0f16")
const POSTURE := Color("#f2b04a")
const POSTURE_HOT := Color("#ff8a3a")
const VITAL := Color("#f2e8cc")
const BOSS_LIFE := Color("#a3503f")
const XP := Color("#8ff0cf")

static func ink_outline(l: Label, px := 3, tint := Color("#081110e0")) -> void:
	l.add_theme_constant_override("outline_size", px)
	l.add_theme_color_override("font_outline_color", tint)

# A rounded rectangle whose edge wanders a little, like a shape cut by hand.
static func blob(r: Rect2, radius := 14.0, seed := 1, amp := 1.4) -> PackedVector2Array:
	radius = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var corners := [r.position + Vector2(radius, radius), Vector2(r.end.x - radius, r.position.y + radius), r.end - Vector2(radius, radius), Vector2(r.position.x + radius, r.end.y - radius)]
	var starts := [PI, PI * 1.5, 0.0, PI * 0.5]
	var base := PackedVector2Array()
	for k in 4:
		for i in 6:
			var a: float = starts[k] + PI * 0.5 * i / 5.0
			base.append(corners[k] + Vector2(cos(a), sin(a)) * radius)
	var out := PackedVector2Array()
	for i in base.size():
		var a := base[i]
		var b := base[(i + 1) % base.size()]
		var n := maxi(1, int(a.distance_to(b) / 30.0))
		for j in n:
			out.append(a.lerp(b, float(j) / n) + Vector2(rng.randf_range(-amp, amp), rng.randf_range(-amp, amp)))
	return out

# Fill, thick ink outline and a hard cartoon shadow.
static func ink(ci: CanvasItem, pts: PackedVector2Array, fill: Color, line := INK, width := 3.0, shadow := Vector2(5, 6)) -> void:
	if shadow != Vector2.ZERO:
		var back := pts.duplicate()
		for i in back.size(): back[i] += shadow
		ci.draw_colored_polygon(back, Color(0.02, 0.04, 0.035, 0.6))
	ci.draw_colored_polygon(pts, fill)
	if width > 0.0:
		var ring := pts.duplicate()
		ring.append(pts[0])
		ci.draw_polyline(ring, line, width, true)

# Marker swash behind focused text: a fat, slightly tapered brush stroke.
static func swash(ci: CanvasItem, r: Rect2, tint := MARKER, seed := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var n := 10
	for i in n + 1:
		var t := float(i) / n
		var x := r.position.x + r.size.x * t
		var taper := 1.0 - pow(absf(t - 0.5) * 2.0, 3.0) * 0.35
		var mid := r.position.y + r.size.y * 0.5 + sin(t * 3.0 + seed) * 1.5
		top.append(Vector2(x, mid - r.size.y * 0.5 * taper + rng.randf_range(-1.2, 1.2)))
		bottom.append(Vector2(x, mid + r.size.y * 0.5 * taper + rng.randf_range(-1.2, 1.2)))
	bottom.reverse()
	ci.draw_colored_polygon(top + bottom, tint)

static func squiggle(ci: CanvasItem, a: Vector2, w: float, tint: Color, width := 2.0, amp := 2.0) -> void:
	var pts := PackedVector2Array()
	var n := maxi(4, int(w / 6.0))
	for i in n + 1:
		var t := float(i) / n
		pts.append(a + Vector2(w * t, sin(t * w * 0.35) * amp))
	ci.draw_polyline(pts, tint, width, true)

static func capsule(r: Rect2) -> PackedVector2Array:
	return blob(r, r.size.y * 0.5, 1, 0.0)

# Hand-drawn wavy divider that ends in a water drop.
class Rule extends Control:
	var tint := Color("#5f7a70")
	var joint := true
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var y := size.y * 0.5
		var start := 0.0
		if joint:
			var c := Vector2(5, y)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(3, 3), c + Vector2(0, 4.5), c + Vector2(-3, 3), c + Vector2(-4, 0)]), tint)
			start = 14.0
		var pts := PackedVector2Array()
		var n := maxi(4, int((size.x - start) / 8.0))
		for i in n + 1:
			var t := float(i) / n
			pts.append(Vector2(start + (size.x - start) * t, y + sin(t * (size.x - start) * 0.06) * 1.6))
		draw_polyline(pts, tint, 2.0, true)

class Scale extends Control:
	var steps := 20
	var tint := Color("#5f7a70")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in steps + 1:
			var x := size.x * float(i) / steps
			var tall := size.y if i % 5 == 0 else size.y * 0.45
			draw_line(Vector2(x, 0), Vector2(x, tall), tint, 1.5, true)

class InkPanel extends Control:
	var fill := Color("#163530f4")
	var seed_value := 5
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var pts := PumpStyle.blob(r, 24.0, seed_value, 2.2)
		PumpStyle.ink(self, pts, fill, Color("#081110"), 4.0, Vector2(8, 10))

const PumpStyle = preload("res://ui/pump_style.gd")

# Engraved rail pictograms use a common local coordinate system.
static func symbol(c: Control, id: String, at: Vector2, colour: Color) -> void:
	var paths: Array = []
	match id:
		"Wardrobe": paths = [[-12,-7,-6,-11,-3,-8,3,-8,6,-11,12,-7,9,-2,6,-3,6,10,-6,10,-6,-3,-9,-2,-12,-7]]
		"Settings":
			for x in [-8, 0, 8]:
				var y: int = 3 if x == 0 else -4
				c.draw_line(at + Vector2(x,-11), at + Vector2(x,11),colour,2,true)
				c.draw_rect(Rect2(at + Vector2(x-3,y-2), Vector2(6,5)),colour)
		"Records": paths = [[-9,-10,8,-10,8,10,-9,10,-9,-10],[-5,5,-1,1,2,3,5,-3]]
		"FieldManual": paths = [[-11,-8,-5,-8,0,-5,5,-8,11,-8,11,8,5,8,0,11,-5,8,-11,8,-11,-8],[0,-5,0,10]]
		"Quit": paths = [[2,-10,-8,-10,-8,10,2,10],[-3,0,12,0],[7,-5,12,0,7,5]]
	for coords in paths:
		var points := PackedVector2Array()
		for i in range(0, coords.size(), 2):
			points.append(at + Vector2(coords[i], coords[i+1]))
		c.draw_polyline(points, colour, 2.4, true)

class PumpButton extends "res://ui/station_button.gd":
	var look := "line"
	var selected := false
	var px := 19
	var face: Font
	var caption := ""
	var hint := ""
	var hint_face: Font
	var tint := Color("#f7eed6")
	var align := HORIZONTAL_ALIGNMENT_LEFT
	var seed_value := 0
	var leading_inset := 0.0
	var travel := 0.0
	var motion: Tween

	func _shift(active: bool) -> void:
		if not is_inside_tree(): return
		if motion: motion.kill()
		if not active:
			_travel(0.0)
			return
		motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		motion.tween_method(_travel, travel, 1.0 if hot() else 0.0, 0.13)
		queue_redraw()

	func _travel(value: float) -> void:
		travel = value
		queue_redraw()

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		seed_value = absi(hash(text)) % 97
		for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)
		highlight_changed.connect(_shift)


	func hot() -> bool:
		return not disabled and (highlighted)

	func _draw() -> void:
		if face == null:
			return
		var w := size.x
		var h := size.y
		var on := hot()
		var sink := 2.0 if is_pressed() else 0.0
		var label := caption if not caption.is_empty() else text
		var tw := face.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var ink := Color("#f7eed6") if on or selected else Color("#c9c4ad")
		if disabled:
			ink = Color("#6f7b72")
		var x := 14.0
		match look:
			"plate":
				var lift := -2.5 * travel
				var r := Rect2(0, lift + sink, w, h)
				var fill := Color("#ffe9b0") if on else Color("#f3d58f")
				if disabled: fill = Color("#5d6a62")
				PumpStyle.ink(self, PumpStyle.blob(r, 14.0, seed_value + 11, 1.4), fill, Color("#081110"), 3.0, Vector2(0, 0) if is_pressed() else Vector2(4, 5 - lift))
				ink = Color("#16201d") if not disabled else Color("#a7ada0")
				x = 20.0
				sink += lift
			"ticket":
				var offset:=8.*travel
				var pts:=PackedVector2Array([Vector2(18-offset,1),Vector2(w,0),Vector2(w-3,h),Vector2(4-offset,h-3)])
				PumpStyle.ink(self,pts,Color("#ffe095") if on else Color("#08222af5"),Color("#091619"),2.,Vector2(3,4))
				ink=Color("#0e2428") if on else Color("#fff0cd")
				PumpStyle.symbol(self,str(name),Vector2(40-offset,h*.5),ink)
				x=66-offset
			"rail":
				var offset := 5.0 * travel
				var rect := Rect2(4-offset, 2+sink, w-7, h-4)
				var fill := Color("#e6d7ae").lerp(Color("#ffe099"),travel)
				PumpStyle.ink(self,PumpStyle.blob(rect,6,seed_value,0.6),fill,PumpStyle.INK,2.4,Vector2(3+offset,3))
				var center := Vector2(26-offset,h*0.5+sink)
				draw_circle(center,16,Color("#28574c"))
				PumpStyle.symbol(self,str(name),center,Color("#fff1c8"))
				x = 52-offset
				ink = Color("#173c36")
				draw_line(Vector2(w-21-offset,16),Vector2(w-21-offset,h-16),Color("#ad9e77"),1)
				draw_circle(Vector2(w-14-offset,h*0.5+sink),3.5,Color("#b45631") if on else Color("#768476"))
			"tab":
				var r := Rect2(1,3+sink,w-2,h-6)
				var fill := Color("#efce85") if selected else Color("#12372f")
				PumpStyle.ink(self,PumpStyle.blob(r,5,seed_value,0.5),fill,Color("#0e2824"),2,Vector2(2,3))
				var lamp := Vector2(w-12,h*0.5+sink)
				if selected:
					draw_polyline(PackedVector2Array([lamp+Vector2(-4,0),lamp+Vector2(-1,3),lamp+Vector2(4,-4)]),Color("#604222"),2.2,true)
				else:
					draw_circle(lamp,2.4,Color("#688779"))
				draw_line(Vector2(9,6+sink),Vector2(w-9,6+sink),Color("#fff0bd") if selected else Color("#365c50"),1,true)
				if travel > 0.01:
					draw_line(Vector2(7,h-5+sink),Vector2(7+(w-15)*travel,h-5+sink),Color("#fcab50"),2.6,true)
				ink = Color("#213b30") if selected else Color("#f2e5bf")
				x = leading_inset + 11.0
			"line", "quiet":
				x = leading_inset + 15.0 + 5.0*travel
				if on:
					var reach := maxf(travel,0.45 if selected else 0.0)
					var edge := Color("#ffc572")
					edge.a = reach
					draw_polyline(PackedVector2Array([Vector2(leading_inset+3,h*0.5-5),Vector2(leading_inset+9,h*0.5),Vector2(leading_inset+3,h*0.5+5)]),edge,2.4,true)
					draw_line(Vector2(x,h-5),Vector2(x+minf(w-x-6,tw)*reach,h-5),edge,2,true)
					ink = Color("#ffdf9c")
		if selected and look == "line":
			draw_circle(Vector2(w-10,h*0.5),3,PumpStyle.WATER)
		var base := (h + face.get_ascent(px) - face.get_descent(px)) * 0.5 + sink
		if not hint.is_empty() and hint_face != null:
			var hint_w := hint_face.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(hint_face, Vector2(w - hint_w - 12, (h + hint_face.get_ascent(14) - hint_face.get_descent(14)) * 0.5 + sink), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#8f978a"))
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			x = (w - tw) * 0.5
		draw_string(face, Vector2(x, base), label, HORIZONTAL_ALIGNMENT_LEFT, w - x - 4, px, ink)

# Rounded keycap with a chunky ink outline.
class Keycap extends Control:
	var key := ""
	var face: Font
	var px := 14
	var tint := Color("#f7eed6")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if face == null: return
		var tw := face.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var w := maxf(size.y, tw + 14)
		var r := Rect2(0, 0, w, size.y)
		PumpStyle.ink(self, PumpStyle.blob(r, 7.0, key.length() + 3, 0.6), Color("#f7eed6"), Color("#081110"), 2.0, Vector2(2, 3))
		draw_string(face, Vector2((w - tw) * 0.5, (size.y + face.get_ascent(px) - face.get_descent(px)) * 0.5 - 1), key, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("#16201d"))
