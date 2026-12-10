extends "res://nozzle_combat.gd"

const COLORS := {"P":GREEN,"F":Visuals.FLAME,"L":Visuals.ELECTRIC,"I":Visuals.ICE,"W":Visuals.RAIL}
var works:=preload("res://pressure_works.gd").new()
var dash_victims := {}
var collected := 0
var loaded_e := false
var guard_buffer:=0.0
var guard_end:=-1.0

func skill_element(slot: String) -> String:
	var builds:=preload("res://water_builds.gd")
	var element:=builds.nozzle(f.stacks)
	if not element.is_empty(): return element
	var selected:=builds.mutation(f.stacks,slot)
	return nozzle if selected.is_empty() else selected

func collect_along(a: Vector3,b: Vector3,radius: float) -> void:
	for drop in f.drops:
		var at: Vector3=drop.body.position-Vector3.UP*.42
		var near:=a if a.is_equal_approx(b) else Geometry3D.get_closest_point_to_segment(at,a,b)
		if near.distance_squared_to(at)<=radius*radius and accessible(near,at): drop.magnet=true

func dash_strike(a: Vector3,b: Vector3,back: bool) -> void:
	if a.distance_squared_to(b)<.00001: return
	var school:=skill_element("Q")
	var evolved:=has(school+"Q")
	collect_along(a,b,4.2 if has("MQ") else (3.6 if evolved and school=="W" else 1.15))
	viz.line(a+Vector3.UP*.38,b+Vector3.UP*.42,COLORS.get(school,Visuals.RAIL),.31,.23)
	for m in f.mobs:
		if m.hp<=0 or dash_victims.has(m): continue
		var near:=Geometry3D.get_closest_point_to_segment(m.body.position,a,b)
		if near.distance_to(m.body.position)>m.size+.82 or not accessible(near,m.body.position): continue
		dash_victims[m]=true
		damage(m,28 if back else 36,"Q",root_id,school if COLORS.has(school) else "W")
		if m.hp<=0: continue
		match school:
			"P": infect(m,root_id)
			"F": heat(m,2,"燃烧",root_id)
			"I":
				cold(m)
				if evolved:
					cold(m)
					cold(m)
			"L":
				shock(m)
				if evolved: chain(m,root_id,false)
			"W":
				wet(m)
				if m.kind!=4: m.shove+=a.direction_to(b)*(10 if evolved else 4)
		if has("MQ") and m.kind!=4:
			m.shove+=a.direction_to(b)*12
			damage(m,20,"肩撞",root_id,"W")
		if m.kind!=4 and m.hp>0: f.stagger(m,.38)

func dash_trail(from: Vector3,to: Vector3,back: bool) -> void:
	var school:=skill_element("Q")
	if has("MQ") and school!="M":
		collect_along(from,to,4.2)
		if back: f.water.ammo=mini(f.water.capacity,f.water.ammo+4)
	if not has(school+"Q"): return
	var impact:=to+Vector3.UP*1.35
	match school:
		"P":
			works.begin(self,"PE","P",1.8,"Q",impact,f._view_direction())
			pool(from,1.75,2.6,false,root_id)
		"F":
			var heading:Vector3=to.direction_to(from) if to!=from else -f._view_direction()
			viz.flare(impact,heading,7.5,.52,true)
			for m in cone(impact,heading,7.5,89,8):
				damage(m,47,"尾焰",root_id,"F")
				if m.hp>0: heat(m,2,"燃烧",root_id)
		"I":
			for m in nearby(impact,4.1):
				viz.needle(impact,center(m),true)
				cold(m)
				damage(m,23,"冰刃",root_id,"I")
		"L":
			var near:=nearby(impact,8.)
			if near.size():
				fx.arc_link(impact,center(near[0]))
				chain(near[0],root_id,false)
		"W":
			collect_along(from,to,4.2)
			works.begin(self,"WE","W",1.15,"Q",impact,f._view_direction())
		"M":
			collect_along(from,to,4.2)
			if back: f.water.ammo=mini(f.water.capacity,f.water.ammo+4)

func pull(m,at: Vector3,dist: float) -> void:
	if m.kind==4: return
	if f.guest(): f.coop.control("pull",m,at,dist)
	var start: Vector3=m.body.position
	if m.altitude>0: at.y=start.y
	var to:=start.move_toward(at,dist*(.45 if m.kind in [2,6] else 1.0))
	m.body.position=start.lerp(to,travel(start+Vector3.UP*.86,to+Vector3.UP*.86,capsule))

