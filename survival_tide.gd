extends RefCounted

# Each packet is an authored group in arrival order. Heavy bodies pin a lane
# while the following runners or ranged enemies make the player change angle.
const CHAPTERS := [
	{"at":0, "name":"支渠渗漏", "cap":17, "interval":4.4, "packs":[[0,0,1],[1,0,0],[0,1,0],[0,0,3]]},
	{"at":85, "name":"侧渠夹击", "cap":23, "interval":4.0, "packs":[[1,9,0,1],[8,0,1],[3,0,9],[12,1,8]]},
	{"at":172, "name":"沉箱开闸", "cap":29, "interval":3.8, "packs":[[2,9,5,12],[10,1,3,8],[5,11,8,5],[8,12,2,1]]},
	{"at":325, "name":"交叉扫渠", "cap":34, "interval":3.6, "packs":[[14,2,10,6],[6,11,13,12],[7,10,14,11],[5,13,6,10]]},
	{"at":470, "name":"重压回灌", "cap":39, "interval":3.4, "packs":[[6,14,11,13,10],[15,12,7,14,7],[19,6,13,15],[11,14,10,6,13]]},
	{"at":595, "name":"王冠暴潮", "cap":44, "interval":3.2, "packs":[[15,6,14,13,7,15],[20,13,19,6,15],[7,15,6,7,13],[19,11,20,13,6,14]]}
]
const Fauna=preload("res://sewer_fauna.gd")
const CROWNS := [180.0,405.0,615.0]
# Starting vitality in EnemyMoves.NAMES order. A stock jet deals 11 damage:
# the opening runners take four direct hits, the sludge five, the spitter eight.
const START_HEALTH := [48.0, 34.0, 212.0, 84.0, 2300.0, 106.0, 186.0, 132.0]
# Score bearings around the player, then stage a short pack on one or two bearings.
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
var crown_after := 0.0
var active_crown: RefCounted

static func spawn_health(kind: int, progress: float) -> float:
	var end_multiplier := 2.22 if kind == 4 else 2.78
	return roundf(START_HEALTH[kind] * lerpf(1.0, end_multiplier, clampf(progress, 0.0, 1.0)))

static func chapter_at(seconds: float) -> int:
	for i in range(CHAPTERS.size()-1,0,-1):
		if seconds >= float(CHAPTERS[i].at):
			return i
	return 0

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
	crown_after = 0.0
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
	if camera!=null and camera.is_position_in_frustum(pivot+dir*radius+Vector3.UP*2.): radius=49.
	var pos:Vector3=pivot+dir*radius+dir.cross(Vector3.UP)*spread*1.8
	if pos.distance_squared_to(fight.hero.position)<400: pos=fight.hero.position+dir*radius
	if fight.network==null: return fight._bound(pos,fight.LIMIT-1.5)
	pos=fight.network.clearance(pos,1.4)
	if camera!=null and camera.is_position_in_frustum(pos+Vector3.UP*2.) and fight.water.solid(camera.global_position,pos+Vector3.UP*2.).is_empty():
		# Keep the entire body beyond the opaque fog even after clearing a machine.
		var depth:float=-camera.to_local(pos).z
		var required:float=camera.environment.fog_depth_end+3.5 if camera.environment!=null else 47.
		if depth<required:
			pos=fight.network.clearance(pos-camera.global_basis.z*(required-depth+5.),1.4)
	if pos.distance_squared_to(fight.hero.position)>52.*52. and camera!=null:
		var behind:=Vector3(camera.global_basis.z.x,0,camera.global_basis.z.z).normalized()
		pos=fight.network.clearance(fight.hero.position+behind.rotated(Vector3.UP,.55 if slot%2==0 else -.55)*33.,1.4)
	return pos

func boss_title() -> String:
	if active_crown==null or active_crown.hp<=0: return ""
	return str(Fauna.SPEC[active_crown.breed][2])

func tick(fight, dt: float) -> void:
	var motion:Vector3=fight.hero.position-last_pos
	if motion.length_squared()>.000005: travel_heading=travel_heading.lerp(motion.normalized(),minf(1.,dt*3.))
	last_pos=fight.hero.position
	if active_crown != null and active_crown.hp <= 0.0:
		active_crown = null
		crown_after = fight.clock+7.0
	# The next chief only enters once its predecessor is dead. Deadlines queue,
	# so kiting one past midnight cannot discard either of the remaining fights.
	if crown_slot<CROWNS.size() and active_crown==null and fight.clock>=maxf(CROWNS[crown_slot],crown_after):
		axis=fight.rng.randf_range(-PI,PI)
		pivot=fight.hero.position+travel_heading*3.
		var door:=_choose_entry(fight,false)
		var breed:int=Fauna.BOSSES[crown_slot]
		active_crown=fight._spawn_at(breed,_place(fight,door,0))
		crown_slot+=1
		fight.boss_count=crown_slot
		fight.feedback.emit("boss",1)
		packet=[]
		quiet_until=fight.clock+5.0
	if fight.clock < quiet_until: return
	var chapter: Dictionary = CHAPTERS[fight.wave]
	var recovering := fmod(fight.clock-float(chapter.at),42.0) >= 32.0
	var cap := int(chapter.cap) - (4 if recovering else 0)
	if fight.overtime: cap=9
	if active_crown != null:
		cap=mini(cap,9+fight.wave)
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
		pivot=fight.hero.position+travel_heading*3.
		primary = _choose_entry(fight,false)
		flank = _choose_entry(fight,true)
		split = fight.wave > 0 and packet_index%3 != 0 and not recovering
		packet_index += 1
		cursor = 0
		next_body = 0.0
		if recovering or active_crown != null: packet = packet.slice(0,2)
		countdown = float(chapter.interval)*(2.0 if active_crown != null else (1.55 if recovering else 1.0))
	if cursor >= packet.size(): return
	next_body -= dt
	if next_body > 0.0: return
	if fight.mobs.size() >= cap:
		# Discard the remainder rather than flooding the floor after a mass kill.
		cursor = packet.size()
		return
	var entry := flank if split and cursor%2 == 1 else primary
	var pos := _place(fight,entry,cursor/2 if split else cursor)
	if pos.distance_squared_to(fight.hero.position) >= SAFE_DISTANCE*SAFE_DISTANCE:
		var breed:=int(packet[cursor])
		var alive:=0
		for m in fight.mobs:
			if m.breed==breed and m.hp>0: alive+=1
		var limit:int=2 if breed in [13,19,20] else (4 if breed in [10,11,14,15] else 8+fight.wave)
		if alive<limit: fight._spawn_at(breed,pos)
	cursor += 1
	next_body = 0.27 if fight.wave < 2 else 0.21
