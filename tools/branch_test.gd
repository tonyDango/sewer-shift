extends SceneTree

const Builds=preload("res://water_builds.gd")
const Graph=preload("res://mod_tree.gd")
const Reactions=preload("res://mod_reactions.gd")
var game
var f
var w
var failed:=0
var shots:=""

func _initialize() -> void: run.call_deferred()

func check(ok:bool,message:String) -> void:
	if not ok:
		failed+=1
		push_error(message)

func decks() -> void:
	var rng:=RandomNumberGenerator.new()
	var hands:=0
	var without_successor:=0
	for route:String in Builds.ROUTES:
		var branches:={}
		for id:String in Graph.nodes:
			var n:Dictionary=Graph.nodes[id]
			if n.route!=route: continue
			check(not Builds.legal(id,{},30),"No unopened branch offered")
			for p:String in n.parents:
				var installed:={route+"0":1}
				installed[p]=1
				check(Builds.legal(id,installed,8),"Each incoming edge unlocks "+id)
			if n.layer==2: branches[id]=false
		branches[route+"A"]=false
		branches[route+"B"]=false
		check(branches.size()==8,"Eight second-layer branches")
		for seed_id in 100:
			rng.seed=1000*seed_id+route.unicode_at(0)
			var deck:=Builds.new()
			var stacks:={route+"0":1}
			var last_pick:=route+"0"
			for level in range(2,20):
				var previous:=[]
				for deal in (2 if level==4 else 1):
					var choices:=deck.draw(stacks,level,rng,.32 if level==10 else .82,previous,level*32.)
					hands+=1
					check(choices.size()==3 and choices[0]!=choices[1] and choices[1]!=choices[2] and choices[0]!=choices[2],"Three distinct choices")
					var next:=Builds.children(last_pick).filter(func(k):return Builds.legal(k,stacks,level))
					if not next.is_empty() and not choices.any(func(k): return k in next): without_successor+=1
					var categories:={}
					for item:String in choices: categories[Builds.route(item)]=true
					check(categories.size()==choices.size(),"Routes distinct within the hand")
					for id:String in choices:
						check(Builds.legal(id,stacks,level),"A dealt card can be installed")
						if id in branches: branches[id]=true
					previous=choices
				var picked:String=previous[rng.randi_range(0,2)]
				if picked not in Builds.SUPPLY:
					stacks[picked]=int(stacks.get(picked,0))+1
					last_pick=picked
		check(false not in branches.values(),"All eight branches can appear for "+route)
	check(without_successor>100,"A successor is never reserved a slot")
	var ratios:=[]
	for phase in 3:
		var v:=Graph.value(5.,6.,5.,1.3,5.,3.,phase)
		check(is_equal_approx(v,[18.59,21.51,25.56][phase]),"Requested phase weights")
		ratios.append(Graph.score("F:s",{"F0":1,"FA":1},phase)-Graph.score("F:c",{"F0":1,"FA":1},phase))
	check(ratios[0]<ratios[1] and ratios[1]<ratios[2],"Relative value of a riskier interactive branch grows")
	print("BRANCH DRAFT hands=",hands," nodes=",Graph.nodes.size()," relative scores=",ratios)

func begin() -> void:
	game._menu()
	game._select_mode("shooter")
	game.prefs.run_seed=715
	f.practice=false
	game._start()
	game.set_process(false)
	f.set_physics_process(false)
	w=f.water

func offer(id:String) -> void:
	f.running=false
	f.chosen_ids.assign([id])
	game._offer([Builds.card(id,f.stacks)])
	game.ui._choose(id)
	game.ui.confirm_upgrade(id)

func capture(label:String) -> void:
	if shots=="": return
	await create_timer(.26).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(label+".png"))

func flow() -> void:
	begin()
	check(not game.ui.widgets.dial.visible and not game.ui.widgets.slots[4].visible,"New run hides locked gauges")
	offer("F0")
	offer("F:c")
	check(game.ui.widgets.dial.visible and game.ui.widgets.dial.count==2,"Two selected nodes shown during play")
	await capture("hud")
	game.ui.notebook.open("pause","shooter")
	var chart=game.ui.stage.find_child("Branch_F_c",true,false)
	check(chart!=null,"Interactive tree opens on the active element")
	if chart:
		chart.pressed.emit()
		check(chart.get_parent().selected=="F:c","Selecting a node exposes its own connections")
	await capture("chart")
	game.ui.show_hud()
	f.xp=f.xp_next
	f._offer_if_ready()
	check(game.state=="upgrade","Natural XP threshold opens the draft")
	await capture("draft")
	game._upgrade(f.chosen_ids[0])
	for id in ["F:d","F:e","F:f","F:g"]:
		if Builds.mutation_points(f.stacks,"F")>=4: break
		if not f.stacks.has(id): offer(id)
	check(game.state=="play" and not f.stacks.has("FX"),"Four parts leave X unchanged")
	f.xp=f.xp_next+1
	offer("F:h")
	check(game.state=="mutation" and game.ui.page=="mutation" and not f.running and f.pending_mutation=="FX","Fifth part pauses for X")
	var clock_before:float=f.clock
	f._physics_process(.2)
	check(is_equal_approx(clock_before,f.clock),"Combat clock frozen")
	check(game.ui.stage.find_child("AcceptMutation",true,false)!=null,"Explicit acknowledgement is present")
	game._upgrade("F:c")
	check(game.state=="mutation","Old draft cannot skip the popup")
	await capture("mutation")
	game.ui.stage.find_child("AcceptMutation",true,false).pressed.emit()
	check(game.state=="upgrade" and f.chosen_ids.size()==3,"Banked XP opens after accepting")
	game._upgrade(f.chosen_ids[0])
	check(game.state=="play" and game.ui.widgets.dial.complete,"HUD names the active form")
	f.ult=100
	w.lock=0
	check(w.cast(f,"r") and w.works.active.back().id=="FX","Acknowledged mutation is the actual X")
	offer("F:j")
	check(game.state=="play","Later upgrades do not reopen the same mutation")
	begin()
	offer("O0")
	offer("OX")
	check(game.state=="play" and not game.ui.widgets.dial.visible,"Support optics leave the element dial free")
	begin()
	check(f.pending_mutation=="" and w.branches.by_event.is_empty(),"Fresh run has no old branches")

