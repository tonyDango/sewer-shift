extends RefCounted

const Builds = preload("res://water_builds.gd")
const Rig = preload("res://water_rig.gd")
const Effects = preload("res://water_fx.gd")
const MAGAZINE := 24
const RELOAD_TIME := 1.48
const SHOT_PERIOD := 0.128
const LASER_DURATION := 6.0
const DASH_DURATION := 0.37
const DASH_TRAVEL := 5.4
const BASE_RANGE := 30.0

var rig := Rig.new()
var patterns := preload("res://nozzle_combat.gd").new()
var nozzle := ""
var fx: Node3D
var ammo := MAGAZINE
var capacity := MAGAZINE
var shots_fired := 0
var reload_elapsed := -1.0
var reload_length := RELOAD_TIME
var aim_origin := Vector3.ZERO
var aim_direction := Vector3.FORWARD
var aiming := false
var ads := 0.0
var laser_time := 0.0
var laser_tick := 0.0
var hit_flash := 0.0
var kill_flash := 0.0
var recoil := 0.0
var cooldown := 0.0
var buffered := 0.0
var press_armed := true
var dash_elapsed := -1.0
var dash_origin := Vector3.ZERO
var dash_direction := Vector3.FORWARD
var control_pose := 0.0
var dash_spray := 0.0
var fan_charges := 0
var fan_time := 0.0
var dash_touched := {}
var arc_cd := 0.0
var marked_count := 0
var mark_scan := 0.0
var route_snapshot := []
var primary_route := ""
var active_build := {}

func start(fight) -> void:
	fan_charges = 0
	fan_time = 0.0
	dash_touched.clear()
	arc_cd = 0.0
	marked_count = 0
	mark_scan = 0.0
	refresh_build(fight)
	ammo = MAGAZINE
	capacity = MAGAZINE
	shots_fired = 0
	reload_elapsed = -1.0
	aiming = false
	ads = 0.0
	laser_time = 0.0
	laser_tick = 0.0
	hit_flash = 0.0
	kill_flash = 0.0
	recoil = 0.0
	cooldown = 0.0
	buffered = 0.0
	dash_elapsed = -1.0
	control_pose = 0.0
	dash_spray = 0.0
	press_armed = not Input.is_action_pressed("fire")
	aim_origin = fight.hero.position+Vector3.UP*1.75
	aim_direction = fight._view_direction()
	rig.mount(fight.hero)
	fx = Effects.new()
	fx.name = "WaterEffects"
	fight.arena_content.add_child(fx)
	patterns.mount(fx)
	rig.set_nozzle(nozzle)

func suspend() -> void:
	buffered = 0
	aiming = false
	press_armed = not Input.is_action_pressed("fire")
	if is_instance_valid(fx):
		fx.suspend_audio()

func stop() -> void:
	suspend()
	laser_time = 0.0
	dash_touched.clear()
	active_build.clear()
	route_snapshot.clear()
	primary_route = ""
	if is_instance_valid(fx):
		fx.queue_free()
	fx = null
	rig = Rig.new()

func refresh_build(fight) -> void:
	active_build = fight.stacks.duplicate()
	nozzle = Builds.nozzle(active_build)
	if is_instance_valid(rig.gun): rig.set_nozzle(nozzle)
	route_snapshot = Builds.routes(active_build)
	var leader := Builds.primary(active_build)
	primary_route = "" if leader.is_empty() else str(Builds.ROUTE_DATA[leader][0])

func grant(fight, id: String) -> void:
	match id:
		"tank":
			capacity = MAGAZINE + 4 * fight._rank("tank")
			ammo = mini(capacity, ammo + 4)
		"supply_med":
			fight.hp = minf(fight.max_hp, fight.hp + fight.max_hp * 0.55)
			fight.shield = true
		"supply_charge":
			fight.ult = minf(100.0, fight.ult + 40.0)
			ammo = capacity
			reload_elapsed = -1.0
		"supply_flush":
			fight.q_cd = 0.0
			fight.e_cd = 0.0
			fight.hp = minf(fight.max_hp, fight.hp + 20.0)
	refresh_build(fight)

