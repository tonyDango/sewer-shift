extends RefCounted

const Rig = preload("res://water_rig.gd")
const Effects = preload("res://water_fx.gd")
const MAGAZINE: = 24
const RELOAD_TIME: = 1.48
const SHOT_PERIOD: = 0.128
const LASER_DURATION: = 6.0
const DASH_DURATION: = 0.37
const DASH_TRAVEL: = 5.4
const BASE_RANGE: = 30.0

var rig: = Rig.new()
var fx: Node3D
var ammo: = MAGAZINE
var capacity: = MAGAZINE
var shots_fired: = 0
var reload_elapsed: = -1.0
var reload_length: = RELOAD_TIME
var aim_origin: = Vector3.ZERO
var aim_direction: = Vector3.FORWARD
var aiming: = false
var ads: = 0.0
var laser_time: = 0.0
var laser_tick: = 0.0
var hit_flash: = 0.0
var kill_flash: = 0.0
var recoil: = 0.0
var cooldown: = 0.0
var buffered: = 0.0
var press_armed: = true
var dash_elapsed: = -1.0
var dash_origin: = Vector3.ZERO
var dash_direction: = Vector3.FORWARD
var control_pose: = 0.0
var dash_spray: = 0.0

func start(fight) -> void :
	ammo = MAGAZINE
	capacity = MAGAZINE
	shots_fired = 0
	reload_elapsed = -1.0
	aiming = false
	ads = 0.0
	laser_time = 0.0
	laser_tick = 0.0
	hit_flash = 0.0
	kill_flash = 0.0
	recoil = 0.0
	cooldown = 0.0
	buffered = 0.0
	dash_elapsed = -1.0
	control_pose = 0.0
	dash_spray = 0.0
	press_armed = not Input.is_action_pressed("fire")
	aim_origin = fight.hero.position + Vector3.UP * 1.75
	aim_direction = fight._view_direction()
	rig.mount(fight.hero)
	fx = Effects.new()
	fx.name = "WaterEffects"
	fight.arena_content.add_child(fx)

func suspend() -> void :
	buffered = 0
	aiming = false
	press_armed = not Input.is_action_pressed("fire")
	if is_instance_valid(fx):
		fx.suspend_audio()

func stop() -> void :
	suspend()
	laser_time = 0.0
	if is_instance_valid(fx):
		fx.queue_free()
	fx = null
	rig = Rig.new()

func snapshot() -> Dictionary:
	return {"ammo": ammo, "capacity": capacity, "reload_progress": reload_progress(), "aiming": aiming, 
		"laser_time": laser_time, "laser_duration": LASER_DURATION, "water_hit": hit_flash, "water_kill": kill_flash, "water_shots": shots_fired}

func reload_progress() -> float:
	return clampf(reload_elapsed / reload_length, 0.0, 1.0) if reload_elapsed >= 0.0 else -1.0

func set_ray(origin: Vector3, direction: Vector3) -> void :
	if direction.is_finite() and direction.length_squared() > 0.01:
		aim_origin = origin
		aim_direction = direction.normalized()

func hit_distance(mob, origin: Vector3, direction: Vector3, padding: = 0.03) -> float:
	return preload("res://survival_target.gd").hit_distance(mob.body, origin, direction, padding)

func ray_length(origin: Vector3, direction: Vector3, max_range: float) -> float:
	var distance: = max_range
	if direction.y < -0.0001:
		distance = minf(distance, maxf(0.04, (0.055 - origin.y) / direction.y))
	elif direction.y > 0.0001:
		distance = minf(distance, maxf(0.04, (10.18 - origin.y) / direction.y))
	var flat: = Vector2(direction.x, direction.z)
	var start: = Vector2(origin.x, origin.z)
	var a: = flat.length_squared()
	if a > 0.0001:
		var b: = start.dot(flat)
		var disc: = b * b - a * (start.length_squared() - 24.0 * 24.0)
		if disc > 0:
			distance = minf(distance, maxf(0.04, ( - b + sqrt(disc)) / a))
	return distance

func trace(fight, origin: Vector3, direction: Vector3, max_range: float, padding: = 0.03) -> Dictionary:
	var nearest: = ray_length(origin, direction, max_range)
	var victim = null
	for mob in fight.mobs:
		if mob.hp <= 0.0:
			continue
		var contact: = hit_distance(mob, origin, direction, padding)
		if contact < nearest:
			nearest = contact
			victim = mob
	return {"mob": victim, "end": origin + direction * nearest}

func reload(fight) -> bool:
	if not fight.running or ammo >= capacity or reload_elapsed >= 0.0 or laser_time > 0.0:
		return false
	reload_elapsed = 0.0
	reload_length = RELOAD_TIME / (1.0 + 0.13 * fight._rank("filter"))
	buffered = 0.0
	aiming = false
	fx.sound("reload")
	return true

