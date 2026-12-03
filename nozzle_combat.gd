extends RefCounted

const Visuals = preload("res://nozzle_fx.gd")
var fx: Node3D
var focus := 0.0
var focus_memory := 0.0
var thermal_tick := 0.0
var reserve_timer := 0.0
var volley_timer := 0.0
var echo_left := -1.0
var echo_origin := Vector3.ZERO
var echo_heading := Vector3.FORWARD
var probe := false
var audio_gap := 0.0

func mount(parent: Node3D) -> void:
	fx=Visuals.new()
	fx.name="NozzleEffects"
	parent.add_child(fx)
	focus=0.0
	focus_memory=0.0
	thermal_tick=0.0
	reserve_timer=0.0
	volley_timer=0.0
	echo_left=-1.0
	probe=false
	audio_gap=0.0

func center(mob) -> Vector3:
	return mob.body.position+Vector3.UP*float(mob.size)*0.88

func mark_until(mob,key: String) -> float:
	return float(mob.body.get_meta(key,-1.0))

func _feedback(w, id: String) -> void:
	if audio_gap<=0.0:
		w.fx.sound(id)
		audio_gap=0.16

func acquire_focus(w,dt: float) -> void:
	if w.aiming:
		focus_memory=0.75 if w.active_build.has("optic_breath") else 0.08
		var delay:=0.55 if w.active_build.has("optic_core") else 0.95
		focus=minf(1.0,focus+dt/delay)
	elif w.dash_elapsed<0.0:
		focus_memory=maxf(0.0,focus_memory-dt)
		if focus_memory<=0.0: focus=0.0

func bank_focus() -> void:
	focus=1.0
	focus_memory=1.15

func nearby(fight,at: Vector3,radius: float,except=null,limit:=1000) -> Array:
	var pairs := []
	for mob in fight.mobs:
		if mob.hp<=0.0 or mob==except: continue
		var d:float=at.distance_squared_to(center(mob))
		if d<=radius*radius: pairs.append([d,mob])
	pairs.sort_custom(func(a,b):return a[0]<b[0])
	var result := []
	for i in mini(limit,pairs.size()): result.append(pairs[i][1])
	return result

func ignite(fight,mob) -> void:
	if mob.hp<=0.0: return
	mob.body.set_meta("burn_until",fight.clock+2.0)
	fx.burning(center(mob))

func fallen(w,fight,mob) -> void:
	if mob.hp>0 or mark_until(mob,"burn_until")<fight.clock or mob.body.has_meta("burn_spent"):
		return
	mob.body.set_meta("burn_spent",true)
	if w.active_build.has("ember_return"): w.ammo=mini(w.capacity,w.ammo+2)
	if w.active_build.has("ember_wick"):
		var at:=center(mob)
		for target in nearby(fight,at,5.0,mob,3):
			fx.line(at,center(target),Visuals.FLAME,0.10,0.16)
			ignite(fight,target)

func _radial(w,fight,at: Vector3,radius: float,damage: float,tint: Color,force: float,charge: bool,except=null) -> void:
	fx.nova(at,radius,tint)
	for target in nearby(fight,at,radius,except):
		var d:=at.direction_to(center(target)).slide(Vector3.UP)
		fight._hit(target,damage,d*force,charge)
		fallen(w,fight,target)

func freeze(w,fight,mob) -> void:
	if mob.hp<=0.0: return
	var duration:=0.46 if mob.kind==4 else 1.65
	mob.body.set_meta("ice_chill",0)
	mob.body.set_meta("ice_until",fight.clock+duration)
	# Elite creatures can take shatter damage without being held permanently.
	mob.body.set_meta("ice_guard",fight.clock+(1.3 if mob.kind==4 else 0.3))
	fight.stagger(mob,duration)
	fx.ice_shell(mob.body,mob.size,duration)
	fx.nova(center(mob),mob.size*0.85,Visuals.ICE)

func chill(w,fight,mob,amount:=1) -> void:
	if mob.hp<=0.0 or mark_until(mob,"ice_guard")>fight.clock: return
	var value:=int(mob.body.get_meta("ice_chill",0))+amount
	if value>=3: freeze(w,fight,mob)
	else: mob.body.set_meta("ice_chill",value)

func shatter(w,fight,mob,charge: bool,force_blast:=false) -> void:
	mob.body.set_meta("ice_until",-1.0)
	fx.break_shell(mob.body)
	var at:=center(mob)
	fight._hit(mob,15.0,Vector3.ZERO,charge)
	fx.nova(at,1.1,Visuals.ICE)
	_feedback(w,"shatter")
	if w.active_build.has("frost_splinter") or force_blast:
		_radial(w,fight,at,4.0,12.0,Visuals.ICE,1.0,charge,mob)
	if w.active_build.has("frost_redline"):
		for other in nearby(fight,at,4.0,mob): chill(w,fight,other,2)
	if w.active_build.has("frost_return"): w.ammo=mini(w.capacity,w.ammo+4)

