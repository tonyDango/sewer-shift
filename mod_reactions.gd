extends RefCounted

const Branches = preload("res://mod_tree.gd")
var by_event:Dictionary={}
var ready:Dictionary={}
var sample_xp:=0
var busy:=false
var timers:Dictionary={}

func equip(id:String) -> void:
	if not Branches.nodes.has(id): return
	var cue:String=Branches.nodes[id].event
	if not by_event.has(cue): by_event[cue]=[]
	if id not in by_event[cue]: by_event[cue].append(id)

func pickup(w,value:int) -> void:
	if not by_event.has("pick"): return
	sample_xp+=value
	if sample_xp>=12:
		sample_xp%=12
		trigger(w,"pick")

func hit(w,shot:Dictionary,m) -> void:
	if by_event.is_empty(): return
	var point:Vector3=w.center(m)
	var distance:float=point.distance_to(w.f.hero.position+Vector3.UP)
	if shot.focus: trigger(w,"scope",point)
	if shot.get("last",false): trigger(w,"last",point)
	if distance<=5.: trigger(w,"close",point)
	elif distance>=10.: trigger(w,"far",point)
	if w.f.hp<w.f.max_hp*.4: trigger(w,"low",point)

func trigger(w,cue:String,point:=Vector3.INF) -> void:
	if busy or not by_event.has(cue) or w.f.hp<=0: return
	var at:Vector3=point if point.is_finite() else w.f.hero.position+Vector3.UP
	busy=true
	for id:String in by_event[cue]:
		if float(ready.get(id,-1.))>w.f.clock: continue
		var node:Dictionary=Branches.nodes[id]
		if node.cost=="water":
			if w.ammo<3: continue
			w.ammo-=3
		elif node.cost=="pressure":
			if w.f.ult<6: continue
			w.f.ult-=6
		ready[id]=w.f.clock+float(Branches.REST.get(cue,1.0))
		for action:String in node.effects: apply(w,action,at,id)
		w.log_event("branch",{"id":id,"cue":cue})
	busy=false

