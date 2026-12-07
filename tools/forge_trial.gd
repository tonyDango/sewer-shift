extends SceneTree

const Builds=preload("res://water_builds.gd")
const Fauna=preload("res://sewer_fauna.gd")
var game
var f
var w
var failures:=0
var shots:=""

func _initialize() -> void: run.call_deferred()

func check(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func snap(label:String) -> void:
	if shots=="": return
	await create_timer(.40).timeout
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(label+".png"))

func equipment(id:String) -> void:
	f.stacks[id]=1
	w.grant(f,id)

func inputs() -> void:
	for pair in [["reload",KEY_R],["special",KEY_C],["ultimate",KEY_R]]:
		var matches:=InputMap.action_get_events(pair[0]).filter(func(event): return event is InputEventKey and (event.keycode==pair[1] or event.physical_keycode==pair[1]))
		check(matches.size()==1,"Binding "+str(pair[0]))

func supplies() -> void:
	var received:={}
	for hp in [.599,.60,1.]:
		for spend in [false,true]:
			var state:={"missing_water":6 if spend else 0,"pressure_room":0,"q":2. if spend else 0.,"e":0.}
			for n in 145:
				var deck:=Builds.new()
				var rng:=RandomNumberGenerator.new()
				rng.seed=n+1
				var hand:=[]
				for j in 2:
					hand=deck.draw({},4,rng,hp,hand,100.,state)
					check(hand.size()==3,"Complete legal hand")
					for id in hand:
						if id not in Builds.SUPPLY: continue
						received[id]=true
						check((hp<.6 if id=="supply_med" else spend),"Conditional supply on deal and redraw")
	check(received.size()==3 and Builds.useful_supply("supply_service",1.,{"pressure_room":12}),"Each useful supply can be drawn")
	check(not Builds.useful_supply("supply_service",1.,{"missing_water":5,"pressure_room":11}) and not Builds.useful_supply("supply_service",1.,{"missing_water":24,"reload_left":.1}),"Little gain suppresses service")
	check(not Builds.useful_supply("supply_cool",1.,{"q":.8,"e":.7}),"Nearly ready skills suppress coolant")
	var rig:={}
	for id:String in Builds.UNIVERSAL:
		check(Builds.legal(id+"0",rig,4),"Stackable utility "+id)
		rig[id+"0"]=1
	rig.F0=1
	for foreign:String in ["P","L","I","W"]:
		for suffix in ["0","Q","E","X",":c"]: check(not Builds.legal(foreign+suffix,rig,20),"Exclusive element "+foreign+suffix)

func sustained_fire() -> void:
	var totals:=[]
	for scoped in [false,true]:
		Input.action_release("fire")
		Input.action_release("aim")
		await physics_frame
		w.cooldown=0.
		w.focus=0.
		w.ammo=w.capacity
		if scoped: Input.action_press("aim")
		Input.action_press("fire")
		var start:int=w.shots_fired
		for frame in 115:
			await physics_frame
			f.clock+=1./60.
			w.tick(f,1./60.)
		totals.append(w.shots_fired-start)
		Input.action_release("fire")
		Input.action_release("aim")
	check(totals[0] in [4,5] and totals[1] in [2,3],"Held ADS waits for charged shots, hip fire stays automatic: "+str(totals))
	await physics_frame

func hud() -> void:
	game.ui.update_hud(f.snapshot())
	var h:Dictionary=game.ui.widgets
	var x:float=h.slots[3].global_position.x
	check(not h.dial.visible and not h.slots[4].visible,"Neutral bottom corners")
	equipment("F0")
	game.ui.update_hud(f.snapshot())
	check(h.dial.visible and h.dial.count==1 and not h.dial.complete,"First amber segment")
	if shots!="":
		game.ui.sheets.show_upgrades([Builds.card("F:c",f.stacks),Builds.card("V0",f.stacks),Builds.card("H0",f.stacks)])
		await snap("offers")
		game.ui.show_hud()
		h=game.ui.widgets
	for k in ["F:c","F:d","F:e","F:f","DX","OX"]: equipment(k)
	f.running=false
	f.chosen_ids.assign(["boss_cyclone"])
	f.choose_upgrade("boss_cyclone")
	f.q_cd=8.
	w.anchor={"at":f.hero.position,"end":f.clock+1.5}
	game.ui.update_hud(f.snapshot())
	check(h.slots[1].charges==1 and h.slots[4].visible and h.slots[4].global_position.x>h.slots[3].global_position.x and h.slots[3].global_position.x<x,"C follows X only after acquisition")
	w.anchor.clear()
	f.q_cd=3.
	f.e_cd=8.
	f.ult=100
	w.lock=0
	check(w.cast(f,"r") and w.works.active.any(func(k):return k.id=="FX") and w.works.active.any(func(k):return k.id=="DX") and w.works.active.any(func(k):return k.id=="OX"),"Two independent support X effects alongside elemental X")
	w.works.stop()
	w.lock=0
	check(w.cast(f,"special"),"C casts the earned form")
	game.ui.update_hud(f.snapshot())
	check(h.dial.complete and h.slots[1].charges==0 and h.slots[4].ratio<.01,"Mutation and radial cast states")
	await snap("hud")
	w.works.stop()

