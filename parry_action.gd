extends RefCounted

const Bind = preload("res://blade_bind.gd")
const EnemyMoves = preload("res://enemy_moves.gd")
const WINDOW := EnemyMoves.RED_WINDOW
const CAPACITY := 100.0
const COSTS := {"light":8.0,"heavy":16.0,"jump":10.0,"dive":11.0,"dodge":20.0,"q":16.0,"e":17.0,"r":0.0}
const REARM := 0.48
const BREAK_TIME := 0.72
const RIPOSTE_SECONDS := 0.44
const HIT_PHASE := 0.49

var stamina := CAPACITY
var alert := 0.0
var regen_delay := 0.0
var broken := 0.0
var was_pressed := false
var last_release_frame := -1
var held := false
var fresh := false
var brace_kick := 0.0
var elapsed := -1.0
var cooldown := 0.0
var freeze := 0.0
var success := false
var struck := false
var riposte_damage := 0.0
var target
var count := 0
var blocks := 0
var contact_point := Vector3.ZERO
var contact_hand := 1.0
var bound_hero: Node3D

func reset() -> void:
	stamina = CAPACITY
	alert = 0.0
	regen_delay = 0.0
	broken = 0.0
	brace_kick = 0.0
	held = false
	fresh = false
	elapsed = -1.0
	cooldown = 0.0
	freeze = 0.0
	success = false
	struck = false
	target = null
	count = 0
	blocks = 0
	last_release_frame = -1
	was_pressed = InputMap.has_action("parry") and Input.is_action_pressed("parry")
	bound_hero = null

func busy() -> bool:
	return elapsed >= 0.0 or broken > 0.0

func state_name() -> String:
	if broken > 0.0: return "broken"
	if success: return "riposte"
	if elapsed < 0.0: return ""
	return "open" if fresh and elapsed <= WINDOW else "hold"

func pay(fight, action: String, power := 0.0) -> bool:
	if fight.mode != "boss_rush": return true
	if broken > 0.0: return false
	var cost := float(COSTS[action])
	if action == "heavy":
		cost += 8.0 * clampf(power,0.0,1.0)
	if stamina < cost:
		if alert <= 0.0:
			fight.feedback.emit("exhausted",0.45)
		alert = 0.30
		return false
	if cost > 0.0:
		stamina -= cost
		regen_delay = 0.72
	return true

func restore(amount: float) -> void:
	stamina = minf(CAPACITY,stamina + amount)

func can_roll() -> bool:
	return broken <= 0.0 and not success

func lower() -> void:
	elapsed = -1.0
	fresh = false
	held = false
	target = null

func phase() -> float:
	if elapsed < 0.0: return -1.0
	if success: return clampf(elapsed / RIPOSTE_SECONDS,0.0,1.0)
	# Settle into the braced midpoint of the guard clip until the button releases.
	return minf(0.50,elapsed * 2.3) + 0.13 * brace_kick

func begin(fight, just_pressed := true) -> bool:
	if fight.mode != "boss_rush" or not fight.running or broken > 0.0 or success or fight.grace_time > 0.0:
		return false
	if fight.evade.busy() or fight.skill_id != "":
		return false
	fight.cancel_charge()
	if fight.field_busy(): return false
	held = true
	if elapsed >= 0.0:
		return false
	fresh = just_pressed and cooldown <= 0.0
	elapsed = 0.0 if fresh else WINDOW + 0.01
	struck = false
	target = null
	if fresh:
		cooldown = REARM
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
	if broken > 0.0 or success or not held: return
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
	var cost := clampf(damage * (1.00 if red else 0.75) + (10.0 if red else 5.0),13.0,42.0)
	regen_delay = 0.90
	if stamina < cost:
		stamina = 0.0
		lower()
		alert = BREAK_TIME
		broken = BREAK_TIME
		fight.feedback.emit("guard_break",1.0)
		sync(fight)
		return false
	stamina -= cost
	blocks += 1
	brace_kick = 1.0
	fight.feedback.emit("block",0.70 if red else 0.52)
	if red:
		fight._take_damage(damage * 0.15, false, mob.body.position-fight.hero.position)
	return true

func contact(fight, mob, at: Vector3) -> bool:
	if fight.mode != "boss_rush" or not fight.running or mob == null or not fresh or elapsed < 0.0 or elapsed > WINDOW or success:
		return false
	if mob.move.is_empty() or mob.beat_index>=mob.move.beats.size():
		return false
	var beat: Array = mob.move.beats[mob.beat_index]
	if beat[EnemyMoves.GUARD]!=EnemyMoves.Guard.RED or Bind.Edge.grip(mob.body,mob.beat_index)==null:
		return false
	var incoming: Vector3 = fight.hero.position.direction_to(mob.body.position)
	if incoming.length_squared() > 0.01 and fight.hero.global_basis.z.dot(incoming) < 0.25:
		return false
	target = mob
	var motion: Dictionary = mob.move
	var index: int = mob.beat_index
	var side := 1.0 if index%2==0 or mob.kind==4 else -1.0
	var drive: Vector3 = mob.body.global_position-fight.hero.global_position
	if drive.length_squared()>0.0001:
		fight.hero.rotation.y=atan2(drive.x,drive.z)
	var destination := Bind.site(fight.hero,side)
	# Near the outside of the arc the forward ferrule can catch the blade higher.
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
	success = true
	fresh = false
	restore(16.0)
	elapsed = 0.0
	count += 1
	freeze = 0.10
	cooldown = RIPOSTE_SECONDS+0.025
	fight.invuln = maxf(fight.invuln,0.32)
	# A catch deflects this blade. The enemy keeps its authored follow-through.
	riposte_damage = 14.0 if index == motion.beats.size()-1 else 7.0
	fight._gain_pressure(12.0)
	sync(fight)
	Bind.body_pose(fight.hero)
	fight.clashed.emit(contact_point,(fight.hero.position-at).normalized())
	fight.feedback.emit("parry",1.0)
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
	broken = maxf(0.0,broken-dt)
	regen_delay = maxf(0.0,regen_delay-dt)
	alert = maxf(0.0,alert-dt)
	brace_kick = maxf(0.0,brace_kick-5.2*dt)
	if regen_delay <= 0.0 and broken <= 0.0:
		restore((7.0 if held else 24.0)*dt)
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
			if not struck and phase() >= HIT_PHASE:
				struck = true
				if target != null and is_instance_valid(target.body) and target.hp > 0.0:
					var delta: Vector3 = target.body.position-fight.hero.position
					if delta.length() <= 5.0 + target.size:
						fight._hit(target,riposte_damage,delta.normalized()*1.2,false)
			if phase() >= 1.0:
				success = false
				lower()
		else:
			held = pressing
			if elapsed > WINDOW:
				fresh = false
				target = null
			if not held and not fresh:
				lower()
	if new_press or tapped:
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
