extends RefCounted

const ROUTES := ["bore", "ram", "foam"]
const ROUTE_DATA := {
	"bore": ["贯流", "gun", "把敌人引成一列，一发水弹穿透整队。", ["bore_core", "bore_pulse", "bore_return", "bore_master"]],
	"ram": ["冲泵", "valve", "水遁切入近身，利用扇射和回流连续突击。", ["ram_core", "ram_piston", "ram_tank", "ram_master"]],
	"foam": ["凝网", "gauge", "用 E 标记污群，射击标记引发连锁放电。", ["foam_core", "foam_seed", "foam_cool", "foam_master"]]
}
const PARTS := {
	"bore_core": ["贯流枪芯", "普通水弹最多穿过 2 个目标，第二个目标承受 70% 伤害。"],
	"bore_pulse": ["四拍增压轮", "每第 4 发主水弹伤害由 11 提至 18，并可额外穿过 1 个目标。"],
	"bore_return": ["虹吸回水阀", "一发主水弹穿中至少 2 个目标，立即返还 2 格水量。"],
	"bore_master": ["长虹总管", "主水弹贯穿 3 个目标，全程全伤。X 水束增粗 60%，每跳伤害提高 25%。"],
	"ram_core": ["冲泵枪芯", "Q 水遁后 4 秒内的 3 发射击各增添 2 股侧流，每股 6 伤害、射程 9 米。"],
	"ram_piston": ["近压活塞", "水弹命中 6.5 米内的敌人，Q 冷却缩短 0.35 秒。每次射击结算一次。"],
	"ram_tank": ["撞针副匣", "Q 水遁时取消换匣并直接补入 6 格水量。"],
	"ram_master": ["破堤冲头", "扇射由 3 股增至 5 股。Q 水遁对路径上的每个敌人造成一次 18 点撞击伤害。"],
	"foam_core": ["凝网枪芯", "E 泡沫命中后标记 4.5 秒。水弹命中标记时向 5 米内另一名敌人传导 8 点伤害。"],
	"foam_seed": ["转印电极", "传导命中的敌人也会获得 3 秒凝网标记。"],
	"foam_cool": ["冷凝回阀", "水弹命中标记使 E 冷却缩短 0.5 秒。每次射击结算一次。"],
	"foam_master": ["满渠联电", "传导可接连跳向 3 名敌人，每跳 10 点伤害。X 水束命中标记也可传导，每 0.4 秒一次。"]
}
# Title, description, maximum stacks. Zero denotes an immediate supply.
const SERVICE := {
	"tank": ["扩容水匣", "水匣容量增加 4 格，同时补入 4 格水量。", 3],
	"filter": ["快拆接头", "换匣速度提高 13%。", 3],
	"speed": ["防滑胶底", "步行和开镜移动速度提高 10%。", 2],
	"vital": ["加衬雨衣", "生命上限增加 24，立即回复 36 点生命。", 2],
	"magnet": ["虹吸软管", "经验拾取半径增加 1.8 米，每滴经验提高 10%。", 2],
	"supply_med": ["井下急救包", "立即回复 55% 最大生命，获得一层抵伤护盾。", 0],
	"supply_charge": ["备用蓄压瓶", "立即补充 40 点大招压力并装满水匣。", 0],
	"supply_flush": ["应急旁通阀", "立即重置 Q 和 E 的冷却，并回复 20 点生命。", 0]
}

static func title(id: String) -> String:
	if PARTS.has(id):
		return PARTS[id][0]
	return SERVICE[id][0] if SERVICE.has(id) else id

static func points(route: String, stacks: Dictionary) -> int:
	var count := 0
	for id in ROUTE_DATA[route][3]:
		count += int(stacks.has(id))
	return count

static func primary(stacks: Dictionary) -> String:
	var leader := ""
	var best := 0
	# In a tie, prefer the core the player installed first.
	for id: String in stacks:
		if not id.ends_with("_core"):
			continue
		var route := id.get_slice("_", 0)
		var score := points(route, stacks)
		if score > best:
			best = score
			leader = route
	return leader

static func available(id: String, stacks: Dictionary) -> bool:
	if SERVICE.has(id):
		var limit: int = SERVICE[id][2]
		return limit == 0 or int(stacks.get(id, 0)) < limit
	if not PARTS.has(id) or stacks.has(id):
		return false
	var ids: Array = ROUTE_DATA[id.get_slice("_", 0)][3]
	if id == ids[0]:
		return true
	if id == ids[3]:
		return stacks.has(ids[1]) and stacks.has(ids[2])
	return stacks.has(ids[0])

