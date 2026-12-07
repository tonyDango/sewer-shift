extends SceneTree

const Builds=preload("res://water_builds.gd")
const Relic=preload("res://flood_relic.gd")
const Fauna=preload("res://sewer_fauna.gd")
var game
var fight
var water
var failures:=0
var shots:=""

func check(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func _initialize() -> void: run.call_deferred()

func snap(label:String) -> void:
	if shots=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(label+".png"))

func start_run() -> void:
	game._menu()
	game._select_mode("shooter")
	game.prefs.run_seed=17
	fight.practice=false
	game._start()
	game.set_process(false)
	fight.set_physics_process(false)
	water=fight.water

func displays() -> void:
	var menu=game.ui.menu
	menu.show_settings("menu")
	menu.show_display()
	menu._display_pref("resolution",0,"Resolution0")
	menu._display_pref("fullscreen",true,"DisplayMode1")
	await process_frame
	var config:=ConfigFile.new()
	check(game._read_prefs(config)==OK and config.get_value("settings","resolution")==0 and config.get_value("settings","fullscreen"),"Display choices persist after changing the settings")
	if DisplayServer.get_name()!="headless":
		check(root.mode==Window.MODE_FULLSCREEN,"Switching to fullscreen resizes the real window")
		check(absf(root.scaling_3d_scale-720./DisplayServer.screen_get_size(root.current_screen).y)<.02,"Render resolution follows the fullscreen preset")
	menu._display_pref("fullscreen",false,"DisplayMode0")
	await process_frame
	if DisplayServer.get_name()!="headless":
		check(root.mode==Window.MODE_WINDOWED and root.scaling_3d_scale==1.,"Return to native window rendering")
	await snap("display")

func awards() -> void:
	start_run()
	var relic=water.works.relic
	check(not water.cast(fight,"special"),"R starts locked")
	for i in 2:
		fight.clock=fight.tide.started_at+fight.tide.DAY
		fight.tide.tick(fight,.016)
		var boss=fight.tide.active_crown
		check(boss!=null and boss.breed==Fauna.BOSSES[i],"Natural boss schedule")
		if boss==null: return
		fight._hit(boss,boss.life*4.,Vector3.ZERO)
		fight.tide.tick(fight,.016)
		var remaining:float=fight.hp
		if i==0: fight.xp=fight.xp_next
		for frame in 37:
			if fight.tide.crossing>=0.: fight._physics_process(.1)
		fight._offer_if_ready()
		var hand:Array=fight.chosen_ids.duplicate()
		check(game.state=="upgrade" and hand.size()==3 and hand[0]!=hand[1] and hand[1]!=hand[2] and hand[0]!=hand[2],"Three distinct boss rewards")
		for id:String in hand:
			check(id.trim_prefix("boss_") in (Relic.FORMS if i==0 else Relic.PARTS),"Correct reward pool for this boss")
		var rolls:int=fight.deck.rerolls
		fight.redraw_hand()
		check(rolls==fight.deck.rerolls and hand==fight.chosen_ids,"Boss draft is separate from normal rerolls")
		await snap("relic" if i==0 else "refit")
		if hand.is_empty(): return
		game._upgrade(hand[0])
		if i==0:
			check(relic.form!="" and game.state=="upgrade" and not fight.chosen_ids[0].begins_with("boss_"),"Banked XP offers an ordinary upgrade after the relic")
		while game.state=="upgrade": game._upgrade(fight.chosen_ids[0])
		check(game.state=="play" and relic.queue==0 and fight.hp==remaining,"Return to the fight without a free level heal")
	check(relic.part!="","Second boss installs a refit on the first relic")