func _sight(fight) -> Dictionary:
	var reach: = BASE_RANGE + 2.5 * float(fight._rank("nozzle"))
	var sight: = trace(fight, aim_origin, aim_direction, reach)
	var muzzle: Vector3 = rig.muzzle()


	var heading: = muzzle.direction_to(sight.end)
	if heading.dot(aim_direction) < 0.18:
		heading = aim_direction
	return {"origin": muzzle, "direction": heading, "range": reach}

func _confirm_hit(lethal: bool, sustained: = false) -> void :
	hit_flash = 0.16
	if lethal:
		kill_flash = 0.24
	fx.confirm_hit(lethal, sustained)

func fire(fight) -> bool:
	if not fight.running or cooldown > 0.0 or reload_elapsed >= 0.0 or laser_time > 0.0 or dash_elapsed >= 0.0 or fight.evade.busy() or fight.grace_time > 0.0:
		return false
	if ammo <= 0:
		reload(fight)
		return false
	var shot: = _sight(fight)
	var contact: = trace(fight, shot.origin, shot.direction, shot.range)
	fx.pulse(shot.origin, contact.end)
	fx.sound("shot")
	if contact.mob != null:
		fight._hit(contact.mob, 11.0, Vector3(shot.direction).slide(Vector3.UP) * 0.78)
		var lethal: bool = contact.mob.hp <= 0.0
		fx.body_splash(contact.end, - Vector3(shot.direction), lethal)
		_confirm_hit(lethal)
	else:
		fx.spray(contact.end, - Vector3(shot.direction), 0.82, 7)
	ammo -= 1
	shots_fired += 1
	recoil = 1.0
	cooldown = SHOT_PERIOD / (1.0 + 0.11 * fight._rank("cadence"))
	if ammo == 0:
		reload(fight)
	return true

func cast(fight, id: String) -> bool:
	if not fight.running or fight.evade.busy() or dash_elapsed >= 0.0 or fight.grace_time > 0.0:
		return false
	match id:
		"q":
			if fight.q_cd > 0.0:
				return false
			var stick: = Input.get_vector("move_left", "move_right", "move_up", "move_down")
			var forward: Vector3 = fight._view_direction()
			var travel: = forward.cross(Vector3.UP) * stick.x - forward * stick.y
			dash_direction = travel.normalized() if travel.length_squared() > 0.02 else forward
			dash_origin = fight.hero.position
			dash_elapsed = 0.0
			dash_spray = 0.0
			fight.invuln = maxf(fight.invuln, 0.24)
			fight.grace_time = maxf(fight.grace_time, DASH_DURATION)
			fight.q_cd = 10.0
			fx.sound("dash")
		"e":
			if fight.e_cd > 0.0:
				return false
			var shot: = _sight(fight)
			var contact: = trace(fight, shot.origin, shot.direction, shot.range, 0.12)
			fx.pulse(shot.origin, contact.end, true)
			fx.spray(contact.end, Vector3.UP, 1.75, 36)
			fx.sound("control")
			control_pose = 0.33
			recoil = 0.95
			fight.e_cd = 10.0
			var center: Vector3 = contact.end
			var struck: = false
			var defeated: = false
			for mob in fight.mobs:
				if mob.hp <= 0.0:
					continue
				var body_center: Vector3 = mob.body.position + Vector3.UP * float(mob.size)
				if body_center.distance_to(center) > 3.4 + float(mob.size):
					continue
				fight._hit(mob, 9.0, Vector3.ZERO, laser_time <= 0.0)
				if mob.hp > 0.0:
					var duration: = 1.25 if mob.kind == 4 else 2.4
					fight.stagger(mob, duration)
					fx.bind_target(mob.body, mob.size, duration)
				struck = true
				defeated = defeated or mob.hp <= 0.0
			if struck:
				_confirm_hit(defeated)
		"r":
			if fight.ult < 100.0 or laser_time > 0.0:
				return false
			laser_time = LASER_DURATION
			laser_tick = 0.0
			reload_elapsed = -1.0
			buffered = 0.0
			fight.ult = 0.0
			fx.sound("overdrive")
		_:
			return false
	return true

func _beam(fight, dt: float) -> void :
	var shot: = _sight(fight)
	var origin: Vector3 = shot.origin
	var heading: Vector3 = shot.direction
	var distance: = ray_length(origin, heading, shot.range + 6.0)
	var width: = 0.73 + 0.085 * float(fight._rank("nozzle"))
	var end: = origin + heading * distance
	fx.beam_live(origin, end, width, fight.phase)
	laser_tick -= dt
	if laser_tick <= 0.0:
		laser_tick += 0.095
		var struck: = false
		var defeated: = false
		for mob in fight.mobs:
			if mob.hp <= 0.0:
				continue
			var contact: = hit_distance(mob, origin, heading, width * 0.48)
			if contact < distance:
				fight._hit(mob, 10.5, heading.slide(Vector3.UP) * 0.65, false)
				fx.spray(origin + heading * contact, - heading, 0.83, 6)
				struck = true
				defeated = defeated or mob.hp <= 0.0
		if struck:
			_confirm_hit(defeated, true)
		fx.spray(end, - heading, 1.4, 9)
	laser_time = maxf(0.0, laser_time - dt)
	if laser_time <= 0.0:
		fx.stop_beam()
		if ammo == 0:
			reload(fight)

