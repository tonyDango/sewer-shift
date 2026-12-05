extends SceneTree

# Fixed input: sixty simulation steps/sec, 120 s, no XP, actives or target movement.
# Every test uses the in-game ray/pool/chain resolver and the actual reload timer.
var game
var count:=30
var guns:="PLFIW"
var output:FileAccess

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var file:="user://range.jsonl"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): file=arg.get_slice("=",1)
		if arg.begins_with("--guns="): guns=arg.get_slice("=",1)
		if arg.begins_with("--count="): count=int(arg.get_slice("=",1))
	output=FileAccess.open(file,FileAccess.WRITE)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	var fight=game.fight
	game.set_process(false)
	for gun in guns:
		for scene in ["king","cluster","split"]:
			for seed_id in count:
				game._menu()
				game._select_mode("shooter")
				game.prefs.nozzle=gun
				fight.practice=true
				game._start()
				fight.set_physics_process(false)
				var water=fight.water
				var rng:=RandomNumberGenerator.new()
				rng.seed=seed_id
				var range_m:=4+rng.randf()*.5
				var first=fight.mobs[0]
				first.body.position=Vector3(0,0,-range_m)
				if scene=="king": first.kind=4
				fight.mobs[1].body.position=Vector3(.32,0,-range_m-.78)
				fight.mobs[2].body.position=Vector3(-.28,0,-range_m-1.72)
				if scene=="split":
					fight.mobs[1].body.position=Vector3(4,2.2,-range_m)
					fight.mobs[2].body.position=Vector3(-4,0,-range_m)
				if scene=="king":
					fight.mobs[1].body.position=Vector3(17,0,12)
					fight.mobs[2].body.position=Vector3(-17,0,12)
				var a:Vector3=water.rig.muzzle()
				water.set_ray(a,a.direction_to(water.center(first)))
				var start_hp:=0.0
				for mob in fight.mobs: start_hp+=mob.hp
				for step in 7200:
					fight.clock=step/60.0
					water.cooldown=maxf(-1.0/60,water.cooldown-1.0/60)
					if water.reload_elapsed>=0:
						water.reload_elapsed+=1.0/60
						if water.reload_elapsed>=water.reload_length: water.finish_reload()
					if water.reload_elapsed<0: water.fire(fight)
					water.advance_payloads(1.0/60)
					water.viz.tick(1.0/60)
					water.fx.tick(1.0/60)
					if step%300==0: await physics_frame
				var remaining:=0.0
				for mob in fight.mobs: remaining+=mob.hp
				output.store_line(JSON.stringify({"gun":gun,"scenario":scene,"seed":seed_id,"DPS":(start_hp-remaining)/120,"shots":water.shots_fired,"reloads":water.complete_reloads}))
				output.flush()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
