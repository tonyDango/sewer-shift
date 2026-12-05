extends Node3D

# The saddle origin follows the rider until the offside leg clears the cantle.
const Art = preload("res://cast.gd")
const BAY := Color("#78422f")
const SHADE := Color("#552f29")
const MANE := Color("#282124")
const LEATHER := Color("#52332b")
const BRASS := Color("#dfb66b")
const BLAZE := Color("#eddbb5")

var barrel: Node3D
var neck: Node3D
var tail: Node3D
var legs: Array = []
var bit: Node3D

func _init() -> void:
	barrel = Art._group(self, "Barrel", Vector3(0,1.27,0))
	# Elliptical cross-sections follow the withers, back, croup and tucked belly.
	var rings := [[-.89,-.02,.055,.16],[-.76,-.02,.27,.33],[-.52,-.01,.39,.44],
		[-.22,0,.39,.43],[.12,.02,.36,.40],[.44,.06,.34,.43],[.64,.08,.27,.37],[.72,.13,.1,.21]]
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(rings.size()-1):
		for k in 28:
			for corner in [[0,0],[1,0],[0,1],[0,1],[1,0],[1,1]]:
				var r: Array = rings[j+corner[0]]
				var a := TAU*(k+int(corner[1]))/28
				mesh.add_vertex(Vector3(float(r[2])*cos(a),float(r[1])+float(r[3])*sin(a),r[0]))
	mesh.generate_normals()
	Art._part(barrel,mesh.commit(),BAY,Vector3.ZERO)
	neck = Art._group(barrel,"Withers",Vector3(0,.16,.46))
	Art._orb(neck,BAY,Vector3(0,.24,.16),Vector3(.43,.98,.49),Vector3(.47,0,0))
	for j in 8:
		var u := j/7.0
		Art._orb(neck,MANE,Vector3(0,.07+.69*u,-.045+.39*u),Vector3(.16,.24,.21),Vector3(.4,0,0))
	var head := Art._group(neck,"Poll",Vector3(0,.66,.39))
	bit = Art._group(head,"BridleBit",Vector3(0,-.18,.45))
	Art._orb(head,BAY,Vector3(0,-.06,.16),Vector3(.32,.39,.56),Vector3(.29,0,0))
	Art._orb(head,SHADE,Vector3(0,-.16,.38),Vector3(.24,.24,.44),Vector3(.32,0,0))
	Art._orb(head,BLAZE,Vector3(0,.071,.255),Vector3(.061,.047,.33),Vector3(.40,0,0))
	Art._orb(head,LEATHER,Vector3(0,-.219,.534),Vector3(.257,.185,.205))
	for s in [-1.0,1.0]:
		Art._orb(head,BAY,Vector3(.105*s,.215,-.006),Vector3(.102,.30,.112),Vector3(-.21,0,-s*.19))
		Art._orb(head,SHADE,Vector3(.106*s,.235,.037),Vector3(.050,.165,.031),Vector3(-.21,0,-s*.19))
		Art._orb(head,MANE,Vector3(.14*s,.035,.16),Vector3(.043,.062,.080))
		Art._orb(head,BLAZE,Vector3(.16*s,.048,.182),Vector3(.013,.014,.014))
		Art._orb(head,MANE,Vector3(.105*s,-.192,.60),Vector3(.051,.042,.030))
		Art._rod(head,LEATHER,Vector3(.128*s,.15,-.04),Vector3(.127*s,-.20,.46),.033)
		Art._orb(head,BRASS,Vector3(.13*s,-.18,.45),Vector3.ONE*.052)
		Art._rod(barrel,LEATHER,Vector3(.30*s,.40,.02),Vector3(.405*s,-.12,.07),.046)
		Art._rod(barrel,BRASS,Vector3(.405*s,-.12,.07),Vector3(.405*s,-.20,.13),.036)
		Art._rod(barrel,BRASS,Vector3(.405*s,-.20,.13),Vector3(.405*s,-.20,-.05),.036)
		Art._rod(barrel,BRASS,Vector3(.405*s,-.20,-.05),Vector3(.405*s,-.12,.07),.036)
	Art._orb(barrel,Color("#884342"),Vector3(0,.327,-.055),Vector3(.84,.19,.90))
	for side in [-1.0,1.0]:
		var corner := Vector3(.347*side,.229,-.39)
		var mid := Vector3(.397*side,.211,-.11)
		Art._rod(barrel,BRASS,corner,mid,.025)
		Art._rod(barrel,BRASS,mid,Vector3(.335*side,.259,.22),.025)
	Art._orb(barrel,LEATHER,Vector3(0,.423,-.06),Vector3(.62,.13,.74))
	Art._orb(barrel,LEATHER,Vector3(0,.49,-.33),Vector3(.54,.18,.15))
	Art._orb(barrel,LEATHER,Vector3(0,.53,.22),Vector3(.21,.21,.13))
	Art._orb(barrel,BRASS,Vector3(0,.635,.22),Vector3(.13,.043,.10))
	tail = Art._group(barrel,"Tail",Vector3(0,.24,-.72))
	for j in 5:
		Art._orb(tail,MANE,Vector3((j-2)*.027,-.31,-.21-absf(j-2)*.016),Vector3(.105,.75-.030*absf(j-2),.13),Vector3(.35,0,(j-2)*.06))
	for front in [false,true]:
		for s in [-1.0,1.0]:
			var thigh := Art._group(barrel,"Foreleg" if front else "Hindleg",Vector3(.236*s,-.10,.47 if front else -.53))
			var knee := Art._group(thigh,"Carpus",Vector3(0,-.48,.02 if front else .14))
			var hock := Art._group(knee,"Fetlock",Vector3(0,-.44,-.025 if front else -.19))
			Art._orb(thigh,BAY,Vector3(0,-.13,0),Vector3(.235,.66,.29 if front else .42))
			Art._rod(thigh,BAY,Vector3.ZERO,knee.position,.14)
			Art._orb(knee,SHADE,Vector3.ZERO,Vector3(.135,.15,.14))
			Art._rod(knee,SHADE,Vector3.ZERO,hock.position,.103)
			Art._rod(hock,BLAZE,Vector3(0,.02,0),Vector3(0,-.14,.05),.10)
			Art._orb(hock,MANE,Vector3(0,-.145,.055),Vector3(.16,.13,.215))
			legs.append([thigh,knee,hock])

func gallop(seconds: float, strength: float) -> void:
	var phase := seconds*8.2
	barrel.position.y = 1.27+.038*sin(phase*2)*strength
	neck.rotation.x = (.05+.059*sin(phase*2))*strength
	tail.rotation = Vector3(-.17-.14*cos(phase),0,.12*sin(phase))
	for i in legs.size():
		var p: float = phase+[0.0,PI,PI+.30,.30][i]
		legs[i][0].rotation.x = (.34*sin(p))*strength
		legs[i][1].rotation.x = (.42*maxf(0,cos(p))*(1 if i<2 else -1))*strength
		legs[i][2].rotation.x = -.14*sin(p+.5)*strength
