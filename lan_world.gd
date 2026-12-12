extends RefCounted

var lan
var avatars:Dictionary={}
var mirrors:Dictionary={}
var gems:Dictionary={}
var shared_art:Dictionary={}
var last_frame:=-1
var frame_id:=0

func _init(session) -> void: lan=session

func clear() -> void:
	for a in avatars.values():
		if is_instance_valid(a.body): a.body.queue_free()
	for art in shared_art.values():
		if is_instance_valid(art): art.queue_free()
	shared_art.clear()
	last_frame=-1
	avatars.clear()
	mirrors.clear()
	gems.clear()

func world_frame(f) -> Array:
	var mobs:=[]
	for m in f.mobs:
		if m.hp<=0.: continue
		mobs.append([m.body.get_meta("spawn_id"),m.breed,m.body.position,m.body.rotation.y,m.hp,m.life,m.stun,m.body.get_meta("mix_element","") if f.clock<float(m.body.get_meta("mix_until",-1.)) else "",f.clock<float(m.body.get_meta("shell",-1.))])
	var drops:=[]
	for d in f.drops: drops.append([d.uid,d.body.position,d.value])
	frame_id+=1
	return [f.tide.stage,f.clock,f.tide.started_at,f.tide.night_at,f.tide.crossing,f.tide.center,f.tide.radius,f.kills,f.xp,mobs,drops,lan.poses,frame_id,f.water.contract.packet()]

func sync(f,data:Array) -> void:
	if data[0]<f.tide.stage or int(data[12])<=last_frame: return
	last_frame=data[12]
	if data[0]!=f.tide.stage:
		mirrors.clear()
		gems.clear()
		f.tide.stage=data[0]
		f.tide.active_crown=null
		f.tide.border=null
		f.change_stage(data[0])
	f.clock=data[1]
	f.tide.started_at=data[2]
	if data[3]>=0. and f.tide.night_at<0.: f.feedback.emit("flood_reversal",1.)
	f.tide.night_at=data[3]
	f.tide.crossing=data[4]
	f.tide.center=data[5]
	f.tide.radius=data[6]
	f.kills=data[7]
	f.xp=data[8]
	var living:Dictionary={}
	for row in data[9]:
		var id:int=row[0]
		var m=mirrors.get(id)
		if m==null:
			m=f._spawn_at(row[1],row[2])
			m.body.set_meta("spawn_id",id)
			mirrors[id]=m
			if m.kind==4:
				f.tide.active_crown=m
				f.tide.crown_slot=f.tide.stage+1
		m.body.set_meta("lan_goal",row[2])
		m.body.rotation.y=row[3]
		m.hp=row[4]
		m.life=row[5]
		m.stun=row[6]
		m.body.set_meta("team_aura",row[7])
		m.body.set_meta("team_frozen",row[8])
		if m.stun>0. and not m.move.is_empty():
			f.EnemyWarning.clear(m.body)
			m.move={}
		living[id]=true
	for id in mirrors.keys():
		if living.has(id): continue
		var m=mirrors[id]
		if m==f.tide.active_crown: f.tide.active_crown=null
		f.EnemyWarning.clear(m.body)
		f.mobs.erase(m)
		m.body.queue_free()
		mirrors.erase(id)
	f.water.contract.sync(f,data[13],mirrors)
	if f.tide.night():
		if not is_instance_valid(f.tide.border):
			f.tide.border=preload("res://night_boundary.gd").new()
			f.arena_content.add_child(f.tide.border)
			f.tide.border.position=f.tide.center
		f.tide.border.scale=Vector3(f.tide.radius,1.,f.tide.radius)
	elif is_instance_valid(f.tide.border): f.tide.border.hide()
	living.clear()
	for row in data[10]:
		var id:int=row[0]
		living[id]=true
		if not gems.has(id):
			f._drop(row[1]-Vector3.UP*.42,row[2])
			gems[id]=f.drops.back()
			gems[id].uid=id
		var gem:Dictionary=gems[id]
		if is_instance_valid(gem.body) and not gem.magnet: gem.body.position=row[1]
	for id in gems.keys():
		if living.has(id): continue
		var gem:Dictionary=gems[id]
		f.drops.erase(gem)
		if is_instance_valid(gem.body): gem.body.queue_free()
		gems.erase(id)
	lan.poses=data[11]

