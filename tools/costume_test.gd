extends SceneTree

const Body=preload("res://keeper_body.gd")
const Outfits=preload("res://wardrobe_models.gd")
const Echo=preload("res://dodge_echo.gd")
const Firearm=preload("res://water_rig.gd")
const ViewArms=preload("res://first_person_arms.gd")
var failures:=0
var checks:=0

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	checks+=1
	if not valid:
		failures+=1
		push_error(reason)

func geometry(piece: MeshInstance3D) -> void:
	var data:=piece.mesh.surface_get_arrays(0)
	check(piece.skin!=null and piece.skin.get_bind_count()==59,"Skeleton binding")
	var n:int=data[Mesh.ARRAY_VERTEX].size()
	var weights: PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var joints: PackedInt32Array=data[Mesh.ARRAY_BONES]
	var ok:bool=weights.size()==4*n and joints.size()==4*n and data[Mesh.ARRAY_TEX_UV2].size()==n
	var blend:=0
	if ok:
		for i in range(0,4*n,4):
			var sum_weights:=weights[i]+weights[i+1]+weights[i+2]+weights[i+3]
			if not is_finite(sum_weights) or absf(sum_weights-1.)>.001 or maxi(maxi(joints[i],joints[i+1]),maxi(joints[i+2],joints[i+3]))>=59:
				ok=false
				break
			if weights[i]<.99 and weights[i+1]<.99 and weights[i+2]<.99 and weights[i+3]<.99:blend+=1
	check(ok and blend>500,"Vertex skinning: "+piece.name)

func grip_check(bones: Skeleton3D, broad: bool, label: String) -> void:
	for suffix in ["L","R"]:
		var side := -1. if suffix=="L" else 1.
		var hand:=bones.get_bone_global_pose(bones.find_bone("Wrist"+suffix)).affine_inverse()
		var centre:=Body.HandPose.centre(side,1. if broad else 0.)
		var axis:=Body.HandPose.axis(side)
		var previous:=-1.
		for i in 5:
			var digit:="Digit"+str(suffix)+str(i)
			var mcp:=(hand*bones.get_bone_global_pose(bones.find_bone(digit+"0"))).origin-centre
			var dip:=(hand*bones.get_bone_global_pose(bones.find_bone(digit+"2"))).origin-centre
			var radial:=dip.slide(axis)
			var expected:=.043 if broad else .036
			check(absf(radial.length()-expected)<.005,label+" grip radius "+digit)
			if i<4:
				check(dip.dot(axis)>previous+.019 and mcp.x*side>.02 and dip.y<-.023,label+" finger order "+digit)
				previous=dip.dot(axis)
			else:
				check(radial.x*side<-.028,label+" opposing thumb "+digit)

func run() -> void:
	var arena:=Node3D.new()
	root.add_child(arena)
	var hero:=Body.make_hero()
	root.add_child(hero)
	var fp:=ViewArms.new()
	root.add_child(fp)
	fp.setup(Color.AQUA)
	var gun:=Firearm.new()
	var echo:=Echo.new()
	for row in Outfits.Catalog.OUTFITS:
		var key:String=row.id
		Outfits.apply(hero,key)
		var rig=hero.get_meta("rig").get_node("FittedBody")
		var bones:Skeleton3D=rig.bones
		check(bones.get_bone_count()==59, "Rig: "+key)
		check(bones.get_child_count()==3,"Garments: "+key)
		var triangles:=0
		for piece:MeshInstance3D in bones.get_children():
			geometry(piece)
			triangles+=piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
		check(triangles>150000,"Missing high-detail surfaces: "+key)
		Body.inspect_pose(hero,0)
		rig.sync(1.)
		var head:Node3D=hero.get_meta("head_socket")
		var collar:Transform3D=head.neck_skin.get_shader_parameter("collar_from_head")
		var chin:=head.transform*Vector3(0,.016,.174)
		check(chin.z<.135 and absf(head.rotation.x-.064)<.002,key+" chin alignment")
		check((head.transform*collar).origin.distance_to(Vector3(0,2.1245,.006))<.0001,key+" neck seam")
		var index:=bones.find_bone("DigitL11")
		var relaxed:=bones.get_bone_pose_rotation(index)
		Body.animate_hero(hero,.4,.8,.43,2,false)
		rig.sync(1.)
		check(relaxed.angle_to(bones.get_bone_pose_rotation(index))>.4,"Finger articulation: "+key)
		grip_check(bones,false,key)
		echo.capture(hero)
		echo.show(arena)
		var remembered:=bones.get_bone_global_pose(bones.find_bone("WristL"))
		gun.mount(hero)
		for t in [0.,.35,.81,1.]:
			gun.pose(hero,.12,1.,.0,t,.0,.0)
			rig.sync(.1)
			grip_check(bones,true,key+" pump")
			for j in 2:
				var side: String=["L","R"][j]
				for group in ["arms","legs"]:
					var controls:Array=hero.get_meta(group)[j]
					for joint in controls.slice(0,3):
						var b:=bones.find_bone(joint.name)
						var pose:=bones.global_transform*bones.get_bone_global_pose(b)
						check(pose.is_finite() and pose.origin.distance_to(joint.global_position)<.0001,key+" "+side+" target "+joint.name)
		check(echo.frozen.get_bone_global_pose(bones.find_bone("WristL")).is_equal_approx(remembered),"Frozen dodge pose")
		gun.unmount(hero)
		echo.reset()
		fp.set_outfit(key)
		fp.pose(.02,.16,.4,.43,1,false,true)
		var view=fp.get_node("FittedBody")
		view.sync(1.)
		grip_check(view.bones,false,key+" camera")
		check(view.bones.get_child_count()==2,"First-person sleeves: "+key)
		var wrist:Node3D=fp.limbs[0][2]
		check(view.bones.get_bone_global_pose(view.bones.find_bone("WristR")).origin.distance_to(wrist.position)<.001,"Camera hands")
		await process_frame
	hero.queue_free()
	fp.queue_free()
	arena.queue_free()
	await process_frame
	print("COSTUME checks=",checks," failures=",failures)
	quit(1 if failures else 0)
