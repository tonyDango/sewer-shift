extends "res://element_skills.gd"

const Builds=preload("res://water_builds.gd")
const Rig=preload("res://water_rig.gd")
const Effects=preload("res://water_fx.gd")
const SPEC:=Builds.SHOTS
var rig:=Rig.new()
var ammo:=24
var capacity:=24
var shots_fired:=0
var cores:=preload("res://pump_cores.gd").new()
var contract:=preload("res://salvage_shift.gd").new()
var mistimed:=false
var branches:=preload("res://mod_reactions.gd").new()
var aiming:=false
var ads:=0.0
var focus:=0.0
var memory:=0.0
var cooldown:=0.0
var reload_elapsed:=-1.0
var reload_length:=1.48
const GOLD_WIDTH:=.14
var pump_rng:=RandomNumberGenerator.new()
var gold_zone:=Vector2.ZERO
var effective:=false
var reserve:=0
var xp_bank:=0
var stride_xp:=0
var mod_times:={}
var dash_elapsed:=-1.0
var dash_duration:=.28
var dash_from:=Vector3.ZERO
var dash_to:=Vector3.ZERO
var returning:=false
var anchor:={}
var landing:=Vector3.ZERO
var lock:=0.0
var pulse_next:=0.0
var recoil:=0.0
var block_inputs:=[]
var hint:=""
var preview_marker: MeshInstance3D
var preview_time:=0.0
var route_snapshot:=[]
var last_log_flush:=0.0
var salvage:=0
var med_salvage:=0
var prepared_focus:=false
var recoverable:=0.0
var complete_reloads:=0
var activations:=PackedFloat32Array()
var previous_input:=[]
var stick_epoch:=0

func start(fight) -> void:
	f=fight
	# Reload rolls are independent of enemy spawns and card draws.
	var slot:int=f.coop.roster[f.coop.local_id()].slot if f.linked() else 0
	pump_rng.seed=f.run_seed ^ (0x52454c44+slot*7919)
	nozzle=Builds.nozzle(f.stacks)
	if nozzle.is_empty(): nozzle="W"
	sphere.radius=.18
	capsule.radius=.30
	capsule.height=1.65
	aim_origin=f.hero.position+Vector3.UP*1.75
	aim_direction=f._view_direction()
	rig.mount(f.hero)
	rig.set_nozzle(nozzle)
	fx=Effects.new()
	f.arena_content.add_child(fx)
	viz=Visuals.new()
	fx.add_child(viz)
	route_snapshot=Builds.routes(f.stacks)
	if not f.practice:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://runs"))
		run_log=FileAccess.open("user://runs/%s-%s.jsonl"%[Time.get_unix_time_from_system(),f.run_seed],FileAccess.WRITE)
	log_event("start",{"ruleset_version":3,"seed":str(f.run_seed),"nozzle":nozzle})
	suspend()

func enter_map() -> void:
	cores.clear_stage()
	contract.reset()
	pools.clear()
	rounds.clear()
	echoes.clear()
	buoy.clear()
	anchor.clear()
	dash_victims.clear()
	dash_elapsed=-1.
	preview_marker=null
	branches.timers.clear()
	no_charge_until=f.clock
	fx=Effects.new()
	f.arena_content.add_child(fx)
	viz=Visuals.new()
	fx.add_child(viz)
	suspend()

func suspend() -> void:
	block_inputs=["fire","reload","special","skill_q","skill_e","shoot_ultimate","dodge"].filter(func(k): return Input.is_action_pressed(k))
	if is_instance_valid(fx): fx.suspend_audio()
	if run_log: run_log.flush()

func stop() -> void:
	contract.reset()
	works.stop()
	if is_instance_valid(fx): fx.queue_free()
	if run_log: run_log.close()
	run_log=null

func is_scoped() -> bool: return aiming

func muzzle() -> Vector3:
	var end:=rig.muzzle()
	var start:Vector3=f.hero.position+Vector3.UP*(1.64+f.jump_height())
	var obstruction:=solid(start,end)
	if obstruction.size(): return obstruction.position+(start-end).normalized()*.20
	return end