func animate(f,dt:float) -> void:
	for id in avatars.keys():
		if not lan.roster.has(id) or not is_instance_valid(avatars[id].body) or avatars[id].body.get_parent()!=f.arena_content:
			if is_instance_valid(avatars[id].body): avatars[id].body.queue_free()
			avatars.erase(id)
	for id in lan.roster:
		if id==lan.local_id() or not lan.poses.has(id): continue
		var pose:Array=lan.poses[id]
		if not avatars.has(id):
			var member:Dictionary=lan.roster[id]
			var tint:Color=lan.TINTS[member.slot-1]
			var body:Node3D=f.Cast.make_hero(tint,member.outfit)
			f.arena_content.add_child(body)
			body.position=pose[0]
			var rig:=preload("res://water_rig.gd").new()
			rig.mount(body)
			var tag:=Label3D.new()
			tag.font=preload("res://ui/pump_style.gd").FACE
			tag.font_size=29
			tag.pixel_size=.005
			tag.modulate=tint
			tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			tag.position=Vector3.UP*2.45
			body.add_child(tag)
			avatars[id]={"body":body,"rig":rig,"tag":tag,"gun":""}
		var a:Dictionary=avatars[id]
		var body:Node3D=a.body
		var moving:float=clampf(body.position.distance_to(pose[0])*2.,0.,1.)
		body.position=body.position.lerp(Vector3(pose[0])+Vector3.UP*float(pose[10]),1.-exp(-18.*dt))
		body.rotation.y=lerp_angle(body.rotation.y,pose[1],1.-exp(-20.*dt))
		a.tag.visible=not lan.down.has(id)
		if lan.down.has(id):
			lan.Recovery.pose(body,a.rig.gun,lan.rescue.get(id,0.),lan.down[id],lan.roster[id].slot,false)
			continue
		if body.has_node("Lifeline"): lan.Recovery.restore(body,a.rig.gun)
		if a.gun!=pose[4]:
			a.gun=pose[4]
			a.rig.set_nozzle(a.gun)
		f.Cast.animate_hero(body,f.phase,moving,0.,0,false)
		a.rig.pose(body,pose[5],pose[6],pose[7],pose[8],0.,0.)
		a.tag.text="P%d　%d%%"%[lan.roster[id].slot,ceili(pose[2]*100/maxf(1.,pose[3]))]
	var present:Dictionary={}
	for id in lan.roster:
		if id==lan.local_id() or not lan.poses.has(id): continue
		for e in lan.poses[id][9]:
			var key:="%d/%d"%[id,e[0]]
			present[key]=true
			var art=shared_art.get(key)
			if not is_instance_valid(art) or art.get_parent()!=f.arena_content:
				art=preload("res://pressure_art.gd").new()
				f.arena_content.add_child(art)
				art.configure(e[1],lan.ELEMENTS[e[2]])
				art.position=e[3]
				shared_art[key]=art
			art.position=art.position.lerp(e[3],1.-exp(-18.*dt))
			art.animate(dt,5. if e[1]=="rails" else 2.)
			if e[1] in ["beam","OX"] and fmod(f.phase,.13)<dt:
				var dir:Vector3=e[4]
				f.water.viz.line(art.position,art.position+dir*f.water.ray_length(art.position,dir,19.),lan.ELEMENTS[e[2]],.35,.16)
	for key in shared_art.keys():
		if present.has(key): continue
		if is_instance_valid(shared_art[key]): shared_art[key].queue_free()
		shared_art.erase(key)
	if not lan.hosting:
		for m in mirrors.values():
			if m.shove.length_squared()>.002:
				lan.control("shove",m,m.shove,0.)
				m.shove=Vector3.ZERO
			var goal:Vector3=m.body.get_meta("lan_goal",m.body.position)
			var walk:bool=m.body.position.distance_squared_to(goal)>.002
			m.body.position=m.body.position.lerp(goal,1.-exp(-20.*dt))
			if m.move.is_empty(): f.Cast.animate_enemy(m.body,f.phase+m.phase,float(walk))
			else:
				m.attack_elapsed+=dt
				f.EnemyVisual.pose(m.body,m.move,m.attack_elapsed,m.beat_index,0.)

func beat_data(m) -> Array:
	return [m.body.get_meta("spawn_id"),m.breed,m.move,m.beat_index,m.origin,m.landing,m.target,m.attack_dir,m.attack_elapsed,m.body.position]

func beat(f,row:Array,release:bool) -> void:
	var m=mirrors.get(row[0])
	if m==null: return
	m.move=row[2]
	m.beat_index=row[3]
	m.origin=row[4]
	m.landing=row[5]
	m.target=row[6]
	m.attack_dir=row[7]
	m.attack_elapsed=row[8]
	m.body.position=row[9]
	if release:
		f.EnemyWarning.clear(m.body)
		f._enemy_contact(m,m.move.beats[m.beat_index])
		m.move={}
		f.EnemyVisual.neutral(m.body)
	else: f._show_enemy_beat(m)
