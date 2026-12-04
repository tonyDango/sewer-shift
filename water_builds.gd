extends RefCounted

const NOZZLES := ["bore", "ember", "frost"]
const ROUTES := ["bore", "ember", "frost", "ram", "foam", "optic"]
# Name, ledger engraving, play pattern, parts in installation order.
const ROUTE_DATA := {
	"bore": ["贯流", "gun", "一线贯穿，开镜蓄出水矛，穿群回水。", ["bore_core","bore_pulse","bore_return","bore_lance","bore_split","bore_q","bore_e","bore_master","bore_redline"]],
	"ember": ["焰炬", "gun", "近身火扇点燃敌群，倒下的会把火传开。", ["ember_core","ember_gel","ember_wick","ember_jet","ember_return","ember_q","ember_e","ember_master","ember_redline"]],
	"frost": ["霜针", "gun", "积寒冻住，再一发碎冰，冰棱去找下一个。", ["frost_core","frost_splinter","frost_hail","frost_prism","frost_return","frost_q","frost_e","frost_master","frost_redline"]],
	"ram": ["冲泵", "valve", "突进切进切出，趁泵压打一轮扇射。", ["ram_core","ram_piston","ram_tank","ram_breach","ram_backwash","ram_reserve","ram_cross","ram_master","ram_redline"]],
	"foam": ["凝网", "gauge", "控制弹铺标记，射击沿人群跳电。", ["foam_core","foam_seed","foam_cool","foam_hook","foam_fork","foam_dash","foam_live","foam_master","foam_redline"]],
	"optic": ["潜望", "gauge", "边走边开镜，满压射击补水、回声、追击。", ["optic_core","optic_breath","optic_chamber","optic_echo","optic_drill","optic_q","optic_e","optic_master","optic_redline"]]
}
# The data sheets use a short description so the three-card hand remains readable.
const PARTS := {
	"bore_core":["贯流喷头","水柱贯穿两体，第二体吃七成伤害。"],
	"bore_pulse":["四拍增压轮","每第 4 发变成粗水弹：伤害 18，多穿一体。"],
	"bore_return":["虹吸回水阀","一发打穿两体，立刻回 2 格水。"],
	"bore_lance":["望远水矛","满压射击变成粗水矛，多穿两体。"],
	"bore_split":["分流鱼尾","第 4 发穿过两体后，从末尾向两侧再分出水柱。"],
	"bore_q":["回身穿井","突进落地时朝来路射出水矛，贯穿四体。"],
	"bore_e":["卷扬水索","控制弹把周围敌人拽向准星，排成一列。"],
	"bore_master":["长虹总管","主水柱穿三体不减伤；大招水束变粗，伤害 +25%。"],
	"bore_redline":["双闸并流","大招时左右副喷口一起朝准星贯穿。"],
	"ember_core":["焰炬喷头","近身喷出火扇并持续灼烧；开镜收窄火扇、射得更远。"],
	"ember_gel":["沥青火绒","同一目标挨三次火扇，炸出一圈冲击火。"],
	"ember_wick":["飞火引线","燃烧的敌人倒下，火星跳向周围最多三体。"],
	"ember_jet":["束焰咽喉","满压射击喷出细长白焰，沿途伤害翻倍。"],
	"ember_return":["冷凝回收器","燃烧的敌人倒下，回 2 格水。"],
	"ember_q":["火犁水遁","突进沿路点燃两侧敌人。"],
	"ember_e":["负压燃烧室","控制弹先把敌人吸成一团，再全部点燃。"],
	"ember_master":["熔炉泄洪","大招变成连续巨型火扇；开镜时束成远程喷流。"],
	"ember_redline":["冠火接力","大招命中时每 0.5 秒飞出两股引火流，追烧扇外的敌人。"],
	"frost_core":["霜针喷头","每三针冻住一体，再打一发就碎冰。首领冻得短。"],
	"frost_splinter":["碎冰榴","碎冰时冰棱四溅，伤到 4 米内的敌人。"],
	"frost_hail":["三线冰排","每第三次扣扳机，主针两侧各多一根冰针。"],
	"frost_prism":["冰晶折镜","满压霜针命中后折向附近一体，再加一层寒意。"],
	"frost_return":["融冰水箱","碎冰立刻融回 4 格水。"],
	"frost_q":["冰轮换位","突进起点和终点各炸一圈冰刺，给周围积寒。"],
	"frost_e":["骤冷凝弹","控制弹直接冻住整片敌人，下一发就能碎冰。"],
	"frost_master":["极夜排枪","大招变成三列扫动的冰棱，反复冻结、碎冰。"],
	"frost_redline":["雪崩晶种","冰爆给周围积寒；接连碎冰能冻住整群。"],
	"ram_core":["冲泵扇阀","突进后 4 秒内，三次射击各多喷两股近身侧流。"],
	"ram_piston":["近压活塞","6.5 米内命中，突进冷却缩短 0.35 秒。"],
	"ram_tank":["撞针副匣","突进打断换匣，并补回 6 格水。"],
	"ram_breach":["冲堤泄压口","突进终点炸开冲击水，把身边敌人推开。"],
	"ram_backwash":["逆向喷口","突进起步时向身后喷三股水，打尾随的敌人。"],
	"ram_reserve":["断水旁路","打空水匣立刻重置突进，每 8 秒一次。"],
	"ram_cross":["横移枪架","开镜时突进，落位即蓄满，可直接满压射击。"],
	"ram_master":["破堤冲头","突进撞伤途经的敌人；扇射由三股变五股。"],
	"ram_redline":["连冲飞轮","大招期间突进冷却只要 2 秒，每次都撞出冲击环。"],
	"foam_core":["凝网电极","控制弹标记敌人；射中标记，电弧跳向附近一体。"],
	"foam_seed":["转印电极","被电弧打中的敌人也会被标记。"],
	"foam_cool":["冷凝回阀","射中标记，控制弹冷却缩短 0.5 秒。"],
	"foam_hook":["首发探针","每次换匣后的第一发，直接标记命中的敌人。"],
	"foam_fork":["分叉触点","电弧终点再放一圈小电爆。"],
	"foam_dash":["拖网水遁","突进终点 4 米内的敌人全部被标记。"],
	"foam_live":["带电管壁","大招扫过的敌人自动被标记。"],
	"foam_master":["满渠联电","一次传导最多连三体；大招打中标记也会跳电。"],
	"foam_redline":["远端试电","每第 6 发从一个已标记的敌人主动放电，打空也算。"],
	"optic_core":["潜望稳压镜","开镜 0.55 秒即蓄满；满压射击多发一束远程校准弹。"],
	"optic_breath":["随动肩托","开镜移动不减速，松镜后稳压保留片刻。"],
	"optic_chamber":["定点回收","满压射击命中，返还 1 格水。"],
	"optic_echo":["延迟快门","校准弹命中 0.22 秒后，朝原瞄点再打一束。"],
	"optic_drill":["透视测距仪","校准弹贯穿最多四体，并照亮弹道。"],
	"optic_q":["陀螺托架","突进停稳立刻蓄满，开镜就是满压射击。"],
	"optic_e":["荧光示踪","控制弹留下弱点，4 秒内开镜命中追加伤害。"],
	"optic_master":["猎标天线","大招期间每 0.5 秒自动朝准星附近的敌人追击。"],
	"optic_redline":["长曝双像","大招追击分成两束，各找一个目标。"]
}
# Each nozzle has an interaction with each auxiliary tree. The two named
# components are the actual prerequisites, also shown in the ledger.
const JOINT := {
	"bore_ram":["水锤歧管","冲泵侧流也能贯穿三体。","bore_return","ram_piston"],
	"bore_foam":["带电弹道","一发穿两体时，整条弹道上的敌人都被标记。","bore_pulse","foam_seed"],
	"bore_optic":["复式测距","满压射击在准星两侧多打两道平行水线。","bore_lance","optic_chamber"],
	"ember_ram":["双翼尾焰","冲泵两翼变成火扇，点燃左右两侧。","ember_gel","ram_tank"],
	"ember_foam":["电弧火种","每一跳电弧都点燃目标，把火送到射程外。","ember_wick","foam_seed"],
	"ember_optic":["远距点火","满压校准弹会点燃目标，隔场传火。","ember_jet","optic_chamber"],
	"frost_ram":["破冰车头","突进会撞碎冻结的敌人，并撞伤周围。","frost_splinter","ram_piston"],
	"frost_foam":["低温电桥","每跳电弧加一层寒意，三跳冻住敌人。","frost_hail","foam_seed"],
	"frost_optic":["双晶反射","满压折射多折一体，两次折射都能碎冰。","frost_prism","optic_chamber"]
}
const SERVICE := {
	"tank":["扩容水匣","水匣 +4 格，立刻补 4 格。",3],
	"filter":["快拆接头","换匣快 13%。",3],
	"speed":["防滑胶底","走路和开镜移动快 10%。",2],
	"vital":["加衬雨衣","生命上限 +24，立刻回 36。",2],
	"magnet":["虹吸软管","经验吸取半径 +1.8 米，每滴经验 +10%。",2],
	"supply_med":["井下急救包","立刻回 55% 生命，并获得一层护盾。",0],
	"supply_charge":["备用蓄压瓶","大招压力 +40，水匣装满。",0],
	"supply_flush":["应急旁通阀","突进和控制弹冷却清零，回 20 生命。",0]
}