func cold_hit(w,fight,mob,charge: bool) -> void:
	if mark_until(mob,"ice_until")>fight.clock: shatter(w,fight,mob,charge)
	else: chill(w,fight,mob)

func flame(w,fight,origin: Vector3,heading: Vector3,reach: float,spread: float,damage: float,hits: Dictionary,ultimate: bool) -> void:
	reach=w.ray_length(origin,heading,reach)
	fx.flare(origin,heading,reach,spread,ultimate)
	for mob in fight.mobs:
		if mob.hp<=0.0: continue
		var delta:=center(mob)-origin
		var axial:=delta.dot(heading)
		var hull:=float(mob.size)*0.64
		if axial < -hull or axial>reach+hull: continue
		var radius:=hull+0.20+maxf(0.0,axial)*spread
		if (delta-heading*axial).length_squared()>radius*radius: continue
		ignite(fight,mob)
		fight._hit(mob,damage*weak_multiplier(w,fight,mob),heading.slide(Vector3.UP)*0.26,not ultimate)
		hits[mob]=maxf(axial,0.0)
		if w.active_build.has("ember_gel"):
			var count:=int(mob.body.get_meta("fire_hits",0))+1
			mob.body.set_meta("fire_hits",count%3)
			if count%3==0:
				_radial(w,fight,center(mob),2.4,7.0,Visuals.FLAME,0.6,not ultimate,mob)
		fallen(w,fight,mob)

func weak_multiplier(w,fight,mob) -> float:
	return 1.40 if w.aiming and mark_until(mob,"optic_until")>fight.clock else 1.0

func precision(w,fight,origin: Vector3,heading: Vector3,hits: Dictionary,charge: bool) -> void:
	var touched:={}
	w._jet(fight,origin,heading,40.0,11.0,4 if w.active_build.has("optic_drill") else 1,0.85,touched,true,"rail",charge)
	for mob in touched:
		hits[mob]=touched[mob]
		if w.active_build.has("ember_optic"): ignite(fight,mob)

func primary(w,fight,shot: Dictionary,hits: Dictionary,focused: bool) -> void:
	var origin:Vector3=shot.origin
	var heading:Vector3=shot.direction
	var power:=1.4 if focused else 1.0
	match w.nozzle:
		"ember":
			var white:bool=focused and w.active_build.has("ember_jet")
			var range_m:=21.0 if white else (14.0 if w.aiming else 8.7)
			var width:=0.07 if white else (0.095 if w.aiming else 0.32)
			flame(w,fight,origin,heading,range_m,width,(12.0 if white else 6.0)*power,hits,false)
			w.fx.sound("flame")
		"frost":
			var angles:=[0,-9,9] if w.active_build.has("frost_hail") and w.shots_fired%3==0 else [0]
			for angle in angles:
				var touched:={}
				w._jet(fight,origin,heading.rotated(Vector3.UP,deg_to_rad(angle)),shot.range,12.0*power,1,1.0,touched,focused,"ice")
				for mob in touched:
					hits[mob]=touched[mob]
					cold_hit(w,fight,mob,true)
			if focused and w.active_build.has("frost_prism") and not hits.is_empty():
				var first=hits.keys()[0]
				for target in nearby(fight,center(first),7.0,first,2 if w.active_build.has("frost_optic") else 1):
					fx.needle(center(first),center(target),true)
					fight._hit(target,13.0,Vector3.ZERO,true)
					cold_hit(w,fight,target,true)
			w.fx.sound("frost")
		_:
			var pulse:bool=w.active_build.has("bore_pulse") and w.shots_fired%4==0
			var lance:bool=focused and w.active_build.has("bore_lance")
			var pierce:=1+int(w.active_build.has("bore_core"))+int(w.active_build.has("bore_master"))+int(pulse)+2*int(lance)
			var count:int=w._jet(fight,origin,heading,shot.range,(18.0 if pulse else 11.0)*power,pierce,
				1.0 if w.active_build.has("bore_master") else 0.7,hits,pulse or lance,"rail" if lance else "water")
			if count>=2:
				if w.active_build.has("bore_return"): w.ammo=mini(w.capacity,w.ammo+2)
				if w.active_build.has("bore_foam"):
					for mob in hits:
						if mob.hp>0.0: w._mark(fight,mob,3.0)
				if pulse and w.active_build.has("bore_split"):
					var exit:Vector3=center(hits.keys().back())+heading*0.9
					for angle in [-23,23]:
						w._jet(fight,exit,heading.rotated(Vector3.UP,deg_to_rad(angle)),8.0,8.0,2,0.8,hits)
			if focused and w.active_build.has("bore_optic"):
				var side:=heading.cross(Vector3.UP).normalized()*0.8
				for axis in [-1,1]:
					w._jet(fight,origin+side*axis,heading,shot.range,10.0,3,0.85,hits,true,"rail")
			w.fx.sound("rail" if lance else "shot")
	if focused and w.active_build.has("optic_core"):
		precision(w,fight,origin,heading,hits,true)
		if w.active_build.has("optic_chamber") and not hits.is_empty(): w.ammo=mini(w.capacity,w.ammo+1)
		if w.active_build.has("optic_echo") and not hits.is_empty():
			echo_left=0.22
			echo_origin=origin
			echo_heading=heading
		if w.nozzle!="bore" or not w.active_build.has("bore_lance"): _feedback(w,"rail")

