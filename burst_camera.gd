extends RefCounted

# The camera starts on the head socket, then arcs around the same attack axis
# as the dash. Blending to the live gameplay camera restores either perspective.
var orbit_sign := 1.0
var large_foe := 0.0

func prepare(fight) -> void:
	var forward: Vector3 = fight.skill_direction
	var side := Vector3.UP.cross(forward)
	var origin: Vector3 = fight.skill_origin
	var end: Vector3 = origin + forward * fight.skill_finisher_travel
	large_foe = 0.0
	var right_score := 0.0
	var left_score := 0.0
	for mob in fight.mobs:
		if mob.hp <= 0.0:
			continue
		var at: Vector3 = mob.body.position
		var spread := float(mob.body.get_meta("size",1.0))
		var closest := origin if end.is_equal_approx(origin) else Geometry3D.get_closest_point_to_segment(at,origin,end)
		var proximity := 1.0-smoothstep(2.6,6.2,at.distance_to(closest))
		large_foe = maxf(large_foe,clampf((spread-1.32)/0.97,0.0,1.0)*proximity)
		var center := at + Vector3.UP*spread*0.75
		if proximity <= 0.0:
			continue
		for travel in [0.52,1.0]:
			var chest := origin.lerp(end,travel)+Vector3.UP*1.55
			var back := chest-forward*1.72+Vector3.UP*0.55
			right_score += _occlusion(chest,back+side*3.4,center,spread)
			left_score += _occlusion(chest,back-side*3.4,center,spread)
	orbit_sign = -1.0 if left_score+0.15<right_score else 1.0

func _occlusion(subject: Vector3, eye: Vector3, center: Vector3, spread: float) -> float:
	if (center-subject).dot(eye-subject)<0.1:
		return 0.0
	var closest := Geometry3D.get_closest_point_to_segment(center,subject,eye)
	var overlap := maxf(0.0,spread*0.91+0.34-closest.distance_to(center))
	return overlap*overlap

func frame(camera: Camera3D, fight, t: float, first: bool) -> void:
	var gameplay := camera.global_transform
	var gameplay_fov := camera.fov
	var hero: Node3D = fight.hero
	var head: Node3D = hero.get_meta("head_socket")
	var face := head.to_global(Vector3(0,0.158,0.095))
	var axis: Vector3 = fight.skill_direction.normalized()
	var face_axis := head.global_transform.basis.z.normalized()
	face_axis.y = 0.0
	face_axis = face_axis.normalized()
	var front := axis.lerp(face_axis,0.72*(1.0-smoothstep(0.23,0.47,t))).normalized()
	var side := Vector3.UP.cross(front).normalized()
	var pull := smoothstep(0.265,0.49,t)
	var sweep := smoothstep(0.245,0.62,t)
	var thrust := sin(PI*smoothstep(0.715,0.89,t))
	var angle := deg_to_rad(lerpf(10.0,orbit_sign*(109.0+large_foe*13.0),sweep) + orbit_sign*11.0*smoothstep(0.56,0.80,t))
	var distance := lerpf(1.38-0.28*smoothstep(0.0,0.26,t),4.10+1.12*large_foe,pull)-0.30*thrust
	var focus := face.lerp(hero.global_position+Vector3.UP*1.38+axis*(0.78+0.49*thrust),pull)
	focus += side * lerpf(-0.105,-0.22,pull)
	var eye := focus + (front*cos(angle)+side*sin(angle))*distance
	eye.y += lerpf(0.09,0.34+large_foe*1.38,pull) + sin(PI*sweep)*0.30 - thrust*0.14
	var radius := Vector2(eye.x,eye.z).limit_length(22.65)
	eye = Vector3(radius.x,maxf(0.5,eye.y),radius.y)
	camera.global_position = eye
	camera.look_at(focus)
	camera.rotate_object_local(Vector3.BACK,deg_to_rad(lerpf(-3.0,2.1,pull)-2.0*thrust))
	var release := smoothstep(0.855,1.0,t)
	camera.global_transform = camera.global_transform.interpolate_with(gameplay,release)
	camera.fov = lerpf(lerpf(34.5,56.5+large_foe*3.0,pull)-thrust*4.5,gameplay_fov,release)
	camera.near = 0.04
	camera.cull_mask = 1 | 2 | (8 if t>=0.32 else 0)
	if first and release>0.73:
		camera.cull_mask = 1 | 4 | 8
