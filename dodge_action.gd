extends RefCounted

const Echo = preload("res://dodge_echo.gd")
const DURATION := 0.43
const TRAVEL := 3.05
const COOLDOWN := 0.68
const IFRAME_END := 0.23
const PERFECT_END := 0.15

var elapsed := -1.0
var cooldown := 0.0
var origin := Vector3.ZERO
var direction := Vector3.ZERO
var local_axis := Vector2.ZERO
var side_sign := 1.0
var count := 0
var rewarded := false
var echo := Echo.new()

func reset() -> void:
	elapsed = -1.0
	cooldown = 0.0
	count = 0
	rewarded = false
	echo.reset()

func busy() -> bool:
	return elapsed >= 0.0

func phase() -> float:
	return clampf(elapsed / DURATION,0.0,1.0)

func invincible() -> bool:
	return elapsed >= 0.0 and elapsed <= IFRAME_END

func perfect_open() -> bool:
	return elapsed >= 0.0 and elapsed <= PERFECT_END and not rewarded

func begin(fight) -> bool:
	if not fight.running or busy() or cooldown > 0.0 or fight.grace_time>0.0 or (fight.mode=="boss_rush" and not fight.guard.can_roll()) or not fight.skill_id.is_empty():
		return false

	if fight.is_shooter() and (fight.water.dash_elapsed>=0 or "dodge" in fight.water.block_inputs): return false
	if fight.field_busy():
		return false
	if fight.mode == "boss_rush":
		fight.guard.lower()
		fight.guard.sync(fight)
	var input := Input.get_vector("move_left","move_right","move_up","move_down")
	var forward: Vector3 = fight._view_direction()
	var right := forward.cross(Vector3.UP)
	direction = (input.x*right-input.y*forward).normalized() if input.length_squared()>0.02 else -forward
	origin = fight.hero.position
	var local: Vector3 = fight.hero.global_basis.inverse()*direction
	local_axis = Vector2(local.x,local.z).normalized()
	side_sign = -1.0 if direction.dot(right)<-0.1 else 1.0
	echo.capture(fight.hero)
	elapsed = 0.0
	cooldown = COOLDOWN
	rewarded = false
	fight.attack_timer = 0.0
	fight.attack_connected = false
	fight.attack_heavy = false
	fight.light_buffer = 0.0
	fight.link_next = 0
	fight.linked_start = false
	fight.chain_timer = 0.0
	fight.combo = 0
	fight.feedback.emit("dodge",0.65)
	return true

func tick(fight, dt: float) -> void:
	cooldown = maxf(0.0,cooldown-dt)
	echo.tick(dt)
	if Input.is_action_just_pressed("dodge"):
		begin(fight)
	if not busy():
		return
	var previous:=phase()
	elapsed = minf(DURATION,elapsed+dt)
	var t := phase()
	# Fast weight transfer followed by a shorter braking step.
	var advance := 1.0-pow(1.0-t,2.7)
	var wanted:Vector3=fight.hero.position+direction*TRAVEL*(advance-(1.0-pow(1.0-previous,2.7))) if fight.network!=null else origin+direction*TRAVEL*advance
	fight.hero.position = fight.walk_step(fight.hero.position,wanted,.46)
	fight.hero.set_meta("dodge_phase",t)
	fight.hero.set_meta("dodge_axis",local_axis)
	fight._sync_melee_pose()
	fight.Cast.animate_hero(fight.hero,fight.phase,0.0,0.0,1,false)
	if elapsed >= DURATION:
		elapsed = -1.0
		fight.hero.set_meta("dodge_phase",-1.0)

func perfect(fight, blue := false) -> void:
	if not perfect_open() or not fight.running or fight.invuln>0.0 or fight.grace_time>0.0:
		return
	if fight.mode == "boss_rush":
		if not blue: return
		fight.guard.restore(10.0)
		fight.duel.bank(fight)
		fight._gain_pressure(6.0)
	if fight.is_shooter(): fight.water.perfect()
	rewarded = true
	count += 1
	echo.show(fight.arena_content)
	fight.feedback.emit("perfect_dodge",1.0)
