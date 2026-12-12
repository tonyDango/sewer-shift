extends RefCounted

const Branches=preload("res://mod_tree.gd")
const FIELD_MODS := {"MQ":"M0","RE":"R0","HE":"H0","OX":"O0","DX":"D0"}
const MASTERY := ["RZ","MZ","HZ","GZ","OZ","DZ","VZ"]
const DATA := {
	"RZ":["爆裂首发","趁水箱用掉一半、还有水时换水。换好后立刻打中的第一枪会在敌人身边爆开，升阶会溅到更远的敌人。",""],
	"MZ":["滑步牵引","完美闪避会卷回身边的经验，并让 E 更快恢复。升阶会拉到更远的经验。",""],
	"HZ":["反冲护甲","护盾挡下攻击时射出一圈水弹。升阶后能打到更多、更远的追兵。",""],
	"GZ":["回收鱼雷","每收够一批经验，背包就会向附近敌人发射追踪水弹。每升一阶，多追一个目标。",""],
	"VZ":["逆潮千叠","完美闪避的水锤会震出冰片，向附近不同敌人射出。每次升阶多追击一个目标。",""],
	"OZ":["瞄点回收","等准星收紧再打中敌人，会吸来它周围的经验，并给 X 充能。升阶扩大吸取范围。",""],
	"DZ":["跨接浮标","浮标每打两枪，水流就会弹向旁边的敌人。每升一阶，多弹一个目标。",""],
	"MQ":["冲锋绞盘","Q 冲得更远，把路边经验拉过来。再按一次可改方向，撞退追兵并补水。","Q"],
	"RE":["霰射回装","E 改为朝准星打出一排水弹。打到的敌人越多，补回的水越多。一排打中三个，还能更快再用 Q。","E"],
	"HE":["急救护板","释放 E 时，从身边震开敌人，并架起一块临时护板替你挡伤。适合被围住时用。","E"],
	"OX":["校准光泵","X 持续喷出穿透水刀，开镜追住弱点会大幅增伤。可与其他 X 改装同时发动。","X"],
	"DX":["双机护航","按一次 X，两个小浮标跟着你移动，轮流射击。开镜时优先打你瞄着的敌人。可与其他 X 改装同时发动。","X"],
	"PQ": ["寄生脱壳","Q 留下毒胶，落地时放出一团会追赶敌人、传染邻近目标的活孢子。", "Q"],
	"PE": ["寄生传递","释放会寻找宿主的毒囊。它在敌群间游走，把毒传给身边的追兵。", "E"],
	"PX": ["游疫母囊","母囊追着敌群游动，在宿主间传毒，并沿途滴落实体毒胶。", "X"],
	"LQ": ["闪络","Q 瞬间闪过更远的距离，落地时向最近的敌人放电。", "Q"],
	"LE": ["电索收网","电索钩住准星中的敌人，也缠住附近同伴，把它们拖到枪口前。", "E"],
	"LX": ["带电之躯","化为移动电源，持续与多个敌人通电。开镜可以指定电网起点。", "X"],
	"FQ": ["反冲尾焰","向前突进后朝身后喷火。冲过怪群再掉头，让两段尾焰交叉。", "Q"],
	"FE": ["炉膛回火","朝前喷出热浪，引爆已着火的目标。附近敌人会被飞火点燃。", "E"],
	"FX": ["双轮回火","两束火焰在身体两侧旋转。穿行敌阵可把燃烧带到下一群敌人。", "X"],
	"IQ": ["冰刀滑步","Q 变成长距离滑行。撞上敌人会使它冻结，落地时向周围射出碎冰。", "Q"],
	"IE": ["冰棺裂解","冻结前方多个敌人，已经结冰的目标会直接碎裂。", "E"],
	"IX": ["碎星冰冕","冰棱围身旋转，反复冻结身边的敌人，再同时击碎冰壳。", "X"],
	"WQ": ["踏浪","冲锋裹走沿途经验，落地时卷出一股会折返回身的水浪。", "Q"],
	"WE": ["返潮刃","从枪口推出一道水刃，沿准星切开敌群，再朝你现在的位置返回。", "E"],
	"WX": ["逆行潮头","推出一道能穿过敌群的巨浪。改变站位，让返潮从另一面再撞一次。", "X"],
	"P0": ["沉泥喷头", "毒弹落地变成一摊绿胶。敌人踩进去会中毒，离开后还会掉血。", "出发"],
	"PA": ["宽口排浆", "毒胶铺得更宽。往路口发射，就能让更多追兵踩进去。", "P0"],
	"PB": ["黏胶内胆", "踩进毒胶的敌人会减速，刚走出毒胶时也跑不快。", "P0"],
	"PA2": ["旁路分槽", "按 Q 冲出去时，在起步的地方留下一摊毒胶。", "PA"],
	"PB2": ["沉积计量", "敌人在毒胶里待得越久，中毒伤害越高。", "PB"],
	"PK": ["溢流堰","X 的母囊滴下更大、更持久的毒胶。", "见第 5 页"],
	"L0": ["跨渠电极", "每命中三枪，电流就会跳向附近敌人，打断普通敌人的动作。目标落单时会再挨一次电击。", "出发"],
	"LA": ["长臂触头", "闪电能跳得更远，更容易电到散开的敌人。", "L0"],
	"LB": ["回击线圈", "只剩一个敌人时，闪电打在它身上的第二下更重。", "L0"],
	"LA2": ["接地栓","普通电弧断链时能借角色的装备中继，寻找下一名敌人。", "LA"],
	"LB2": ["蓄电肩架", "开镜等准星收紧再命中，一枪能攒两格电。", "LB"],
	"LK": ["分区供电", "X 的闪电能多跳一个敌人。只打到一个时会再电它一下。", "见第 5 页"],
	"F0": ["热洗扇", "近处的敌人会一起着火。持续喷同一个敌人，火会越烧越旺。开镜可以喷得更远。", "出发"],
	"FA": ["阔口洗头", "不开镜时能同时烧到更多敌人，但得靠近一点。", "F0"],
	"FB": ["窄焰芯", "开镜时火焰更集中，烧得更远，打远处的敌人也更疼。", "F0"],
	"FA2": ["排汽卸压", "按 Q 起步时，身边烧得最旺的敌人会爆炸，随后火势减弱。", "FA"],
	"FB2": ["保温回路", "水箱用掉一半后主动换水，可以让附近敌人身上的火多烧一会儿。", "FB"],
	"FK": ["逆洗余温", "X 扫过的敌人还会继续燃烧。", "见第 5 页"],
	"I0": ["冻铆针", "冰针让敌人逐渐变慢。连续打中三针会冻住，再补一枪就能打碎冰壳。", "出发"],
	"IA": ["脆裂铆帽", "打碎一个敌人的冰壳时，飞出的碎冰也会伤到附近的敌人。", "I0"],
	"IB": ["缓释冷媒", "普通敌人会冻得更久，方便你换水或绕到侧面。", "I0"],
	"IA2": ["直列排屑", "等准星收紧再打碎冰壳，冰片还会打中目标身后的敌人。", "IA"],
	"IB2": ["封口闸", "E 会给落点附近的敌人再叠一层寒气，更容易冻住它们。", "IB"],
	"IK": ["双面冷排", "X 可以直接击碎冻住的敌人。装了飞溅碎冰的部件后，碎冰还能打得更远。", "见第 5 页"],
	"W0": ["贯流喷头", "换上高压喷头。水柱能穿过前排，把后面的小怪推开。把追兵引成一排再开枪。", "出发"],
	"WA": ["硬质水芯", "水柱穿过第一个敌人后仍有力气，还能打到第三个。", "W0"],
	"WB": ["增压叶轮", "水枪连射更快，单发威力略低，水也会用得更快。", "W0"],
	"WA2": ["回线标尺", "等准星收紧再开枪，一发打穿两个敌人时，后面那个会多挨一下。", "WA"],
	"WB2": ["分流叉管", "每开四枪，就有两股水流朝斜前方分开，打到两侧的敌人。", "WB"],
	"WK": ["贯井总管","巨浪的攻击范围扩大，打到的第一个敌人还会多挨一次冲击。", "见第 5 页"],
	"R0": ["快拆锁", "换水明显变快。水箱用掉一半后，趁还有水时按 R，可强化下一次 E。", "任一喷头"],
	"RA": ["副水胆", "水箱装得更多，拿到这个部件时也会立刻补一点水。", "R0"],
	"RB": ["首发蓄水", "水箱用掉一半后，趁还有水时按 R。换好后尽快开枪，第一枪更重。", "R0"],
	"RK": ["回转棘爪", "趁水量剩一半以内、还没打空时按 R，换好后的第一枪命中会让 E 更快恢复。", "RA、RB"],
	"M0": ["防滑胶底", "跑得更快，开镜和换水时也能更快挪开。", "任一喷头"],
	"MA": ["随动肩托", "开镜走路时能更快横移，更容易边瞄边躲。", "M0"],
	"MB": ["侧冲垫圈", "Q 能冲得更远，适合穿过怪群捡经验。", "M0"],
	"MK": ["切角阀", "用 Q 冲出去后，马上开枪打落点附近的敌人，会多打一下。", "MA、MB"],
	"H0": ["加衬工装","提高生命上限。缺失的生命要通过补给或应急治疗恢复。", "任一喷头"],
	"HA": ["隔舱垫", "得到一面会恢复的护盾。它替你挡一次伤害，重击仍可能打掉血。", "H0"],
	"HB": ["应急束带", "掉血后及时手动换水，可以额外回血。要趁水量剩一半以内、还有水时换。", "H0"],
	"HK": ["检修封条", "护盾恢复时，如果你的血量不到一半，还会顺便回血。", "HA、HB"],
	"G0": ["软管卷盘","经验从更远处飞来。累计回收大量经验才会收到一份小型医疗补给。", "任一喷头"],
	"GA": ["随流回收", "持续捡经验能给水枪补水。每箱能这样补回的水有限。", "G0"],
	"GB": ["折返取样", "第二段 Q 时，把沿途更大范围的经验一并卷回来。", "G0"],
	"GK": ["巡检换步", "连续捡到足够的经验，就能短暂加速，冲向下一堆经验。", "GA、GB"],
	"O0": ["潜望测距镜", "瞄准蓄满后打得更重。水量剩一半以内时主动换水，再开镜就能立刻打出蓄力一枪。", "任一喷头"],
	"OA": ["铆钉准星", "等准星收紧后打弱点，这一枪的伤害会显著提高。", "O0"],
	"OB": ["稳压肩带", "短暂松开瞄准再开镜，可以接着蓄力。开火、换水或用 Q 会打断。", "O0"],
	"OK": ["回波校尺", "等准星收紧再打中弱点，原来的弹道会紧跟着补一发水柱。", "OA、OB"],
	"D0": ["巡检浮标", "按 E 会留下一个浮标，自动向附近的敌人开火。", "任一喷头"],
	"DA": ["随镜调头", "开镜瞄准一个敌人，浮标会优先打它，还能射得更远。", "D0"],
	"DB": ["止逆滤芯", "站在自己的浮标旁开始换水，速度会更快。", "D0"],
	"DK": ["检修标线", "浮标会给反复打中的敌人做标记。你再开枪打它，就能引爆标记。", "DA、DB"],
	"JP": ["取样管", "第二段 Q经过自己的毒胶时，让途中一摊毒胶爆开，伤到里面的敌人。", "PB＋GB"],
	"JL": ["换相触点", "趁水箱用掉一半、还有水时按 R。换好后的第一枪命中，多攒一格电。", "LB＋RB"],
	"JF": ["耐热围裙", "护盾被打破时，身边的敌人会一起着火。", "FA＋HA"],
	"JI": ["折光校镜", "等准星收紧再击碎冰壳，一块冰片会弹向附近的另一个敌人。", "IA＋OA"],
	"JW": ["并流浮尺", "让贯穿两人的水柱经过自己的浮标，最后一个敌人会多挨一下。", "WA＋DA"],
	"V0":["掠影踏板","完美闪避时，残影会炸出水锤，震伤并打断身边的追兵。",""],
	"VA":["偷换水匣","完美闪避补回四格水，下次开镜立即蓄满。","V0"],
	"VB":["逆步钩索","完美闪避后，残影会把附近的普通敌人拉回爆心，同时吸回经验。","V0"],
	"VK":["潮刃返身","完美闪避会向两侧发出折返的交叉水浪，穿过追兵后回到身边。","VA、VB"],
	"supply_med": ["急救", "立即回复一大截生命。", ""],
	"supply_service": ["整备", "立刻补满水箱，并给 X 充一点能量。", ""],
	"supply_cool": ["冷却液", "让 Q 和 E 更快恢复。", ""],
}
const PARAMS := {
	"P0": {"radius":2.2,"life":3,"tick":9,"max_pools":4},
	"PA": {"extra":0.6},
	"PB": {"linger":0.4,"slow_pct":20},
	"PB2": {"bonus":4,"dwell":1,"grace":0.5},
	"PA2": {"radius":1.6,"life":2},
	"PK": {"radius":3.8,"extend":1.0},
	"L0": {"range":4.5,"first":9,"second":6,"isolated":6},
	"LA": {"range":6.5},
	"LB": {"isolated":12},
	"LA2": {"relay":5},
	"LB2": {"extra":1},
	"LK": {"third":24,"isolated":18},
	"F0": {"layers":3,"burn":2,"life":2,"limit":3},
	"FA": {"reach":7,"spread":56,"limit":4},
	"FB": {"reach":15,"spread":12,"threshold":8,"bonus_pct":20},
	"FA2": {"radius":6,"damage":16,"limit":3},
	"FB2": {"reach":12,"limit":3,"life":3},
	"FK": {"layers":1},
	"I0": {"shell":1.2,"king_stop":0.2,"king_immunity":2.5,"shatter":16},
	"IA": {"radius":2.6,"damage":10,"limit":3},
	"IB": {"shell":1.6},
	"IA2": {"reach":6,"damage":12,"limit":2},
	"IB2": {"limit":2},
	"IK": {"damage":28,"radius":3.4},
	"W0": {"second":0.7},
	"WA": {"second":0.9,"third":0.55},
	"WB": {"speed_pct":28,"damage_cost_pct":8},
	"WA2": {"damage":8},
	"WB2": {"every":4,"angle":12,"reach":9,"damage":5},
	"WK": {"width":1.4,"limit":6,"first_bonus":18},
	"R0": {"speed_pct":20},
	"RA": {"extra":4},
	"RB": {"bonus_pct":30,"window":3},
	"RK": {"reduce":1.5,"cooldown":6,"window":2},
	"M0": {"speed_pct":12},
	"MA": {"ads_pct":78},
	"MB": {"extra":1},
	"MK": {"window":2,"range":8,"damage":14},
	"H0": {"life":24},
	"HA": {"shield":20,"cooldown":45},
	"HB": {"window":5,"heal":8,"cooldown":12},
	"HK": {"threshold_pct":50,"heal":10},
	"G0": {"radius":5.2},
	"GA": {"xp":12},
	"GB": {"radius":1.6},
	"GK": {"xp":10,"speed_pct":15,"duration":2,"cooldown":5},
	"O0": {"focus":0.65},
	"OA": {"weak":1.25},
	"OB": {"memory":0.45},
	"OK": {"delay":0.22,"damage":18},
	"D0": {"life":6,"radius":7,"damage":6},
	"DA": {"range":10},
	"DB": {"radius":3,"speed_pct":15},
	"DK": {"every":3,"mark":2,"damage":12},
	"JP": {"radius":2,"limit":4,"damage":12},
	"JL": {"extra":1},
	"JF": {"radius":5,"limit":3,"layers":2,"cooldown":12},
	"JI": {"range":5,"damage":16},
	"JW": {"radius":1,"damage":8,"cooldown":1},
	"supply_med": {"hp":35},
	"supply_service": {"pressure":12},
	"supply_cool": {"seconds":3},
}
const SHOTS:={"P":[4,.52,38,18],"L":[1,.31,19,24],"F":[2,.29,18,8],"I":[1,.38,24,28],"W":[1,.31,18,30]}
const BASE_INTERVAL:=.40
const NOZZLES := ["P","L","F","I","W"]
const ROUTES := ["P","L","F","I","W","R","M","H","G","O","D","V"]
const UNIVERSAL := ["R","M","H","G","O","D","V"]
const NAMES := {"P":"绿泥抛投","L":"跨渠电极","F":"热洗扇","I":"冻铆针","W":"贯流水枪","R":"换匣","M":"机动","H":"护具","G":"拾取","O":"瞄具","D":"维修浮标","V":"掠影","service":"补给"}
const PAIRS := {"JP":["PB","GB"],"JL":["LB","RB"],"JF":["FA","HA"],"JI":["IA","OA"],"JW":["WA","DA"]}
const SUPPLY := ["supply_med","supply_service","supply_cool"]
var rerolls := 2

