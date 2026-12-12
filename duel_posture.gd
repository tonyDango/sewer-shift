extends RefCounted

# One opponent remains in the ring through every deathblow marker.
const LIVES := [1, 1, 2, 2, 2, 3, 3]
const CAPACITIES := [90., 105., 112., 135., 146., 162., 178.]
const OPEN_SECONDS := 3.8
const EXECUTION_SECONDS := 1.48
const IMPACT := 0.50
const CUP_RIM := 0.57
const KeeperMotion = preload("res://keeper_motion.gd")

var execution_target
var elapsed := 0.0
var landed := false
var deathblows := 0
var beats:=0
var counter_flash:=0.

func bank(fight) -> void:
	if beats>=3: return
	beats+=1
	if beats==3:
		fight._arc(fight.hero.position,Vector3.FORWARD,1.6,180,Color("#ffda74"),1.,.35)
		fight.feedback.emit("level",.55)

func spend(fight,mob) -> float:
	beats=0
	counter_flash=.48
	fight.guard.restore(16.)
	var p:Vector3=mob.body.position
	var d:Vector3=fight.hero.position.direction_to(p)
	fight._arc(p,-d,2.6,155,Color("#ffd776"),1.,.26)
	signal_contact(fight,"perfect_deflect",p+Vector3.UP,d)
	if fight._rank("counter_tide")>0:
		fight.q_cd=maxf(0.,fight.q_cd-4.)
		fight.e_cd=maxf(0.,fight.e_cd-4.)
	if fight._rank("counter_flow")>0:
		fight._gain_pressure(18.)
	return 2.35 if fight._rank("counter_edge")>0 else 1.75

var approach_from := Vector3.ZERO
var execution_spot := Vector3.ZERO
var last_result := ""
var result_left := 0.0

func reset() -> void:
	execution_target = null
	elapsed = 0.0
	landed = false
	deathblows = 0
	beats=0
	counter_flash=0.
	result_left = 0.0
	last_result = ""

func setup(mob, index: int) -> void:
	mob.max_lives = LIVES[index]
	mob.lives = mob.max_lives
	mob.max_posture = CAPACITIES[index]
	mob.posture = 0.0

static func recovery(vitality_fraction: float) -> float:
	return lerpf(0.15, 1.0, smoothstep(0.20, 0.87, vitality_fraction))

func signal_contact(fight, kind: String, at: Vector3, incoming: Vector3) -> void:
	last_result = kind
	result_left = 0.68
	fight.duel_contact.emit(at, incoming, kind)
	fight.feedback.emit(kind, 1.0 if kind in ["perfect_deflect","boss_deflect","guard_break","boss_break","deathblow"] else 0.66)

func add_pressure(fight, mob, amount: float) -> void:
	if mob.break_left > 0.0 or execution_target != null:
		return
	mob.posture_delay = 1.35
	mob.posture = minf(mob.max_posture, mob.posture + amount)
	if mob.posture < mob.max_posture:
		return
	mob.break_left = OPEN_SECONDS
	mob.shove = Vector3.ZERO
	mob.body.set_meta("counter_ready", false)
	fight.stagger(mob, OPEN_SECONDS)
	mob.body.set_meta("posture_broken", true)
	fight.rush.pose_broken(mob, 0.0)
	signal_contact(fight, "boss_break", fight.lock_focus(mob), fight.hero.position.direction_to(mob.body.position))

func tick_opponent(fight, mob, dt: float) -> bool:
	if mob.break_left > 0.0:
		mob.break_left = maxf(0.0, mob.break_left - dt)
		fight.rush.pose_broken(mob, 1.0 - mob.break_left / OPEN_SECONDS)
		if mob.break_left <= 0.0:
			mob.posture = mob.max_posture * 0.48
			mob.stun = 0.0
			mob.timer = 0.25
			mob.body.set_meta("posture_broken", false)
			fight.EnemyVisual.neutral(mob.body)
		return true
	mob.posture_delay = maxf(0.0, mob.posture_delay - dt)
	if mob.posture_delay <= 0.0:
		mob.posture = maxf(0.0, mob.posture - mob.max_posture * 0.085 * recovery(mob.hp / mob.life) * dt)
	return false

