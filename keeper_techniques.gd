extends RefCounted

const SkillTiming = preload("res://skill_motion.gd")

# Right grip and heading, left grip and heading, chest rotation, then hip offset.
const REST := [0.0, Vector3(-0.095,-0.39,0.31), Vector3(-21,38,-8), Vector3(0.11,-0.42,0.29), Vector3(24,35,8), Vector3(2,0,0), Vector3(0,-0.051,0)]
const END := [1.0, REST[1], REST[2], REST[3], REST[4], REST[5], REST[6]]

const Q := [
	REST,
	[0.13, Vector3(-0.14, -0.32, -0.13), Vector3(-19, -9, -29), Vector3(-0.09, -0.27, 0.48), Vector3(-16, 36, 13), Vector3(19, -24, -10), Vector3(-0.07, -0.21, -0.09)],
	[SkillTiming.Q_HITS[0], Vector3(0.07, -0.17, 0.69), Vector3(0, 2, 26), Vector3(0.19, -0.45, 0.02), Vector3(43, -18, -15), Vector3(23, 17, 5), Vector3(0.02, -0.18, 0.14)],
	[0.39, Vector3(-0.2, -0.29, 0.16), Vector3(-45, -8, -22), Vector3(0.01, -0.32, 0.13), Vector3(13, -3, 27), Vector3(11, 11, 4), Vector3(0.04, -0.123, 0.04)],
	[SkillTiming.Q_HITS[1], Vector3(-0.16, -0.42, 0.06), Vector3(-41, -17, 22), Vector3(-0.08, -0.13, 0.68), Vector3(-3, 10, -28), Vector3(17, -21, -6), Vector3(-0.03, -0.14, 0.14)],
	[0.59, Vector3(-0.22, -0.27, 0.04), Vector3(-36, 19, -38), Vector3(0.22, -0.25, 0.02), Vector3(38, 22, 41), Vector3(12, 0, 0), Vector3(0, -0.19, -0.07)],
	[SkillTiming.Q_HITS[2], Vector3(0.09, -0.13, 0.67), Vector3(7, -3, 54), Vector3(-0.095, -0.22, 0.63), Vector3(-9, 5, -65), Vector3(26, -4, 0), Vector3(0, -0.21, 0.16)],
	[0.83, Vector3(0.06, -0.23, 0.59), Vector3(-7, 9, 95), Vector3(-0.06, -0.18, 0.59), Vector3(10, -4, -113), Vector3(16, 3, 1), Vector3(0, -0.16, 0.12)],
	END]

const E := [
	REST,
	[0.16, Vector3(0.08, -0.5, 0.16), Vector3(41, -29, -23), Vector3(-0.1, -0.38, 0.25), Vector3(-42, -5, 26), Vector3(15, 38, 13), Vector3(0.04, -0.18, -0.03)],
	[0.27, Vector3(-0.31, -0.19, 0.34), Vector3(-91, 10, -18), Vector3(0.28, -0.27, 0.29), Vector3(81, 6, 26), Vector3(9, 17, 2), Vector3(-0.06, -0.16, 0.03)],
	[SkillTiming.E_HITS[0], Vector3(0.2, -0.22, 0.52), Vector3(92, 5, -64), Vector3(0.27, -0.1, -0.09), Vector3(118, 18, 48), Vector3(10, 17, -13), Vector3(-0.08, -0.18, 0.048)],
	[0.49, Vector3(0.24, -0.2, 0.1), Vector3(116, 18, -71), Vector3(-0.13, -0.49, 0.36), Vector3(-12, -28, 34), Vector3(17, -15, -5), Vector3(0, -0.2, 0.03)],
	[0.61, Vector3(-0.12, -0.4, 0.22), Vector3(-38, 18, -19), Vector3(0.22, -0.6, 0.1), Vector3(37, -48, 34), Vector3(21, 23, 10), Vector3(0.04, -0.22, -0.01)],
	[SkillTiming.E_HITS[1], Vector3(-0.2, -0.26, 0.14), Vector3(-52, 25, -21), Vector3(-0.13, 0.03, 0.62), Vector3(-14, 41, 31), Vector3(-6, -21, -12), Vector3(-0.05, -0.04, 0.09)],
	[0.84, Vector3(-0.14, -0.32, 0.23), Vector3(-61, 17, -15), Vector3(-0.17, 0.18, 0.34), Vector3(-61, 81, 45), Vector3(-11, -33, -9), Vector3(-0.045, -0.04, 0.07)],
	END]