static func card(id: String, stacks: Dictionary) -> Dictionary:
	var definition: Array = SERVICE[id] if SERVICE.has(id) else PARTS[id]
	var route := "service" if SERVICE.has(id) else id.get_slice("_", 0)
	var service := route == "service"
	var tier := "补给"
	if not service:
		tier = "核心" if id.ends_with("_core") else ("质变" if id.ends_with("_master") else "部件")
	var name: String = "工务" if service else ROUTE_DATA[route][0]
	return {"id": id, "title": definition[0], "desc": definition[1], "tag": name + " · " + tier,
		"route_id": route, "route": name, "tier": tier, "art": "wrench" if service else ROUTE_DATA[route][1],
		"rank": int(stacks.get(id, 0)), "max_rank": int(definition[2]) if service else 1,
		"is_owned": stacks.has(id), "available": available(id, stacks)}

static func catalog(stacks: Dictionary) -> Array:
	var result := []
	for route in ROUTES:
		for id in ROUTE_DATA[route][3]:
			result.append(card(id, stacks))
	return result

static func routes(stacks: Dictionary) -> Array:
	var result := []
	for route in ROUTES:
		var route_data: Array = ROUTE_DATA[route]
		var ids: Array = route_data[3]
		var owned: Array[String] = []
		var next: Array[String] = []
		for id in ids:
			if stacks.has(id):
				owned.append(title(id))
			elif available(id, stacks):
				next.append(title(id))
		result.append({"id": route, "name": route_data[0], "points": owned.size(), "cap": ids.size(),
			"owned": owned, "evolved": stacks.has(ids[3]), "summary": route_data[2],
			"next": "改装完成" if next.is_empty() else " / ".join(next)})
	return result

static func _add_pick(hand: Array, pool: Array, rng: RandomNumberGenerator) -> void:
	var distinct := []
	for id in pool:
		if not hand.has(id):
			distinct.append(id)
	if not distinct.is_empty() and hand.size() < 3:
		hand.append(distinct[rng.randi_range(0, distinct.size()-1)])

static func offers(stacks: Dictionary, level: int, rng: RandomNumberGenerator) -> Array:
	var hand := []
	var progressing := []
	var cores := []
	var parts := []
	var services := []
	var focused_parts := []
	var focus := primary(stacks)
	var best := -1
	for offset in ROUTES.size():
		var route: String = ROUTES[(level + offset) % ROUTES.size()]
		var ids: Array = ROUTE_DATA[route][3]
		if not stacks.has(ids[0]):
			cores.append(ids[0])
			continue
		var route_parts := []
		for id in ids:
			if available(id, stacks):
				route_parts.append(id)
				parts.append(id)
		if route_parts.is_empty():
			continue
		var priority := points(route, stacks) * 2 + int(route == focus)
		if priority > best:
			best = priority
			progressing = route_parts
	for id in SERVICE:
		if available(id, stacks) and int(SERVICE[id][2]) > 0:
			services.append(id)
	if cores.size() == ROUTES.size():
		hand = ["bore_core", "ram_core", "foam_core"]
	else:
		# A build always has a path forward. An unopened route keeps its own slot.
		_add_pick(hand, progressing, rng)
		if not cores.is_empty():
			hand.append(cores[(level - 1) % cores.size()])
		# Both paths out of the first core are visible on the very next offer.
		if stacks.size() == 1 and progressing.size() == 2:
			_add_pick(hand, progressing, rng)
		if parts.size() > progressing.size() and level % 2 == 0:
			for id in parts:
				if not progressing.has(id):
					focused_parts.append(id)
			_add_pick(hand, focused_parts, rng)
		_add_pick(hand, services, rng)
		_add_pick(hand, parts, rng)
		_add_pick(hand, cores, rng)
		for id in hand:
			services.erase(id)
		while hand.size() < 3 and not services.is_empty():
			var index := rng.randi_range(0, services.size() - 1)
			hand.append(services.pop_at(index))
		var supplies := ["supply_med", "supply_charge", "supply_flush"]
		while hand.size() < 3:
			_add_pick(hand, supplies, rng)
	var result := []
	for id in hand:
		result.append(card(id, stacks))
	return result
