extends RefCounted

const Clips = preload("res://wardrobe/entrance_clips.gd")
const Props = preload("res://wardrobe/entrance_props.gd")
const IK = preload("res://wardrobe/entrance_motion.gd")
const SETTLE := .42

# Marks are in torso space, mirrored for the left hand. The last component
# rolls the palm about the forearm plane independently of the elbow solver.
const HAND := {
	"rest": Vector4(.369,1.267,.04,0), "back": Vector4(.39,1.328,-.251,5),
	"drive": Vector4(.28,1.84,.46,-14), "pocket": Vector4(.273,1.37,.092,-12),
	"waist": Vector4(.36,1.44,.07,-44), "chest": Vector4(.134,1.842,.34,-65),
	"cross": Vector4(-.124,1.67,.364,-82), "wing": Vector4(.93,1.97,.09,72),
	"reach": Vector4(.20,1.96,.64,18), "side": Vector4(.79,1.63,.15,58),
	"slash": Vector4(.79,1.91,.33,55), "wave": Vector4(.49,2.12,.29,155),
	"salute": Vector4(.30,2.33,.19,-103), "grip": Vector4(.31,1.87,.47,-18),
	"highfist": Vector4(.43,2.25,.26,135), "overhead": Vector4(.34,2.53,.15,165),
	"ground": Vector4(.41,1.30,.21,5), "bracehand": Vector4(.39,1.38,.34,26),
	"hilt": Vector4(.29,1.44,.22,-49), "lowgrip": Vector4(.35,1.43,.24,4),
	"lapel": Vector4(-.07,1.79,.318,-75), "offer": Vector4(.255,1.78,.66,55),
	"flourish": Vector4(.69,2.17,.268,108), "brush": Vector4(-.076,1.92,.295,-85),
	"shield": Vector4(.21,2.205,.287,-82), "paw": Vector4(.292,2.069,.348,-37),
	"heart": Vector4(.106,1.837,.378,-70), "flick": Vector4(.515,2.298,.254,118),
	"sweep": Vector4(.697,1.532,.285,38), "raise": Vector4(.165,2.48,.321,157),
	"span": Vector4(.866,1.848,-.157,75), "hem": Vector4(.454,1.39,.098,11),
	"pull": Vector4(.302,1.76,.377,-54), "chin": Vector4(.20,2.059,.27,-58),
	"cast": Vector4(.413,1.974,.666,92), "cradle": Vector4(.119,1.633,.39,-47),
	"rein": Vector4(.19,1.69,.47,-23), "rope": Vector4(.50,2.32,.14,154)
}

# Ankle distances from each hip. Planted marks compensate root compression;
# airborne marks preserve the tuck regardless of the height of the jump.
const BOOT := {
	"stand": Vector3(.015,-1.132,.012), "plant": Vector3(.085,-1.13,-.08),
	"brake": Vector3(.19,-1.13,.24), "brace": Vector3(.22,-1.13,-.23),
	"crouch": Vector3(.18,-1.13,.15), "lunge": Vector3(.18,-1.13,-.47),
	"stride": Vector3(.06,-1.02,.35), "toe": Vector3(.035,-1.01,-.31),
	"high": Vector3(.13,-.64,.32), "fold": Vector3(.12,-.60,-.33),
	"trail": Vector3(.06,-.80,-.49), "pivot": Vector3(.055,-1.08,.18),
	"saddle": Vector3(.34,-.79,.15), "over": Vector3(.52,-.30,-.30),
	"slide": Vector3(.48,-.80,.40), "skip": Vector3(.177,-.858,-.427),
	"tap":Vector3(.149,-1.074,.293), "tuck":Vector3(.122,-.642,-.465)
}

var id := ""
var elapsed := 0.0
var keys: Array
var props: Props
var figure: Node3D

func start(skin: String, actor: Node3D) -> void:
	stop()
	if not Clips.CLIPS.has(skin): return
	id = skin
	keys = Clips.CLIPS[skin]
	figure = actor
	props = Props.new()
	props.name = "EntranceProps"
	actor.get_parent().add_child(props)
	props.build(skin)

