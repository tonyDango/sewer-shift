extends RefCounted
const Cast=preload("res://cast.gd")
const Moves=preload("res://enemy_moves.gd")
var pending: Array[Dictionary]=[]
var tethers:Array[Dictionary]=[]
const AMBER:=Color("#ffb944")
const ACID:=Color("#c1dd4b")
const MED:=Color("#7ce9bc")

func reset() -> void:
	pending.clear()
	tethers.clear()

func launch(f,m,beat:Array,power:float) -> bool:
	match str(m.move.get("tech","")):
		"sluice":
			# Alternate the gap between the centre and the flanks.
			var start:Vector3=f.SurvivalTarget.mouth(m.body)
			var aim:Vector3=m.attack_dir.slide(Vector3.UP).normalized()
			for i in range(-4,5):
				if (i==0 and m.beat_index==0) or (absi(i)==2 and m.beat_index>0): continue
				var ray:=aim.rotated(Vector3.UP,i*.225)
				var tip:=start+ray*maxf(4.,m.origin.distance_to(m.target))
				tip.y=1.03
				f._spawn_shot(start,start.direction_to(tip),8.2,power,m)
			return true
		"vespers","caldera":
			# The first volley leaves the centre safe. The second punishes
			# standing still, with a clear corridor perpendicular to the first.
			var goal:Vector3=m.target.slide(Vector3.UP)
			var side:Vector3=m.attack_dir.slide(Vector3.UP).normalized().cross(Vector3.UP)
			var fire:bool=m.move.tech=="caldera"
			var count:=6 if fire else 2
			if m.beat_index==0:
				for j in count:
					var p:=goal+side.rotated(Vector3.UP,j*TAU/count)*(5.4 if fire else 3.4)
					_drop(f,m,p,false,power,.06*j,fire)
			else:
				_drop(f,m,goal,false,power,0.,fire)
				if not fire:
					for signum in [-1,1]: _drop(f,m,goal+side.cross(Vector3.UP)*signum*4.,false,power,.14)
			return true
		"meteor":
			var target:Vector3=m.target.slide(Vector3.UP)
			var side:Vector3=m.attack_dir.cross(Vector3.UP).normalized()
			for j in 5:
				var p:Vector3=target+side*(j-2)*3.4+m.attack_dir*(1.4*abs(j-2))
				_drop(f,m,p,false,power,.17*abs(j-2),true)
			return true
		"embers":
			var start:Vector3=f.water.center(m)
			for k in 12:
				var ray:Vector3=m.attack_dir.rotated(Vector3.UP,(k+float(m.beat_index)*.5)*TAU/12.)
				var tip:=start+ray*8.
				tip.y=1.22
				f._spawn_shot(start,start.direction_to(tip),9.8,power,m)
			return true
		"mortar","carpet","mine":
			var tech:=str(m.move.tech)
			var aim:Vector3=m.target
			aim.y=0
			var side:=Vector3(-m.attack_dir.z,0,m.attack_dir.x)
			var count:=3 if tech=="carpet" else 1
			for i in count:
				var place:=aim+(i-1)*side*3.4 if count==3 else aim
				if tech=="mine": place=aim.lerp(m.origin,.35)
				if f.network!=null: place=f.network.clearance(place,.7)
				_drop(f,m,place,tech=="mine",power,.13*i)
			return true
		"comb":
			var dir:Vector3=m.attack_dir
			var side:=dir.cross(Vector3.UP)
			for j in 4:
				var mouth:Vector3=f.water.center(m)+side*(j*1.9-3.3+m.beat_index*.83)
				var tip:=mouth+dir*14.
				tip.y=.98
				f.water.viz.line(mouth,tip,AMBER,.064,.34)
				f._spawn_shot(mouth,mouth.direction_to(tip),8.5,power,m)
			return true
		"leech":
			tethers.append({"m":m,"next":0.0,"age":0.0,"start":f.hero.position,"power":power})
			return true
		"heal":
			var best=null
			var worst:=1.0
			for ally in f.mobs:
				if ally==m or ally.kind==4 or ally.hp<=0 or ally.body.position.distance_squared_to(m.body.position)>81: continue
				var share:float=ally.hp/ally.life
				if share<worst and f.water.solid(f.water.center(m),f.water.center(ally)).is_empty():
					worst=share
					best=ally
			if best!=null:
				best.hp=minf(best.life,best.hp+best.life*.20)
				f.water.viz.line(f.water.center(m),f.water.center(best),MED,.18,.46)
			else: f._spawn_shot(f.water.center(m),f.water.center(m).direction_to(m.target+Vector3.UP),8,power,m)
			return true
		"cross":
			var muzzle:Vector3=f.SurvivalTarget.mouth(m.body)
			var heading:=Vector3(m.attack_dir.x,0,m.attack_dir.z).normalized()
			for i in 8:
				var ray:=heading.rotated(Vector3.UP,(i+m.beat_index*.5)*TAU/8.)
				var tip:=muzzle+ray*9.
				tip.y=1.1
				f._spawn_shot(muzzle,muzzle.direction_to(tip),8.5,power,m)
			return true
		"suction":
			if m.beat_index==0:
				var from:Vector3=f.hero.position
				var toward:Vector3=m.body.position
				toward.y=0
				f.water.viz.splash(toward+Vector3.UP*.40,8.0,AMBER)
				if from.distance_to(toward)<8.5 and not f.evade.invincible() and f.jump_height()<.62 and f.water.accessible(from,toward):
					f.hero.position=f.walk_step(from,from.move_toward(toward,2.0),.46)
				return true
	return false

