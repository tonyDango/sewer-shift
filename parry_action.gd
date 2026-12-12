extends RefCounted

const Bind = preload("res://blade_bind.gd")
const EnemyMoves = preload("res://enemy_moves.gd")
const WINDOW := 0.24
const PERFECT := 0.105
const RED_PERFECT := 0.14
const CAPACITY := 100.0
const BREAK_TIME := 0.94
const RIPOSTE_SECONDS := 0.20

var posture := 0.0
var regen_delay := 0.0
var broken := 0.0
var recoil := 0.0
var window_scale := 1.0
var missed_repeat := 0.0
var was_pressed := false
var last_release_frame := -1
var held := false
var fresh := false
var brace_kick := 0.0
var elapsed := -1.0
var cooldown := 0.0
var freeze := 0.0
var success := false
var last_perfect := false
var target
var count := 0
var perfect_count := 0
var blocks := 0
var contact_point := Vector3.ZERO
var contact_hand := 1.0
var bound_hero: Node3D

func reset() -> void:
	posture = 0.0
	recoil = 0.0
	window_scale = 1.0
	missed_repeat = 0.0
	regen_delay = 0.0
	broken = 0.0
	brace_kick = 0.0
	held = false
	fresh = false
	elapsed = -1.0
	cooldown = 0.0
	freeze = 0.0
	success = false
	last_perfect = false
	target = null
	count = 0
	perfect_count = 0
	blocks = 0
	last_release_frame = -1
	was_pressed = InputMap.has_action("parry") and Input.is_action_pressed("parry")
	bound_hero = null

func busy() -> bool:
	return elapsed >= 0.0 or broken > 0.0 or recoil > 0.0

func state_name() -> String:
	if broken > 0.0: return "broken"
	if success: return "riposte"
	if elapsed < 0.0: return ""
	return "open" if fresh and elapsed <= WINDOW * window_scale else "hold"

func restore(amount: float) -> void:
	posture = maxf(0.0, posture - amount)

func can_roll() -> bool:
	return broken <= 0.0 and recoil <= 0.0 and (not success or elapsed > 0.095)

func lower() -> void:
	elapsed = -1.0
	fresh = false
	held = false
	success = false
	target = null

func strain(fight, amount: float, at: Vector3, incoming: Vector3, can_break := true) -> void:
	if broken > 0.0: return
	regen_delay = 0.78
	posture = minf(CAPACITY, posture + amount)
	if posture < CAPACITY or not can_break: return
	lower()
	fight.interrupt_melee()
	fight.field.reset()
	fight._clear_skill()
	recoil = 0.0
	broken = BREAK_TIME
	fight.duel.signal_contact(fight, "guard_break", at, incoming)
	sync(fight)

func enemy_deflect(fight, amount: float, at: Vector3, incoming: Vector3) -> void:
	fight.interrupt_melee()
	fight._clear_skill()
	recoil = 0.16
	strain(fight, amount, at, incoming)

func phase() -> float:
	if elapsed < 0.0: return -1.0
	if success: return clampf(elapsed / RIPOSTE_SECONDS,0.0,1.0)
	# Settle into the braced midpoint of the guard clip until the button releases.
	return minf(0.50,elapsed * 2.3) + 0.13 * brace_kick

func begin(fight, just_pressed := true) -> bool:
	if fight.mode != "boss_rush" or not fight.running or broken > 0.0 or recoil > 0.0 or fight.grace_time > 0.0:
		return false
	if fight.evade.busy() or fight.skill_id != "":
		return false
	if success and just_pressed and elapsed >= 0.085:
		lower()
	if fight.field_busy(): return false
	held = true
	if elapsed >= 0.0:
		return false
	fresh = just_pressed and cooldown <= 0.0
	window_scale = 0.58 if missed_repeat > 0.0 else 1.0
	elapsed = 0.0 if fresh else WINDOW + 0.01
	target = null
	if fresh:
		cooldown = 0.065
		missed_repeat = 0.43
		target = fight.parry_threat().get("mob")
		if target != null and is_instance_valid(target.body):
			var delta: Vector3 = target.body.position - fight.hero.position
			if delta.length_squared() > 0.0001:
				fight.hero.rotation.y = atan2(delta.x,delta.z)
		fight.feedback.emit("guard",0.35)
	fight.interrupt_melee()
	sync(fight)
	return true

