extends RefCounted

# Two separate HUDs share one set of parts.
#   Water Gun Survival: ammo, reload and focus live on a ring around the
#   crosshair; time, experience, health, mods and skills sit on the edges.
#   Boss Rush: the middle of the screen belongs to the boss. Both posture bars,
#   boss lives, lock-on and the execution mark are readable in peripheral
#   vision; vivid red and blue are only ever used for move warnings.

const Style = preload("res://ui/pump_style.gd")
const RouteSeal = preload("res://ui/route_seal.gd")
const Builds = preload("res://water_builds.gd")
const Posture = preload("res://duel_posture.gd")

var u
var film_ink: Control
var fade_target := 1.0
var tell_counts := {"red": 0, "blue": 0}
var last_tell := ""
var ready_time := 0.0
var last_focus_full := false

func _init(owner_ui) -> void:
	u = owner_ui

# ------------------------------------------------------------------ parts

class Sight extends Control:
	var melee := false
	var on_target := false
	var scoped := false
	var focus := 0.0
	var focus_flash := 0.0
	var hit_pulse := 0.0
	var kill_pulse := 0.0
	var danger := Vector2.ZERO
	var guard_bearing := Vector2.ZERO
	var tell := -1.0
	var blue := false
	var ammo := 0
	var capacity := 1
	var reload := -1.0
	var missed:=false
	var boost:=0.
	var endless := false
	var font: Font
	var locked := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func stroke(a: Vector2, b: Vector2, c: Color, w := 1.6) -> void:
		draw_line(a, b, Color(0.03, 0.05, 0.045, c.a * 0.85), w + 2.2, true)
		draw_line(a, b, c, w, true)

	func arc(c: Vector2, r: float, a0: float, a1: float, col: Color, w: float) -> void:
		draw_arc(c, r, a0, a1, maxi(6, ceili(absf(a1 - a0) * 18.0)), col, w, true)

	func _draw() -> void:
		var c := size * 0.5
		var cream := Color("#fff5da") if on_target else Color("#eee6cf")
		if not melee:
			var gap := 4.5 if scoped else 6.0
			for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
				stroke(c + d * gap, c + d * (gap + 6.0), cream, 1.6)
			draw_circle(c, 2.2, Color("#0b1110"), true, -1, true)
			draw_circle(c, 1.1, cream, true, -1, true)
			_ammo_ring(c)
			if scoped:
				_focus_ring(c)
		elif not locked and tell < 0.0:
			draw_circle(c, 1.9, Color("#0b1110c0"), true, -1, true)
			draw_circle(c, 0.9, Color("#e8dec4d0"), true, -1, true)
		if hit_pulse > 0.0 or kill_pulse > 0.0:
			var killed := kill_pulse > 0.0
			var p := maxf(hit_pulse, kill_pulse)
			var tint := Color("#ffd58a") if killed else Color("#ffffff")
			tint.a = smoothstep(0.0, 0.4, p)
			var start := 7.0 + 4.0 * p
			for i in 4:
				var d := Vector2.ONE.normalized().rotated(PI * 0.5 * i)
				stroke(c + d * start, c + d * (start + (9.0 if killed else 6.0)), tint, 2.0)
		var pointer := guard_bearing if tell >= 0.0 and guard_bearing.y > -0.68 else danger
		if pointer.length_squared() > 0.02:
			var dir := pointer.normalized()
			var tip := c + dir * 88.0
			var back := tip - dir * 11.0
			var col := Color("#e8c38a")
			if tell >= 0.0:
				col = Style.TELL_BLUE if blue else Style.TELL_RED
			draw_colored_polygon(PackedVector2Array([tip + dir, back + dir.orthogonal() * 7.0, back - dir.orthogonal() * 7.0]), Color("#0b1110"))
			draw_colored_polygon(PackedVector2Array([tip, back + dir.orthogonal() * 5.0, back - dir.orthogonal() * 5.0]), col)

	# Right of the crosshair: one tick per shot, emptied from the top.
	func _ammo_ring(c: Vector2) -> void:
		var r := 38.0
		var a0 := deg_to_rad(52.0)
		var a1 := deg_to_rad(-52.0)
		var low := not endless and reload < 0.0 and ammo <= maxi(2, capacity / 4)
		var full_col := Color("#f0a648") if low else Color("#eee6cf")
		if boost>0 and reload<0.:
			arc(c,r+7,a1,a1+(a0-a1)*clampf(boost/3.2,0.,1.),Color("#ffcb4d"),3.5)
			full_col=Color("#ffdc6e")
		if endless:
			arc(c, r, a1, a0, Color("#081110c0"), 9.0)
			arc(c, r, a1, a0, Style.BRASS, 3.5)
		elif capacity <= 48:
			var span := a0 - a1
			var each := span / capacity
			var gap := minf(each * 0.32, deg_to_rad(1.6))
			for i in capacity:
				var s := a0 - each * i - gap * 0.5
				var e := s - each + gap
				var filled := i < ammo and reload < 0.0
				arc(c, r, e, s, Color("#081110c0"), 9.0)
				arc(c, r, e, s, full_col if filled else Color("#ffffff30"), 5.0)
		else:
			arc(c, r, a1, a0, Color("#081110c0"), 9.0)
			var frac := float(ammo) / capacity
			arc(c, r, a0 - (a0 - a1) * frac, a0, full_col, 3.5)
		if reload >= 0.0:
			var point:=lerpf(a0,a1,reload)
			var gold:=Color("#ffcf39")
			arc(c,r,point,a0,Color("#eb7866") if missed else Color("#74f6d9"),5.)
			if not missed:
				arc(c,r,lerpf(a0,a1,.74),lerpf(a0,a1,.5),gold,9.)
				var head:=c+Vector2.from_angle(point)*r
				draw_circle(head,5.,Style.INK,true,-1,true)
				draw_circle(head,3.6,Color.WHITE,true,-1,true)
		if font:
			var label := "∞" if endless else (("×" if missed else "R") if reload >= 0.0 else str(ammo))
			var px := 19
			var at := c + Vector2(r + 12.0, 7.0)
			draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, Color("#0b1110d0"))
			draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, full_col if reload < 0.0 else (Color("#ff7051") if missed else Color("#ffee83")))

	# Left of the crosshair while scoped: the focus charge. A full charge closes the ring.
	func _focus_ring(c: Vector2) -> void:
		var r := 38.0
		var a0 := deg_to_rad(128.0)
		var a1 := deg_to_rad(232.0)
		arc(c, r, a0, a1, Color("#081110c0"), 9.0)
		var full := focus >= 0.99
		if focus > 0.01:
			arc(c, r, a1 - (a1 - a0) * focus, a1, Style.BRASS if full else Style.WATER, 5.0)
		if full:
			var glow := Color(Style.BRASS, 0.55 + 0.45 * focus_flash)
			draw_arc(c, r + 7.0 + 6.0 * focus_flash, 0, TAU, 64, glow, 1.6, true)

