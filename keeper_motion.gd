extends RefCounted

const Techniques = preload("res://keeper_techniques.gd")
const EvadePose = preload("res://dodge_pose.gd")
const FieldPoses = preload("res://field_melee_poses.gd")
const Timing = preload("res://melee_motion.gd")



const RIGHT_HAND: = Vector3(-0.095, -0.39, 0.31)
const LEFT_HAND: = Vector3(0.11, -0.42, 0.29)
const RIGHT_AIM: = Vector3(-21, 38, -8)
const LEFT_AIM: = Vector3(24, 35, 8)
const NEUTRAL: = [0.0, RIGHT_HAND, RIGHT_AIM, LEFT_HAND, LEFT_AIM, Vector3(2, 0, 0), Vector3(0, -0.051, 0)]
const RETURN: = [1.0, RIGHT_HAND, RIGHT_AIM, LEFT_HAND, LEFT_AIM, Vector3(2, 0, 0), Vector3(0, -0.051, 0)]
const R_SWEEP: = [
	NEUTRAL, 
	[0.22, Vector3(-0.35, -0.29, 0.13), Vector3(-102, 12, -30), Vector3(0.055, -0.26, 0.29), Vector3(7, 58, 12), Vector3(-4, -29, -5), Vector3(-0.057, -0.098, -0.026)], 
	[Timing.LIGHT_HIT[0], Vector3(-0.024, -0.18, 0.63), Vector3(2, 0, -26), Vector3(0.13, -0.33, 0.23), Vector3(26, 46, 12), Vector3(10, 18, 3), Vector3(0.021, -0.08, 0.071)], 
	[0.64, Vector3(0.235, -0.24, 0.48), Vector3(69, -8, -30), Vector3(0.125, -0.41, 0.24), Vector3(33, 40, 14), Vector3(7, 36, 5), Vector3(0.058, -0.073, 0.068)], 
	[0.84, Vector3(0.053, -0.35, 0.38), Vector3(13, 20, -12), Vector3(0.14, -0.41, 0.26), Vector3(33, 31, 10), Vector3(2, 13, 1), Vector3(0.018, -0.059, 0.015)], 
	RETURN]
const L_RISE: = [
	NEUTRAL, 
	[0.25, Vector3(-0.045, -0.24, 0.27), Vector3(-8, 58, -8), Vector3(0.22, -0.6, 0.12), Vector3(61, -36, 21), Vector3(11, 24, 7), Vector3(0.066, -0.162, -0.025)], 
	[Timing.LIGHT_HIT[1], Vector3(-0.13, -0.32, 0.33), Vector3(-31, 52, -12), Vector3(0.009, -0.18, 0.63), Vector3(-7, 22, 19), Vector3(1, -12, -4), Vector3(-0.009, -0.075, 0.068)], 
	[0.67, Vector3(-0.13, -0.38, 0.26), Vector3(-36, 39, -18), Vector3(-0.169, 0.12, 0.42), Vector3(-57, 63, 25), Vector3(-7, -31, -7), Vector3(-0.065, -0.041, 0.063)], 
	[0.84, Vector3(-0.1, -0.37, 0.25), Vector3(-19, 35, -12), Vector3(-0.06, -0.17, 0.36), Vector3(-10, 51, 18), Vector3(-2, -12, -3), Vector3(-0.018, -0.052, 0.018)], 
	RETURN]
const R_THRUST: = [
	NEUTRAL, 
	[0.26, Vector3(-0.13, -0.3, -0.01), Vector3(5, 3, -4), Vector3(-0.035, -0.18, 0.37), Vector3(-8, 51, 8), Vector3(-5, -20, -4), Vector3(-0.037, -0.113, -0.084)], 
	[Timing.LIGHT_HIT[2], Vector3(0.015, -0.185, 0.678), Vector3(0, 2, -3), Vector3(0.115, -0.33, 0.21), Vector3(38, 48, 16), Vector3(14, 17, 2), Vector3(0.006, -0.118, 0.135)], 
	[0.57, Vector3(0.018, -0.2, 0.684), Vector3(-3, 1, -3), Vector3(0.13, -0.35, 0.19), Vector3(41, 47, 16), Vector3(15, 17, 3), Vector3(0.007, -0.126, 0.143)], 
	[0.78, Vector3(-0.059, -0.32, 0.29), Vector3(-12, 14, -7), Vector3(0.065, -0.25, 0.3), Vector3(18, 49, 10), Vector3(4, 4, 1), Vector3(-0.005, -0.086, 0.042)], 
	RETURN]