func fan(w,fight,origin: Vector3,heading: Vector3,hits: Dictionary) -> void:
	var wide:bool=w.active_build.has("ram_master")
	var angles:=[-20,-10,10,20] if wide else [-13,13]
	for angle in angles:
		var d:=heading.rotated(Vector3.UP,deg_to_rad(angle))
		if w.active_build.has("ember_ram"): flame(w,fight,origin,d,8.0,0.20,4.0,hits,false)
		else: w._jet(fight,origin,d,9.0,6.0,3 if w.active_build.has("bore_ram") else 1,0.8,hits)

func tick(w,fight,dt: float) -> void:
	fx.tick(dt)
	audio_gap=maxf(0.0,audio_gap-dt)
	reserve_timer=maxf(0.0,reserve_timer-dt)
	if echo_left>=0.0:
		echo_left-=dt
		if echo_left<=0.0:
			echo_left=-1
			var hits:={}
			precision(w,fight,echo_origin,echo_heading,hits,w.laser_time<=0.0)
			if not hits.is_empty(): w._confirm_hit(hits.keys().any(func(m):return m.hp<=0.0))
	if w.nozzle=="ember":
		thermal_tick-=dt
		if thermal_tick<=0.0:
			thermal_tick=0.44
			for mob in fight.mobs:
				if mob.hp>0.0 and mark_until(mob,"burn_until")>fight.clock:
					fx.burning(center(mob))
					fight._hit(mob,3.0,Vector3.ZERO,w.laser_time<=0.0)
					fallen(w,fight,mob)

func dash_start(w,fight) -> void:
	var at:Vector3=fight.hero.position+Vector3.UP*1.1
	if w.active_build.has("ram_backwash"):
		for angle in [-18,0,18]:
			w._jet(fight,at,-w.dash_direction.rotated(Vector3.UP,deg_to_rad(angle)),10.0,13.0,2,0.8,{},true,"water",w.laser_time<=0.0)
	if w.active_build.has("frost_q"): _ice_wheel(w,fight,at)
	if w.aiming and w.active_build.has("ram_cross"): bank_focus()

func _ice_wheel(w,fight,at: Vector3) -> void:
	_radial(w,fight,at,3.8,7.0,Visuals.ICE,1.0,w.laser_time<=0.0)
	for mob in nearby(fight,at,3.8): chill(w,fight,mob,2)

func dash_contact(w,fight,mob) -> void:
	if w.active_build.has("ember_q"):
		ignite(fight,mob)
		fight._hit(mob,12.0,Vector3.ZERO,w.laser_time<=0.0)
		fallen(w,fight,mob)
	if w.active_build.has("frost_ram") and mark_until(mob,"ice_until")>fight.clock:
		shatter(w,fight,mob,w.laser_time<=0.0,true)

func dash_end(w,fight) -> void:
	var at:Vector3=fight.hero.position+Vector3.UP*1.1
	if w.active_build.has("bore_q"):
		w._jet(fight,at,-w.dash_direction,15.0,21.0,4,1.0,{},true,"rail",w.laser_time<=0.0)
	if w.active_build.has("ram_breach") or (w.active_build.has("ram_redline") and w.laser_time>0):
		_radial(w,fight,at,4.3,16.0,Visuals.RAIL,6.5,w.laser_time<=0.0)
		_feedback(w,"blast")
	if w.active_build.has("frost_q"): _ice_wheel(w,fight,at)
	if w.active_build.has("foam_dash"):
		for mob in nearby(fight,at,4.5): w._mark(fight,mob,4.5)
	if w.active_build.has("optic_q"): bank_focus()

