extends RefCounted

# Each core is a separate reward. Its two sockets count distinct installed
# components, so firing a mastery three times never substitutes for a second part.
const Builds = preload("res://water_builds.gd")
const DATA := {
	"core_impeller":["逆转叶轮","R","M","完美换水会放出两道折返浪。","第二段 Q 也会放出折返浪。"],
	"core_hive":["蜂巢中继","D","G","每拾取 18 点经验，放出一对浮标追击。","浮标出动时立刻强化下一次 E。"],
	"core_mirror":["碎镜反射","O","I","聚焦命中后，冰针追击附近两个敌人。","冰针能冻结目标，并多追两人。"],
	"core_fuse":["引信短路","L","V","完美闪避时，残影连续放电三次。","每次放电都会加快 E 恢复。"],
	"core_kiln":["回火炉","F","R","打空水匣的最后一枪命中时，引爆周围敌人。","爆炸点燃敌人，完美换水后首枪也触发。"],
	"core_spore":["孢子转轮","P","H","受伤或挡伤时，释放追敌毒囊。每 6 秒一次。","同时吸回附近经验，生成临时护板。"],
	"core_surge":["并联蓄压","W","D","开 X 时同时召出一对护航浮标。","同时发射两道折返浪，并为 C 缩短冷却。"],
	"core_vane":["穿云翼","M","O","每次 Q 落地，下一次开镜直接蓄满。","聚焦命中会让 Q 提前 2 秒恢复。"],
	"core_escrow":["应急泄压","H","R","完美换水获得短暂护板，抵挡 16 点伤害。","同时震开近处敌人并将其冻住。"],
	"core_hook":["捕潮网","G","V","完美闪避会吸回远处经验，强化下一次 E。","每收集 18 点经验就恢复一次闪避。"],
	"core_arc":["弧光转子","L","O","命中同一敌人三枪后，落雷并弹向邻敌。","聚焦一枪就触发落雷。"],
	"core_twin":["双生阀","P","M","释放 E 后，延迟一瞬向原方向再发射水刃。","水刃出发时再放出一团追敌毒囊。"]
}
var owned: Array[String] = []
var pending := false
var harvest := 0
var events: Array[Dictionary] = []
var counter := 0
var last_target := -1
var next_spore := 0.0

static func depth(stacks: Dictionary, route: String) -> int:
	var count := 0
	for id: String in stacks:
		if Builds.route(id) == route and id != route+"X":
			count += 1
	return count

static func linked(id: String, stacks: Dictionary) -> bool:
	var data: Array = DATA[id]
	return depth(stacks, data[1]) >= 2 or depth(stacks, data[2]) >= 2

static func socket_text(id: String, stacks: Dictionary) -> String:
	var row: Array = DATA[id]
	var parts := PackedStringArray()
	for route in [row[1],row[2]]:
		var gun := Builds.nozzle(stacks)
		if route in Builds.NOZZLES and gun != "" and route != gun: continue
		parts.append("%s %d/2" % [Builds.NAMES[route],mini(2,depth(stacks,route))])
	return "  或  ".join(parts)

func hand(stacks: Dictionary, rng: RandomNumberGenerator) -> Array:
	var pool := DATA.keys().filter(func(k): return k not in owned)
	var cards := []
	while cards.size() < 3 and not pool.is_empty():
		var weights := PackedFloat32Array()
		for key in pool:
			var row: Array = DATA[key]
			var affinity := maxi(depth(stacks,row[1]),depth(stacks,row[2]))
			weights.append(1.0 + minf(2,affinity)*.8)
		var id: String = pool.pop_at(rng.rand_weighted(weights))
		var data: Array = DATA[id]
		var school: String = data[1]
		if school in Builds.NOZZLES and Builds.nozzle(stacks) not in ["",school]: school=data[2]
		cards.append({"id":id,"route_id":school,"title":data[0],"desc":data[3]})
	return cards

func clear_stage() -> void:
	events.clear()
	last_target = -1
	counter = 0

func burst(w, at: Vector3, direction: Vector3) -> void:
	for side in [-1,1]:
		w.works.begin(w,"WE","W",1.65,"core",at,direction.rotated(Vector3.UP,side*.43))

func on_pickup(w, value: int) -> void:
	harvest += value
	while harvest >= 18:
		harvest -= 18
		if "core_hive" in owned:
			w.works.begin(w,"DX","W",3.6,"core",w.muzzle(),w.sight(w.muzzle()))
			if linked("core_hive",w.f.stacks): w.loaded_e = true
		if "core_hook" in owned and linked("core_hook",w.f.stacks): w.f.evade.cooldown = 0.

