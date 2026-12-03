extends RefCounted

const START := [0.0,Vector3(-.095,-.39,.31),Vector3(-21,38,-8),Vector3(.11,-.42,.29),Vector3(24,35,8),Vector3(2,0,0),Vector3(0,-.051,0)]
const BODY := [
	START,
	[.11,Vector3(-.08,-.28,.38),Vector3(-30,51,-22),Vector3(.05,-.24,.43),Vector3(21,39,14),Vector3(14,-4,0),Vector3(0,-.20,0)],
	[.36,Vector3(-.20,-.32,.18),Vector3(-65,44,-42),Vector3(-.06,-.17,.41),Vector3(-7,28,30),Vector3(22,-8,0),Vector3(0,-.46,0)],
	[.62,Vector3(-.21,-.39,.22),Vector3(-70,26,-32),Vector3(.03,-.23,.45),Vector3(6,33,23),Vector3(13,5,0),Vector3(0,-.34,0)],
	[.84,Vector3(-.13,-.42,.32),Vector3(-34,36,-16),Vector3(.08,-.36,.36),Vector3(18,38,15),Vector3(8,3,0),Vector3(0,-.16,0)],
	[1.,START[1],START[2],START[3],START[4],START[5],START[6]]]

const GRIP := Vector3(.325,-.285,-.435)
const AIM := Vector3(.24,.49,-.84)
const HANDS := [
	[0.,GRIP,AIM,GRIP,AIM],
	[.13,Vector3(.265,-.25,-.40),Vector3(-.16,.46,-.77),Vector3(.27,-.27,-.41),Vector3(.02,.50,-.81)],
	[.38,Vector3(.093,-.42,-.37),Vector3(-.74,.48,-.52),Vector3(.38,-.45,-.31),Vector3(.68,.31,-.55)],
	[.64,Vector3(.19,-.41,-.37),Vector3(-.40,.46,-.68),Vector3(.43,-.41,-.30),Vector3(.53,.43,-.68)],
	[1.,GRIP,AIM,GRIP,AIM]]

static func lean(pose: Array, axis: Vector2, t: float) -> void:
	var weight := sin(PI*t)
	var chest: Vector3 = pose[4]
	chest.x += (12.0*axis.y)*weight
	chest.z -= 39.0*axis.x*weight
	var offset: Vector3 = pose[5]
	offset += Vector3(.115*axis.x,0,.13*axis.y)*weight
	pose[4] = chest
	pose[5] = offset

static func feet(side: float, axis: Vector2, t: float) -> Vector3:
	var leading := side*(axis.x if absf(axis.x)>.30 else axis.y)>0
	var stepped := sin(PI*clampf((t-(.04 if leading else .31))/(.53 if leading else .52),0,1))
	var push := sin(TAU*t)*(.10 if leading else -.09) + (.19 if leading else -.13)*sin(PI*t)
	return Vector3(axis.x*push,.20*stepped,axis.y*push)
