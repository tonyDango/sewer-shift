extends SceneTree

const Fauna=preload("res://sewer_fauna.gd")
var game
var f
var failed:=0
var images:=""
var alerts:=0
var outcomes:Array[bool]=[]

func _initialize() -> void: run.call_deferred()

func check(condition:bool, message:String) -> void:
	if not condition:
		failed+=1
		push_error(message)

func begin(seed_value:int) -> void:
	game._menu()
	game._select_mode("shooter")
	game.prefs.run_seed=seed_value
	f.practice=false
	game._start()
	game.set_process(false)
	f.set_physics_process(false)

func snap(label:String) -> void:
	if images.is_empty(): return
	if label=="canal":
		game.combat_view.yaw=.65
		game.combat_view.pitch=deg_to_rad(.6)
	else:
		game.combat_view.yaw=0.
		game.combat_view.pitch=deg_to_rad(5.0 if label=="ray" else -.2)
	game._game_camera(0,true)
	game.ui.update_hud(f.snapshot())
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(images.path_join(label+".png"))

func map_checks() -> void:
	var net=f.network
	var layout:Array=net.sectors[Vector2i.ZERO].blueprint.duplicate()
	var rooms:Dictionary={}
	for heading in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
		f.hero.position=Vector3.ZERO
		for i in 71:
			var wanted:Vector3=f.hero.position+heading*4.0
			f.hero.position=f.walk_step(f.hero.position,wanted,.4)
			net.stream(f.hero.position)
			rooms[net.district(f.hero.position)]=true
		check(f.hero.position.length()>279,"Crossing cardinal seams")
		for i in 20: net.stream(f.hero.position)
		check(net.sectors.size()==25,"Bounded live sector count")
		await physics_frame
		await physics_frame
		var ray=f.water.solid(f.hero.position+Vector3.UP*4.,f.hero.position-Vector3.UP*2.)
		check(not ray.is_empty(),"Solid floor far from the station")
		game._game_camera(0,true)
		check(game.camera.position.distance_to(f.hero.position)<8.0,"Camera follows into streamed sectors")
	check(rooms.size()==6,"All six district models appear")
	# Drive a long dodge towards a solid unit and trace a shot into the same unit.
	var sector=f.network.sectors[f.network.current]
	var barrier:Rect2=sector.obstacles[0]
	var mid:Vector3=sector.position+Vector3(barrier.get_center().x,0,barrier.get_center().y)
	var before:=mid-Vector3.RIGHT*(barrier.size.x*.5+1.0)
	var behind:=mid+Vector3.RIGHT*(barrier.size.x*.5+1.0)
	check(f.walk_step(before,behind,.35).x<mid.x,"Dash cannot tunnel across a machinery base")
	check(not f.water.solid(before+Vector3.UP*.4,behind+Vector3.UP*.4).is_empty(),"Cover blocks shots at distant coordinates")
	var nav:Vector3=f.network.detour(before,behind)
	check(nav.is_finite() and f.network.route_next.size()>100,"Shared return routes are reachable around cover")
	await snap("canal")
	f.hero.position=Vector3.ZERO
	net.stream(Vector3.ZERO)
	check(layout==net.sectors[Vector2i.ZERO].blueprint,"Revisiting reproduces machinery")
	begin(492)
	check(layout!=f.network.sectors[Vector2i.ZERO].blueprint,"Fresh run seed changes the layout")

func ecology_checks() -> void:
	var origin:=Vector3(160,0,96)
	f.hero.position=origin
	f.network.stream(origin)
	await physics_frame
	await physics_frame
	var ally=f._spawn_at(0,origin+Vector3.FORWARD*5)
	ally.hp=ally.life*.3
	var medic=f._spawn_at(Fauna.MEDIC,origin+Vector3.FORWARD*6)
	medic.move=Fauna.select(Fauna.MEDIC,0,false)
	f.pressure_weapons.launch(f,medic,medic.move.beats[0],15)
	check(ally.hp>ally.life*.49,"Medic heals an injured ally")
	for breed in range(Fauna.CRAB,Fauna.KITE+1):
		var m=f._spawn_at(breed,origin+Vector3.BACK*9)
		var names:Dictionary={}
		for i in Fauna.SETS[breed].size():
			f._begin_enemy_attack(m)
			names[m.move.name]=true
			for j in 85:
				f.invuln=4.
				f._advance_enemy(m,.05)
				if m.move.is_empty(): break
		check(names.size()>=2,"Distinct live attacks for "+str(breed))
		if m.altitude>0:
			m.body.position=origin+Vector3.RIGHT*5
			Fauna.fly(m,m.takeoff_at+1.0)
			var at:Vector3=f.water.center(m)
			var eye:=origin+Vector3.UP*1.65
			check(m.body.position.y>1.0 and f.water.trace(f,eye,eye.direction_to(at),12).mob==m,"Shoot a flying target in another district")
		m.hp=0
	check(f.pressure_weapons.pending.size()>=3,"Mines and lobbed rounds persist after attack")
	var marked=false
	for bomb in f.pressure_weapons.pending:
		if bomb.mine: marked=true
	check(marked,"Fuse mine is deployed")
	for j in 100: f.pressure_weapons.tick(f,.1)
	check(f.pressure_weapons.pending.is_empty(),"Fuses and shells resolve")
	f._tick_mobs(.016)

