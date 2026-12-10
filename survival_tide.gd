extends RefCounted

# Each packet is an authored group in arrival order. Heavy bodies pin a lane
# while the following runners or ranged enemies make the player change angle.
const Fauna=preload("res://sewer_fauna.gd")
const MAPS:=["七号下水道","大便古堡","狗屎地狱"]
const DAY:=240.
const CROSS_TIME:=3.6
const SWAP_AT:=1.65
const CHAPTERS := [
	{"name":"淤泥初涌","cap":15,"interval":4.4,"packs":[[21,21,22],[22,21,21],[21,22,8]]},
	{"name":"闸门过载","cap":23,"interval":3.65,"packs":[[8,21,11,22],[22,19,21],[11,8,22,21]]},
	{"name":"王庭点灯","cap":24,"interval":3.8,"packs":[[23,10,24],[24,23,13,10],[23,24,15]]},
	{"name":"钟塔围猎","cap":32,"interval":3.25,"packs":[[15,24,23,10],[23,13,24,23],[10,15,23,24,13]]},
	{"name":"灰烬行军","cap":33,"interval":3.35,"packs":[[25,25,26,9],[27,9,25,14],[14,26,25,27]]},
	{"name":"狱门大开","cap":42,"interval":2.95,"packs":[[26,25,25,9,14],[27,25,26,14,9],[9,27,25,26,25]]}
]
const START_HEALTH := [48.,34.,212.,84.,2300.,106.,186.,132.]
const LANES:=16
const ENTRY_RADIUS := 30.0
const SAFE_DISTANCE := 10.0

var countdown := 0.0
var next_body := 0.0
var packet_index := 0
var pack_bag: Array = []
var bag_chapter := -1
var packet: Array = []
var cursor := 0
var packet_origin:=Vector3.ZERO
var pivot:=Vector3.ZERO
var axis:=0.0
var last_pos:=Vector3.ZERO
var travel_heading:=Vector3.ZERO
var primary := -1
var flank := -1
var split := false
var quiet_until := 0.0
var crown_slot := 0
var final_down:=false
var stage:=0
var started_at:=0.
var night_at:=-1.
var crossing:=-1.
var swapped:=false
var center:=Vector3.ZERO
var radius:=0.
var outside:=false
var exposure:=0.
var next_bite:=0.
var border:Node3D
var active_crown: RefCounted

static func spawn_health(kind: int, progress: float) -> float:
	var end_multiplier := 2.22 if kind == 4 else 2.78
	return roundf(START_HEALTH[kind] * lerpf(1.0, end_multiplier, clampf(progress, 0.0, 1.0)))

func chapter_at(clock:float) -> int:
	return stage*2+int(clock-started_at>=120.)

func night() -> bool: return night_at>=0. and crossing<0. and not final_down

func remaining(clock:float) -> float: return clampf(DAY-(clock-started_at),0.,DAY)

func circle_radius(age:float) -> float:
	# A short reading window, then two eased contractions with a breathing space.
	return 30.-(11.+stage)*smoothstep(8.,75.,age)-(5.+stage)*smoothstep(88.,160.,age)

func mist() -> float:
	if crossing<0.: return 0.
	return smoothstep(0.,1.37,crossing)*(1.-smoothstep(2.02,CROSS_TIME,crossing))

func boss_felled(f,m) -> void:
	if m!=active_crown or not night(): return
	if is_instance_valid(border): border.hide()
	if stage==2:
		final_down=true
		return
	crossing=0.
	swapped=false
	f.water.suspend()
	f.feedback.emit("passage",.7)

func passage(f,dt:float) -> void:
	crossing+=dt
	if crossing>=SWAP_AT and not swapped:
		swapped=true
		stage+=1
		started_at=f.clock
		night_at=-1.
		active_crown=null
		border=null
		outside=false
		exposure=0.
		packet=[]
		cursor=0
		bag_chapter=-1
		countdown=2.2
		quiet_until=0.
		f.change_stage(stage)
		last_pos=f.hero.position
		travel_heading=Vector3.ZERO
	if crossing>=CROSS_TIME:
		crossing=-1.
		f.water.works.relic.queue+=1
		f.grace_time=.45
		f.water.suspend()
		f._offer_if_ready()

