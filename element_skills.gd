extends "res://nozzle_combat.gd"

const COLORS := {"P":GREEN,"F":Visuals.FLAME,"L":Visuals.ELECTRIC,"I":Visuals.ICE,"W":Visuals.RAIL}
var zones: Array[Dictionary] = []
var storm: Dictionary = {}
var dash_victims := {}
var collected := 0
var loaded_e := false
var guard_buffer:=0.0
var guard_end:=-1.0

func skill_element(slot: String) -> String:
	var selected:=preload("res://water_builds.gd").mutation(f.stacks,slot)
	return nozzle if selected.is_empty() else selected

func aim_floor(a: Vector3,d: Vector3,reach: float) -> Dictionary:
	var shot := trace(f,a,d,reach,.16)
	if shot.mob!=null:
		var feet:Vector3=shot.mob.body.position
		feet.y=0
		var under := surface(feet+Vector3.UP*.32)
		if under.size(): return under
	return ground_aim(a,d,reach)

func collect_along(a: Vector3,b: Vector3,radius: float) -> void:
	for drop in f.drops:
		var at: Vector3=drop.body.position-Vector3.UP*.42
		var near:=a if a.is_equal_approx(b) else Geometry3D.get_closest_point_to_segment(at,a,b)
		if near.distance_squared_to(at)<=radius*radius and accessible(near,at): drop.magnet=true

func dash_strike(a: Vector3,b: Vector3,back: bool) -> void:
	if a.distance_squared_to(b)<.00001: return
	var school:=skill_element("Q")
	var evolved:=has(school+"Q")
	collect_along(a,b,3.6 if evolved and school=="W" else (4.2 if school=="M" else 1.15))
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
		if school=="M" and m.kind!=4:
			m.shove+=a.direction_to(b)*12
			damage(m,20,"肩撞",root_id,"W")
		if m.kind!=4 and m.hp>0: f.stagger(m,.38)

func dash_trail(from: Vector3,to: Vector3,back: bool) -> void:
	var school:=skill_element("Q")
	if not has(school+"Q"): return
	match school:
		"P":
			if back:
				for m in nearby(to+Vector3.UP,8).slice(0,8):
					var near:=Geometry3D.get_closest_point_to_segment(m.body.position,from,to) if from!=to else to
					if until(m,"poison")>f.clock and near.distance_to(m.body.position)<3:
						damage(m,30,"毒爆",root_id,"P")
						viz.splash(center(m),1.2,GREEN)
			else:
				for t in [.15,.8]:
					pool(from.lerp(to,t),1.55,3,false,root_id)
		"F":
			for t in [.12,.52,.93]:
				zone(from.lerp(to,t),1.35,3,.65,"fire",root_id)
		"W": collect_along(from,to,4.2)
		"M":
			collect_along(from,to,4.2)
			if back: f.water.ammo=mini(f.water.capacity,f.water.ammo+4)

func zone(at: Vector3,r: float,count: int,period: float,kind: String,root: int) -> void:
	if zones.size()>=12:
		zones[0].visual.queue_free()
		zones.pop_front()
	var visual: Node3D=viz.field_prop(kind,at,r)
	zones.append({"at":at,"r":r,"left":count,"next":f.clock+minf(.38,period),"period":period,"kind":kind,"root":root,"visual":visual})

func pull(m,at: Vector3,dist: float) -> void:
	if m.kind==4: return
	var start: Vector3=m.body.position
	var to:=start.move_toward(at,dist*(.45 if m.kind in [2,6] else 1.0))
	m.body.position=start.lerp(to,travel(start+Vector3.UP*.86,to+Vector3.UP*.86,capsule))

