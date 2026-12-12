extends Node

const PORT:=29455
const VERSION:="5.11"
var directory:=preload("res://lan_directory.gd").new()
var searching:=false
var pending_fall:=false
var pending_members:Dictionary={}
var room_code:=""
const TINTS:=[Color("#69d4cf"),Color("#f4b550"),Color("#ce93de"),Color("#94dd83")]
const ELEMENTS:=preload("res://element_mix.gd").COLORS
var game
var f
var peer:ENetMultiplayerPeer
var room:=preload("res://ui/lan_room.gd").new()
var world:=preload("res://lan_world.gd").new(self)
var hosting:=false
var active:=false
var ended:=false
var roster:Dictionary={}
var poses:Dictionary={}
var waiting:Dictionary={}
var draft:=false
var paused:=false
var rescue:Dictionary={}
var down:Dictionary={}
var send_left:=0.
var timeout:=0.
var roster_text:Label
var draft_no:=0


func _ready() -> void:
	game=get_parent()
	f=game.fight
	multiplayer.peer_connected.connect(_connected)
	multiplayer.peer_disconnected.connect(_disconnected)
	multiplayer.connected_to_server.connect(_joined)
	multiplayer.connection_failed.connect(_lost.bind("连接失败，请确认与房主在同一局域网。"))
	multiplayer.server_disconnected.connect(_lost.bind("房主已离开，本次联机结束。"))

func local_id() -> int: return multiplayer.get_unique_id() if peer!=null else 1

func open() -> void:
	game.state="lan"
	room.draw(self)

func host() -> void:
	close()
	peer=ENetMultiplayerPeer.new()
	if peer.create_server(PORT,3)!=OK:
		_lost("房间创建失败，端口可能已被占用。")
		return
	if not directory.listen():
		_lost("无法开启房间广播，请关闭其他房间后重试。")
		return
	room_code=directory.code
	hosting=true
	multiplayer.multiplayer_peer=peer
	roster[1]={"slot":1,"outfit":str(game.prefs.outfit)}
	room.message=""
	open()

func join(value:String) -> void:
	if peer!=null or searching: return
	value=value.strip_edges()
	if value.length()!=6 or not value.is_valid_int() or str(value.to_int())!=value or value.to_int()<100000:
		room.status.text="请填写房主提供的六位数字。"
		return
	room.typed=value
	room_code=value
	if not directory.search(value):
		_lost("无法搜索房间，请检查局域网连接。")
		return
	searching=true
	room.message=""
	open()

func _discover(dt:float) -> void:
	var result:=directory.poll(dt,roster.size()>=4)
	if not searching or result=="": return
	searching=false
	directory.clear()
	if result=="timeout":
		_lost("未找到房间，请核对房间号、游戏版本和局域网。")
		return
	if result=="full":
		_lost("房间已满，最多可加入四人。")
		return
	peer=ENetMultiplayerPeer.new()
	if peer.create_client(result,PORT)!=OK:
		_lost("无法连接房主，请重新加入。")
		return
	multiplayer.multiplayer_peer=peer
	timeout=9.
	open()

func back() -> void:
	close()
	game._menu()
	game._prepare_run()

func close() -> void:
	if active and is_instance_valid(f.hero) and f.hero.has_node("Lifeline"):
		Recovery.restore(f.hero,f.water.rig.gun)
	pending_fall=false
	pending_members.clear()
	last_help.clear()
	directory.clear()
	room_code=""
	searching=false
	room.message=""
	active=false
	ended=false
	hosting=false
	draft=false
	paused=false
	timeout=0.
	roster.clear()
	waiting.clear()
	poses.clear()
	rescue.clear()
	down.clear()
	world.clear()
	if peer!=null:
		peer.close()
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		peer=null

func _lost(reason:String) -> void:
	close()
	game._menu()
	room.message=reason
	open()

func _connected(id:int) -> void:
	if not hosting: return
	if active: peer.disconnect_peer(id)
	else: pending_members[id]=Time.get_ticks_msec()+5000

func _joined() -> void: hello.rpc_id(1,VERSION,str(game.prefs.outfit),room_code)

