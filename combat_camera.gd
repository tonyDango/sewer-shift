extends RefCounted

# The arena's continuous outer curb starts at radius 21. Pipes and bridge rails
# rise beyond it. Limit the spring arm before it reaches the machinery.
const CAMERA_LIMIT := 22.65
const RIGHT_SHOULDER := 0.83
const BOOM := 2.98
const SENSITIVITY := 0.00225

var yaw := 0.0
var pitch := deg_to_rad(-10.5)
var follow := Vector3.ZERO
var aim_hot := false
var aim_kind := -1
var rear_danger := Vector2.ZERO

func reset() -> void:
	yaw = 0.0
	pitch = deg_to_rad(-10.5)
	aim_hot = false
	rear_danger = Vector2.ZERO

func rotate_mouse(pixels: Vector2, sensitivity: float) -> void:
	yaw = wrapf(yaw - pixels.x * SENSITIVITY * sensitivity, -PI, PI)
	pitch = clampf(pitch - pixels.y * SENSITIVITY * sensitivity, deg_to_rad(-65), deg_to_rad(57))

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

func update(camera: Camera3D, fight, dt: float, first: bool, shake: float, clock: float, snap: bool) -> void:
	var player: Vector3 = fight.hero.global_position
	var flat := forward()
	var right := flat.cross(Vector3.UP)
	var direction := (flat*cos(pitch) + Vector3.UP*sin(pitch)).normalized()
	var height: float = fight.jump_height()
	var target := player + Vector3.UP * (1.68 + height*0.47)
	follow = target if snap else follow.lerp(target, 1.0 - exp(-19.0*dt))
	var eye: Vector3
	if first:
		eye = player + Vector3.UP*(2.33 + height) + flat*0.09
	else:
		var pivot := follow + right * RIGHT_SHOULDER
		eye = _clip_arm(pivot, pivot - direction*BOOM + Vector3.UP*0.20)
		eye.y = maxf(eye.y, 0.95 if Vector2(eye.x,eye.z).length() < 20.6 else 1.43)
	if shake > 0.002:
		var strength := shake * (0.27 if first else 0.52)
		eye += right*sin(clock*97.0)*strength + Vector3.UP*sin(clock*83.0)*strength*0.44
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
	fight.set_view_aim(flat, Vector3(aim.x,0,aim.z))
