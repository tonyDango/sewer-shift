extends RefCounted

# Each packet is an authored group in arrival order. Heavy bodies pin a lane
# while the following runners or ranged enemies make the player change angle.
const CHAPTERS := [
	{"at":0, "name":"支渠渗漏", "cap":17, "interval":4.4, "packs":[[0,0,1],[0,0,0],[0,3,0],[1,0,1]]},
	{"at":85, "name":"侧渠夹击", "cap":23, "interval":4.0, "packs":[[1,1,0,5],[2,0,0,1],[3,0,5,0],[0,1,1,0]]},
	{"at":172, "name":"沉箱开闸", "cap":29, "interval":3.8, "packs":[[2,0,5,1,0],[3,1,1,3],[6,0,0,5,1],[2,7,0,1]]},
	{"at":325, "name":"交叉扫渠", "cap":34, "interval":3.6, "packs":[[3,2,0,3,1],[6,1,5,1,0],[7,0,2,1,7],[5,0,5,3,0]]},
	{"at":470, "name":"重压回灌", "cap":39, "interval":3.4, "packs":[[2,6,1,5,0,1],[3,0,3,7,0],[7,1,5,6,1,0],[2,5,0,2,3,1]]},
	{"at":595, "name":"王冠暴潮", "cap":44, "interval":3.2, "packs":[[6,5,1,6,1,0],[3,2,5,1,3,7],[7,0,7,2,5,1],[2,6,3,5,1,0,1]]}
]
const CROWNS := [180.0,405.0,615.0]
# Starting vitality in EnemyMoves.NAMES order. A stock jet deals 11 damage:
# the opening runners take four direct hits, the sludge five, the spitter eight.
const START_HEALTH := [48.0, 34.0, 212.0, 84.0, 2300.0, 106.0, 186.0, 132.0]
# North/south interceptors and the four maintenance crossings in world.gd.
const ENTRIES := [-139.0,-53.0,4.0,54.0,127.0,188.0]
const ENTRY_RADIUS := 18.8
const SAFE_DISTANCE := 10.0

var countdown := 0.0
var next_body := 0.0
var packet_index := 0
var pack_bag: Array = []
var bag_chapter := -1
var packet: Array = []
var cursor := 0
var primary := -1
var flank := -1
var split := false
var quiet_until := 0.0
var crown_slot := 0
var crown_due := false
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
	crown_due = false
	crown_after = 0.0
	active_crown = null

static func _entry(index: int) -> Vector3:
	var angle := deg_to_rad(float(ENTRIES[index]))
	return Vector3(sin(angle),0.0,-cos(angle))*ENTRY_RADIUS

func _choose_entry(fight, alternate: bool) -> int:
	var best := -1
	var highest := -INF
	for i in ENTRIES.size():
		var place := _entry(i)
		var distance: float = place.distance_to(fight.hero.position)
		if distance < SAFE_DISTANCE+2.0 or (alternate and i == primary): continue
		# Keep actual mixed groups together, favor unused approach lanes,
		# and don't strand groups on the opposite end of the entire room.
		var score: float = fight.rng.randf_range(0.0,3.4) - absf(distance-17.0)*0.22
		if i == primary or i == flank: score -= 2.0
		if alternate:
			var spread := _entry(primary).normalized().dot(place.normalized())
			score -= absf(spread+0.12)*2.8
		for mob in fight.mobs:
			if mob.hp > 0.0 and mob.body.position.distance_squared_to(place) < 27.0:
				score -= 1.4
		if score > highest:
			highest = score
			best = i
	return best

func _place(fight, entry: int, slot: int) -> Vector3:
	var outward := _entry(entry).normalized()
	var tangent := Vector3(-outward.z,0.0,outward.x)
	var side := float((slot+1)/2) * (1.0 if slot%2 == 1 else -1.0)
	var pos: Vector3 = outward*(ENTRY_RADIUS-fight.rng.randf_range(0.0,1.0)) + tangent*(side*1.15+fight.rng.randf_range(-0.30,0.30))
	return fight._bound(pos,fight.LIMIT-1.55)

func tick(fight, dt: float) -> void:
	if active_crown != null and active_crown.hp <= 0.0:
		active_crown = null
		crown_after = fight.clock+7.0
	while crown_slot < CROWNS.size() and fight.clock >= CROWNS[crown_slot]:
		crown_slot += 1
		crown_due = true
	# An overdue shift waits for the previous crown. Two missed shifts merge,
	# and the final evacuation doesn't summon a fresh boss at the last second.
	if crown_due and active_crown == null and fight.clock >= crown_after and fight.clock < fight.DURATION-12.0:
		var door := _choose_entry(fight,false)
		fight.boss_count += 1
		crown_due = false
		active_crown = fight._spawn_at(4,_place(fight,door,0))
		fight.feedback.emit("boss",1.0)
		packet = []
		quiet_until = fight.clock+5.0
	if fight.clock < quiet_until: return
	var chapter: Dictionary = CHAPTERS[fight.wave]
	var recovering := fmod(fight.clock-float(chapter.at),42.0) >= 32.0
	var cap := int(chapter.cap) - (4 if recovering else 0)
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
		if fight.hp < fight.max_hp*.32:
			packet=packet.slice(0,maxi(2,packet.size()-1))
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
		fight._spawn_at(int(packet[cursor]),pos)
	cursor += 1
	next_body = 0.27 if fight.wave < 2 else 0.21