func can_reach(fight, mob) -> bool:
	return mob != null and mob.break_left > 0.0 and fight.hero.position.distance_to(mob.body.position) <= 1.90 + mob.size * 0.65

func try_execute(fight) -> bool:
	if execution_target != null or fight.mobs.is_empty() or fight.guard.broken > 0.0 or fight.evade.busy() or fight.field.jump_active():
		return false
	var mob = fight.mobs[0]
	if not can_reach(fight, mob):
		return false
	execution_target = mob
	elapsed = 0.0
	landed = false
	approach_from = fight.hero.position
	var away: Vector3 = mob.body.position.direction_to(approach_from)
	if away.length_squared() < 0.01:
		away = -fight.hero.global_basis.z.normalized()
	mob.body.rotation.y = atan2(away.x, away.z)
	# Place the feet one weapon reach from the target's posed chest or pressure housing.
	fight.rush.pose_execution(mob, IMPACT)
	var site: Vector3 = fight.hero.get_parent_node_3d().to_local(fight.rush.execution_site(mob))
	var planted := Vector3(site.x, approach_from.y, site.z) + away * 1.03
	execution_spot = fight._bound(planted, fight.LIMIT - 0.5)
	fight.interrupt_melee()
	fight._clear_skill()
	fight.guard.lower()
	fight.guard.sync(fight)
	fight.hero.set_meta("deathblow_phase", 0.0)
	mob.body.set_meta("deathblow_phase", 0.0)
	fight.rush.pose_execution(mob, 0.0)
	return true

func execution_progress() -> float:
	return clampf(elapsed / EXECUTION_SECONDS, 0.0, 1.0) if execution_target != null else -1.0

# Register the driving cup to the same animated target sampled by the contact flash.
# Foot placement handles reach in depth. The elbow and wrist adapt to each boss's height.
func _seat_weapon(hero: Node3D, site: Vector3, t: float) -> Vector3:
	var arm: Array = hero.get_meta("arms")[0]
	var upper: Node3D = arm[0]
	var fore: Node3D = arm[1]
	var hand: Node3D = arm[2]
	var tool: Node3D = hand.get_node("Plunger")
	var weight := smoothstep(0.38, IMPACT, t) * (1.0 - smoothstep(0.53, 0.71, t))
	if weight > 0.0:
		var axis := tool.global_position.direction_to(site).slerp(upper.global_position.direction_to(site), 0.38)
		var orient := Basis(Quaternion(tool.global_basis.y.normalized(), axis)) * hand.global_basis.orthonormalized()
		var wrist := site - axis * (CUP_RIM * tool.global_basis.y.length()) - orient * (tool.position * hand.global_basis.get_scale())
		var local := upper.get_parent_node_3d().to_local(wrist) - upper.position
		var authored := [upper.quaternion, fore.quaternion, hand.quaternion]
		KeeperMotion._bend_chain(upper, fore, hand, local, Vector3(-0.9,-0.44,-0.28))
		hand.basis = fore.global_basis.orthonormalized().inverse() * orient
		upper.quaternion = (authored[0] as Quaternion).slerp(upper.quaternion, weight)
		fore.quaternion = (authored[1] as Quaternion).slerp(fore.quaternion, weight)
		hand.quaternion = (authored[2] as Quaternion).slerp(hand.quaternion, weight)
	return tool.to_global(Vector3.UP * CUP_RIM)

