extends SceneTree

const Builds=preload("res://water_builds.gd")
var game
var f
var w
var issues: Array[String]=[]

func check(ok: bool,label: String) -> void:
	if not ok:
		issues.append(label)
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func seed_check() -> void:
	for nozzle in Builds.NOZZLES:
		for seed_id in 1000:
			var s:={nozzle+"0":1}
			var deck:=Builds.new()
			var rng:=RandomNumberGenerator.new()
			rng.seed=seed_id
			for lv in range(2,21):
				var ids:=deck.draw(s,lv,rng,.30 if lv%4==3 else 1.0)
				if lv in [3,10]:
					ids=deck.draw(s,lv,rng,.3,ids)
					check(deck.rerolls==(1 if lv==3 else 0),"重抽消耗一次")
				check(ids.size()==3 and ids[0]!=ids[1] and ids[1]!=ids[2],"三张不同牌")
				for id in ids: check(Builds.legal(id,s,lv),"前置 "+id)
				for id in ids:
					if id not in Builds.SUPPLY:
						s[id]=1
						break
	print("DECK 5000 seeds x 19 levels")

func start_gun(id: String) -> void:
	game._menu()
	game._select_mode("shooter")
	game.prefs.nozzle=id
	f.practice=true
	game._start()
	w=f.water
	f.set_physics_process(false)
	f.running=true
	f.hero.position=Vector3.ZERO
	for i in f.mobs.size():
		f.mobs[i].body.position=Vector3(0,0,-4-i*2)
	f.clock=1.0

func run() -> void:
	if "--deck" in OS.get_cmdline_user_args(): seed_check()
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	f=game.fight
	game._prepare_run()
	check(game.ui.page=="prepare","准备间入口")
	for id in Builds.NOZZLES:
		start_gun(id)
		await physics_frame
		check(w.nozzle==id and f.stacks.size()==1,"免费根 "+id)
		var muzzle: Vector3=w.rig.muzzle()
		w.set_ray(muzzle,muzzle.direction_to(w.center(f.mobs[0])))
		var base: float=f.mobs[0].hp
		check(w.fire(f),"开火 "+id)
		for i in 30:
			f.clock+=1.0/60
			w.advance_payloads(1.0/60)
		check(f.mobs[0].hp<base,"主射命中 "+id)
		check(w.ammo==24-int(w.SPEC[id][0]),"单发耗水 "+id)
		f.ult=100
		w.set_ray(muzzle,muzzle.direction_to(Vector3(0,0,-6)))
		check(w.cast(f,"r"),"持续水柱 "+id)
		for i in 100:
			f.clock+=.055
			w.advance_skills(muzzle,w.sight(muzzle),.055)
		check(not w.works.has_source("X") and f.ult==0,"水柱收招")
		w.lock=0
		check(w.cast(f,"e"),"分流闸 "+id)
		w.lock=0
		check(w.cast(f,"q"),"首按滑行")
		w.dash_elapsed=-1
		f.hero.position=w.dash_to
		w.landed()
		f.view_forward=-f.view_forward
		check(w.cast(f,"q"),"二段冲刺可重新选方向")
		w.dash_elapsed=-1
		w.ammo=12
		check(w.reload(f) and w.effective,"有效半匣手换")
		w.finish_reload()
		f.xp=f.xp_next
		f._offer_if_ready()
		check(game.ui.page=="upgrade","升级入口")
		f.redraw_hand()
		check(f.deck.rerolls==1,"重抽额度")
		game._upgrade(f.chosen_ids[0])
		check(f.running,"选卡恢复")
		game._pause()
	f.practice=false
	start_gun("W")
	var m=f.mobs[0]
	for i in 4: f._spawn_at(0,Vector3.ZERO)
	var world_offsets:=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
	for i in 4: f.mobs[i].body.position=world_offsets[i]*5
	for rotation in [0.0,PI*.5,PI,PI*1.5]:
		f.hero.rotation.y=rotation
		for i in 4:
			var expected:Vector3=world_offsets[i].rotated(Vector3.UP,-rotation)
			var radar: Vector2=f.snapshot().radar[i][0]
			check(radar.is_equal_approx(Vector2(-expected.x,-expected.z)*5),"雷达方位")
	f.stacks.H0=1
	w.grant(f,"H0")
	f.stacks.HA=1
	w.grant(f,"HA")
	var before_hit:float=f.hp
	f._take_damage(29)
	check(f.hp==before_hit-9 and not f.shield,"29伤害穿20盾")
	await appendix()
	f.practice=false
	game._menu()
	game._select_mode("boss_rush")
	game._start()
	check(not f.snapshot().has("radar") and f.mobs.size()==1,"连战隔离")
	var boss=f.mobs[0]
	f.hero.position=Vector3.ZERO
	f.hero.rotation.y=0
	boss.body.position=Vector3(0,0,1.8)
	boss.move={"name":"fixture","beats":[[.5,f.EnemyMoves.Form.CONE,3.0,90.0,1.0,f.EnemyMoves.Guard.RED]]}
	boss.beat_index=0
	check(f.guard.begin(f) and f.guard.contact(f,boss,boss.body.position+Vector3.UP),"连战完美弹刀")
	check(f.guard.last_perfect and boss.posture>0,"完美弹刀增加敌方架势")
	f.guard.reset()
	boss.move.clear()
	check(f.evade.begin(f) and f.evade.invincible(),"连战闪避")
	f.evade.reset()
	f.ult=100
	check(f.cast_skill("r") and f.skill_id=="r","连战原大招")
	f._clear_skill()
	f.grace_time=0
	f.duel.add_pressure(f,boss,boss.max_posture)
	check(f.duel.try_execute(f),"连战破势处决")
	for step in 140:
		if f.duel.execution_target==null: break
		f.duel.tick_execution(f,1.0/60)
	check(f.duel.execution_target==null,"处决运镜走完")
	print("CONTRACT ",issues.size()," failures")
	quit(1 if issues.size() else 0)


