extends RefCounted

# The arena's continuous outer curb starts at radius 21. Pipes and bridge rails
# rise beyond it. Limit the spring arm before it reaches the machinery.
const EYE_HEIGHT := 2.30
const CAMERA_LIMIT := 22.65
const RIGHT_SHOULDER := 0.83
const BOOM := 2.98
const SENSITIVITY := 0.00225

var yaw := 0.0
var pitch := deg_to_rad(-10.5)
var follow := Vector3.ZERO
var aim_hot := false
var aim_kind := -1
var aim_breed: int = -1
var rear_danger := Vector2.ZERO
var scope_blend := 0.0
var duel_frame := 0.0
var beam_frame := 0.0
var lock_weight := 0.0
var lock_focus := Vector3.ZERO

func reset() -> void:
	yaw = 0.0
	pitch = deg_to_rad(-10.5)
	scope_blend = 0.0
	duel_frame = 0.0
	beam_frame = 0.0
	lock_weight = 0.0
	aim_hot = false
	rear_danger = Vector2.ZERO

func rotate_mouse(pixels: Vector2, sensitivity: float) -> void:
	var gain := sensitivity * lerpf(1.0,0.62,scope_blend)
	yaw = wrapf(yaw - pixels.x * SENSITIVITY * gain, -PI, PI)
	pitch = clampf(pitch - pixels.y * SENSITIVITY * gain, deg_to_rad(-65), deg_to_rad(57))

func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func _clip_arm(pivot: Vector3, wanted: Vector3) -> Vector3:
	var end := Vector2(wanted.x, wanted.z)
	if end.length_squared() <= CAMERA_LIMIT * CAMERA_LIMIT:
		return wanted
	var start := Vector2(pivot.x, pivot.z)
	var arm := end - start
	var a := maxf(arm.length_squared(), 0.00001)
	var b := start.dot(arm)
	var c := start.length_squared() - CAMERA_LIMIT * CAMERA_LIMIT
	var fraction := clampf((-b + sqrt(maxf(0.0, b*b-a*c))) / a, 0.0, 1.0)
	return pivot.lerp(wanted, fraction)

# Cosmetic geometry between the shoulder and the lens must not become a
# full-screen obstruction. Keep the controller, telegraph and hit mesh alive.
func clear_lens(fight,eye:Vector3,direction:Vector3,player:Vector3) -> void:
	var depth:=direction.dot(player-eye)
	for m in fight.mobs:
		if m.hp<=0.: continue
		var body:Node3D=m.body
		var delta:Vector3=body.global_position+Vector3.UP*m.size-eye
		var along:=delta.dot(direction)
		var width:=maxf(.95,m.size*1.48)
		var behind:=along<depth-.38 and along<width+.75 and along> -width*1.4
		var puppet:Node3D=body.get_meta("puppet")
		puppet.visible=not (behind and delta.slide(direction).length_squared()<width*width)
	var objective=fight.water.contract
	if objective.event==1 and is_instance_valid(objective.prop):
		var delta:Vector3=objective.at+Vector3.UP*1.6-eye
		objective.prop.visible=delta.dot(direction)>depth-.25 or delta.slide(direction).length()>1.55