func skill_names() -> Array:
	var q := "水压突进"
	var e := "凝流弹"
	var x := "超压光束"
	match nozzle:
		"bore":
			if active_build.has("bore_q"): q="回身穿井"
			if active_build.has("bore_e"): e="卷扬水索"
			if active_build.has("bore_master"): x="长虹总管"
		"ember":
			if active_build.has("ember_q"): q="火犁水遁"
			if active_build.has("ember_e"): e="负压燃烧"
			if active_build.has("ember_master"): x="熔炉泄洪"
		"frost":
			if active_build.has("frost_q"): q="冰轮换位"
			if active_build.has("frost_e"): e="骤冷凝弹"
			if active_build.has("frost_master"): x="极夜排枪"
	if q=="水压突进" and active_build.has("ram_master"): q="破堤冲锋"
	if e=="凝流弹" and active_build.has("foam_core"): e="凝网脉冲"
	return [q,e,x]

func _status() -> String:
	var states: Array[String] = []
	if fan_charges > 0:
		states.append("扇射 %d 发 · %.1f 秒" % [fan_charges, fan_time])
	if active_build.has("bore_pulse"):
		var until_pulse := 4 - shots_fired % 4
		states.append("下发增压" if until_pulse == 1 else "增压倒数 %d" % until_pulse)
	if active_build.has("foam_core") and marked_count > 0:
		states.append("凝网 %d 体" % marked_count)
	return "  /  ".join(states)

func snapshot() -> Dictionary:
	var skills := skill_names()
	return {"ammo":ammo,"capacity":capacity,"reload_progress":reload_progress(),"aiming":aiming,
		"laser_time":laser_time,"laser_duration":LASER_DURATION,"water_hit":hit_flash,"water_kill":kill_flash,"water_shots":shots_fired,
		"water_nozzle":nozzle,"water_focus":patterns.focus,
		"water_skill_q":skills[0],"water_skill_e":skills[1],"water_skill_x":skills[2],
		"water_routes":route_snapshot,"water_status":_status(),"water_primary":primary_route}

func reload_progress() -> float:
	return clampf(reload_elapsed/reload_length,0.0,1.0) if reload_elapsed>=0.0 else -1.0

func set_ray(origin: Vector3,direction: Vector3) -> void:
	if direction.is_finite() and direction.length_squared()>0.01:
		aim_origin = origin
		aim_direction = direction.normalized()

func hit_distance(mob, origin: Vector3, direction: Vector3, padding := 0.03) -> float:
	return preload("res://survival_target.gd").hit_distance(mob.body,origin,direction,padding)

func ray_length(origin: Vector3, direction: Vector3, max_range: float) -> float:
	var distance := max_range
	if direction.y < -0.0001:
		distance = minf(distance,maxf(0.04,(0.055-origin.y)/direction.y))
	elif direction.y > 0.0001:
		distance = minf(distance,maxf(0.04,(10.18-origin.y)/direction.y))
	var flat := Vector2(direction.x,direction.z)
	var start := Vector2(origin.x,origin.z)
	var a := flat.length_squared()
	if a>0.0001:
		var b := start.dot(flat)
		var disc := b*b-a*(start.length_squared()-24.0*24.0)
		if disc>0:
			distance = minf(distance,maxf(0.04,(-b+sqrt(disc))/a))
	return distance

func trace(fight,origin: Vector3,direction: Vector3,max_range: float,padding := 0.03) -> Dictionary:
	var nearest := ray_length(origin,direction,max_range)
	var victim = null
	for mob in fight.mobs:
		if mob.hp<=0.0:
			continue
		var contact := hit_distance(mob,origin,direction,padding)
		if contact<nearest:
			nearest = contact
			victim = mob
	return {"mob":victim,"end":origin+direction*nearest}

func reload(fight) -> bool:
	if not fight.running or ammo>=capacity or reload_elapsed>=0.0 or laser_time>0.0:
		return false
	reload_elapsed = 0.0
	reload_length = RELOAD_TIME/(1.0+0.13*fight._rank("filter"))
	buffered = 0.0
	aiming = false
	fx.sound("reload")
	return true

func _sight(fight) -> Dictionary:
	var reach := BASE_RANGE+2.5*float(fight._rank("nozzle"))
	var sight := trace(fight,aim_origin,aim_direction,reach)
	var muzzle: Vector3 = rig.muzzle()
	# Near-cover reticle convergence: a target beside or behind the nozzle
	# should not turn the jet back into the player's shoulder.
	var heading := muzzle.direction_to(sight.end)
	if heading.dot(aim_direction)<0.18:
		heading = aim_direction
	return {"origin":muzzle,"direction":heading,"range":reach}