func ecology() -> void:
	start_run()
	fight.clock=600.
	var ground:Vector3=fight.hero.position
	var moth=fight._spawn_at(Fauna.MOTH,ground+Vector3(-2.2,0,-6.7))
	var gnat=fight._spawn_at(Fauna.GNAT,ground+Vector3(3.3,0,-9.1))
	var siren=fight._spawn_at(Fauna.SIREN,ground+Vector3(1.7,0,-10.9))
	var dredger=fight._spawn_at(Fauna.DREDGER,ground+Vector3(-1.3,0,-13.5))
	for m in [moth,gnat,siren]:
		Fauna.fly(m,m.takeoff_at+2.)
		check(m.body.position.y>3.0,"Airborne enemies have clearance over ground waves")
	var weapons=fight.pressure_weapons
	siren.move=Fauna.select(Fauna.SIREN,0,false)
	var leech:Array=siren.move.beats[0]
	check(weapons.launch(fight,siren,leech,12) and weapons.tethers.size()==1,"Siren begins a visible siphon")
	fight.hero.position.x+=4.
	weapons.tick(fight,.05)
	check(weapons.tethers.is_empty(),"Lateral movement breaks the siphon")
	fight.hero.position=ground
	fight.grace_time=0.
	fight.invuln=0.
	siren.hp=siren.life*.5
	var health:float=fight.hp
	var siren_health:float=siren.hp
	weapons.launch(fight,siren,leech,12)
	for i in 12: weapons.tick(fight,.10)
	check(fight.hp<health and siren.hp>siren_health,"Unbroken siphon deals damage and heals its caster")
	dredger.attack_dir=Vector3.BACK
	var before:int=fight.shots.size()
	dredger.move=Fauna.select(Fauna.DREDGER,0,false)
	weapons.launch(fight,dredger,dredger.move.beats[0],12)
	check(fight.shots.size()==before+4,"Dredger fires four separate moving hazards")
	game.combat_view.yaw=0.
	game.combat_view.pitch=deg_to_rad(13.)
	game._game_camera(0,true)
	game.ui.update_hud(fight.snapshot())
	await snap("wings")

func protocols() -> void:
	start_run()
	for school:String in Builds.NOZZLES:
		fight.stacks.clear()
		for suffix in ["0","A","B",":c",":d"]:
			var id:=school+str(suffix)
			check(Builds.legal(id,fight.stacks,7),"Legal route toward protocol "+id)
			fight.running=false
			fight.chosen_ids.assign([id])
			fight.choose_upgrade(id)
			if game.state=="mutation": game._close_mutation()
			check((Builds.mutation(fight.stacks,"X")==school)==(suffix==":d"),"Grant mutation exactly on fifth pick "+id)
		check(Builds.mutation_points(fight.stacks,school)==5,"Free X does not count as a purchase")

func weapons() -> void:
	start_run()
	for i in 6: fight._spawn_at(0,fight.hero.position+Vector3.FORWARD*5)
	for i in fight.mobs.size():
		var m=fight.mobs[i]
		m.body.position=fight.hero.position+Vector3(1.8*sin(i),0,-4.-fmod(i,3))
		m.hp=50000.
		m.life=m.hp
	for form:String in Relic.FORMS:
		for i in fight.mobs.size():
			var m=fight.mobs[i]
			m.lift=0.
			m.body.position=fight.hero.position+Vector3(2.5*sin(i),0,-4.-fmod(i,3))
		var relic=water.works.relic
		relic.form=form
		relic.ready_at=fight.clock
		water.lock=0
		water.nozzle="F"
		var ammo:int=water.ammo
		var before:float=0
		for m in fight.mobs: before+=m.hp
		check(water.cast(fight,"special") and water.ammo==ammo,"R casts independently from reload and X "+form)
		check(water.works.active[0].element=="F","R inherits the equipped element")
		water.lock=0
		check(not water.cast(fight,"special"),"No double R on the first frame")
		for step in 63:
			fight.clock+=.1
			water.advance_skills(water.muzzle(),Vector3.FORWARD,.1)
			water.viz.tick(.1)
			water.fx.tick(.1)
			if form=="cyclone":
				fight.invuln=1.
				fight._tick_mobs(.1)
			if form=="cyclone" and step==14:
				check(fight.mobs[0].lift>2. and fight.mobs[0].body.position.y>2.,"Cyclone lifts a live target")
				if shots!="":
					game.combat_view.pitch=deg_to_rad(16.)
					game.combat_view.yaw=0.
					game._game_camera(0,true)
					game.ui.update_hud(fight.snapshot())
					await snap("cyclone")
		var after:float=0
		for m in fight.mobs: after+=m.hp
		check(after<before and not water.works.has_source("R"),"R damages enemies and ends "+form)
		fight.clock=relic.ready_at-1
		water.lock=0
		check(not water.cast(fight,"special"),"Long cooldown is enforced "+form)
	var special=water.works.relic
	special.part="coupling"
	fight.ult=100.
	special.ready_at=fight.clock+40.
	check(water.cast(fight,"r") and is_equal_approx(special.ready_at,fight.clock+26.),"Casting X recovers R with the coupling refit")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	fight=game.fight
	await displays()
	await awards()
	await ecology()
	protocols()
	await weapons()
	game._menu()
	print("PRESSURE WORKS failures=",failures)
	for voice in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		voice.stop()
		voice.stream=null
	await create_timer(.35).timeout
	game.queue_free()
	await create_timer(.45).timeout
	quit(1 if failures else 0)