static func route(id: String) -> String:
	return "service" if id in SUPPLY else (id.right(1) if id in PAIRS else id.left(1))

static func primary(s: Dictionary) -> String:
	return nozzle(s)

static func nozzle(s: Dictionary) -> String:
	for r in NOZZLES:
		if s.has(r+"0"): return r
	return ""

static func description(id: String) -> String:
	return str(Branches.nodes[id].desc) if id in Branches.nodes else str(DATA[id][1])

static func title(id: String) -> String:
	return str(Branches.nodes[id].name) if id in Branches.nodes else str(DATA.get(id,[id])[0])

static func points(r: String,s: Dictionary) -> int:
	var n := 0
	for id in s:
		if str(id).begins_with(r): n+=int(s[id])
	return n

const MUTATION_COST:=5
static func mutation_points(s:Dictionary,school:String) -> int:
	var n:=0
	for id:String in s:
		if route(id)==school and id!=school+"X": n+=int(s[id])
	return n

static func mutation_text(s:Dictionary,school:String) -> String:
	var chosen:=element_x(s)
	if chosen!="": return "X 已异变　"+title(chosen+"X")
	if school not in NOZZLES: return "X 异变　0 / 5　·　选择元素改装"
	return "X 异变 · %s  %d / %d　·　%s" % [NAMES[school],mini(MUTATION_COST,mutation_points(s,school)),MUTATION_COST,title(school+"X")]