func _confirm_hit(lethal: bool, sustained := false) -> void:
	hit_flash = 0.16
	if lethal:
		kill_flash = 0.24
	fx.confirm_hit(lethal,sustained)

func _marked(fight, mob) -> bool:
	return float(mob.body.get_meta("foam_until", -1.0)) > fight.clock

func _mark(fight, mob, duration: float) -> void:
	var old: float = mob.body.get_meta("foam_until", -1.0)
	if old >= fight.clock + duration:
		return
	mob.body.set_meta("foam_until", fight.clock + duration)
	fx.show_mark(mob.body, mob.size, duration)
	mark_scan = 0.0

func _arc_chain(fight, source, charge: bool) -> bool:
	var hops := 3 if active_build.has("foam_master") else 1
	var damage := 10.0 if hops == 3 else 8.0
	var previous = source
	var visited := {source: true}
	var lethal := false
	for hop in hops:
		var nearby = null
		var nearest := 25.0001
		for mob in fight.mobs:
			if mob.hp <= 0.0 or visited.has(mob):
				continue
			var distance: float = previous.body.position.distance_squared_to(mob.body.position)
			if distance < nearest:
				nearby = mob
				nearest = distance
		if nearby == null:
			break
		var a: Vector3 = previous.body.position + Vector3.UP * previous.size
		var b: Vector3 = nearby.body.position + Vector3.UP * nearby.size
		fx.arc_link(a, b)
		patterns.arc_contact(self,fight,nearby)
		fight._hit(nearby, damage, Vector3.ZERO, charge)
		lethal = lethal or nearby.hp <= 0.0
		if active_build.has("foam_seed") and nearby.hp > 0.0:
			_mark(fight, nearby, 3.0)
		visited[nearby] = true
		previous = nearby
	if previous!=source:
		patterns.arc_finish(self,fight,previous,charge)
		patterns._feedback(self,"arc")
	return lethal

func _jet(fight, origin: Vector3, heading: Vector3, reach: float, damage: float,
		limit: int, falloff: float, hits: Dictionary, boosted := false, style := "water", charge := true) -> int:
	var length := ray_length(origin, heading, reach)
	var contacts := []
	for mob in fight.mobs:
		if mob.hp <= 0.0:
			continue
		var distance := hit_distance(mob, origin, heading, 0.15 if boosted else 0.03)
		if distance < length:
			contacts.append([distance, mob])
	contacts.sort_custom(func(a,b): return a[0] < b[0])
	var count := mini(limit, contacts.size())
	for i in count:
		var mob = contacts[i][1]
		var distance: float = contacts[i][0]
		var amount := damage if i == 0 else damage * falloff
		fight._hit(mob, amount*patterns.weak_multiplier(self,fight,mob), heading.slide(Vector3.UP)*0.78, charge)
		patterns.fallen(self,fight,mob)
		fx.body_splash(origin + heading * distance, -heading, mob.hp <= 0.0)
		hits[mob] = minf(hits.get(mob, INF), distance)
		if i + 1 == limit:
			length = distance
	var end := origin + heading * length
	match style:
		"rail": patterns.fx.line(origin,end,patterns.Visuals.RAIL,0.16 if boosted else 0.065,0.145)
		"ice": patterns.fx.needle(origin,end,boosted)
		_: fx.pulse(origin,end,boosted)
	if count == 0 and style=="water":
		fx.spray(end, -heading, 0.65, 4)
	return count

