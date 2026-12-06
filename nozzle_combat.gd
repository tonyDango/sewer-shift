extends "res://water_geometry.gd"

const Tuning=preload("res://water_builds.gd").PARAMS
const Visuals = preload("res://element_fx.gd")
const GREEN := Color("#99db54")
var nozzle: String
var no_charge_until := -1.0
var fx: Node3D
var viz: Node3D
var pools := []
var rounds := []
var echoes := []
var gate := {}
var buoy := {}
var root_id := 0
var shot_events := []
var damage_totals := {}
var run_log: FileAccess
var interaction := -10.0
var last_perfect := -10.0
var tick_index := 0
var hit_flash := 0.0
var kill_flash := 0.0
var pulse_left := 0
var electric := 0
var jw_ready := 0.0

func has(id: String) -> bool:
	return f.stacks.has(id)

func log_event(event: String,fields: Dictionary) -> void:
	if run_log:
		fields["event"]=event
		fields["t"]=snappedf(f.clock,.0001)
		run_log.store_line(JSON.stringify(fields))

func charge(amount: float,reason: String) -> void:
	if pulse_left>0 or f.clock<no_charge_until or f.ult>=100: return
	var before: float=f.ult
	f.ult=minf(100,f.ult+amount)
	if reason!="交战": log_event("pressure",{"from":reason,"delta":f.ult-before})

func direct_pressure(cost: int) -> void:
	interaction=f.clock
	while shot_events.size() and shot_events[0][0]<=f.clock-1: shot_events.pop_front()
	var used := 0.0
	for e in shot_events: used+=e[1]
	var add := clampf(.35*cost,0,2-used)
	if pulse_left==0 and add>0:
		shot_events.append([f.clock,add])
		charge(add,"主射")

func damage(m,amount: float,source: String,root: int,element: String="") -> void:
	if m.hp<=0: return
	var actual := minf(amount,m.hp)
	damage_totals[source]=damage_totals.get(source,0.0)+actual
	viz.hit(m.body)
	f._hit(m,amount,Vector3.ZERO,false)
	if m.hp<=0: log_event("death",{"root":root,"target":m.body.get_meta("spawn_id",0),"kind":m.kind,"position":str(m.body.position),"source":source})
	log_event("hit",{"root":root,"target":m.body.get_meta("spawn_id",0),"source":source,"damage":actual,"lethal":m.hp<=0})
	hit_flash=.16
	if m.hp<=0: kill_flash=.24
	fx.confirm_hit(m.hp<=0,source in ["燃烧","毒池","余毒","火墙"],nozzle if element.is_empty() else element)

