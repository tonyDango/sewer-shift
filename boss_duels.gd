extends RefCounted

const M = preload("res://enemy_moves.gd")
const Pose = preload("res://duel_poses.gd")
const Visual = preload("res://enemy_visual.gd")
const Regalia = preload("res://late_boss_models.gd")
const Patterns = preload("res://duel_patterns.gd")
const ROSTER = Patterns.ROSTER
const R = M.Guard.RED
const B = M.Guard.EVADE
const RESPITE := 2.2
const TRANSITION := 1.4
const FOLLOW_THROUGH := 0.12
const GUARD_REACTION := 0.20
const DEFLECT_REACTION := 0.26

var index := -1
var cleared := 0
var break_left := 0.0
var reward_pending := false
var phase := 1
var transition_left := 0.0
var phase_casts := 0
var guarded_for := 0.0
var last_id := ""
var planned: Dictionary = {}
var countered := 0
var last_counter := -1
var locked_beat := -1
var guard_left := 0.0
var guard_perfect := false

func reset() -> void:
	index = -1
	cleared = 0
	break_left = 0.0
	reward_pending = false
	_reset_opponent()

func _reset_opponent() -> void:
	phase = 1
	phase_casts = 0
	transition_left = 0.0
	guarded_for = 0.0
	last_id = ""
	planned = {}
	countered = 0
	last_counter = -1
	locked_beat = -1
	guard_left = 0.0
	guard_perfect = false

func summon(fight) -> void:
	index += 1
	_reset_opponent()
	var spec: Dictionary = ROSTER[index]
	var player: Vector3 = fight.hero.position
	var place: Vector3 = fight._bound(player+fight._view_direction()*7.0,fight.LIMIT-1.5)
	if place.distance_squared_to(player)<25.0:
		place = player.move_toward(Vector3.ZERO,7.0)
	var mob = fight._spawn_at(spec.kind,place)
	mob.life = spec.hp
	mob.hp = mob.life
	fight.duel.setup(mob,index)
	mob.speed = spec.speed
	mob.size *= float(spec.scale)
	mob.timer = 0.55
	mob.body.name = "DuelBoss%d" % (index+1)
	mob.body.set_meta("boss_duel",true)
	if spec.has("outfit"):
		Regalia.fit(mob.body,spec.outfit)
	mob.body.set_meta("size",float(mob.body.get_meta("size"))*float(spec.scale))
	mob.body.rotation.y = atan2(player.x-place.x,player.z-place.z)
	fight.EnemyVisual.neutral(mob.body)
	fight.feedback.emit("boss",1.0)

# Choose at a decision boundary. Once a tell begins its contacts and deadlines are immutable.
func _select(distance: float) -> Dictionary:
	var spec: Dictionary = ROSTER[index]
	var deck: Array = spec.deck
	if phase_casts == 0:
		return spec.fury if phase == 2 else deck[0]
	if spec.has("encore"):
		if phase == 2 and phase_casts % 6 == 3: return spec.encore
		if phase == 2 and phase_casts % 6 == 0: return spec.fury
		if distance > float(spec.far) and last_id != deck[2].id: return deck[2]
		if guarded_for >= 0.62 and last_id != deck[3].id: return deck[3]
		var ring: Array = spec.cadence
		var slot: int = ring[(phase_casts-1) % ring.size()]
		return deck[ring[phase_casts % ring.size()]] if deck[slot].id == last_id else deck[slot]
	if phase == 2 and phase_casts % 4 == 0:
		return spec.fury
	if distance > [4.25, 4.85, 4.45, 5.25][index]:
		return deck[2] if last_id != deck[2].id else deck[0]
	if guarded_for >= 0.62 and last_id != deck[3].id:
		return deck[3]
	# Each close-range repertoire has a distinct cadence and periodically revisits its lesson.
	var cadence: Array = [[1, 3, 2, 0], [1, 2, 3, 0], [1, 0, 3, 2], [1, 3, 2, 0]][index]
	var slot: int = cadence[(phase_casts-1) % cadence.size()]
	if deck[slot].id == last_id:
		slot = cadence[phase_casts % cadence.size()]
	return deck[slot]

