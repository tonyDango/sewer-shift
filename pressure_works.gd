extends RefCounted
const Art=preload("res://pressure_art.gd")
const Relic=preload("res://flood_relic.gd")
const TINT={"P":Color("#99de48"),"L":Color("#ffe658"),"I":Color("#85e6ff"),"F":Color("#ff8243"),"W":Color("#64e7e3")}
var relic:=Relic.new()
var active:Array[Dictionary]=[]

func begin(w,id:String,element:String,seconds:float,source:String,a:Vector3,d:Vector3) -> void:
	var visual:=Art.new()
	w.f.arena_content.add_child(visual)
	visual.configure(id,TINT.get(element,TINT.W))
	visual.position=a
	var duration:=seconds+(1.5 if source=="R" and relic.part=="intake" else 0.)
	active.append({"id":id,"element":element,"source":source,"art":visual,"start":a,"dir":d,"age":0.0,"period":0.0,"ttl":duration,"at":a,"home":a,"count":0,"visited":[],"prey":null,"root":w.root_id,"reloads":w.complete_reloads})

func stop() -> void:
	for effect in active:
		if is_instance_valid(effect.art): effect.art.queue_free()
	active.clear()

func has_source(source:String) -> bool:
	for e in active:
		if e.source==source: return true
	return false

func cast_r(w,a:Vector3,d:Vector3) -> bool:
	if relic.form=="" or w.f.clock<relic.ready_at or has_source("R"): return false
	var element:String=w.Builds.mutation(w.f.stacks,"X")
	if element not in TINT: element=w.nozzle
	relic.ready_at=w.f.clock+float(Relic.FORMS[relic.form][3])
	w.root_id+=1
	begin(w,relic.form,element,5.8,"R",a,d)
	w.fx.sound("overdrive")
	return true

func status(w,m,el:String,root:int) -> void:
	if m.hp<=0: return
	match el:
		"P": w.infect(m,root)
		"I": w.cold(m)
		"F": w.heat(m,2 if w.has("FK") else 1,"燃烧",root)
		"L": w.shock(m)
		_: w.wet(m)

func impact(w,e:Dictionary,list:Array,power:float) -> void:
	for m in list:
		if m.hp<=0: continue
		w.damage(m,power,e.source,e.root,e.element)
		status(w,m,e.element,e.root)

func pick(w,e:Dictionary,a:Vector3,d:Vector3,rad:float):
	var aimed=w.trace(w.f,a,d,rad,.27).mob if w.is_scoped() else null
	if aimed!=null: return aimed
	var origin:Vector3=e.at if e.at.y>.4 else e.at+Vector3.UP*1.45
	var near:Array=w.nearby(origin,rad)
	for m in near:
		if m not in e.visited: return m
	return near.front() if near.size() else null

