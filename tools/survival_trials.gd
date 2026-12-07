extends SceneTree

# Deterministic input driver. Enemies, resources, incoming damage, upgrades and the
# survival clock go through the same director as normal play. Never edits health.
var game
var f
var out: FileAccess
var defensive:=false
var first_seed:=0
var count:=1
var guns:="PLFIW"
var wanted: Array=[]
var weapon: String
var won:=false
var first_boss_at:=-1.0
var boss_time:=-1.0
var has_boss:=false

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var filename:="user://trials.jsonl"
	for arg in OS.get_cmdline_user_args():
		var value:=arg.get_slice("=",1)
		if arg=="--retreat": defensive=true
		if arg.begins_with("--first="): first_seed=int(value)
		if arg.begins_with("--count="): count=int(value)
		if arg.begins_with("--guns="): guns=value
		if arg.begins_with("--output="): filename=value
	out=FileAccess.open(filename,FileAccess.WRITE)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	f=game.fight
	f.finished.connect(func(v): won=v)
	for seed_id in range(first_seed,first_seed+count):
		for letter in guns:
			weapon=letter
			await trial(seed_id)
	out.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit()

func trial(seed_id: int) -> void:
	game._menu()
	game._select_mode("shooter")
	game.prefs.run_seed=seed_id
	game._start()
	game.set_process(false)
	f.set_physics_process(false)
	wanted={"P":["PB","G0","GB","PB2","JP","PA","PK"],"L":["LB","R0","RB","LB2","JL","LA","LK"],"F":["FA","H0","HA","FA2","JF","FB","FK"],"I":["IA","O0","OA","IA2","JI","IB","IK"],"W":["WA","D0","DA","WA2","JW","WB","WK"],"T":[],"S":[]}[weapon]
	wanted=[weapon+"0",weapon+"E",weapon+"Q",weapon+"X"]+wanted if weapon in ["P","L","F","I","W"] else wanted
	if weapon=="T": wanted=["D0","DX","R0","RE","M0","MQ","DA","DB","RB","RA","MK","RK"]
	if weapon=="S": wanted=["H0","HE","O0","OX","G0","GA","GB","HA","HB","OA","OK","HK"]
	won=false
	first_boss_at=-1
	boss_time=-1
	has_boss=false
	var frame:=0
	var move_input:=[]
	var evade_frame:=-1000
	while game.state!="result" and f.clock<1050.0:
		frame+=1
		if not f.running:
			if f.chosen_ids.is_empty(): break
			if f.level<7 and f.deck.rerolls>0 and not wanted.any(func(id): return id in f.chosen_ids): f.redraw_hand()
			var choice:String=f.chosen_ids[0]
			var priority:=wanted+["supply_med","H0","HA","M0","R0"]
			if defensive:
				priority=(["supply_med"] if f.hp<f.max_hp*.68 else [])+wanted+["H0","G0","HA","M0"]
			if not f.stacks.has(weapon+"0"):
				for candidate in f.chosen_ids:
					if candidate.left(1) not in ["P","L","F","I","W"]:
						choice=candidate
						break
			for id in priority:
				if id in f.chosen_ids:
					choice=id
					break
			Input.action_release("fire")
			game._upgrade(choice)
			if game.state=="mutation": game._close_mutation()
			f._physics_process(1.0/30)
			continue
		var water=f.water
		if frame%4==1:
			var best:=INF
			var nearest=null
			var boss=false
			var crown=null
			for m in f.mobs:
				if m.hp<=0: continue
				if m.kind==4:
					boss=true
					crown=m
				var d:float=m.body.position.distance_to(f.hero.position)
				if d<best:
					best=d
					nearest=m
			if boss and first_boss_at<0: first_boss_at=f.clock
			if has_boss and not boss and boss_time<0: boss_time=f.clock-first_boss_at
			has_boss=boss
			for key in move_input: Input.action_release(key)
			move_input.clear()
			if nearest:
				var at:Vector3=water.rig.muzzle()
				var priority_target=crown if crown!=null and best>3.5 and water.solid(at,water.center(crown)).is_empty() else nearest
				var target:Vector3=water.center(priority_target)
				var d:Vector3=at.direction_to(target)
				f.view_forward=Vector3(d.x,0,d.z).normalized()
				water.set_ray(at,d)
				# Keep a tangential route around the arena, bending toward reachable XP.
				var spot:Vector3=f.hero.position
				var radial:=spot-Vector3(crown.body.position.x,0,crown.body.position.z) if crown!=null else Vector3(spot.x-f.clock*.06,0,spot.z)
				var move:=radial.cross(Vector3.UP).normalized() if radial.length()>1 else Vector3.RIGHT
				move-=radial.normalized()*clampf((radial.length()-14)*.3,-.4,2)
				if best<4: move-=(nearest.body.position-spot).normalized()
				elif f.drops.size():
					var near_drop=null
					var near_dist:=7.0
					for drop in f.drops:
						var dd:float=drop.body.position.distance_to(spot)
						if dd<near_dist:
							near_drop=drop
							near_dist=dd
					if near_drop: move+=spot.direction_to(near_drop.body.position)
				if defensive: move=escape_route(move,spot)
				var sx:=move.dot(f.view_forward.cross(Vector3.UP))
				var sy:float=move.dot(f.view_forward)
				if absf(sx)>.22: move_input.append("move_right" if sx>0 else "move_left")
				if absf(sy)>.22: move_input.append("move_up" if sy>0 else "move_down")
				for key in move_input: Input.action_press(key)
				if defensive and f.field.id=="" and not f.evade.busy():
					for wave in f.hazards.waves:
						var gap:float=spot.distance_to(wave.center)-wave.radius
						if not wave.resolved and gap>0 and gap<wave.speed*.40: f.field.start_jump()
				if (best<2.1 or (defensive and incoming())) and frame-evade_frame>=21:
					if f.evade.begin(f): evade_frame=frame
				elif defensive and water.ammo>0 and water.ammo<=water.capacity/2 and water.reload_elapsed<0 and best>3 and not water.loaded_e:
					water.reload(f)
				elif best<(5.0 if defensive else 3.5) and f.q_cd<=0: water.cast(f,"q")
				elif water.works.relic.form!="" and water.works.relic.ready_at<=f.clock and (crown!=null or best<8): water.cast(f,"special")
				elif f.ult>=100: water.cast(f,"r")
				elif f.e_cd<=0 and best<12:
					water.set_ray(at,at.direction_to(nearest.body.position))
					water.cast(f,"e")
			if best>6 and weapon in ["S","I","W","L"]:
				Input.action_press("aim")
			else: Input.action_release("aim")
			if water.reload_elapsed<0:
				Input.action_press("fire")
			else: Input.action_release("fire")
		f._physics_process(1.0/30)
		if frame%120==0: await physics_frame
	for key in move_input+["fire","aim"]: Input.action_release(key)
	out.store_line(JSON.stringify({"seed":seed_id,"gun":weapon,"chapter":f.tide.stage+1,"win":won,"time":f.clock,"level":f.level,"kills":f.kills,"relic":f.water.works.relic.form,"relic_mod":f.water.works.relic.part,"boss_ttk":boss_time,"build":f.stacks.keys(),"reloads":f.water.complete_reloads,"ultimates":Array(f.water.activations)}))
	out.flush()

