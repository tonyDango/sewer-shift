extends RefCounted

const Field = preload("res://field_melee_poses.gd")
const SkillTiming = preload("res://skill_motion.gd")

# Per hand: camera-space grip offset and direction from wooden handle to rubber cup.
const GRIP := Vector3(0.325,-0.285,-0.435)
const AIM := Vector3(0.24,0.49,-0.84)
const REST := [0.0, GRIP,AIM,GRIP,AIM]
const END := [1.0, GRIP,AIM,GRIP,AIM]

const Q := [
	REST,
	[0.14, Vector3(0.49, -0.27, -0.22), Vector3(0.49, 0.01, -0.87), Vector3(0.23, -0.15, -0.46), Vector3(-0.19, 0.38, -0.9)],
	[SkillTiming.Q_HITS[0], Vector3(0.108, -0.095, -0.8), Vector3(-0.08, 0.065, -0.99), Vector3(0.37, -0.31, -0.35), Vector3(0.45, 0.06, -0.89)],
	[0.38, Vector3(0.37, -0.22, -0.35), Vector3(0.38, 0.29, -0.84), Vector3(0.41, -0.27, -0.24), Vector3(0.18, -0.04, -0.98)],
	[SkillTiming.Q_HITS[1], Vector3(0.36, -0.31, -0.32), Vector3(0.42, 0.08, -0.9), Vector3(0.095, -0.07, -0.78), Vector3(-0.1, 0.13, -0.98)],
	[0.6, Vector3(0.4, -0.29, -0.28), Vector3(0.54, 0.08, -0.84), Vector3(0.38, -0.25, -0.28), Vector3(0.47, 0.21, -0.85)],
	[SkillTiming.Q_HITS[2], Vector3(0.082, -0.115, -0.75), Vector3(-0.09, 0.13, -0.99), Vector3(0.125, -0.18, -0.73), Vector3(0.07, 0.06, -0.99)],
	[0.82, Vector3(0.13, -0.19, -0.67), Vector3(0.02, 0.18, -0.97), Vector3(0.098, -0.115, -0.67), Vector3(-0.02, 0.1, -0.99)],
	END]

const E := [
	REST,
	[0.16, Vector3(0.11, -0.35, -0.39), Vector3(-0.55, -0.32, -0.77), Vector3(0.19, -0.27, -0.37), Vector3(-0.38, 0.2, -0.9)],
	[0.27, Vector3(0.49, -0.17, -0.34), Vector3(0.81, 0.24, -0.55), Vector3(0.41, -0.26, -0.37), Vector3(0.6, 0.21, -0.77)],
	[SkillTiming.E_HITS[0], Vector3(0.23, -0.14, -0.5), Vector3(-0.7, 0.02, -0.71), Vector3(0.27, -0.23, -0.46), Vector3(-0.79, 0.08, -0.61)],
	[0.49, Vector3(-0.095, -0.2, -0.41), Vector3(-0.94, 0.1, -0.32), Vector3(0.49, -0.27, -0.32), Vector3(0.57, -0.02, -0.82)],
	[0.61, Vector3(0.29, -0.27, -0.36), Vector3(0.3, 0.3, -0.91), Vector3(0.45, -0.44, -0.34), Vector3(0.34, -0.42, -0.84)],
	[SkillTiming.E_HITS[1], Vector3(0.4, -0.31, -0.31), Vector3(0.63, 0.23, -0.74), Vector3(0.11, -0.088, -0.57), Vector3(-0.42, 0.58, -0.7)],
	[0.84, Vector3(0.34, -0.34, -0.35), Vector3(0.35, 0.31, -0.86), Vector3(-0.035, 0.022, -0.39), Vector3(-0.8, 0.53, -0.3)],
	END]