func tick(w,dt:float,a:Vector3,d:Vector3) -> void:
	for e in active.duplicate():
		var hero:Vector3=w.f.hero.position
		e.age+=dt
		e.period-=dt
		var radius:float=(1.28 if e.source=="R" and relic.part=="intake" else 1.)
		match str(e.id):
			"cyclone":
				var forward:Vector3=w.f._view_direction()
				var eye:Vector3=hero+Vector3.UP*1.45
				var gap:float=maxf(0.,w.ray_length(eye,forward,5.4)-.5)
				e.at=e.at.lerp(hero+forward*gap,minf(1.,dt*7.))
				e.at.y=0.
			"rails","LX","FX","IX","DX","furnace": e.at=hero
			"serpent","PX","PE":
				if e.prey==null or e.prey.hp<=0 or not is_instance_valid(e.prey.body) or e.prey in e.visited: e.prey=pick(w,e,a,d,22)
				var dest:Vector3=w.center(e.prey) if e.prey!=null else hero+d*5.+Vector3.UP*1.6
				var old:Vector3=e.at
				var next:Vector3=old.move_toward(dest,dt*(17. if e.id=="serpent" else 14.))
				var cover:Dictionary=w.solid(old,next)
				if not cover.is_empty():
					e.prey=null
					next=old.move_toward(hero+Vector3.UP*2.,dt*4.)
				e.at=next
				if e.id=="serpent" and old.distance_squared_to(next)>.00001:
					var dir:=old.direction_to(next)
					if absf(dir.y)<.99: e.art.basis=Basis.looking_at(dir,Vector3.UP,true)
			"WE","WX":
				var returning:bool=e.age>e.ttl*.56
				var direction:Vector3=e.at.direction_to(hero+Vector3.UP*1.35) if returning else e.dir
				var end:Vector3=e.at+direction*dt*(13. if e.id=="WX" else 18.)
				var wall:Dictionary=w.solid(e.at,end)
				if wall.is_empty(): e.at=end
				elif not returning: e.age=maxf(e.age,e.ttl*.56)
				if absf(direction.y)<.99 and direction.length()>.01: e.art.basis=Basis.looking_at(direction,Vector3.UP,true)
			"bell":
				var cycle:=fmod(float(e.age),1.62)
				if cycle<dt or e.count==0:
					var crowd:Array=w.nearby(hero+Vector3.UP,24)
					var best:=-1
					for m in crowd.slice(0,8):
						var n:int=w.nearby(w.center(m),4.5).size()
						if n>best:
							best=n
							e.home=w.center(m)
				e.at=Vector3(e.home.x,7.5*(1.-smoothstep(.34,1.05,cycle))+.28,e.home.z)
		e.art.position=e.at
		e.art.animate(dt,5.*radius if e.id=="rails" else (3.1 if e.id=="IX" else 1.7))
		if e.period<=0:
			e.period=.24
			e.count+=1
			_pulse(w,e,a,d,hero,radius)
			if e.source=="R" and e.count%2==0:
				var rim:=Vector3.RIGHT.rotated(Vector3.UP,e.age*3.)*2.2
				var core:Vector3=e.at+Vector3.UP*1.6
				match str(e.element):
					"F": w.viz.flare(core+rim,(Vector3.UP+rim*.22).normalized(),2.2,.25,true)
					"I": w.viz.needle(core+rim,core+rim*1.35+Vector3.UP*1.7,true)
					"L": w.fx.arc_link(core+rim,core-rim+Vector3.UP*2.)
					"P": w.viz.splash(core+rim,.85,TINT.P)
		if e.source=="R" and relic.part=="intake":
			for drop in w.f.drops:
				if drop.body.position.distance_squared_to(hero)<121: drop.magnet=true
		if e.age>=e.ttl:
			if e.source=="R" and relic.part=="reverb":
				var center:Vector3=e.at+Vector3.UP
				w.viz.nova(center,7.,TINT[e.element])
				for m in w.nearby(center,7.):
					w.damage(m,230 if w.until(m,"poison")>w.f.clock or w.until(m,"warm_until")>w.f.clock else 145,"R",e.root,e.element)
			e.art.queue_free()
			active.erase(e)

