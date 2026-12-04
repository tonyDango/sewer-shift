extends Control

# Nozzle marks for the six water circuits plus field supplies. Each mark has
# its own outline shape and colour so it still reads at HUD size (18-24 px):
#   贯流 perforated nozzle in a long hexagon, 焰炬 forked flame tongue in a
#   shield, 霜针 crystalline needle tip in a diamond, 冲泵 piston head in a
#   chamfered square, 凝网 three-node net in a hexagon, 潜望 lens in a circle.
const INKS := {"bore":Color("#1d6a76"), "ember":Color("#a2461c"), "frost":Color("#2e5f95"), "ram":Color("#8a5d12"), "foam":Color("#5f4588"), "optic":Color("#4f6a1f"), "service":Color("#5e5a4a"), "plunger":Color("#7a4a3a")}
const ENAMELS := {"bore":Color("#6fd9e8"), "ember":Color("#ff9550"), "frost":Color("#b4dcff"), "ram":Color("#f2c15a"), "foam":Color("#c9a8ff"), "optic":Color("#c4e47c"), "service":Color("#e3d8bb"), "plunger":Color("#f0bf9c")}
const NAMES := {"bore":"贯流", "ember":"焰炬", "frost":"霜针", "ram":"冲泵", "foam":"凝网", "optic":"潜望", "service":"补给", "plunger":"双搋"}
const ACTIONS := {"bore":"穿透", "ram":"突进扇射", "foam":"标记跳电", "ember":"点燃", "frost":"冻结碎冰", "optic":"聚焦狙击", "service":"补给", "plunger":"近战"}

var route := ""
var on_dark := true
var lit := true

static func ink(id: String, dark: bool) -> Color:
	return (ENAMELS if dark else INKS).get(id, Color("#e3d8bb") if dark else Color("#5e5a4a"))

func set_route(id: String, dark: bool = true) -> void:
	if id == route and on_dark == dark:
		return
	route = id
	on_dark = dark
	queue_redraw()

func set_lit(value: bool) -> void:
	if lit != value:
		lit = value
		queue_redraw()

