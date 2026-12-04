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
	[0.040, Vector3(-0.18, -0.46, 0.12), Vector3(-49, -62, -54), Vector3(0.14, -0.33, 0.31), Vector3(28, 26, 5), Vector3(9, -14, 4), Vector3(-0.02, -0.115, -0.045)],
	[0.080, Vector3(-0.27, -0.22, 0.29), Vector3(-89, -1, -95), Vector3(0.18, -0.38, 0.26), Vector3(48, 22, 19), Vector3(1, -23, -4), Vector3(-0.03, -0.086, -0.016)],
	[0.115, Vector3(-0.253, -0.027, 0.25), Vector3(-93, 67, 33), Vector3(0.18, -0.4, 0.22), Vector3(60, -6, 23), Vector3(-3, -25, -6), Vector3(-0.038, -0.075, -0.012)],
	[0.153, Vector3(-0.18, 0.082, 0.18), Vector3(-103, 29, 122), Vector3(0.19, -0.38, 0.2), Vector3(67, -13, 31), Vector3(-7, -33, -6), Vector3(-0.042, -0.08, -0.02)],
	[0.205, Vector3(-0.163, 0.092, 0.18), Vector3(-102, 20, 132), Vector3(0.18, -0.38, 0.21), Vector3(71, -14, 31), Vector3(-8, -35, -7), Vector3(-0.042, -0.091, -0.019)],
	[0.283, Vector3(-0.165, 0.088, 0.174), Vector3(-98, 31, 134), Vector3(0.175, -0.37, 0.195), Vector3(75, -15, 36), Vector3(-7, -35, -7), Vector3(-0.043, -0.104, -0.031)],
	[0.322, Vector3(-0.3, -0.33, -0.12), Vector3(-130, -35, 66), Vector3(-0.03, -0.25, 0.435), Vector3(-12, 49, 18), Vector3(22, -51, -12), Vector3(-0.13, -0.375, -0.065)],
	[0.373, Vector3(-0.3, -0.46, -0.05), Vector3(-94, -46, -12), Vector3(0.18, -0.33, 0.28), Vector3(37, 32, 28), Vector3(35, -47, -14), Vector3(-0.13, -0.398, 0.04)],
	[SkillTiming.R_HITS[0], Vector3(0.16, -0.1, 0.594), Vector3(47, 29, -41), Vector3(0.19, -0.43, 0.14), Vector3(57, 13, 42), Vector3(12, 37, 16), Vector3(0.093, -0.252, 0.164)],
	[0.446, Vector3(0.15, 0.099, 0.405), Vector3(67, 58, -59), Vector3(0.29, -0.28, -0.18), Vector3(129, -26, 7), Vector3(-4, 33, 12), Vector3(0.065, -0.149, 0.091)],
	[0.483, Vector3(-0.15, -0.18, -0.015), Vector3(-88, 17, 25), Vector3(0.378, -0.2, 0.125), Vector3(92, 5, 12), Vector3(10, 35, 10), Vector3(0.05, -0.176, 0.044)],
	[SkillTiming.R_HITS[1], Vector3(-0.16, -0.43, 0.16), Vector3(-35, -29, -26), Vector3(-0.105, -0.18, 0.615), Vector3(-58, 6, 69), Vector3(13, -33, -13), Vector3(-0.087, -0.131, 0.141)],
	[0.552, Vector3(-0.26, -0.34, 0.1), Vector3(-81, -22, -47), Vector3(-0.11, -0.42, 0.28), Vector3(-52, -34, 34), Vector3(25, -29, -11), Vector3(-0.081, -0.32, 0.028)],
	[SkillTiming.R_HITS[2], Vector3(-0.12, -0.245, 0.375), Vector3(-18, 33, -24), Vector3(-0.102, 0.125, 0.593), Vector3(-34, 71, 49), Vector3(-11, -16, 3), Vector3(-0.02, -0.055, 0.115)],
	[0.626, Vector3(-0.28, -0.33, 0.24), Vector3(-85, -22, -30), Vector3(0.31, -0.095, 0.29), Vector3(94, 31, 31), Vector3(11, 11, 4), Vector3(0.035, -0.196, 0.026)],
	[0.682, Vector3(-0.28, 0.18, 0.02), Vector3(-107, 38, -35), Vector3(0.3, 0.25, -0.015), Vector3(106, 50, 45), Vector3(-11, -26, -16), Vector3(-0.055, -0.09, -0.02)],
	[0.726, Vector3(-0.19, 0.4, -0.05), Vector3(-43, 105, -57), Vector3(0.26, 0.34, 0.04), Vector3(64, 91, 65), Vector3(-25, -31, -13), Vector3(-0.06, -0.047, -0.08)],
	[0.761, Vector3(-0.31, 0.29, 0.02), Vector3(-57, 80, -45), Vector3(0.31, 0.31, 0.06), Vector3(61, 79, 48), Vector3(-15, -19, -9), Vector3(-0.042, -0.07, -0.049)],
	[0.792, Vector3(-0.3, 0.082, 0.41), Vector3(-37, 36, -28), Vector3(0.29, 0.11, 0.41), Vector3(45, 44, 38), Vector3(12, -4, -2), Vector3(0.019, -0.19, 0.056)],
	[SkillTiming.R_HITS[3], Vector3(0.09, -0.4, 0.557), Vector3(24, -63, -34), Vector3(-0.086, -0.34, 0.58), Vector3(-27, -56, 39), Vector3(48, 5, 6), Vector3(0.035, -0.445, 0.13)],
	[0.846, Vector3(0.115, -0.37, 0.52), Vector3(38, -59, -38), Vector3(-0.11, -0.29, 0.54), Vector3(-38, -47, 43), Vector3(43, 8, 8), Vector3(0.049, -0.437, 0.105)],
	[0.884, Vector3(0.2, -0.31, 0.38), Vector3(68, -42, -51), Vector3(-0.06, -0.18, 0.4), Vector3(-47, 4, 56), Vector3(24, 23, 10), Vector3(0.069, -0.256, 0.024)],
	[0.939, Vector3(-0.135, 0.033, 0.216), Vector3(-100, 31, 113), Vector3(0.18, -0.45, 0.16), Vector3(74, -24, 28), Vector3(-3, -20, -5), Vector3(-0.025, -0.099, -0.019)],
	[0.969, Vector3(-0.14, 0.028, 0.21), Vector3(-99, 33, 113), Vector3(0.17, -0.43, 0.161), Vector3(70, -23, 28), Vector3(-3, -19, -5), Vector3(-0.025, -0.098, -0.014)],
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

