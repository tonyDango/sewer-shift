extends RefCounted

const LIGHT_LINK_OPEN := 0.67
const LIGHT_SECONDS := [0.40, 0.43, 0.46, 0.55]
const LIGHT_HIT := [0.43, 0.46, 0.47, 0.50]
const LIGHT_NAMES := ["右横扫", "左斜挑", "错步直捣", "双搋交叉斩"]
const THRUST_SECONDS := 0.48
const CHARGED_SECONDS := 0.70
const THRUST_HIT := 0.41
const HEAVY_SECONDS := THRUST_SECONDS
const TAKEOFF := 0.21
const APEX := 0.48
const LANDING := 0.72
const JUMP_HEIGHT := 1.02
const JUMP_TRAVEL := 1.05

static func jump_height(progress: float) -> float:
	if progress <= TAKEOFF or progress >= LANDING:
		return 0.0
	if progress < APEX:
		var rise := inverse_lerp(TAKEOFF, APEX, progress)
		return JUMP_HEIGHT * (1.0 - (1.0-rise)*(1.0-rise))
	var fall := inverse_lerp(APEX, LANDING, progress)
	return JUMP_HEIGHT * (1.0-fall*fall)

static func jump_travel(progress: float) -> float:
	return JUMP_TRAVEL * smoothstep(TAKEOFF, LANDING, progress)
