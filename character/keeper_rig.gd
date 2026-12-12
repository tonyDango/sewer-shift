extends Node3D

# The motion system solves in the character's local space. Convert its final
# targets after melee, aiming, wardrobe clips and LAN interpolation have run.
var bones: Skeleton3D
var upper: Node3D
var socket: Node3D
var arms: Array
var legs: Array
var first_person := false
var indices := {}
const HandPose = preload("res://character/hand_pose.gd")
var hand_poses := []
var curls := [0.0,0.0]

func bind(source: Node3D, owner_model: Node3D, fp_arms: Array) -> void:
	name = "FittedBody"
	add_child(source)
	bones = source.get_node("Skeleton3D")
	for i in bones.get_bone_count():
		indices[String(bones.get_bone_name(i))] = i
	first_person = not fp_arms.is_empty()
	process_priority = 80
	if first_person:
		arms = [fp_arms[1],fp_arms[0]]
	else:
		upper = owner_model.get_meta("upper")
		socket = owner_model.get_meta("head_socket")
		arms = owner_model.get_meta("arms")
		legs = owner_model.get_meta("legs")
	for j in 2:
		var suffix := "L" if j==0 else "R"
		var side := -1. if j==0 else 1.
		hand_poses.append([HandPose.bind(bones,suffix,side,0.),HandPose.bind(bones,suffix,side,1.),HandPose.bind(bones,suffix,side,0.,true)])
	sync(1.0)

func _process(delta: float) -> void:
	if is_visible_in_tree():
		sync(delta)

func target(key: String, pose: Transform3D) -> void:
	bones.set_bone_global_pose(indices[key],pose)

func between(a: Basis,b: Basis,amount: float) -> Basis:
	return a.orthonormalized().slerp(b.orthonormalized(),amount)

func sync(delta: float) -> void:
	var chest := Transform3D.IDENTITY
	if not first_person:
		chest = upper.get_parent().transform * upper.transform
		target("Spine",Transform3D(between(Basis.IDENTITY,chest.basis,.58),chest*Vector3(0,1.33,0)))
		target("Chest",Transform3D(chest.basis,chest*Vector3(0,1.7,0)))
		target("Neck",Transform3D(chest.basis*between(Basis.IDENTITY,socket.basis,.38),chest*Vector3(0,2.020,-.036)))
		target("Head",chest*socket.transform.orthonormalized())
	for j in 2:
		var suffix := "L" if j==0 else "R"
		var sign_x := -1.0 if j==0 else 1.0
		var chain: Array = arms[j]
		var shoulder: Transform3D = chest*chain[0].transform
		var elbow: Transform3D = chain[1].transform if first_person else shoulder*chain[1].transform
		var hand: Transform3D = chain[2].transform if first_person else elbow*chain[2].transform
		var pivot := Vector3(.093*sign_x,1.977,-.025)
		var clav := between(chest.basis,shoulder.basis,.23)
		if first_person:
			# Camera arms stretch with their IK target and have no torso.
			clav = shoulder.basis
			var mount := shoulder.origin-clav*Vector3(.269*sign_x,1.971,-.002)
			target("Clavicle"+suffix,Transform3D(clav,mount+clav*pivot))
		else:
			target("Clavicle"+suffix,Transform3D(clav,chest*pivot))
		target("Shoulder"+suffix,shoulder)
		target("ElbowFold"+suffix,Transform3D(between(shoulder.basis,elbow.basis,.5),elbow.origin))
		target("Elbow"+suffix,elbow)
		# Share pronation with the lower arm without dragging the elbow.
		var relative := elbow.basis.orthonormalized().inverse()*hand.basis
		var twist := relative.get_rotation_quaternion()
		var pronation := wrapf(2.*atan2(twist.y,twist.w),-PI,PI)
		var radius := elbow.basis*Basis(Vector3.UP,pronation*.62)
		target("Twist"+suffix,Transform3D(radius,elbow*Vector3(0,-.24,0)))
		target("Wrist"+suffix,hand)
		var closed: bool = first_person or not chain[2].get_meta("open_hand",false)
		curls[j]=move_toward(curls[j],1. if closed else 0.,delta*11.)
		fingers(j,hand,curls[j],chain[2].get_meta("wide_grip",0.),chain[2].get_meta("pinch",0.))
		if first_person: continue
		var leg: Array=legs[j]
		var hip: Transform3D=leg[0].transform
		var knee: Transform3D=hip*leg[1].transform
		var foot: Transform3D=knee*leg[2].transform
		target("Hip"+suffix,hip)
		target("KneeFold"+suffix,Transform3D(between(hip.basis,knee.basis,.5),knee.origin))
		target("Knee"+suffix,knee)
		target("Ankle"+suffix,foot)
		var roll := clampf(foot.basis.get_euler().x,0.,.6)
		bones.set_bone_pose_rotation(indices["Ball"+suffix],Quaternion(Vector3.RIGHT,-roll*.55))

func fingers(j: int, hand: Transform3D, grip: float, wide: float, pinch: float) -> void:
	var normal: Array = hand_poses[j][0]
	var broad: Array = hand_poses[j][1]
	for k in normal.size():
		var open: Transform3D = normal[k][1]
		if pinch>0.:
			open=open.interpolate_with(hand_poses[j][2][k][1],pinch)
		var hold: Transform3D = normal[k][2]
		if wide>0. and grip>0.:
			hold=hold.interpolate_with(broad[k][2],wide)
		var pose := hold if grip==1. else open if grip==0. else open.interpolate_with(hold,grip)
		bones.set_bone_global_pose(normal[k][0],hand*pose)
