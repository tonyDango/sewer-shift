extends RefCounted

const Kit=preload("res://foundry.gd")
const GUARDS:=[[21,22,11],[23,24,10],[25,26,9]]
const CHAMPIONS:=[8,13,14]
const RADIUS:=5.
var event:=0
var seen:=0
var at:=Vector3.ZERO
var end:=0.
var progress:=0.
var waves:=0
var grace:=0.
var next_wave:=0.
var target
var prop:Node3D
var dial:Node3D

func reset() -> void:
	close()
	seen=0

func close() -> void:
	if is_instance_valid(prop): prop.queue_free()
	prop=null
	dial=null
	target=null
	event=0

func decorate(f) -> void:
	prop=Node3D.new()
	if event==1:
		f.arena_content.add_child(prop)
		prop.position=at
		Kit.new().mount(prop,"pump")
		dial=Kit.new().mount(prop,"rotor",Vector3.UP*2.95)
		var light:=OmniLight3D.new()
		prop.add_child(light)
		light.position.y=2.35
		light.omni_range=6.
		light.light_color=Color("#ffca6a")
		light.light_energy=2.35
	elif target!=null:
		target.body.get_meta("puppet").add_child(prop)
		dial=Kit.new().mount(prop,"crown",Vector3.UP*1.97)
		dial.layers=8

func animate(f) -> void:
	if not is_instance_valid(dial): return
	dial.rotation.y=f.clock*(2.3 if event==2 else .95+progress*3.)
	dial.position.y=(1.97 if event==2 else 2.95)+.105*sin(3.2*f.clock)

func guards(f) -> void:
	var list:Array=GUARDS[f.tide.stage]
	var start:float=f.rng.randf_range(-PI,PI)
	for i in (3 if event==1 else 2):
		var pos:=at.slide(Vector3.UP)+Vector3.FORWARD.rotated(Vector3.UP,start+i*2.1)*10.
		if f.linked() and f.coop.nearest(pos).distance_to(pos)<4.: continue
		if pos.distance_to(f.hero.position)<4.: continue
		f._spawn_at(list[(waves+i)%list.size()],pos)
	waves+=1

func placement(f) -> Vector3:
	var origin:Vector3=f.hero.position.slide(Vector3.UP)
	var aim:Vector3=f._view_direction().slide(Vector3.UP).normalized()
	var turn:float=f.rng.randf_range(-.48,.48)
	var fallback:=origin+aim*18.
	if f.network==null: return fallback
	# Prefer a clear approach, even if that requires moving the prompt off axis.
	for angle in [0.,.42,-.42,.86,-.86,1.40,-1.40,2.16,-2.16,PI]:
		var point:Vector3=origin+aim.rotated(Vector3.UP,turn+angle)*18.
		if f.network.obstacle(point,3.): continue
		if not f.water.accessible(origin,point): continue
		return point
	return f.network.clearance(fallback,2.)

func tick(f,dt:float) -> void:
	var age:float=f.clock-f.tide.started_at
	if f.tide.night_at>=0. or f.tide.final_down:
		if event!=0: close()
		return
	if event!=0 and f.clock>=end: close()
	if event==0:
		var slot:=1 if age>=20. and age<103. else (2 if age>=126. and age<218. else 0)
		if slot<=seen: return
		seen=slot
		event=slot
		at=placement(f)
		progress=0.
		grace=0.
		waves=0
		end=f.tide.started_at+(103. if event==1 else 218.)
		if event==2:
			target=f._spawn_at(CHAMPIONS[f.tide.stage],at)
			target.life*=4.5
			target.hp=target.life
			target.body.set_meta("solo_life",target.body.get_meta("solo_life")*4.5)
			target.speed*=1.16
			next_wave=f.clock+9.
		decorate(f)
		f.feedback.emit("level",.48)
	animate(f)
	if event==1:
		var pos:Vector3=f.coop.nearest(at) if f.linked() else f.hero.position
		if (pos-at).slide(Vector3.UP).length()<=RADIUS:
			grace=1.8
			progress=minf(1.,progress+dt/9.)
			if waves==0 or (waves==1 and progress>=.50): guards(f)
			if progress>=1.: complete(f)
		else:
			grace-=dt
			if grace<=0.: progress=maxf(0.,progress-dt*.045)
	elif event==2:
		if target==null or not is_instance_valid(target.body):
			close()
			return
		at=target.body.position
		progress=1.-target.hp/target.life
		if f.clock>next_wave and at.distance_to(f.coop.nearest(at) if f.linked() else f.hero.position)<28.:
			next_wave=f.clock+14.
			guards(f)

func defeated(f,mob) -> void:
	if event==2 and target==mob and f.clock<end: complete(f)

func complete(f) -> void:
	f.water.cores.pending=true
	f.water.viz.nova(at+Vector3.UP,5.,Color("#ffe099"))
	f.feedback.emit("level",1.)
	close()

func describe(f,flat:Vector3,right:Vector3) -> Dictionary:
	if event==0: return {}
	var rel:Vector3=at-f.hero.position
	return {"event":event,"offset":Vector2(rel.dot(right),-rel.dot(flat)),"left":ceili(end-f.clock),"progress":progress}

func packet() -> Array:
	return [event,at,end,progress,target.body.get_meta("spawn_id") if target!=null else 0]

func sync(f,row:Array,mirrors:Dictionary) -> void:
	if event!=row[0]:
		close()
		event=row[0]
		at=row[1]
		if event==2:
			target=mirrors.get(row[4])
			if target==null:
				close()
				return
		if event!=0: decorate(f)
	at=row[1]
	end=row[2]
	progress=row[3]
	animate(f)
