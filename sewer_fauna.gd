extends RefCounted

const Cast=preload("res://cast.gd")
const Moves=preload("res://enemy_moves.gd")
const CRAB=8
const GNAT=9
const MOTH=10
const MINER=11
const EEL=12
const MEDIC=13
const HOWITZER=14
const KITE=15
const WARDEN=16
const RAY=17
const HEART=18
const DREDGER=19
const SIREN=20
const BOSSES=[WARDEN,RAY,HEART]
# Fighting body, model, name, vitality multiplier, movement multiplier, hover height, attack reach.
const SPEC={
	DREDGER:[6,6,"拖链疏浚车",1.28,.84,0.,16.],
	SIREN:[3,0,"虹吸水母",1.64,.9,4.85,14.5],
	CRAB:[2,0,"滤壳横蟹",.68,1.35,0.,7.8],
	GNAT:[1,1,"铜翅针蝇",1.45,1.05,3.65,10.5],
	MOTH:[3,3,"孢灯夜蛾",1.15,.95,5.05,14.0],
	MINER:[5,0,"浮雷工螺",1.18,.9,0.,9.0],
	EEL:[1,1,"刮泥鳗",2.1,1.15,0.,7.3],
	MEDIC:[3,0,"补液灯笼",1.2,.86,0.,12.0],
	HOWITZER:[6,6,"砂砾炮背",1.16,.83,0.,15.0],
	KITE:[7,3,"巡风锯鳐",1.1,1.1,4.3,12.5],
	WARDEN:[4,2,"铸闸蟹将",.83,1.04,0.,12.0],
	RAY:[4,3,"逆风灯鳐",.92,1.29,5.9,16.0],
	HEART:[4,4,"吞城总泵",1.25,1.09,0.,16.0]
}
const C=Moves.Form.CONE
const R=Moves.Form.RING
const D=Moves.Form.LANE
const S=Moves.Form.SHOCKWAVE
const B=Moves.Form.BOLT
const F=Moves.Form.FAN
const J=Moves.Form.STREAM
# The same wind-up always leads to the same attack. Crossfire, mines and shells
# are independent hazards left in the arena after their owner recovers.
const MOVES={
	"comb":["交错清障","bore",2.6,.8,[[.97,F,11.,.2,.91,Moves.Guard.BASIC],[1.67,F,11.,.2,.88,Moves.Guard.BASIC]],"comb"],
	"leech":["回流脐带","spit",3.,.8,[[1.15,B,12.,0.,.89,Moves.Guard.BASIC]],"leech"],
	"claws":["闸钳双扣","cut",1.7,.55,[[.67,C,2.6,82,.82,Moves.Guard.BASIC],[1.17,C,3.1,88,.92,Moves.Guard.BASIC]]],
	"sideslip":["侧行封路","dash",1.8,.5,[[.76,D,2.1,1.05,1.0,Moves.Guard.BASIC]]],
	"sting":["折翼点射","spit",2.1,.45,[[.66,B,10.,0.,.73,Moves.Guard.BASIC],[1.04,B,11.,0.,.62,Moves.Guard.BASIC]]],
	"dive":["落针俯冲","vault",2.,.8,[[1.04,R,2.55,0.,1.08,Moves.Guard.BASIC]]],
	"spores":["孢灯落雨","spit",2.9,.6,[[.91,B,9.,0.,.78,Moves.Guard.BASIC]],"mortar"],
	"mine":["暗渠浮雷","stamp",3.0,.48,[[.79,R,2.,0.,.86,Moves.Guard.BASIC]],"mine"],
	"eel":["掠地剃刀","bore",1.62,.65,[[.64,D,1.9,.84,.87,Moves.Guard.BASIC],[1.02,C,2.0,100,.63,Moves.Guard.BASIC]]],
	"heal":["回收输液","spit",3.3,.8,[[1.2,B,7.,0.,.8,Moves.Guard.BASIC]],"heal"],
	"fan":["分水梳弹","spit",1.95,.48,[[.81,F,8.,.25,.83,Moves.Guard.BASIC]]],
	"shell":["砂炮抛射","stamp",2.7,.65,[[1.08,B,10.,0.,1.08,Moves.Guard.BASIC]],"mortar"],
	"wing":["双翼扫渠","spit",2.35,.72,[[.77,F,8.9,.29,.76,Moves.Guard.BASIC],[1.35,F,9.6,.18,.74,Moves.Guard.BASIC]]],
	"press":["合闸三钳","royal",1.65,.79,[[.70,C,3.2,73,.83,Moves.Guard.BASIC],[1.22,C,3.7,91,.89,Moves.Guard.BASIC],[1.98,S,10.4,6.6,.88,Moves.Guard.BASIC]]],
	"tram":["重钳开道","bore",2.1,.74,[[.99,D,2.1,1.4,1.14,Moves.Guard.BASIC],[1.59,C,3.3,93,.79,Moves.Guard.BASIC]]],
	"quake":["铸铁双震","stamp",2.65,.7,[[.90,S,10.5,6.1,.87,Moves.Guard.BASIC],[1.99,S,12.2,7.6,.93,Moves.Guard.BASIC]]],
	"bombard":["巡空布雷","spit",2.65,.68,[[.95,B,10.,0.,.87,Moves.Guard.BASIC]],"carpet"],
	"plunge":["断翼坠潮","vault",2.2,.94,[[1.27,R,3.65,0.,1.1,Moves.Guard.BASIC],[1.80,S,8.4,7.2,.85,Moves.Guard.BASIC]]],
	"refract":["三叉折流","spit",2.0,.72,[[.78,F,9.,.29,.85,Moves.Guard.BASIC],[1.30,F,11.,.15,.72,Moves.Guard.BASIC],[1.82,B,13.,0.,.80,Moves.Guard.BASIC]]],
	"siphon":["逆压虹吸","stamp",2.4,.72,[[.98,R,7.,0.,.65,Moves.Guard.BASIC],[2.12,S,12.0,7.0,.9,Moves.Guard.BASIC]],"suction"],
	"cross":["十字泄压","spit",2.2,.76,[[.88,F,10.,.25,.78,Moves.Guard.BASIC],[1.68,F,11.,.20,.85,Moves.Guard.BASIC]],"cross"],
	"breach":["总闸破城","bore",2.35,.86,[[.93,D,3.,1.38,1.17,Moves.Guard.BASIC],[1.43,C,4.1,105,.85,Moves.Guard.BASIC],[2.13,S,12.4,7.3,1.0,Moves.Guard.BASIC]]],
	"rain":["决堤弹幕","stamp",2.7,.7,[[1.03,B,10.,0.,.82,Moves.Guard.BASIC]],"carpet"],
	"scour":["高压扫膛","spit",2.48,1.34,[[.98,J,16.,.53,1.1,Moves.Guard.BASIC]]],
	"last":["过载三震","stamp",2.8,.94,[[.81,S,9.,5.3,.82,Moves.Guard.BASIC],[1.78,S,11.,7.3,.82,Moves.Guard.BASIC],[2.97,S,15.,8.3,1.03,Moves.Guard.BASIC]]],
}
const SETS={
	DREDGER:["comb","quake"], SIREN:["leech","wing"],
	CRAB:["claws","sideslip"], GNAT:["sting","dive"], MOTH:["spores","fan"], MINER:["mine","sideslip"], EEL:["eel","claws"],
	MEDIC:["heal","fan"], HOWITZER:["shell","fan"], KITE:["wing","dive","sting"],
	WARDEN:["tram","press","quake","claws"], RAY:["refract","bombard","plunge","wing"],
	HEART:["siphon","breach","cross","rain","scour","quake"]
}
static func select(breed:int,step:int,enraged:bool) -> Dictionary:
	var list:Array=SETS[breed]
	if breed==HEART and enraged: list=["breach","rain","last","cross","siphon","scour","press"]
	var item:Array=MOVES[list[posmod(step,list.size())]]
	return {"name":item[0],"style":item[1],"wait":item[2],"rest":item[3],"beats":item[4],"tech":item[5] if item.size()>5 else "","duration":1.30}

