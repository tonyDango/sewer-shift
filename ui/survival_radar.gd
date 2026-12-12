extends Control

var task:Dictionary={}

var contacts: Array=[]
var allies: Array=[]
var zone_center:=Vector2.ZERO
var zone_radius:=0.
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
	if zone_radius>0.:
		var prev:=Vector2.ZERO
		for step in 81:
			var p:=c+(zone_center+Vector2.RIGHT.rotated(step*TAU/80.)*zone_radius)*(r-5)/RANGE
			if step>0 and c.distance_to(prev)<=r-4 and c.distance_to(p)<=r-4:
				draw_line(prev,p,Color("#e7c1ff"),2.,true)
			prev=p
	for contact in contacts:
		var p: Vector2=c+(Vector2(contact[0])/RANGE).limit_length(1)*(r-5)
		if contact[1]==4:
			draw_colored_polygon(PackedVector2Array([p+Vector2.UP*4,p+Vector2.RIGHT*4,p+Vector2.DOWN*4,p+Vector2.LEFT*4]),Color("#ffca67"))
		elif contact.size()>2 and contact[2]:
			draw_polyline(PackedVector2Array([p+Vector2(-3,2),p+Vector2(0,-2),p+Vector2(3,2)]),Color("#a9f7f4"),1.8,true)
		else: draw_circle(p,2.2,Color("#ff9776"),true,-1,true)
	if not task.is_empty():
		var p:Vector2=c+(Vector2(task.offset)/RANGE).limit_length(1.)*(r-8)
		var gold:=Color("#ffda61")
		if task.event==1: draw_arc(p,5.*(r-5)/RANGE,0,TAU,32,Color(gold,.65),1.5,true)
		draw_circle(p,7.,Color("#0b161e"),true,-1,true)
		for i in 4:
			var d:=Vector2.RIGHT.rotated(i*PI*.5)
			draw_line(p+d*2,p+d*6,gold,2.8,true)
		draw_circle(p,3.,gold,true,-1,true)
	for ally in allies:
		var pos:Vector2=c+(Vector2(ally[0])/RANGE).limit_length(1)*(r-5)
		draw_circle(pos,4.5,Color("#15242a"),true,-1,true)
		if ally[2]:
			draw_line(pos-Vector2.RIGHT*3,pos+Vector2.RIGHT*3,ally[1],2,true)
			draw_line(pos-Vector2.UP*3,pos+Vector2.UP*3,ally[1],2,true)
		else: draw_rect(Rect2(pos-Vector2(2.6,2.6),Vector2(5.2,5.2)),ally[1])
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6),c+Vector2(4.5,4.5),c+Vector2(0,2.5),c+Vector2(-4.5,4.5)]),Color("#e7ffe9"))