func exhibits() -> void:
	# Use the normal actors and renderer; only the camera is staged for the underside/profile checks.
	var found=f._spawn_at(Fauna.MOTH,f.hero.position+Vector3.FORWARD*6.)
	f.clock+=2.
	f._tick_mobs(.016)
	var altitude:float=found.body.position.y
	f.stagger(found,.5)
	for j in 12:
		f.clock+=.016
		f._tick_mobs(.016)
		check(absf(found.body.position.y-altitude)<.005 and altitude>2.,"Stun holds airborne height")
	for j in 3: w.cold(found)
	for j in 16:
		f.clock+=.016
		f._tick_mobs(.016)
		check(absf(found.body.position.y-altitude)<.005,"Ice holds current flight height")
	for j in 120:
		var old:float=found.body.position.y
		f.clock+=.016
		f._tick_mobs(.016)
		check(absf(found.body.position.y-old)<.24,"Flight resumes continuously")
	var target:Vector3=found.body.global_position+Vector3.UP*.25
	var cam:Camera3D=game.camera
	game.ui.stage.hide()
	cam.global_position=target+Vector3(1.8,-3.8,3.4)
	cam.look_at(target)
	await snap("flight")
	var crab=f._spawn_at(Fauna.CRAB,f.hero.position+Vector3.LEFT*4)
	target=crab.body.global_position+Vector3.UP*.64
	cam.global_position=target+Vector3(2.3,1.70,5.9)
	cam.look_at(target)
	await snap("crab")
	var at:Vector3=f.hero.position+Vector3.BACK*5
	w.works.begin(w,"cyclone","W",5.8,"R",at,Vector3.BACK)
	var tornado=w.works.active.back().art
	tornado.position=at
	cam.global_position=at+Vector3(3.8,3.0,9.)
	cam.look_at(at+Vector3.UP*3.2)
	await snap("vortex")
	w.works.stop()
	game.ui.stage.show()

func dodge() -> void:
	for id in ["V0","VA","VB","VK","VZ"]: equipment(id)
	w.ammo=8
	f.q_cd=0
	f.e_cd=0
	f.grace_time=0
	f.evade.reset()
	w.lock=0
	var mob=f._spawn_at(Fauna.CRAB,f.hero.position+Vector3.FORWARD*1.8)
	var before:float=mob.hp
	check(f.evade.begin(f),"Dodge enters the real action")
	f.evade.perfect(f)
	check(mob.hp<before and w.ammo==12 and w.prepared_focus and w.works.active.size()>=2,"Perfect dodge blasts, replenishes and casts twin wakes")
	f.evade.perfect(f)
	check(w.ammo==12,"No duplicate reward in one dodge")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game._select_mode("shooter")
	game.prefs.run_seed=17
	game._start()
	game.set_process(false)
	f=game.fight
	f.set_physics_process(false)
	w=f.water
	inputs()
	supplies()
	var shot_time:float=w.cooldown
	w.fire(f)
	check(w.cooldown-shot_time>.39,"Starting cadence 2.5 shots per second")
	await sustained_fire()
	await hud()
	await exhibits()
	dodge()
	game._menu()
	for voice in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		voice.stop()
		voice.stream=null
	await create_timer(.35).timeout
	game.queue_free()
	await create_timer(.45).timeout
	print("FORGE TEST failures=",failures)
	quit(1 if failures else 0)