func ready(mob, distance: float) -> bool:
	if mob.timer > 0.0 or transition_left > 0.0: return false
	if planned.is_empty():
		planned = _select(distance)
	return distance <= float(planned.start_range)

func commit(distance: float) -> Dictionary:
	var chosen: Dictionary = _select(distance) if planned.is_empty() else planned
	last_id = str(chosen.id)
	phase_casts += 1
	planned = {}
	locked_beat = -1
	countered = 0
	last_counter = -1
	return chosen

func observe(fight, mob, dt: float) -> bool:
	guarded_for = guarded_for + dt if fight.guard.held else 0.0
	if guard_left > 0.0:
		guard_left = maxf(0.0,guard_left-dt)
		mob.body.set_meta("duel_brace",1.0-smoothstep(0.24,1.0,_guard_progress()))
		if mob.move.is_empty() and mob.stun<=0.0 and transition_left<=0.0:
			if guard_left>0.0:
				Pose.guard_reaction(mob.body, _guard_progress(), guard_perfect)
				return true
			Visual.neutral(mob.body)
	if phase == 1 and mob.hp <= mob.life * 0.5 and mob.move.is_empty() and mob.stun <= 0.0:
		phase = 2
		phase_casts = 0
		planned = {}
		transition_left = TRANSITION
	if transition_left <= 0.0: return false
	transition_left = maxf(0.0, transition_left - dt)
	fight.EnemyVisual.duel_stance(mob.body, 1.0 - transition_left / TRANSITION)
	if transition_left <= 0.0:
		mob.timer = 0.12
		mob.body.set_meta("deathblow_rise",false)
		fight.EnemyVisual.neutral(mob.body)
	return true

func _guard_progress() -> float:
	var duration := DEFLECT_REACTION if guard_perfect else GUARD_REACTION
	return clampf(1.0-guard_left/duration,0.0,1.0)

# Defense changes the blade carriage but never rewinds a committed strike.
func react_guard(mob, perfect: bool) -> void:
	if mob.kind not in [4,5]: return
	guard_perfect = perfect
	guard_left = DEFLECT_REACTION if perfect else GUARD_REACTION
	mob.body.set_meta("duel_brace",1.0)
	mob.body.set_meta("duel_brace_perfect",perfect)
	if mob.move.is_empty():
		Pose.guard_reaction(mob.body,0.0,perfect)
		if perfect:
			mob.timer = minf(mob.timer,DEFLECT_REACTION+0.07)
			planned = {}
	else:
		Pose.parrying_hand(mob.body,mob.beat_index,1.0,perfect)

func pose_broken(mob, progress: float) -> void:
	guard_left = 0.0
	mob.body.set_meta("duel_brace",0.0)
	planned = {}
	Pose.broken(mob.body,clampf(progress,0.0,1.0))

func pose_execution(mob, progress: float) -> void:
	Pose.executed(mob.body,clampf(progress,0.0,1.0))

func execution_site(mob) -> Vector3:
	return Pose.execution_site(mob.body)

func next_life(mob) -> void:
	_reset_opponent()
	phase = 2
	transition_left = TRANSITION
	mob.body.set_meta("counter_ready",false)
	mob.body.set_meta("duel_brace",0.0)
	mob.body.set_meta("deathblow_rise",true)
	Pose.executed(mob.body,1.0)

func approach(mob, direction: Vector3, distance: float) -> Vector3:
	if mob.timer <= 0.0 or distance > 5.2:
		return direction
	var tangent := Vector3(-direction.z, 0.0, direction.x)
	var side := -1.0 if phase_casts % 2 == 0 else 1.0
	match index:
		0: return tangent * side * 0.65 + direction * (0.18 if distance > 2.0 else -0.18)
		1: return direction * (0.23 if distance > 3.4 else -0.34)
		4: return tangent * side * 0.86 + direction * (0.20 if distance > 2.7 else -0.30)
		5: return direction * (0.30 if distance > 3.5 else -0.13)
		6: return tangent * side * 0.54 + direction * (0.67 if distance > 3.0 else -0.48)
		2: return -direction * 0.47 if distance < 3.1 else tangent * side * 0.28
		_: return direction * (0.44 if distance > 2.8 else -0.21) + tangent * side * 0.22

