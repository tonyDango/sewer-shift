extends RefCounted

const Motion = preload("res://melee_motion.gd")
const FLIGHT := 0.79
const DIVE_RECOVERY := 0.27
const LAND_RECOVERY := 0.10

var id := ""
var elapsed := 0.0
var suppress_light := false
var grounded := false
var dive_enter := 0.0
var dive_age := 0.0

func reset() -> void:
	id = ""
	elapsed = 0.0
	suppress_light = false
	grounded = false
	dive_enter = 0.0

func jump_active() -> bool:
	return id=="jump" or id=="air_slam"

func phase() -> float:
	if not jump_active():
		return 0.0
	if elapsed<=FLIGHT:
		return lerpf(Motion.TAKEOFF,Motion.LANDING,clampf(elapsed/FLIGHT,0.0,1.0))
	var recovery := DIVE_RECOVERY if id=="air_slam" else LAND_RECOVERY
	return lerpf(Motion.LANDING,1.0,clampf((elapsed-FLIGHT)/recovery,0.0,1.0))

func height() -> float:
	return Motion.jump_height(phase()) if jump_active() else 0.0

func start_jump() -> void:
	id = "jump"
	elapsed = 0.0
	grounded = false
	dive_enter = 0.0

func dive() -> void:
	id = "air_slam"
	dive_enter = elapsed
	dive_age = 0.0
	suppress_light = true