func grant(_fight,id: String) -> void:
	branches.equip(id)
	if id.ends_with("0") and Builds.route(id) in Builds.NOZZLES:
		nozzle=Builds.route(id)
		f.evade.echo.reset()
		rig.set_nozzle(nozzle)
		pump_hits=0
		notice("已装上"+Builds.NAMES[nozzle])
		ammo=capacity
		reload_elapsed=-1
		effective=false
		focus=0
	match id:
		"RA":
			capacity=24+int(Tuning.RA.extra)
			ammo=mini(ammo+int(Tuning.RA.extra),capacity)
		"H0":
			f.max_hp+=Tuning.H0.life
		"HA": f.shield=true
		"supply_med": f.hp=minf(f.max_hp,f.hp+Tuning.supply_med.hp)
		"supply_service":
			ammo=capacity
			reload_elapsed=-1
			effective=false
			charge(Tuning.supply_service.pressure,"整备")
		"supply_cool":
			f.q_cd=maxf(0,f.q_cd-Tuning.supply_cool.seconds)
			f.e_cd=maxf(0,f.e_cd-Tuning.supply_cool.seconds)
	var school:=Builds.route(id)
	if school in Builds.NOZZLES and Builds.element_x(f.stacks)=="" and Builds.mutation_points(f.stacks,school)>=Builds.MUTATION_COST:
		f.stacks[school+"X"]=1
		f.feedback.emit("ult_ready",1.)
	route_snapshot=Builds.routes(f.stacks)

func active(key: String) -> bool: return float(mod_times.get(key,-1))>f.clock

func pickup(value: int) -> void:
	cores.on_pickup(self,value)
	branches.pickup(self,value)
	log_event("pickup",{"xp":value,"level":f.level,"health":f.hp,"ammo":ammo})
	salvage+=value
	if salvage>=18:
		salvage%=18
		if has("GZ"):
			var launch:Vector3=f.hero.position+Vector3.UP*1.25
			for m in nearby(launch,12).slice(0,int(f.stacks.GZ)):
				viz.line(launch,center(m),Visuals.RAIL,.15,.2)
				damage(m,34,"回收鱼雷",root_id,"W")
	if has("G0"):
		med_salvage+=value
		f.hp=minf(f.max_hp,f.hp+floori(med_salvage/36.0)*7)
		med_salvage%=36
	collected+=value
	if collected>=6:
		var batches:=mini(3,collected/6)
		collected%=6
		f.q_cd=maxf(0,f.q_cd-.7*batches)
		charge(1.5*batches,"拾取")
		if active("recover") and recoverable>0:
			var heal:=minf(recoverable,4.0*batches if active("rescue_step") else 1.5*batches)
			f.hp=minf(f.max_hp,f.hp+heal)
			recoverable-=heal
		if active("rescue_step") and active("hurt") and not active("rescue_rest"):
			f.hp=minf(f.max_hp,f.hp+2)
			mod_times.rescue_rest=f.clock+6
			notice("冲出去捡经验，恢复生命")
	if has("GA"):
		xp_bank+=value
		var ask:=floori(xp_bank/float(Tuning.GA.xp))
		xp_bank%=int(Tuning.GA.xp)
		var add:=mini(ask,mini(capacity-ammo,floori(capacity*.25)-reserve)) if reload_elapsed<0 else 0
		ammo+=add
		reserve+=add
		if ask: log_event("refund",{"xp":value,"requested":ask,"granted":add,"budget_used":reserve})
	if has("GK") and not active("stride_cd"):
		stride_xp+=value
		if stride_xp>=int(Tuning.GK.xp):
			stride_xp=0
			mod_times.stride=f.clock+Tuning.GK.duration
			mod_times.stride_cd=f.clock+Tuning.GK.cooldown

func injury_details(direction: Vector3,source) -> Dictionary:
	var heading:Vector3=f._view_direction()
	var here:Vector3=f.hero.position
	var nearest:=INF
	for p in pools: nearest=minf(nearest,here.distance_to(p.at))
	var event:={"bearing":Vector2(direction.dot(heading.cross(Vector3.UP)),-direction.dot(heading)).angle(),"anchor_m":here.distance_to(anchor.at) if anchor.size() else -1.0,"pool_m":nearest if is_finite(nearest) else -1.0,"ads":aiming}
	if source!=null and is_instance_valid(source.body):
		event.target=source.body.get_meta("spawn_id",0)
		event.move=source.move.get("name","")
		event.occluded=not solid(center(source),here+Vector3.UP).is_empty()
		event.visible_warning=source.body.get_meta("seen_windup",0.0)
	return event