@rpc("any_peer","reliable")
func hello(version:String,outfit:String,code:String) -> void:
	if not hosting or active: return
	var id:=multiplayer.get_remote_sender_id()
	pending_members.erase(id)
	if version!=VERSION or code!=room_code:
		peer.disconnect_peer(id)
		return
	if roster.has(id) or roster.size()>=4: return
	var taken:=roster.values().map(func(entry):return entry.slot)
	for slot in range(2,5):
		if slot not in taken:
			roster[id]={"slot":slot,"outfit":game.Catalog.find_outfit(outfit.left(48)).id}
			break
	roster_sync.rpc(roster)
	room.draw(self)

@rpc("authority","reliable")
func roster_sync(members:Dictionary) -> void:
	if not members.has(local_id()): return
	roster=members
	timeout=0.
	if not active: room.draw(self)

func _disconnected(id:int) -> void:
	if not hosting: return
	pending_members.erase(id)
	if not roster.has(id): return
	roster.erase(id)
	last_help.erase(id)
	waiting.erase(id)
	poses.erase(id)
	down.erase(id)
	rescue.erase(id)
	if ended: return
	roster_sync.rpc(roster)
	if active:
		down_sync.rpc(down)
		scale_existing()
		finish_draft()
	else: room.draw(self)

func launch() -> void:
	if not hosting or active or roster.size()<2: return
	directory.clear()
	peer.refuse_new_connections=true
	for id in pending_members.keys(): peer.disconnect_peer(id,true)
	pending_members.clear()
	var seed_value:=int(Time.get_ticks_usec()&0x7fffffff)
	begin.rpc(seed_value)
	begin(seed_value)

@rpc("authority","reliable")
func begin(seed_value:int) -> void:
	if active: return
	active=true
	ended=false
	draft_no=0
	roster_text=null
	var settings:Dictionary=game.prefs.duplicate()
	settings.run_seed=seed_value
	game._select_mode("shooter")
	f.practice=false
	game._start(settings)
	f.deck_rng.seed=seed_value+7919*roster[local_id()].slot
	f.hero.position=Vector3((roster[local_id()].slot-1)*1.3,0,0)
	send_left=0.

func factor(boss:bool) -> float:
	return 1.+(roster.size()-1)*(.78 if boss else .52)

func scale_existing() -> void:
	for m in f.mobs:
		var ratio:float=m.hp/maxf(1.,m.life)
		var base:float=m.body.get_meta("solo_life",m.life)
		m.life=base*factor(m.kind==4)
		m.hp=m.life*ratio

func positions(living_only:=false) -> Array:
	var result:Array=[]
	for id in roster:
		if living_only and down.has(id): continue
		if id==1: result.append(f.hero.position)
		elif poses.has(id): result.append(poses[id][0])
	return result if not result.is_empty() else [f.hero.position]

func nearest(at:Vector3) -> Vector3:
	var best:Vector3=f.hero.position
	var dist:=INF if down.has(1) else at.distance_squared_to(best)
	for id in poses:
		if id==1 or down.has(id): continue
		var p:Vector3=poses[id][0]
		if at.distance_squared_to(p)<dist:
			best=p
			dist=at.distance_squared_to(p)
	return best

func pose_now() -> Array:
	var effects:Array=[]
	for e in f.water.works.active.slice(0,8):
		var at:Vector3=e.art.position
		var dir:Vector3=e.dir
		if e.id in ["beam","OX"]:
			at=f.water.muzzle()
			dir=f.water.sight(at)
		effects.append([e.art.get_instance_id(),e.id,e.element,at,dir])
	return [f.hero.position,f.hero.rotation.y,f.hp,f.max_hp,f.water.nozzle,game.combat_view.pitch,f.water.ads,f.water.recoil,f.water.reload_progress(),effects,f.jump_height()]

