extends RefCounted

const NOZZLES := ["bore", "ember", "frost"]
const ROUTES := ["bore", "ember", "frost", "ram", "foam", "optic"]
# Name, ledger engraving, play pattern, parts in installation order.
const ROUTE_DATA := {
	"bore": ["贯流", "gun", "拉成一线贯穿，开镜蓄出粗水矛，靠穿群回水。", ["bore_core","bore_pulse","bore_return","bore_lance","bore_split","bore_q","bore_e","bore_master","bore_redline"]],
	"ember": ["焰炬", "gun", "腰射扫出火扇，开镜延长火柱，点燃污群再引爆。", ["ember_core","ember_gel","ember_wick","ember_jet","ember_return","ember_q","ember_e","ember_master","ember_redline"]],
	"frost": ["霜针", "gun", "积寒封冻，用后一发打碎冰壳，碎片会寻找下个目标。", ["frost_core","frost_splinter","frost_hail","frost_prism","frost_return","frost_q","frost_e","frost_master","frost_redline"]],
	"ram": ["冲泵", "valve", "用 Q 切进或脱离敌阵，趁泵压打出一轮扇射。", ["ram_core","ram_piston","ram_tank","ram_breach","ram_backwash","ram_reserve","ram_cross","ram_master","ram_redline"]],
	"foam": ["凝网", "gauge", "用 E 铺标记，让射击和技能沿人群跳电。", ["foam_core","foam_seed","foam_cool","foam_hook","foam_fork","foam_dash","foam_live","foam_master","foam_redline"]],
	"optic": ["潜望", "gauge", "边走边开镜，掌握稳压节拍，补水、打出回声和追击。", ["optic_core","optic_breath","optic_chamber","optic_echo","optic_drill","optic_q","optic_e","optic_master","optic_redline"]]
}
# The data sheets use a short description so the three-card hand remains readable.
const PARTS := {
	"bore_core":["贯流喷头","主喷头三选一。每发贯穿两体，第二体承受七成伤害。"],
	"bore_pulse":["四拍增压轮","每第 4 发变成粗水弹，伤害 18，再穿过一体。"],
	"bore_return":["虹吸回水阀","同一股主水柱打中两体，立即回收 2 格水。"],
	"bore_lance":["望远水矛","稳压射击变成加粗水矛，额外贯穿两体。"],
	"bore_split":["分流鱼尾","第 4 发贯穿两体时，从末个目标向两侧再射出水柱。"],
	"bore_q":["回身穿井","Q 到达终点时向来路射出能贯穿四体的回马水矛。"],
	"bore_e":["卷扬水索","E 将命中点附近敌人拉向准星中心，方便纵列贯穿。"],
	"bore_master":["长虹总管","主水柱三穿全伤；X 长虹水束变粗，伤害提高四分之一。"],
	"bore_redline":["双闸并流","X 同时从左右两个副喷口向准星发出贯穿水柱。"],
	"ember_core":["焰炬喷头","主喷头三选一。射出近身火扇并持续灼烧。开镜收窄火扇、延长射程。"],
	"ember_gel":["沥青火绒","同一目标每受三次火扇直击，炸出一圈冲击火。"],
	"ember_wick":["飞火引线","击倒燃烧目标时，火星跳向周围最多三体，传递灼烧。"],
	"ember_jet":["束焰咽喉","稳压射击喷出细长白焰，沿途敌人承受两倍火扇直击。"],
	"ember_return":["冷凝回收器","燃烧目标倒下时，冷凝回收 2 格水。"],
	"ember_q":["火犁水遁","Q 突进时沿路径点燃两侧敌人，每体只受一次直击。"],
	"ember_e":["负压燃烧室","E 先把命中区的敌人吸到一起，然后将它们全部点燃。"],
	"ember_master":["熔炉泄洪","X 变为连续巨型火扇。腰射清场，开镜把火焰束成远程喷流。"],
	"ember_redline":["冠火接力","X 命中时每半秒飞出两支引火流，追烧火扇外的敌人。"],
	"frost_core":["霜针喷头","主喷头三选一。每三针冻住一体，再命中击碎冰壳。首领冻结较短。"],
	"frost_splinter":["碎冰榴","击碎冰壳时，飞散的冰棱伤害四米内敌人。"],
	"frost_hail":["三线冰排","每第三次扣扳机，在主针两侧各射一根冰针。"],
	"frost_prism":["冰晶折镜","稳压霜针击中时再折向附近一体，附加一层寒意。"],
	"frost_return":["融冰水箱","击碎冰壳，立刻融回 4 格水。"],
	"frost_q":["冰轮换位","Q 在起点和终点各发出一圈冰刺，给周围敌人积寒。"],
	"frost_e":["骤冷凝弹","E 直接冻住命中范围内所有敌人，下一发可立即碎冰。"],
	"frost_master":["极夜排枪","X 变成三列扫动的冰棱，连续命中可反复冻结、碎冰。"],
	"frost_redline":["雪崩晶种","冰爆给附近敌人积寒；接连打碎冰壳能把整群冻住。"],
	"ram_core":["冲泵扇阀","Q 后的四秒内，三次射击各额外喷出两股近身侧流。"],
	"ram_piston":["近压活塞","六米半内命中，Q 冷却缩短 0.35 秒，每发结算一次。"],
	"ram_tank":["撞针副匣","Q 立即中断换匣、补回 6 格水，保持冲锋火力。"],
	"ram_breach":["冲堤泄压口","Q 终点爆开一圈冲击水，将身边敌人推出去。"],
	"ram_backwash":["逆向喷口","Q 起步时向身后射出三股水流，反打尾随的敌人。"],
	"ram_reserve":["断水旁路","打空水匣立刻重置 Q，此旁路每 8 秒可用一次。"],
	"ram_cross":["横移枪架","开镜时用 Q，横移中直接蓄满镜压，落位后可接稳压射击。"],
	"ram_master":["破堤冲头","Q 撞伤途经的每个敌人，冲泵扇射由三股增加到五股。"],
	"ram_redline":["连冲飞轮","X 期间 Q 只需两秒冷却；每次突进都会撞出冲击环。"],
	"foam_core":["凝网电极","E 凝住并标记目标。射中标记，电弧跳向附近另一体。"],
	"foam_seed":["转印电极","被电弧击中的敌人也获得凝网标记。"],
	"foam_cool":["冷凝回阀","击中标记让 E 冷却缩短半秒，每次射击结算一次。"],
	"foam_hook":["首发探针","每次换匣后，首发直接给命中敌人打上凝网标记。"],
	"foam_fork":["分叉触点","电弧终点再次放电，向周围喷出一圈小型电爆。"],
	"foam_dash":["拖网水遁","Q 终点四米内的敌人被标记，可直接触发跳电。"],
	"foam_live":["带电管壁","X 扫过的目标自动打上标记，标记不再依赖 E。"],
	"foam_master":["满渠联电","单次传导最多连接三名邻敌；X 打中标记也能跳电。"],
	"foam_redline":["远端试电","每第六发枪响从一个已标记目标主动放电，允许向空处射击。"],
	"optic_core":["潜望稳压镜","开镜稳压时间缩短至 0.55 秒；满压射击额外发出一束远程校准弹。"],
	"optic_breath":["随动肩托","开镜移动恢复到腰射速度，松镜后短时间保留稳压。"],
	"optic_chamber":["定点回收","满压射击命中返还 1 格水。"],
	"optic_echo":["延迟快门","满压校准弹命中后，0.22 秒后朝原瞄点打出第二束。"],
	"optic_drill":["透视测距仪","校准弹贯穿最多四体，同时照亮贯穿路径。"],
	"optic_q":["陀螺托架","Q 停稳时立即蓄满镜压，开镜即可接一发满压射击。"],
	"optic_e":["荧光示踪","E 给受击目标留下弱点。四秒内开镜直接命中追加伤害。"],
	"optic_master":["猎标天线","X 每半秒从枪口自动向准星附近敌人发出追击校准弹。"],
	"optic_redline":["长曝双像","X 自动追击时分成两束，分别寻找两名准星附近的敌人。"]
}
# Each nozzle has an interaction with each auxiliary tree. The two named
# components are the actual prerequisites, also shown in the ledger.
const JOINT := {
	"bore_ram":["水锤歧管","冲泵喷出的每股侧流也能贯穿三体。","bore_return","ram_piston"],
	"bore_foam":["带电弹道","贯流主水柱穿中两体时，给这条弹道上的敌人全部挂网。","bore_pulse","foam_seed"],
	"bore_optic":["复式测距","满压射击在准星两侧再打出两道平行穿刺水线。","bore_lance","optic_chamber"],
	"ember_ram":["双翼尾焰","冲泵扇射的两翼改为火扇，能点燃左右两侧的敌人。","ember_gel","ram_tank"],
	"ember_foam":["电弧火种","每一跳电弧都点燃目标，将灼烧送到火枪射程以外。","ember_wick","foam_seed"],
	"ember_optic":["远距点火","稳压校准弹同时点燃目标，让火炬可以隔场传火。","ember_jet","optic_chamber"],
	"frost_ram":["破冰车头","Q 突进碰到冻结目标会立即碎冰，并撞伤周围敌人。","frost_splinter","ram_piston"],
	"frost_foam":["低温电桥","每一跳电弧都带一层寒意，三跳可冻住敌人。","frost_hail","foam_seed"],
	"frost_optic":["双晶反射","聚焦折镜多折射一体；两次折射都能碎冰。","frost_prism","optic_chamber"]
}
const SERVICE := {
	"tank":["扩容水匣","水匣容量增加 4 格，立即补入 4 格。",3],
	"filter":["快拆接头","换匣速度提高 13%。",3],
	"speed":["防滑胶底","步行和开镜移动速度提高 10%。",2],
	"vital":["加衬雨衣","生命上限增加 24，立即回复 36 点生命。",2],
	"magnet":["虹吸软管","经验拾取半径增加 1.8 米，每滴经验提高 10%。",2],
	"supply_med":["井下急救包","立即回复 55% 最大生命，获得一层抵伤护盾。",0],
	"supply_charge":["备用蓄压瓶","立即补充 40 点大招压力并装满水匣。",0],
	"supply_flush":["应急旁通阀","立即重置 Q 和 E 的冷却，并回复 20 点生命。",0]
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