const R := [
	REST,
	[0.15, Vector3(0.43, -0.12, -0.31), Vector3(0.85, 0.36, -0.39), Vector3(0.37, -0.37, -0.34), Vector3(0.67, -0.16, -0.73)],
	[0.32, Vector3(0.49, -0.2, -0.32), Vector3(0.89, 0.12, -0.44), Vector3(0.43, -0.39, -0.38), Vector3(0.54, -0.28, -0.8)],
	[SkillTiming.R_HITS[0], Vector3(0.055, -0.14, -0.61), Vector3(-0.71, 0.057, -0.7), Vector3(0.37, -0.28, -0.35), Vector3(0.41, 0.35, -0.83)],
	[SkillTiming.R_HITS[1], Vector3(0.41, -0.31, -0.36), Vector3(0.54, 0.21, -0.81), Vector3(0.08, -0.08, -0.63), Vector3(-0.41, 0.61, -0.68)],
	[SkillTiming.R_HITS[2], Vector3(0.1, -0.13, -0.8), Vector3(-0.03, 0.12, -0.99), Vector3(0.31, -0.27, -0.36), Vector3(0.22, 0.52, -0.82)],
	[0.72, Vector3(0.46, 0.015, -0.38), Vector3(0.82, 0.48, -0.3), Vector3(0.48, 0.04, -0.39), Vector3(0.79, 0.53, -0.29)],
	[SkillTiming.R_HITS[3], Vector3(0.09, -0.22, -0.59), Vector3(-0.68, -0.22, -0.71), Vector3(0.082, -0.14, -0.62), Vector3(-0.78, 0.12, -0.62)],
	[0.9, Vector3(-0.03, -0.33, -0.41), Vector3(-0.85, -0.37, -0.37), Vector3(-0.05, -0.18, -0.45), Vector3(-0.9, 0.15, -0.41)],
	END]

const PARRY := [
	REST,
	[0.12, Vector3(0.235, -0.18, -0.45), Vector3(-0.6, 0.66, -0.48), Vector3(0.24, -0.21, -0.5), Vector3(-0.58, 0.64, -0.51)],
	[0.27, Vector3(0.224, -0.18, -0.47), Vector3(-0.65, 0.67, -0.37), Vector3(0.235, -0.22, -0.53), Vector3(-0.64, 0.62, -0.46)],
	[0.69, Vector3(0.225, -0.18, -0.47), Vector3(-0.64, 0.65, -0.41), Vector3(0.229, -0.216, -0.53), Vector3(-0.65, 0.62, -0.44)],
	[0.83, Vector3(0.28, -0.23, -0.46), Vector3(-0.19, 0.59, -0.79), Vector3(0.28, -0.25, -0.45), Vector3(-0.21, 0.59, -0.78)],
	END]

const RIPOSTE := [
	[0, Vector3(0.225, -0.18, -0.47), Vector3(-0.64, 0.65, -0.41), Vector3(0.229, -0.216, -0.53), Vector3(-0.65, 0.62, -0.44)],
	[0.14, Vector3(0.195, -0.238, -0.38), Vector3(-0.73, 0.44, -0.52), Vector3(0.21, -0.18, -0.41), Vector3(-0.71, 0.53, -0.47)],
	[0.42, Vector3(0.47, -0.13, -0.56), Vector3(0.65, 0.32, -0.69), Vector3(0.46, -0.095, -0.53), Vector3(0.7, 0.41, -0.58)],
	[0.67, Vector3(0.47, -0.09, -0.36), Vector3(0.89, 0.34, -0.29), Vector3(0.49, -0.1, -0.37), Vector3(0.9, 0.34, -0.27)],
	END]

const GUARD_BREAK := [
	REST,
	[0.16, Vector3(0.41,-0.08,-0.35), Vector3(0.66,0.74,-0.12), Vector3(0.42,-0.11,-0.36), Vector3(0.61,0.76,-0.22)],
	[0.38, Vector3(0.48,-0.38,-0.26), Vector3(0.78,0.21,-0.58), Vector3(0.40,-0.42,-0.28), Vector3(0.52,0.28,-0.81)],
	[0.67, Vector3(0.37,-0.34,-0.38), Vector3(0.31,0.39,-0.86), Vector3(0.34,-0.36,-0.39), Vector3(0.23,0.44,-0.87)],
	END]

const CLIPS := {"guard_break": GUARD_BREAK, "dodge": preload("res://dodge_pose.gd").HANDS, "q": Q,"e": E,"r": R,"parry": PARRY,"riposte": RIPOSTE}

static func sample(id: String,t: float,hand: int,travel: float) -> Array[Vector3]:
	var frames: Array = Field.HANDS[id] if Field.HANDS.has(id) else CLIPS[id]
	var right_hand := hand==1
	if id in ["e","dodge"] and travel<0.0:
		right_hand = not right_hand
	var col := 1 if right_hand else 3
	var i := 1
	while i<frames.size()-1 and t>float(frames[i][0]):
		i+=1
	var a: Array = frames[i-1]
	var b: Array = frames[i]
	var before: Array = frames[maxi(0,i-2)]
	var after: Array = frames[mini(frames.size()-1,i+1)]
	var u := clampf(inverse_lerp(float(a[0]),float(b[0]),t),0,1)
	var grip := (a[col] as Vector3).cubic_interpolate(b[col],before[col],after[col],u)
	var direction := (a[col+1] as Vector3).cubic_interpolate(b[col+1],before[col+1],after[col+1],u)
	return [grip,direction.normalized()]