func incoming() -> bool:
	for m in f.mobs:
		if m.move.is_empty() or m.beat_index>=m.move.beats.size(): continue
		var beat:Array=m.move.beats[m.beat_index]
		if absf(float(beat[f.EnemyMoves.AT])-m.attack_elapsed)<.23 and f._enemy_reaches(m,beat): return true
	for s in f.shots:
		var predicted:Vector3=s.body.position+s.velocity*.17
		if predicted.distance_to(f.hero.position+Vector3.UP)<2.0: return true
	return false

func escape_route(preferred:Vector3,spot:Vector3) -> Vector3:
	var best:=-INF
	var winner:=preferred
	for i in 16:
		var dir:=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/16.0)
		var next:=spot+dir*5
		var score:=dir.dot(preferred.normalized())*.5
		if f.tide.night():
			var offset:Vector3=(next-f.tide.center).slide(Vector3.UP)
			score-=2.8*maxf(0.,offset.length()-f.tide.radius+2.4)
		if f.network!=null and (f.network.obstacle(next,.58) or f.network.obstacle(spot+dir*2.3,.58)): score-=16.0
		for m in f.mobs:
			if m.hp<=0: continue
			var nearest:=Geometry3D.get_closest_point_to_segment(m.body.position,spot+dir,next)
			var gap:float=m.body.position.distance_to(nearest)-m.size
			score-=4.5/maxf(.2,gap+.35)
		if score>best:
			best=score
			winner=dir
	return winner