const SCISSORS: = [
	NEUTRAL, 
	[0.24, Vector3(-0.29, 0.075, 0.24), Vector3(-68, 57, -31), Vector3(0.3, 0.12, 0.25), Vector3(67, 60, 32), Vector3(-10, 4, 1), Vector3(0, -0.126, -0.046)], 
	[0.35, Vector3(-0.31, 0.065, 0.34), Vector3(-61, 45, -34), Vector3(0.31, 0.15, 0.35), Vector3(62, 56, 31), Vector3(-6, 1, 1), Vector3(0, -0.139, -0.002)], 
	[Timing.LIGHT_HIT[3], Vector3(0.143, -0.28, 0.55), Vector3(38, -23, -38), Vector3(-0.131, -0.095, 0.61), Vector3(-37, -2, 32), Vector3(13, -2, 1), Vector3(0, -0.171, 0.108)], 
	[0.66, Vector3(0.225, -0.42, 0.32), Vector3(69, -29, -29), Vector3(-0.261, -0.16, 0.41), Vector3(-67, 3, 25), Vector3(17, -5, -2), Vector3(0, -0.162, 0.093)], 
	[0.85, Vector3(0.015, -0.35, 0.37), Vector3(9, 12, -13), Vector3(0.005, -0.26, 0.39), Vector3(-6, 25, 14), Vector3(7, -2, 0), Vector3(0, -0.088, 0.028)], 
	RETURN]
const LEAP: = [
	NEUTRAL, 
	[0.12, Vector3(-0.18, -0.48, 0.16), Vector3(-28, -6, -14), Vector3(0.18, -0.48, 0.16), Vector3(28, -6, 14), Vector3(17, 0, 0), Vector3(0, -0.235, -0.039)], 
	[Timing.TAKEOFF, Vector3(-0.17, -0.18, 0.26), Vector3(-25, 40, -22), Vector3(0.17, -0.18, 0.26), Vector3(25, 40, 22), Vector3(2, 0, 0), Vector3(0, -0.105, -0.019)], 
	[0.34, Vector3(-0.14, 0.38, 0.15), Vector3(-20, 78, -21), Vector3(0.14, 0.38, 0.15), Vector3(20, 78, 21), Vector3(-9, 0, 0), Vector3(0, -0.025, 0.0)], 
	[Timing.APEX, Vector3(-0.1, 0.49, 0.09), Vector3(-11, 101, -14), Vector3(0.1, 0.49, 0.09), Vector3(11, 101, 14), Vector3(-13, 0, 0), Vector3(0, -0.025, 0)], 
	[0.57, Vector3(-0.1, 0.47, 0.19), Vector3(-9, 82, -12), Vector3(0.1, 0.47, 0.19), Vector3(9, 82, 12), Vector3(-4, 0, 0), Vector3(0, -0.067, 0)], 
	[0.64, Vector3(-0.058, -0.02, 0.57), Vector3(-5, 15, -5), Vector3(0.058, -0.02, 0.57), Vector3(5, 15, 5), Vector3(22, 0, 0), Vector3(0, -0.182, 0)], 
	[Timing.LANDING, Vector3(-0.03, -0.3, 0.63), Vector3(0, -42, -4), Vector3(0.03, -0.3, 0.63), Vector3(0, -42, 4), Vector3(48, 0, 0), Vector3(0, -0.485, 0.032)], 
	[0.79, Vector3(-0.03, -0.3, 0.63), Vector3(0, -42, -4), Vector3(0.03, -0.3, 0.63), Vector3(0, -42, 4), Vector3(48, 0, 0), Vector3(0, -0.481, 0.032)], 
	[0.89, Vector3(-0.085, -0.43, 0.39), Vector3(-12, -1, -9), Vector3(0.085, -0.43, 0.39), Vector3(12, -1, 9), Vector3(22, 0, 0), Vector3(0, -0.189, -0.018)], 
	RETURN]
const LIGHT_CLIPS: = [R_SWEEP, L_RISE, R_THRUST, SCISSORS]