class Bar extends Control:
	var ratio := 1.0
	var trail := 1.0
	var tint := Color("#e8dec4")
	var centered := false
	var ticks := 0
	var hot := false
	var outline := Color(0, 0, 0, 0)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: float, c: Color, lit := false) -> void:
		v = clampf(v, 0.0, 1.0)
		if is_equal_approx(v, ratio) and c == tint and lit == hot:
			return
		if v > ratio:
			trail = v
		ratio = v
		tint = c
		hot = lit
		queue_redraw()

	func settle(delta: float) -> void:
		if trail > ratio + 0.001:
			trail = maxf(ratio, trail - delta * 0.35)
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var back := Style.capsule(Rect2(-2, -2, w + 4, h + 4))
		Style.ink(self, back, Color("#081110d0"), Color("#081110"), 1.5, Vector2(1, 2))
		if centered:
			var half := w * 0.5
			if trail > ratio:
				_fill(Rect2(half - half * trail, 0, half * trail * 2.0, h), Color(1, 1, 1, 0.25))
			_fill(Rect2(half - half * ratio, 0, half * ratio * 2.0, h), tint)
			draw_line(Vector2(half, -4), Vector2(half, h + 4), Color("#081110"), 2.5)
		else:
			if trail > ratio:
				_fill(Rect2(0, 0, w * trail, h), Color(1, 1, 1, 0.25))
			_fill(Rect2(0, 0, w * ratio, h), tint)
		for i in range(1, ticks):
			var x := w * float(i) / ticks
			draw_line(Vector2(x, 0), Vector2(x, h), Color("#081110c0"), 1.5)
		if hot:
			var glow := Style.capsule(Rect2(-5, -5, w + 10, h + 10))
			glow.append(glow[0])
			draw_polyline(glow, Color(tint, 0.7), 1.5, true)
		if outline.a > 0.0:
			var ring := Style.capsule(Rect2(-5, -5, w + 10, h + 10))
			ring.append(ring[0])
			draw_polyline(ring, outline, 2.0, true)

	func _fill(r: Rect2, c: Color) -> void:
		if r.size.x < 1.0:
			return
		if r.size.x < r.size.y:
			draw_rect(r, c)
			return
		draw_colored_polygon(Style.capsule(r), c)

