extends RefCounted

const Edge = preload("res://blade_geometry.gd")
const Body = preload("res://keeper_motion.gd")
const FERRULE := 0.346

# Shared rendezvous in world space. Both brass ferrules and one sampled point
# on the cutting edge meet here before the attacker recoils.
static func site(hero: Node3D, sign_x: float) -> Vector3:
	return hero.to_global(Vector3(-0.12-0.060*sign_x,1.72,0.60))

static func safe_distance(model: Node3D, landing: Vector3, player: Vector3, beat: int) -> bool:
	var kind := int(model.get_meta("kind"))
	if kind!=4 and kind!=5: return false
	var sign_x := 1.0 if kind==4 or beat%2==0 else -1.0
	var direction := player.direction_to(landing)
	if direction.length_squared()<0.01: direction = -model.global_basis.z.normalized()
	var right := Vector3.UP.cross(direction)
	var where := player + Vector3.UP*1.72+direction*0.60 + right*(-0.12-0.060*sign_x)
	var slot := beat%2 if kind==5 else 0
	var shoulder: Node3D = model.get_meta("appendages")[slot]
	var mag := float(model.get_meta("size"))
	var side := -1.0 if slot==0 else 1.0
	# The authoritative contact pose is the last frame of _weapon_pose.
	var body_rotation := Basis.from_euler(Vector3(.24,-side*.52,-side*.17))
	var shoulder_at := landing+model.global_basis*((body_rotation*shoulder.position+Vector3.DOWN*.052)*mag)
	var limit := ((shoulder.get_meta("elbow") as Node3D).position.length()+(shoulder.get_meta("grip") as Node3D).position.length())*mag*.94
	var distance := shoulder_at.distance_to(where)
	if distance <= 0.04: return false
	var radius := Edge.edge(Edge.profile(model),slot,.965).length()*mag
	# No damage and no guard prompt can originate beyond the sharpened edge.
	return distance<limit+radius-.016

static func shaft(hero: Node3D, hand: int, sign_x: float) -> Vector3:
	var side := 1.0 if hand==0 else -1.0
	var height := 0.60 if side==sign_x else 0.75
	return (hero.global_basis*Vector3(side*0.72,height,0.32)).normalized()

static func body_pose(hero: Node3D) -> void:
	var w := float(hero.get_meta("blade_weight",0.0))
	if w<=0.0: return
	var site_world: Vector3 = hero.get_meta("blade_site")
	var side := float(hero.get_meta("blade_side",1.0))
	var arms: Array = hero.get_meta("arms")
	for i in 2:
		var upper: Node3D = arms[i][0]
		var fore: Node3D = arms[i][1]
		var hand: Node3D = arms[i][2]
		var tool := hand.get_node("Plunger") as Node3D
		var desired := shaft(hero,i,side)
		var old := [upper.quaternion,fore.quaternion,hand.quaternion]
		var orientation := Basis(Quaternion(tool.global_basis.y.normalized(),desired))*hand.global_basis.orthonormalized()
		var target := site_world - desired*FERRULE*tool.global_basis.y.length()-orientation*(tool.position*hand.global_basis.get_scale())
		var local := upper.get_parent_node_3d().to_local(target)-upper.position
		var elbow_pole := Vector3(-0.9 if i==0 else 0.9,-0.44,-0.28)
		Body._bend_chain(upper,fore,hand,local,elbow_pole)
		hand.basis = fore.global_basis.orthonormalized().inverse()*orientation
		if w<0.999:
			upper.quaternion=(old[0] as Quaternion).slerp(upper.quaternion,w)
			fore.quaternion=(old[1] as Quaternion).slerp(fore.quaternion,w)
			hand.quaternion=(old[2] as Quaternion).slerp(hand.quaternion,w)

