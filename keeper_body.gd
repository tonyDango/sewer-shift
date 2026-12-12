extends RefCounted

# These controls drive the imported Skeleton3D and weapon sockets.
const Costumes = preload("res://wardrobe_models.gd")
const Trails = preload("res://keeper_trails.gd")
const Choreography = preload("res://keeper_motion.gd")
const HandPose = preload("res://character/hand_pose.gd")
const Head = preload("res://portrait_head.gd")
# Calibrated against the full-body turnaround. The final neck rings in
# art/keeper56/fit.py compensate for this transform below the jaw.
const HEAD_PIVOT := Vector3(0,2.1245,-.024)
const HEAD_SCALE := .835
static var mats: Dictionary = {}

static func _mat(c: Color) -> Material:
	if not mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.91
		m.metallic_specular = 0.17
		mats[c] = m
	return mats[c]

static func _joint(p: Node3D, key: String, xyz := Vector3.ZERO) -> Node3D:
	var g := Node3D.new()
	g.name = key
	g.position = xyz
	p.add_child(g)
	return g

static func _mesh(p: Node3D,key: String,v: PackedVector3Array,n: PackedVector3Array,idx: PackedInt32Array,c: Color,uv := PackedVector2Array()) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = idx
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var part := MeshInstance3D.new()
	part.name = key
	part.mesh = m
	part.material_override = _mat(c)
	p.add_child(part)
	return part

static func _loft(p: Node3D,key: String,sections: Array,c: Color,_kind: String,_side: float,count: int) -> MeshInstance3D:
	var v := PackedVector3Array()
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in sections.size():
		var sec: Vector4 = sections[j]
		var slope: Vector4 = sections[mini(j+1,sections.size()-1)]-sections[maxi(0,j-1)]
		for i in count:
			var a := TAU*i/count
			v.append(Vector3(cos(a)*sec.y,sec.x,sin(a)*sec.z+sec.w))
			ns.append(Vector3(cos(a)*slope.x,-slope.y,sin(a)*slope.x).normalized())
			if j < sections.size()-1:
				var h := j*count+i
				var k := j*count+(i+1)%count
				idx.append_array(PackedInt32Array([h,k,h+count,k,k+count,h+count]))
	return _mesh(p,key,v,ns,idx,c)

static func _leg(rig: Node3D,s: float,tag: String) -> Array:
	var hip := _joint(rig,"Hip"+tag,Vector3(s*.151,1.244,-.007))
	var knee := _joint(hip,"Knee"+tag,Vector3(0,-.562,.011))
	var ankle := _joint(knee,"Ankle"+tag,Vector3(0,-.571,-.002))
	return [hip,knee,ankle]

static func _tool(hand: Node3D,s: float,accent: Color) -> Array:
	var tool := _joint(hand,"Plunger",HandPose.centre(s))
	tool.quaternion = Quaternion(Vector3.UP,HandPose.axis(s))
	var wood_sections := [Vector4(-0.153,0.001,0.001,0),Vector4(-0.149,0.021,0.021,0),Vector4(-0.140,0.024,0.024,0),Vector4(-0.098,0.020,0.020,0),Vector4(0.103,0.019,0.019,0),Vector4(0.39,0.021,0.021,0),Vector4(0.45,0.020,0.020,0)]
	_loft(tool,"BeechHandle",wood_sections,Color("#c49159"),"",s,24)
	var grip := _loft(tool,"GripBinding",[Vector4(0.087,0.020,0.020,0),Vector4(0.091,0.024,0.024,0),Vector4(0.145,0.024,0.024,0),Vector4(0.149,0.020,0.020,0)],accent,"",s,24)
	var band := _loft(tool,"FerruleTrim",[Vector4(0.334,0.021,0.021,0),Vector4(0.337,0.024,0.024,0),Vector4(0.352,0.024,0.024,0),Vector4(0.356,0.021,0.021,0)],accent,"",s,24)
	var sections := [Vector4(0.392,0.020,0.020,0),Vector4(0.3925,0.033,0.033,0),Vector4(0.399,0.037,0.037,0),Vector4(0.438,0.037,0.037,0),Vector4(0.446,0.052,0.052,0),Vector4(0.452,0.069,0.069,0),Vector4(0.468,0.088,0.088,0),Vector4(0.489,0.107,0.107,0),Vector4(0.518,0.124,0.124,0),Vector4(0.544,0.132,0.132,0),Vector4(0.552,0.144,0.144,0),Vector4(0.563,0.147,0.147,0),Vector4(0.570,0.145,0.145,0),Vector4(0.573,0.137,0.137,0)]
	_loft(tool,"RubberBell",sections,Color("#ba4938"),"",s,48)
	_loft(tool,"SuctionCavity",[Vector4(0.573,0.137,0.137,0),Vector4(0.567,0.132,0.132,0),Vector4(0.537,0.123,0.123,0),Vector4(0.510,0.110,0.110,0),Vector4(0.488,0.087,0.087,0),Vector4(0.469,0.060,0.060,0),Vector4(0.466,0.0003,0.0003,0)],Color("#852f2b"),"",s,48)
	return [grip,band]