func fire(fight) -> bool:
	if not fight.running or cooldown>0.0 or reload_elapsed>=0.0 or laser_time>0.0 or dash_elapsed>=0.0 or fight.evade.busy() or fight.grace_time>0.0:
		return false
	if ammo<=0:
		reload(fight)
		return false
	var shot := _sight(fight)
	var origin: Vector3 = shot.origin
	var heading: Vector3 = shot.direction
	ammo -= 1
	shots_fired += 1
	var focused := aiming and patterns.focus>=0.999
	if focused: patterns.focus=0.0
	var hits := {}
	patterns.primary(self,fight,shot,hits,focused)
	if fan_charges>0:
		patterns.fan(self,fight,origin,heading,hits)
		fan_charges-=1
		if fan_charges==0: fan_time=0.0
	if active_build.has("foam_hook") and patterns.probe:
		patterns.probe=false
		for mob in hits:
			if mob.hp>0.0: _mark(fight,mob,4.5)
	if active_build.has("foam_redline") and shots_fired%6==0:
		for mob in fight.mobs:
			if mob.hp>0.0 and _marked(fight,mob):
				_arc_chain(fight,mob,true)
				break
	var marked = null
	var nearest := INF
	var defeated := false
	for mob in hits:
		defeated = defeated or mob.hp <= 0.0
		nearest = minf(nearest, hits[mob])
		if marked == null and active_build.has("foam_core") and _marked(fight, mob):
			marked = mob
	if nearest <= 6.5 and active_build.has("ram_piston"):
		fight.q_cd = maxf(0.0, fight.q_cd - 0.35)
	if marked != null:
		if active_build.has("foam_cool"):
			fight.e_cd = maxf(0.0, fight.e_cd - 0.5)
		var chain_kill := _arc_chain(fight, marked, true)
		defeated = defeated or chain_kill
	if not hits.is_empty():
		_confirm_hit(defeated)
	recoil = 1.0
	cooldown = 0.16 if nozzle=="ember" else (0.18 if nozzle=="frost" else SHOT_PERIOD)
	if ammo == 0:
		if active_build.has("ram_reserve") and patterns.reserve_timer<=0.0:
			fight.q_cd=0.0
			patterns.reserve_timer=8.0
		reload(fight)
	return true

func _ram_segment(fight, a: Vector3, b: Vector3) -> void:
	var ram := active_build.has("ram_master")
	var hot := active_build.has("ember_q")
	if (not ram and not hot and not active_build.has("frost_ram")) or a.distance_squared_to(b)<0.00001:
		return
	var contact := false
	var lethal := false
	for mob in fight.mobs:
		if mob.hp <= 0.0 or dash_touched.has(mob):
			continue
		if not ram and not hot and patterns.mark_until(mob,"ice_until")<=fight.clock:
			continue
		var point := Geometry3D.get_closest_point_to_segment(mob.body.position, a, b)
		if point.distance_squared_to(mob.body.position) > pow((2.2 if hot else 0.7) + mob.size * 0.6, 2):
			continue
		dash_touched[mob] = true
		patterns.dash_contact(self,fight,mob)
		if ram: fight._hit(mob,18.0,dash_direction*2.5,laser_time<=0.0)
		fx.body_splash(mob.body.position + Vector3.UP * mob.size, -dash_direction, mob.hp <= 0.0)
		contact = true
		lethal = lethal or mob.hp <= 0.0
	if contact:
		_confirm_hit(lethal)

func cast(fight,id: String) -> bool:
	if not fight.running or fight.evade.busy() or dash_elapsed>=0.0 or fight.grace_time>0.0:
		return false
	match id:
		"q":
			if fight.q_cd>0.0:
				return false
			var stick := Input.get_vector("move_left","move_right","move_up","move_down")
			var forward: Vector3 = fight._view_direction()
			var travel := forward.cross(Vector3.UP)*stick.x-forward*stick.y
			dash_direction = travel.normalized() if travel.length_squared()>0.02 else forward
			dash_origin = fight.hero.position
			dash_elapsed = 0.0
			dash_spray = 0.0
			fight.invuln = maxf(fight.invuln,0.24)
			fight.grace_time = maxf(fight.grace_time,DASH_DURATION)
			dash_touched.clear()
			if active_build.has("ram_core"):
				fan_charges = 3
				fan_time = 4.0
			if active_build.has("ram_tank"):
				reload_elapsed = -1.0
				ammo = mini(capacity, ammo + 6)
			fight.q_cd = 2.0 if laser_time>0 and active_build.has("ram_redline") else 10.0
			patterns.dash_start(self,fight)
			fx.sound("dash")
		"e":
			if fight.e_cd>0.0:
				return false
			var shot := _sight(fight)
			var contact := trace(fight,shot.origin,shot.direction,shot.range,0.12)
			fx.pulse(shot.origin,contact.end,true)
			fx.spray(contact.end,Vector3.UP,1.75,36)
			fx.sound("control")
			control_pose = 0.33
			recoil = 0.95
			fight.e_cd = 10.0
			var center: Vector3 = contact.end
			if active_build.has("ember_e"):
				patterns.fx.nova(center,3.7,patterns.Visuals.FLAME)
				patterns._feedback(self,"blast")
			elif active_build.has("frost_e"):
				patterns.fx.nova(center,3.7,patterns.Visuals.ICE)
				patterns._feedback(self,"shatter")
			var struck := false
			var defeated := false
			for mob in fight.mobs:
				if mob.hp<=0.0:
					continue
				var body_center: Vector3 = mob.body.position+Vector3.UP*float(mob.size)
				if body_center.distance_to(center)>3.4+float(mob.size):
					continue
				fight._hit(mob,9.0,Vector3.ZERO,laser_time<=0.0)
				if mob.hp>0.0:
					var duration := 1.25 if mob.kind==4 else 2.4
					fight.stagger(mob,duration)
					fx.bind_target(mob.body,mob.size,duration)
					if active_build.has("foam_core"):
						_mark(fight, mob, 4.5)
					patterns.control_hit(self,fight,mob,center)
				struck = true
				defeated = defeated or mob.hp<=0.0
			if struck:
				_confirm_hit(defeated)
		"r":
			if fight.ult<100.0 or laser_time>0.0:
				return false
			patterns.volley_timer=0.0
			if active_build.has("ram_redline"): fight.q_cd=minf(fight.q_cd,2.0)
			laser_time = LASER_DURATION
			laser_tick = 0.0
			reload_elapsed = -1.0
			buffered = 0.0
			fight.ult = 0.0
			fx.sound("overdrive")
		_:
			return false
	return true