static func is_mutation(id: String) -> bool:
	return id in FIELD_MODS or (id.length()==2 and id.left(1) in NOZZLES and id.right(1) in ["Q","E","X"])

static func mutation(s: Dictionary,slot: String) -> String:
	for route_id: String in ROUTES:
		if s.has(route_id+slot): return route_id
	return ""

static func element_x(s:Dictionary) -> String:
	var r:=nozzle(s)
	return r if r!="" and s.has(r+"X") else ""

static func needs(id: String) -> Array:
	if id in Branches.nodes: return Branches.nodes[id].parents
	if id in MASTERY: return [route(id)+"K"]
	if id in FIELD_MODS: return [FIELD_MODS[id]]
	if is_mutation(id):
		var element:=route(id)
		match id.right(1):
			"Q": return [element+"A",element+":c",element+":e","M0"]
			"E": return [element+"B",element+":d",element+":f","R0"]
		return []
	if id in PAIRS: return PAIRS[id]
	if id in SUPPLY or id.ends_with("0"): return []
	var r := route(id)
	match id.substr(1):
		"A","B": return [r+"0"]
		"A2","B2": return [id.left(2)]
		"K": return [] if r in NOZZLES else [r+"A",r+"B"]
	return []

static func legal(id: String,s: Dictionary,lv: int) -> bool:
	if id in SUPPLY: return true
	if id not in DATA and id not in Branches.nodes: return false
	if id in Branches.nodes:
		if s.has(id) or (route(id) in NOZZLES and route(id)!=nozzle(s)): return false
		for parent:String in Branches.nodes[id].parents:
			if s.has(parent): return true
		return false
	if id in MASTERY: return lv>=10 and s.has(route(id)+"K") and int(s.get(id,0))<3
	if s.has(id): return false
	var r := route(id)
	var gun:=nozzle(s)
	if id==r+"0" and r in NOZZLES:
		return gun.is_empty()
	if is_mutation(id):
		var slot:=id.right(1)
		if id in FIELD_MODS:
			return s.has(FIELD_MODS[id]) and lv>=(5 if slot=="X" else 3)
		return slot!="X" and r==gun and lv>=3 and needs(id).any(func(parent): return s.has(parent))
	if r in NOZZLES and r!=gun: return false
	for req in needs(id):
		if not s.has(req): return false
	if id.ends_with("0"): return r in UNIVERSAL
	if id.ends_with("K"):
		if r in NOZZLES: return lv>=10 and points(r,s)>=4 and (s.has(r+"A2") or s.has(r+"B2") or s.keys().any(func(k): return k in Branches.nodes and route(k)==r and Branches.nodes[k].layer>=3))
		return lv>=8
	return true