func marker(at: Vector3,radius: float,color: Color,ball:=false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	if ball:
		var s:=SphereMesh.new()
		s.radius=radius
		s.height=radius*2
		s.radial_segments=12
		s.rings=6
		mesh.mesh=s
	else:
		var ring:=TorusMesh.new()
		ring.outer_radius=radius
		ring.inner_radius=maxf(.01,radius-.07)
		ring.rings=40
		ring.ring_segments=6
		mesh.mesh=ring
	mesh.material_override=viz._material(color)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(mesh)
	mesh.position=at
	return mesh

func replace_mark(record: Dictionary) -> void:
	if record.has("visual") and is_instance_valid(record.visual): record.visual.queue_free()
	record.clear()

func pool(at: Vector3,r: float,life: float,ult: bool,root: int) -> void:
	var group := pools.filter(func(p): return p.ult==ult)
	if group.size()>=(3 if ult else 4):
		group[0].visual.queue_free()
		pools.erase(group[0])
	var now: float=f.clock
	pools.append({"at":at,"radius":r,"start":now,"end":now+life,"limit":now+life+1.5,"extended":false,"ult":ult,"root":root,"visual":viz.gel(at,r)})
	viz.splash(at,r,GREEN)

func infect(m,root: int) -> void:
	if m.hp<=0: return
	if until(m,"warm_until")>f.clock: react(m,"毒爆","F")
	m.body.set_meta("poison",f.clock+2.1)
	m.body.set_meta("poison_source",root)

func wet(m) -> void:
	if m.hp>0: m.body.set_meta("wet",f.clock+3.0)

func react(m,kind: String,element: String) -> void:
	if m.hp<=0 or until(m,"reaction_cd")>f.clock: return
	m.body.set_meta("reaction_cd",f.clock+2.5)
	var at:=center(m)
	viz.splash(at,2.8,{"F":Visuals.FLAME,"I":Visuals.ICE,"L":Visuals.ELECTRIC}[element])
	for other in nearby(at,2.8).slice(0,4):
		damage(other,28 if other==m else 17,kind,root_id,element)
	charge(2,"元素反应")

func shock(m) -> void:
	if m.hp>0 and m.kind!=4 and until(m,"jolt_rest")<=f.clock:
		f.stagger(m,.40)
		m.body.set_meta("jolt_rest",f.clock+2.3)
	if m.hp<=0: return
	viz.discharge(m.body,center(m),m.size*.83)
	if until(m,"wet")>f.clock: react(m,"导电","L")

func heat(m,n: int,source: String,root: int) -> void:
	if m.hp<=0: return
	if until(m,"poison")>f.clock: react(m,"毒爆","F")
	elif until(m,"shell")>f.clock or until(m,"cold_until")>f.clock: react(m,"冷热冲击","I")
	if m.hp<=0: return
	var layers: Array=m.body.get_meta("heat",[]) if m.body.has_meta("heat") else []
	for i in mini(n,3-layers.size()): layers.append([source,root])
	m.body.set_meta("heat",layers)
	m.body.set_meta("warm_until",f.clock+2)
	viz.burning(center(m))

func until(m,key: String) -> float:
	return float(m.body.get_meta(key,-10.0))

func cold(m) -> void:
	if m.hp<=0 or until(m,"immune")>f.clock or until(m,"shell")>f.clock: return
	if until(m,"warm_until")>f.clock: react(m,"冷热冲击","I")
	if m.hp<=0: return
	var n:=int(m.body.get_meta("cold",0))+1 if until(m,"cold_until")>=f.clock else 1
	m.body.set_meta("cold_until",f.clock+3)
	m.body.set_meta("cold",n)
	if n<3: return
	var heavy: bool=m.kind in [2,6]
	var window:=float(Tuning.IB.shell) if has("IB") and m.kind!=4 else 1.2
	var stop:=.2 if m.kind==4 else (.55 if heavy else window)
	m.body.set_meta("cold",0)
	m.body.set_meta("shell",f.clock+window)
	m.body.set_meta("extended_shell",false)
	m.body.set_meta("immune",f.clock+stop+(2.5 if m.kind==4 else (1.8 if heavy else 1.2)))
	m.stun=maxf(m.stun,stop)
	viz.ice_shell(m.body,m.size,window)

func shatter(m,heading: Vector3,focused: bool,root: int,ult:=false) -> void:
	var at := center(m)
	m.body.set_meta("shell",-10)
	if m.stun>0 or m.kind not in [2,4,6]:
		m.body.set_meta("immune",f.clock+(2.5 if m.kind==4 else (1.8 if m.kind in [2,6] else 1.2)))
	m.stun=0
	viz.break_shell(m.body)
	fx.sound("shatter")
	damage(m,Tuning.IK.damage if ult else Tuning.I0.shatter,"泄洪碎冰" if ult else "碎冰",root,"I")
	if has("IA"):
		for other in nearby(at,float(Tuning.IK.radius) if has("IK") and m.kind!=4 else float(Tuning.IA.radius),[m]).slice(0,3): damage(other,Tuning.IA.damage,"飞屑",root,"I")
	if focused and has("IA2"):
		for other in line_targets(at,heading,Tuning.IA2.reach,.12,[m]).slice(0,Tuning.IA2.limit): damage(other,Tuning.IA2.damage,"排屑",root,"I")
	if focused and has("JI"):
		for other in nearby(at,Tuning.JI.range,[m]).slice(0,1): damage(other,Tuning.JI.damage,"联动",root,"I")

func chain(first,root: int,ultimate: bool) -> void:
	shock(first)
	var visited := [first]
	var previous=first
	var relayed:=false
	var amounts:=([38,26,Tuning.LK.third] if has("LK") else [38,26]) if ultimate else [Tuning.L0.first,Tuning.L0.second]
	for i in amounts.size():
		var at:=center(previous)
		var radius:=6.0 if ultimate else (float(Tuning.LA.range) if i==0 and has("LA") else float(Tuning.L0.range))
		var candidates:=nearby(at,radius+(1.5 if i==0 and not ultimate else 0.0),visited)
		if i==0 and not ultimate:
			candidates=candidates.filter(func(m): return center(m).distance_to(at)<=radius or until(m,"conductor")>=f.clock)
		if candidates.is_empty() and not ultimate and not relayed and has("LA2") and gate.size():
			var relay: Vector3=gate.at+Vector3.UP*.8
			if relay.distance_to(at)<=5 and solid(at,relay).is_empty():
				candidates=nearby(relay,5,visited)
				if candidates.size():
					fx.arc_link(at,relay)
					at=relay
					relayed=true
		if candidates.is_empty():
			if i==0 and (not ultimate or has("LK")):
				damage(first,Tuning.LK.isolated if ultimate else (Tuning.LB.isolated if has("LB") else Tuning.L0.isolated),"泄洪回击" if ultimate else "回击",root,"L")
				viz.nova(at,.65,Visuals.ELECTRIC)
			break
		var next=candidates[0]
		fx.arc_link(at,center(next))
		shock(next)
		damage(next,amounts[i],"泄洪电弧" if ultimate else "电弧",root,"L")
		visited.append(next)
		previous=next

func slow(m) -> float:
	var amount:=.2 if until(m,"sticky")>=f.clock else 0.0
	if until(m,"cold_until")>f.clock: amount=maxf(amount,.15*int(m.body.get_meta("cold",0)))
	if gate.size() and m.body.position.distance_to(gate.at)<=3.2 and accessible(m.body.position,gate.at):
		amount=maxf(amount,.25)
	return 1.0-minf(amount,.15 if m.kind==4 else (.30 if m.kind in [2,6] else .45))

func advance_payloads(dt: float) -> void:
	for b in rounds.duplicate():
		var hit:=flight_step(b,dt)
		b.visual.position=b.at
		if hit.size():
			var victim=hit.get("mob")
			if victim!=null:
				apply_direct(victim,b.shot,25,1.0)
				infect(victim,b.shot.root)
				qualified(b.shot,victim)
			var floor_hit:=surface(hit.position)
			if floor_hit.size(): pool(floor_hit.position,float(Tuning.P0.radius)+(float(Tuning.PA.extra) if has("PA") else 0.0),Tuning.P0.life,false,b.shot.root)
			else: fx.spray(hit.position,Vector3.UP,.6,5)
			b.visual.queue_free()
			rounds.erase(b)
	for echo in echoes.duplicate():
		if f.clock>=echo.time:
			var target:=line_targets(echo.a,echo.d,30).slice(0,1)
			viz.line(echo.a,echo.a+echo.d*ray_length(echo.a,echo.d,30),Visuals.RAIL,.035)
			if target.size(): damage(target[0],Tuning.OK.damage,"校准",echo.root)
			echoes.erase(echo)
	for m in f.mobs:
		if m.hp<=0: continue
		var active: Dictionary={}
		for p in pools:
			if p.end+.00001<f.clock or p.at.distance_squared_to(m.body.position)>p.radius*p.radius or not accessible(p.at,m.body.position): continue
			if active.is_empty() or p.ult: active=p
		if active.size():
			infect(m,active.root)
			if f.clock-until(m,"last_pool")>=.5: m.body.set_meta("dwell",f.clock-dt)
			m.body.set_meta("last_pool",f.clock)
			if has("PB"): m.body.set_meta("sticky",f.clock+Tuning.PB.linger)
		if floori((f.clock+.00001)*2)>tick_index:
			if active.size():
				var bonus:=int(Tuning.PB2.bonus) if has("PB2") and f.clock-until(m,"dwell")>=float(Tuning.PB2.dwell)-.00001 else 0
				damage(m,(12 if active.ult else int(Tuning.P0.tick))+bonus,"泄洪毒池" if active.ult else "毒池",active.root,"P")
			elif until(m,"poison")>=f.clock:
				damage(m,6,"余毒",int(m.body.get_meta("poison_source",0)),"P")
			if until(m,"warm_until")+.00001>=f.clock and m.body.has_meta("heat"):
				for layer in m.body.get_meta("heat"): damage(m,Tuning.F0.burn,layer[0],layer[1],"F")
		if m.body.has_meta("heat") and until(m,"warm_until")+.00001<f.clock: m.body.remove_meta("heat")
	tick_index=floori((f.clock+.00001)*2)
	for p in pools.duplicate():
		if p.end+.00001<f.clock:
			p.visual.queue_free()
			pools.erase(p)
	if gate.size() and gate.end<f.clock: replace_mark(gate)
	if buoy.size():
		if buoy.next<=f.clock+.00001 and buoy.next<=buoy.end+.00001:
			buoy.next+=.65
			var picks:=nearby(buoy.at,Tuning.D0.radius)
			if has("DA") and is_scoped():
				var m=trace(f,aim_origin,aim_direction,30).mob
				if m!=null and center(m).distance_to(buoy.at)<=float(Tuning.DA.range) and solid(buoy.at,center(m)).is_empty(): picks=[m]
			if picks.size():
				var m=picks[0]
				buoy.count+=1
				viz.line(buoy.at,center(m),Visuals.RAIL,.045)
				damage(m,16,"设备",buoy.root,"W")
				if has("DZ") and buoy.count%2==0:
					var origin:=center(m)
					for neighbor in nearby(origin,5,[m]).slice(0,int(f.stacks.DZ)):
						viz.line(origin,center(neighbor),Visuals.RAIL,.095,.18)
						damage(neighbor,23,"跨接浮标",buoy.root,"W")
						origin=center(neighbor)
				if has("DK") and buoy.count%int(Tuning.DK.every)==0:
					m.body.set_meta("buoy_mark",f.clock+2)
					fx.show_mark(m.body,m.size,2)
		if buoy.end+.00001<f.clock: replace_mark(buoy)

func flight_step(b: Dictionary,dt: float,_preview:=false) -> Dictionary:
	var a: Vector3=b.at
	var max_step:=minf(dt,1.6-b.age)
	var horizontal:=Vector2(b.v.x,b.v.z).length()
	if horizontal>0: max_step=minf(max_step,(b.limit-b.travel)/horizontal)
	var next: Vector3=a+b.v*max_step-Vector3.UP*7.5*max_step*max_step
	var delta:=next-a
	var fraction:=travel(a,next,sphere)
	var len:=delta.length()
	var nearest:=len*fraction
	var victim=null
	if len>.000001:
		for m in f.mobs:
			if m.hp<=0: continue
			var t:=Target.hit_distance(m.body,a,delta/len,.18)
			if t>=0 and t<nearest:
				nearest=t
				victim=m
	b.at=a+delta.normalized()*nearest
	b.v.y-=15*max_step
	b.age+=max_step
	b.travel+=horizontal*max_step
	if victim!=null or fraction<.99999 or b.age>=1.59999 or b.travel>=b.limit-.00001:
		return {"position":b.at,"mob":victim}
	return {}

func projectile(a: Vector3,d: Vector3,ads: bool) -> Dictionary:
	return {"at":a,"v":d*(20 if ads else 17),"age":0.0,"limit":22 if ads else 18,"travel":0.0}

# Implemented by the gun controller, also used on delayed projectile impact.
func apply_direct(_m,_shot: Dictionary,_base: float,_pierce: float) -> void: pass
func qualified(_shot: Dictionary,_m) -> void: pass
func is_scoped() -> bool: return false
