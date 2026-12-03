extends Control

const RED := Color("#ff926e")
const BLUE := Color("#8cd9ff")
const IVORY := Color("#eadbbb")
const DARK := Color("#17221ef2")
var pattern: Array = []
var beat := -1

func show_beats(next: Array, current: int) -> void:
	visible = not next.is_empty()
	if pattern == next and beat == current:
		return
	pattern = next.duplicate()
	beat = current
	queue_redraw()

func _draw() -> void:
	var start := size.x*0.5 - (pattern.size()-1)*19.0
	for i in pattern.size():
		var p := Vector2(start+i*38.0,15.0)
		var cue := str(pattern[i])
		var tint := RED if cue=="red" else (BLUE if cue=="blue" else IVORY)
		if i!=beat:
			tint=tint.lerp(Color("#726f64"),0.60 if i<beat else 0.36)
		if i<pattern.size()-1:
			draw_line(p+Vector2(10,0),p+Vector2(28,0),DARK,3)
			draw_line(p+Vector2(11,0),p+Vector2(27,0),IVORY.darkened(0.45),1)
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