static func decorate(m,breed:int) -> void:
	if not SPEC.has(breed): return
	m.body.set_meta("pressure_rig",true)
	var p:Node3D=m.body.get_meta("puppet")
	var gold:=Color("#df9950")
	var steel:=Color("#416167")
	var aqua:=Color("#68e4d0")
	var crimson:=Color("#d85a40")
	var wings: Array=[]
	var scale_factor:=1.35 if breed in BOSSES else 1.0
	var kit:=Node3D.new()
	p.add_child(kit)
	kit.scale=Vector3.ONE*scale_factor
	if breed==DREDGER:
		for side in [-1,1]:
			Cast._orb(kit,steel,Vector3(side*.57,.24,0),Vector3(.48,.44,1.25))
			for j in 5:
				Cast._rod(kit,gold,Vector3(side*.73,.13,j*.22-.5),Vector3(side*.73,.4,j*.22-.5),.09)
		Cast._rod(kit,steel,Vector3(-.92,.54,.68),Vector3(.92,.54,.68),.44)
		for j in range(-3,4): Cast._part(kit,Cast._shape("cone"),gold,Vector3(j*.23,.36,.8),Vector3(.21,.58,.28),Vector3(.72,0,0))
	elif breed==SIREN:
		Cast._orb(kit,Color("#789bcb"),Vector3(0,1.12,0),Vector3(1.7,.71,1.43))
		var tendrils:Array=[]
		for j in 8:
			var a:=j*TAU/8.
			var joint:=Node3D.new()
			kit.add_child(joint)
			joint.position=Vector3(.64*cos(a),.8,.54*sin(a))
			for k in 4:
				Cast._rod(joint,Color("#79c7bd"),Vector3(.08*sin(k+a),-k*.24,0),Vector3(.08*sin(k+1+a),-(k+1)*.24,0),.095-.013*k)
			tendrils.append(joint)
		m.body.set_meta("tendrils",tendrils)
	elif float(SPEC[breed][5])>0:
		for s in [-1,1]:
			var hinge:=Node3D.new()
			kit.add_child(hinge)
			hinge.position=Vector3(s*.42,.74,0)
			preload("res://canal_wings.gd").mount(hinge,breed,s)
			wings.append(hinge)
		m.body.set_meta("flight_wings",wings)
		Cast._rod(kit,gold,Vector3(0,.73,-.34),Vector3(0,.8,-1.18 if breed!=RAY else -1.90),.12)
		if breed==RAY:
			for s in [-1,1]:
				Cast._rod(kit,steel,Vector3(s*.21,.95,.10),Vector3(s*.39,1.43,.45),.055)
				Cast._orb(kit,Color("#ffc64f"),Vector3(s*.39,1.43,.45),Vector3.ONE*.25)
	elif breed in [WARDEN,CRAB]:
		for s in [-1,1]:
			Cast._rod(kit,steel,Vector3(s*.38,.6,0),Vector3(s*.94,.49,.18),.21)
			for j in [-1,1]: Cast._orb(kit,gold,Vector3(s*(1.03+j*.13),.58,.43),Vector3(.25,.28,.68),Vector3(0,s*j*.33,0))
			for j in 3:
				Cast._rod(kit,steel,Vector3(s*.42,.32,-j*.19),Vector3(s*.95,.15,-j*.27),.10)
		Cast._orb(kit,steel,Vector3(0,.86,-.22),Vector3(1.44,.52,.83))
	elif breed in [MOTH,MINER,MEDIC,HOWITZER,HEART]:
		var glow:=aqua if breed==MEDIC else crimson if breed==HEART else gold
		for s in [-1,1]:
			Cast._rod(kit,steel,Vector3(s*.41,.4,-.18),Vector3(s*.67,1.17,-.25),.29)
			Cast._orb(kit,glow,Vector3(s*.67,1.20,-.25),Vector3(.31,.38,.31))
		if breed==MEDIC:
			Cast._part(kit,Cast._shape("box"),aqua,Vector3(0,1.28,0),Vector3(.48,.13,.13))
			Cast._part(kit,Cast._shape("box"),aqua,Vector3(0,1.28,0),Vector3(.13,.49,.13))
		if breed==HEART:
			var iron:=Color("#29383c")
			for side in [-1,1]:
				var x:=float(side)*.79
				Cast._rod(kit,iron,Vector3(x,.58,-.48),Vector3(x,.91,.36),.53)
				Cast._rod(kit,crimson,Vector3(x,.91,.34),Vector3(x,.93,.47),.63)
				Cast._rod(kit,iron,Vector3(x,.93,.47),Vector3(x,.935,.50),.47)
				for j in 4:
					var a:=PI*j*.25
					Cast._rod(kit,gold,Vector3(x,.935,.51)-Vector3(cos(a),sin(a),0)*.20,Vector3(x,.935,.51)+Vector3(cos(a),sin(a),0)*.20,.033)
				Cast._rod(kit,iron,Vector3(x*.73,.85,-.29),Vector3(x*.73,1.67,-.35),.20)
				Cast._rod(kit,gold,Vector3(x*.73,1.61,-.35),Vector3(x*.73,1.68,-.35),.26)
			for j in 8:
				var a:=TAU*j/8.
				Cast._orb(kit,crimson,Vector3(cos(a)*.69,.72,sin(a)*.55),Vector3(.24,.32,.21))
			Cast._rod(kit,gold,Vector3(-.17,.98,.28),Vector3(-.30,1.64,.40),.13)
	elif breed==EEL:
		for j in 5: Cast._orb(kit,Color("#669387"),Vector3(0,.37-j*.035,-.47-j*.22),Vector3(.75-j*.095,.42-j*.043,.54))

static func fly(m,clock_time:float) -> void:
	if m.altitude<=0: return
	var glide:float=m.altitude+sin(clock_time*1.8+m.phase)*.28
	if not m.move.is_empty() and m.move.style=="vault":
		var t:=float(m.attack_elapsed)/float(m.move.beats[0][0])
		glide=lerpf(glide,.09,smoothstep(.42,1,t))
	elif clock_time<m.takeoff_at+.80: glide=lerpf(.09,glide,smoothstep(m.takeoff_at,m.takeoff_at+.80,clock_time))
	if m.stun>0.0: glide=minf(glide,.48)
	m.body.position.y=glide
	if m.breed==SIREN:
		var tendrils:Array=m.body.get_meta("tendrils",[])
		for j in tendrils.size(): tendrils[j].rotation.z=.28*sin(clock_time*3.2+j*.8)
	var wings:Array=m.body.get_meta("flight_wings",[])
	for i in wings.size():
		wings[i].rotation.z=(1 if i==0 else -1)*sin(clock_time*({GNAT:19.,MOTH:8.,KITE:4.8,RAY:3.2}.get(m.breed,6.) as float)+m.phase)*(.26 if m.breed in [RAY,KITE] else .65)