static func title(id: String) -> String:
	if PARTS.has(id): return PARTS[id][0]
	if JOINT.has(id): return JOINT[id][0]
	return SERVICE[id][0] if SERVICE.has(id) else id

static func nozzle(stacks: Dictionary) -> String:
	for route: String in NOZZLES:
		if stacks.has(route+"_core"): return route
	return ""

static func points(route: String, stacks: Dictionary) -> int:
	var count := 0
	for id in ROUTE_DATA[route][3]:
		count += int(stacks.has(id))
	return count

static func primary(stacks: Dictionary) -> String:
	return nozzle(stacks)

static func installed(stacks: Dictionary) -> int:
	var total := 0
	for id in stacks:
		total += int(stacks[id])
	return total

static func requirement(id: String) -> String:
	if JOINT.has(id): return title(JOINT[id][2]) + " ＋ " + title(JOINT[id][3])
	if not PARTS.has(id): return ""
	var route := id.get_slice("_",0)
	var ids: Array = ROUTE_DATA[route][3]
	match ids.find(id):
		0: return "本局只可选一种主喷头" if route in NOZZLES else "可与主喷头混装"
		1,2: return title(ids[0])
		3: return title(ids[1])
		4: return title(ids[2])
		5,6: return "本系装配 3 件"
		7: return "本系 5 件，全局 10 件"
		8: return title(ids[7])+"，本系 7 件，全局 17 件"
	return ""