static func _pose(keys: Array, time: float) -> Array:
	var hi: = 1
	while hi < keys.size() - 1 and time > keys[hi][0]:
		hi += 1
	var earlier: Array = keys[maxi(0, hi - 2)]
	var a: Array = keys[hi - 1]
	var b: Array = keys[hi]
	var later: Array = keys[mini(hi + 1, keys.size() - 1)]
	var span: float = b[0] - a[0]
	var t: = clampf((time - a[0]) / span, 0, 1)
	var t2: = t * t
	var t3: = t2 * t
	var sampled: = []
	for j in range(1, 7):
		var v0: Vector3 = a[j]
		var v1: Vector3 = b[j]
		var m0: Vector3 = (v1 - earlier[j]) * span / (b[0] - earlier[0])
		var m1: Vector3 = (later[j] - v0) * span / (later[0] - a[0])
		var value: = v0 * (2 * t3 - 3 * t2 + 1) + v1 * (3 * t2 - 2 * t3) + 0.7 * (m0 * (t3 - 2 * t2 + t) + m1 * (t3 - t2))
		sampled.append(value.clamp(v0.min(v1), v0.max(v1)))
	return sampled


const FOLLOW_THROUGH: = 0.7
const PREPARED_ENTRY: = 0.12
const MERGE_TIME: = 0.23

static func _weight(a: float) -> float:
	return smoothstep(0.0, 0.16, a) * (1.0 - smoothstep(0.82, 1.0, a))



static func _transition(from_stage: int, to_stage: int, a: float, begin: float, entry: float) -> Array:
	var outgoing: Array = LIGHT_CLIPS[from_stage - 1]
	var incoming: Array = LIGHT_CLIPS[to_stage - 1]
	var first: = _pose(outgoing, begin)
	var before: = _pose(outgoing, begin - 0.01)
	var last: = _pose(incoming, entry)
	var after: = _pose(incoming, entry + 0.01)
	var span: = 1.0 - begin
	var t: = clampf((a - begin) / span, 0.0, 1.0)
	var t2: = t * t
	var t3: = t2 * t
	var clock_ratio: float = Timing.LIGHT_SECONDS[from_stage - 1] / Timing.LIGHT_SECONDS[to_stage - 1]
	for i in first.size():
		var start: Vector3 = first[i]
		var finish: Vector3 = last[i]
		var v0: Vector3 = (start - before[i]) * span / 0.01
		var v1: Vector3 = (after[i] - finish) * span * clock_ratio / 0.01
		first[i] = start * (2 * t3 - 3 * t2 + 1) + finish * (3 * t2 - 2 * t3) + v0 * (t3 - 2 * t2 + t) + v1 * (t3 - t2)
	return first

static func _footwork(stage: int, side: float, a: float) -> Vector3:
	var lunge: = sin(PI * a) * _weight(a)
	if stage == 4:
		return Vector3(side * 0.047 * lunge, 0, 0)
	var lead: = -1.0 if stage in [1, 3] else 1.0
	if side != lead:
		return Vector3.ZERO
	var step_up: = 0.08 * smoothstep(0.02, 0.22, a) * (1.0 - smoothstep(0.23, 0.45, a))
	return Vector3(0, step_up, (0.24 if stage == 3 else 0.1) * lunge)



static func _bend_chain(upper: Node3D, lower: Node3D, end: Node3D, target: Vector3, pole: Vector3) -> Basis:
	var length_a: = lower.position.length()
	var length_b: = end.position.length()
	var direction: = target.normalized()
	var d: = clampf(target.length(), absf(length_a - length_b) + 0.0001, length_a + length_b - 0.0001)
	var along: = (length_a * length_a - length_b * length_b + d * d) / (2 * d)
	var height: = sqrt(maxf(0, length_a * length_a - along * along))
	var plane: = (pole - direction * direction.dot(pole)).normalized()
	var mid: = direction * along + plane * height
	var lower_vector: = direction * d - mid
	var first: = Basis(Quaternion(lower.position.normalized(), mid.normalized()))
	var second: = Basis(Quaternion(end.position.normalized(), lower_vector.normalized()))
	upper.basis = first
	lower.basis = first.inverse() * second
	return second

