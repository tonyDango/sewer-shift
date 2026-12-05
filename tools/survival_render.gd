extends SceneTree
var game
var path: String="user://build-verification"
func _initialize(): run.call_deferred()
func snap(id: String):
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+id+".png")
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): path=arg.trim_prefix("--shots=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(.5).timeout
	game._select_mode("shooter")
	game._prepare_run()
	await create_timer(.35).timeout
	await snap("prepare")
	game.prefs.nozzle="P"
	game._start()
	var f=game.fight
	await create_timer(.6).timeout
	await snap("radar")
	f.xp=f.xp_next
	f._offer_if_ready()
	await create_timer(.35).timeout
	await snap("upgrade")
	game._upgrade(f.chosen_ids[0])
	game._pause()
	game.ui.notebook.open("pause","shooter")
	await create_timer(.35).timeout
	await snap("book")
	game._resume()
	f.set_physics_process(false)
	game.state="play"
	game.ui.show_hud()
	while f.mobs.size()<44:
		var i:int=f.mobs.size()
		f._spawn_at(i%8,Vector3(sin(i*2.4),0,cos(i*2.4))*(5+i%15))
	for m in f.mobs: m.hp=999999
	for i in 7: f.water.pool(Vector3(i-3,0,-5-i),2.8 if i<4 else 3.8,3,i>=4,i)
	f.stacks.D0=1
	f.water.set_ray(f.water.rig.muzzle(),Vector3(.1,-.25,-1).normalized())
	f.water.cast(f,"e")
	var timings:=[]
	var previous:=Time.get_ticks_usec()
	for i in 181:
		f.hp=f.max_hp
		f.clock=.5+fmod(i/60.0,2)
		f.water.tick(f,1.0/60.0)
		f._tick_mobs(1.0/60.0)
		await process_frame
		var now:=Time.get_ticks_usec()
		if i>30: timings.append((now-previous)/1000.0)
		previous=now
	timings.sort()
	print("RENDER ",DisplayServer.window_get_size()," GPU ",RenderingServer.get_video_adapter_name()," CPU ",OS.get_processor_name()," n=",timings.size()," p95=",timings[142]," p99=",timings[148]," enemies=",f.mobs.size()," pools=",f.water.pools.size()," buoy=",f.water.buoy.size()>0)
	f.water.finish()
	game._menu()
	game.queue_free()
	for i in 5: await process_frame
	quit()