static func available(id: String, stacks: Dictionary) -> bool:
	if SERVICE.has(id):
		var cap: int = SERVICE[id][2]
		return cap == 0 or int(stacks.get(id,0)) < cap
	if stacks.has(id): return false
	if JOINT.has(id): return stacks.has(JOINT[id][2]) and stacks.has(JOINT[id][3])
	if not PARTS.has(id): return false
	var route := id.get_slice("_",0)
	var ids: Array = ROUTE_DATA[route][3]
	if id == ids[0]:
		return route not in NOZZLES or nozzle(stacks) == ""
	if not stacks.has(ids[0]): return false
	match ids.find(id):
		1,2: return true
		3: return stacks.has(ids[1])
		4: return stacks.has(ids[2])
		5,6: return points(route,stacks) >= 3
		7: return points(route,stacks) >= 5 and installed(stacks) >= 10
		8: return stacks.has(ids[7]) and points(route,stacks) >= 7 and installed(stacks) >= 17
	return false

static func card(id: String, stacks: Dictionary) -> Dictionary:
	var service := SERVICE.has(id)
	var joint := JOINT.has(id)
	var data: Array = SERVICE[id] if service else (JOINT[id] if joint else PARTS[id])
	var route := "service" if service else id.get_slice("_",0)
	var route_name: String = "工务" if service else ROUTE_DATA[route][0]
	var tier := "部件"
	if service: tier = "补给"
	elif joint: tier = "联动"
	elif id.ends_with("_core"): tier = "主喷头" if route in NOZZLES else "副回路"
	elif id.ends_with("_master"): tier = "进化"
	elif id.ends_with("_redline"): tier = "终式"
	return {"id":id,"title":data[0],"desc":data[1],"tag":route_name+" · "+tier,
		"route_id":route,"route":route_name,"tier":tier,"art":"wrench" if service else ROUTE_DATA[route][1],
		"rank":int(stacks.get(id,0)),"max_rank":int(data[2]) if service else 1,"requires":requirement(id),
		"is_owned":stacks.has(id),"available":available(id,stacks)}