func _ears(swing: float) -> void:
	if id!="bunny" or not is_instance_valid(figure): return
	var hat:=figure.get_meta("head_socket").get_node_or_null("WardrobeCut") as MeshInstance3D
	if hat and hat.material_override is ShaderMaterial:
		hat.material_override.set_shader_parameter("ear_swing",swing)

func stop() -> void:
	_ears(0.)
	if is_instance_valid(props):
		props.get_parent().remove_child(props)
		props.queue_free()
	if is_instance_valid(figure):
		for arm in figure.get_meta("arms"):
			_grip(arm[2],false)
			arm[2].set_meta("pinch",0.)
		figure.position = Vector3.ZERO
		figure.rotation.y = 0
	figure = null
	props = null
	id = ""
	elapsed = 0.0

func duration() -> float:
	return float(keys.back()[0])+SETTLE if not id.is_empty() else 0.0

func advance(dt: float) -> void:
	if id.is_empty(): return
	elapsed += dt
	if elapsed>=duration(): stop()

func _strength() -> float:
	return 1.0-smoothstep(float(keys.back()[0]),duration(),elapsed)

func framing() -> Vector2:
	if id.is_empty(): return Vector2.ZERO
	var width := .13
	var lift := .08
	match id:
		"bunny":
			width = .86*(1.-smoothstep(1.34,2.07,elapsed))
			lift = .29*(1.-smoothstep(1.44,1.96,elapsed))
		"host":
			width = -.48*smoothstep(1.13,2.34,elapsed)
			lift = .10*smoothstep(1.03,2.15,elapsed)
		"frontier":
			width = 1.65*(1.0-smoothstep(1.55,2.85,elapsed))
			lift = .52*(1.0-smoothstep(1.55,2.85,elapsed))
		"signal","regent":
			var cue:=smoothstep(.94,1.54,elapsed)*(1.-smoothstep(1.98,2.43,elapsed)) if id=="signal" else 1.-smoothstep(.96,1.53,elapsed)
			width=.13+.86*cue
			lift=.08+.48*cue
		"rescue","pilot","diver":
			width = 1.38*(1.0-smoothstep(.82,1.77,elapsed))
			lift = .62*(1.0-smoothstep(.82,1.77,elapsed))
		"rider","festival":
			width = .70
			lift = .15
		"noir":
			width = -.39*smoothstep(.92,1.93,elapsed)
			lift = .13*smoothstep(.92,1.93,elapsed)
	return Vector2(width,lift)*_strength()

func _hand_mark(mark: String, side: float) -> Vector4:
	if id=="rider" and mark=="grip":
		var upper: Node3D = figure.get_meta("upper")
		var handle := upper.to_local(props.vehicle.to_global(Vector3(side*.31,1.36,.38)))
		return Vector4(handle.x,handle.y+.084,handle.z-.026,0)
	if id=="host" and mark=="back":
		return Vector4(.201*side,1.383,-.272,-58*side)
	if id in ["noir","host"] and mark=="pocket":
		return Vector4(.246*side,1.38,.132,-22*side)
	if mark in ["brim","glasses"]:
		var upper: Node3D = figure.get_meta("upper")
		var head: Node3D = figure.get_meta("head_socket")
		var point := Vector3(.112*side,.144,.123)
		if mark=="brim":
			point = Vector3(.195*side,.269,.154) if id=="frontier" else Vector3(.156*side,.269,.155)
		var tip := upper.to_local(head.to_global(point))
		if mark=="glasses":
			return Vector4(tip.x+.183*side,tip.y+.004,tip.z+.023,-90*side)
		return Vector4(tip.x+.168*side,tip.y-.034,tip.z+.019,-90*side)
	var mark_data: Vector4 = HAND[mark]
	return Vector4(side*mark_data.x,mark_data.y,mark_data.z,side*mark_data.w)

func _foot_mark(mark: String, side: float, root_y: float) -> Vector3:
	var point: Vector3 = BOOT[mark]
	point.x *= side
	if mark in ["stand","plant","brake","brace","crouch","lunge","pivot"]:
		point.y -= minf(0,root_y)
	return point

func _grip(wrist: Node3D, closed: bool) -> void:
	wrist.set_meta("open_hand",not closed)

