extends Control

# Each circuit uses the same press mark on card stock, in the ledger and on the HUD.
const INKS := {"bore":Color("#155c64"), "ram":Color("#8b3e17"), "foam":Color("#603d7c")}
const ENAMELS := {"bore":Color("#84e1e7"), "ram":Color("#ffc17f"), "foam":Color("#dabcff")}
const NAMES := {"bore":"贯流", "ram":"冲泵", "foam":"凝网"}
const ACTIONS := {"bore":"穿透回水", "ram":"突进扇射", "foam":"标记连锁"}

var route := ""
var on_dark := false

static func ink(id: String, dark: bool) -> Color:
	return (ENAMELS if dark else INKS).get(id,Color("#e5d2a1") if dark else Color("#675e49"))

func set_route(id: String, dark: bool) -> void:
	if id==route and on_dark==dark:
		return
	route=id
	on_dark=dark
	queue_redraw()

func _line(points: Array, color: Color, width: float) -> void:
	draw_polyline(PackedVector2Array(points),color,width,true)

func _draw() -> void:
	if not INKS.has(route):
		return
	var extent := minf(size.x,size.y)
	draw_set_transform((size-Vector2.ONE*extent)*0.5,0.0,Vector2.ONE*extent/48.0)
	var accent := ink(route,on_dark)
	var stock := Color("#18303a") if on_dark else Color("#f5e7c5")
	var bounds := PackedVector2Array()
	match route:
		"bore":
			bounds=PackedVector2Array([Vector2(1,12),Vector2(11,5),Vector2(47,5),Vector2(47,36),Vector2(37,43),Vector2(1,43)])
		"ram":
			for i in 12:
				bounds.append(Vector2(24,24)+Vector2.UP.rotated(TAU*i/12.0)*22)
		"foam":
			for i in 6:
				bounds.append(Vector2(24,24)+Vector2.UP.rotated(TAU*i/6.0)*23)
	draw_colored_polygon(bounds,accent)
	var edge:=bounds.duplicate()
	edge.append(bounds[0])
	draw_polyline(edge,stock.darkened(0.33) if on_dark else accent.darkened(0.3),1.4,true)
	match route:
		"bore":
			_line([Vector2(9,27),Vector2(37,18)],stock,3.4)
			_line([Vector2(29,15),Vector2(38,18),Vector2(33,26)],stock,3.3)
			for x in [16,23]:
				_line([Vector2(x-2,15),Vector2(x+1,20)],stock,2.5)
				_line([Vector2(x+2,29),Vector2(x+4,33)],stock,2.5)
		"ram":
			_line([Vector2(14,32),Vector2(19,25),Vector2(23,29),Vector2(18,35)],stock,3.4)
			for target in [Vector2(19,12),Vector2(29,13),Vector2(36,21)]:
				_line([Vector2(23,23),target],stock,2.5)
		"foam":
			var a:=Vector2(13,27)
			var b:=Vector2(25,13)
			var c:=Vector2(34,29)
			_line([a,b,c,a],stock,2.4)
			for v in [a,b,c]:
				draw_circle(v,4.4,stock,true,-1,true)
				draw_circle(v,1.7,accent,true,-1,true)