func boundary(f,dt:float) -> void:
	var age:float=f.clock-night_at
	radius=circle_radius(age)
	border.scale=Vector3(radius,1.,radius)
	var flat:Vector3=f.hero.position-center
	flat.y=0.
	outside=flat.length()>radius
	if outside:
		exposure+=dt
		if exposure>=next_bite:
			next_bite=exposure+1.
			f.night_damage((4.+stage*1.4)+minf(5.,exposure*.55),-flat.normalized())
	else:
		exposure=0.
		next_bite=.8

static func xp_cost(level: int) -> float:
	var prior := float(maxi(0,level-1))
	return floorf(10.0 + 4.6*prior + 1.60*pow(prior,1.25))

func reset() -> void:
	pack_bag.clear()
	last_pos=Vector3.ZERO
	travel_heading=Vector3.ZERO
	axis=0
	pivot=Vector3.ZERO
	bag_chapter=-1
	countdown = 3.0
	packet = []
	cursor = 0
	packet_index = 0
	primary = -1
	flank = -1
	quiet_until = 0.0
	next_body = 0.0
	crown_slot = 0
	final_down = false
	stage=0
	started_at=0.
	night_at=-1.
	crossing=-1.
	swapped=false
	border=null
	outside=false
	exposure=0.
	next_bite=.8
	active_crown = null

func _entry(index:int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP,axis+index*TAU/LANES)

func _choose_entry(fight,alternate:bool) -> int:
	var best:=0
	var highest:=-INF
	var camera:Camera3D=fight.hero.get_viewport().get_camera_3d()
	for i in LANES:
		var dir:=_entry(i)
		if alternate and dir.dot(_entry(primary))>.15: continue
		var place:=pivot+dir*ENTRY_RADIUS
		var visible:=camera!=null and camera.is_position_in_frustum(place+Vector3.UP*2.)
		var score:float=fight.rng.randf()*1.9+dir.dot(travel_heading)*1.3
		if visible and packet_index%4!=2 and fight.water.solid(fight.hero.position+Vector3.UP*1.8,place+Vector3.UP*2.).is_empty(): score-=6.
		if fight.network!=null and fight.network.obstacle(place,1.4): score-=4.
		if i==primary or i==flank: score-=1.
		for m in fight.mobs:
			if m.hp>0 and place.distance_squared_to(m.body.position)<64: score-=.75
		if score>highest:
			best=i
			highest=score
	return best

func _place(fight,entry:int,slot:int) -> Vector3:
	var dir:=_entry(entry)
	var spread:=float((slot+1)/2)*(1. if slot%2==1 else -1.)
	var radius:float=ENTRY_RADIUS+fight.rng.randf_range(-2,3)
	var camera:Camera3D=fight.hero.get_viewport().get_camera_3d()
	if packet_origin.distance_squared_to(fight.hero.position)>100.:
		camera=null
		radius=39.
	if camera!=null and camera.is_position_in_frustum(pivot+dir*radius+Vector3.UP*2.): radius=49.
	var pos:Vector3=pivot+dir*radius+dir.cross(Vector3.UP)*spread*1.8
	if pos.distance_squared_to(packet_origin)<400: pos=packet_origin+dir*radius
	if fight.network==null: return fight._bound(pos,fight.LIMIT-1.5)
	pos=fight.network.clearance(pos,1.4)
	if camera!=null and camera.is_position_in_frustum(pos+Vector3.UP*2.) and fight.water.solid(camera.global_position,pos+Vector3.UP*2.).is_empty():
		# Keep the entire body beyond the opaque fog even after clearing a machine.
		var depth:float=-camera.to_local(pos).z
		var required:float=camera.environment.fog_depth_end+3.5 if camera.environment!=null else 47.
		if depth<required:
			pos=fight.network.clearance(pos-camera.global_basis.z*(required-depth+5.),1.4)
	if pos.distance_squared_to(packet_origin)>52.*52. and camera!=null:
		var behind:=Vector3(camera.global_basis.z.x,0,camera.global_basis.z.z).normalized()
		pos=fight.network.clearance(packet_origin+behind.rotated(Vector3.UP,.55 if slot%2==0 else -.55)*33.,1.4)
	return pos