func move_guard(fight, dt: float) -> void:
	fight.hero.set_meta("guard_step",Vector3.ZERO)
	if broken > 0.0 or recoil > 0.0 or success or not held: return
	var forward: Vector3 = fight._view_direction()
	var stick := Input.get_vector("move_left","move_right","move_up","move_down")
	var direction := forward.cross(Vector3.UP)*stick.x-forward*stick.y
	fight.hero.set_meta("guard_step",fight.hero.global_basis.inverse()*direction)
	fight.hero.position = fight._bound(fight.hero.position + direction * 1.7 * dt,fight.LIMIT - 0.5)
	if target == null:
		fight.hero.rotation.y = lerp_angle(fight.hero.rotation.y,atan2(forward.x,forward.z),1.0 - exp(-13.0*dt))

func absorb(fight, mob, beat: Array, damage: float) -> bool:
	if fight.mode != "boss_rush" or not held or elapsed < 0.0 or success or fight.invuln > 0.0 or fight.grace_time > 0.0:
		return false
	if beat[EnemyMoves.GUARD] == EnemyMoves.Guard.EVADE:
		return false
	var toward: Vector3 = fight.hero.position.direction_to(mob.body.position)
	if toward.length_squared() > 0.01 and fight.hero.global_basis.z.dot(toward) < 0.25:
		return false
	var red: bool = beat[EnemyMoves.GUARD] == EnemyMoves.Guard.RED
	var at: Vector3 = Bind.site(fight.hero,1.0)
	blocks += 1
	brace_kick = 1.0
	fight.duel.signal_contact(fight, "block", at, toward)
	strain(fight, clampf(damage * (0.66 if red else 0.50) + 5.0, 9.0, 36.0), at, toward)
	return true

func contact(fight, mob, at: Vector3) -> bool:
	if fight.mode != "boss_rush" or not fight.running or mob == null or not fresh or elapsed < 0.0 or elapsed > WINDOW * window_scale or success:
		return false
	if mob.move.is_empty() or mob.beat_index>=mob.move.beats.size():
		return false
	var beat: Array = mob.move.beats[mob.beat_index]
	if beat[EnemyMoves.GUARD] == EnemyMoves.Guard.EVADE:
		return false
	var incoming: Vector3 = fight.hero.position.direction_to(mob.body.position)
	if incoming.length_squared() > 0.01 and fight.hero.global_basis.z.dot(incoming) < 0.25:
		return false
	target = mob
	var index: int = mob.beat_index
	var side := 1.0 if index%2==0 or mob.kind==4 else -1.0
	var drive: Vector3 = mob.body.global_position-fight.hero.global_position
	if drive.length_squared()>0.0001:
		fight.hero.rotation.y=atan2(drive.x,drive.z)
	var destination := Bind.site(fight.hero,side)
	# Near the outside of the arc the forward ferrule can catch the blade higher.
	if Bind.Edge.grip(mob.body,index) == null:
		contact_point = destination
	else:
		var binding := Bind.lock_edge(mob.body,index,destination)
		if binding.is_empty():
			destination += (mob.body.global_position-destination).normalized()*0.13
			binding = Bind.lock_edge(mob.body,index,destination)
		if binding.is_empty():
			# The in-range strike can already meet the defender without extending the arm.
			var grip := Bind.Edge.grip(mob.body,index)
			var edge_slot := index % 2 if mob.kind == 5 else 0
			var closest := INF
			for sample in 17:
				var point := grip.to_global(Bind.Edge.edge(Bind.Edge.profile(mob.body),edge_slot,float(sample)/16.0))
				var distance := destination.distance_squared_to(point)
				if distance < closest:
					closest = distance
					contact_point = point
		else:
			contact_point = (binding.grip as Node3D).to_global(binding.edge)
	contact_hand = side
	bound_hero = fight.hero
	var red: bool = beat[EnemyMoves.GUARD] == EnemyMoves.Guard.RED
	var perfect := elapsed <= (RED_PERFECT if red else PERFECT) * window_scale
	last_perfect = perfect
	success = true
	fresh = false
	missed_repeat = 0.0
	elapsed = 0.0
	count += 1
	if perfect: perfect_count += 1
	freeze = 0.035 if perfect else 0.020
	cooldown = 0.06
	fight._gain_pressure(8.0 if perfect else 4.0)
	sync(fight)
	Bind.body_pose(fight.hero)
	fight.duel.signal_contact(fight, "perfect_deflect" if perfect else "deflect", contact_point, (fight.hero.position-at).normalized())
	strain(fight, 1.0 if perfect else 5.0, contact_point, incoming, not perfect)
	if perfect: fight.duel.bank(fight)
	fight.duel.add_pressure(fight, mob, (20.0 if perfect else 9.0) * clampf(float(beat[EnemyMoves.POWER]),0.76,1.42))
	return true