const TWIST := {"wave":-.37,"highfist":.45,"grip":.06,"shield":.47,"offer":-1.24,"lapel":-.74,
	"paw":.62,"heart":-.24,"brush":-.8,"salute":.62,"wing":.86,"span":.85,"reach":.18,"overhead":.2,
	"side":.39,"flick":-.46,"cradle":-1.08,"ground":.42,"drive":.22}
const SUPPORT := ["stand","plant","brake","brace","crouch","lunge","pivot"]

func _foot(k: Array, j: int, s: float, u: float, yaw: float, root_position: Vector3, hip: Vector3) -> Vector3:
	var a:Array=k[1]
	var b:Array=k[2]
	var m:String=a[7+j]
	var n:String=b[7+j]
	var p:=_foot_mark(m,s,a[1].y)
	var q:=_foot_mark(n,s,b[1].y)
	var r:=p.lerp(q,smoothstep(0.,1.,u))
	if m in SUPPORT and n in SUPPORT:
		# Transfer weight over a stationary boot. The free foot clears the floor.
		var src:Vector3=a[1]+Basis(Vector3.UP,deg_to_rad(a[2]))*(hip+p)
		var dst:Vector3=b[1]+Basis(Vector3.UP,deg_to_rad(b[2]))*(hip+q)
		var lead:bool=(j==0)==(b[2]>a[2])
		var t:=smoothstep(.06 if lead else .29,.73 if lead else .96,u)
		var world:=src.lerp(dst,t)
		world.y+=sin(t*PI)*minf(.098,src.distance_to(dst)*.26)
		var anchored:=Basis(Vector3.UP,-yaw)*(world-root_position)-hip
		r=r.lerp(anchored,.83)
		r.x=clampf(s*r.x,-.06,.38)*s
		r.y=maxf(r.y,-1.133-root_position.y)
	else:
		r.y=maxf(r.y,-1.131-root_position.y)
	return r

func _pose_hand(j:int, a:Array, b:Array, side:float, u:float, weight:float) -> void:
	var arm:Array=figure.get_meta("arms")[j]
	var shoulder:Node3D=arm[0]
	var wrist:Node3D=arm[2]
	var old:Array[Basis]=[shoulder.basis,arm[1].basis,wrist.basis]
	var from:String=a[5+j]
	var to:String=b[5+j]
	# Hands trace an arc in front of the costume. Offset the free wrist by a
	# few frames; keep contacts such as reins, spectacles and the wheel timed.
	var lag:=.056*side if from!=to and not (from=="grip" or to=="grip") else 0.
	var t:=smoothstep(0.,1.,u+lag*sin(u*PI))
	var touch:=lerpf(float(from in ["brim","glasses"]),float(to in ["brim","glasses"]),t)
	var start:=_hand_mark(from,side)
	var end:=_hand_mark(to,side)
	var hand:=start.lerp(end,t)
	# Interpolate the direction around the short arc through the 180 degree cut.
	hand.w=start.w+wrapf(end.w-start.w,-180.,180.)*t
	var xyz:=Vector3(hand.x,hand.y,hand.z)
	var travel:=Vector3(end.x-start.x,end.y-start.y,end.z-start.z).length()
	xyz+=Vector3(.085*side,.052,.155)*sin(PI*t)*minf(travel,1.)
	var clear_chest:=(1.-smoothstep(.16,.31,xyz.x*side))*(1.-smoothstep(2.,2.18,xyz.y))
	if id!="rider":
		clear_chest*=smoothstep(-.20,.01,xyz.z)
		xyz.z=lerpf(xyz.z,maxf(xyz.z,.302),clear_chest)
	if id=="host" and from!=to and (from=="back" or to=="back"):
		xyz.x+=.153*side*sin(PI*t)
	if id=="original" and j==1 and from=="wave" and to=="wave":
		hand.w+=18.*sin((elapsed-a[0])*16.)*sin(u*PI)
		xyz.x+=.069*sin((elapsed-a[0])*16.)*sin(u*PI)
	if id=="frontier" and j==1:
		var whorl:=elapsed*TAU*1.72
		xyz+=Vector3(.072*cos(whorl),.036*cos(whorl),.071*sin(whorl))*(1.-smoothstep(1.21,1.62,elapsed))
	if id=="bunny" and from=="paw" and to=="paw":
		xyz.y+=.045*sin(TAU*u+side)*sin(PI*u)
	var mark:String=from if t<.5 else to
	var prop:bool=(j==1 and id in ["regent","polar","ronin","signal","festival","host"]) or (id in ["harbor","rescue"] and elapsed<1.56)
	if id=="host": prop=j==1 and elapsed>.91 and elapsed<2.59
	if id=="regent" and elapsed>.51 and elapsed<1.13: prop=false
	if id=="signal" and elapsed>1.53 and elapsed<2.02: prop=false
	_grip(wrist,weight>.47 and (prop or mark in ["rein","rope","grip","highfist","paw"]))
	var fore:=IK.chain(arm,xyz-shoulder.position,side,true,touch)
	wrist.set_meta("pinch",touch*weight)
	wrist.set_meta("wide_grip",0.)
	var twist:=side*lerpf(TWIST.get(from,0.),TWIST.get(to,0.),t)
	wrist.basis=IK.palm(fore,hand,side,touch,twist)
	if id=="rider" and (from=="grip" or to=="grip"):
		# Solve for the centre of the curled palm, not the wrist joint.
		var held:=lerpf(float(from=="grip"),float(to=="grip"),t)
		var handle:=xyz+Vector3(0,-.084,.026)
		for iteration in 4:
			var target:=handle-fore*wrist.basis*Vector3(0,-.088,.017)
			fore=IK.chain(arm,xyz.lerp(target,held)-shoulder.position,side,true)
			wrist.basis=IK.palm(fore,hand,side,touch,twist)
	if weight<1.:
		for l in 3: arm[l].basis=old[l].slerp(arm[l].basis,weight)