static func outline(id: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match id:
		"bore":
			pts = PackedVector2Array([Vector2(3,24),Vector2(12,10),Vector2(36,10),Vector2(45,24),Vector2(36,38),Vector2(12,38)])
		"ember":
			pts = PackedVector2Array([Vector2(6,6),Vector2(42,6),Vector2(42,26),Vector2(24,45),Vector2(6,26)])
		"frost":
			pts = PackedVector2Array([Vector2(24,1),Vector2(47,24),Vector2(24,47),Vector2(1,24)])
		"ram":
			pts = PackedVector2Array([Vector2(11,4),Vector2(37,4),Vector2(44,11),Vector2(44,37),Vector2(37,44),Vector2(11,44),Vector2(4,37),Vector2(4,11)])
		"foam":
			for i in 6:
				pts.append(Vector2(24,24) + Vector2.UP.rotated(TAU * i / 6.0 + PI / 6.0) * 22.5)
		"plunger":
			pts = PackedVector2Array([Vector2(14,3),Vector2(34,3),Vector2(42,11),Vector2(42,45),Vector2(6,45),Vector2(6,11)])
		_:
			for i in 20:
				pts.append(Vector2(24,24) + Vector2.RIGHT.rotated(TAU * i / 20.0) * 21.5)
	return pts

func _l(points: Array, c: Color, w: float) -> void:
	draw_polyline(PackedVector2Array(points), c, w, true)

func _draw() -> void:
	if not ENAMELS.has(route):
		return
	var extent := minf(size.x, size.y)
	draw_set_transform((size - Vector2.ONE * extent) * 0.5, 0.0, Vector2.ONE * extent / 48.0)
	var accent := ink(route, true)
	if not lit:
		accent = accent.lerp(Color("#5d625a"), 0.6)
	var ground := Color("#0d1413") if on_dark else Color("#1a2421")
	var shape := outline(route)
	var sticker := PackedVector2Array()
	for v in shape:
		sticker.append(Vector2(24, 24) + (v - Vector2(24, 24)) * 1.13 + Vector2(1.2, 1.8))
	draw_colored_polygon(sticker, Color("#081110"))
	draw_colored_polygon(shape, ground)
	var ring := shape.duplicate()
	ring.append(shape[0])
	draw_polyline(ring, accent, 3.2, true)
	var a := accent
	match route:
		"bore":
			# Perforated nozzle: a tapered barrel with three bore holes and the jet line through it.
			draw_colored_polygon(PackedVector2Array([Vector2(11,18),Vector2(27,16),Vector2(33,20),Vector2(33,28),Vector2(27,32),Vector2(11,30)]), a)
			for x in [15.5, 21.0, 26.5]:
				draw_circle(Vector2(x,24), 2.2, ground, true, -1, true)
			_l([Vector2(34,24),Vector2(42,24)], a, 2.4)
			_l([Vector2(38,21),Vector2(42,24),Vector2(38,27)], a, 2.0)
		"ember":
			# Forked flame tongue.
			draw_colored_polygon(PackedVector2Array([Vector2(24,40),Vector2(15,33),Vector2(14,24),Vector2(18,15),Vector2(20,22),Vector2(23,11),Vector2(25,20),Vector2(30,9),Vector2(31,20),Vector2(34,16),Vector2(35,26),Vector2(33,34)]), a)
			draw_colored_polygon(PackedVector2Array([Vector2(24,36),Vector2(20,31),Vector2(21,25),Vector2(24,28),Vector2(27,24),Vector2(28,31)]), ground)
		"frost":
			# Crystalline needle tip with two splinters.
			draw_colored_polygon(PackedVector2Array([Vector2(24,7),Vector2(29,22),Vector2(24,41),Vector2(19,22)]), a)
			_l([Vector2(24,9),Vector2(24,39)], ground, 1.4)
			_l([Vector2(19,22),Vector2(29,22)], ground, 1.2)
			for s in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(24+s*9,18),Vector2(24+s*14,22),Vector2(24+s*9,27),Vector2(24+s*7,22)]), a)
		"ram":
			# Piston head driving forward.
			draw_rect(Rect2(10,16,14,16), a)
			draw_rect(Rect2(24,12,8,24), a)
			_l([Vector2(35,14),Vector2(40,24),Vector2(35,34)], a, 2.6)
			for y in [20.0, 28.0]:
				_l([Vector2(12,y),Vector2(21,y)], ground, 1.4)
		"foam":
			# Three-node net.
			var p := [Vector2(14,30),Vector2(24,13),Vector2(34,30)]
			_l([p[0],p[1],p[2],p[0]], a, 2.2)
			_l([p[0],Vector2(24,36),p[2]], a, 1.6)
			for v in p:
				draw_circle(v, 4.2, a, true, -1, true)
				draw_circle(v, 1.6, ground, true, -1, true)
		"optic":
			# Periscope lens.
			draw_arc(Vector2(24,24), 10.5, 0, TAU, 32, a, 2.4, true)
			for d in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				_l([Vector2(24,24)+d*5.0, Vector2(24,24)+d*15.0], a, 2.0)
			draw_circle(Vector2(24,24), 2.4, a, true, -1, true)
		"plunger":
			# A plunger: rubber bell on a short handle.
			_l([Vector2(24,10),Vector2(24,28)], a, 3.2)
			draw_colored_polygon(PackedVector2Array([Vector2(13,40),Vector2(14,33),Vector2(18,28),Vector2(30,28),Vector2(34,33),Vector2(35,40)]), a)
			draw_circle(Vector2(24,9), 2.8, a, true, -1, true)
		"service":
			# Wrench.
			_l([Vector2(15,33),Vector2(29,19)], a, 4.2)
			draw_arc(Vector2(31,17), 6.0, -2.3, 2.0, 18, a, 3.2, true)
			draw_circle(Vector2(14,34), 2.8, a, true, -1, true)
	draw_set_transform(Vector2.ZERO)
