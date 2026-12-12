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
const ENGINEER=21
const RAT=22
const KNIGHT=23
const ACOLYTE=24
const HOUND=25
const EXECUTOR=26
const GAOLER=27
const BOSSES=[WARDEN,RAY,HEART]
# Fighting body, model, name, vitality multiplier, movement multiplier, hover height, attack reach.
const SPEC={
	ENGINEER:[0,0,"捞泥巡工",.90,1.00,0.,5.4],
	RAT:[1,1,"卷闸沟鼠",1.04,1.08,0.,6.8],
	KNIGHT:[2,2,"棺盾扈从",.94,1.21,0.,7.0],
	ACOLYTE:[3,0,"执烛司祭",1.16,1.0,0.,14.],
	HOUND:[1,1,"熔牙猎犬",1.72,1.12,0.,8.],
	EXECUTOR:[2,2,"焦冠行刑者",1.24,1.18,0.,8.5],
	GAOLER:[6,6,"焰钩狱卒",1.28,1.02,0.,12.],
	DREDGER:[6,6,"拖链疏浚车",1.28,.84,0.,16.],
	SIREN:[3,0,"虹吸水母",1.64,.9,4.85,14.5],
	CRAB:[2,0,"滤壳横蟹",.68,1.35,0.,7.8],
	GNAT:[1,1,"髑火游魂",1.45,1.05,3.65,10.5],
	MOTH:[3,3,"彩窗丧蛾",1.15,.95,5.05,14.0],
	MINER:[5,0,"布雷钻螺",1.18,.9,0.,9.0],
	EEL:[1,1,"刮泥鳗",2.1,1.15,0.,7.3],
	MEDIC:[3,0,"守灵唱诗者",1.2,.86,0.,12.0],
	HOWITZER:[6,6,"硫磺炮魔",1.16,.83,0.,15.0],
	KITE:[7,3,"钟脊滴水兽",1.1,1.1,4.3,12.5],
	WARDEN:[4,2,"七号闸主·裂钳",.72,1.04,0.,12.0],
	RAY:[4,3,"钟楼翼龙·鸦冠",.84,1.29,5.9,16.0],
	HEART:[4,4,"地狱之主·烬牙",1.56,1.15,0.,16.0]
}
const COATS={
	ENGINEER:Color("#80532c"),RAT:Color("#82715a"),CRAB:Color("#804d37"),MINER:Color("#79614c"),DREDGER:Color("#6b5340"),WARDEN:Color("#79473a"),
	KNIGHT:Color("#645466"),ACOLYTE:Color("#915778"),MEDIC:Color("#84714e"),MOTH:Color("#846588"),KITE:Color("#607070"),RAY:Color("#674b73"),
	HOUND:Color("#843c2b"),EXECUTOR:Color("#763838"),GAOLER:Color("#704a43"),GNAT:Color("#bd593a"),HOWITZER:Color("#744334"),HEART:Color("#923a2e")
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
	"spill":["裂闸分流","stamp",2.65,1.1,[[.95,B,12.,0.,.68,Moves.Guard.BASIC],[1.7,B,12.,0.,.68,Moves.Guard.BASIC]],"sluice"],
	"vespers":["丧钟回响","spit",2.4,.88,[[.82,B,13.,0.,.71,Moves.Guard.BASIC],[1.68,B,13.,0.,.79,Moves.Guard.BASIC]],"vespers"],
	"caldera":["地狱火环","royal",2.5,1.03,[[1.08,B,13.,0.,.87,Moves.Guard.BASIC],[2.03,B,13.,0.,.93,Moves.Guard.BASIC]],"caldera"],
	"rake":["清淤横耙","cut",2.,.6,[[.78,C,3.3,104,.82,Moves.Guard.BASIC]]],
	"wrench":["压阀重敲","stamp",2.65,.7,[[1.05,R,2.65,0.,.96,Moves.Guard.BASIC]]],
	"rat":["钻渠追咬","dash",1.9,.62,[[.67,D,3.5,.67,.86,Moves.Guard.BASIC],[1.20,C,2.4,81,.70,Moves.Guard.BASIC]]],
	"shield":["棺盾推阵","bore",2.15,.72,[[.79,D,4.,1.02,1.12,Moves.Guard.BASIC],[1.48,C,3.4,112,.92,Moves.Guard.BASIC]]],
	"vigil":["守灵剑钟","royal",2.6,.55,[[.87,C,3.5,90,.95,Moves.Guard.BASIC],[1.56,S,7.4,5.,.78,Moves.Guard.BASIC]]],
	"candle":["三烛祷告","spit",2.55,.83,[[.78,B,10.,0.,.73,Moves.Guard.BASIC],[1.28,F,9.,.26,.69,Moves.Guard.BASIC],[1.91,B,13.,0.,.90,Moves.Guard.BASIC]]],
	"hound":["熔牙双扑","dash",1.4,.48,[[.64,D,3.8,1.0,.94,Moves.Guard.BASIC],[1.12,C,3.2,108,.85,Moves.Guard.BASIC]]],
	"axe":["处刑断头台","royal",2.45,.67,[[.84,C,3.9,88,1.15,Moves.Guard.BASIC],[1.53,R,3.1,0.,1.23,Moves.Guard.BASIC]]],
	"chain":["焰钩封路","spit",2.45,.65,[[.88,J,14.,.58,.95,Moves.Guard.BASIC],[1.64,C,4.1,120,.86,Moves.Guard.BASIC]]],
	"rainfire":["陨火敲钟","stamp",2.8,.8,[[.93,B,13.,0.,1.15,Moves.Guard.BASIC]],"meteor"],
	"pyre":["狱王裂地","stamp",2.6,.65,[[.95,S,11.,6.2,1.10,Moves.Guard.BASIC],[1.72,S,14.,7.3,1.16,Moves.Guard.BASIC]]],
	"edict":["熔冠裁决","bore",2.3,.85,[[.80,D,4.,1.42,1.20,Moves.Guard.BASIC],[1.38,C,4.2,126,.94,Moves.Guard.BASIC],[2.08,R,3.65,0.,1.27,Moves.Guard.BASIC]]],
	"wheel":["轮狱火雨","spit",2.35,.76,[[.85,F,13.,.2,.90,Moves.Guard.BASIC],[1.51,F,12.,.22,.88,Moves.Guard.BASIC]],"embers"],
	"dragon":["钟翼洗礼","spit",2.7,.72,[[.94,J,16.,.62,.96,Moves.Guard.BASIC],[1.95,F,10.,.36,.82,Moves.Guard.BASIC]]],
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
	ENGINEER:["rake","wrench"], RAT:["rat","sideslip"], KNIGHT:["shield","vigil"],
	ACOLYTE:["candle","shell"],HOUND:["hound","eel"],EXECUTOR:["axe","pyre"],GAOLER:["chain","wheel"],
	DREDGER:["comb","quake"], SIREN:["leech","wing"],
	CRAB:["claws","sideslip"], GNAT:["sting","dive"], MOTH:["spores","fan"], MINER:["mine","sideslip"], EEL:["eel","claws"],
	MEDIC:["heal","fan"], HOWITZER:["shell","fan"], KITE:["wing","dive","sting"],
	WARDEN:["tram","press","quake","claws"], RAY:["dragon","bombard","plunge","refract","wing"],
	HEART:["edict","rainfire","wheel","scour","pyre","siphon"]
}
static func select(breed:int,step:int,enraged:bool) -> Dictionary:
	var list:Array=SETS[breed]
	if breed==WARDEN and enraged: list=["spill","press","breach","quake","claws"]
	if breed==RAY and enraged: list=["vespers","plunge","refract","bombard","dragon","wing"]
	if breed==HEART and enraged: list=["caldera","edict","rainfire","last","wheel","siphon","scour","pyre","breach"]
	var item:Array=MOVES[list[posmod(step,list.size())]]
	return {"name":item[0],"style":item[1],"wait":item[2],"rest":item[3],"beats":item[4],"tech":item[5] if item.size()>5 else "","duration":1.30}