func _drop(f,m,at:Vector3,mine:bool,power:float,delay:float,meteor:=false) -> void:
	if pending.size()>=24: return
	var marker:=Node3D.new()
	marker.name="PrimedFloat" if mine else "SplashTarget"
	f.arena_content.add_child(marker)
	marker.position=at
	var radius:=2.65 if meteor else (2.4 if mine else 2.05)
	for i in 4:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
		var base:=dir*radius
		for side in [-1,1]:
			Cast._rod(marker,AMBER,base+dir.rotated(Vector3.UP,side*.7)*.50+Vector3.UP*.10,base+Vector3.UP*.10,.095)
	var shell:=Node3D.new()
	f.arena_content.add_child(shell)
	Cast._orb(shell,Color("#38555a") if mine else ACID,Vector3.ZERO,Vector3(.68,.58,.68))
	for i in 4:
		var radial:=Vector3(sin(i*PI*.5),.22,cos(i*PI*.5))
		Cast._rod(shell,AMBER,radial*.22,radial*.48,.10)
	var start:Vector3=f.SurvivalTarget.mouth(m.body)
	if meteor:
		start=at+Vector3.UP*10.
		Cast._part(shell,Cast._shape("box"),Color("#903c33"),Vector3.ZERO,Vector3(.88,.94,.86),Vector3(.43,.5,.31))
		for i in 4:
			var a:=i*TAU/4.
			Cast._part(shell,Cast._shape("cone"),Color("#ff993a"),Vector3(cos(a)*.24,.67,sin(a)*.24),Vector3(.38,1.5,.38))
	shell.position=start
	pending.append({"owner":m,"at":at,"start":start,"marker":marker,"shell":shell,"age":-delay,"flight":1.12,"mine":mine,"meteor":meteor,"radius":radius,"power":power,"fuse":-1.0})

func tick(f,dt:float) -> void:
	for t in tethers.duplicate():
		var m=t.m
		t.age+=dt
		t.next-=dt
		if m.hp<=0 or not is_instance_valid(m.body) or m.stun>0 or f.hero.position.distance_to(t.start)>3.4 or f.evade.invincible():
			tethers.erase(t)
			continue
		var eye:Vector3=f.water.center(m)
		var victim:Vector3=f.hero.position+Vector3.UP*1.2
		if not f.water.solid(eye,victim).is_empty():
			tethers.erase(t)
			continue
		if t.next<=0:
			t.next=.13
			f.water.viz.line(eye,victim,MED,.05+.07*t.age,.16)
		if t.age>=1.05:
			var before:float=f.hp
			f._take_damage(t.power,false,eye-victim,m)
			m.hp=minf(m.life,m.hp+maxf(0.,before-f.hp)*2.)
			tethers.erase(t)
	for i in range(pending.size()-1,-1,-1):
		var bomb:=pending[i]
		bomb.age+=dt
		var t:=clampf(bomb.age/bomb.flight,0,1)
		bomb.shell.position=Vector3(bomb.start).lerp(Vector3(bomb.at)+Vector3.UP*.29,t)+Vector3.UP*3.9*sin(t*PI)
		bomb.shell.rotation.y+=dt*3
		var gap:float=f.hero.position.distance_to(bomb.at)
		if t<1: continue
		if bomb.mine and bomb.fuse<0:
			if bomb.age>5.5 or gap<bomb.radius+.55:
				bomb.fuse=.52
				f.hazard_sounded.emit("seismic_windup",bomb.at)
			continue
		if bomb.mine:
			bomb.fuse=maxf(0,bomb.fuse-dt)
			bomb.marker.scale=Vector3.ONE*(1+.1*sin(bomb.age*19))
			if bomb.fuse>0: continue
		if bomb.meteor: f.water.viz.flare(bomb.at,Vector3.UP,3.5,.52,true)
		f.water.viz.splash(bomb.at+Vector3.UP*.35,bomb.radius,AMBER)
		f.hazard_sounded.emit("seismic_impact",bomb.at)
		if gap<bomb.radius and f.jump_height()<.72 and f.water.accessible(f.hero.position,bomb.at):
			if f.evade.perfect_open(): f.evade.perfect(f)
			else: f._take_damage(bomb.power,false,Vector3(bomb.at)-f.hero.position,bomb.owner)
		bomb.marker.queue_free()
		bomb.shell.queue_free()
		pending.remove_at(i)
		if not f.running: return
