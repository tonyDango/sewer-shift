extends RefCounted

const Clips = preload("res://wardrobe/entrance_clips.gd")
const Props = preload("res://wardrobe/entrance_props.gd")
const IK = preload("res://keeper_motion.gd")
const SETTLE := .42

# Marks are in torso space, mirrored for the left hand. The last component
# rolls the palm about the forearm plane independently of the elbow solver.
const HAND := {
	"rest": Vector4(.33,1.27,.04,0), "back": Vector4(.37,1.46,-.26,7),
	"drive": Vector4(.28,1.84,.46,-14), "pocket": Vector4(.273,1.37,.092,-12),
	"waist": Vector4(.36,1.44,.07,-44), "chest": Vector4(.12,1.88,.28,-65),
	"cross": Vector4(-.14,1.67,.32,-82), "wing": Vector4(.93,1.97,.09,72),
	"reach": Vector4(.20,1.96,.64,18), "side": Vector4(.79,1.63,.15,58),
	"slash": Vector4(.79,1.91,.33,55), "wave": Vector4(.49,2.12,.29,155),
	"salute": Vector4(.30,2.33,.19,-103), "grip": Vector4(.31,1.87,.47,-18),
	"highfist": Vector4(.43,2.25,.26,135), "overhead": Vector4(.34,2.53,.15,165),
	"ground": Vector4(.41,1.30,.21,5), "bracehand": Vector4(.39,1.38,.34,26),
	"hilt": Vector4(.29,1.44,.22,-49), "lowgrip": Vector4(.35,1.43,.24,4),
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
	"slide": Vector3(.48,-.80,.40)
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

func stop() -> void:
	if is_instance_valid(props):
		props.get_parent().remove_child(props)
		props.queue_free()
	if is_instance_valid(figure):
		for arm in figure.get_meta("arms"):
			_grip(arm[2],false)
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
		"frontier":
			width = 1.65*(1.0-smoothstep(1.55,2.85,elapsed))
			lift = .52*(1.0-smoothstep(1.55,2.85,elapsed))
		"rescue","pilot","signal","diver":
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
	if id=="noir" and mark=="pocket":
		return Vector4(.246*side,1.38,.132,-22*side)
	if mark in ["brim","glasses"]:
		var upper: Node3D = figure.get_meta("upper")
		var head: Node3D = figure.get_meta("head_socket")
		var point := Vector3(.112*side,.144,.123)
		if mark=="brim":
			point = Vector3(.195*side,.269,.154) if id=="frontier" else Vector3(.156*side,.269,.155)
		var tip := upper.to_local(head.to_global(point))
		return Vector4(tip.x+.154*side,tip.y+.002,tip.z+.010,-90*side)
	var mark_data: Vector4 = HAND[mark]
	return Vector4(side*mark_data.x,mark_data.y,mark_data.z,side*mark_data.w)

func _foot_mark(mark: String, side: float, root_y: float) -> Vector3:
	var point: Vector3 = BOOT[mark]
	point.x *= side
	if mark in ["stand","plant","brake","brace","crouch","lunge","pivot"]:
		point.y -= minf(0,root_y)
	return point

func _grip(wrist: Node3D, closed: bool) -> void:
	if bool(wrist.get_meta("show_grip",false))==closed: return
	var open := wrist.get_node_or_null("RelaxedHand") as Node3D
	if open==null: return
	wrist.set_meta("show_grip",closed)
	open.visible = not closed
	for part in wrist.get_children():
		if part is MeshInstance3D: part.visible = closed

func pose() -> void:
	if id.is_empty(): return
	var index := 0
	while index+1<keys.size()-1 and elapsed>float(keys[index+1][0]):
		index += 1
	var a: Array = keys[index]
	var b: Array = keys[index+1]
	var t := smoothstep(float(a[0]),float(b[0]),elapsed)
	var weight := _strength()
	figure.position = Vector3(a[1]).lerp(b[1],t)*weight
	var yaw := deg_to_rad(lerpf(a[2],b[2],t))
	figure.rotation.y = lerp_angle(0,yaw,weight)
	props.move_vehicle(figure,elapsed)
	var chest: Node3D = figure.get_meta("trunk")
	var head: Node3D = figure.get_meta("head_socket")
	chest.rotation = chest.rotation.lerp(Vector3(a[3]).lerp(b[3],t)*PI/180,weight)
	head.rotation = head.rotation.lerp(Vector3(a[4]).lerp(b[4],t)*PI/180,weight)
	for i in 2:
		var side := float(i*2-1)
		var arm: Array = figure.get_meta("arms")[i]
		var shoulder: Node3D = arm[0]
		var wrist: Node3D = arm[2]
		var mark: String = a[5+i] if t<.5 else b[5+i]
		var prop_in_hand := (i==1 and id in ["regent","polar","ronin","signal","festival"]) or (id in ["harbor","rescue"] and elapsed<1.56)
		_grip(wrist,weight>.48 and (prop_in_hand or mark in ["rein","rope","grip","highfist"]))
		var idle_arm: Array[Basis] = [shoulder.basis,arm[1].basis,wrist.basis]
		var hand := _hand_mark(a[5+i],side).lerp(_hand_mark(b[5+i],side),t)
		var fore := IK._bend_chain(shoulder,arm[1],wrist,Vector3(hand.x,hand.y,hand.z)-shoulder.position,Vector3(.84*side,-.62,-.26))
		wrist.basis = fore.inverse()*Basis(Vector3.BACK,deg_to_rad(hand.w))
		var leg: Array = figure.get_meta("legs")[i]
		var idle_leg: Array[Basis] = [leg[0].basis,leg[1].basis,leg[2].basis]
		var foot := _foot_mark(a[7+i],side,a[1].y).lerp(_foot_mark(b[7+i],side,b[1].y),t)
		var shin := IK._bend_chain(leg[0],leg[1],leg[2],foot,Vector3(.26*side,0,1))
		leg[2].basis = shin.inverse()*Basis(Vector3.UP,.06*side)
		if weight<1:
			for j in 3:
				arm[j].basis = idle_arm[j].slerp(arm[j].basis,weight)
				leg[j].basis = idle_leg[j].slerp(leg[j].basis,weight)
		arm[4].set_shader_parameter("joint_correction",shoulder.transform.affine_inverse()*Transform3D(Basis.IDENTITY,shoulder.position))
		var knee: Node3D = leg[1]
		leg[3].set_shader_parameter("joint_correction",knee.transform*Transform3D(Basis.IDENTITY,-knee.position))
	var upper: Node3D = figure.get_meta("upper")
	for cloth: ShaderMaterial in figure.get_meta("garment"):
		cloth.set_shader_parameter("joint_correction",(chest.transform*upper.transform).affine_inverse())
	props.update(figure,elapsed,weight)