func appendix() -> void:
	for id in Builds.NOZZLES:
		start_gun(id)
		await physics_frame
		f.clock=0
		w.tick_index=0
		var m=f.mobs[0]
		var a:Vector3=w.rig.muzzle()
		var d:Vector3=a.direction_to(w.center(m))
		w.set_ray(a,d)
		for i in [1,2]: f.mobs[i].body.position=Vector3(10+i,0,0)
		var base:float=m.hp
		match id:
			"P":
				f.stacks.PB=1
				f.stacks.PB2=1
				w.damage(m,Builds.SHOTS.P[2],"主射",1)
				w.pool(m.body.position,2.2,3,false,1)
				for step in 180:
					f.clock=(step+1)/60.0
					w.advance_payloads(1.0/60)
				check(absf(base-m.hp-(38+74))<.001,"毒胶命中与持续伤害 实测 %f"%(base-m.hp))
			"L":
				for part in ["LB","LB2","RB","JL"]: f.stacks[part]=1
				w.focus=1
				w.aiming=true
				w.mod_times.first=3
				w.electric=2
				w.fire(f)
				check(absf(base-m.hp-(19*1.3*3.15+12))<.001 and w.electric==2,"孤立放电与蓄力首发")
			"F":
				for part in ["FA","HA","JF","FA2"]: f.stacks[part]=1
				for i in 3: f.mobs[i].body.position=m.body.position+Vector3.RIGHT*.48*i
				w.hurt(0,true)
				w.fire(f)
				f.clock=.5
				w.advance_payloads(.5)
				w.cast(f,"q")
				var total:=0.0
				for target in f.mobs: total+=base-target.hp
				check(absf(total-(3*18+66))<.01,"群体喷火与卸压 实测 %f"%total)
			"I":
				for part in ["IA","IA2","OA","JI"]: f.stacks[part]=1
				var spot:Node3D=m.body.get_meta("weak_spot")
				d=a.direction_to(spot.global_position)
				w.set_ray(a,d)
				f.mobs[1].body.position=m.body.position+d*2
				f.mobs[1].body.position.y=0
				f.mobs[2].body.position=m.body.position+Vector3.RIGHT*2
				m.kind=4
				w.cold(m)
				w.cold(m)
				w.cold(m)
				w.aiming=true
				w.focus=1
				w.fire(f)
				var total:=0.0
				for target in f.mobs: total+=base-target.hp
				check(absf(total-(24*3.15*1.25+64))<.001,"聚焦弱点与碎冰 实测 %f"%total)
			"W":
				for part in ["WA","WA2","DA","JW","RB"]: f.stacks[part]=1
				f.mobs[1].body.position=m.body.position+d*2
				w.buoy={"at":a+d*2}
				w.aiming=true
				w.focus=1
				w.mod_times.first=3
				w.fire(f)
				var total:float=2*base-m.hp-f.mobs[1].hp
				# The focused water hammer adds a 30-point burst to each of the two pierced targets.
				check(absf(total-(18*1.3*3.15*1.9+16+60))<.001,"贯流校准与两次水锤实测 %f"%total)
				check(float(w.damage_totals.get("水锤",0))>=60,"水锤命中两人")
	start_gun("P")
	await physics_frame
	for m in f.mobs: m.body.position=Vector3(14,0,10)
	var start:=Vector3(0,1.43,0)
	var dir:=Vector3(cos(deg_to_rad(15)),sin(deg_to_rad(15)),0)
	for ads in [false,true]:
		for fps in [30,60,120]:
			var ball:Dictionary=w.projectile(start,dir,ads)
			for i in 2*fps:
				if w.flight_step(ball,1.0/fps).size(): break
			check(absf(ball.at.x-(16.99 if ads else 13.07))<.25,"毒团真值 "+str(ball.at))
	var deck:=StaticBody3D.new()
	deck.collision_layer=128
	var box:=BoxShape3D.new()
	box.size=Vector3(4,.12,4)
	var shape:=CollisionShape3D.new()
	shape.shape=box
	deck.add_child(shape)
	f.arena_content.add_child(deck)
	deck.position=Vector3(0,1.85,-4)
	for j in 2: await physics_frame
	var m=f.mobs[0]
	m.body.position=Vector3(0,0,-4)
	w.pool(Vector3(0,1.91,-4),2.2,3,false,1)
	for i in 100:
		var t:float=(i-50)*.01
		var top:=Vector3(t,1.91,-4)
		check(not w.accessible(top,m.body.position),"跨层毒池")
		var h:Dictionary=w.ground_aim(top+Vector3.UP*2,Vector3.DOWN,18)
		check(h.size()>0 and absf(h.position.y-1.91)<.01,"跨层置闸")
		var shot:Dictionary=w.trace(f,top+Vector3.UP*5,Vector3.DOWN,18)
		# A short dummy under the deck keeps all its geometry below the slab.
		if i==0: m.body.scale=Vector3.ONE*.35
		if i>0: check(shot.mob==null,"跨层直击")
	print("APPENDIX complete")