@rpc("any_peer","call_remote","unreliable_ordered",1)
func pose_update(data:Array) -> void:
	var id:=multiplayer.get_remote_sender_id()
	if not hosting or not active or ended or not roster.has(id) or data.size()!=11: return
	if typeof(data[0])!=TYPE_VECTOR3 or not data[0].is_finite() or data[0].length_squared()>1.e12 or data[4] not in ELEMENTS: return
	if typeof(data[9])!=TYPE_ARRAY or data[9].size()>8: return
	for e in data[9]:
		if typeof(e)!=TYPE_ARRAY or e.size()!=5 or typeof(e[0])!=TYPE_INT or typeof(e[1])!=TYPE_STRING or e[1].length()>16 or e[2] not in ELEMENTS: return
		if typeof(e[3])!=TYPE_VECTOR3 or typeof(e[4])!=TYPE_VECTOR3 or not e[3].is_finite() or not e[4].is_finite(): return
	for j in [1,2,3,5,6,7,8,10]:
		if typeof(data[j]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(data[j]): return
	poses[id]=data

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(packet:PackedByteArray) -> void:
	if not active or ended: return
	var data=bytes_to_var(packet.decompress_dynamic(1048576,FileAccess.COMPRESSION_DEFLATE))
	if data is Array and data.size()==14: world.sync(f,data)

func _physics_process(dt:float) -> void:
	if directory.udp!=null: _discover(dt)
	if hosting and not pending_members.is_empty():
		for id in pending_members.keys():
			if Time.get_ticks_msec()>=pending_members[id]:
				pending_members.erase(id)
				peer.disconnect_peer(id)
	if timeout>0.:
		timeout-=dt
		if timeout<=0.: _lost("房间未回应，请核对房间号和游戏版本。")
	if not active or ended: return
	world.animate(f,dt)
	update_hud()
	if not paused and not draft and f.tide.crossing<0.: tick_rescue(dt)
	send_left-=dt
	if send_left>0.: return
	send_left=.074
	if hosting:
		poses[1]=pose_now()
		snapshot.rpc(var_to_bytes(world.world_frame(f)).compress(FileAccess.COMPRESSION_DEFLATE))
	else: pose_update.rpc_id(1,pose_now())

func update_hud() -> void:
	if game.ui.page!="hud": return
	if not is_instance_valid(roster_text) or not roster_text.is_inside_tree():
		roster_text=game.ui._label(game.ui.stage,Rect2(34,58,430,140),"",17,Color("#e4e9cf"))
	var lines:=PackedStringArray()
	for id in roster:
		var p:Array=pose_now() if id==local_id() else poses.get(id,[])
		var health:="…" if p.is_empty() else "%d%%"%ceili(p[2]*100./maxf(1.,p[3]))
		if down.has(id): health="复苏中" if down[id]==0 else "救援  %d / 100"%down[id]
		lines.append("P%d　%s　%s"%[roster[id].slot,"你" if id==local_id() else "队友",health])
	if draft: lines.append("等待队友确认改装")
	elif down.get(local_id(),0)>0: lines.append("倒地　等待队友向你开火")
	elif not down.has(local_id()) and down.values().any(func(h):return h>0):
		lines.append("靠近倒地队友，瞄准身体开火")
	roster_text.text="\n".join(lines)

func start_draft(relic:bool) -> void:
	draft=true
	draft_no+=1
	waiting.clear()
	for id in roster: waiting[id]=true
	draft_begin.rpc(draft_no,relic,f.level,f.xp_next,f.xp,world.world_frame(f),f.chosen_ids[0].begins_with("core_"))

@rpc("authority","reliable")
func draft_begin(seq:int,relic:bool,level:int,cost:float,xp:float,frame:Array,core:bool) -> void:
	if not active or ended or seq<=draft_no: return
	world.sync(f,frame)
	draft_no=seq
	draft=true
	f.level=level
	f.xp_next=cost
	f.xp=xp
	var cards:Array=f.water.works.relic.hand(f.deck_rng) if relic else (f.water.cores.hand(f.stacks,f.deck_rng) if core else f._deal(false))
	f.chosen_ids.clear()
	for c in cards: f.chosen_ids.append(c.id)
	f.running=false
	f.water.suspend()
	game._offer(cards)

func picked() -> void:
	if not active or not draft or not f.running: return
	if hosting:
		waiting.erase(1)
		finish_draft()
	else: ready_pick.rpc_id(1,draft_no)

@rpc("any_peer","reliable")
func ready_pick(seq:int) -> void:
	if hosting and draft and seq==draft_no:
		waiting.erase(multiplayer.get_remote_sender_id())
		finish_draft()

func finish_draft() -> void:
	if not draft or not waiting.is_empty(): return
	draft=false
	draft_done.rpc(draft_no)
	f._offer_if_ready()

@rpc("authority","reliable")
func draft_done(seq:int) -> void:
	if seq==draft_no: draft=false

func request_pause(value:bool) -> void:
	if hosting: pause_all(value)
	else: pause_request.rpc_id(1,value)

@rpc("any_peer","reliable")
func pause_request(value:bool) -> void:
	if hosting and roster.has(multiplayer.get_remote_sender_id()): pause_all(value)

func pause_all(value:bool) -> void:
	if not active or ended or draft or paused==value: return
	pause_state.rpc(value)
	pause_state(value)

@rpc("authority","reliable")
func pause_state(value:bool) -> void:
	paused=value
	if value: game._pause_local()
	else: game._resume_local()

const Recovery=preload("res://lan_recovery.gd")
const RESCUE_RANGE:=3.5
const RESCUE_HP:=100
var last_help:Dictionary={}

func knockout() -> void:
	var id:=local_id()
	if down.has(id) or ended: return
	_collapse()
	if hosting: mark_down(id)
	else:
		pending_fall=true
		down[id]=RESCUE_HP
		rescue[id]=0.
		fallen.rpc_id(1)

func _collapse() -> void:
	f.hp=0.
	f.water.interrupt_actions()
	f.water.reload_elapsed=-1.
	f.water.dash_elapsed=-1.
	f.water.aiming=false
	f.water.ads=0.
	f.water.focus=0.
	f.field.reset()
	f.evade.elapsed=-1.
	f.evade.echo.reset()
	f.hero.set_meta("dodge_phase",-1.)
	f._sync_melee_pose()

@rpc("any_peer","reliable")
func fallen() -> void:
	var id:=multiplayer.get_remote_sender_id()
	if hosting and active and not ended and roster.has(id): mark_down(id)

func mark_down(id:int) -> void:
	if down.has(id): return
	down[id]=RESCUE_HP
	rescue[id]=0.
	down_sync.rpc(down)
	_check_wipe()

func _check_wipe() -> void:
	# A teammate already in the air will land even if the rescuer falls.
	if hosting and not ended and down.size()>=roster.size() and not down.values().has(0):
		f._end(false)

@rpc("authority","reliable")
func down_sync(ids:Dictionary) -> void:
	if not active or ended: return
	# An earlier teammate's reliable update can cross our knockout request.
	if pending_fall:
		if ids.has(local_id()): pending_fall=false
		else: ids[local_id()]=RESCUE_HP
	for id in down.keys():
		if not ids.has(id):
			rescue.erase(id)
			if id==local_id(): revive()
	for id in ids:
		if not down.has(id) or (down[id]>0 and ids[id]==0): rescue[id]=0.
	down=ids

func tick_rescue(dt:float) -> void:
	if down.is_empty(): return
	_check_wipe()
	if ended: return
	for id in down.keys():
		rescue[id]=float(rescue.get(id,0.))+dt
		if hosting and down[id]==0 and rescue[id]>=Recovery.DURATION:
			down.erase(id)
			rescue.erase(id)
			if id==local_id(): revive()
			down_sync.rpc(down)
		elif id==local_id():
			Recovery.pose(f.hero,f.water.rig.gun,rescue[id],down[id],roster[id].slot,true)

func revive() -> void:
	Recovery.restore(f.hero,f.water.rig.gun)
	f.hp=f.max_hp*.40
	f.grace_time=2.
	f.water.suspend()
	game.ui.show_notice("已救起")

func _location(id:int) -> Vector3:
	return f.hero.position if id==local_id() else (poses[id][0] if poses.has(id) else Vector3.INF)

# Cover shoulders to ankles, so the downed teammate can be hit from either side.
func _aimed_at(shooter:int,id:int,origin:Vector3,dir:Vector3) -> bool:
	if id==shooter or not down.has(id) or down[id]<=0 or not roster.has(id): return false
	var at:=_location(shooter)
	var victim:=_location(id)
	if not at.is_finite() or not victim.is_finite() or at.distance_to(victim)>RESCUE_RANGE: return false
	if origin.distance_to(at)>9. or not f.water.solid(at+Vector3.UP*1.3,victim+Vector3.UP*.4).is_empty(): return false
	var yaw:float=f.hero.rotation.y if id==local_id() else poses[id][1]
	for offset in [-.78,0.,.78]:
		var point:Vector3=victim+Vector3.UP*.4+Vector3(sin(yaw),0.,cos(yaw))*offset
		var along:=dir.dot(point-origin)
		if along>0. and point.distance_squared_to(origin+dir*along)<.64: return true
	return false

func try_rescue(origin:Vector3,dir:Vector3,muzzle:Vector3) -> bool:
	if down.is_empty() or paused or draft or ended: return false
	var shooter:=local_id()
	var target:=0
	var nearest_hit:=INF
	for id in down:
		if not _aimed_at(shooter,id,origin,dir): continue
		var distance:=origin.distance_squared_to(_location(id))
		if distance<nearest_hit:
			nearest_hit=distance
			target=id
	if target==0: return false
	if hosting: _hit_rescue(shooter,target,origin,dir,muzzle)
	else: rescue_shot.rpc_id(1,f.tide.stage,target,origin,dir,muzzle)
	return true

@rpc("any_peer","reliable")
func rescue_shot(stage:int,id:int,origin:Vector3,dir:Vector3,muzzle:Vector3) -> void:
	if not hosting or not active or stage!=f.tide.stage: return
	_hit_rescue(multiplayer.get_remote_sender_id(),id,origin,dir,muzzle)

func _hit_rescue(sender:int,id:int,origin:Vector3,dir:Vector3,muzzle:Vector3) -> void:
	if not roster.has(sender) or down.has(sender) or ended or paused or draft or f.tide.crossing>=0.: return
	if not origin.is_finite() or not dir.is_finite() or not muzzle.is_finite() or not dir.is_normalized(): return
	if not _aimed_at(sender,id,origin,dir) or muzzle.distance_to(_location(sender))>5.: return
	if f.clock-float(last_help.get(sender,-1.))<.08: return
	last_help[sender]=f.clock
	down[id]=maxi(0,down[id]-20)
	if down[id]==0: rescue[id]=0.
	down_sync.rpc(down)
	rescue_splash.rpc(f.tide.stage,muzzle,_location(id)+Vector3.UP*.4,down[id]==0)

@rpc("authority","call_local","reliable")
func rescue_splash(stage:int,start:Vector3,tip:Vector3,final_hit:bool) -> void:
	if not active or ended or stage!=f.tide.stage: return
	f.water.fx.pulse(start,tip,false)
	f.water.viz.splash(tip,1.6 if final_hit else .6,Color("#65ffca"))
	f.water.fx.sound("overdrive" if final_hit else "shot")


func finish(won:bool) -> void:
	if not hosting or ended: return
	ended=true
	results.rpc(won,f.clock,f.kills)

@rpc("authority","reliable")
func results(won:bool,clock:float,kills:int) -> void:
	if not active or ended: return
	ended=true
	f.clock=clock
	f.kills=kills
	f._end(won)

func local_hit(m,amount:float,element:String,apply:bool) -> void:
	if hosting: f.mix.strike(f,m,amount,element,apply)
	else: request_hit.rpc_id(1,f.tide.stage,m.body.get_meta("spawn_id"),amount,element,apply)

@rpc("any_peer","reliable")
func request_hit(stage:int,id:int,amount:float,element:String,apply:bool) -> void:
	var sender:=multiplayer.get_remote_sender_id()
	if not hosting or not active or ended or stage!=f.tide.stage or not roster.has(sender) or down.has(sender) or paused or draft: return
	if element not in ELEMENTS or not is_finite(amount) or amount<0 or amount>3000: return
	for m in f.mobs:
		if m.hp>0 and m.body.get_meta("spawn_id")==id:
			if poses.has(sender) and m.body.position.distance_squared_to(poses[sender][0])<80.*80.:
				if amount>0.: f.water.viz.hit(m.body)
				f.mix.strike(f,m,amount,element,apply)
			return

@rpc("authority","reliable")
func impact(stage:int,at:Vector3,amount:float,element:String,reaction:String) -> void:
	if active and not ended and f.tide.stage==stage: f.draw_combat_text(at,amount,element,reaction)

@rpc("authority","reliable")
func hostile(stage:int,row:Array,release:bool) -> void:
	if active and not ended and f.tide.stage==stage: world.beat(f,row,release)

func local_fx(kind:String,at:Vector3,dir:Vector3,element:String) -> void:
	if hosting: shot_fx.rpc(1,kind,at,dir,element)
	else: send_fx.rpc_id(1,kind,at,dir,element)

@rpc("any_peer","call_remote","unreliable",3)
func send_fx(kind:String,at:Vector3,dir:Vector3,element:String) -> void:
	var id:=multiplayer.get_remote_sender_id()
	if not hosting or not active or ended or not roster.has(id) or element not in ELEMENTS or kind not in ["fire","q","e","r","special"] or not at.is_finite() or not dir.is_finite(): return
	shot_fx(id,kind,at,dir,element)
	shot_fx.rpc(id,kind,at,dir,element)

@rpc("authority","call_remote","unreliable",3)
func shot_fx(id:int,kind:String,at:Vector3,dir:Vector3,element:String) -> void:
	if not active or ended or id==local_id(): return
	var length:float=f.water.ray_length(at,dir,12.)
	var tip:=at+dir*length
	match kind:
		"fire":
			if element=="F": f.water.viz.flare(at,dir,minf(8.,length),.28,false)
			elif element=="I": f.water.viz.needle(at,tip,false)
			elif element=="L": f.water.fx.arc_link(at,tip)
			else: f.water.viz.line(at,tip,ELEMENTS[element],.052,.14)
		"q": f.water.viz.line(at,at+dir*4.,ELEMENTS[element],.28,.3)
		"e": f.water.viz.splash(tip,2.8,ELEMENTS[element])
		_: f.water.viz.line(at,tip,ELEMENTS[element],.62,.5)

@rpc("any_peer","reliable")
func collect(stage:int,id:int) -> void:
	var sender:=multiplayer.get_remote_sender_id()
	if not hosting or not active or ended or draft or paused or down.has(sender) or stage!=f.tide.stage or not poses.has(sender): return
	for i in f.drops.size():
		var d:Dictionary=f.drops[i]
		if d.uid!=id: continue
		if d.body.position.distance_to(poses[sender][0])>32.: return
		f.xp+=d.value
		collected.rpc_id(sender,d.value)
		d.body.queue_free()
		f.drops.remove_at(i)
		return

@rpc("authority","reliable")
func collected(value:int) -> void:
	if active and not ended:
		f.water.pickup(value)
		f.feedback.emit("xp_pickup",clampf(f.xp/f.xp_next,0.,1.))

@rpc("authority","reliable")
func death(stage:int,id:int,at:Vector3,kind:int,size:float,dir:Vector3) -> void:
	if not active or ended or stage!=f.tide.stage: return
	var m=world.mirrors.get(id)
	if m!=null:
		m.hp=0.
		m.body.hide()
		f.EnemyWarning.clear(m.body)
	f.ruptures.burst(at,size,kind,dir,kind==4)
	f.feedback.emit("kill",1. if kind==4 else .3)

func control(kind:String,m,vector:Vector3,value:float) -> void:
	if not hosting: apply_control.rpc_id(1,f.tide.stage,int(m.body.get_meta("spawn_id")),kind,vector,value)

@rpc("any_peer","reliable")
func apply_control(stage:int,id:int,kind:String,vector:Vector3,value:float) -> void:
	var sender:=multiplayer.get_remote_sender_id()
	if not hosting or not active or ended or draft or paused or stage!=f.tide.stage or down.has(sender) or not poses.has(sender): return
	if not vector.is_finite() or not is_finite(value): return
	for m in f.mobs:
		if m.hp<=0 or m.body.get_meta("spawn_id")!=id: continue
		if m.body.position.distance_to(poses[sender][0])>80.: return
		match kind:
			"stun": f.stagger(m,clampf(value,0.,.6 if m.kind==4 else 2.5))
			"chill": m.body.set_meta("lan_chill",f.clock+2.8)
			"pull":
				if m.kind!=4: f.water.pull(m,vector,clampf(value,0.,5.))
			"shove":
				if m.kind!=4: m.shove+=vector.limit_length(13.)
			"vortex":
				if vector.distance_to(m.body.position)<16.:
					m.vortex_center=vector
					m.vortex_until=f.clock+.34
		return