static func _arm(upper: Node3D,s:float,tag: String,accent: Color) -> Array:
	var shoulder := _joint(upper,"Shoulder"+tag,Vector3(s*.269,1.971,-.002))
	var elbow := _joint(shoulder,"Elbow"+tag,Vector3(0,-.390,0))
	var wrist := _joint(elbow,"Wrist"+tag,Vector3(0,-.34,0))
	return [shoulder,elbow,wrist,_tool(wrist,s,accent)]

static func make_hero(accent: Color = Color("#36d9bd"),outfit := "original") -> Node3D:
	var model := Node3D.new()
	model.name = "PumpKeeper"
	var rig := _joint(model,"Rig")
	var chest_pivot := _joint(rig,"TorsoPivot",Vector3(0,1.33,0))
	var trunk := _joint(chest_pivot,"UpperBody",Vector3(0,-1.33,0))
	var socket := _joint(trunk,"HeadSocket",HEAD_PIVOT)
	socket.scale = Vector3.ONE*HEAD_SCALE
	socket.set_script(preload("res://character/neck_socket.gd"))
	var portrait := Head.make_head()
	socket.add_child(portrait)
	var face := portrait.find_child("KeeperPortrait", true, false) as MeshInstance3D
	socket.set("neck_skin", face.material_override)
	var arms := [_arm(trunk,-1.0,"L",accent),_arm(trunk,1.0,"R",accent)]
	var legs := [_leg(rig,-1.0,"L"),_leg(rig,1.0,"R")]
	model.set_meta("rig",rig)
	model.set_meta("trunk",chest_pivot)
	model.set_meta("upper",trunk)
	model.set_meta("head_socket",socket)
	model.set_meta("arms",arms)
	model.set_meta("legs",legs)
	var trails := Trails.new()
	trails.bind(model,accent)
	model.set_meta("trails",trails)
	animate_hero(model,0.0,0.0,0.0,1,false)
	Costumes.apply(model,outfit)
	return model

static func set_accent(model: Node3D,accent: Color) -> void:
	(model.get_meta("trails") as Trails).tint = accent
	var arms: Array = model.get_meta("arms")
	for arm in arms:
		for mesh in arm[3]:
			(mesh as MeshInstance3D).material_override = _mat(accent)

static func _inspection_hands(model: Node3D, relaxed: bool) -> void:
	if model.get_meta("inspection_hands",false) == relaxed: return
	model.set_meta("inspection_hands",relaxed)
	for arm: Array in model.get_meta("arms"):
		arm[2].set_meta("open_hand",relaxed)

static func inspect_pose(model: Node3D, phase: float) -> void:
	var breath := sin(phase*1.55)
	var rig: Node3D = model.get_meta("rig")
	var chest: Node3D = model.get_meta("trunk")
	rig.position = Vector3(0,0.002*breath,0)
	rig.rotation = Vector3.ZERO
	chest.rotation = Vector3(0.006+0.003*breath,0.0,-0.004)
	var head: Node3D = model.get_meta("head_socket")
	head.rotation = Vector3(0.064+0.003*breath,0.0,0.004)
	_inspection_hands(model,true)
	# Clear the hem with the wrist as well as the fingertips. Keep some
	# inward fall from elbow to hand even with the bulkier winter cuff.
	var flare := .032
	match model.get_meta("outfit_id","original"):
		"ronin","regent","noir": flare=.093
		"polar": flare=.085
		"bunny": flare=.078
		"host": flare=.025
		"festival","rescue","harbor","signal": flare=.061
		"rider","diver","frontier","pilot","relay": flare=.016
	for i in 2:
		var s := float(i*2-1)
		var arm: Array = model.get_meta("arms")[i]
		var shoulder: Node3D = arm[0]
		shoulder.rotation = Vector3(.043+breath*.004,.037*s,(.175+flare)*s)
		arm[1].rotation = Vector3(-.188,0.0,-.161*s)
		arm[2].rotation = Vector3(.065,-.28*s,(-.036-.52*flare)*s)
		var leg: Array = model.get_meta("legs")[i]
		leg[0].rotation = Vector3(.023+s*.009,.123*s,.022*s)
		leg[1].rotation = Vector3(-.030,0.0,0.0)
		leg[2].rotation = Vector3(.012,0.043*s,0.0)

static func animate_hero(model: Node3D,phase: float,move: float,attack: float,stage: int,heavy: bool) -> void:
	_inspection_hands(model,false)
	Choreography.animate(model,phase,move,attack,stage,heavy)
	(model.get_meta("trails") as Trails).draw_motion(phase,attack,stage,heavy)