func lock_step(fight, mob) -> void:
	var beat: Array = mob.move.beats[mob.beat_index]
	var pose: String = mob.move.poses[mob.beat_index]
	locked_beat = mob.beat_index
	mob.origin = mob.body.position
	mob.target = fight.hero.position
	var distance: float = mob.origin.distance_to(mob.target)
	if distance > 0.005:
		mob.attack_dir = mob.origin.direction_to(mob.target)
	mob.body.rotation.y = atan2(mob.attack_dir.x, mob.attack_dir.z)
	var travel := 0.0
	if beat[M.GUARD] == R:
		# Keep the actual blade's reach aligned with the defender's plunger.
		travel = clampf(distance - (1.58 if mob.kind == 5 else 2.30), -2.30, 4.8)
	elif pose == "vault":
		travel = minf(distance, 7.5)
	elif pose == "dash" or pose == "bore":
		travel = minf(distance + 0.64, 8.8)
	elif pose == "lunge" or pose == "snap":
		travel = clampf(distance - 1.30, 0.0, 1.65)
	mob.landing = fight._bound(mob.origin + mob.attack_dir * travel, fight.LIMIT-mob.size*0.48)

# A planted cut can check its step when the opponent closes into the blade.
# Its facing and lateral aim are still committed: sidestepping beats the cut.
func _check_blade_step(mob, player: Vector3) -> void:
	var reach := 1.58 if mob.kind == 5 else 2.30
	var travel: float = (mob.landing-mob.origin).dot(mob.attack_dir)
	if travel <= 0.0: return
	var toward: Vector3 = player-mob.origin
	var along: float = toward.dot(mob.attack_dir)
	var side_squared: float = maxf(0.0,toward.length_squared()-along*along)
	if along < 0.0 or side_squared >= reach*reach: return
	var room := maxf(0.0,along-sqrt(reach*reach-side_squared))
	if room < travel:
		mob.landing = mob.origin+mob.attack_dir*room

func advance_step(fight, mob) -> void:
	if mob.beat_index >= mob.move.beats.size(): return
	var i: int = mob.beat_index
	var previous := float(mob.move.beats[i-1][M.AT]) if i > 0 else 0.0
	var local: float = mob.attack_elapsed - previous
	var beat: Array = mob.move.beats[i]
	var impact := float(beat[M.AT])-previous
	# Finish the previous stroke, then plant and mark the new target once.
	if locked_beat != i:
		var window := M.RED_WINDOW if beat[M.GUARD]==R else M.BLUE_WINDOW
		var plant_at := clampf(impact-window-0.022,0.018,FOLLOW_THROUGH)
		if local < plant_at: return
		lock_step(fight, mob)
		fight._show_enemy_beat(mob)
	if beat[M.GUARD] == R:
		_check_blade_step(mob,fight.hero.position)
	var start := 0.32 if mob.move.poses[i] == "vault" else 0.60
	mob.body.position = mob.origin.lerp(mob.landing, smoothstep(start, 1.0, clampf(local / impact, 0.0, 1.0)))

func defended(mob) -> void:
	if mob.beat_index != last_counter:
		last_counter = mob.beat_index
		countered += 1

func opening(mob) -> float:
	if mob.move.is_empty() or mob.beat_index < mob.move.beats.size(): return 0.0
	return maxf(0.0, float(mob.move.beats[-1][M.AT]) + float(mob.move.rest) - mob.attack_elapsed)

func clean_chain(mob) -> bool:
	if mob.move.is_empty(): return false
	var required := 0
	for beat: Array in mob.move.beats:
		if beat[M.GUARD] == R or beat[M.GUARD] == B:
			required += 1
	return required > 0 and countered == required

func punish_scale(mob) -> float:
	if opening(mob) <= 0.0: return 1.0
	return 1.50 if clean_chain(mob) else 1.25