class SkillSlot extends Control:
	var idx := 0
	var melee := false
	var ratio := 1.0
	var seconds := 0.0
	var ult := false
	var full := false
	var key := "Q"
	var font: Font
	var accent := Color("#75e4ca")
	var pulse := 0.0
	var charges:=-1
	var insignia:=""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(r: float, secs: float, is_full: bool) -> void:
		r = clampf(r, 0.0, 1.0)
		if is_equal_approx(r, ratio) and is_equal_approx(secs, seconds) and is_full == full:
			return
		ratio = r
		seconds = secs
		full = is_full
		queue_redraw()

	func _draw() -> void:
		var s := 46.0
		var c := Vector2(s, s) * 0.5
		var ready := ratio >= 0.999
		var token := Style.blob(Rect2(0, 0, s, s), 16.0, idx + 9, 1.0)
		var face_col := Color("#163530e8") if ready else Color("#0d1c19d8")
		if ult and full: face_col = Color("#5a3d12f0")
		Style.ink(self, token, face_col, Color("#081110"), 3.0, Vector2(3, 4))
		var edge := Color("#f7eed6") if ready else Color("#f7eed655")
		if ult:
			edge = Style.BRASS if full else Color("#f3b84a70")
			draw_arc(c, s * 0.5 + 4.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 32, Style.BRASS, 3.0, true)
		var ring := token.duplicate()
		ring.append(token[0])
		draw_polyline(ring, edge, 1.5, true)
		if pulse > 0.0:
			draw_arc(c, s * 0.5 + 8.0, 0, TAU, 32, Color(Style.BRASS, pulse), 3.0, true)
		var ink := Color("#f7eed6")
		if ult and full: ink = Color("#ffe1a0")
		draw_set_transform(Vector2(s, s) * 0.5)
		_glyph(ink)
		draw_set_transform(Vector2.ZERO)
		if ratio<=.001:
			draw_circle(c,22.,Color("#030a0be6"),true,-1,true)
		elif not ready and ratio<.998:
			# Sweep over the glyph as well as its enamel face.
			var pie:=PackedVector2Array([c])
			for k in 49:
				var angle:=-PI*.5+TAU*lerpf(ratio,1.,k/48.)
				pie.append(c+Vector2.from_angle(angle)*22.)
			draw_colored_polygon(pie,Color("#030a0be6"))
			if ratio>.002: draw_arc(c,21.,-PI*.5,-PI*.5+ratio*TAU,48,accent,1.8,true)
		if charges>=0:
			for j in 2:
				var dot:=Vector2(18+j*11,-5)
				draw_circle(dot,5.,Color("#081110"),true,-1,true)
				draw_circle(dot,3.2,accent if j<charges else Color("#53625d"),true,-1,true)
		if font:
			var tw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string_outline(font, Vector2((s - tw) * 0.5, s + 16), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color("#0b1110d0"))
			draw_string(font, Vector2((s - tw) * 0.5, s + 16), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#cfc6ad"))

	func _l(p: Array, c: Color, w := 2.4) -> void:
		draw_polyline(PackedVector2Array(p), c, w, true)

	func _glyph(c: Color) -> void:
		match idx:
			3:
				match insignia:
					"cyclone":
						var spiral:=PackedVector2Array()
						for j in 48:
							var t:=j/47.
							spiral.append(Vector2(12.*(1.-.76*t)*cos(t*TAU*2.5),-10.+21.*t+2.*sin(t*TAU*2.5)))
						draw_polyline(spiral,c,2.5,true)
					"serpent": _l([Vector2(-10,10),Vector2(0,9),Vector2(5,4),Vector2(-5,-2),Vector2(-4,-7),Vector2(8,-10),Vector2(11,-6)],c,3.4)
					"bell":
						_l([Vector2(-10,6),Vector2(-7,2),Vector2(-6,-7),Vector2(0,-11),Vector2(6,-7),Vector2(7,2),Vector2(10,6),Vector2(-10,6)],c)
						draw_circle(Vector2(0,9),2.6,c)
					"rails":
						for x in [-9.,9.]: draw_line(Vector2(x,-10),Vector2(x,10),c,3.)
						_l([Vector2(-8,3),Vector2(2,-5),Vector2(-2,5),Vector2(8,-2)],c)
					_: _l([Vector2(-10,6),Vector2(-10,-3),Vector2(-5,0),Vector2(0,-12),Vector2(4,-2),Vector2(9,-7),Vector2(10,5),Vector2(4,11),Vector2(-5,10),Vector2(-10,6)],c)
			-1:
				# Dodge: a figure leaning out of a dashed line.
				for i in 3:
					_l([Vector2(-12 + i * 5, 8), Vector2(-9 + i * 5, 8)], c, 2.0)
				_l([Vector2(-4, 10), Vector2(4, -2), Vector2(10, -2)], c, 2.6)
				draw_circle(Vector2(7, -8), 3.0, c)
			0:
				if melee:
					_l([Vector2(-11, 11), Vector2(9, -9)], c, 3.0)
					draw_colored_polygon(PackedVector2Array([Vector2(12, -12), Vector2(3, -9), Vector2(9, -3)]), c)
				else:
					draw_colored_polygon(PackedVector2Array([Vector2(-11, 7), Vector2(2, -6), Vector2(12, -9), Vector2(9, 1), Vector2(-4, 11)]), c)
					_l([Vector2(-13, -2), Vector2(-6, -3)], c, 1.8)
					_l([Vector2(-10, -8), Vector2(-4, -9)], c, 1.8)
			1:
				if melee:
					_l([Vector2(-10, -10), Vector2(6, 8)], c, 2.8)
					_l([Vector2(10, -10), Vector2(-6, 8)], c, 2.8)
				else:
					draw_circle(Vector2.ZERO, 7.0, c)
					draw_circle(Vector2.ZERO, 4.0, Color("#0a100e"))
					for k in 4:
						var d := Vector2.RIGHT.rotated(TAU * k / 4.0 + PI / 4.0)
						_l([d * 9.0, d * 13.0], c, 2.0)
			2:
				if melee:
					for sgn in [-1.0, 1.0]:
						_l([Vector2(-9 * sgn, -11), Vector2(-2 * sgn, 2), Vector2(7 * sgn, 10)], c, 2.6)
				else:
					_l([Vector2(-13, 6), Vector2(13, -6)], c, 4.0)
					_l([Vector2(-11, 11), Vector2(11, 0)], c, 1.6)
					_l([Vector2(-11, 0), Vector2(11, -11)], c, 1.6)

# Vivid red or blue, reserved for warnings: a mark above the line of sight and
# brackets that close on the middle of the screen as the blow arrives.
class TellMark extends Control:
	var cue := ""
	var remaining := 1.0
	var born := 0.0
	var hint := ""
	var font: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if cue.is_empty():
			return
		var col := Style.TELL_BLUE if cue == "blue" else Style.TELL_RED
		var k := 1.0 - clampf(remaining, 0.0, 1.0)
		var pop := 1.0 + 0.45 * (1.0 - smoothstep(0.0, 0.12, born))
		var e := Vector2(640, 214)
		draw_circle(e, 30.0 * pop, Color(col, 0.16))
		draw_set_transform(e, 0.0, Vector2.ONE * pop)
		if cue == "blue":
			draw_circle(Vector2.ZERO, 17.0, Color("#06101a"))
			draw_circle(Vector2.ZERO, 15.0, col)
			for j in 2:
				var x := -5.0 + j * 7.0
				draw_polyline(PackedVector2Array([Vector2(x - 3, -7), Vector2(x + 3, 0), Vector2(x - 3, 7)]), Color.WHITE, 2.6, true)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -21), Vector2(21, 0), Vector2(0, 21), Vector2(-21, 0)]), Color("#1a0602"))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -18), Vector2(18, 0), Vector2(0, 18), Vector2(-18, 0)]), col)
			draw_rect(Rect2(-10, -2, 20, 4), Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		var hw := lerpf(210.0, 96.0, k)
		var hh := lerpf(150.0, 70.0, k)
		var arm := 24.0
		var center := Vector2(640, 350)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var p := center + Vector2(sx * hw, sy * hh)
				var pts := PackedVector2Array([p + Vector2(-sx * arm, 0), p, p + Vector2(0, -sy * arm)])
				draw_polyline(pts, Color("#000000a0"), 6.0, true)
				draw_polyline(pts, col, 3.0, true)
		if not hint.is_empty() and font:
			var tw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string_outline(font, Vector2(640 - tw * 0.5, 260), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color("#000000c0"))
			draw_string(font, Vector2(640 - tw * 0.5, 260), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)

class TargetPin extends Control:
	var opened := false
	var in_reach := false
	var window := 1.0
	var spin := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var p := size * 0.5
		var dark := Color("#0b1110")
		var bone := Color("#f6eed6")
		if opened:
			# Execution mark: a cracked cream seal. The outer ring drains with the window.
			var gold := Color("#ffe2a0")
			var r := 15.0 if in_reach else 12.0
			draw_circle(p, r + 3.0, Color(dark, 0.8), true, -1, true)
			draw_arc(p, r, -PI * 0.5, -PI * 0.5 + TAU * window, 40, gold, 2.4, true)
			draw_circle(p, r - 5.0, bone if in_reach else Color("#cfc2a0"), true, -1, true)
			draw_polyline(PackedVector2Array([p + Vector2(-3, -r + 5), p + Vector2(2, -2), p + Vector2(-2, 1), p + Vector2(3, r - 5)]), dark, 2.2, true)
			return
		for i in 4:
			var d := Vector2.RIGHT.rotated(PI * 0.5 * i + PI * 0.25)
			var w := d.orthogonal()
			var line := PackedVector2Array([p + d * 7.0 + w * 4.0, p + d * 11.0, p + d * 7.0 - w * 4.0])
			draw_polyline(line, dark, 4.0, true)
			draw_polyline(line, bone, 1.8, true)
		draw_circle(p, 2.4, dark, true, -1, true)
		draw_circle(p, 1.4, bone, true, -1, true)

class LifePips extends Control:
	var total := 0
	var left := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in total:
			var c := Vector2(size.x - 7.0 - i * 16.0, size.y * 0.5)
			var d := PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)])
			draw_colored_polygon(d, Color("#0b1110"))
			var inner := PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(4.5, 0), c + Vector2(0, 4.5), c + Vector2(-4.5, 0)])
			if i < left:
				draw_colored_polygon(inner, Color("#e8dec4"))
			else:
				var ring := inner.duplicate()
				ring.append(inner[0])
				draw_polyline(ring, Color("#e8dec455"), 1.0, true)

