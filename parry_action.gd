extends RefCounted

const WINDOW := 0.28
const GUARD_SECONDS := 0.40
const RIPOSTE_SECONDS := 0.36
const HIT_PHASE := 0.42

var elapsed := -1.0
var cooldown := 0.0
var freeze := 0.0
var success := false
var struck := false
var target
var count := 0

func reset() -> void:
	elapsed = -1.0
	cooldown = 0.0
	freeze = 0.0
	success = false
	struck = false
	target = null
	count = 0

func phase() -> float:
	if elapsed < 0.0:
		return -1.0
	return clampf(elapsed / (RIPOSTE_SECONDS if success else GUARD_SECONDS),0.0,1.0)

func begin(fight) -> bool:
	if not fight.running or elapsed >= 0.0 or cooldown > 0.0 or fight.grace_time > 0.0:
		return false
	if fight.skill_id != "" or (fight.attack_timer > 0.0 and fight.attack_heavy):
		return false
	var threat: Dictionary = fight.parry_threat()
	target = threat.get("mob")
	elapsed = 0.0
	success = false
	struck = false
	cooldown = 0.68
	fight.attack_timer = 0.0
	fight.attack_connected = false
	fight.combo = 0
	fight.chain_timer = 0.0
	fight.light_buffer = 0.0
	fight.heavy_buffer = 0.0
	fight.link_next = 0
	fight.linked_start = false
	if target != null and is_instance_valid(target.body):
		var delta: Vector3 = target.body.position - fight.hero.position
		if delta.length_squared() > 0.0001:
			fight.hero.rotation.y = atan2(delta.x,delta.z)
	fight.feedback.emit("guard",0.35)
	sync(fight)
	return true

func contact(fight, mob, at: Vector3) -> bool:
	if not fight.running or mob == null or mob != target or elapsed < 0.0 or elapsed > WINDOW or success:
		return false
	success = true
	elapsed = 0.0
	count += 1
	freeze = 0.083
	cooldown = RIPOSTE_SECONDS + 0.035
	fight.invuln = maxf(fight.invuln,0.32)
	var arms: Array = fight.hero.get_meta("arms")
	var a: Node3D = arms[0][2].get_node("Plunger")
	var b: Node3D = arms[1][2].get_node("Plunger")
	var contact_point := (a.to_global(Vector3.UP*0.34)+b.to_global(Vector3.UP*0.34))*0.5
	var drive: Vector3 = (fight.hero.position-at).normalized()
	fight.clashed.emit(contact_point,drive)
	fight.stagger(mob,0.90)
	fight._gain_pressure(12.0)
	fight.feedback.emit("parry",1.0)
	sync(fight)
	return true

func tick(fight, dt: float) -> void:
	cooldown = maxf(0.0,cooldown-dt)
	if elapsed >= 0.0:
		elapsed += dt
		if success and not struck and phase() >= HIT_PHASE:
			struck = true
			if target != null and is_instance_valid(target.body) and target.hp > 0.0:
				var delta: Vector3 = target.body.position-fight.hero.position
				if delta.length() <= 5.0 + target.size:
					fight._hit(target,36.0,delta.normalized()*4.8,false)
		if phase() >= 1.0:
			elapsed = -1.0
			success = false
			target = null
	if Input.is_action_just_pressed("parry"):
		begin(fight)
	sync(fight)

func sync(fight) -> void:
	fight.hero.set_meta("parry_phase",phase())
	fight.hero.set_meta("parry_success",success)