func hurt(amount: float,shielded: bool) -> void:
	if amount>0 or shielded: cores.on_hurt(self)
	interaction=f.clock
	if amount>0:
		recoverable=minf(f.max_hp*.18,recoverable+amount*.36)
		mod_times.recover=f.clock+5.0
		mod_times.hurt=f.clock+Tuning.HB.window
		branches.trigger(self,"hurt")
	if shielded:
		if has("HZ") and not active("armor_vent"):
			mod_times.armor_vent=f.clock+3
			var tier:=int(f.stacks.HZ)
			var origin:Vector3=f.hero.position+Vector3.UP
			viz.splash(origin,3+tier,Visuals.RAIL)
			for m in nearby(origin,3+tier).slice(0,2+tier):
				damage(m,40,"反冲护甲",root_id,"W")
		mod_times.shield=f.clock+Tuning.HA.cooldown
		if has("JF") and not active("apron"):
			mod_times.apron=f.clock+Tuning.JF.cooldown
			for m in nearby(f.hero.position+Vector3.UP,Tuning.JF.radius).slice(0,Tuning.JF.limit): heat(m,Tuning.JF.layers,"联动燃烧",root_id)

func perfect() -> void:
	cores.on_evade(self)
	branches.trigger(self,"evade")
	if has("V0"):
		var origin:Vector3=f.evade.origin+Vector3.UP
		if has("VB"): collect_along(origin,origin,8.)
		for m in nearby(origin,6. if has("VB") else 4.2):
			if has("VB"): pull(m,origin,2.8)
			damage(m,52,"掠影水锤",root_id,"W")
			if m.hp>0 and m.kind!=4: f.stagger(m,.7)
		viz.splash(origin,4.2,Visuals.RAIL)
		if has("VZ"):
			for target in nearby(origin,11.).slice(0,1+int(f.stacks.VZ)):
				viz.needle(origin,center(target),true)
				damage(target,44,"逆潮冰片",root_id,"I")
				if target.hp>0: cold(target)
		if has("VA"):
			ammo=mini(capacity,ammo+4)
			prepared_focus=true
		if has("VK"):
			for side in [-1,1]:
				works.begin(self,"WE","W",1.8,"掠影",origin,f._view_direction().rotated(Vector3.UP,side*.72))
	if reload_elapsed>=0: reload_elapsed=minf(reload_length,reload_elapsed+.5)
	if f.clock-last_perfect>=5:
		last_perfect=f.clock
		if has("MZ"):
			collect_along(f.hero.position,f.hero.position,4+int(f.stacks.MZ)*2)
			f.e_cd=maxf(0,f.e_cd-2)
		charge(3,"完美闪避")

func reload_progress() -> float:
	return clampf(reload_elapsed/reload_length,0,1) if reload_elapsed>=0 else -1.0

func reload(_fight,manual:=true) -> bool:
	if not f.running or reload_elapsed>=0 or ammo>=capacity or lock>0 or dash_elapsed>=0 or f.evade.busy(): return false
	effective=manual and capacity-ammo>=capacity*.5 and ammo>=SPEC[nozzle][0]
	var local_filter:bool=has("DB") and buoy.size()>0 and f.hero.position.distance_to(buoy.base)<=float(Tuning.DB.radius)
	reload_length=maxf(.85,1.48/(1.0+(float(Tuning.R0.speed_pct)*.01 if has("R0") else 0.0)+(float(Tuning.DB.speed_pct)*.01 if local_filter else 0.0)))
	var start_at:=pump_rng.randf_range(.27,.77)
	gold_zone=Vector2(start_at,start_at+GOLD_WIDTH)
	reload_elapsed=0
	mistimed=false
	focus=0
	memory=0
	fx.sound("reload")
	log_event("reload",{"manual":manual,"effective":effective,"ammo":ammo,"duration":reload_length})
	return true

# A second press stakes this reload. Letting it run normally never incurs a penalty.
func pump_tap() -> bool:
	if reload_elapsed<0: return reload(f)
	if mistimed or lock>0 or dash_elapsed>=0 or f.evade.busy(): return false
	var progress:=reload_progress()
	if progress<gold_zone.x or progress>gold_zone.y:
		mistimed=true
		reload_length+=.28
		fx.sound("lock")
		notice("错过黄区")
		return true
	effective=true
	finish_reload()
	mod_times.boost=f.clock+3.2
	prepared_focus=true
	cores.on_reload(self)
	fx.sound("overdrive")
	viz.splash(muzzle(),1.65,Color("#ffcc57"))
	notice("完美换水  ·  射速提升")
	return true