static func animate(model: Node3D, phase: float, move: float, progress: float, stage: int, heavy: bool) -> void :
	var rig: = model.get_meta("rig") as Node3D
	var chest: = model.get_meta("trunk") as Node3D
	var head: = model.get_meta("head_socket") as Node3D
	var arms: Array = model.get_meta("arms")
	var legs: Array = model.get_meta("legs")
	var action: = str(model.get_meta("skill_id", ""))
	var tech_phase: = float(model.get_meta("skill_progress", 0.0))
	var side_sign: = float(model.get_meta("skill_side_sign", 1.0))
	if not Techniques.CLIPS.has(action):
		tech_phase = float(model.get_meta("parry_phase", -1.0))
		action = ("riposte" if bool(model.get_meta("parry_success", false)) else "parry") if tech_phase >= 0.0 else ""
	var evade_t: = float(model.get_meta("dodge_phase", -1.0))
	var evade_axis: Vector2 = model.get_meta("dodge_axis", Vector2.ZERO)
	if evade_t >= 0.0:
		action = "dodge"
		tech_phase = evade_t
	var field_action: = str(model.get_meta("field_action", ""))
	var field_pose: = action.is_empty() and (FieldPoses.BODY.has(field_action) or field_action == "air_slam")
	if field_pose:
		action = field_action
		tech_phase = float(model.get_meta("field_progress", 0.0))
	var technique: = not action.is_empty()
	var linked_start: bool = not technique and not heavy and model.get_meta("linked_start", false)
	var active: = technique or progress > 0.0 or linked_start
	var a: = clampf(progress, 0.0, 1.0)
	var leaping: = active and heavy and not technique
	var next: = int(model.get_meta("link_next", 0)) if active and not heavy and not technique else 0
	var link_at: = clampf(maxf(FOLLOW_THROUGH, float(model.get_meta("link_at", 0.0))), FOLLOW_THROUGH, 0.999)
	var outgoing: = next in [1, 2, 3, 4] and a >= link_at
	var sampler_time: = a
	var foot_blend: = 0.0
	var entry: = 0.0
	var pose: Array
	if technique:
		sampler_time = clampf(tech_phase, 0.0, 1.0)
		if field_pose:
			pose = _pose(LEAP if action == "air_slam" else FieldPoses.BODY[action], sampler_time)
			if action == "air_slam":
				var takeoff: = _pose(FieldPoses.JUMP, sampler_time)
				var w: = float(model.get_meta("dive_blend", 1.0))
				for j in pose.size():
					pose[j] = (takeoff[j] as Vector3).lerp(pose[j], w)
		else:
			pose = _pose(Techniques.CLIPS[action], sampler_time)
		if action == "dodge":
			if evade_axis.x < 0.0:
				pose = Techniques.mirror(pose)
			EvadePose.lean(pose, evade_axis, sampler_time)
		if action == "e" and side_sign < 0.0:
			pose = Techniques.mirror(pose)
	elif outgoing:
		entry = PREPARED_ENTRY * smoothstep(0.0, 0.16, 1.0 - link_at)
		model.set_meta("prepared_stage", next)
		model.set_meta("prepared_phase", entry)
		foot_blend = smoothstep(link_at, 1.0, a)
		pose = _transition(stage, next, a, link_at, entry)
	elif active:
		if linked_start and a < MERGE_TIME and int(model.get_meta("prepared_stage", 0)) == stage:
			entry = float(model.get_meta("prepared_phase", 0.0))
			sampler_time += entry * (1.0 - smoothstep(0.0, MERGE_TIME, a))
		pose = _pose(LEAP if heavy else LIGHT_CLIPS[clampi(stage - 1, 0, 3)], sampler_time)
	else:
		pose = [RIGHT_HAND, RIGHT_AIM, LEFT_HAND, LEFT_AIM, NEUTRAL[5], NEUTRAL[6]]
	var attack_weight: = _weight(sampler_time) if active else 0.0
	if outgoing:
		attack_weight = lerpf(_weight(link_at), _weight(entry), foot_blend)
	var gait: = 0.0 if technique else move * (1.0 - attack_weight)
	var cycle: = phase * 8.35
	var breath: = sin(phase * 2.4)
	var jump: = Timing.jump_height(a) if leaping else 0.0
	if field_pose:
		jump = float(model.get_meta("field_height", 0.0))
	if action == "r":
		jump = Techniques.SkillTiming.burst_height(sampler_time)
	model.set_meta("jump_height", jump)
	var offset: Vector3 = pose[5]
	offset += Vector3(sin(cycle) * gait * 0.022, absf(sin(cycle)) * gait * 0.022 + breath * 0.006 * (1.0 - attack_weight), 0)
	rig.rotation.y = Techniques.pivot(sampler_time, side_sign) if action == "e" else 0.0
	if action == "r":
		rig.rotation.y = TAU * smoothstep(0.427, 0.517, sampler_time) - deg_to_rad(51.0) * Techniques.step_arc(sampler_time, 0.62, 0.815)
	rig.position = offset + Vector3.UP * jump
	var torso: Vector3 = pose[4]
	torso += Vector3(gait * 4.0, gait * sin(cycle) * 4.1, gait * sin(cycle) * 1.5)
	chest.rotation_degrees = torso
	head.rotation_degrees = Vector3(-0.57 * torso.x + 0.42 * breath * (1.0 - attack_weight), -0.58 * torso.y, -0.66 * torso.z)
	if action == "r" and sampler_time < 0.36:
		var closeup: = smoothstep(0.0, 0.1, sampler_time) * (1.0 - smoothstep(0.26, 0.36, sampler_time))
		head.rotation_degrees += Vector3(9, 18, -2) * closeup - Vector3(16, 0, 0) * smoothstep(0.16, 0.195, sampler_time) * closeup
	var upper_body: = model.get_meta("upper") as Node3D
	var hem_transform: = (chest.transform * upper_body.transform).affine_inverse()
	for cloth in model.get_meta("garment"):
		cloth.set_shader_parameter("joint_correction", hem_transform)
	for j in 2:
		var s: = -1.0 if j == 0 else 1.0
		var wrist_target: Vector3 = pose[j * 2]
		wrist_target += Vector3(0, breath * 0.007 * (1.0 - attack_weight) - gait * 0.045 * cos(cycle) * s, - gait * 0.13 * sin(cycle) * s)
		var angles: Vector3 = pose[j * 2 + 1]
		var shoulder: = arms[j][0] as Node3D
		var elbow: = arms[j][1] as Node3D
		var wrist: = arms[j][2] as Node3D
		var fore: = _bend_chain(shoulder, elbow, wrist, wrist_target, Vector3(s * 0.89, -0.47, -0.44))
		var aim: = Basis(Vector3.UP, deg_to_rad(angles.x)) * Basis(Vector3.RIGHT, - deg_to_rad(angles.y)) * Basis(Vector3.BACK, deg_to_rad(angles.z))
		var grip_axis: = Vector3(s * 0.23, 0.16, 0.94).normalized()
		wrist.basis = fore.inverse() * aim * Basis(Quaternion(grip_axis, Vector3.BACK))
		var hip: = legs[j][0] as Node3D
		var knee: = legs[j][1] as Node3D
		var foot: = legs[j][2] as Node3D
		var foot_target: = Vector3(s * 0.176, 0.109, - s * 0.063)
		foot_target.z += s * sin(cycle) * gait * 0.27
		foot_target.y += maxf(0.0, s * cos(cycle)) * gait * 0.105
		if field_pose:
			foot_target += FieldPoses.feet(action, s, sampler_time, jump)
		elif technique:
			foot_target += Techniques.footwork(action, s, sampler_time, side_sign)
			if action == "dodge":
				foot_target += EvadePose.feet(s, evade_axis, sampler_time)
		elif leaping:
			var tuck: = jump / Timing.JUMP_HEIGHT
			foot_target += Vector3(s * (0.037 * attack_weight + 0.025 * tuck), 0.215 * tuck, -0.17 * tuck)
		elif outgoing:
			foot_target += _footwork(stage, s, link_at).lerp(_footwork(next, s, entry), foot_blend)
		elif active:
			foot_target += _footwork(stage, s, sampler_time)
		var shank: = _bend_chain(hip, knee, foot, foot_target - offset - hip.position, Vector3(s * 0.13, 0.04, 1.0))
		var following: = knee.transform * Transform3D(Basis.IDENTITY, - knee.position)
		(legs[j][3] as ShaderMaterial).set_shader_parameter("joint_correction", following)
		var roll: = sin(cycle) * s * gait * 0.12 + jump * 0.12
		foot.basis = shank.inverse() * Basis(Vector3.RIGHT, roll)