func boss_title() -> String:
	if active_crown==null or active_crown.hp<=0: return ""
	return str(Fauna.SPEC[active_crown.breed][2])

func tick(fight, dt: float) -> void:
	var motion:Vector3=fight.hero.position-last_pos
	if motion.length_squared()>.000005: travel_heading=travel_heading.lerp(motion.normalized(),minf(1.,dt*3.))
	last_pos=fight.hero.position
	if crossing>=0. or final_down: return
	if not night() and remaining(fight.clock)<=.00001:
		night_at=fight.clock
		center=fight.hero.position
		center.y=0.
		radius=circle_radius(0.)
		border=preload("res://night_boundary.gd").new()
		fight.arena_content.add_child(border)
		border.position=center
		border.scale=Vector3(radius,1.,radius)
		var aim:Vector3=fight._view_direction().slide(Vector3.UP).normalized()
		var arrival:=center+aim*17.
		if fight.network!=null: arrival=fight.network.clearance(arrival,2.)
		fight.scatter_night_pack(2+stage)
		active_crown=fight._spawn_at(Fauna.BOSSES[stage],arrival)
		crown_slot=stage+1
		fight.boss_count=crown_slot
		packet=[]
		cursor=0
		quiet_until=fight.clock+8.
		fight.feedback.emit("flood_reversal",1.)
	if night():
		boundary(fight,dt)
		if not fight.running: return
	if fight.clock < quiet_until: return
	var chapter: Dictionary = CHAPTERS[fight.wave]
	var recovering := fmod(fight.clock-started_at,42.0) >= 32.0
	var cap := int(chapter.cap) - (4 if recovering else 0)
	if night(): cap=5+stage
	if fight.linked(): cap=roundi(cap*(1.+.24*(fight.coop.roster.size()-1)))
	countdown -= dt
	if cursor >= packet.size() and countdown <= 0.0:
		var packs: Array = chapter.packs
		if bag_chapter!=fight.wave or pack_bag.is_empty():
			bag_chapter=fight.wave
			pack_bag=range(packs.size())
			for j in range(pack_bag.size()-1,0,-1):
				var k:int=fight.rng.randi_range(0,j)
				var old=pack_bag[k]
				pack_bag[k]=pack_bag[j]
				pack_bag[j]=old
		packet = packs[pack_bag.pop_back()]
		if fight.hp < fight.max_hp*.22:
			packet=packet.slice(0,maxi(2,packet.size()-1))
		axis=fight.rng.randf_range(-PI,PI)
		packet_origin=fight.hero.position
		if fight.linked() and not night():
			var party:Array=fight.coop.positions(true)
			packet_origin=party[packet_index%party.size()]
		pivot=packet_origin+travel_heading*3.
		primary = _choose_entry(fight,false)
		flank = _choose_entry(fight,true)
		split = fight.wave > 0 and packet_index%3 != 0 and not recovering
		packet_index += 1
		cursor = 0
		next_body = 0.0
		if night(): packet=packet.slice(0,1)
		elif recovering: packet=packet.slice(0,2)
		countdown = float(chapter.interval)/(1.+.20*(fight.coop.roster.size()-1) if fight.linked() else 1.)*(3.4 if night() else (1.55 if recovering else 1.0))
	if cursor >= packet.size(): return
	next_body -= dt
	if next_body > 0.0: return
	if fight.mobs.size() >= cap:
		# Discard the remainder rather than flooding the floor after a mass kill.
		cursor = packet.size()
		return
	var entry := flank if split and cursor%2 == 1 else primary
	var pos := _place(fight,entry,cursor/2 if split else cursor)
	var nearest:Vector3=fight.coop.nearest(pos) if fight.linked() else fight.hero.position
	if pos.distance_squared_to(nearest) >= SAFE_DISTANCE*SAFE_DISTANCE:
		var breed:=int(packet[cursor])
		var alive:=0
		for m in fight.mobs:
			if m.breed==breed and m.hp>0: alive+=1
		var limit:int=2 if breed in [13,19,20] else (4 if breed in [10,11,14,15] else 8+fight.wave)
		if alive<limit: fight._spawn_at(breed,pos)
	cursor += 1
	next_body = 0.27 if fight.wave < 2 else 0.21
