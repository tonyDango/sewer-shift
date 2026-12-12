extends Node

const PORT:=29455
const VERSION:="5.0"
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
	multiplayer.connection_failed.connect(_lost.bind("连接失败，请核对房主地址和防火墙。"))
	multiplayer.server_disconnected.connect(_lost.bind("房主已离开，本次联机结束。"))

func local_id() -> int: return multiplayer.get_unique_id() if peer!=null else 1

func local_addresses() -> String:
	var ips:=Array(IP.get_local_addresses()).filter(func(ip:String):return ip.is_valid_ip_address() and "." in ip and ":" not in ip and not ip.begins_with("127.") and not ip.begins_with("169.254."))
	return " / ".join(ips) if ips.size() else "127.0.0.1"

func open() -> void:
	game.state="lan"
	room.draw(self)

func host() -> void:
	close()
	peer=ENetMultiplayerPeer.new()
	if peer.create_server(PORT,3)!=OK:
		_lost("房间创建失败，端口可能已被占用。")
		return
	hosting=true
	multiplayer.multiplayer_peer=peer
	roster[1]={"slot":1,"outfit":str(game.prefs.outfit)}
	room.message=""
	open()

func join(ip:String) -> void:
	close()
	if not ip.is_valid_ip_address() or ":" in ip:
		_lost("请输入房主的 IPv4 地址。")
		return
	peer=ENetMultiplayerPeer.new()
	if peer.create_client(ip,PORT)!=OK:
		_lost("无法连接这个地址。")
		return
	multiplayer.multiplayer_peer=peer
	timeout=9.
	room.message=""
	open()

func back() -> void:
	close()
	game._menu()
	game._prepare_run()

func close() -> void:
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
	if hosting and active: peer.disconnect_peer(id)

func _joined() -> void: hello.rpc_id(1,VERSION,str(game.prefs.outfit))

@rpc("any_peer","reliable")
func hello(version:String,outfit:String) -> void:
	if not hosting or active: return
	var id:=multiplayer.get_remote_sender_id()
	if version!=VERSION:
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
	roster=members
	timeout=0.
	if not active: room.draw(self)

func _disconnected(id:int) -> void:
	if not hosting: return
	roster.erase(id)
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
	peer.refuse_new_connections=true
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
	if timeout>0.:
		timeout-=dt
		if timeout<=0.: _lost("房间未回应，请检查地址、版本和房间人数。")
	if not active or ended: return
	world.animate(f,dt)
	update_hud()
	if hosting and not paused and not draft: tick_rescue(dt)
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
		roster_text=game.ui._label(game.ui.stage,Rect2(34,58,430,140),"",17,Color("#e4e9cf"),true)
	var lines:=PackedStringArray()
	for id in roster:
		var p:Array=pose_now() if id==local_id() else poses.get(id,[])
		var health:="…" if p.is_empty() else "%d%%"%ceili(p[2]*100./maxf(1.,p[3]))
		lines.append("P%d　%s　%s"%[roster[id].slot,"你" if id==local_id() else "队友",health])
	if draft: lines.append("等待队友确认改装")
	elif down.has(local_id()): lines.append("倒地　等待队友靠近")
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

func knockout() -> void:
	if hosting: mark_down(1)
	else:
		down[local_id()]=true
		f.hp=0.
		fallen.rpc_id(1)

@rpc("any_peer","reliable")
func fallen() -> void:
	if hosting and active and not ended and roster.has(multiplayer.get_remote_sender_id()): mark_down(multiplayer.get_remote_sender_id())

func mark_down(id:int) -> void:
	down[id]=true
	down_sync.rpc(down)
	if down.size()>=roster.size(): f._end(false)

@rpc("authority","reliable")
func down_sync(ids:Dictionary) -> void: down=ids

func tick_rescue(dt:float) -> void:
	if down.is_empty(): return
	if down.size()>=roster.size():
		f._end(false)
		return
	for id in down.keys():
		var here:Vector3=f.hero.position if id==1 else (poses[id][0] if poses.has(id) else Vector3.ZERO)
		if nearest(here).distance_to(here)>2.8:
			rescue[id]=0.
			continue
		rescue[id]=float(rescue.get(id,0.))+dt
		if rescue[id]<2.4: continue
		down.erase(id)
		rescue.erase(id)
		if id==1: revive()
		else: revive.rpc_id(id)
		down_sync.rpc(down)

@rpc("authority","reliable")
func revive() -> void:
	f.hp=f.max_hp*.40
	f.grace_time=2.
	down.erase(local_id())
	game.ui.show_notice("已救起")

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
