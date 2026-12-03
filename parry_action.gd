extends RefCounted

const Bind = preload("res://blade_bind.gd")
const EnemyVisual = preload("res://enemy_visual.gd")
const EnemyMoves = preload("res://enemy_moves.gd")
const WINDOW: = 0.365
const GUARD_SECONDS: = 0.4
const RIPOSTE_SECONDS: = 0.44
const HIT_PHASE: = 0.49

var elapsed: = -1.0
var cooldown: = 0.0
var freeze: = 0.0
var success: = false
var struck: = false
var target
var count: = 0
var contact_point: = Vector3.ZERO
var contact_hand: = 1.0
var bound_hero: Node3D

func reset() -> void :
	elapsed = -1.0
	cooldown = 0.0
	freeze = 0.0
	success = false
	struck = false
	target = null
	count = 0
	bound_hero = null

func phase() -> float:
	if elapsed < 0.0:
		return -1.0
	return clampf(elapsed / (RIPOSTE_SECONDS if success else GUARD_SECONDS), 0.0, 1.0)

func begin(fight) -> bool:
	if not fight.running or elapsed >= 0.0 or cooldown > 0.0 or fight.grace_time > 0.0:
		return false
	if fight.evade.busy() or fight.skill_id != "":
		return false
	fight.cancel_charge()
	if fight.field_busy(): return false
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
			fight.hero.rotation.y = atan2(delta.x, delta.z)
	fight.feedback.emit("guard", 0.35)
	sync(fight)
	return true

func contact(fight, mob, at: Vector3) -> bool:
	if not fight.running or mob == null or mob != target or elapsed < 0.0 or elapsed > WINDOW or success:
		return false
	if mob.move.is_empty() or mob.beat_index >= mob.move.beats.size():
		return false
	var beat: Array = mob.move.beats[mob.beat_index]
	if beat[EnemyMoves.GUARD] != EnemyMoves.Guard.RED or Bind.Edge.grip(mob.body, mob.beat_index) == null:
		return false
	var motion: Dictionary = mob.move
	var index: int = mob.beat_index
	var impact_time: = float(beat[EnemyMoves.AT])
	var side: = 1.0 if index % 2 == 0 or mob.kind == 4 else -1.0
	EnemyVisual.pose(mob.body, motion, impact_time, index, 0.0)
	var drive: Vector3 = mob.body.global_position - fight.hero.global_position
	if drive.length_squared() > 0.0001:
		fight.hero.rotation.y = atan2(drive.x, drive.z)
	var destination: = Bind.site(fight.hero, side)

	var binding: = Bind.lock_edge(mob.body, index, destination)
	if binding.is_empty():
		destination += (mob.body.global_position - destination).normalized() * 0.13
		binding = Bind.lock_edge(mob.body, index, destination)
	if binding.is_empty():
		return false
	contact_point = (binding.grip as Node3D).to_global(binding.edge)
	contact_hand = side
	bound_hero = fight.hero
	success = true
	elapsed = 0.0
	count += 1
	freeze = 0.1
	cooldown = RIPOSTE_SECONDS + 0.025
	fight.invuln = maxf(fight.invuln, 0.32)
	Bind.remember(mob.body)
	fight.stagger(mob, 0.9)
	fight._gain_pressure(12.0)
	sync(fight)
	Bind.body_pose(fight.hero)
	fight.clashed.emit(contact_point, (fight.hero.position - at).normalized())
	fight.feedback.emit("parry", 1.0)
	return true

func first_person(hands) -> void :
	if success and is_instance_valid(bound_hero):
		Bind.first_person(hands, bound_hero, bound_hero.get_meta("blade_site"), contact_hand, float(bound_hero.get_meta("blade_weight", 0.0)))

func tick(fight, dt: float) -> void :
	cooldown = maxf(0.0, cooldown - dt)
	if elapsed >= 0.0:
		elapsed += dt
		if success and not struck and phase() >= HIT_PHASE:
			struck = true
			if target != null and is_instance_valid(target.body) and target.hp > 0.0:
				var delta: Vector3 = target.body.position - fight.hero.position
				if delta.length() <= 5.0 + target.size:
					fight._hit(target, 36.0, delta.normalized() * 4.8, false)
		if phase() >= 1.0:
			elapsed = -1.0
			success = false
			target = null
	if Input.is_action_just_pressed("parry"):
		begin(fight)
	sync(fight)

func sync(fight) -> void :
	fight.hero.set_meta("parry_phase", phase())
	fight.hero.set_meta("parry_success", success)
	var w: = 0.0
	if success:
		w = 1.0 - smoothstep(0.13, 0.51, phase())
		var peel: = smoothstep(0.08, 0.39, phase())
		fight.hero.set_meta("blade_site", contact_point + (fight.hero.global_basis.x * contact_hand * 0.21 + Vector3.UP * 0.092) * peel)
		fight.hero.set_meta("blade_side", contact_hand)
	elif elapsed >= 0.0 and target != null and is_instance_valid(target.body):
		w = smoothstep(0.0, 0.077, elapsed) * 0.84
		var side: = 1.0 if target.kind == 4 or target.beat_index % 2 == 0 else -1.0
		fight.hero.set_meta("blade_site", Bind.site(fight.hero, side))
		fight.hero.set_meta("blade_side", side)
	fight.hero.set_meta("blade_weight", w)