func pose() -> void:
	if id.is_empty(): return
	var i:=0
	while i+1<keys.size()-1 and elapsed>keys[i+1][0]: i+=1
	var k:=[keys[maxi(i-1,0)],keys[i],keys[i+1],keys[mini(i+2,keys.size()-1)]]
	var times:=Vector4(k[0][0],k[1][0],k[2][0],k[3][0])
	var u:=clampf((elapsed-times.y)/(times.z-times.y),0.,1.)
	var weight:=_strength()
	var pos:=IK.track(k,1,times,u)
	figure.position=pos*weight
	var yaw:=deg_to_rad(IK.channel([k[0][2],k[1][2],k[2][2],k[3][2]],times,u))
	figure.rotation.y=lerp_angle(0,yaw,weight)
	props.move_vehicle(figure,elapsed)
	var chest:Node3D=figure.get_meta("trunk")
	var head:Node3D=figure.get_meta("head_socket")
	var gaze:=IK.track(k,4,times,u+.115*sin(PI*u))
	var body:=IK.track(k,3,times,u-.044*sin(PI*u))
	if id=="polar":
		body.z+=3.9*sin(elapsed*33.)*smoothstep(1.63,1.91,elapsed)
	if id=="bunny":
		var bounce:=0.
		for beat in [.55,1.48,2.31]:
			var dt:float=maxf(0.,elapsed-beat)
			bounce+=sin(22.*dt)*exp(-5.*dt)
		_ears(1.4*bounce*weight)
		gaze.x+=3.1*bounce
	chest.rotation=chest.rotation.lerp(body*PI/180.,weight)
	head.rotation=head.rotation.lerp(gaze*PI/180.,weight)
	for j in 2:
		var side:=float(j*2-1)
		_pose_hand(j,k[1],k[2],side,u,weight)
		var leg:Array=figure.get_meta("legs")[j]
		var old:Array[Basis]=[leg[0].basis,leg[1].basis,leg[2].basis]
		var foot:=_foot(k,j,side,u,yaw,pos,leg[0].position)
		var shin:=IK.chain(leg,foot,side,false)
		leg[2].basis=IK.ankle(shin,foot,side,smoothstep(.01,.38,pos.y+foot.y+1.133))
		if weight<1.:
			for l in 3: leg[l].basis=old[l].slerp(leg[l].basis,weight)
	props.update(figure,elapsed,weight)