static func catalog(stacks: Dictionary) -> Array:
	var result := []
	for route in ROUTES:
		for id in ROUTE_DATA[route][3]:
			result.append(card(id,stacks))
	for id in JOINT:
		result.append(card(id,stacks))
	return result

static func routes(stacks: Dictionary) -> Array:
	var result := []
	var chosen := nozzle(stacks)
	for route: String in ROUTES:
		var info: Array = ROUTE_DATA[route]
		var owned: Array[String] = []
		var next: Array[String] = []
		for id in info[3]:
			if stacks.has(id): owned.append(title(id))
			elif available(id,stacks): next.append(title(id))
		var blocked := route in NOZZLES and chosen!="" and chosen!=route
		var msg := "本局喷头已定" if blocked else ("已装齐" if owned.size()==info[3].size() else "等待装配前置")
		if not next.is_empty(): msg = " / ".join(next)
		result.append({"id":route,"name":info[0],"points":owned.size(),"cap":info[3].size(),"owned":owned,
			"evolved":stacks.has(route+"_master"),"summary":info[2],"next":msg})
	return result

static func _draw(hand: Array, pool: Array, rng: RandomNumberGenerator) -> void:
	var distinct := pool.filter(func(id): return id not in hand)
	if not distinct.is_empty() and hand.size()<3: hand.append(distinct[rng.randi_range(0,distinct.size()-1)])

static func offers(stacks: Dictionary, level: int, rng: RandomNumberGenerator) -> Array:
	var hand := []
	var main := nozzle(stacks)
	if main=="":
		for route in NOZZLES: hand.append(route+"_core")
	else:
		var main_parts := []
		var auxiliary := []
		var open_circuits := []
		var milestones := []
		var joints := []
		var services := []
		for route: String in ROUTES:
			for id: String in ROUTE_DATA[route][3]:
				if not available(id,stacks): continue
				if id.ends_with("_master") or id.ends_with("_redline"): milestones.append(id)
				if route==main: main_parts.append(id)
				elif id.ends_with("_core"): open_circuits.append(id)
				else: auxiliary.append(id)
		for id in JOINT:
			if available(id,stacks): joints.append(id)
		for id in SERVICE:
			if SERVICE[id][2]>0 and available(id,stacks): services.append(id)
		_draw(hand,milestones,rng)
		if not joints.is_empty() and (level%2==0 or milestones.is_empty()): _draw(hand,joints,rng)
		_draw(hand,main_parts,rng)
		if not auxiliary.is_empty() and (level%3!=1 or open_circuits.is_empty()): _draw(hand,auxiliary,rng)
		if level%4==0: _draw(hand,services,rng)
		_draw(hand,open_circuits,rng)
		_draw(hand,auxiliary,rng)
		_draw(hand,main_parts,rng)
		var remaining := services + auxiliary + main_parts + joints + open_circuits
		while hand.size()<3 and remaining.any(func(id): return id not in hand):
			_draw(hand,remaining,rng)
		while hand.size()<3:
			_draw(hand,["supply_med","supply_charge","supply_flush"],rng)
	var cards := []
	for id in hand: cards.append(card(id,stacks))
	return cards