func control_hit(w,fight,mob,at: Vector3) -> void:
	if w.active_build.has("ember_e") or w.active_build.has("bore_e"):
		var target:Vector3=at-mob.body.position
		target.y=0.0
		# A short inward tug, independent of the immobilisation timer.
		var end:Vector3=mob.body.position+target.limit_length(2.2)*(0.27 if mob.kind==4 else 0.87)
		fx.line(center(mob),end+Vector3.UP*mob.size,Visuals.FLAME if w.nozzle=="ember" else Visuals.RAIL)
		mob.body.position=fight._bound(end,fight.LIMIT-0.5)
	if w.active_build.has("ember_e"): ignite(fight,mob)
	if w.active_build.has("frost_e"): freeze(w,fight,mob)
	if w.active_build.has("optic_e"):
		mob.body.set_meta("optic_until",fight.clock+4.0)
		w.fx.show_mark(mob.body,mob.size,4.0)

func arc_contact(w,fight,mob) -> void:
	if w.active_build.has("ember_foam"): ignite(fight,mob)
	if w.active_build.has("frost_foam"): chill(w,fight,mob)

func arc_finish(w,fight,mob,charge: bool) -> void:
	if w.active_build.has("foam_fork"):
		_radial(w,fight,center(mob),2.55,6.0,Visuals.ELECTRIC,0.4,charge,mob)

func laser_targets(w,fight,shot: Dictionary) -> Array:
	var candidates:=[]
	for mob in fight.mobs:
		if mob.hp<=0.0: continue
		var d:Vector3=center(mob)-shot.origin
		var along:float=d.dot(shot.direction)
		if along<0.0 or along>38.0: continue
		var off:float=(d-shot.direction*along).length_squared()
		if off<pow(3.5+along*0.19,2): candidates.append([off+along*0.03,mob])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	var result:=[]
	for i in mini(candidates.size(),2 if w.active_build.has("optic_redline") else 1):
		result.append(candidates[i][1])
	return result

func ultimate(w,fight,shot: Dictionary,hits: Dictionary,dt: float) -> bool:
	# At zero laser_tick a new damage slice begins. Six-second ultimates never
	# feed pressure back to themselves, including via delayed elemental damage.
	var tick_now:bool=w.laser_tick<=0.0
	var heading:Vector3=shot.direction
	var origin:Vector3=shot.origin
	var element:=false
	if w.active_build.has("ember_master"):
		element=true
		if tick_now:
			flame(w,fight,origin,heading,24.0 if w.aiming else 14.0,0.115 if w.aiming else 0.47,14.0,hits,true)
			_feedback(w,"flame")
	elif w.active_build.has("frost_master"):
		element=true
		if tick_now:
			var sway:=sin(float(fight.phase)*5.0)*0.095
			var across:=heading.cross(Vector3.UP).normalized()
			for lane in [-1,0,1]:
				var ray:=heading.rotated(Vector3.UP,lane*(0.22+sway))
				var outlet:Vector3=origin+across*lane*0.18
				var touched:={}
				w._jet(fight,outlet,ray,34.0,9.5,4,0.85,touched,true,"ice",false)
				for mob in touched:
					hits[mob]=touched[mob]
					cold_hit(w,fight,mob,false)
			_feedback(w,"frost")
	volley_timer-=dt
	if tick_now and volley_timer<=0.0:
		volley_timer=0.50
		if w.active_build.has("bore_redline"):
			var side:=heading.cross(Vector3.UP).normalized()
			for axis in [-1,1]:
				var start:Vector3=origin+side*axis*1.1
				var direction:=start.direction_to(origin+heading*19.0)
				w._jet(fight,start,direction,34.0,24.0,6,1.0,hits,true,"rail",false)
		if w.active_build.has("ember_redline") and not hits.is_empty():
			var source=hits.keys()[0]
			var chains:=0
			for mob in nearby(fight,center(source),9.0,source):
				if hits.has(mob): continue
				fx.line(center(source),center(mob),Visuals.FLAME,0.15,0.22)
				ignite(fight,mob)
				fight._hit(mob,20.0,Vector3.ZERO,false)
				fallen(w,fight,mob)
				chains+=1
				if chains==2: break
		if w.active_build.has("optic_master"):
			for mob in laser_targets(w,fight,shot):
				fx.line(origin,center(mob),Visuals.RAIL,0.14,0.21)
				fight._hit(mob,19.0,Vector3.ZERO,false)
				hits[mob]=origin.distance_to(center(mob))
	return element