const R := [
	REST,
	[0.075, Vector3(-0.26, -0.09, 0.21), Vector3(-76, 18, 49), Vector3(0.06, -0.26, 0.31), Vector3(33, 37, 12), Vector3(-6, -23, -4), Vector3(-0.012, -0.08, -0.018)],
	[0.16, Vector3(-0.17, 0.075, 0.205), Vector3(-99, 22, 129), Vector3(0.18, -0.38, 0.23), Vector3(62, -15, 32), Vector3(-7, -32, -7), Vector3(-0.035, -0.095, -0.018)],
	[0.26, Vector3(-0.165, 0.092, 0.185), Vector3(-100, 25, 126), Vector3(0.2, -0.37, 0.22), Vector3(78, -20, 42), Vector3(-8, -34, -8), Vector3(-0.044, -0.099, -0.017)],
	[0.32, Vector3(-0.28, -0.17, 0.07), Vector3(-87, 18, 55), Vector3(0.2, -0.53, 0.17), Vector3(55, -27, 31), Vector3(12, -44, -9), Vector3(-0.082, -0.205, -0.07)],
	[SkillTiming.R_HITS[0], Vector3(0.15, -0.18, 0.62), Vector3(48, 1, -48), Vector3(0.18, -0.34, 0.15), Vector3(63, 32, 35), Vector3(19, 31, 8), Vector3(0.066, -0.163, 0.13)],
	[0.49, Vector3(0.19, -0.26, 0.42), Vector3(87, -9, -38), Vector3(0.22, -0.49, 0.1), Vector3(72, -41, 38), Vector3(14, 39, 11), Vector3(0.079, -0.205, 0.025)],
	[SkillTiming.R_HITS[1], Vector3(-0.18, -0.37, 0.21), Vector3(-54, 19, -27), Vector3(-0.13, 0.022, 0.61), Vector3(-45, 41, 39), Vector3(-6, -26, -9), Vector3(-0.065, -0.06, 0.129)],
	[0.585, Vector3(-0.19, -0.36, 0.01), Vector3(-34, 6, -26), Vector3(-0.2, 0.12, 0.36), Vector3(-70, 60, 47), Vector3(9, -35, -10), Vector3(-0.084, -0.165, -0.04)],
	[SkillTiming.R_HITS[2], Vector3(0.04, -0.18, 0.665), Vector3(2, 3, 14), Vector3(0.16, -0.25, 0.18), Vector3(52, 56, 16), Vector3(21, 24, 6), Vector3(0.03, -0.184, 0.135)],
	[0.71, Vector3(-0.31, 0.11, -0.05), Vector3(-117, 43, -56), Vector3(0.35, 0.145, 0.01), Vector3(111, 46, 52), Vector3(-15, -11, -4), Vector3(0, -0.18, -0.1)],
	[0.755, Vector3(-0.35, 0.095, 0.04), Vector3(-101, 42, -59), Vector3(0.34, 0.09, 0.03), Vector3(97, 45, 57), Vector3(-10, -9, -2), Vector3(0, -0.21, -0.095)],
	[SkillTiming.R_HITS[3], Vector3(0.17, -0.3, 0.62), Vector3(44, -19, -70), Vector3(-0.153, -0.12, 0.635), Vector3(-43, 1, 66), Vector3(25, 7, 4), Vector3(0, -0.266, 0.18)],
	[0.89, Vector3(0.23, -0.39, 0.31), Vector3(90, -27, -80), Vector3(-0.24, -0.15, 0.35), Vector3(-90, 14, 76), Vector3(26, 11, 5), Vector3(0.012, -0.255, 0.17)],
	[0.94, Vector3(0.1, -0.36, 0.35), Vector3(44, -11, -38), Vector3(-0.12, -0.2, 0.38), Vector3(-40, 23, 40), Vector3(14, 3, 2), Vector3(0, -0.15, 0.082)],
	END]

