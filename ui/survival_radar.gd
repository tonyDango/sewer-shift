extends Control

var contacts: Array=[]
const RANGE := 42.0

func _draw() -> void:
	var c:=size*.5
	var r:=minf(c.x,c.y)-6
	var brass:=Color("#cca75e")
	draw_circle(c+Vector2(2,3),r+4,Color("#101b17cc"),true,-1,true)
	draw_circle(c,r,Color("#183731eb"),true,-1,true)
	draw_arc(c,r,0,TAU,72,brass,1.8,true)
	for i in 3:
		draw_arc(c,r*(i+1)/4.0,0,TAU,60,Color("#60978268"),1,true)
	for i in 16:
		var v:=Vector2.UP.rotated(i*TAU/16)
		draw_line(c+v*(r-4),c+v*r,brass if i%4==0 else Color("#719580"),1,true)
	draw_colored_polygon(PackedVector2Array([c,c+Vector2(-.32,-.94)*r,c+Vector2(.32,-.94)*r]),Color("#e2f5bb13"))
	for contact in contacts:
		var p: Vector2=c+(Vector2(contact[0])/RANGE).limit_length(1)*(r-5)
		if contact[1]==4:
			draw_colored_polygon(PackedVector2Array([p+Vector2.UP*4,p+Vector2.RIGHT*4,p+Vector2.DOWN*4,p+Vector2.LEFT*4]),Color("#ffca67"))
		elif contact.size()>2 and contact[2]:
			draw_polyline(PackedVector2Array([p+Vector2(-3,2),p+Vector2(0,-2),p+Vector2(3,2)]),Color("#a9f7f4"),1.8,true)
		else: draw_circle(p,2.2,Color("#ff9776"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6),c+Vector2(4.5,4.5),c+Vector2(0,2.5),c+Vector2(-4.5,4.5)]),Color("#e7ffe9"))