func finish_reload() -> void:
	var emptied:bool=ammo<int(SPEC[nozzle][0])
	complete_reloads+=1
	ammo=capacity
	reserve=0
	reload_elapsed=-1
	fx.sound("lock")
	log_event("reload_full",{"effective":effective,"capacity":capacity})
	if effective:
		if works.relic.part=="coupling": works.relic.ready_at-=3.
		prepared_focus=has("O0")
		if nozzle=="W": pump_hits=4
		if recoverable>0 and active("recover"):
			var mend:=minf(4,recoverable)
			f.hp=minf(f.max_hp,f.hp+mend)
			recoverable-=mend
		loaded_e=true
		notice("换水成功，下一次 E 更强")
		mod_times.first=f.clock+Tuning.RB.window
		mod_times.ratchet=f.clock+Tuning.RK.window
		if has("HB") and active("hurt") and not active("bandage"):
			f.hp=minf(f.max_hp,f.hp+Tuning.HB.heal)
			mod_times.bandage=f.clock+Tuning.HB.cooldown
			mod_times.erase("hurt")
		if has("FB2"):
			var n:=0
			for m in nearby(f.hero.position+Vector3.UP,Tuning.FB2.reach):
				if until(m,"warm_until")<=f.clock: continue
				m.body.set_meta("warm_until",f.clock+Tuning.FB2.life)
				n+=1
				if n==3: break
	if effective: branches.trigger(self,"reload")
	elif emptied: branches.trigger(self,"empty")
	effective=false

func apply_direct(m,shot: Dictionary,base: float,pierce: float) -> void:
	var precise: bool=shot.focus and weak(m,shot.a,shot.d)
	var bonus: float=(float(Tuning.RB.bonus_pct)*.01 if has("RB") and shot.first else 0.0)-(float(Tuning.WB.damage_cost_pct)*.01 if has("WB") else 0.0)
	if has("FB") and shot.ads and center(m).distance_to(shot.a)>8 and shot.primary==m: bonus+=.20
	damage(m,base*(1+bonus)*(3.15 if shot.focus else 1.0)*(float(Tuning.OA.weak) if precise and has("OA") else 1.0)*pierce,"主射",shot.root)
	if until(m,"buoy_mark")>f.clock:
		damage(m,Tuning.DK.damage,"标线",shot.root)
		m.body.set_meta("buoy_mark",-10)
	if shot.focus and has("O0") and m.hp>0: damage(m,34 if precise else 18,"瞄准",shot.root)
	if precise and has("OK") and not shot.echo:
		shot.echo=true
		echoes.append({"a":shot.a,"d":shot.d,"time":f.clock+Tuning.OK.delay,"root":shot.root})

var pump_hits:=0

func qualified(s: Dictionary,m) -> void:
	branches.hit(self,s,m)
	if not cores.owned.is_empty(): cores.on_hit(self,s,m)
	direct_pressure(s.cost)
	if nozzle=="W":
		pump_hits+=1
		if pump_hits>=5 or s.focus:
			pump_hits=0
			var impact:=center(m)
			viz.splash(impact,2.9,Visuals.RAIL)
			for foe in nearby(impact,2.9).slice(0,5):
				damage(foe,30,"水锤",s.root,"W")
				if foe.hp>0 and foe.kind!=4:
					var direction:Vector3=f.hero.position.direction_to(foe.body.position)
					foe.shove+=Vector3(direction.x,0,direction.z)*5.5
	if has("RZ") and s.first and not s.get("burst",false):
		s.burst=true
		var radius:=2.1+.75*int(f.stacks.RZ)
		viz.splash(center(m),radius,Visuals.RAIL)
		for enemy in nearby(center(m),radius).slice(0,5):
			damage(enemy,32,"爆裂首发",s.root,"W")
	if has("OZ") and s.focus and not active("lens_reclaim"):
		mod_times.lens_reclaim=f.clock+2
		collect_along(m.body.position,m.body.position,2+2*int(f.stacks.OZ))
		charge(4,"瞄点回收")
	if s.focus and m.hp>0:
		m.body.set_meta("scope_mark",f.clock+4)
		fx.show_mark(m.body,m.size,4)
	if s.ratchet and has("RK") and not active("rk_cd"):
		f.e_cd=maxf(0,f.e_cd-Tuning.RK.reduce)
		mod_times.rk_cd=f.clock+Tuning.RK.cooldown
	if s.corner and has("MK") and m.body.position.distance_to(s.landing)<=float(Tuning.MK.range): damage(m,Tuning.MK.damage,"切角",s.root)
	log_event("qualified",{"root":s.root,"cost":s.cost})