const PARRY := [
	REST,
	[0.12, Vector3(0.12, -0.17, 0.43), Vector3(45, 54, -35), Vector3(-0.08, -0.25, 0.38), Vector3(-46, 54, 37), Vector3(8, -9, -5), Vector3(-0.035, -0.125, -0.04)],
	[0.24, Vector3(0.13, -0.17, 0.47), Vector3(47, 54, -35), Vector3(-0.1, -0.24, 0.43), Vector3(-49, 52, 39), Vector3(10, -11, -6), Vector3(-0.042, -0.15, -0.056)],
	[0.68, Vector3(0.13, -0.17, 0.46), Vector3(48, 55, -33), Vector3(-0.1, -0.24, 0.43), Vector3(-49, 53, 38), Vector3(10, -11, -6), Vector3(-0.043, -0.147, -0.048)],
	[0.84, Vector3(0.05, -0.25, 0.37), Vector3(24, 44, -18), Vector3(-0.02, -0.31, 0.33), Vector3(-27, 43, 28), Vector3(6, -5, -3), Vector3(-0.014, -0.091, -0.022)],
	END]

const RIPOSTE := [
	[0, Vector3(0.13, -0.17, 0.46), Vector3(48, 55, -33), Vector3(-0.1, -0.24, 0.43), Vector3(-49, 53, 38), Vector3(10, -11, -6), Vector3(-0.043, -0.147, -0.048)],
	[0.15, Vector3(0.165, -0.26, 0.36), Vector3(69, 26, -46), Vector3(-0.118, -0.19, 0.32), Vector3(-60, 45, 50), Vector3(17, -21, -10), Vector3(-0.074, -0.18, -0.075)],
	[0.42, Vector3(-0.34, -0.13, 0.48), Vector3(-62, 32, -64), Vector3(0.25, -0.08, 0.47), Vector3(55, 42, 65), Vector3(-4, 9, 5), Vector3(0.022, -0.076, 0.118)],
	[0.64, Vector3(-0.32, 0.013, 0.29), Vector3(-91, 48, -73), Vector3(0.3, -0.1, 0.27), Vector3(88, 47, 73), Vector3(-7, 17, 6), Vector3(0.037, -0.068, 0.092)],
	END]

const CLIPS := {"q": Q, "e": E, "r": R, "parry": PARRY, "riposte": RIPOSTE}

static func mirror(pose: Array) -> Array:
	var right: Vector3 = pose[2]
	var right_aim: Vector3 = pose[3]
	var left: Vector3 = pose[0]
	var left_aim: Vector3 = pose[1]
	var chest: Vector3 = pose[4]
	var hip: Vector3 = pose[5]
	return [Vector3(-right.x,right.y,right.z), Vector3(-right_aim.x,right_aim.y,-right_aim.z),
		Vector3(-left.x,left.y,left.z), Vector3(-left_aim.x,left_aim.y,-left_aim.z),
		Vector3(chest.x,-chest.y,-chest.z), Vector3(-hip.x,hip.y,hip.z)]

static func step_arc(t: float, start: float, end: float) -> float:
	var travel := clampf(inverse_lerp(start,end,t),0.0,1.0)
	return sin(PI*travel)

static func footwork(id: String, side: float, t: float, travel_side: float) -> Vector3:
	var d := Vector3.ZERO
	match id:
		"q":
			var pulse := step_arc(t,0.07,0.40) if side<0 else step_arc(t,0.36,0.61)
			d.y = 0.15*pulse + 0.09*step_arc(t,0.59,0.81)
			d.z = (0.115 if side<0 else -0.085)*sin(PI*t) + 0.065*pulse
		"e":
			var lead := side * travel_side < 0
			d.y = (0.16*step_arc(t,0.10,0.41) + 0.16*step_arc(t,0.51,0.75)) if lead else 0.22*step_arc(t,0.28,0.64)
			d.x = -travel_side*(0.078 if lead else 0.020)*sin(PI*t)
			d.z = side*travel_side*0.115*sin(TAU*t)
		"r":
			var planted := smoothstep(0,0.15,t)*(1.0-smoothstep(0.88,1.0,t))
			d.x = side*0.09*planted
			d.z = -side*0.14*planted
			d.y = 0.13*step_arc(t,0.32,0.47) if side<0 else 0.15*step_arc(t,0.46,0.60)
			if side < 0:
				d.y += 0.145*step_arc(t,0.69,0.82)
		"parry", "riposte":
			var defensive := smoothstep(0.0,0.15,t)*(1.0-smoothstep(0.68,1.0,t)) if id=="parry" else 1.0-smoothstep(0.55,1.0,t)
			d.x = side*0.058*defensive
			d.z = side*0.097*defensive
	return d

# Move the hip around its leading foot during the cut, then plant for the rising stroke.
static func pivot(t: float, side: float) -> float:
	return -side*TAU*smoothstep(0.10,0.79,t)
