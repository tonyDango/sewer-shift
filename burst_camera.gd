extends RefCounted

# The camera starts on the head socket, then arcs around the same attack axis
# as the dash. Blending to the live gameplay camera restores either perspective.
var orbit_sign := 1.0
var large_foe := 0.0
var deathblow_side := Vector3.ZERO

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

func _compose(camera: Camera3D, eye: Vector3, focus: Vector3, lens: float, roll: float) -> void:
	var radius := Vector2(eye.x,eye.z).limit_length(22.45)
	var origin := Vector3(radius.x,maxf(0.36,eye.y),radius.y)
	camera.global_position = origin
	camera.look_at(focus if origin.distance_squared_to(focus)>0.001 else focus+Vector3.FORWARD)
	camera.rotate_object_local(Vector3.BACK,deg_to_rad(roll))
	camera.fov = lens

func frame(camera: Camera3D, fight, t: float, first: bool) -> void:
	var gameplay := camera.global_transform
	var gameplay_fov := camera.fov
	var hero: Node3D = fight.hero
	var head: Node3D = hero.get_meta("head_socket")
	var face := head.to_global(Vector3(0,0.155,0.095))
	var head_forward := head.global_basis.z.normalized()
	var face_side := head.global_basis.x.normalized()
	var axis: Vector3 = fight.skill_direction.normalized()
	var side := Vector3.UP.cross(axis).normalized()*orbit_sign
	var arms: Array = hero.get_meta("arms")
	var prop: Node3D = arms[0][2].get_node("Plunger")
	var grip := prop.to_global(Vector3.UP*0.20)
	var ground := hero.global_position
	var eye: Vector3
	var focus: Vector3
	var lens: float
	var roll: float
	if t < 0.15:
		# Low detail insert. The wrist turns into frame before the cut on the lift.
		var ease := smoothstep(0.0,0.15,t)
		focus = grip.lerp(face,0.29+ease*0.14)
		eye = focus + axis*(1.60-ease*0.14)-face_side*0.35-Vector3.UP*(0.28-ease*0.21)
		lens = lerpf(43.0,36.0,ease)
		roll = lerpf(-9.0,-3.0,ease)
	elif t < 0.315:
		# Deliberately hold the eyes still while the shoulder and silhouette move.
		var ease := smoothstep(0.15,0.30,t)
		var portrait_scale := head.scale.x
		focus = face + (-face_side*(0.088-0.035*ease) + Vector3.UP*0.013)*portrait_scale
		eye = face + (head_forward*(1.00-0.102*ease) + face_side*(0.354-0.149*ease)+Vector3.UP*(0.051-0.075*ease))*portrait_scale
		lens = 32.8-1.2*ease
		roll = lerpf(2.5,-1.2,ease)
	elif t < 0.623:
		# Track parallel to the dash. A slight lag leaves space ahead of the strike.
		var sweep := smoothstep(0.315,0.622,t)
		var whip := 1.0-smoothstep(0.315,0.363,t)
		focus = ground+Vector3.UP*(1.27+large_foe*0.22)+axis*(0.83+0.52*sweep)
		eye = ground + side*(3.57+large_foe*1.15+0.65*whip)+axis*(0.88-3.1*sweep)+Vector3.UP*(0.71+sweep*0.63+0.88*large_foe)
		lens = 56.5+whip*8.0+3.0*large_foe
		roll = lerpf(-7.0,2.0,sweep)*orbit_sign
	elif t < 0.813:
		# The boom starts near the floor. Keep both cups and the landing in frame.
		var rise := smoothstep(0.623,0.802,t)
		focus = ground+axis*(0.68+0.42*rise)+Vector3.UP*(1.79+0.48*sin(rise*PI))
		eye = ground + side*(4.24+large_foe*1.2)-axis*(2.63-0.72*rise)+Vector3.UP*(0.40+1.60*rise+0.92*large_foe)
		lens = 61.5-4.0*rise
		roll = orbit_sign*lerpf(3.0,-4.1,rise)
	else:
		# Reverse the height on impact. This high three-quarter includes the target.
		var recoil := sin(smoothstep(0.813,0.871,t)*PI)
		var settle := smoothstep(0.835,0.939,t)
		focus = ground+axis*(1.12-0.46*settle)+Vector3.UP*(1.12+0.23*settle)
		eye = ground+side*(3.85+0.80*large_foe+0.43*recoil)-axis*(2.58+0.85*large_foe)+Vector3.UP*(3.12+1.06*large_foe-1.25*settle)
		lens = 55.0+4.0*recoil-3.0*settle
		roll = orbit_sign*(2.8*(1.0-settle))
	# The first two cuts stay on the performer's hands and face. During
	# the travel and impact cuts, lead the composition toward the opponent.
	var marked = fight.lock_target()
	if marked!=null and t>=0.315:
		var opponent: Vector3 = fight.lock_focus(marked)
		var lead := (opponent-focus).limit_length(2.8)
		var framing := smoothstep(0.315,0.382,t)*(1.0-smoothstep(0.90,1.0,t))
		focus += lead*0.48*framing
	_compose(camera,eye,focus,lens,roll)
	if t >= 0.623 and t < 0.813:
		# Allow for both grips on high and mirrored poses under the letterbox.
		var half_lens := tan(deg_to_rad(camera.fov*0.5))
		var widen := 1.0
		for limb: Array in arms:
			var weapon: Node3D = limb[2].get_node("Plunger")
			var point := camera.to_local(weapon.to_global(Vector3.UP*0.66))
			if point.z < -0.12:
				widen = maxf(widen,absf(point.y)/(0.73*-point.z*half_lens))
		camera.fov = rad_to_deg(2.0*atan(half_lens*minf(widen,1.48)))
	var release := smoothstep(0.904,1.0,t)
	camera.global_transform = camera.global_transform.interpolate_with(gameplay,release)
	camera.fov = lerpf(camera.fov,gameplay_fov,release)
	camera.near = 0.04
	camera.cull_mask = 1 | 2 | (8 if t>=0.315 else 0)
	if first and release>0.73:
		camera.cull_mask = 1 | 4 | 8

