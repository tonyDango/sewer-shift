extends SceneTree
var game
var f
var checks:=0
var failures:=0
var shots:=""
func _initialize() -> void: run.call_deferred()

func check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func snap(label:String) -> void:
	if shots=="": return
	if game.state=="play":
		game._game_camera(0,true)
		game.ui.update_hud(f.snapshot())
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(label+".png"))

func accept() -> void:
	game.ui._choose(f.chosen_ids[0])
	game.ui.sheets.confirm.pressed.emit()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._select_mode("shooter")
	game.prefs.run_seed=203
	game.set_process(false)
	await snap("cover")
	game._start()
	f=game.fight
	f.set_physics_process(false)
	var w=f.water
	var c=w.contract
	var cores=w.cores
	var start:float=f.tide.started_at
	game.combat_view.pitch=deg_to_rad(-6.)
	game._game_camera(0,true)
	f.clock=start+19.
	c.tick(f,.01)
	check(c.event==0,"No event before briefing")
	f.clock+=1.1
	c.tick(f,.01)
	check(c.event==1 and f.snapshot().contract.event==1,"First marker")
	var dir:Vector3=f.hero.position.direction_to(c.at).slide(Vector3.UP).normalized()
	game.combat_view.yaw=atan2(-dir.x,-dir.z)
	f.hero.rotation.y=atan2(dir.x,dir.z)
	f.hero.position=c.at-dir*7.
	w.ammo=0
	check(w.reload(f,false),"Automatic reload")
	var zone:Vector2=w.gold_zone
	check(zone.x>=.269 and zone.y<=.911 and is_equal_approx(zone.y-zone.x,.14),"Narrow reachable reload zone")
	w.reload_elapsed=w.reload_length*(zone.x+zone.y)*.5
	check(w.snapshot().gold_zone==zone,"Stable HUD gold interval")
	await snap("pump")
	check(w.pump_tap() and w.active("boost") and w.ammo==w.capacity and w.prepared_focus,"Perfect reload")
	w.ammo=2
	w.reload(f)
	check(w.gold_zone!=zone,"Manual reload rerolls window")
	check(w.pump_tap() and not w.pump_tap() and w.mistimed,"Miss costs time and cannot retry")
	w.finish_reload()
	f.hero.position=c.at-dir*3.
	c.tick(f,3.)
	var hold:float=c.progress
	f.hero.position=c.at-dir*6.
	c.tick(f,1.)
	check(c.progress==hold,"Leave grace")
	c.tick(f,1.)
	check(c.progress<hold,"Decay")
	f.hero.position=c.at-dir*3.
	c.tick(f,3.)
	check(c.waves==2,"Two waves")
	c.tick(f,4.)
	f._offer_if_ready()
	check(w.cores.pending and f.chosen_ids.size()==3 and c.event==0,"Capture and draft")
	var old:Array=f.chosen_ids.duplicate()
	f.redraw_hand()
	check(f.chosen_ids==old,"No core reroll")
	await snap("cores")
	accept()
	check(cores.owned.size()==1 and f.running,"Core installed")
	f.xp=f.xp_next
	f._offer_if_ready()
	var chosen:String=f.chosen_ids[1]
	var left:int=f.deck.rerolls
	game.ui._choose(chosen)
	game.ui.sheets.redraw.pressed.emit()
	check(f.deck.rerolls==left-1 and f.chosen_ids[0]==chosen and f.chosen_ids.size()==3,"Pinned redraw")
	check(game.ui.sheets.confirm.disabled,"Redraw clears confirmation")
	await snap("parts")
	accept()
	f.clock=start+127.
	c.tick(f,.03)
	check(c.event==2 and c.target!=null,"Elite")
	c.target.body.position=f.hero.position+dir*8.
	c.tick(f,.01)
	await snap("elite")
	f._hit(c.target,100000.,Vector3.ZERO)
	f._offer_if_ready()
	check(cores.pending and f.chosen_ids.size()==3 and old[0] not in f.chosen_ids,"Unique elite draft")
	accept()
	check(cores.owned.size()==2 and f.running,"Two successes")
	for key:String in cores.DATA:
		var row:Array=cores.DATA[key]
		var route:String=row[2]
		var parts:Dictionary={route+"0":5}
		check(not cores.linked(key,parts),"Ranks not sockets")
		parts[route+"A"]=1
		check(cores.linked(key,parts),"Two parts link "+key)
	cores.owned.clear()
	for key:String in cores.DATA: cores.owned.append(key)
	for route in ["M","D","O","V","R","H","G"]:
		f.stacks[route+"0"]=1
		f.stacks[route+"A"]=1
	var victim=f._spawn_at(21,f.hero.position+dir*4.)
	var second=f._spawn_at(22,victim.body.position+Vector3.RIGHT)
	victim.hp=10000.
	second.hp=10000.
	w.works.relic.ready_at=f.clock+30.
	w.ammo=0
	w.reload(f,false)
	w.reload_elapsed=w.reload_length*(w.gold_zone.x+w.gold_zone.y)*.5
	w.pump_tap()
	check(w.guard_buffer>=16. and w.works.active.size()>=2,"Guard and impellers")
	cores.on_cast(w,"e",w.muzzle(),dir)
	cores.on_cast(w,"r",w.muzzle(),dir)
	cores.on_hurt(w)
	cores.on_evade(w)
	cores.on_land(w)
	f.evade.cooldown=2.
	cores.on_pickup(w,18)
	check(w.loaded_e and f.evade.cooldown==0. and w.works.relic.ready_at<=f.clock+21.,"Pickup and C cooldown")
	f.q_cd=5.
	cores.on_hit(w,{"root":77,"focus":true,"last":true,"first":false},victim)
	check(victim.hp<10000 and second.hp<10000 and f.q_cd==3.,"Focus arcs, frost and kiln")
	f.clock+=1.
	cores.tick(w)
	check(cores.events.is_empty() and w.works.active.size()>=8,"Echo, discharges, swarms")
	w.works.tick(w,.05,w.muzzle(),dir)
	cores.owned.resize(6)
	game.ui.latest=f.snapshot()
	game.ui.sheets.show_pause()
	game.state="pause"
	await snap("loadout")
	c.reset()
	f.clock=start+127.
	c.tick(f,.01)
	f.clock=start+219.
	c.tick(f,.01)
	check(c.event==0 and not cores.pending,"No late reward")
	for i in 3:
		var enemy=f._spawn_at([16,17,18][i],f.hero.position+Vector3.FORWARD*12.)
		enemy.hp=enemy.life*.49
		f._begin_enemy_attack(enemy)
		check(enemy.move.tech==["sluice","vespers","caldera"][i],"Each chapter has its own second phase")
		for j in 2:
			enemy.beat_index=j
			f._enemy_contact(enemy,enemy.move.beats[j])
		check((f.shots.size()>=14 if i==0 else f.pressure_weapons.pending.size()>=5),"Volley generated")
	game._menu()
	game._select_mode("boss_rush")
	game._start()
	f.set_physics_process(false)
	var boss=f.mobs[0]
	boss.body.position=f.hero.position+Vector3.FORWARD*1.45
	f.atk_dir=Vector3.FORWARD
	f.attack_stage=1
	f.stacks["counter_flow"]=1
	for i in 4: f.duel.bank(f)
	check(f.snapshot().counter_beats==3,"Counter capped at three")
	var hp:float=boss.hp
	f._light_contact()
	check(boss.hp<hp and f.ult>=18 and f.duel.beats==0,"Light consumes counter and grants energy")
	f.duel.bank(f)
	f.invuln=0.
	f.grace_time=0.
	f.shield=false
	f._take_damage(10.)
	check(f.duel.beats==0,"Hit resets counter")
	game._menu()
	print("SALVAGE checks=",checks," failures=",failures)
	game.queue_free()
	await create_timer(.4).timeout
	quit(1 if failures else 0)