static func decorate(m,breed:int) -> void:
	if not SPEC.has(breed): return
	m.body.set_meta("pressure_rig",true)
	var p:Node3D=m.body.get_meta("puppet")
	var gold:=Color("#df9950")
	var steel:=Color("#416167")
	var wings: Array=[]
	var scale_factor:=1.35 if breed in BOSSES else 1.0
	var kit:=Node3D.new()
	p.add_child(kit)
	kit.scale=Vector3.ONE*scale_factor
	if breed>=21: preload("res://foundry.gd").new().mount(kit,str(breed))
	if breed not in [SIREN,EEL]: preload("res://chapter_creatures.gd").mount(kit,breed)
	if float(SPEC[breed][5])>0: preload("res://fauna_shell.gd").mount(kit,breed)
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
		preload("res://fauna_shell.gd").mount(kit,breed)
	elif breed==MINER:
		for s in [-1,1]:
			Cast._rod(kit,steel,Vector3(s*.41,.4,-.18),Vector3(s*.67,1.17,-.25),.29)
			Cast._orb(kit,gold,Vector3(s*.67,1.20,-.25),Vector3(.31,.38,.31))
	elif breed==EEL:
		for j in 5: Cast._orb(kit,Color("#669387"),Vector3(0,.37-j*.035,-.47-j*.22),Vector3(.75-j*.095,.42-j*.043,.54))

static func fly(m,clock_time:float) -> void:
	if m.altitude<=0: return
	var glide:float=m.altitude+sin(clock_time*1.8+m.phase)*.28
	if not m.move.is_empty() and m.move.style=="vault":
		var t:=float(m.attack_elapsed)/float(m.move.beats[0][0])
		glide=lerpf(glide,.09,smoothstep(.42,1,t))
	elif clock_time<m.takeoff_at+.80: glide=lerpf(.09,glide,smoothstep(m.takeoff_at,m.takeoff_at+.80,clock_time))
	if m.flight_y<0.: m.flight_y=glide
	elif m.stun<=0. and float(m.body.get_meta("shell",-1.))<=clock_time:
		var dt:=clampf(clock_time-m.flight_stamp,0.,.1)
		m.flight_y=move_toward(m.flight_y,glide,dt*(14. if glide<m.flight_y else 6.))
	m.flight_stamp=clock_time
	m.body.position.y=m.flight_y
	if m.breed==SIREN:
		var tendrils:Array=m.body.get_meta("tendrils",[])
		for j in tendrils.size(): tendrils[j].rotation.z=.28*sin(clock_time*3.2+j*.8)
	var wings:Array=m.body.get_meta("flight_wings",[])
	for i in wings.size():
		wings[i].rotation.z=(1 if i==0 else -1)*sin(clock_time*({GNAT:19.,MOTH:8.,KITE:4.8,RAY:3.2}.get(m.breed,6.) as float)+m.phase)*(.26 if m.breed in [RAY,KITE] else .65)
