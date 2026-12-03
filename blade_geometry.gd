extends RefCounted

const SHEARS := 8
const HEADSMAN := 9
const CUTLASS := 10

static func profile(model: Node3D) -> int:
	return int(model.get_meta("edge_profile",model.get_meta("kind")))

# Positions on the sharpened edge, in grip space. The sickle uses the very
# same bevel profile as its visible mesh, including its curved, tapered tip.
static func edge(kind: int, hand: int, t: float) -> Vector3:
	var sign_x := -1.0 if hand==0 else 1.0
	match kind:
		SHEARS:
			return Vector3(sign_x*(0.11+0.20*t+0.04*sin(PI*t)),0.36+0.85*t,0.027*t)
		HEADSMAN:
			var belly := sin(PI*t)*smoothstep(0.18,0.59,t)
			return Vector3(-0.07-0.28*belly-0.19*t,0.30+1.07*t,0.035*t)
		CUTLASS:
			return Vector3(sign_x*(0.041+0.035*t+0.29*t*t),0.34+0.91*t,0.041*t)
	if kind==5:
		var arc := Vector3(sign_x*(0.04*t+0.39*sin(PI*t)),0.63*t,0.07*t)
		var tangent := Vector2(0.04+0.39*PI*cos(PI*t),0.63).normalized()
		var perpendicular := Vector3(sign_x*tangent.y,-tangent.x,0)
		var width := (0.031+0.082*sin(pow(t,0.81)*PI))*(1.0-smoothstep(0.72,1.03,t))
		return Vector3.UP*0.38+(arc+perpendicular*width)*1.24
	var spine := Vector3(-0.15*t*t,0.29+t*1.02,0.04*t)
	return spine+Vector3.LEFT*(0.096+0.098*sin(PI*t))*(1.0-smoothstep(0.76,1.0,t))

static func broadsword() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var t := i/18.0
		var u := (i+1)/18.0
		var a := edge(4,0,t)
		var b := edge(4,0,u)
		var back_a := Vector3(-0.15*t*t+0.026*(1.0-t),0.29+t*1.02,0.04*t)
		var back_b := Vector3(-0.15*u*u+0.026*(1.0-u),0.29+u*1.02,0.04*u)
		for side: float in [-1.0,1.0]:
			var ra := a.lerp(back_a,0.65)+Vector3.BACK*side*0.038*(1-t*.83)
			var rb := b.lerp(back_b,0.65)+Vector3.BACK*side*0.038*(1-u*.83)
			for tri: Array in [[a,b,ra],[ra,b,rb],[ra,rb,back_a],[back_a,rb,back_b]]:
				if side>0: tri.reverse()
				for vertex: Vector3 in tri: st.add_vertex(vertex)
	st.generate_normals()
	st.index()
	return st.commit()

static func glow_mesh(kind: int, hand: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var t := i/24.0
		var u := (i+1)/24.0
		var a := edge(kind,hand,t)
		var b := edge(kind,hand,u)
		var tangent := (b-a).normalized()
		var width := Vector3(tangent.y,-tangent.x,0).normalized()*0.045
		for p: Vector3 in [a-width,a+width,b+width,a-width,b+width,b-width]:
			st.add_vertex(p)
	return st.commit()

static func grip(model: Node3D, beat: int) -> Node3D:
	var kind := int(model.get_meta("kind"))
	if kind!=4 and kind!=5:
		return null
	var hand := beat%2 if kind==5 else 0
	var shoulder: Node3D = model.get_meta("appendages")[hand]
	return shoulder.get_meta("grip")