static func layer(id:String) -> int:
	if id in Branches.nodes: return Branches.nodes[id].layer
	if id in MASTERY or id.ends_with("K") or id.begins_with("boss_"): return 4
	if id.ends_with("2") or id in PAIRS or is_mutation(id): return 3
	if id.ends_with("A") or id.ends_with("B"): return 2
	return 1

static func card(id: String,s: Dictionary) -> Dictionary:
	var r := route(id)
	var req := (" 或 ".join(needs(id).map(func(k): return title(k))) if id in Branches.nodes else " ＋ ".join(needs(id).map(func(k): return title(k))))
	if id.ends_with("K"):
		req = ("10 级，装四件本流派部件，含一件进阶部件" if r in NOZZLES else "Lv8 · "+req)
	if is_mutation(id) and id not in FIELD_MODS:
		req = "获得五次同系改装，自动异变" if id.ends_with("X") else "任选一件　"+"、".join(needs(id).map(func(k): return title(k)))
	if r in NOZZLES and element_x(s)=="": req=(req+"　" if req!="" else "")+mutation_text(s,r)
	var tier := ("第 %d 层"%Branches.nodes[id].layer) if id in Branches.nodes else "深度改装" if id in MASTERY else (id.right(1)+" 改造") if is_mutation(id) else "更换喷头" if id.ends_with("0") and r in NOZZLES else "联动" if id in PAIRS else ("补给" if id in SUPPLY else ("终式" if id.ends_with("K") else "部件"))
	return {"id":id,"title":(id.right(1)+" · "+title(id)) if is_mutation(id) else title(id),"desc":description(id),"params":PARAMS.get(id,{}),"tag":tier,"tier":tier,"route_id":r,"route":NAMES[r],"rank":int(s.get(id,0)),"max_rank":3 if id in MASTERY else 1,"requires":req,"is_owned":s.has(id),"available":legal(id,s,99)}

