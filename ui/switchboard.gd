extends Control
## Backing plates and engraved pictograms for the station's two switchboards.
const Style = preload("res://ui/pump_style.gd")
var settings := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,size)
	Style.ink(self,Style.blob(bounds,13,37,0.8),Color("#204f49"),Style.INK,4,Vector2(7,9))
	for x in [14.0,size.x-14.0]:
		for y in [14.0,size.y-14.0]:
			var p := Vector2(x,y)
			draw_circle(p,4,Color("#102321"))
			draw_circle(p-Vector2.ONE,3,Color("#c8ab77"))
			draw_line(p-Vector2(2,-1),p+Vector2(1,-2),Style.INK,1.2,true)
	if settings:
		var paper := Rect2(528,100,396,382)
		Style.ink(self,Style.blob(paper,6,13,0.7),Color("#e8d6a9"),Style.INK,3,Vector2(4,5))
		for x in [550,899]:
			draw_circle(Vector2(x,115),3,Color("#705a3f"))
		for y in [257,365]:
			draw_dashed_line(Vector2(550,y),Vector2(901,y),Color("#a89978"),1.3,6)
		draw_line(Vector2(26,75),Vector2(size.x-26,75),Color("#749788"),1.4,true)
		for y in [210,289,368]:
			draw_line(Vector2(32,y),Vector2(495,y),Color("#416960"),1.2,true)
		for i in 9:
			draw_line(Vector2(32+i*9,511),Vector2(42+i*9,498),Color("#83ac95"),3,true)
	else:
		draw_rect(Rect2(20,20,7,size.y-40),Color("#102d2b"))
		for i in 6:
			draw_line(Vector2(size.x-84+i*9,19),Vector2(size.x-78+i*9,13),Color("#a3b8a2"),2,true)
