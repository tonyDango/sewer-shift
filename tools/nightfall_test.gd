extends SceneTree

const Tide=preload("res://survival_tide.gd")
const Fauna=preload("res://sewer_fauna.gd")
var game
var f
var failures:=0
var checks:=0
var shots:=""
var alerts:=0
var wins:Array[bool]=[]

func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize() -> void: run.call_deferred()

func capture(label:String) -> void:
	if shots=="": return
	if game.state=="play":
		game._game_camera(0,true)
		game.ui.update_hud(f.snapshot())
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(label+".png"))

func pick(id:String) -> void:
	game.ui._choose(id)
	game.ui.sheets.confirm.pressed.emit()

func choices() -> void:
	f.xp=f.xp_next
	f._offer_if_ready()
	var hand:Array=f.chosen_ids.duplicate()
	check(hand.size()==3 and game.state=="upgrade" and game.ui.sheets.confirm.disabled,"Three cards, no default purchase")
	if hand.size()!=3: return
	game.ui._choose(hand[0])
	game.ui._choose(hand[1])
	check(not f.running and game.ui.sheets.pending_card==hand[1] and f.stacks.is_empty(),"Re-select without buying")
	game.ui.confirm_upgrade(hand[0])
	check(not f.running,"Stale or mismatched confirmation ignored")
	await capture("choice")
	game.ui.sheets.confirm.pressed.emit()
	check(f.running and f.stacks.has(hand[1]) and not f.stacks.has(hand[0]),"Only the confirmed second card is equipped")

func rosters() -> void:
	var used:Dictionary={}
	for stage in 3:
		var roster:Dictionary={}
		for j in 2:
			for pack in Tide.CHAPTERS[stage*2+j].packs:
				for id in pack: roster[id]=true
		check(roster.size()>=5,"Five species per map")
		for id in roster:
			check(not used.has(id) and Fauna.SETS[id].size()>=2,"Unique native species with moves")
			check(stage!=0 or Fauna.SPEC[id][5]==0.,"Sewer roster is terrestrial")
			used[id]=true

func chapters() -> void:
	var held:Dictionary=f.stacks.duplicate()
	for stage in 3:
		check(f.tide.stage==stage and f.network.stage==stage,"World and encounter chapter agree")
		f.clock=f.tide.started_at+1.
		game.ui.update_hud(f.snapshot())
		check(game.ui.widgets.location.visible and game.ui.widgets.chapter_title.text==Tide.MAPS[stage],"Map name on entry")
		game.combat_view.yaw=[.63,.52,-.84][stage]
		game.combat_view.pitch=deg_to_rad(2.)
		if shots!="":
			# Frame native species in the new chapter while each title is on screen.
			game._game_camera(0.,true)
			var forward:Vector3=-game.camera.global_basis.z.slide(Vector3.UP).normalized()
			var right:=forward.cross(Vector3.UP)
			f.hero.rotation.y=atan2(forward.x,forward.z)
			if stage>0:
				var pair:Array=[23,24] if stage==1 else [25,27]
				for j in pair.size():
					var guard=f._spawn_at(pair[j],f.hero.position+forward*(8.+j*2.)+right*(3.2-j*6.))
					guard.body.rotation.y=atan2(-forward.x,-forward.z)
			await create_timer(2.4).timeout
		await capture(["sewer","castle","hell"][stage])
		f.clock=f.tide.started_at+239.95
		f._physics_process(.02)
		check(f.tide.active_crown==null and f.tide.remaining(f.clock)>0.,"No early boss")
		for i in 9:
			f._spawn_at(Tide.CHAPTERS[stage*2].packs[0][0],f.hero.position+Vector3.RIGHT*(11.+i*.6))
		f._physics_process(.05)
		check(f.mobs.size()<=3+stage,"Night thins existing packs before new reinforcements")
		var boss=f.tide.active_crown
		check(boss!=null and f.tide.night() and f.tide.remaining(f.clock)==0.,"Boss at four minutes")
		if boss==null: return
		check(boss.breed==Fauna.BOSSES[stage] and (boss.altitude>0)==(stage==1),"Correct boss and flight")
		f.clock+=.65
		game.ui.update_hud(f.snapshot())
		check(game.ui.widgets.night_sign.visible and game.ui.widgets.clock.text=="夜战","Nightfall title and clock")
		await capture("night"+str(stage))
		var center:Vector3=f.tide.center
		var health:float=f.hp
		f.hero.position=center+Vector3.RIGHT*31.
		f.tide.boundary(f,.35)
		check(f.hp==health and f.tide.outside,"Can cross boundary with grace")
		for j in 20: f.tide.boundary(f,.1)
		check(f.hp<health-6.,"Repeated shadow damage")
		health=f.hp
		await capture("outside"+str(stage))
		f.hero.position=center
		f.tide.boundary(f,2.)
		check(f.hp==health and not f.tide.outside,"Re-entry stops damage")
		f.clock+=165.
		f.tide.tick(f,.05)
		check(is_equal_approx(f.tide.radius,14.-2.*stage) and f.tide.active_crown==boss and f.running,"Stable final circle, no auto victory")
		check(is_equal_approx(f.tide.circle_radius(8.),30.) and is_equal_approx(f.tide.circle_radius(75.),f.tide.circle_radius(88.)),"Two contractions with rest")
		var prev:float=f.tide.circle_radius(0.)
		for j in 161:
			var next:float=f.tide.circle_radius(j)
			check(next<=prev+.0001 and prev-next<.30,"Circle speed bounded")
			prev=next
		if stage==2:
			var moves:Dictionary={}
			for i in 8: moves[Fauna.select(boss.breed,i,true).name]=true
			check(moves.size()==8,"Eight distinct enraged attacks")
		f._hit(boss,boss.life*3.,Vector3.ZERO)
		if stage==2:
			f._physics_process(.02)
			check(game.state=="result" and wins==[true],"Kill the third boss to win")
			break
		var clock:float=f.clock
		check(f.tide.crossing==0. and game.state=="play","Passage precedes reward")
		for j in 9: f._physics_process(.1)
		await capture("closing"+str(stage))
		for j in 6: f._physics_process(.1)
		check(f.tide.mist()>.99 and f.tide.stage==stage,"Old world occluded before swap")
		await capture("mist"+str(stage))
		for j in 3: f._physics_process(.1)
		check(f.network.stage==stage+1 and f.tide.mist()>.99 and f.mobs.is_empty(),"New world loaded at full blackout, empty encounter")
		for j in 19:
			if f.tide.crossing>=0.: f._physics_process(.1)
		check(f.clock==clock and game.state=="upgrade" and f.chosen_ids[0].begins_with("boss_"),"Passage pauses clock and leads to boss reward")
		while game.state=="upgrade":
			pick(f.chosen_ids[0])
			if game.state=="mutation": game._close_mutation()
		check(f.tide.remaining(f.clock)==240. and f.stacks.has(held.keys()[0]),"Full new timer and preserved build")
	check(alerts==3,"Exactly three nightfall events")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	rosters()
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	f=game.fight
	game._select_mode("shooter")
	game.prefs.run_seed=133
	game._start()
	game.set_process(false)
	f.set_physics_process(false)
	f.feedback.connect(func(cue:String,_power:float): if cue=="flood_reversal": alerts+=1)
	f.finished.connect(func(won:bool): wins.append(won))
	await choices()
	await chapters()
	game._menu()
	print("NIGHT TEST checks=",checks," failures=",failures)
	for voice in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		voice.stop()
		voice.stream=null
	await create_timer(.4).timeout
	game.queue_free()
	await create_timer(.5).timeout
	quit(1 if failures else 0)
