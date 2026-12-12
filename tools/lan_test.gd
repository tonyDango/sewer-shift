extends SceneTree
# Run one host and N-1 guest processes. Files are test rendezvous only; all game
# state, damage, movement, hands and transitions use the game's ENet connection.
var game
var lan
var f
var seat:=1
var count:=4
var folder:=""
var failures:=0
var capture:=false
var ending:=""

func _initialize() -> void: run.call_deferred()

func check(ok:bool,name:String) -> void:
	if not ok:
		failures+=1
		push_error("LAN "+str(seat)+" "+name)

func mark(key:String,value:="ok") -> void:
	var output:=FileAccess.open(folder.path_join(key+str(seat)),FileAccess.WRITE)
	output.store_string(value)
	output.close()

func wait_for(condition:Callable,label:String,limit:=18.) -> bool:
	var end:=Time.get_ticks_msec()+int(limit*1000.)
	while not condition.call() and Time.get_ticks_msec()<end: await create_timer(.03).timeout
	var ok:bool=condition.call()
	check(ok,label)
	return ok

func barrier(key:String) -> void:
	mark(key)
	await wait_for(func():
		for j in range(1,count+1):
			if not FileAccess.file_exists(folder.path_join(key+str(j))): return false
		return true,key)

func snap(label:String) -> void:
	if not capture: return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label+".png"))

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--capture": capture=true
		if arg.begins_with("--ending="): ending=arg.get_slice("=",1)
		if arg.begins_with("--seat="): seat=int(arg.get_slice("=",1))
		if arg.begins_with("--count="): count=int(arg.get_slice("=",1))
		if arg.begins_with("--marks="): folder=arg.trim_prefix("--marks=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	lan=game.lan
	f=game.fight
	lan.open()
	if seat==1:
		lan.host()
		check(lan.room_code.is_valid_int() and lan.room_code.length()==6,"six digit room code")
		mark("code",lan.room_code)
	else:
		await wait_for(func():return FileAccess.file_exists(folder.path_join("code1")),"host shares room code")
		var code:=FileAccess.get_file_as_string(folder.path_join("code1"))
		lan.join("12a34")
		check(not lan.searching and lan.peer==null,"reject invalid lobby input")
		if seat==2:
			lan.join("999999" if code!="999999" else "999998")
			await wait_for(func():return not lan.searching,"wrong code search times out",7.)
			check(lan.peer==null and "未找到" in lan.room.status.text,"wrong code does not connect")
		lan.room.field.text=code
		lan.room.field.text_submitted.emit(code)
	if not await wait_for(func():return lan.roster.size()==count,"lobby"):
		quit(1)
		return
	check(lan.room_code==FileAccess.get_file_as_string(folder.path_join("code1")),"same code for everyone")
	await snap("room")
	await barrier("lobby")
	if seat==1:
		if count==4:
			var probe:=preload("res://lan_directory.gd").new()
			check(probe.search(lan.room_code),"full lobby query")
			var result:=""
			while result=="":
				await physics_frame
				result=probe.poll(1./60.,false)
			check(result=="full","full lobby responds")
			probe.clear()
		lan.launch()
		check(lan.directory.udp==null,"discovery closed during game")
	if not await wait_for(func():return lan.active and f.mobs.size()>=3,"replicated encounter"):
		quit(1)
		return
	await wait_for(func():return lan.world.avatars.size()==count-1,"remote players")
	var m=f.mobs[0]
	var old_hp:float=m.hp
	check(m.life>float(m.body.get_meta("solo_life"))*1.4,"scaled enemy health")
	if seat==1:
		for mob in f.mobs: mob.timer=60.
	await barrier("targets")
	if seat==1: f.water.damage(m,1.,"主射",1,"W")
	await wait_for(func():return m.hp<old_hp,"host hit")
	if seat==2: f.water.damage(m,2.,"主射",2,"F")
	await wait_for(func():return is_instance_valid(f.floats) and f.floats.live.any(func(e):return e.key=="蒸发"),"shared reaction name and damage number")
	await snap("reaction")
	await barrier("reaction")
	if seat==1:
		var at:Vector3=f.water.muzzle()
		m.body.position=f.hero.position+f._view_direction()*4.5
		f.water.set_ray(at,at.direction_to(f.water.center(m)))
		var ammo:int=f.water.ammo
		var before:float=m.hp
		check(f.water.fire(f) and f.water.ammo<ammo and m.hp<before,"primary fire consumes ammo and hits")
	await barrier("shot")
	if seat==2: f.stagger(m,2.)
	await wait_for(func():return m.stun>0.,"guest control reaches host and other peers")
	# Split across sector boundaries. The distant guest physically collects the XP.
	var distant:=Vector3(94.,0,0)
	if seat==2: f.hero.position=distant
	if seat==1:
		await wait_for(func():return f.network.sectors.has(f.network.cell_at(distant)) and lan.positions().any(func(at):return at.distance_to(distant)<5.),"host streams distant teammate")
		f.xp=f.xp_next-1.
		f._drop(distant,2.)
	await wait_for(func():return game.state=="upgrade" and f.chosen_ids.size()==3,"private draft")
	var sequence:int=lan.draft_no
	var held:String=f.chosen_ids[0]
	game.ui._choose(held)
	game.ui.sheets.redraw.pressed.emit()
	check(sequence==lan.draft_no and f.chosen_ids[0]==held,"private reroll maintains draft")
	var permanent:Array=f.chosen_ids.filter(func(id):return not id.begins_with("supply_"))
	var choice:String=permanent[(seat-1)%permanent.size()] if not permanent.is_empty() else f.chosen_ids[0]
	game.ui._choose(choice)
	await snap("draft")
	await barrier("selected")
	check(not f.running,"selection waits for confirmation")
	game.ui.sheets.confirm.pressed.emit()
	await wait_for(func():return not lan.draft and game.state=="play","all confirm")
	check(choice.begins_with("supply_") or f.stacks.has(choice),"personal card applied")
	mark("choice",choice)
	if seat==2: f.hero.position=Vector3(1.3,0,0)
	await barrier("upgraded")
	if seat==1: f.clock=f.tide.started_at+22.
	await wait_for(func():return f.water.contract.event==1,"shared station")
	await barrier("station")
	if seat==1:
		f.hero.position=f.water.contract.at
		f.water.contract.progress=.998
	await wait_for(func():return game.state=="upgrade" and f.chosen_ids.size()==3,"pump draft")
	check(f.chosen_ids[0].begins_with("core_"),"personal cores")
	game.ui._choose(f.chosen_ids[(seat-1)%3])
	game.ui.sheets.confirm.pressed.emit()
	await wait_for(func():return not lan.draft and game.state=="play","cores confirmed")
	check(f.water.cores.owned.size()==1,"individual core awarded")
	await barrier("pump_done")
	if seat==1: f.clock=f.tide.started_at+240.
	await wait_for(func():return f.tide.active_crown!=null,"first night boss")
	await barrier("night")
	if seat==1: f._hit(f.tide.active_crown,99999.,Vector3.ZERO)
	await wait_for(func():return game.state=="upgrade" and f.tide.stage==1,"map swap and relic")
	check(f.chosen_ids[0].begins_with("boss_"),"relic choices")
	game.ui._choose(f.chosen_ids[0])
	game.ui.sheets.confirm.pressed.emit()
	# The chapter banks loose XP, so additional ordinary hands may follow.
	var until:=Time.get_ticks_msec()+3500
	while Time.get_ticks_msec()<until:
		if game.state=="upgrade":
			game.ui._choose(f.chosen_ids[0])
			game.ui.sheets.confirm.pressed.emit()
		await create_timer(.05).timeout
	await barrier("castle")
	await rescue_trial(2,1)
	if count==2: await rescue_trial(1,2)
	await barrier("revive")
	if ending=="win":
		await finish_campaign()
	elif ending=="wipe":
		await wait_for(func():return f.grace_time<=0. and f.invuln<=0.,"revival protection expires")
		await barrier("vulnerable")
		f._take_damage(9999.,true)
		await wait_for(func():return game.state=="result","shared defeat")
		await barrier("defeat")
	else: await departures()
	print("LAN seat=",seat," players=",count," chosen=",choice," ending=",ending," failures=",failures)
	game._menu()
	game.queue_free()
	await create_timer(.4).timeout
	quit(1 if failures else 0)

func rescue_trial(victim:int,helper:int) -> void:
	var key:="rescue"+str(victim)
	f.hero.position=Vector3(1.3*(seat-1),0,0)
	if seat==victim:
		f.invuln=0.
		f.grace_time=0.
		f._take_damage(9999.,true)
	else: f.grace_time=8.
	if not await wait_for(func():return lan.down.size()==1,"knockout replicated",4.): return
	var id:int=lan.down.keys()[0]
	await create_timer(2.65 if victim==2 else 1.1).timeout
	check(lan.down.get(id)==100,"proximity alone cannot rescue")
	var body:Node3D=f.hero if seat==victim else lan.world.avatars[id].body
	check(body.has_node("Lifeline") and body.get_meta("rig").rotation.x < -1.4,"grounded prone pose")
	if seat==victim: check(not f.water.fire(f),"downed player cannot shoot")
	await barrier(key+"prone")
	if seat==helper:
		var here:Vector3=f.hero.position
		var eye:=here+Vector3.UP*1.65
		var target:Vector3=lan.poses[id][0]+Vector3.UP*.4
		check(not lan.try_rescue(eye,Vector3.UP,eye),"must aim at ally")
		f.hero.position+=Vector3(0,0,6)
		var far:Vector3=f.hero.position+Vector3.UP*1.65
		check(not lan.try_rescue(far,far.direction_to(target),far),"too far to rescue")
		f.hero.position=here
		f.water.ammo=f.water.capacity
		for i in 5:
			await wait_for(func():return f.water.cooldown<=0.,"ready to fire",1.)
			f.water.set_ray(eye,eye.direction_to(target))
			var before:int=f.water.ammo
			check(f.water.fire(f) and f.water.ammo<before,"rescue consumes a real shot")
			if not await wait_for(func():return lan.down.get(id)==80-i*20,"rescue hit "+str(i),1.2): break
	if not await wait_for(func():return lan.down.get(id)==0,"resurrection triggered",5.): return
	await create_timer(.91).timeout
	check(lan.down.has(id) and body.get_meta("rig").position.y>.4,"levitation before recovery")
	await wait_for(func():return lan.down.is_empty(),"landed",3.)
	await create_timer(.12).timeout
	check(not body.has_node("Lifeline"),"no leftover effect")
	if seat==victim:
		check(is_equal_approx(f.hp,f.max_hp*.4) and f.grace_time>1.4,"revived with protection")
		check(f.water.rig.gun.visible,"weapon restored")
	await barrier(key+"alive")

func finish_campaign() -> void:
	for stage in [1,2]:
		if seat==1: f.clock=f.tide.started_at+240.
		await wait_for(func():return f.tide.active_crown!=null,"next boss "+str(stage))
		await barrier("crown"+str(stage))
		if seat==1: f._hit(f.tide.active_crown,99999.,Vector3.ZERO)
		if stage==1:
			await wait_for(func():return game.state=="upgrade" and f.tide.stage==2,"hell and final relic")
			var until:=Time.get_ticks_msec()+3000
			while Time.get_ticks_msec()<until:
				if game.state=="upgrade":
					game.ui._choose(f.chosen_ids[0])
					game.ui.sheets.confirm.pressed.emit()
				await create_timer(.05).timeout
			await barrier("hell")
	await wait_for(func():return game.state=="result" and game.records.wins>0,"whole team wins")
	await barrier("win")

func departures() -> void:
	if seat==count: lan.back()
	else: await wait_for(func():return lan.roster.size()==count-1,"disconnect removes teammate")
	if seat==1:
		check(is_equal_approx(lan.factor(false),1.+(count-2)*.52),"difficulty adapts to departure")
	await barrier("leave")
	if seat==1: lan.back()
	elif seat!=count: await wait_for(func():return not lan.active,"host departure")