func fire(_fight) -> bool:
	if f.linked() and f.coop.down.has(f.coop.local_id()): return false
	if spraying_beam(): return false
	if cooldown>0 or lock>0 or dash_elapsed>=0 or f.evade.busy() or ammo<SPEC[nozzle][0]: return false
	if reload_elapsed>=0:
		reload_elapsed=-1
		effective=false
	var a:=muzzle()
	var d:=sight(a)
	root_id+=1
	shots_fired+=1
	var cost:=int(SPEC[nozzle][0])
	var s:={"root":root_id,"a":a,"d":d,"cost":cost,"last":ammo-cost<cost,"ads":aiming,"focus":aiming and focus>=.9999,"first":active("first"),"ratchet":active("ratchet"),"corner":active("corner"),"landing":landing,"echo":false,"primary":null}
	log_event("shot",{"root":root_id,"before":ammo,"cost":cost,"ads":aiming,"focus":s.focus,"dir":str(d)})
	for key in ["first","ratchet","corner"]: mod_times.erase(key)
	ammo-=cost
	cooldown+=(.68 if active("boost") else 1.)*(Builds.BASE_INTERVAL if Builds.nozzle(f.stacks)=="" else float(SPEC[nozzle][1]))/(1.0+float(Tuning.WB.speed_pct)*.01 if has("WB") else 1.0)
	focus=0
	memory=0
	recoil=1
	if f.linked():
		if f.coop.try_rescue(aim_origin,aim_direction,a):
			if ammo<cost: reload(f,false)
			return true
		f.coop.local_fx("fire",a,d,nozzle)
	var hits: Array=[]
	match nozzle:
		"P":
			var b:=projectile(a,d,aiming)
			b.shot=s
			b.visual=marker(a,.18,GREEN,true)
			rounds.append(b)
			fx.sound("shot")
		"F":
			var reach: float=(float(Tuning.FB.reach) if has("FB") else 12) if aiming else (float(Tuning.FA.reach) if has("FA") else 8)
			var angle: float=(float(Tuning.FB.spread) if has("FB") else 16) if aiming else (float(Tuning.FA.spread) if has("FA") else 42)
			hits=cone(a,d,reach,angle,4 if not aiming and has("FA") else 3)
			viz.flare(a,d,ray_length(a,d,reach),deg_to_rad(angle*.5),false)
			fx.sound("flame")
		_:
			var reach:=float(SPEC[nozzle][3])
			var count: int=(3 if has("WA") else (2 if has("W0") else 1)) if nozzle=="W" else 1
			hits=line_targets(a,d,reach).slice(0,count)
			var end:=a+d*ray_length(a,d,reach)
			if nozzle!="W" and hits.size(): end=a+d*Target.hit_distance(hits[0].body,a,d,.03)
			if nozzle=="I": viz.needle(a,end,false)
			elif nozzle=="L": fx.arc_link(a,end)
			else: fx.pulse(a,end,s.focus)
			fx.sound({"I":"frost","L":"arc","W":"shot"}[nozzle])
	if hits.size(): s.primary=hits[0]
	for i in hits.size():
		var m=hits[i]
		var rate:=1.0
		if nozzle=="W": rate=[1.0,Tuning.WA.second if has("WA") else Tuning.W0.second,Tuning.WA.third][i]
		apply_direct(m,s,SPEC[nozzle][2],rate)
		if nozzle=="W": wet(m)
		if nozzle=="F": heat(m,1,"燃烧",s.root)
		if nozzle=="I":
			if until(m,"shell")>=f.clock: shatter(m,d,s.focus,s.root)
			else: cold(m)
	if hits.size():
		qualified(s,hits[0])
		if nozzle=="L":
			shock(hits[0])
			electric+=1+int(has("LB2") and s.focus)+int(has("JL") and s.first)
			if electric>=3:
				electric-=3
				fx.sound("arc")
				chain(hits[0],s.root,false)
	if nozzle=="W":
		for rear in hits.slice(1):
			if rear.hp>0 and rear.kind!=4: rear.shove+=Vector3(d.x,0,d.z).normalized()*3.5
		if has("WA2") and s.focus and hits.size()>=2: damage(hits[1],Tuning.WA2.damage,"校准",s.root)
		if has("JW") and hits.size()>=2 and buoy.size() and f.clock>=jw_ready:
			var end: Vector3=a+d*Target.hit_distance(hits.back().body,a,d,.03)
			if Geometry3D.get_closest_point_to_segment(buoy.at,a,end).distance_to(buoy.at)<=1:
				damage(hits.back(),Tuning.JW.damage,"联动",s.root)
				jw_ready=f.clock+Tuning.JW.cooldown
		if has("WB2") and shots_fired%int(Tuning.WB2.every)==0:
			var touched:=[]
			for deg in [-12,12]:
				var side:=d.rotated(Vector3.UP,deg_to_rad(deg))
				viz.line(a,a+side*ray_length(a,side,9),Visuals.RAIL,.035)
				var other:=line_targets(a,side,9)
				if other.size() and other[0] not in touched:
					touched.append(other[0])
					damage(other[0],Tuning.WB2.damage,"副流",s.root)
	if ammo<cost: reload(f,false)
	return true