func _pulse(w,e:Dictionary,a:Vector3,d:Vector3,hero:Vector3,r:float) -> void:
	var c:Color=TINT.get(e.element,TINT.W)
	var origin:=hero+Vector3.UP*1.45
	match str(e.id):
		"beam","OX":
			var focused:bool=e.id=="OX"
			var reach:float=w.ray_length(a,d,38. if focused else 29.)
			w.viz.line(a,a+d*reach,c,.82 if focused else .62,.29)
			w.viz.line(a,a+d*reach,Color("#f0ffff"),.23,.28)
			if reach>1.: w.fx.spray(a+d*reach,-d,.6,3)
			var hit:Array=w.line_targets(a,d,reach,1.15 if focused else .64)
			for m in hit.slice(0,8):
				w.damage(m,65 if focused and w.is_scoped() and w.weak(m,a,d) else 32,"X",e.root,"W")
				w.wet(m)
		"WX","WE":
			var at:Vector3=e.at
			w.viz.splash(at,2.4,c)
			var hits:Array=w.nearby(at,(5.7 if w.has("WK") else 4.4) if e.id=="WX" else 2.95)
			impact(w,e,hits,47 if e.id=="WX" else 27)
			if e.id=="WX" and w.has("WK") and hits.size(): impact(w,e,[hits[0]],18)
			for m in hits:
				if m.kind!=4: m.shove+=e.dir*5.
		"PX","PE","serpent":
			var radius:float=(4.2 if e.id=="serpent" else 3.3)*r
			var targets:Array=w.nearby(e.at,radius)
			if targets.is_empty(): return
			var m=targets.front()
			if e.prey in targets: m=e.prey
			e.visited.append(m)
			if e.visited.size()>4: e.visited.pop_front()
			w.viz.splash(e.at,radius,c)
			impact(w,e,targets.slice(0,8),75 if e.id=="serpent" else 33)
			if e.id=="PX" and e.count%3==1:
				var floor_hit:Dictionary=w.surface(Vector3(e.at.x,.32,e.at.z))
				if floor_hit.size(): w.pool(floor_hit.position,3. if w.has("PK") else 1.9,3.6 if w.has("PK") else 2.2,true,e.root)
			e.prey=null
		"IX":
			var targets:Array=w.nearby(origin,9.)
			for m in targets:
				w.viz.needle(origin,w.center(m),true)
				if w.until(m,"shell")>w.f.clock and e.count%3==0: w.shatter(m,d,false,e.root,true)
				else: w.cold(m)
			impact(w,e,targets,20)
		"DX","LX":
			var picked:Array=w.nearby(origin,16.)
			if picked.is_empty(): return
			var lead=pick(w,e,a,d,22)
			if lead==null: lead=picked.front()
			if e.id=="LX" and w.has("LK"): w.chain(lead,e.root,true)
			var at:Vector3=e.art.moving[e.count%2].global_position if e.id=="DX" else origin
			for m in ([lead] if e.id=="DX" else [lead]+w.nearby(w.center(lead),8.,[lead]).slice(0,4)):
				w.fx.arc_link(at,w.center(m))
				impact(w,e,[m],35)
				at=w.center(m)
		"FX","furnace":
			var wide:float=(9. if e.id=="furnace" else 7.8)*r
			var heading:=Vector3.FORWARD.rotated(Vector3.UP,e.age*2.8)
			var scorched:Array=w.nearby(origin,2.15*r)
			for side in [-1,1]:
				var dir:Vector3=heading*side
				w.viz.flare(origin,dir,w.ray_length(origin,dir,wide),.48,true)
				for target in w.cone(origin,dir,wide,80,10):
					if target not in scorched: scorched.append(target)
			impact(w,e,scorched,72 if e.id=="furnace" else 46)
			if e.id=="furnace" and e.reloads!=w.complete_reloads:
				e.reloads=w.complete_reloads
				w.viz.nova(origin,wide,c)
				impact(w,e,w.nearby(origin,wide),150)
		"cyclone":
			for m in w.nearby(origin,11.5*r):
				if w.f.guest(): w.f.coop.control("vortex",m,e.at,.34)
				m.vortex_center=e.at
				m.vortex_until=w.f.clock+.34
				if m.kind!=4: w.f.stagger(m,.38)
				w.viz.line(w.center(m),e.at+Vector3.UP*3,c,.055,.22)
				impact(w,e,[m],34)
		"rails":
			var p:Vector3=e.art.moving[0].global_position
			var q:Vector3=e.art.moving[1].global_position
			w.fx.arc_link(p,q)
			for m in w.nearby(origin,9.*r):
				var near:=Geometry3D.get_closest_point_to_segment(w.center(m),p,q)
				if near.distance_to(w.center(m))<2.2*r+m.size:
					impact(w,e,[m],88)
		"bell":
			if e.at.y>.7 or e.get("last_bell",-1)==floori(e.age/1.62): return
			e.last_bell=floori(e.age/1.62)
			var at:Vector3=e.at+Vector3.UP*.8
			w.viz.nova(at,6.1*r,c)
			for m in w.nearby(at,6.1*r):
				if w.until(m,"shell")>w.f.clock: w.shatter(m,d,false,e.root,true)
				if m.kind!=4: w.f.stagger(m,1.2)
				impact(w,e,[m],195)