class ComboPips extends Control:
	var steps := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 4:
			var x := i * 11.0
			var on := i < steps
			draw_colored_polygon(PackedVector2Array([Vector2(x + 3, 0), Vector2(x + 8, 0), Vector2(x + 5, 10), Vector2(x, 10)]), Color("#eee6cf") if on else Color("#ffffff22"))

class MutationDial extends Control:
	var logo:=RouteSeal.new()
	var count:=-1
	var complete:=false
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(logo)
		logo.position=Vector2(7,7)
		logo.size=Vector2(32,32)
		logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	func sync(route:String,n:int,done:bool) -> void:
		visible=route!=""
		if count==n and complete==done and logo.route==route: return
		count=n
		complete=done
		logo.set_route(route)
		queue_redraw()
	func _draw() -> void:
		var c:=Vector2(23,23)
		draw_circle(c,23.,Color("#081811"),true,-1,true)
		if complete: draw_arc(c,21.,0,TAU,64,Color("#76f692"),3.6,true)
		else:
			for j in 5:
				var a:=-PI/2.+TAU*j/5.
				draw_arc(c,21.,a+.07,a+TAU/5.-.07,15,RouteSeal.ink(logo.route,true) if j<count else Color("#495851"),3.6,true)

class ModStrip extends Control:
	var entries: Array = []
	var font: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_entries(next: Array) -> void:
		if next == entries:
			return
		entries = next
		for n in get_children():
			n.queue_free()
		var x := 0.0
		for e in entries:
			var seal = RouteSeal.new()
			seal.set_route(str(e[0]), true)
			seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(seal)
			seal.position = Vector2(x, 0)
			seal.size = Vector2(22, 22)
			x += 24.0 + (12.0 if int(e[1]) > 1 else 2.0)
		queue_redraw()

	func _draw() -> void:
		if font == null: return
		var x := 0.0
		for e in entries:
			if int(e[1]) > 1:
				draw_string_outline(font, Vector2(x + 23, 20), str(e[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color("#0b1110"))
				draw_string(font, Vector2(x + 23, 20), str(e[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RouteSeal.ink(str(e[0]), true))
			x += 24.0 + (12.0 if int(e[1]) > 1 else 2.0)

# ------------------------------------------------------------------ layout

func _text(parent: Control, box: Rect2, value: String, px: int, tint := Style.CREAM, style := "", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var t: Label = u._label(parent, box, value, px, tint, style != "regular", align, style == "number")
	if style == "title":
		t.add_theme_font_override("font", u.display_font)
	Style.ink_outline(t, 4 if px >= 20 else 3)
	return t

func _group(at: Rect2, dock: Vector2) -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_meta("design_origin", at.position)
	g.set_meta("dock", dock)
	u._place(g, u.stage, at)
	return g

func _bar(parent: Control, box: Rect2, tint: Color, centered := false, ticks := 0) -> Bar:
	var b := Bar.new()
	b.tint = tint
	b.centered = centered
	b.ticks = ticks
	u._place(b, parent, box)
	return b

func fit_edges(extra: Vector2) -> void:
	if u.page != "hud" or not u.widgets.has("damage_edge"):
		return
	var edge: Control = u.widgets.damage_edge
	edge.position = -extra
	edge.size = u.DESIGN + extra * 2.0
	if u.widgets.has("shutter"):
		u.widgets.shutter.position=-extra
		u.widgets.shutter.size=edge.size
	if u.widgets.has("xp_bar"):
		var bar: Control = u.widgets.xp_bar
		bar.position = Vector2(-extra.x, -extra.y)
		bar.size = Vector2(u.DESIGN.x + extra.x * 2.0, 4)
	for group in u.stage.get_children():
		if group.has_meta("dock"):
			group.position = Vector2(group.get_meta("design_origin")) + extra * Vector2(group.get_meta("dock"))

func show_hud() -> void:
	u._clear("hud")
	var w: Dictionary = u.widgets
	var rush: bool = u.mode == "boss_rush"
	fade_target = 1.0
	if float(u.latest.get("time", 0.0)) < 0.5:
		tell_counts = {"red": 0, "blue": 0}
	var edge := ColorRect.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://damage_edge.gdshader")
	edge.material = mat
	u._place(edge, u.stage, Rect2(0, 0, 1280, 720))
	w.damage_edge = edge
	var sight := Sight.new()
	sight.melee = rush
	sight.font = u.numerals
	u._place(sight, u.stage, Rect2(500, 220, 280, 280))
	w.sight = sight
	w.target_name = _text(u.stage, Rect2(490, 402, 300, 22), "", 13, Style.BONE, "", HORIZONTAL_ALIGNMENT_CENTER)
	# Health, bottom left.
	var vital := _group(Rect2(36, 644, 360, 50), Vector2(-1, 1))
	u._rect(vital,Rect2(-10,7,325,45),Color("#081a23d1"))
	u._rect(vital,Rect2(-10,7,4,45),Color("#e66f45"))
	w.hp = _text(vital, Rect2(0, 14, 58, 32), "", 26, Style.CREAM, "number", HORIZONTAL_ALIGNMENT_RIGHT)
	w.health = _bar(vital, Rect2(68, 23, 230, 13), Style.VITAL,false,6)
	w.shield_tag = _text(vital, Rect2(306, 16, 40, 28), "盾", 15, Color("#9fe6ee"))
	w.shield_tag.hide()
	# Skills, bottom right.
	var tools := _group(Rect2(1280 - 36 - 4 * 58 + 12, 628, 4 * 58, 70), Vector2(1, 1))
	w.slots = []
	w.skill_tools=tools
	var keys := ["Shift", "Q", "E", "R" if rush else "X","C"]
	for i in (4 if rush else 5):
		var slot := SkillSlot.new()
		slot.idx = i - 1
		slot.melee = rush
		slot.key = keys[i]
		slot.ult = i >= 3
		if i==4: slot.hide()
		slot.font = u.numerals
		slot.accent = u._tone()
		var size := 46.0
		u._place(slot, tools, Rect2(i * 58 - (0 if i > 0 else -6), 0 if i > 0 else 8, size, size))
		if i == 0:
			slot.scale = Vector2.ONE * 0.78
		w.slots.append(slot)
	w.ready_label = _text(tools, Rect2(150, -30, 90, 24), "", 15, Style.BRASS, "", HORIZONTAL_ALIGNMENT_CENTER)
	if rush:
		_rush_layout(w)
	else:
		_shooter_layout(w)
	u.toast_text = _text(u.stage, Rect2(340, 470, 600, 32), "", 20, Style.CREAM, "title", HORIZONTAL_ALIGNMENT_CENTER)
	if not u.latest.is_empty():
		update_hud(u.latest)

func _shooter_layout(w: Dictionary) -> void:
	var shutter:=ColorRect.new()
	shutter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://ui/backflow.gdshader")
	shutter.material=shader
	u._place(shutter,u.stage,Rect2(0,0,1280,720))
	u.stage.move_child(shutter,0)
	shutter.hide()
	w.shutter=shutter
	var announcement:=_group(Rect2(240,214,800,152),Vector2.ZERO)
	w.night_sign=announcement
	w.night_caption=_text(announcement,Rect2(0,0,800,34),"",20,Color("#ebcca3"),"title",HORIZONTAL_ALIGNMENT_CENTER)
	var lettering:=_text(announcement,Rect2(0,31,800,101),"夜幕降临",68,Color("#fff1d0"),"title",HORIZONTAL_ALIGNMENT_CENTER)
	lettering.add_theme_constant_override("shadow_offset_y",5)
	lettering.add_theme_color_override("font_shadow_color",Color("#683e7c"))
	announcement.pivot_offset=Vector2(400,75)
	announcement.hide()
	var location:=_group(Rect2(36,445,460,100),Vector2(-1,1))
	w.location=location
	w.chapter_number=_text(location,Rect2(3,0,350,26),"",18,Color("#edc689"),"title")
	w.chapter_title=_text(location,Rect2(0,23,460,66),"",39,Style.CREAM,"title")
	location.hide()
	var housing:=_group(Rect2(1110,22,138,138),Vector2(1,-1))
	var radar:=preload("res://ui/survival_radar.gd").new()
	radar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u._place(radar,housing,Rect2(0,0,138,138))
	w.radar=radar
	var task:=_group(Rect2(1026,173,221,80),Vector2(1,-1))
	w.task=task
	u._rect(task,Rect2(0,0,221,77),Color("#071820ec"))
	u._rect(task,Rect2(0,0,4,76),Color("#ffc64d"))
	w.task_name=_text(task,Rect2(15,4,134,29),"",20,Color("#ffda73"),"title")
	w.deadline=_text(task,Rect2(137,4,70,29),"",18,Style.CREAM,"number",HORIZONTAL_ALIGNMENT_RIGHT)
	w.task_state=_text(task,Rect2(15,32,191,24),"",15,Style.CREAM)
	w.task_bar=_bar(task,Rect2(15,61,191,6),Style.BRASS)
	task.hide()
	var xp := _bar(u.stage, Rect2(0, 0, 1280, 4), Style.XP)
	xp.set_meta("xp", true)
	w.xp_bar = xp
	var level := _group(Rect2(36, 14, 300, 30), Vector2(-1, -1))
	u._rect(level,Rect2(-9,0,180,34),Color("#06171ec9"))
	w.level = _text(level, Rect2(0, 0, 70, 30), "", 20, Style.CREAM, "number")
	w.xp_left = _text(level, Rect2(60, 2, 200, 28), "", 14, Style.DIM)
	var clock := _group(Rect2(490, 12, 300, 64), Vector2(0, -1))
	u._rect(clock,Rect2(72,-2,156,65),Color("#06171ece"))
	u._rect(clock,Rect2(72,61,156,2),Style.BRASS)
	w.clock = _text(clock, Rect2(0, 0, 300, 36), "04:00", 30, Style.CREAM, "number", HORIZONTAL_ALIGNMENT_CENTER)
	w.wave = _text(clock, Rect2(0, 36, 300, 22), "", 14, Style.DIM, "", HORIZONTAL_ALIGNMENT_CENTER)
	var boss := _group(Rect2(430, 84, 420, 40), Vector2(0, -1))
	w.boss = boss
	w.boss_title = _text(boss, Rect2(0, 0, 420, 22), "", 16, Style.CREAM, "title", HORIZONTAL_ALIGNMENT_CENTER)
	w.boss_fill = _bar(boss, Rect2(0, 26, 420, 6), Style.BOSS_LIFE, false, 4)
	boss.hide()
	var dock:=_group(Rect2(36,555,46,46),Vector2(-1,1))
	w.dial=MutationDial.new()
	u._place(w.dial,dock,Rect2(0,0,46,46))
	w.dial.hide()
	var mods := _group(Rect2(36, 608, 600, 26), Vector2(-1, 1))
	var strip := ModStrip.new()
	strip.font = u.numerals
	u._place(strip, mods, Rect2(0, 0, 300, 24))
	w.mods = strip
	w.build_state = _text(mods, Rect2(0, 0, 500, 24), "", 13, Style.DIM)

func _rush_layout(w: Dictionary) -> void:
	var pin := TargetPin.new()
	u._place(pin, u.stage, Rect2(0, 0, 40, 40))
	pin.hide()
	w.lock_pin = pin
	w.deathblow_prompt = _text(u.stage, Rect2(0, 0, 200, 28), "", 18, Color("#ffe2a0"), "title", HORIZONTAL_ALIGNMENT_CENTER)
	Style.ink_outline(w.deathblow_prompt, 7, Color("#070b0ae6"))
	w.deathblow_prompt.hide()
	var tell := TellMark.new()
	tell.font = u.bold
	u._place(tell, u.stage, Rect2(0, 0, 1280, 720))
	w.tell = tell
	var boss := _group(Rect2(330, 16, 620, 120), Vector2(0, -1))
	w.boss = boss
	w.round = _text(boss, Rect2(0, 0, 110, 28), "", 14, Style.DIM, "number")
	w.boss_title = _text(boss, Rect2(60, 0, 500, 30), "", 22, Style.CREAM, "title", HORIZONTAL_ALIGNMENT_CENTER)
	var pips := LifePips.new()
	u._place(pips, boss, Rect2(470, 6, 150, 18))
	w.life_pips = pips
	w.boss_fill = _bar(boss, Rect2(0, 36, 620, 6), Style.BOSS_LIFE)
	w.boss_posture = _bar(boss, Rect2(160, 50, 300, 5), Style.POSTURE, true)
	w.beats = preload("res://ui/duel_score.gd").new()
	w.beats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u._place(w.beats, boss, Rect2(140, 62, 340, 30))
	w.opening = _text(boss, Rect2(60, 92, 500, 24), "", 15, Style.BRASS, "", HORIZONTAL_ALIGNMENT_CENTER)
	var stance := _group(Rect2(490, 676, 300, 30), Vector2(0, 1))
	w.counter=_text(stance,Rect2(-40,-44,380,35),"",18,Style.BRASS,"title",HORIZONTAL_ALIGNMENT_CENTER)
	Style.ink_outline(w.counter,4,Style.INK)
	w.posture = _bar(stance, Rect2(0, 0, 300, 5), Style.POSTURE, true)
	w.posture_note = _text(stance, Rect2(0, 8, 300, 20), "", 13, Style.POSTURE, "", HORIZONTAL_ALIGNMENT_CENTER)
	var combo := ComboPips.new()
	var vital: Control = w.health.get_parent()
	u._place(combo, vital, Rect2(68, 4, 50, 12))
	w.combo = combo
	w.lock_note = _text(vital, Rect2(130, 0, 200, 20), "", 12, Style.DIM)

func update_hud(s: Dictionary) -> void:
	u.latest = s.duplicate()
	var w: Dictionary = u.widgets
	if u.page != "hud" or not w.has("hp"):
		return
	var hp := float(s.get("hp", 100))
	var maximum := maxf(1, float(s.get("max_hp", 100)))
	var share := hp / maximum
	var deficit := 0.35 - share
	var critical := smoothstep(0.0, 0.035, deficit) * (0.45 + 0.55 * clampf(deficit / 0.21, 0.0, 1.0))
	w.damage_edge.material.set_shader_parameter("critical", critical)
	w.damage_edge.visible = critical > 0.0 or (u.damage_fade != null and u.damage_fade.is_running())
	w.hp.text = str(ceili(hp))
	w.hp.add_theme_color_override("font_color", Color("#d9a59a") if share < 0.3 else Style.CREAM)
	var shield := bool(s.get("shield", false))
	w.health.outline = Color("#9fe6ee") if shield else Color(0, 0, 0, 0)
	w.shield_tag.visible = shield
	w.health.set_value(share, Color("#c99387") if share < 0.3 else Style.VITAL)
	var rush: bool = u.mode == "boss_rush"
	var active_laser := float(s.get("x_time", 0.0))
	var laser_duration := maxf(0.01, float(s.get("x_duration", 6.0)))
	var cd := float(s.get("dodge_cd", 0.0))
	w.slots[0].set_state(1.0 - clampf(cd / preload("res://dodge_action.gd").COOLDOWN, 0.0, 1.0) if cd > 0.03 else 1.0, cd, false)
	for i in 2:
		var remaining := maxf(0, float(s.get("q_cd" if i == 0 else "e_cd", 0.0)))
		if not rush and i==0 and s.get("anchor_live",false): remaining=0
		w.slots[i + 1].set_state(1.0 - remaining / (10.0 if rush else (8.0 if i==0 else float(s.get("e_cycle",11.0)))) if remaining > 0.02 else 1.0, remaining, false)
	var pressure := float(s.get("ult", 0.0))
	var meter := active_laser / laser_duration if active_laser > 0.0 else pressure / 100.0
	w.slots[3].set_state(meter, 0.0, pressure >= 99.99 or active_laser > 0.0)
	if rush:
		_update_rush(s, w)
	else:
		_update_shooter(s, w)

func _update_shooter(s: Dictionary, w: Dictionary) -> void:
	for i in 4:
		w.slots[i].key=(["B","LB","RB","Y"] if u.gamepad else ["Shift","Q","E","X"])[i]
	if ready_time<=0: w.ready_label.text=""
	var relic:String=s.get("relic","")
	var special:SkillSlot=w.slots[4]
	if special.visible!=(relic!=""):
		var shift:=Vector2(-58 if relic!="" else 58,0)
		w.skill_tools.position+=shift
		w.skill_tools.set_meta("design_origin",Vector2(w.skill_tools.get_meta("design_origin"))+shift)
		special.visible=relic!=""
	if special.visible:
		special.insignia=relic
		special.key="↑" if u.gamepad else "C"
		var cd:=float(s.get("relic_cd",0.))
		special.set_state(1.-cd/float(preload("res://flood_relic.gd").FORMS[relic][3]),cd,cd<=0.)
	var q:SkillSlot=w.slots[1]
	var charges:=1 if s.get("anchor_live",false) else (2 if float(s.get("q_cd",0.))<=0. else 0)
	if q.charges!=charges:
		q.charges=charges
		q.queue_redraw()
	var contract:Dictionary=s.get("contract",{})
	w.radar.task=contract
	w.task.visible=not contract.is_empty()
	if w.task.visible:
		var distance:=Vector2(contract.offset).length()
		var capture:bool=contract.event==1
		w.task_name.text="抢占泵站" if capture else "追猎金冠"
		w.deadline.text=u._time(contract.left)
		w.task_state.text=("守住泵站   %d%%"%int(contract.progress*100.) if capture and distance<=5. else "距目标 %d 米   ·   泵芯"%ceili(distance))
		w.task_bar.set_value(contract.progress if capture else 1.-contract.progress,Style.BRASS if capture else Color("#ff825e"))
	w.radar.contacts=s.get("radar",[])
	w.radar.allies=s.get("allies",[])
	w.radar.zone_radius=s.get("night_circle",0.) if s.get("night_age",-1.)>=0. else 0.
	w.radar.zone_center=s.get("night_offset",Vector2.ZERO)
	w.radar.queue_redraw()
	var day:=float(s.get("day_age",0.))
	var night:=float(s.get("night_age",-1.))
	var mist:=float(s.get("mist",0.))
	var show_trip:=not bool(s.get("training",false))
	var stage:=int(s.get("stage",0))
	var title:=str(s.get("map_name",""))
	var number:String=["第一夜","第二夜","第三夜"][stage]
	w.clock.text="夜战" if night>=0. or s.get("passage",false) else u._time(ceilf(float(s.get("day_left",240.))))
	w.wave.text="%s　%s" % [number,title] if show_trip else "试枪"
	w.shutter.visible=show_trip and (mist>.001 or bool(s.get("outside",false)) or (night>=0. and night<3.6))
	if s.get("passage",false):
		if w.shutter.get_index()!=u.stage.get_child_count()-1: w.shutter.move_to_front()
	elif w.shutter.get_index()!=0: u.stage.move_child(w.shutter,0)
	if w.shutter.visible:
		w.shutter.material.set_shader_parameter("mist",mist)
		w.shutter.material.set_shader_parameter("outside",float(s.get("outside",false)))
		w.shutter.material.set_shader_parameter("arrival",0. if night<0. else (1.-smoothstep(.25,3.55,night)))
	w.night_sign.visible=show_trip and night>=0. and night<3.6
	if w.night_sign.visible:
		w.night_caption.text=number+"　 / 　"+title
		w.night_sign.modulate.a=smoothstep(0.,.25,night)*(1.-smoothstep(2.35,3.6,night))
		w.night_sign.scale=Vector2.ONE*lerpf(1.19,1.,smoothstep(0.,.65,night))
	w.location.visible=show_trip and day<5.6 and not s.get("passage",false)
	if w.location.visible:
		w.location.modulate.a=smoothstep(0.,.42,day)*(1.-smoothstep(3.9,5.6,day))
		w.chapter_title.text=title
		w.chapter_number.text=number
	w.boss_title.text=str(s.get("boss_name",""))
	w.level.text = "%d 级" % int(s.get("level", 1))
	var xp := float(s.get("xp", 0.0))
	var target := maxf(1, float(s.get("xp_next", 8.0)))
	w.xp_left.text = "差 %d" % maxi(0, ceili(target - xp))
	w.xp_left.position.x = 12.0 + u.numerals.get_string_size(w.level.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	w.xp_bar.set_value(xp / target, Style.XP, xp / target >= 0.82)
	var rig: Dictionary = s.get("build", {})
	var entries: Array = []
	var primary := Builds.nozzle(rig)
	w.dial.sync(primary,Builds.mutation_points(rig,primary),Builds.element_x(rig)!="")
	var order: Array = Builds.ROUTES.duplicate()
	if not primary.is_empty():
		order.erase(primary)
		order.push_front(primary)
	for id in order:
		var n := Builds.points(id, rig)
		if n > 0:
			entries.append([id, n])
	w.mods.set_entries(entries)
	var strip_w := 0.0
	for e in entries:
		strip_w += 24.0 + (12.0 if int(e[1]) > 1 else 2.0)
	w.build_state.position.x = strip_w + 8.0
	w.build_state.text = str(s.get("water_status", ""))
	var sight: Sight = w.sight
	var ads := bool(s.get("aiming", false))
	var focus := clampf(float(s.get("water_focus", 0)), 0, 1)
	var full := ads and focus >= 0.99
	if full and not last_focus_full:
		sight.focus_flash = 1.0
	last_focus_full = full
	sight.scoped = ads
	sight.focus = focus
	sight.ammo = int(s.get("ammo", 24))
	sight.capacity = maxi(1, int(s.get("capacity", 24)))
	sight.reload = float(s.get("reload_progress", -1.0))
	sight.missed=s.get("mistimed",false)
	sight.boost=s.get("boost",0.)
	sight.endless = s.get("spraying_beam", false)
	sight.queue_redraw()
	var boss_max := float(s.get("boss_max", 0.0))
	var boss_hp := float(s.get("boss_hp", 0.0))
	w.boss.visible = boss_max > 0.0 and boss_hp > 0.0
	if w.boss.visible:
		w.boss_fill.set_value(boss_hp / maxf(1, boss_max), Style.BOSS_LIFE)

func _update_rush(s: Dictionary, w: Dictionary) -> void:
	var boss_max := float(s.get("boss_max", 0.0))
	var boss_hp := float(s.get("boss_hp", 0.0))
	var opened := bool(s.get("deathblow_open", false))
	var executing := bool(s.get("executing", false))
	var rest := float(s.get("boss_rest", 0.0))
	w.boss.visible = boss_max > 0.0 and (boss_hp > 0.0 or opened or executing)
	w.round.text = "%d / %d" % [maxi(int(s.get("boss_index", 1)), 1), int(s.get("boss_total", u.DuelBook.ROSTER.size()))]
	w.boss_title.text = str(s.get("boss_name", ""))
	w.boss_fill.set_value(boss_hp / maxf(1, boss_max), Style.BOSS_LIFE)
	var pips: LifePips = w.life_pips
	var total := int(s.get("boss_max_lives", 0))
	var left := clampi(int(s.get("boss_lives", 0)), 0, total)
	if pips.total != total or pips.left != left:
		pips.total = total
		pips.left = left
		pips.queue_redraw()
	var enemy := clampf(float(s.get("boss_posture", 0.0)) / maxf(1.0, float(s.get("boss_max_posture", 1.0))), 0.0, 1.0)
	w.boss_posture.set_value(1.0 if opened else enemy, Color("#ffe2a0") if opened else (Style.POSTURE_HOT if enemy >= 0.8 else Style.POSTURE), opened)
	var own := clampf(float(s.get("posture", 0.0)) / maxf(1.0, float(s.get("max_posture", 1.0))), 0.0, 1.0)
	var stagger := float(s.get("player_stagger", 0.0))
	var broken := stagger > 0.0 or str(s.get("guard_state", "")) == "broken"
	w.posture.set_value(1.0 if broken else own, Style.POSTURE_HOT if broken or own >= 0.8 else Style.POSTURE, own >= 0.8 or broken)
	w.posture_note.text = "崩势" if broken else ""
	var beats:=int(s.get("counter_beats",0))
	w.counter.text="反击命中" if s.get("counter_flash",0.)>0. else ("左键  ·  破防反击" if beats==3 else ("反击    %d / 3"%beats if beats>0 else ""))
	var stance := str(s.get("boss_state", "approach"))
	w.beats.show_beats(s.get("boss_pattern", []) if stance in ["stance", "combo"] and not opened else [], int(s.get("boss_beat", -1)))
	var opening := ""
	if rest > 0.0:
		opening = "下一场　%.0f" % ceilf(rest)
	elif stance == "opening" and not opened:
		opening = "收势　反击" + (" ×1.50" if s.get("boss_clean", false) else " ×1.25")
	elif stance == "phase":
		opening = str(s.get("boss_phase_name", ""))
	w.opening.text = opening
	var steps := clampi(int(s.get("combo", 0)), 0, 4)
	if w.combo.steps != steps:
		w.combo.steps = steps
		w.combo.queue_redraw()
	w.lock_note.text = "已锁定" if s.get("target_locked", false) else ""
	var pin: TargetPin = w.lock_pin
	var in_reach := bool(s.get("deathblow_ready", false))
	var window := clampf(float(s.get("deathblow_time", 0.0)) / Posture.OPEN_SECONDS, 0.0, 1.0)
	if pin.opened != opened or pin.in_reach != in_reach or not is_equal_approx(pin.window, window):
		pin.opened = opened
		pin.in_reach = in_reach
		pin.window = window
		pin.queue_redraw()
	w.deathblow_prompt.visible = opened and not executing
	w.deathblow_prompt.text = "左键　处决" if in_reach else "靠近处决"
	if not pin.visible and w.deathblow_prompt.visible:
		w.deathblow_prompt.position = Vector2(540, 600)

func tick(delta: float) -> void:
	if u.page != "hud":
		return
	var w: Dictionary = u.widgets
	u.stage.modulate.a = move_toward(u.stage.modulate.a, fade_target, delta * 5.0)
	for key in ["health", "boss_fill", "posture", "boss_posture"]:
		if w.has(key):
			w[key].settle(delta)
	if w.has("sight") and w.sight.focus_flash > 0.0:
		w.sight.focus_flash = maxf(0.0, w.sight.focus_flash - delta * 3.0)
		w.sight.queue_redraw()
	if w.has("tell") and not w.tell.cue.is_empty():
		w.tell.born += delta
		w.tell.queue_redraw()
	if ready_time > 0.0 and w.has("slots"):
		ready_time = maxf(0.0, ready_time - delta)
		var ult: SkillSlot = w.slots[3]
		ult.pulse = 0.5 + 0.5 * sin(ready_time * 9.0) if ready_time > 0.0 else 0.0
		ult.queue_redraw()
		w.ready_label.modulate.a = minf(1.0, ready_time * 2.0)
		if ready_time <= 0.0:
			w.ready_label.text = ""

func signal_ready() -> void:
	if u.page != "hud" or not u.widgets.has("ready_label"):
		return
	u.widgets.ready_label.text = "满压"
	ready_time = 2.2

func set_water_impact(hit: float, killed: float) -> void:
	if u.page != "hud" or not u.widgets.has("sight"): return
	var sight: Sight = u.widgets.sight
	var h := clampf(hit / 0.16, 0, 1)
	var k := clampf(killed / 0.24, 0, 1)
	if sight.hit_pulse != h or sight.kill_pulse != k:
		sight.hit_pulse = h
		sight.kill_pulse = k
		sight.queue_redraw()

func set_aim_state(hot: bool, danger: Vector2, target_name: String = "") -> void:
	if u.page != "hud" or not u.widgets.has("sight"): return
	var sight: Sight = u.widgets.sight
	u.widgets.target_name.text = "" if u.mode == "boss_rush" else target_name
	if sight.on_target != hot or not sight.danger.is_equal_approx(danger):
		sight.on_target = hot
		sight.danger = danger
		sight.queue_redraw()

func set_guard_state(threat: Dictionary, bearing := Vector2.ZERO) -> void:
	if u.page != "hud" or not u.widgets.has("tell"): return
	var sight: Sight = u.widgets.sight
	var key := str(threat.get("cue", ""))
	if u.latest.get("deathblow_open", false) or u.latest.get("executing", false):
		key = ""
	var tell: TellMark = u.widgets.tell
	var value := -1.0
	if not key.is_empty():
		value = clampf(float(threat.get("remaining", 0.10)) / maxf(0.001, float(threat.get("window", 0.30))), 0, 1)
		var id := "%s/%s" % [str(threat.get("name", "")), key]
		if tell.cue != key or id != last_tell:
			tell.born = 0.0
			tell_counts[key] = int(tell_counts.get(key, 0)) + 1
			last_tell = id
		# The key prompt rides along only for the first few warnings of a run.
		tell.hint = ("右键" if key == "red" else "Shift") if int(tell_counts.get(key, 0)) <= 2 else ""
	else:
		last_tell = ""
	if tell.cue != key or not is_equal_approx(tell.remaining, value):
		tell.cue = key if key in ["red", "blue"] else ""
		tell.remaining = value
		tell.queue_redraw()
	var blue := key == "blue"
	if sight.tell != value or sight.blue != blue or not sight.guard_bearing.is_equal_approx(bearing):
		sight.blue = blue
		sight.guard_bearing = bearing
		sight.tell = value if key in ["red", "blue"] else -1.0
		sight.queue_redraw()

func build_burst_frame() -> void:
	u.cinema = Control.new()
	u.cinema.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u.cinema.size = Vector2(1280, 720)
	u.add_child(u.cinema)
	u.cinema_plate = u._rect(u.cinema, Rect2(0, 0, 1280, 720), Color.WHITE)
	u.cinema_grade.shader = preload("res://burst_grade.gdshader")
	u.cinema_plate.material = u.cinema_grade
	u.cinema_top = u._rect(u.cinema, Rect2(0, 0, 1280, 36), Color("#070b0a"))
	u.cinema_bottom = u._rect(u.cinema, Rect2(0, 665, 1280, 55), Color("#070b0a"))
	film_ink = Control.new()
	film_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u._place(film_ink, u.cinema, Rect2(51, 635, 360, 70))
	var title: Label = u._label(film_ink, Rect2(12, 0, 340, 69), "逆流断潮", 34, Style.CREAM, true)
	title.add_theme_font_override("font", u.display_font)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color("#070b0a"))
	u.cinema.visible = false

func set_burst_progress(p: float, deathblow: bool = false) -> void:
	if u.page != "hud": return
	var active := p >= 0.0
	# The HUD steps aside for close-ups instead of blinking off.
	fade_target = 0.0 if active else 1.0
	u.cinema.visible = active
	if not active: return
	u.cinema_plate.visible = not deathblow
	film_ink.visible = not deathblow
	if deathblow:
		var bars := smoothstep(0.0, 0.13, p) * (1.0 - smoothstep(0.80, 1.0, p))
		u.cinema_top.position.y = u.cinema_plate.position.y - 36.0 + 28.0 * bars
		u.cinema_bottom.position.y = u.cinema_plate.position.y + u.cinema_plate.size.y - 28.0 * bars
		return
	u.cinema_grade.set_shader_parameter("phase", p)
	var weight := (1.0 - smoothstep(0.89, 1.0, p)) * (0.58 + 0.42 * smoothstep(0, 0.055, p))
	u.cinema_top.position.y = u.cinema_plate.position.y - 36.0 * (1.0 - weight)
	u.cinema_bottom.position.y = u.cinema_plate.position.y + u.cinema_plate.size.y - 55.0 * weight
	film_ink.position = Vector2(42 + 18.0 * smoothstep(0, 0.105, p), 642.0)
	film_ink.modulate.a = smoothstep(0.015, 0.10, p) * (1.0 - smoothstep(0.62, 0.90, p))

func set_target_lock(locked: bool, screen_uv: Vector2, has_boss_projection := false) -> void:
	if u.page != "hud" or not u.widgets.has("lock_pin"): return
	var pin: Control = u.widgets.lock_pin
	var opened: bool = u.latest.get("deathblow_open", false)
	pin.visible = (locked or (has_boss_projection and opened)) and Rect2(0, 0, 1, 1).has_point(screen_uv)
	u.widgets.sight.locked = locked
	if pin.visible:
		var area: Rect2 = u.get_viewport().get_visible_rect()
		var center := area.position + area.size * screen_uv
		var at: Vector2 = (center - u.stage.position) / u.stage.scale
		pin.position = at - pin.size * 0.5
		var prompt: Label = u.widgets.deathblow_prompt
		prompt.position = at + Vector2(-100, 22)