func tick_execution(fight, dt: float) -> void:
	var mob = execution_target
	elapsed = minf(EXECUTION_SECONDS, elapsed + dt)
	var t := execution_progress()
	fight.hero.position = approach_from.lerp(execution_spot, smoothstep(0.0, 0.27, t))
	var forward: Vector3 = fight.hero.position.direction_to(mob.body.position)
	if forward.length_squared() > 0.001:
		fight.hero.rotation.y = atan2(forward.x, forward.z)
		mob.body.rotation.y = atan2(-forward.x, -forward.z)
	fight.hero.set_meta("deathblow_phase", t)
	mob.body.set_meta("deathblow_phase", t)
	fight.Cast.animate_hero(fight.hero, fight.phase, 0.0, 0.0, 1, false)
	fight.rush.pose_execution(mob, t)
	var contact := _seat_weapon(fight.hero, fight.rush.execution_site(mob), t)
	if not landed and t >= IMPACT:
		landed = true
		deathblows += 1
		mob.lives -= 1
		signal_contact(fight, "deathblow", contact, forward)
	if t < 1.0:
		return
	fight.hero.set_meta("deathblow_phase", -1.0)
	mob.body.set_meta("deathblow_phase", -1.0)
	mob.body.set_meta("posture_broken", false)
	execution_target = null
	mob.break_left = 0.0
	mob.posture = 0.0
	mob.defense_streak = 0
	mob.stun = 0.0
	mob.shove = Vector3.ZERO
	fight.guard.restore(30.0)
	fight.invuln = maxf(fight.invuln, 0.28)
	if mob.lives <= 0:
		mob.hp = 0.0
		fight._finish_mob(mob, forward, false, true)
	else:
		mob.hp = mob.life
		fight.rush.next_life(mob)

# Exposed recovery and a rear approach deliberately bypass a weapon guard.
# After repeated frontal pressure a swordsman answers the next blow on the bind.
func defends(fight, mob, damage: float) -> bool:
	if mob.kind not in [4,5] or mob.stun > 0.0 or fight.rush.opening(mob) > 0.0:
		return false
	var toward: Vector3 = mob.body.position.direction_to(fight.hero.position)
	if mob.body.global_basis.z.dot(toward) < 0.20:
		return false
	if not mob.move.is_empty() and mob.beat_index < mob.move.beats.size():
		var left: float = mob.move.beats[mob.beat_index][fight.EnemyMoves.AT] - mob.attack_elapsed
		if left <= 0.17:
			return false
	mob.defense_streak += 1
	var threshold := 3 if fight.rush.index < 4 else 2
	var perfect: bool = mob.defense_streak >= threshold
	mob.body.set_meta("counter_ready", mob.defense_streak == threshold - 1)
	var point: Vector3 = mob.body.position + toward * mob.size * 0.65 + Vector3.UP * (0.60 + mob.size * 0.72)
	fight.rush.react_guard(mob, perfect)
	signal_contact(fight, "boss_deflect" if perfect else "boss_block", point, toward)
	if perfect:
		mob.defense_streak = 0
		fight.guard.enemy_deflect(fight, clampf(10.0 + damage * 0.32, 12.0, 30.0), point, toward)
	else:
		add_pressure(fight, mob, clampf(damage * 0.65 + 2.0, 8.0, 28.0))
	fight._gain_pressure(0.82)
	return true

func describe(fight) -> Dictionary:
	var m = fight.mobs[0] if not fight.mobs.is_empty() else null
	return {"counter_beats":beats,"counter_flash":counter_flash,"posture":fight.guard.posture, "max_posture":fight.guard.CAPACITY,
		"deathblows":deathblows, "parries":fight.guard.perfect_count, "deflections":fight.guard.count,
		"player_stagger":fight.guard.broken, "clash_result":last_result if result_left > 0.0 else "",
		"guard_state":fight.guard.state_name(), "blocks":fight.guard.blocks,
		"boss_posture":m.posture if m else 0.0, "boss_max_posture":m.max_posture if m else 1.0,
		"boss_lives":m.lives if m else 0, "boss_max_lives":m.max_lives if m else 0,
		"deathblow_ready":execution_target == null and can_reach(fight,m), "deathblow_open":m != null and m.break_left > 0.0 and execution_target == null,
		"deathblow_time":m.break_left if m else 0.0, "executing":execution_target != null}