func first_person(hands) -> void:
	if broken > 0.0:
		var t := 1.0-broken/BREAK_TIME
		var shove := smoothstep(0.0,0.16,t)*(1.0-smoothstep(0.34,1.0,t))
		for i in hands.limbs.size():
			var side := -1.0 if i==0 else 1.0
			var tool: Node3D = hands.limbs[i][2].get_node("Plunger")
			var grip: Vector3 = hands.to_local(tool.global_position)
			var axis: Vector3 = (hands.global_basis.inverse()*tool.global_basis.y).normalized()
			hands._place_arm(hands.limbs[i],side,grip+Vector3(side*0.22,-0.06,0.16)*shove,axis.slerp(Vector3(side,0.23,-0.16).normalized(),shove))
	elif success and is_instance_valid(bound_hero):
		Bind.first_person(hands,bound_hero,bound_hero.get_meta("blade_site"),contact_hand,float(bound_hero.get_meta("blade_weight",0.0)))

func tick(fight, dt: float) -> void:
	if fight.mode != "boss_rush": return
	cooldown = maxf(0.0,cooldown-dt)
	if broken > 0.0:
		broken = maxf(0.0,broken-dt)
		if broken <= 0.0: posture = CAPACITY * 0.42
	recoil = maxf(0.0,recoil-dt)
	missed_repeat = maxf(0.0,missed_repeat-dt)
	regen_delay = maxf(0.0,regen_delay-dt)
	brace_kick = maxf(0.0,brace_kick-5.2*dt)
	if regen_delay <= 0.0 and broken <= 0.0:
		restore((32.0 if held else 13.0) * fight.duel.recovery(fight.hp / fight.max_hp) * dt)
	var pressing := Input.is_action_pressed("parry")
	var new_press := pressing and not was_pressed
	var released_now := not pressing and Input.is_action_just_released("parry")
	var frame := Engine.get_physics_frames()
	var tapped := released_now and not was_pressed and frame != last_release_frame and Input.is_action_just_pressed("parry")
	if released_now: last_release_frame = frame
	was_pressed = pressing
	if elapsed >= 0.0:
		elapsed += dt
		if success:
			if phase() >= 1.0:
				success = false
				lower()
		else:
			held = pressing
			if elapsed > WINDOW * window_scale:
				fresh = false
				target = null
			if not held and not fresh:
				lower()
	if new_press or tapped:
		if elapsed >= 0.0 and not success:
			lower()
		begin(fight)
	elif pressing and elapsed < 0.0:
		begin(fight,false)
	sync(fight)

func sync(fight) -> void:
	fight.hero.set_meta("parry_phase",phase())
	fight.hero.set_meta("parry_success",success)
	fight.hero.set_meta("guard_break_phase",1.0-broken/BREAK_TIME if broken>0.0 else -1.0)
	var w := 0.0
	if success:
		w = 1.0-smoothstep(0.13,0.51,phase())
		var peel := smoothstep(0.08,0.39,phase())
		fight.hero.set_meta("blade_site",contact_point+(fight.hero.global_basis.x*contact_hand*0.21+Vector3.UP*0.092)*peel)
		fight.hero.set_meta("blade_side",contact_hand)
	elif elapsed>=0.0 and target!=null and is_instance_valid(target.body):
		w = smoothstep(0.0,0.077,elapsed)*0.84
		var side := 1.0 if target.kind==4 or target.beat_index%2==0 else -1.0
		fight.hero.set_meta("blade_site",Bind.site(fight.hero,side))
		fight.hero.set_meta("blade_side",side)
	fight.hero.set_meta("blade_weight",w)
