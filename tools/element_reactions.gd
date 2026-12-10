extends SceneTree

const Builds=preload("res://water_builds.gd")
var game
var f
var w
var failures:=0
var images:=""
var results: Dictionary={}

func _initialize() -> void: run.call_deferred()

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func snap(label: String) -> void:
	if images.is_empty(): return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(images.path_join(label+".png"))

func begin(id: String) -> void:
	game._menu()
	game._select_mode("shooter")
	game.prefs.nozzle=id
	f.practice=true
	game._start()
	game.set_process(false)
	f.set_physics_process(false)
	w=f.water
	f.clock=1
	var forward:Vector3=f._view_direction()
	var right:=forward.cross(Vector3.UP)
	for i in 3:
		f.mobs[i].body.position=f.hero.position+forward*(4.1+i*.73)+right*(i-1)*.84
		f.mobs[i].hp=10000
		f.mobs[i].life=10000
	w.set_ray(w.muzzle(),w.muzzle().direction_to(w.center(f.mobs[1])))

func amount() -> float:
	var result:=0.0
	for n in w.damage_totals.values(): result+=n
	return result

func step(dt: float) -> void:
	f.clock+=dt
	w.lock=maxf(0,w.lock-dt)
	w.viz.tick(dt)
	w.fx.tick(dt)
	w.advance_skills(w.muzzle(),w.sight(w.muzzle()),dt)
	w.advance_payloads(dt)

func measure(id: String,evolved: bool) -> void:
	begin(id)
	if evolved:
		for k in ["Q","E","X"]: f.stacks[id+k]=1
	var start:Vector3=f.hero.position
	var victim=f.mobs[1]
	if id=="F": w.heat(victim,2,"燃烧",0)
	w.set_ray(w.muzzle(),w.muzzle().direction_to(w.center(victim)))
	check(w.cast(f,"q"),id+" Q start")
	w.dash_strike(w.dash_from,w.dash_to,false)
	var q:=amount()
	check(q>0,id+" Q hits without needing an upgrade")
	w.dash_elapsed=-1
	f.hero.position=w.dash_to
	w.landed()
	if evolved and id=="P": check(w.works.has_source("Q") and w.pools.size()>0,"Q releases an independently moving carrier")
	if evolved and id=="I": check(w.until(victim,"shell")>f.clock,"I Q freeze")
	f.hero.position=start
	w.set_ray(w.muzzle(),w.muzzle().direction_to(w.center(victim)))
	check(w.cast(f,"e"),id+" E aim at enemy")
	if evolved and id in ["W","P"]: check(w.works.has_source("E"),id+" E has a moving attack")
	for j in 36: step(.055)
	var e:=amount()-q
	check(e>0,id+" E damages enemies")
	var before:=amount()
	f.ult=100
	w.lock=0
	w.set_ray(w.muzzle(),w.muzzle().direction_to(w.center(victim)))
	check(w.cast(f,"r"),id+" X starts")
	check(w.works.has_source("X"),id+" X active")
	var box_water:int=w.ammo
	for j in 100: step(.06)
	check(not w.works.has_source("X") and w.ammo==box_water,id+" X ends without consuming water")
	var x:=amount()-before
	check(x>0,id+" X deals damage")
	results[id+("+" if evolved else "")]=[roundi(q),roundi(e),roundi(x)]