func apply(w,action:String,at:Vector3,id:String) -> void:
	var origin:Vector3=w.f.hero.position+Vector3.UP*1.35
	var dir:Vector3=w.sight(w.muzzle()) if at.distance_squared_to(origin)<2. else origin.direction_to(at)
	var power:float=[0.,0.,17.,24.,32.][Branches.nodes[id].layer]
	var name:String=Branches.nodes[id].name
	match action:
		"hatch":
			w.works.begin(w,"PE","P",2.8,"branch",at,dir)
			var hatched:=0
			for gel in w.pools.duplicate():
				if gel.at.distance_squared_to(at)>144.0 or not w.solid(at,gel.at+Vector3.UP*.3).is_empty(): continue
				w.works.begin(w,"PE","P",2.8,"branch",gel.at+Vector3.UP,dir)
				gel.visual.queue_free()
				w.pools.erase(gel)
				hatched+=1
				if hatched>=2: break
		"crosswake":
			for side in [-1,1]:
				var angle:float=side*.32
				w.works.begin(w,"WE","W",1.65,"branch",origin,dir.rotated(Vector3.UP,angle))
		"nightshift":
			w.works.begin(w,"DX","L",6.,"branch",origin,dir)
		"iceguard","storm","fireline":
			var length:float={"iceguard":3.,"storm":4.,"fireline":2.4}[action]
			timers[action]={"until":w.f.clock+length,"next":w.f.clock,"at":origin,"seen":[],"name":name}
		"feed": w.ammo=mini(w.capacity,w.ammo+3)
		"cool": w.f.e_cd=maxf(0.,w.f.e_cd-2.)
		"step": w.f.q_cd=maxf(0.,w.f.q_cd-2.)
		"stride": w.mod_times.stride=w.f.clock+2.8
		"lens": w.prepared_focus=true
		"charge": w.charge(6,name)
		"siphon": w.collect_along(w.f.hero.position,w.f.hero.position,9.0)
		"guard":
			w.guard_buffer=maxf(w.guard_buffer if w.guard_end>w.f.clock else 0.,17.)
			w.guard_end=maxf(w.guard_end,w.f.clock+2.8)
		"brace":
			if w.active("recover"):
				var heal:float=minf(4.,w.recoverable)
				w.f.hp=minf(w.f.max_hp,w.f.hp+heal)
				w.recoverable-=heal
		"gel":
			var ground:Dictionary=w.surface(at)
			if not ground.is_empty(): w.pool(ground.position,2.45,3.,false,w.root_id)
		"spore","drone","bore":
			var form:String={"spore":"PE","drone":"DX","bore":"WE"}[action]
			var element:String={"spore":"P","drone":"L","bore":"W"}[action]
			w.works.begin(w,form,element,2.4 if action!="bore" else 1.35,"branch",at,dir)
		"pierce","icicle":
			var reach:float=w.ray_length(origin,dir,24.)
			if action=="pierce": w.viz.line(origin,origin+dir*reach,w.Visuals.RAIL,.16,.23)
			else: w.viz.needle(origin,origin+dir*reach,true)
			for m in w.line_targets(origin,dir,reach,.6).slice(0,4):
				w.damage(m,power*1.4,name,w.root_id,"W" if action=="pierce" else "I")
				if action=="icicle": w.cold(m)
		"harpoon":
			var caught:Array=w.line_targets(origin,dir,22.,.85)
			if not caught.is_empty():
				var prey=caught.front()
				w.viz.line(origin,w.center(prey),w.Visuals.RAIL,.12,.35)
				w.pull(prey,w.f.hero.position,4.)
				w.damage(prey,power,name,w.root_id,"W")
		"torch":
			w.viz.flare(origin,dir,w.ray_length(origin,dir,9.),.5,true)
			for m in w.cone(origin,dir,9.,72.,5):
				w.heat(m,2,name,w.root_id)
				w.damage(m,power,name,w.root_id,"F")
		"mirror":
			for i in range(w.f.shots.size()-1,-1,-1):
				var b:Dictionary=w.f.shots[i]
				if not b.get("intercepted",false) and b.body.position.distance_squared_to(origin)<36 and w.solid(origin,b.body.position).is_empty():
					w.viz.needle(origin,b.body.position,true)
					b.intercepted=true
					b.body.hide()
			for m in w.nearby(origin,9.).slice(0,3):
				w.viz.needle(origin,w.center(m),true)
				w.damage(m,power,name,w.root_id,"I")
				w.cold(m)
		"rot","ignite":
			var toxin:=action=="rot"
			var key:="poison" if toxin else "warm_until"
			for carrier in w.nearby(at,8.):
				if w.until(carrier,key)<=w.f.clock: continue
				var center:Vector3=w.center(carrier)
				w.viz.nova(center,4.,w.GREEN if toxin else w.Visuals.FLAME)
				for m in w.nearby(center,4.).slice(0,6):
					w.damage(m,power*2.,name,w.root_id,"P" if toxin else "F")
					if toxin: w.infect(m,w.root_id)
					else: w.heat(m,1,name,w.root_id)
				break
		"arc":
			var nearest:Array=w.nearby(at,9.)
			if nearest.size():
				w.fx.arc_link(origin,w.center(nearest[0]))
				w.chain(nearest[0],w.root_id,false)
		_:
			var nearby:Array=w.nearby(at,6.).slice(0,4)
			if action=="hammer": w.viz.splash(at,4.,w.Visuals.RAIL)
			for m in nearby:
				match action:
					"infect":
						w.viz.splash(w.center(m),.65,w.GREEN)
						w.infect(m,w.root_id)
					"ember":
						w.viz.flare(w.center(m),Vector3.UP,1.35,.3,true)
						w.heat(m,2,name,w.root_id)
					"spark","coil":
						w.fx.arc_link(at+Vector3.UP*.35,w.center(m))
						w.damage(m,power,name,w.root_id,"L")
						w.shock(m)
						if action=="coil" and m.kind!=4: m.shove+=at.direction_to(w.center(m))*5.
					"frost","fracture":
						w.viz.needle(at+Vector3.UP*.65,w.center(m),false)
						if action=="fracture" and w.until(m,"shell")>w.f.clock: w.shatter(m,dir,false,w.root_id)
						else: w.cold(m)
					"wet":
						w.viz.splash(w.center(m),.65,w.Visuals.RAIL)
						w.wet(m)
					"tow":
						w.viz.line(at+Vector3.UP*.25,w.center(m),w.Visuals.RAIL,.09,.23)
						w.pull(m,at,1.8)
					"hammer":
						w.damage(m,power*1.25,name,w.root_id,"W")
						if m.kind!=4: m.shove+=at.direction_to(w.center(m))*7.


func tick(w) -> void:
	for key:String in timers.keys():
		var t:Dictionary=timers[key]
		if w.f.clock>=t.until:
			timers.erase(key)
			continue
		if w.f.clock<t.next: continue
		var origin:Vector3=w.f.hero.position+Vector3.UP*1.4
		match key:
			"fireline":
				t.next=w.f.clock+.29
				var candidates:Array=w.nearby(t.at,10.,t.seen)
				if candidates.is_empty(): continue
				var m=candidates.front()
				var at:Vector3=w.center(m)
				w.viz.flare(t.at,t.at.direction_to(at),maxf(.4,t.at.distance_to(at)),.24,true)
				w.damage(m,47,t.name,w.root_id,"F")
				w.heat(m,3,t.name,w.root_id)
				t.seen.append(m)
				t.at=at
			"iceguard":
				t.next=w.f.clock+.12
				for i in range(w.f.shots.size()-1,-1,-1):
					var shot:Dictionary=w.f.shots[i]
					var at:Vector3=shot.body.position
					if shot.get("intercepted",false) or origin.distance_squared_to(at)>36. or not w.solid(origin,at).is_empty(): continue
					shot.intercepted=true
					shot.body.hide()
					w.viz.needle(origin,at,true)
					var near:Array=w.nearby(at,15.)
					if near.size():
						w.viz.needle(at,w.center(near[0]),true)
						w.damage(near[0],46,t.name,w.root_id,"I")
						w.cold(near[0])
			"storm":
				t.next=w.f.clock+.65
				var close:Array=w.nearby(origin,11.)
				for m in close.slice(0,4):
					w.viz.splash(w.center(m),.6,w.Visuals.RAIL)
					w.wet(m)
				if close.size(): w.chain(close.front(),w.root_id,false)
