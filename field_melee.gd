extends RefCounted

const Motion = preload("res://melee_motion.gd")
const FULL_CHARGE := 0.80
const CHARGE_START := 0.24
const FLIGHT := 0.79
const DIVE_RECOVERY := 0.27
const LAND_RECOVERY := 0.10

var id := ""
var elapsed := 0.0
var power := 0.0
var travel_limit := 0.0
var thrust_origin := Vector3.ZERO
var key_charge := false
var released := false
var suppress_light := false
var grounded := false
var dive_enter := 0.0
var dive_age := 0.0

func reset() -> void:
	id = ""
	elapsed = 0.0
	power = 0.0
	key_charge = false
	released = false
	suppress_light = false
	grounded = false
	dive_enter = 0.0

func charge_ratio() -> float:
	return clampf(elapsed/FULL_CHARGE,0.0,1.0) if id=="charge" else 0.0

func jump_active() -> bool:
	return id=="jump" or id=="air_slam"

func phase() -> float:
	if id=="charge":
		return charge_ratio()
	if not jump_active():
		return 0.0
	if elapsed<=FLIGHT:
		return lerpf(Motion.TAKEOFF,Motion.LANDING,clampf(elapsed/FLIGHT,0.0,1.0))
	var recovery := DIVE_RECOVERY if id=="air_slam" else LAND_RECOVERY
	return lerpf(Motion.LANDING,1.0,clampf((elapsed-FLIGHT)/recovery,0.0,1.0))

func height() -> float:
	return Motion.jump_height(phase()) if jump_active() else 0.0

func start_charge(keyboard: bool) -> void:
	id = "charge"
	key_charge = keyboard
	elapsed = 0.0
	power = 0.0
	released = false
	suppress_light = not keyboard

func tick_charge(dt: float) -> void:
	if released:
		return
	var button := "heavy" if key_charge else "light"
	if Input.is_action_just_released(button) or not Input.is_action_pressed(button):
		released = true
		power = smoothstep(CHARGE_START,FULL_CHARGE,elapsed)
	else:
		elapsed = minf(FULL_CHARGE,elapsed+dt)

func thrust_travel(t: float) -> float:
	return travel_limit*smoothstep(0.13,Motion.THRUST_HIT,t)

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