func cast(_fight,id: String) -> bool:
	if not f.running or f.evade.busy() or dash_elapsed>=0 or lock>.00001: return false
	var a:=muzzle()
	var d:=sight(a)
	var here: Vector3=f.hero.position
	match id:
		"q":
			returning=not anchor.is_empty()
			if not returning and f.q_cd>0: return false
			var target: Vector3
			var input:=Input.get_vector("move_left","move_right","move_up","move_down")
			var flat:Vector3=f._view_direction()
			var axis:=flat.cross(Vector3.UP)*input.x-flat*input.y if input.length_squared()>.01 else flat
			var reach:=4.8+(float(Tuning.MB.extra) if has("MB") else 0.)
			if has("IQ") or has("MQ"): reach+=2.6
			if has("LQ"): reach+=1.8
			target=here+axis.normalized()*reach
			target=f._bound(target,f.LIMIT-.5)
			target.y=here.y
			target=grounded_dash(here,target)
			if returning and here.distance_to(target)<.5:
				notice("前方有障碍")
				return false
			root_id+=1
			mod_times.rescue_step=f.clock+2.5
			dash_victims.clear()
			dash_from=here
			dash_to=target
			dash_duration=.12 if has("LQ") else (.48 if has("IQ") else .26)
			dash_elapsed=0
			f.invuln=maxf(f.invuln,dash_duration)
			if returning: anchor.clear()
			else:
				f.q_cd=8
				anchor={"at":here,"end":f.clock+1.65}
				if has("FA2"):
					var burnt:=0
					for m in nearby(here+Vector3.UP,Tuning.FA2.radius):
						var layers: Array=m.body.get_meta("heat",[])
						if layers.size()==3 and until(m,"warm_until")>=f.clock:
							layers.resize(1)
							damage(m,Tuning.FA2.damage,"卸压",root_id)
							burnt+=1
							if burnt==3: break
			focus=0
			memory=0
			fx.sound("dash")
		"e":
			if f.e_cd>0: return false
			root_id+=1
			f.e_cd=9.0 if skill_element("E") in ["R","H"] else 11.0
			lock=.20
			cast_wave(a,d,loaded_e)
			loaded_e=false
			fx.sound("control")
		"r":
			if f.ult<100 or works.has_source("X"): return false
			var protocol:=Builds.mutation(f.stacks,"X")
			var form:="beam" if protocol=="" else protocol+"X"
			root_id+=1
			f.ult=0
			var duration:=4.6 if protocol=="" else 5.2
			no_charge_until=f.clock+duration
			works.begin(self,form,protocol if protocol in COLORS else "W",duration,"X",a,d)
			for support:String in ["O","D"]:
				if has(support+"X") and support!=protocol: works.begin(self,support+"X","W",duration,"X",a,d)
			if works.relic.part=="coupling": works.relic.ready_at-=14.
			activations.append(f.clock)
			recoil=1.
			lock=.2
			fx.sound("overdrive")
		"special":
			if not works.cast_r(self,a,d): return false
			lock=.2
		_: return false
	cores.on_cast(self,id,a,d)
	if id=="r": branches.trigger(self,"x")
	elif id=="e": branches.trigger(self,"e")
	if f.linked(): f.coop.local_fx(id,a,d,nozzle)
	log_event("active",{"key":id,"root":root_id})
	return true

func notice(msg: String) -> void:
	hint=msg
	mod_times.hint=f.clock+1.2

func landed() -> void:
	cores.on_land(self)
	dash_trail(dash_from,dash_to,returning)
	branches.trigger(self,"q")
	if returning: branches.trigger(self,"turn")
	if returning:
		if has("GB"):
			for drop in f.drops:
				var at: Vector3=drop.body.position-Vector3.UP*.42
				var closest:=Geometry3D.get_closest_point_to_segment(at,dash_from,dash_to)
				if closest.distance_to(at)<=float(Tuning.GB.radius) and accessible(closest,at): drop.magnet=true
		if has("JP"):
			var best: Dictionary={}
			var best_d:=INF
			for p in pools:
				if p.ult: continue
				var near:=Geometry3D.get_closest_point_to_segment(p.at,dash_from,dash_to)
				if near.distance_to(p.at)<=p.radius and accessible(near,p.at) and dash_from.distance_to(near)<best_d:
					best=p
					best_d=dash_from.distance_to(near)
			if best.size():
				for m in nearby(best.at,Tuning.JP.radius,[],true).slice(0,Tuning.JP.limit): damage(m,Tuning.JP.damage,"联动",root_id)
	else:
		landing=dash_to
		mod_times.corner=f.clock+Tuning.MK.window
		if has("PA2"): pool(dash_from,Tuning.PA2.radius,Tuning.PA2.life,false,root_id)