func cast_wave(a:Vector3,d:Vector3,boost:bool) -> void:
	var school:=skill_element("E")
	for support:String in ["R","H"]:
		if has(support+"E"): field_e(a,d,boost,support)
	if school in ["R","H"]:
		deploy_buoy(f.hero.position)
		return
	var evolved:=has(school+"E")
	var targets:=cone(a,d,19 if evolved else 13,72,8)
	if evolved and school=="L":
		var lead=trace(f,a,d,25,.3).mob
		if lead!=null: targets=[lead]+nearby(center(lead),9.,[lead]).slice(0,5)
	if evolved and school=="P": works.begin(self,"PE","P",3.2,"E",a,d)
	if evolved and school=="W": works.begin(self,"WE","W",1.8,"E",a,d)
	if school=="F": viz.flare(a,d,ray_length(a,d,13),.55,true)
	elif school=="I": viz.ice_fan(a+d*2.,3.)
	else:
		for j in range(-2,3):
			var ray:=d.rotated(Vector3.UP,j*.13)
			viz.line(a,a+ray*ray_length(a,ray,12),COLORS.get(school,Visuals.RAIL),.13,.25)
	var burnt:Array=[]
	for m in targets:
		if m.hp<=0: continue
		var marked:bool=until(m,"scope_mark")>f.clock
		if marked:
			m.body.remove_meta("scope_mark")
			f.q_cd=maxf(0.,f.q_cd-1.8)
		if evolved:
			match school:
				"F":
					if until(m,"warm_until")>f.clock:
						var at:=center(m)
						viz.flare(at,Vector3.UP,2.8,.58,true)
						for other in nearby(at,4.2):
							if other in burnt: continue
							burnt.append(other)
							damage(other,48,"回燃",root_id,"F")
							if other.hp>0: heat(other,2,"燃烧",root_id)
				"I":
					viz.needle(a,center(m),true)
					if until(m,"shell")>f.clock: shatter(m,d,false,root_id)
					else:
						for j in 3: cold(m)
				"L":
					fx.arc_link(a,center(m))
					pull(m,f.hero.position+f._view_direction()*3.,3.8)
					m.body.set_meta("conductor",f.clock+3.)
		if m.hp<=0: continue
		damage(m,44+(22 if boost else 0)+(28 if marked else 0),"E",root_id,school)
		works.status(self,m,school,root_id)
		if school=="I" and has("IB2") and m.hp>0: cold(m)
		if m.kind!=4 and m.hp>0:
			f.stagger(m,.52)
			if school!="L": m.shove+=d.slide(Vector3.UP).normalized()*7.
	if targets.size(): charge(5,"E")
	deploy_buoy(f.hero.position)

func deploy_buoy(at: Vector3) -> void:
	if not has("D0"): return
	replace_mark(buoy)
	var spot:=at+Vector3.UP
	buoy={"at":spot,"base":at,"end":f.clock+6,"next":f.clock+1,"root":root_id,"count":0,"visual":viz.field_prop("volt",at,1)}

func field_e(a: Vector3,d: Vector3,boost: bool,support:String) -> void:
	var targets: Array
	if support=="H":
		targets=nearby(f.hero.position+Vector3.UP,5.4).slice(0,8)
		guard_buffer=28.0 if boost else 20.0
		guard_end=f.clock+4
		viz.splash(f.hero.position+Vector3.UP,5,Visuals.RAIL)
	else:
		targets=cone(a,d,16,50 if boost else 38,7)
		for i in range(-3,4):
			var dir:=d.rotated(Vector3.UP,i*.10)
			viz.line(a,a+dir*ray_length(a,dir,16),Visuals.RAIL,.10,.22)
		f.water.ammo=mini(f.water.capacity,f.water.ammo+mini(6,targets.size()*2))
		if targets.size()>=3: f.q_cd=maxf(0,f.q_cd-2)
	for m in targets:
		var marked:bool=until(m,"scope_mark")>f.clock
		if marked:
			m.body.remove_meta("scope_mark")
			f.q_cd=maxf(0,f.q_cd-1.8)
		damage(m,45+(18 if boost else 0)+(28 if marked else 0),"E",root_id,"W")
		if m.hp>0 and m.kind!=4:
			f.stagger(m,.65)
			m.shove+=f.hero.position.direction_to(m.body.position)*9
	if targets.size(): charge(5,"E")

func advance_skills(a: Vector3,d: Vector3,dt:float) -> void:
	works.tick(self,dt,a,d)