static func catalog(s: Dictionary,level: int=99) -> Array:
	var a := []
	for id in DATA.keys()+Branches.nodes.keys():
		if id not in SUPPLY:
			var entry:=card(id,s)
			entry.available=legal(id,s,level)
			a.append(entry)
	return a

static func routes(s: Dictionary) -> Array:
	var a := []
	for r in ROUTES:
		a.append({"id":r,"name":NAMES[r],"summary":description(r+"0"),"points":points(r,s),"cap":DATA.keys().filter(func(id): return route(id)==r).size()+Branches.KEYS.size()})
	return a

static func children(id:String) -> Array:
	var found:Array=[]
	for next:String in Branches.nodes:
		if id in Branches.nodes[next].parents: found.append(next)
	for next:String in DATA:
		if id in needs(next): found.append(next)
	return found

static func draw_score(id:String,stacks:Dictionary,phase:int,health:float) -> float:
	if id in Branches.nodes: return Branches.score(id,stacks,phase,health)
	if id in SUPPLY:
		return Branches.value(7. if id=="supply_med" and health<.5 else 2.,0.,1.,0.,1.,1.,phase)
	var route_id:=route(id)
	var synergy:=2. if stacks.has(route_id+"0") else 0.
	for parent:String in needs(id):
		if stacks.has(parent): synergy+=.7
	var cue:String={"P":"pick","F":"close","L":"far","I":"scope","W":"far","R":"reload","M":"q","H":"hurt","G":"pick","O":"scope","D":"e"}.get(route_id,"q")
	if id in PAIRS: cue={"JP":"turn","JL":"reload","JF":"hurt","JI":"scope","JW":"far"}[id]
	var profile:Array=Branches.EVENTS[cue]
	if id.ends_with("0"): return Branches.value(5.,synergy,4.,1.,1.,.5,phase)
	if id in PAIRS or id in MASTERY or id.ends_with("K"):
		return Branches.value(6.,synergy,4.,profile[1],profile[2]+1.,profile[3],phase)
	return Branches.value(5.,synergy,3.,profile[1],profile[2],profile[3],phase)