func _beam(fight,dt: float) -> void:
	var shot := _sight(fight)
	var origin: Vector3 = shot.origin
	var heading: Vector3 = shot.direction
	var distance := ray_length(origin,heading,shot.range+6.0)
	var width := 0.73+0.085*float(fight._rank("nozzle"))
	var damage := 10.5
	if active_build.has("bore_master"):
		width *= 1.6
		damage *= 1.25
	var end := origin+heading*distance
	laser_tick-=dt
	var hits:={}
	var elemental:=patterns.ultimate(self,fight,shot,hits,dt)
	if not elemental: fx.beam_live(origin,end,width,fight.phase)
	if laser_tick<=0.0:
		laser_tick+=0.115 if elemental else 0.095
		if not elemental:
			for mob in fight.mobs:
				if mob.hp<=0.0: continue
				var contact:=hit_distance(mob,origin,heading,width*0.48)
				if contact>=distance: continue
				fight._hit(mob,damage,heading.slide(Vector3.UP)*0.65,false)
				fx.spray(origin+heading*contact,-heading,0.83,6)
				hits[mob]=contact
			fx.spray(end,-heading,1.4,9)
		var defeated:=false
		var source=null
		var nearest:=INF
		for mob in hits:
			defeated=defeated or mob.hp<=0.0
			if mob.hp>0 and active_build.has("foam_live"): _mark(fight,mob,2.0)
			if active_build.has("foam_master") and arc_cd<=0.0 and hits[mob]<nearest and _marked(fight,mob):
				source=mob
				nearest=hits[mob]
		if source!=null:
			arc_cd=0.4
			var chain_kill:=_arc_chain(fight,source,false)
			defeated=defeated or chain_kill
		if not hits.is_empty(): _confirm_hit(defeated,true)
	laser_time = maxf(0.0,laser_time-dt)
	if laser_time<=0.0:
		fx.stop_beam()
		if ammo==0:
			reload(fight)