func on_reload(w) -> void:
	if "core_impeller" in owned: burst(w,w.muzzle(),w.sight(w.muzzle()))
	if "core_escrow" in owned:
		w.guard_buffer = maxf(w.guard_buffer if w.guard_end > w.f.clock else 0.,16.)
		w.guard_end = maxf(w.guard_end,w.f.clock+3.)
		if linked("core_escrow",w.f.stacks):
			var at: Vector3 = w.f.hero.position+Vector3.UP
			w.viz.splash(at,5.,Color("#9ceaff"))
			for m in w.nearby(at,5.).slice(0,8):
				w.cold(m)
				w.cold(m)
				w.cold(m)
				if m.kind != 4: m.shove += at.direction_to(w.center(m)).slide(Vector3.UP)*8.

func on_evade(w) -> void:
	var at: Vector3 = w.f.evade.origin+Vector3.UP
	if "core_fuse" in owned:
		for i in 3: events.append({"time":w.f.clock+.24*i,"at":at,"kind":"bolt"})
	if "core_hook" in owned:
		w.collect_along(at,at,14.)
		w.loaded_e = true

func on_hurt(w) -> void:
	if "core_spore" not in owned or next_spore > w.f.clock: return
	next_spore = w.f.clock+6.
	w.works.begin(w,"PE","P",3.5,"core",w.muzzle(),w.sight(w.muzzle()))
	if linked("core_spore",w.f.stacks):
		w.collect_along(w.f.hero.position,w.f.hero.position,7.)
		w.guard_buffer=maxf(w.guard_buffer if w.guard_end>w.f.clock else 0.,12.)
		w.guard_end=maxf(w.guard_end,w.f.clock+2.)

func on_land(w) -> void:
	if "core_vane" in owned: w.prepared_focus=true
	if w.returning and "core_impeller" in owned and linked("core_impeller",w.f.stacks):
		burst(w,w.muzzle(),w.sight(w.muzzle()))

func on_cast(w, key:String, at:Vector3, direction:Vector3) -> void:
	if key=="e" and "core_twin" in owned:
		events.append({"time":w.f.clock+.38,"kind":"echo","at":at,"dir":direction})
	if key=="r" and "core_surge" in owned:
		w.works.begin(w,"DX","W",5.,"core",at,direction)
		if linked("core_surge",w.f.stacks):
			burst(w,at,direction)
			w.works.relic.ready_at-=9.

func on_hit(w, shot:Dictionary, target) -> void:
	var at:Vector3=w.center(target)
	var stacks:Dictionary=w.f.stacks
	if shot.focus and "core_vane" in owned and linked("core_vane",stacks):
		w.f.q_cd=maxf(0,w.f.q_cd-2.)
	if shot.focus and "core_mirror" in owned:
		var freeze:=linked("core_mirror",stacks)
		var left:=4 if freeze else 2
		for m in w.nearby(at,10.):
			if m==target: continue
			w.viz.needle(at,w.center(m),true)
			w.damage(m,32.,"碎镜反射",shot.root,"I")
			if freeze and m.hp>0:
				w.cold(m)
				w.cold(m)
				w.cold(m)
			left-=1
			if left==0: break
	if "core_kiln" in owned:
		var hot:=linked("core_kiln",stacks)
		if shot.last or (hot and shot.first):
			w.viz.nova(at,4.6,Color("#ff7827"))
			w.fx.sound("flame")
			for m in w.nearby(at,4.6).slice(0,8):
				w.damage(m,72.,"回火炉",shot.root,"F")
				if hot and m.hp>0: w.heat(m,2,"回火炉",shot.root)
	if "core_arc" in owned:
		var victim:int=target.body.get_instance_id()
		counter=counter+1 if last_target==victim else 1
		last_target=victim
		if counter>=3 or (shot.focus and linked("core_arc",stacks)):
			counter=0
			w.fx.arc_link(at+Vector3.UP*4.,at)
			w.damage(target,40.,"弧光转子",shot.root,"L")
			for m in w.nearby(at,7.):
				if m==target: continue
				w.fx.arc_link(at,w.center(m))
				w.damage(m,30.,"弧光转子",shot.root,"L")
				break

func tick(w) -> void:
	for i in range(events.size()-1,-1,-1):
		var event:=events[i]
		if event.time > w.f.clock: continue
		events.remove_at(i)
		if event.kind=="echo":
			w.works.begin(w,"WE","W",1.6,"core",event.at,event.dir)
			if linked("core_twin",w.f.stacks): w.works.begin(w,"PE","P",3.2,"core",event.at,event.dir)
		else:
			w.viz.nova(event.at,4.,Color("#ffda4c"))
			for m in w.nearby(event.at,7.).slice(0,5):
				w.fx.arc_link(event.at,w.center(m))
				w.damage(m,32.,"引信短路",w.root_id,"L")
			if linked("core_fuse",w.f.stacks): w.f.e_cd=maxf(0.,w.f.e_cd-1.5)
