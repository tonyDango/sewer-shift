extends RefCounted

# Cartoon ink kit for the pump station: hand-wobbled shapes, thick ink
# outlines, hard offset shadows and a marker swash for focus. Every page and
# every button draws through these helpers so the whole game shares one hand.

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

# Every clickable element: a marker swash on focus or hover, a cream sticker
# for the selected state, a 2px press.
class PumpButton extends Button:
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

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		seed_value = absi(hash(text)) % 97
		for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)
		for changed in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
			changed.connect(queue_redraw)
		mouse_entered.connect(func(): if not disabled: grab_focus())

	func hot() -> bool:
		return not disabled and (is_hovered() or has_focus())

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
				var lift := -2.0 if on else 0.0
				var r := Rect2(0, lift + sink, w, h)
				var fill := Color("#ffe9b0") if on else Color("#f3d58f")
				if disabled: fill = Color("#5d6a62")
				PumpStyle.ink(self, PumpStyle.blob(r, 14.0, seed_value + 11, 1.4), fill, Color("#081110"), 3.0, Vector2(0, 0) if is_pressed() else Vector2(4, 5 - lift))
				ink = Color("#16201d") if not disabled else Color("#a7ada0")
				x = 20.0
				sink += lift
			"line", "tab", "quiet":
				if on:
					PumpStyle.swash(self, Rect2(4, h * 0.5 - 13 + sink, minf(w - 8, tw + 30), 26), Color("#f3b84ae0"), seed_value)
					ink = Color("#16201d")
				elif selected and look == "tab":
					PumpStyle.ink(self, PumpStyle.blob(Rect2(4, h * 0.5 - 14, minf(w - 8, tw + 30), 28), 12.0, seed_value, 1.0), Color("#f7eed6"), Color("#081110"), 2.0, Vector2(2, 3))
					ink = Color("#16201d")
				if look == "quiet":
					x = 12.0
				if selected and look == "line" and not on:
					PumpStyle.squiggle(self, Vector2(14, h - 8), tw, Color("#f3b84a"), 2.0, 1.5)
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