func bosses(late:bool) -> void:
	begin(702)
	var first_alerts:=alerts
	for i in 3:
		f.clock=f.tide.started_at+f.tide.DAY
		f.tide.tick(f,.02)
		var boss=f.tide.active_crown
		check(boss!=null and boss.breed==Fauna.BOSSES[i],"Correct boss and order")
		if boss==null: return
		boss.body.position=f.hero.position+Vector3.FORWARD*(12. if i==1 else 13. if i==2 else 9.2)
		Fauna.fly(boss,f.clock)
		check((boss.altitude>0)==(i==1),"Only second boss flies")
		if not late and not images.is_empty():
			boss.body.rotation.y=atan2(f.hero.position.x-boss.body.position.x,f.hero.position.z-boss.body.position.z)
			await create_timer(.95).timeout
			await snap(["crab","ray","heart"][i])
		for phase_no in (2 if i==2 else 1):
			var seen:Dictionary={}
			boss.hp=boss.life*(.39 if phase_no else .99)
			boss.pattern=0
			var count:int=8 if i==2 and phase_no else Fauna.SETS[boss.breed].size()
			for j in count:
				f._begin_enemy_attack(boss)
				seen[boss.move.name]=true
				for beat in 95:
					f.invuln=2.
					f._advance_enemy(boss,.05)
					if boss.move.is_empty(): break
			check(seen.size()==count,"Unique attacks in boss phase")
		boss.body.position=f.hero.position+Vector3.FORWARD*(10. if i==1 else 8.)
		Fauna.fly(boss,f.clock)
		if not late:
			# With the camera live, advance lingering projectiles beyond their lifetime
			# before framing the next boss, using the real effects update paths.
			for j in 115:
				f.invuln=1.
				f.water.viz.tick(.04)
				f.water.fx.tick(.04)
				f._tick_shots(.04)
				f.pressure_weapons.tick(f,.04)
				f.hazards.tick(f,.04)
		if late:
			if i==0:
				f.clock=720.08
				f._physics_process(.08)
				f._physics_process(.08)
				check(f.running and f.tide.night() and f.tide.crown_slot==1,"No victory or skipped boss at deadline")
				check(alerts==first_alerts+1,"One reversal alarm per run")
				await snap("overtime")
		f._hit(boss,boss.life*4,Vector3.ZERO)
		f.tide.tick(f,.02)
		if i<2:
			for frame in 37:
				if f.tide.crossing>=0.: f._physics_process(.1)
			while game.state=="upgrade": game._upgrade(f.chosen_ids[0])
		f.clock+=7.1
		f._tick_mobs(.015)
	f._physics_process(.016)
	check(not f.running and outcomes.back(),"Final defeat wins before or after time")
	check(alerts==first_alerts+3,"One nightfall in each chapter")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): images=arg.trim_prefix("--shots=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	f=game.fight
	f.feedback.connect(func(cue:String,_power:float): if cue=="flood_reversal": alerts+=1)
	f.finished.connect(func(win:bool): outcomes.append(win))
	begin(17)
	await map_checks()
	await ecology_checks()
	await bosses(false)
	await bosses(true)
	begin(243)
	f.clock=721.
	f._physics_process(.016)
	f.invuln=0.
	f.grace_time=0.
	f._take_damage(f.max_hp*9,true)
	check(not f.running and not outcomes.back(),"A lethal hit still loses after midnight")
	game._menu()
	game._select_mode("boss_rush")
	game._start()
	check(f.network==null and not f.is_shooter(),"Duel arena restored")
	print("FLOOD NETWORK bosses=",outcomes," alarms=",alerts," failures=",failed)
	for voice in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		voice.stop()
		voice.stream=null
	await create_timer(.65).timeout
	game.queue_free()
	await create_timer(.65).timeout
	quit(1 if failed else 0)