func strike_e(at: Vector3,radius: float,boost: bool) -> void:
	var hits:=nearby(at,radius,[],true).slice(0,8)
	var school:=skill_element("E")
	var evolved:=has(school+"E")
	var rewarded:=false
	var splashed: Array=[]
	for m in hits:
		var burning:bool=until(m,"warm_until")>f.clock
		var marked:bool=until(m,"scope_mark")>f.clock
		if marked: m.body.remove_meta("scope_mark")
		damage(m,42+(18 if boost else 0)+(28 if marked else 0),"E",root_id,school if COLORS.has(school) else "W")
		if marked: f.q_cd=maxf(0,f.q_cd-1.8)
		if not rewarded:
			charge(5,"E")
			rewarded=true
		if school=="F" and evolved and burning:
			viz.flare(center(m)-Vector3.UP*.45,Vector3.UP,2,.38,true)
			for other in nearby(center(m),3.6,[m]).slice(0,4):
				if other not in splashed:
					splashed.append(other)
					damage(other,32,"回燃",root_id,"F")
					heat(other,2,"燃烧",root_id)
		if m.hp<=0: continue
		pull(m,at,1.1)
		if m.kind!=4: f.stagger(m,.72 if boost or marked else .38)
		match school:
			"P": infect(m,root_id)
			"L":
				m.body.set_meta("conductor",f.clock+3)
				shock(m)
			"F": heat(m,2,"燃烧",root_id)
			"I":
				cold(m)
				if has("IB2"): cold(m)
			"W":
				wet(m)
				m.stun=maxf(m.stun,.18 if m.kind==4 else .55)
	match school:
		"P":
			pool(at,radius*.65,3,false,root_id)
			if evolved: zone(at,radius,1,.38,"spore",root_id)
		"L":
			if hits.size(): chain(hits.front(),root_id,false)
			if evolved: zone(at,radius+1.5,3,.60,"volt",root_id)
		"F": viz.flare(at+Vector3.UP*.2,Vector3.UP,2.6,.50,true)
		"I":
			if evolved: zone(at,radius,3,.42,"ice",root_id)
		"W":
			if evolved: zone(at,radius,5,.35,"vortex",root_id)
	viz.splash(at+Vector3.UP*.32,radius,COLORS.get(school,Visuals.RAIL))

func zone_tick(z: Dictionary) -> void:
	var victims:=nearby(z.at,z.r,[],true).slice(0,7)
	match z.kind:
		"spore":
			pool(z.at,z.r*.88,4,false,z.root)
			viz.splash(z.at+Vector3.UP*.45,z.r,GREEN)
		"ice": viz.ice_fan(z.at,z.r)
		"fire": viz.burning(z.at+Vector3.UP*.45)
	for i in victims.size():
		var m=victims[i]
		match z.kind:
			"fire":
				if until(m,"trail_tick")>f.clock: continue
				m.body.set_meta("trail_tick",f.clock+.45)
				heat(m,1,"燃烧",z.root)
				damage(m,12,"火墙",z.root,"F")
			"spore":
				infect(m,z.root)
				damage(m,38,"孢囊",z.root,"P")
			"volt":
				fx.arc_link(z.at+Vector3.UP*1.2,center(m))
				shock(m)
				damage(m,17,"落雷针",z.root,"L")
				chain(m,z.root,false)
				break
			"ice":
				cold(m)
				damage(m,12,"冰刺",z.root,"I")
			"vortex":
				wet(m)
				pull(m,z.at,.86)
				damage(m,8,"漩涡",z.root,"W")

func deploy_buoy(at: Vector3) -> void:
	if not has("D0"): return
	replace_mark(buoy)
	var spot:=at+Vector3.UP
	buoy={"at":spot,"base":at,"end":f.clock+6,"next":f.clock+1,"root":root_id,"count":0,"visual":viz.field_prop("volt",at,1)}

func field_e(a: Vector3,d: Vector3,boost: bool) -> void:
	var targets: Array
	if skill_element("E")=="H":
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
	deploy_buoy(f.hero.position)