func interrupt_actions() -> void:
	suspend()
	anchor.clear()
	replace_mark(buoy)
	works.stop()
	for area in pools: area.visual.queue_free()
	for round_data in rounds: round_data.visual.queue_free()
	pools.clear()
	rounds.clear()
	echoes.clear()

func finish() -> void:
	interrupt_actions()
	if run_log: run_log.close()
	run_log=null

func tick(_fight,dt: float) -> void:
	fx.tick(dt)
	if not active("recover"): recoverable=0
	viz.tick(dt)
	if f.clock-last_log_flush>=5:
		if run_log: run_log.flush()
		last_log_flush=f.clock
	if anchor.size() and anchor.end<f.clock: anchor.clear()
	if f.clock<=interaction+4: charge(dt,"交战")
	if has("HA") and not f.shield and not active("shield"):
		f.shield=true
		if has("HK") and f.hp<f.max_hp*.5: f.hp=minf(f.max_hp,f.hp+Tuning.HK.heal)
	hit_flash=maxf(0,hit_flash-dt)
	kill_flash=maxf(0,kill_flash-dt)
	if not cores.events.is_empty(): cores.tick(self)
	cooldown=maxf(-dt*.99,cooldown-dt)
	lock=maxf(0,lock-dt)
	recoil=move_toward(recoil,0,dt*9)
	stick_epoch+=1
	var sample:=[Input.get_vector("move_left","move_right","move_up","move_down"),aim_direction.snapped(Vector3.ONE*.001),Input.is_action_pressed("aim"),Input.is_action_pressed("fire")]
	if run_log and sample!=previous_input:
		log_event("input",{"tick":stick_epoch,"stick":str(sample[0]),"dir":str(sample[1]),"ads":sample[2],"trigger":sample[3]})
		previous_input=sample
	for key in block_inputs.duplicate():
		if not Input.is_action_pressed(key): block_inputs.erase(key)
	var dodge: bool=f.evade.busy()
	var held:=Input.is_action_pressed("aim")
	aiming=held and not dodge and reload_elapsed<0 and dash_elapsed<0
	ads=lerpf(ads,float(aiming),1-exp(-14*dt))
	if dodge:
		focus=0
		memory=0
	elif lock<=0:
		if aiming:
			if prepared_focus:
				focus=1
				prepared_focus=false
			focus=minf(1,focus+dt/(float(Tuning.O0.focus) if has("O0") else .84))
			memory=float(Tuning.OB.memory) if has("OB") else 0.0
		else:
			memory=maxf(0,memory-dt)
			if memory<=0: focus=0
	var took:=dodge or dash_elapsed>=0 or lock>0
	if not took:
		for pair in [["special","special"],["skill_q","q"],["shoot_ultimate","r"],["skill_e","e"]]:
			if pair[0] not in block_inputs and Input.is_action_just_pressed(pair[0]) and cast(f,pair[1]):
				took=true
				break
	if not took and "reload" not in block_inputs and Input.is_action_just_pressed("reload"): took=pump_tap()
	var stick:=Input.get_vector("move_left","move_right","move_up","move_down")
	var flat: Vector3=f._view_direction()
	if not dodge:
		if Input.is_action_just_pressed("jump") and f.field.id=="" and not took:
			f.field.start_jump()
			f.feedback.emit("jump",.48)
		if f.field.id=="jump":
			f.field.elapsed+=dt
			f.field.grounded=f.field.elapsed>=f.field.FLIGHT
			if f.field.phase()>=1: f.field.id=""
		if dash_elapsed>=0:
			dash_elapsed+=dt
			var t:=clampf(dash_elapsed/dash_duration,0,1)
			var before:Vector3=f.hero.position
			f.hero.position=dash_from.lerp(dash_to,1-pow(1-t,2))
			dash_strike(before,f.hero.position,returning)
			if t>=1:
				dash_elapsed=-1
				landed()
		else:
			var pace:=4.85*(1.0+(float(Tuning.M0.speed_pct)*.01 if has("M0") else 0.0)+(float(Tuning.GK.speed_pct)*.01 if active("stride") else 0.0))
			pace*=.85 if reload_elapsed>=0 else ((float(Tuning.MA.ads_pct)*.01 if has("MA") else .62) if aiming else 1.0)
			f.hero.position=f.walk_step(f.hero.position,f.hero.position+(flat.cross(Vector3.UP)*stick.x-flat*stick.y)*pace*dt,.46)
		f.facing=flat
		f.hero.rotation.y=lerp_angle(f.hero.rotation.y,atan2(flat.x,flat.z),1-exp(-25*dt))
		f._sync_melee_pose()
		f.Cast.animate_hero(f.hero,f.phase,stick.length(),0.0,1,false)
	rig.pose(f.hero,asin(clampf(aim_direction.y,-1,1)),ads,recoil,reload_progress(),sin(PI*dash_elapsed/dash_duration) if dash_elapsed>=0 else 0.0,lock/.22)
	if reload_elapsed>=0 and not dodge and lock<=0 and dash_elapsed<0:
		reload_elapsed+=dt
		if reload_elapsed+.00001>=reload_length: finish_reload()
	if not took and "fire" not in block_inputs and Input.is_action_pressed("fire") and (reload_elapsed<0 or Input.is_action_just_pressed("fire")):
		if not aiming or focus>=.9999 or Input.is_action_just_pressed("fire"): fire(f)
	if reload_elapsed<0 and ammo<SPEC[nozzle][0]: reload(f,false)
	rig.level(float(ammo)/capacity)
	if works.active.size(): advance_skills(muzzle(),sight(muzzle()),dt)
	if not branches.timers.is_empty(): branches.tick(self)
	advance_payloads(dt)
	preview_time-=dt
	if preview_time<=0:
		preview_time=.12
		if nozzle=="P" and aiming:
			var b:=projectile(muzzle(),sight(muzzle()),true)
			var impact:={}
			for step in 33:
				var segment:Vector3=b.at
				impact=flight_step(b,.05,true)
				if step%3==0: viz.line(segment,segment.lerp(b.at,.45),GREEN,.023,.14)
				if impact.size(): break
			var land:=surface(b.at)
			if not is_instance_valid(preview_marker): preview_marker=marker(Vector3.ZERO,.35,GREEN)
			preview_marker.visible=land.size()>0
			if land.size(): preview_marker.position=land.position+Vector3.UP*.07
		elif is_instance_valid(preview_marker): preview_marker.hide()
		for m in f.mobs:
			if m.hp<=0: continue
			var frost:=1.0 if m.body.get_meta("team_frozen",false) or until(m,"shell")>f.clock else (float(m.body.get_meta("cold",0))*.32 if until(m,"cold_until")>f.clock else 0.0)
			var aura:String=m.body.get_meta("team_aura","") if f.guest() else (m.body.get_meta("mix_element","") if until(m,"mix_until")>f.clock else "")
			viz.show_state(m.body,center(m),m.size,aura=="F" or until(m,"warm_until")>f.clock,aura=="P" or until(m,"poison")>f.clock,maxf(frost,.45 if aura=="I" else 0.),f.clock)