static func pattern(move: Dictionary) -> Array[String]:
	var colors: Array[String] = []
	for beat: Array in move.beats:
		colors.append("red" if beat[M.GUARD] == R else ("blue" if beat[M.GUARD] == B else "plain"))
	return colors

static func catalog(slot: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if slot < 0 or slot >= ROSTER.size(): return entries
	var spec: Dictionary = ROSTER[slot]
	var all_moves: Array = spec.deck + [spec.fury]
	if spec.has("encore"):
		all_moves.append(spec.encore)
	for move: Dictionary in all_moves:
		entries.append({"id":move.id, "name":move.name, "tell":move.tell, "pattern":pattern(move),
			"phase":1 if spec.deck.has(move) else 2, "rest":move.rest})
	return entries

func cleared_boss(fight) -> void:
	cleared += 1
	break_left = 0.92 if cleared == ROSTER.size() else RESPITE
	if cleared == ROSTER.size():
		return
	reward_pending = true
	fight.hp = minf(fight.max_hp,fight.hp+24.0)
	fight._gain_pressure(18.0)

func tick(fight,dt: float) -> void:
	if not fight.mobs.is_empty() or fight.xp>=fight.xp_next:
		return
	break_left = maxf(0.0,break_left-dt)
	if reward_pending and break_left <= RESPITE-0.76:
		reward_pending = false
		fight.xp = fight.xp_next
		return
	if break_left > 0.0: return
	if cleared == ROSTER.size():
		fight._end(true)
		return
	summon(fight)

func current_tell(fight) -> Dictionary:
	if index < 0 or fight.mobs.is_empty(): return {}
	var mob = fight.mobs[0]
	if mob.hp<=0.0 or mob.move.is_empty() or mob.beat_index>=mob.move.beats.size(): return {}
	var beat: Array = mob.move.beats[mob.beat_index]
	var guard := int(beat[M.GUARD])
	if guard!=R and guard!=B: return {}
	var window := M.RED_WINDOW if guard==R else M.BLUE_WINDOW
	var left := float(beat[M.AT])-float(mob.attack_elapsed)
	if left<=0.0 or left>window: return {}
	return {"mob":mob,"name":str(mob.move.name),"cue":"red" if guard==R else "blue",
		"remaining":left,"window":window,"direction":fight.hero.position.direction_to(mob.body.position)}

func describe(fight) -> Dictionary:
	var spec: Dictionary = ROSTER[maxi(0,index)]
	var data := {"boss_index":index+1, "boss_total":ROSTER.size(), "boss_name":spec.name, "boss_cleared":cleared,
		"boss_rest":break_left, "boss_move":"", "boss_move_id":"", "boss_cue":"", "boss_enraged":phase == 2,
		"boss_hp":0.0, "boss_max":0.0, "boss_pattern":[], "boss_beat":0, "boss_tell":"",
		"boss_state":"approach", "boss_opening":0.0, "boss_clean":false, "boss_phase":phase,
		"boss_phase_name":spec.phases[phase-1], "wave":"决斗 %d / %d   ·   %s" % [index+1, ROSTER.size(), spec.name]}
	if fight.mobs.is_empty(): return data
	var mob = fight.mobs[0]
	data.boss_hp = maxf(0.0,mob.hp)
	data.boss_max = mob.life
	if transition_left > 0:
		data.boss_state = "phase"
	elif not mob.move.is_empty():
		data.boss_move = mob.move.name
		data.boss_move_id = mob.move.id
		data.boss_tell = mob.move.tell
		data.boss_pattern = pattern(mob.move)
		data.boss_beat = mob.beat_index
		data.boss_opening = opening(mob)
		data.boss_clean = data.boss_opening > 0.0 and clean_chain(mob)
		if mob.beat_index == mob.move.beats.size():
			data.boss_state = "opening"
		elif mob.beat_index == 0:
			data.boss_state = "stance"
		else:
			data.boss_state = "combo"
	data.boss_cue = current_tell(fight).get("cue","")
	return data