func reactions() -> void:
	begin()
	f.clock=11
	f.hero.position=Vector3.ZERO
	for i in f.mobs.size():
		var m=f.mobs[i]
		m.body.position=Vector3((i-1)*.4,0,-4-i*.6)
		m.life=100000.
		m.hp=m.life
	var target=f.mobs[0]
	w.set_ray(w.muzzle(),w.muzzle().direction_to(w.center(target)))
	# Exercise every recipe and price on actual combat actors, independently.
	var exercised:=0
	for id:String in Graph.nodes:
		var r=Reactions.new()
		r.equip(id)
		var row:Dictionary=Graph.nodes[id]
		w.ammo=20
		f.ult=55.
		f.hp=f.max_hp*.3
		f.clock+=9.
		w.infect(target,0)
		w.heat(target,2,"测试",0)
		r.trigger(w,row.event,w.center(target))
		check(r.ready.has(id),"Live handler ran "+id)
		r.tick(w)
		exercised+=1
		if row.cost!="":
			r.ready.clear()
			w.ammo=0
			f.ult=0.
			r.trigger(w,row.event,w.center(target))
			check(not r.ready.has(id),"No proc without the specified resource "+id)
		w.works.stop()
		w.viz.tick(8.)
		w.fx.tick(8.)
	w.branches=Reactions.new()
	w.branches.equip("F:c")
	w.dash_from=Vector3.ZERO
	w.dash_to=Vector3(0,0,-2)
	w.returning=false
	w.landed()
	check(w.branches.ready.has("F:c"),"Actual Q landing triggers the purchased card")
	w.branches.equip("R:c")
	w.ammo=0
	f.ult=10
	w.finish_reload()
	check(w.branches.ready.has("R:c") and f.ult>10,"An empty reload charges X")
	w.branches.equip("G:c")
	w.ammo=0
	w.pickup(11)
	check(w.ammo==0,"Partial sample does not trigger early")
	w.pickup(1)
	check(w.ammo==3,"Picking up the twelfth XP grants the water")
	w.branches.equip("I:o")
	f.ult=100
	w.lock=0
	check(w.cast(f,"r") and w.branches.timers.has("iceguard"),"Ice capstone starts the timed screen through X")
	f._spawn_shot(Vector3(0,1.4,-2),Vector3.BACK,4.,12.)
	w.branches.tick(w)
	var shot:Dictionary=f.shots.back()
	check(shot.get("intercepted",false),"An incoming live projectile is intercepted")
	f._tick_shots(.02)
	check(not f.shots.has(shot),"Director retires intercepted projectile once")
	# Check that the cost, cooldown, and two effects of a real cross-branch card agree.
	w.branches=Reactions.new()
	w.branches.equip("F:i")
	w.ammo=5
	w.effective=true
	w.finish_reload()
	check(w.ammo==w.capacity-3 and w.branches.ready.has("F:i"),"Paid reload effect debits the freshly loaded tank")
	w.branches.equip("O:c")
	w.branches.equip("F:h")
	w.branches.equip("I:g")
	w.qualified({"cost":1,"focus":true,"first":false,"ratchet":false,"corner":false,"root":7},target)
	w.perfect()
	w.hurt(6,false)
	check(w.branches.ready.has("O:c") and w.branches.ready.has("F:h") and w.branches.ready.has("I:g"),"Scope, perfect dodge, and damage hooks execute")
	w.branches=Reactions.new()
	w.branches.equip("P:o")
	var floor_point:Vector3=f.hero.position+Vector3.FORWARD*2.
	w.pool(floor_point,2.5,4.,false,w.root_id)
	w.works.stop()
	w.branches.trigger(w,"x")
	check(w.works.active.size()>=2,"Toxic capstone hatches an existing pool")
	w.works.stop()
	w.branches=Reactions.new()
	w.branches.equip("W:o")
	w.branches.trigger(w,"x")
	check(w.works.active.size()==2 and w.works.active[0].dir.dot(w.works.active[1].dir)<.9,"Flood capstone launches two distinct wave paths")
	print("BRANCH COMBAT exercised=",exercised)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	decks()
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	f=game.fight
	await flow()
	reactions()
	game._menu()
	print("BRANCH TEST failures=",failed)
	for voice in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		voice.stop()
		voice.stream=null
	await create_timer(.4).timeout
	game.queue_free()
	await create_timer(.5).timeout
	quit(1 if failed else 0)