static func useful_supply(id:String,health:float,state:Dictionary) -> bool:
	match id:
		"supply_med": return health<.60
		"supply_service":
			var reload_left:float=state.get("reload_left",-1.)
			var missing:float=state.get("missing_water",0.)
			var worth_refilling:=missing>=ceilf(float(state.get("capacity",24))*.25) and (reload_left<0. or reload_left>=.40)
			return worth_refilling or state.get("pressure_room",0.)>=PARAMS.supply_service.pressure
		"supply_cool":
			return minf(state.get("q",0.),PARAMS.supply_cool.seconds)+minf(state.get("e",0.),PARAMS.supply_cool.seconds)>=2.
	return true

func draw(s:Dictionary,lv:int,rng:RandomNumberGenerator,health:float,previous:Array=[],seconds:float=-1.,state:Dictionary={}) -> Array:
	if not previous.is_empty() and rerolls<=0: return previous.duplicate()
	if not previous.is_empty(): rerolls-=1
	var phase:=2 if seconds>=480. or lv>=13 else (1 if seconds>=240. or lv>=7 else 0)
	var pools:={}
	for id:String in DATA.keys()+Branches.nodes.keys():
		if not legal(id,s,lv) or not useful_supply(id,health,state): continue
		var r:=route(id)
		if not pools.has(r): pools[r]=[]
		pools[r].append(id)
	var hand:=[]
	var keep:String=state.get("keep","")
	if keep!="" and keep in previous and keep in pools.get(route(keep),[]):
		hand.append(keep)
		pools.erase(route(keep))
	var ranks:={}
	for id:String in s:
		var r:=route(id)
		ranks[r]=int(ranks.get(r,0))+int(s[id])
	while hand.size()<3 and not pools.is_empty():
		var routes_left:=pools.keys()
		if hand.size()==2 and nozzle(s)=="" and hand.all(func(k): return route(k) in NOZZLES):
			var neutral:=routes_left.filter(func(k): return k not in NOZZLES)
			if not neutral.is_empty(): routes_left=neutral
		var weights:=PackedFloat32Array()
		for r:String in routes_left:
			var w:=1.+.55*minf(7.,float(ranks.get(r,0)))
			if r in NOZZLES and nozzle(s)=="": w=1.35
			if r=="service": w=1.50 if health<.40 else .58
			if not previous.is_empty() and pools[r].all(func(k): return k in previous): w*=.15
			weights.append(w)
		var selected:String=routes_left[rng.rand_weighted(weights)]
		var items:Array=pools[selected]
		var fresh:=items.filter(func(id): return id not in previous)
		if not fresh.is_empty(): items=fresh
		weights.clear()
		for id:String in items:
			weights.append(exp(clampf((draw_score(id,s,phase,health)-10.)/5.,-2.,3.)))
		hand.append(items[rng.rand_weighted(weights)])
		pools.erase(selected)
	return hand