# Hold the same side of the action line across the cut. Prefer the gameplay
# camera's flank unless it would put the lens against the outer pipework.
func deathblow_frame(camera: Camera3D, fight, t: float, first: bool, shake: bool) -> void:
	var hero: Node3D = fight.hero
	var target = fight.duel.execution_target
	var enemy: Node3D = target.body
	var gameplay := camera.global_transform
	var original_fov := camera.fov
	var axis := (enemy.global_position - hero.global_position).slide(Vector3.UP).normalized()
	if axis.length_squared() < 0.1:
		axis = hero.global_basis.z.normalized()
	var flank := axis.cross(Vector3.UP).normalized()
	var midpoint := hero.global_position.lerp(enemy.global_position, 0.46)
	if deathblow_side == Vector3.ZERO:
		var wall := midpoint.slide(Vector3.UP)
		if wall.length() > 17.0 and absf(wall.normalized().dot(flank)) > 0.2:
			deathblow_side = -flank if wall.dot(flank) > 0.0 else flank
		else:
			deathblow_side = flank if (gameplay.origin - midpoint).dot(flank) >= 0.0 else -flank
	var side := flank if deathblow_side.dot(flank) >= 0.0 else -flank
	var size := float(enemy.get_meta("size", 1.0))
	var head: Node3D = hero.get_meta("head_socket")
	var face := head.to_global(Vector3(0, 0.12, 0.08))
	var arms: Array = hero.get_meta("arms")
	var weapon: Node3D = arms[0][2].get_node("Plunger")
	var cup := weapon.to_global(Vector3.UP * 0.66)
	var chest: Vector3 = fight.rush.execution_site(target)
	var focus: Vector3
	var eye: Vector3
	var lens: float
	var roll: float
	if t < 0.50:
		# Round the trapping arm at eye level, then descend with the rising tool.
		var draw := smoothstep(0.08, 0.43, t)
		focus = face.lerp(chest, 0.42 + 0.12 * draw)
		eye = focus + side * (3.45 + size * 0.42 - 0.82 * draw) + axis * lerpf(-1.38, 0.78, draw)
		eye.y += lerpf(0.24, -0.53, draw)
		lens = lerpf(48.0, 43.0, draw)
		roll = lerpf(0.0, -3.3, draw)
	else:
		# Cut on contact to the two-shot. Pull out and rise with the falling foe.
		var resolve := smoothstep(0.54, 0.85, t)
		var kick := sin(PI * smoothstep(0.50, 0.60, t)) if shake else 0.0
		focus = face.lerp(chest, 0.57).lerp(cup, 0.20 * (1.0 - resolve))
		eye = focus + side * (3.06 + 0.46 * size + 0.73 * resolve + 0.11 * kick) - axis * (1.23 + 0.70 * resolve)
		eye.y += lerpf(-0.25, 0.92, resolve)
		lens = lerpf(48.0, 52.5, resolve) + 1.5 * kick
		roll = lerpf(1.8, 0.0, resolve)
	_compose(camera, eye, focus, lens, roll)
	# Reserve space for both faces and cup tips inside the cinematic bars,
	# including the tall pump and a narrow game window.
	var bounds := camera.get_viewport().get_visible_rect().size
	var aspect := bounds.x / maxf(1.0, bounds.y)
	var boss_face: Vector3 = fight.lock_focus(target)
	var other_cup: Node3D = arms[1][2].get_node("Plunger")
	var waist := hero.global_position + Vector3.UP * 1.08
	var marks := [face, waist, boss_face, chest, cup, other_cup.to_global(Vector3.UP * 0.66)]
	var retreat := 0.0
	var comfortable := tan(deg_to_rad(32.0))
	for mark: Vector3 in marks:
		var local := camera.to_local(mark)
		retreat = maxf(retreat, maxf(absf(local.y) / 0.76, absf(local.x) / (0.86 * aspect)) / comfortable + local.z)
	if retreat > 0.0:
		_compose(camera, camera.global_position + camera.global_basis.z * retreat, focus, lens, roll)
	var half_lens := tan(deg_to_rad(lens * 0.5))
	for mark: Vector3 in marks:
		var local := camera.to_local(mark)
		var depth := maxf(-local.z, 0.1)
		half_lens = maxf(half_lens, maxf(absf(local.y) / 0.76, absf(local.x) / (0.86 * aspect)) / depth)
	camera.fov = rad_to_deg(2.0 * atan(half_lens))
	var framing := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.82, 1.0, t))
	camera.global_transform = gameplay.interpolate_with(camera.global_transform, framing)
	camera.fov = lerpf(original_fov, camera.fov, framing)
	camera.near = 0.04
	camera.cull_mask = 1 | 4 | 8 if first and framing < 0.18 else 1 | 2 | 8