func spraying_beam() -> bool:
	for effect in works.active:
		if effect.id in ["beam","OX"]: return true
	return false

func x_time_left() -> float:
	for effect in works.active:
		if effect.source=="X": return maxf(0.,effect.ttl-effect.age)
	return 0.

func snapshot() -> Dictionary:
	var status:=hint if active("hint") else ""
	if works.has_source("X"): status="X 正在释放"
	elif guard_buffer>0 and f.clock<guard_end: status="护板正在挡伤"
	elif loaded_e and status.is_empty(): status="下一次 E 已强化"
	elif nozzle=="W" and pump_hits==4 and status.is_empty(): status="下一枪：水锤"
	elif nozzle=="L" and status.is_empty(): status="电量 "+"●".repeat(electric)+"○".repeat(maxi(0,3-electric))
	return {"cores":cores.owned.duplicate(),"mistimed":mistimed,"gold_zone":gold_zone,"boost":maxf(0.,float(mod_times.get("boost",0.))-f.clock),"relic":works.relic.form,"relic_part":works.relic.part,"relic_cd":maxf(0.,works.relic.ready_at-f.clock),"e_cycle":9.0 if skill_element("E") in ["R","H"] else 11.0,"ammo":ammo,"capacity":capacity,"reload_progress":reload_progress(),"aiming":aiming,"spraying_beam":spraying_beam(),"x_time":x_time_left(),"x_duration":4.6 if Builds.mutation(f.stacks,"X")=="" else 5.2,"water_hit":hit_flash,"water_kill":kill_flash,"water_shots":shots_fired,"water_nozzle":nozzle,"water_focus":focus,"water_skill_q":"Q","water_skill_e":"E","water_skill_x":"X","water_routes":route_snapshot,"water_status":status,"water_primary":"基础水枪" if Builds.nozzle(f.stacks).is_empty() else Builds.NAMES.get(nozzle,""),"anchor_live":not anchor.is_empty(),"rerolls":f.deck.rerolls}