func tick(fight, dt: float) -> void :
	var previous_capacity: = capacity
	capacity = MAGAZINE + 4 * fight._rank("tank")
	if capacity > previous_capacity:
		ammo += capacity - previous_capacity
	fx.tick(dt)
	cooldown = maxf(0.0, cooldown - dt)
	hit_flash = maxf(0.0, hit_flash - dt)
	kill_flash = maxf(0.0, kill_flash - dt)
	recoil = move_toward(recoil, 0.0, dt * 9.0)
	control_pose = maxf(0.0, control_pose - dt)
	buffered = maxf(0.0, buffered - dt)
	if reload_elapsed >= 0.0:
		var before: = reload_progress()
		reload_elapsed += dt
		if before < 0.76 and reload_progress() >= 0.76:
			fx.sound("lock")
		if reload_elapsed >= reload_length:
			reload_elapsed = -1.0
			ammo = capacity
	if not Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire"):
		press_armed = true
	if Input.is_action_just_pressed("fire") and press_armed and reload_elapsed < 0.0:
		buffered = 0.15
	if Input.is_action_just_pressed("reload"):
		reload(fight)
	if Input.is_action_just_pressed("shoot_ultimate"):
		cast(fight, "r")
	if Input.is_action_just_pressed("skill_q"):
		cast(fight, "q")
	if Input.is_action_just_pressed("skill_e"):
		cast(fight, "e")
	var dodge: bool = fight.evade.busy()
	aiming = Input.is_action_pressed("aim") and not dodge and reload_elapsed < 0.0 and dash_elapsed < 0.0
	ads = lerpf(ads, float(aiming), 1 - exp(-14.0 * dt))
	var stick: = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var flat: Vector3 = fight._view_direction()
	var walk: = flat.cross(Vector3.UP) * stick.x - flat * stick.y
	var dash_pose: = 0.0
	if not dodge:
		if Input.is_action_just_pressed("jump") and fight.field.id == "" and dash_elapsed < 0.0 and fight.grace_time <= 0.0:
			fight.field.start_jump()
			fight.feedback.emit("jump", 0.48)
		if fight.field.id == "jump":
			fight.field.elapsed += dt
			fight.field.grounded = fight.field.elapsed >= fight.field.FLIGHT
			if fight.field.phase() >= 1.0:
				fight.field.id = ""
				fight.field.elapsed = 0.0
		if dash_elapsed >= 0:
			dash_elapsed += dt
			var t: = clampf(dash_elapsed / DASH_DURATION, 0, 1)
			dash_pose = sin(PI * t)
			fight.hero.position = fight._bound(dash_origin + dash_direction * DASH_TRAVEL * (1.0 - pow(1.0 - t, 2.0)), fight.LIMIT - 0.5)
			dash_spray -= dt
			if dash_spray <= 0.0:
				dash_spray = 0.037
				fx.spray(fight.hero.position + Vector3.UP * 0.2, - dash_direction, 1.2, 7)
			if t >= 1.0:
				dash_elapsed = -1.0
		else:
			var pace: = (3.0 if aiming else 4.85) * (1.0 + 0.1 * float(fight._rank("speed")))
			fight.hero.position = fight._bound(fight.hero.position + walk * pace * dt, fight.LIMIT - 0.5)
		fight.facing = flat
		fight.hero.rotation.y = lerp_angle(fight.hero.rotation.y, atan2(flat.x, flat.z), 1 - exp(-25.0 * dt))
		fight._sync_melee_pose()
		fight.Cast.animate_hero(fight.hero, fight.phase, stick.length(), 0.0, 1, false)
	var pitch: = asin(clampf(aim_direction.y, -1.0, 1.0))
	var kick: = recoil + 0.15 * float(laser_time > 0.0) * sin(fight.phase * 49.0)
	rig.pose(fight.hero, pitch, ads, kick, reload_progress(), dash_pose, control_pose / 0.33)
	rig.level(1.0 if laser_time > 0.0 else float(ammo) / float(capacity))
	if laser_time > 0.0:
		_beam(fight, dt)
	else:
		fight._gain_pressure(1.35 * dt)
		if press_armed and (Input.is_action_pressed("fire") or buffered > 0.0) and fire(fight):
			buffered = 0.0