const BREAK := [
	[0.0,Vector3(0.13,-0.17,0.46),Vector3(48,55,-33),Vector3(-0.1,-0.24,0.43),Vector3(-49,53,38),Vector3(10,-11,-6),Vector3(-0.043,-0.147,-0.048)],
	[0.18,Vector3(-0.32,0.12,0.28),Vector3(-75,69,-61),Vector3(0.30,0.065,0.25),Vector3(79,60,53),Vector3(-16,17,9),Vector3(0.03,-0.21,-0.15)],
	[0.40,Vector3(-0.37,-0.14,0.15),Vector3(-94,16,-52),Vector3(0.30,-0.24,0.20),Vector3(62,31,49),Vector3(-12,13,7),Vector3(0.039,-0.26,-0.17)],
	[0.70,Vector3(-0.24,-0.29,0.23),Vector3(-49,18,-34),Vector3(0.18,-0.37,0.23),Vector3(48,24,32),Vector3(9,4,5),Vector3(0.016,-0.18,-0.06)],
	END]

# Seat the left cup, draw the right grip up, then drive both handles past the contact.
const DEATHBLOW := [
	REST,
	[0.14, Vector3(-0.24,-0.43,0.07), Vector3(-66,-16,-48), Vector3(-0.06,-0.20,0.61), Vector3(3,8,17), Vector3(12,-23,-11), Vector3(-0.046,-0.16,0.11)],
	[0.32, Vector3(-0.29,0.13,0.09), Vector3(-64,79,-75), Vector3(-0.09,-0.13,0.64), Vector3(-5,15,22), Vector3(-15,-39,-9), Vector3(-0.09,-0.12,0.05)],
	[0.43, Vector3(-0.24,0.21,0.14), Vector3(-28,88,-41), Vector3(-0.09,-0.12,0.64), Vector3(-4,14,26), Vector3(-20,-34,-9), Vector3(-0.08,-0.08,0.02)],
	[0.50, Vector3(0.07,-0.27,0.63), Vector3(12,-28,18), Vector3(-0.10,-0.28,0.59), Vector3(-10,-7,-31), Vector3(31,21,7), Vector3(0.08,-0.23,0.21)],
	[0.62, Vector3(0.12,-0.32,0.59), Vector3(22,-32,33), Vector3(-0.13,-0.24,0.53), Vector3(-15,-12,-39), Vector3(32,29,10), Vector3(0.09,-0.24,0.20)],
	[0.81, Vector3(-0.23,-0.32,0.28), Vector3(-86,11,-56), Vector3(0.28,-0.31,0.25), Vector3(73,25,48), Vector3(1,11,-3), Vector3(0.02,-0.12,-0.05)],
	END]

const CLIPS := {"deathblow": DEATHBLOW, "dodge": preload("res://dodge_pose.gd").BODY, "q": Q, "e": E, "r": R, "parry": PARRY, "riposte": RIPOSTE, "guard_break": BREAK}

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
	if id == "deathblow":
		var plant := smoothstep(0.03,0.29,t) * (1.0-smoothstep(0.70,0.98,t))
		return Vector3(side*0.07, 0.065*step_arc(t,0.04,0.26), (0.27 if side<0.0 else -0.19)*plant)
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
			var ready := smoothstep(0,0.14,t)*(1.0-smoothstep(0.86,0.99,t))
			var airborne := SkillTiming.burst_height(t)/SkillTiming.R_APEX
			var brace := smoothstep(0.78,0.823,t)*(1.0-smoothstep(0.89,0.98,t))
			d.x = side*(0.102*ready+0.083*brace)
			d.z = -side*(0.129*ready+0.115*brace)
			if side<0.0:
				d.y = 0.20*step_arc(t,0.342,0.429) + 0.37*airborne
				d.z += 0.19*airborne
			else:
				d.y = 0.19*step_arc(t,0.439,0.548) + 0.21*airborne
				d.z -= 0.19*airborne
		"guard_break":
			var stumble := step_arc(t,0.02,0.85)
			d.z = (-0.25 if side>0.0 else 0.085)*stumble
			d.y = 0.095*step_arc(t,0.04,0.45) if side>0.0 else 0.0
			d.x = side*0.055*stumble
		"parry", "riposte":
			var defensive := smoothstep(0.0,0.15,t)*(1.0-smoothstep(0.68,1.0,t)) if id=="parry" else 1.0-smoothstep(0.55,1.0,t)
			d.x = side*0.058*defensive
			d.z = side*0.097*defensive
	return d

# Move the hip around its leading foot during the cut, then plant for the rising stroke.
static func pivot(t: float, side: float) -> float:
	return -side*TAU*smoothstep(0.10,0.79,t)
