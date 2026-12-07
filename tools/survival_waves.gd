extends SceneTree
var game
var f
func _initialize(): run.call_deferred()
func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	f=game.fight
	for id in ["P","L","F","I","W"]:
		game._menu()
		game._select_mode("shooter")
		game.prefs.nozzle=id
		game.prefs.run_seed=20261206
		game._start()
		f.set_physics_process(false)
		game.set_process(false)
		Input.action_press("fire")
		var frame:=0
		while game.state!="result" and f.clock<720:
			frame+=1
			# This is a lifecycle / waves run. Guarantee survival to cover all six chapters.
			f.hp=f.max_hp
			if game.state=="mutation": game._close_mutation()
			if not f.running:
				if f.chosen_ids.size(): game._upgrade(f.chosen_ids[0])
				else: break
			if frame%8==0:
				var nearest=null
				var best:=INF
				for m in f.mobs:
					if m.hp<=0: continue
					var dist:float=m.body.position.distance_to(f.hero.position)
					if dist<best:
						best=dist
						nearest=m
				if nearest:
					var a:Vector3=f.water.rig.muzzle()
					var d:Vector3=a.direction_to(f.water.center(nearest))
					f.view_forward=Vector3(d.x,0,d.z).normalized()
					f.water.set_ray(a,d)
				if frame%48==0: f.water.cast(f,"e")
				if frame%24==0: f.water.cast(f,"r")
			f._physics_process(1.0/30)
			if frame%64==0: await physics_frame
			if frame%3000==0: print("WAVE ",id," ",f.clock)
		Input.action_release("fire")
		print("COMPLETE ",id," clock=",f.clock," kills=",f.kills," waves=",f.wave+1," state=",game.state)
		if f.clock<719.99 and not f.tide.final_down: quit(1);return
	quit()