func feedback(id: String) -> void:
	begin(id)
	var m=f.mobs[1]
	for enemy in f.mobs: enemy.body.position+=Vector3.RIGHT*1.8
	f.mobs[0].body.position-=Vector3.RIGHT*2.65
	f.mobs[2].body.position+=Vector3.RIGHT*1.65
	var at:Vector3=w.center(m)
	match id:
		"P":
			w.pool(m.body.position,2.2,3,false,1)
			step(.5)
			check(w.pools[0].visual.get_child_count()>1,"Solid gel")
			var distant=f.mobs[2]
			w.infect(distant,1)
			distant.body.position+=Vector3.RIGHT*6
			var hp_before:float=distant.hp
			step(.5)
			check(distant.hp<hp_before,"Poison lingers outside the pool")
		"L":
			w.chain(m,1,false)
			check(w.damage_totals.has("电弧"),"Lightning jumps")
		"I":
			w.cold(m)
			check(w.slow(m)<1,"Ice slows before it freezes")
			w.cold(m)
			w.cold(m)
			check(w.until(m,"shell")>f.clock,"Hard freeze")
		"F":
			w.heat(m,3,"燃烧",1)
			step(.5)
			check(w.damage_totals.has("燃烧"),"Burn ticks")
	w.viz.show_state(m.body,at,m.size,id=="F",id=="P",1 if id=="I" else 0,f.clock)
	for j in 9:
		w.viz.tick(.038)
		w.viz.show_state(m.body,at,m.size,id=="F",id=="P",1 if id=="I" else 0,f.clock+j*.038)
	if id=="L": w.shock(m)
	game._game_camera(0,true)
	game.ui.update_hud(f.snapshot())
	await snap("element_"+id)
	w.damage(m,1,"Q",1)
	check(w.viz.coats[m.body.get_instance_id()].flash>0,"White contact flash")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): images=arg.trim_prefix("--shots=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	f=game.fight
	for id in Builds.NOZZLES:
		measure(id,false)
		measure(id,true)
		if id!="W": await feedback(id)
	begin("W")
	f.hp=65
	w.hurt(24,false)
	w.ammo=10
	check(w.reload(f) and w.effective,"Half-empty manual reload")
	w.finish_reload()
	check(w.loaded_e and f.hp>65,"Reload primes E and recovers recent damage")
	var m=f.mobs[1]
	w.aiming=true
	w.focus=1
	w.set_ray(w.muzzle(),w.muzzle().direction_to(w.center(m)))
	w.fire(f)
	check(f.mobs.any(func(enemy): return w.until(enemy,"scope_mark")>f.clock),"Focused shot marks")
	f.q_cd=6
	w.cast(f,"e")
	check(not w.loaded_e and f.q_cd<6,"E consumes reload and aim mark")
	var cd:float=f.q_cd
	f.ult=20
	w.pickup(6)
	check(f.q_cd<cd and f.ult>20,"XP fuels Q and X")
	f.hp=36
	f.invuln=0
	f._take_damage(9,false,Vector3.RIGHT)
	game.ui.update_hud(f.snapshot())
	check(game.ui.widgets.damage_edge.material.get_shader_parameter("critical")>0,"Persistent low health edge")
	await snap("hurt")
	game._menu()
	game.prefs.nozzle="F"
	game.prefs.run_seed=17
	game._prepare_run()
	await snap("prepare")
	game._start()
	check(f.stacks.is_empty() and f.water.nozzle=="W","Normal start always has an unmodified water pistol")
	f.xp=f.xp_next
	f._offer_if_ready()
	await snap("draft")
	var conversion: String=""
	for option in f.chosen_ids:
		if option in ["P0","L0","F0","I0","W0"]: conversion=option
	check(game.state=="upgrade" and f.chosen_ids.size()==3,"Three distinct routes open through an actual level-up")
	if conversion!="":
		f.evade.echo.capture(f.hero)
		f.evade.echo.show(f.arena_content)
		game._upgrade(conversion)
		await process_frame
		await process_frame
		f.evade.echo.capture(f.hero)
		f.evade.echo.show(f.arena_content)
		check(f.evade.echo.source_parts.all(func(part): return is_instance_valid(part)),"Dodge echoes use the new nozzle")
		check(f.water.nozzle==conversion.left(1) and f.stacks.has(conversion),"Accepting a real card changes the gun")
	var kinds:={}
	for seed_id in 256:
		var deck:=Builds.new()
		var rng:=RandomNumberGenerator.new()
		rng.seed=seed_id
		var drafted:={}
		for lv in range(2,15):
			var hand:=deck.draw(drafted,lv,rng,1)
			var neutral:=""
			for pick in hand:
				if str(pick) in ["P0","L0","F0","I0","W0"]: kinds[pick]=true
				if Builds.route(pick) not in Builds.NOZZLES: neutral=pick
			check(neutral!="","Neutral build needs a choice even at level "+str(lv))
			if neutral!="" and neutral not in Builds.SUPPLY: drafted[neutral]=1
	check(kinds.size()==5,"All five gun conversions can occur during upgrades")
	begin("W")
	var pump_test=f.mobs[1]
	var tap={"cost":1,"root":1,"focus":false,"first":false,"ratchet":false,"corner":false}
	for n in 4: w.qualified(tap,pump_test)
	check(not w.damage_totals.has("水锤"),"Physical pressure loads from four hits")
	w.qualified(tap,pump_test)
	check(w.damage_totals.has("水锤") and w.pump_hits==0,"Fifth physical hit bursts")
	var offers:={}
	for id in ["M0","MQ","R0","RE","D0","DX"]:
		check(Builds.legal(id,offers,10),"Physical recipe "+id)
		offers[id]=1
	game._menu()
	game._start()
	for id in offers:
		f.stacks[id]=1
		f.water.grant(f,id)
	w=f.water
	var a: Vector3=w.muzzle()
	var foe=f.mobs.front()
	foe.body.position=f.hero.position+f._view_direction()*5
	w.set_ray(a,a.direction_to(w.center(foe)))
	w.ammo=10
	check(w.cast(f,"e") and w.ammo>10,"Physical E hits and reloads")
	w.lock=0
	f.ult=100
	check(w.cast(f,"r") and w.works.active.back().art.moving.size()==2,"Physical X deploys two moving allies")
	for n in 19: step(.34)
	check(not w.works.has_source("X") and w.damage_totals.has("X"),"Physical X attacks and cleans up")
	for id in Builds.MASTERY:
		var path:={id.left(1)+"K":1}
		for tier in 3:
			check(Builds.legal(id,path,12),"Late non-elemental progression "+id)
			path[id]=tier+1
		check(not Builds.legal(id,path,12),"Mastery capped "+id)
	begin("W")
	for id in ["GZ","HZ","MZ","RZ","OZ","DZ","D0"]: f.stacks[id]=2 if id!="D0" else 1
	w.salvage=0
	w.pickup(36)
	check(w.damage_totals.has("回收鱼雷"),"XP launches water torpedoes")
	w.hurt(0,true)
	check(w.damage_totals.has("反冲护甲"),"Guard fires back")
	f.e_cd=5
	w.last_perfect=-10
	w.perfect()
	check(f.e_cd<5,"Dodge winds E")
	var target=f.mobs[1]
	f.ult=0
	w.qualified({"focus":true,"first":true,"ratchet":false,"corner":false,"cost":1,"root":1},target)
	check(f.ult>=4 and w.damage_totals.has("爆裂首发"),"Reload splash and scoped recovery")
	w.deploy_buoy(target.body.position)
	for n in 25: step(.1)
	check(w.damage_totals.has("跨接浮标"),"Buoy ricochets")
	var mixed:={"F0":1,"FB":1,"R0":1,"IQ":1}
	check(Builds.legal("FE",mixed,6) and not Builds.legal("PE",mixed,6),"Only one foreign skill slot")
	begin("F")
	f.stacks.IQ=1
	w.cold(f.mobs[1])
	w.heat(f.mobs[1],1,"燃烧",1)
	check(f.mobs[1].body.get_meta("last_mix","")=="融化","Fire reacts with frost")

	var mix=preload("res://element_mix.gd")
	var probe=f.mobs[1]
	for key in mix.PAIRS:
		for pair in [key,key.reverse()]:
			f.clock+=6.
			probe.body.set_meta("last_mix","")
			mix.strike(f,probe,20.,pair[0],true)
			var before:float=probe.hp
			mix.strike(f,probe,20.,pair[1],true)
			check(probe.hp<before and probe.body.get_meta("last_mix")==mix.PAIRS[key],"Both orders: "+pair)
			mix.strike(f,probe,0.,pair[0],true)
			check(probe.body.get_meta("mix_element")=="","Reaction briefly consumes aura")
	f.clock+=6.
	mix.strike(f,probe,0.,"W",true)
	f.clock+=4.1
	probe.body.set_meta("last_mix","")
	mix.strike(f,probe,12.,"F",true)
	check(probe.body.get_meta("last_mix")=="","An expired aura cannot react")

	game._menu()
	game._select_mode("boss_rush")
	game._start()
	f.hp=f.max_hp*.23
	game.ui.update_hud(f.snapshot())
	check(game.ui.widgets.damage_edge.visible and game.ui.widgets.damage_edge.material.get_shader_parameter("critical")>0,"Boss rush shares persistent red health edges")

	print("ELEMENT MATRIX ",JSON.stringify(results),"  failures=",failures)
	game.queue_free()
	await create_timer(.45).timeout
	quit(1 if failures else 0)