func update(camera: Camera3D, fight, dt: float, first: bool, shake: float, clock: float, snap: bool) -> void:
	var shooting: bool = fight.is_shooter()
	var scoped := 1.0 if shooting and fight.water.aiming else 0.0
	scope_blend = scoped if snap else lerpf(scope_blend,scoped,1.0-exp(-14.0*dt))
	var beam_wanted := 1.0 if shooting and fight.water.spraying_beam() else 0.0
	beam_frame = beam_wanted if snap else lerpf(beam_frame,beam_wanted,1.0-exp(-9.0*dt))
	if shooting:
		first = false
		camera.fov = lerpf(64.0,43.5,scope_blend)
	var player: Vector3 = fight.hero.global_position
	var marked = fight.lock_target()
	var binding: bool = first and fight.parry_busy() and fight.guard.target != null
	var steering: bool = marked!=null and not binding
	if marked!=null:
		lock_focus = fight.lock_focus(marked)
	lock_weight = float(steering) if snap else lerpf(lock_weight,float(steering),1.0-exp(-15.0*dt))
	if steering:
		var delta := lock_focus-player
		var horizontal := Vector2(delta.x,delta.z).length()
		if horizontal>0.06:
			var catch_up := 1.0 if snap else 1.0-exp(-12.0*dt)
			yaw = lerp_angle(yaw,atan2(-delta.x,-delta.z),catch_up)
			var desired_pitch := atan2(delta.y-EYE_HEIGHT-fight.jump_height(),horizontal) if first else deg_to_rad(-9.5)
			pitch = lerpf(pitch,clampf(desired_pitch,deg_to_rad(-65.0),deg_to_rad(52.0)),catch_up)
	var flat := forward()
	var right := flat.cross(Vector3.UP)
	var direction := (flat*cos(pitch) + Vector3.UP*sin(pitch)).normalized()
	var height: float = fight.jump_height()
	var target := player + Vector3.UP * (1.68 + height*0.47)
	if shooting and fight.linked() and fight.coop.down.has(fight.coop.local_id()):
		var id:int=fight.coop.local_id()
		var age:float=fight.coop.rescue.get(id,0.)
		var lift:=smoothstep(.08,.88,age) if fight.coop.down[id]==0 else 1.-smoothstep(0.,.72,age)
		target.y=player.y+lerpf(.70,1.68,lift)
	follow = target if snap else follow.lerp(target, 1.0 - exp(-19.0*dt))
	var eye: Vector3
	if first:
		eye = player + Vector3.UP*(EYE_HEIGHT + height) + flat*0.09
	else:
		var shoulder := lerpf(1.04 if shooting else RIGHT_SHOULDER,0.72,scope_blend)+beam_frame*lerpf(0.69,0.20,scope_blend)
		var pivot := follow + right*shoulder + Vector3.UP*(0.24*scope_blend+0.12*beam_frame)
		var desired:=pivot-direction*lerpf(3.65 if shooting else BOOM,1.85,scope_blend)+Vector3.UP*.20
		if fight.network!=null:
			var contact:Dictionary=fight.water.solid(pivot,desired)
			eye=Vector3(contact.position).move_toward(pivot,.20) if not contact.is_empty() else desired
		else: eye=_clip_arm(pivot,desired)
		eye.y = maxf(eye.y, 0.95 if Vector2(eye.x,eye.z).length() < 20.6 else 1.43)
	if not first and not shooting:
		var near_target := 0.0
		if not fight.mobs.is_empty() and fight.skill_id != "r":
			var offset: Vector3 = fight.mobs[0].body.global_position-player
			near_target = (1.0-smoothstep(2.8,5.6,offset.length()))*smoothstep(0.1,0.7,flat.dot(offset.normalized()))
		duel_frame = near_target if snap else lerpf(duel_frame,near_target,1.0-exp(-7.0*dt))
		if duel_frame>0.001:
			# Swing the shoulder arm outward while keeping the same central aim point.
			var focus := eye+direction*5.0
			eye = _clip_arm(follow,eye+(right*1.32+Vector3.UP*0.46-direction*0.72)*duel_frame)
			direction = eye.direction_to(focus)
	if shake > 0.002:
		var strength := shake * (0.27 if first else 0.52)
		eye += right*sin(clock*97.0)*strength + Vector3.UP*sin(clock*83.0)*strength*0.44
	if lock_weight>0.002 and not shooting:
		var bearing := eye.direction_to(lock_focus)
		if bearing.length_squared()>0.5:
			direction = direction.slerp(bearing,lock_weight).normalized()
	if shooting: clear_lens(fight,eye,direction,player)
	camera.position = eye
	camera.look_at(eye + direction, Vector3.UP)
	# Aim originates at the centre reticle. Converge the fighter's strike on the
	# visible target to account for the third-person camera's shoulder offset.
	var ray_distance := 30.0
	if direction.y < -0.025:
		ray_distance = clampf((0.64-eye.y)/direction.y, 1.1, 30.0)
	var nearest := INF
	aim_kind = -1
	var target_body := Vector3.ZERO
	var danger_dist := 5.2
	var danger := Vector2.ZERO
	for mob in fight.mobs:
		if mob.hp <= 0.0:
			continue
		var loc: Vector3 = mob.body.global_position
		var centre := loc + Vector3.UP * (0.72 * float(mob.size) / 0.47)
		var along := (centre-eye).dot(direction)
		if (loc-player).dot(flat) > 0.10 and along > 0.15 and along < nearest and along < 31.0:
			var radius: float = maxf(0.30, mob.size*1.12)
			if centre.distance_squared_to(eye + direction*along) < radius*radius:
				nearest = along
				aim_kind = mob.kind
				target_body = loc
		var delta := loc-player
		var distance := delta.length()
		if distance > 0.01 and distance < danger_dist:
			var bearing := delta / distance
			if bearing.dot(flat) < 0.18:
				danger_dist = distance
				danger = Vector2(bearing.dot(right), -bearing.dot(flat)).normalized()
	aim_hot = nearest < INF
	rear_danger = danger
	var aim: Vector3 = target_body if aim_hot else eye+direction*ray_distance
	var ground_offset := Vector3(aim.x-player.x,0,aim.z-player.z)
	if ground_offset.dot(flat) < 0.40 and not aim_hot:
		aim = player + flat*2.5
	if shooting:
		fight.water.set_ray(eye,direction)
		var hit: Dictionary = fight.water.trace(fight,eye,direction,fight.water.BASE_RANGE+2.5*fight._rank("nozzle"))
		aim_hot = hit.mob != null
		aim_kind = int(hit.mob.kind) if aim_hot else -1
		aim_breed=int(hit.mob.breed) if aim_hot else -1
		fight.set_view_aim(flat,hit.end)
	else:
		fight.set_view_aim(flat,Vector3(aim.x,0,aim.z))