func tick(fight, dt: float) -> void:
	var previous_capacity := capacity
	capacity = MAGAZINE+4*fight._rank("tank")
	if capacity>previous_capacity:
		ammo += capacity-previous_capacity
	arc_cd = maxf(0.0, arc_cd - dt)
	fan_time = maxf(0.0, fan_time - dt)
	if fan_time <= 0.0:
		fan_charges = 0
	if active_build.has("foam_core"):
		mark_scan -= dt
		if mark_scan <= 0.0:
			mark_scan = 0.15
			marked_count = 0
			for mob in fight.mobs:
				if mob.hp > 0.0 and _marked(fight, mob):
					marked_count += 1
	fx.tick(dt)
	patterns.tick(self,fight,dt)
	cooldown = maxf(0.0,cooldown-dt)
	hit_flash = maxf(0.0,hit_flash-dt)
	kill_flash = maxf(0.0,kill_flash-dt)
	recoil = move_toward(recoil,0.0,dt*9.0)
	control_pose = maxf(0.0,control_pose-dt)
	buffered = maxf(0.0,buffered-dt)
	if reload_elapsed>=0.0:
		var before := reload_progress()
		reload_elapsed += dt
		if before<0.76 and reload_progress()>=0.76:
			fx.sound("lock")
		if reload_elapsed>=reload_length:
			reload_elapsed = -1.0
			ammo = capacity
			patterns.probe=true
	if not Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire"):
		press_armed = true
	if Input.is_action_just_pressed("fire") and press_armed and reload_elapsed<0.0:
		buffered = 0.15
	if Input.is_action_just_pressed("reload"):
		reload(fight)
	if Input.is_action_just_pressed("shoot_ultimate"):
		cast(fight,"r")
	if Input.is_action_just_pressed("skill_q"):
		cast(fight,"q")
	if Input.is_action_just_pressed("skill_e"):
		cast(fight,"e")
	var dodge: bool = fight.evade.busy()
	aiming = Input.is_action_pressed("aim") and not dodge and reload_elapsed<0.0 and dash_elapsed<0.0
	ads = lerpf(ads,float(aiming),1-exp(-14.0*dt))
	patterns.acquire_focus(self,dt)
	var stick := Input.get_vector("move_left","move_right","move_up","move_down")
	var flat: Vector3 = fight._view_direction()
	var walk := flat.cross(Vector3.UP)*stick.x-flat*stick.y
	var dash_pose := 0.0
	if not dodge:
		if Input.is_action_just_pressed("jump") and fight.field.id=="" and dash_elapsed<0.0 and fight.grace_time<=0.0:
			fight.field.start_jump()
			fight.feedback.emit("jump",0.48)
		if fight.field.id=="jump":
			fight.field.elapsed += dt
			fight.field.grounded = fight.field.elapsed>=fight.field.FLIGHT
			if fight.field.phase()>=1.0:
				fight.field.id = ""
				fight.field.elapsed = 0.0
		if dash_elapsed>=0:
			dash_elapsed += dt
			var t := clampf(dash_elapsed/DASH_DURATION,0,1)
			dash_pose = sin(PI*t)
			var before_dash: Vector3 = fight.hero.position
			fight.hero.position = fight._bound(dash_origin+dash_direction*DASH_TRAVEL*(1.0-pow(1.0-t,2.0)),fight.LIMIT-0.5)
			_ram_segment(fight, before_dash, fight.hero.position)
			dash_spray -= dt
			if dash_spray<=0.0:
				dash_spray = 0.037
				fx.spray(fight.hero.position+Vector3.UP*0.20,-dash_direction,1.2,7)
				if active_build.has("ember_q"):
					patterns.fx.flare(fight.hero.position+Vector3.UP*0.65,-dash_direction,2.3,0.4,false)
			if t>=1.0:
				patterns.dash_end(self,fight)
				dash_elapsed = -1.0
				dash_touched.clear()
		else:
			var pace := (3.0 if aiming and not active_build.has("optic_breath") else 4.85)*(1.0+0.10*float(fight._rank("speed")))
			fight.hero.position = fight._bound(fight.hero.position+walk*pace*dt,fight.LIMIT-0.5)
		fight.facing = flat
		fight.hero.rotation.y = lerp_angle(fight.hero.rotation.y,atan2(flat.x,flat.z),1-exp(-25.0*dt))
		fight._sync_melee_pose()
		fight.Cast.animate_hero(fight.hero,fight.phase,stick.length(),0.0,1,false)
	var pitch := asin(clampf(aim_direction.y,-1.0,1.0))
	var kick := recoil+0.15*float(laser_time>0.0)*sin(fight.phase*49.0)
	rig.pose(fight.hero,pitch,ads,kick,reload_progress(),dash_pose,control_pose/0.33)
	rig.level(1.0 if laser_time>0.0 else float(ammo)/float(capacity))
	if laser_time>0.0:
		_beam(fight,dt)
	else:
		fight._gain_pressure(1.35*dt)
		if press_armed and (Input.is_action_pressed("fire") or buffered>0.0) and fire(fight):
			buffered = 0.0