func release_storm(a: Vector3,d: Vector3) -> bool:
	if f.ult<100 or not storm.is_empty(): return false
	var hit:=aim_floor(a,d,22)
	var target: Vector3=hit.get("position",f.hero.position+d*8)
	root_id+=1
	f.ult=0
	var type:=skill_element("X")
	storm={"at":target,"left":8 if type=="D" else 4,"next":f.clock,"root":root_id,"type":type,"drones":[]}
	if type=="D":
		for side in [-1,1]:
			var drone:Node3D=viz.field_prop("drone",f.hero.position+Vector3.UP*2,1)
			storm.drones.append(drone)
	no_charge_until=f.clock+(2.56 if type=="D" else 2.15)
	fx.sound("overdrive")
	return true

func storm_tick(a: Vector3,d: Vector3) -> void:
	var at: Vector3=storm.at
	var root:=int(storm.root)
	var picked:=nearby(at+Vector3.UP,15)
	if picked.is_empty(): picked=nearby(f.hero.position+Vector3.UP,18)
	var type:=str(storm.type)
	if not picked.is_empty() and type in ["I","P","L"]:
		at=picked.front().body.position
	match type:
		"D":
			var emitter:Node3D=storm.drones[int(storm.left)%2]
			var prey:=nearby(emitter.position,17)
			if is_scoped():
				var scoped=trace(f,a,d,26).mob
				if scoped!=null and solid(emitter.position,center(scoped)).is_empty(): prey=[scoped]
			if prey.size():
				viz.line(emitter.position,center(prey[0]),Visuals.RAIL,.21,.23)
				damage(prey[0],49,"护航",root,"W")
			return
		"O":
			var reach:=ray_length(a,d,32)
			viz.line(a,a+d*reach,Color("#ffe7a4"),.32,.23)
			for m in line_targets(a,d,reach,.26).slice(0,5):
				damage(m,120 if is_scoped() and weak(m,a,d) else 85,"齐射",root,"W")
			return
		"P":
			viz.line(at+Vector3.UP*5,at+Vector3.UP*.3,GREEN,.40,.22)
			pool(at,3.9 if has("PK") else 3.4,3.6,true,root)
		"L":
			var end:=at+Vector3.UP
			fx.arc_link(end+Vector3.UP*4.8,end)
			if picked.size():
				shock(picked[0])
				damage(picked[0],65,"雷暴",root)
				chain(picked[0],root,true)
			return
		"F": viz.flare(at+Vector3.UP*.18,Vector3.UP,4,.62,true)
		"I": viz.ice_fan(at,3.8)
		"W":
			var reach:=ray_length(a,d,30)
			viz.line(a,a+d*reach,Visuals.RAIL,1.25 if has("WK") else .92,.40)
			var pierced:=line_targets(a,d,reach,.83 if has("WK") else .64).slice(0,8 if has("WK") else 6)
			for index in pierced.size(): damage(pierced[index],96 if index==0 and has("WK") else 76,"水刀",root,"W")
			return
	for m in nearby(at,4.5 if nozzle=="F" else 3.8,[],true).slice(0,8):
		match nozzle:
			"P": infect(m,root)
			"F":
				pull(m,at,.8)
				heat(m,3 if has("FK") else 2,"燃烧",root)
			"I":
				if until(m,"shell")>f.clock: shatter(m,d,false,root,has("IK"))
				else:
					for j in 3: cold(m)
		damage(m,48 if nozzle=="P" else 55,"X",root)

func advance_skills(a: Vector3,d: Vector3) -> void:
	for z in zones.duplicate():
		if z.next>f.clock: continue
		zone_tick(z)
		z.left-=1
		z.next+=z.period
		if z.left<=0:
			z.visual.queue_free()
			zones.erase(z)
	if storm.size() and storm.type=="D":
		for i in storm.drones.size():
			var theta:float=f.clock*2.7+i*PI
			storm.drones[i].position=f.hero.position+Vector3(cos(theta)*1.5,2.1,sin(theta)*1.5)
	if storm.size() and storm.next<=f.clock:
		storm_tick(a,d)
		storm.left-=1
		storm.next=f.clock+(.32 if storm.type=="D" else .55)
		if storm.left<=0: clear_storm()

func clear_storm() -> void:
	for drone in storm.get("drones",[]): drone.queue_free()
	storm.clear()