static func first_person(hands, hero: Node3D, where: Vector3, side: float, w: float) -> void:
	var point: Vector3 = hands.to_local(where)
	if w<=0.0 or point.z> -0.12 or absf(point.x)>1.35:
		return
	for i in 2:
		var arm: Array = hands.limbs[i]
		var weapon := (arm[2] as Node3D).get_node("Plunger") as Node3D
		var original: Vector3 = hands.to_local(weapon.global_position)
		var dir: Vector3 = hands.global_basis.inverse()*shaft(hero,1-i,side)
		var present: Vector3 = hands.global_basis.inverse()*weapon.global_basis.y.normalized()
		var wanted := point-dir*FERRULE
		hands._place_arm(arm,-1.0 if i==0 else 1.0,original.lerp(wanted,w),present.slerp(dir,w).normalized())

# Solve the attacker's arm and the curved blade together. Each candidate
# gives two sphere radii (upper-body reach and distance down the cutting edge).
# Their intersection gives a grip that can hold the contact without stretching.
static func lock_edge(model: Node3D, beat: int, where: Vector3) -> Dictionary:
	var kind := int(model.get_meta("kind"))
	var slot := beat%2 if kind==5 else 0
	var shoulder: Node3D = model.get_meta("appendages")[slot]
	var elbow: Node3D = shoulder.get_meta("elbow")
	var grip := Edge.grip(model,beat)
	var origin := shoulder.global_position
	var distance := origin.distance_to(where)
	if distance < 0.04: return {}
	var toward := origin.direction_to(where)
	var original := grip.global_position
	var plane := (original-origin).slide(toward)
	if plane.length_squared()<0.001:
		plane = (model.global_basis.x+Vector3.UP*0.20).slide(toward)
	plane = plane.normalized()
	var scale := shoulder.global_basis.y.length()
	var reach := (elbow.position.length()+grip.position.length())*scale*0.94
	var best := INF
	var chosen := Vector3.ZERO
	var edge_local := Vector3.ZERO
	for sample in 21:
		var t := lerpf(0.035,0.965,sample/20.0)
		var blade := Edge.edge(Edge.profile(model),slot,t)
		var radius := blade.length()*scale
		var along := (reach*reach-radius*radius+distance*distance)/(2.0*distance)
		if absf(along)>reach: continue
		var elbow_room := sqrt(maxf(0.0,reach*reach-along*along))
		var candidate := origin+toward*along+plane*elbow_room
		var cost := candidate.distance_squared_to(original)+0.10*absf(t-0.61)
		if cost<best:
			best=cost
			chosen=candidate
			edge_local=blade
	if best==INF: return {}
	var old_orientation := grip.global_basis.orthonormalized()
	var blade_dir := (old_orientation*edge_local).normalized()
	var alignment := Basis(Quaternion(blade_dir,chosen.direction_to(where)))
	var local_target := shoulder.get_parent_node_3d().to_local(chosen)-shoulder.position
	Body._bend_chain(shoulder,elbow,grip,local_target,Vector3(-1.0 if slot==0 else 1.0,0.10,-0.43))
	grip.basis = elbow.global_basis.orthonormalized().inverse()*alignment*old_orientation
	return {"grip":grip,"edge":edge_local}

static func remember(model: Node3D) -> void:
	var torso: Node3D = model.get_meta("puppet")
	var joints: Array = [torso]
	for shoulder: Node3D in model.get_meta("appendages"):
		joints.append_array([shoulder,shoulder.get_meta("elbow"),shoulder.get_meta("grip")])
	joints.append_array(model.get_meta("boots"))
	var pose := []
	for bone: Node3D in joints:
		pose.append([bone,bone.transform])
	model.set_meta("blade_lock_pose",pose)

static func recoil(model: Node3D, stun: float) -> void:
	if not model.has_meta("blade_lock_pose"): return
	var weight := smoothstep(0.90,0.64,stun)
	if weight>=0.999:
		model.remove_meta("blade_lock_pose")
		return
	for sample: Array in model.get_meta("blade_lock_pose"):
		var bone: Node3D = sample[0]
		var saved: Transform3D = sample[1]
		bone.transform=saved.interpolate_with(bone.transform,weight)
