extends Control

const RED := Color("#ff6a48")
const BLUE := Color("#5ccfff")
const IVORY := Color("#eadbbb")
const DARK := Color("#17221ef2")
var pattern: Array = []
var beat := -1
var printed := false

func show_beats(next: Array, current: int) -> void:
	visible = not next.is_empty()
	if pattern == next and beat == current:
		return
	pattern = next.duplicate()
	beat = current
	queue_redraw()

func _draw() -> void:
	if pattern.is_empty():
		return
	var spacing:=minf(38.0,(size.x-24.0)/maxi(1,pattern.size()-1))
	var start:=size.x*.5-(pattern.size()-1)*spacing*.5
	var icon_scale:=minf(1.0,spacing/27.0)
	for i in pattern.size():
		var p:=Vector2(start+i*spacing,15.0)
		var cue := str(pattern[i])
		var tint := RED if cue=="red" else (BLUE if cue=="blue" else IVORY)
		if not printed and i!=beat:
			tint=tint.lerp(Color("#726f64"),0.60 if i<beat else 0.36)
		if i<pattern.size()-1:
			draw_line(p,p+Vector2(spacing,0),DARK,2,true)
		draw_set_transform(p,0.0,Vector2.ONE*icon_scale)
		p=Vector2.ZERO
		draw_circle(p,11.0,DARK,true,-1,true)
		if cue=="red":
			draw_line(p+Vector2(-4,-5),p+Vector2(4,5),tint,2.5,true)
			draw_line(p+Vector2(4,-5),p+Vector2(-4,5),tint,2.5,true)
		elif cue=="blue":
			for k in [-3,3]:
				draw_polyline(PackedVector2Array([p+Vector2(k-2,-5),p+Vector2(k+2,0),p+Vector2(k-2,5)]),tint,2,true)
		else:
			draw_circle(p,3,tint)
		if i==beat:
			draw_arc(p,10,0,TAU,24,tint,2,true)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-4,17),p+Vector2(0,12),p+Vector2(4,17)]),tint)
		draw_set_transform(Vector2.ZERO)
