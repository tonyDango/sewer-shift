extends RefCounted

const DATA := {
	"P0": ["沉泥喷头", "毒池半径 {radius} m，持续 {life} 秒，每 0.5 秒 {tick} 点。最多 {max_pools} 池，同人同一跳只吃最高池伤。", "出发"],
	"PA": ["宽口排浆", "池半径 +{extra} m。哪怕直接打地也扩大截流宽度。", "P0"],
	"PB": ["黏胶内胆", "池内移动速度 −{slow_pct}%，出池后保留 {linger} 秒；冠冕污王按首领慢速上限处理。", "P0"],
	"PA2": ["旁路分槽", "Q 第一次移动结束时，在出发点造一处半径 {radius} m、持续 {life} 秒的小池，沿用基础池伤和共享上限。", "PA"],
	"PB2": ["沉积计量", "连续站池满 {dwell} 秒，随后每跳额外 +{bonus}；离池连续 {grace} 秒重置。换池只要脚下仍有毒即可续计。", "PB"],
	"PK": ["溢流堰", "X 的池半径从 3.0 增至 {radius} m，额外使 E 闸内普通毒池延寿 {extend} 秒。每池每生仅延一次。", "见第 5 页"],
	"L0": ["跨渠电极", "从主目标出发，半径 {range} m 内按距离找未访问敌人，首跳 {first}、次跳 6。若首跳无目标，向原目标释放回击 6。", "出发"],
	"LA": ["长臂触头", "首跳半径从 4.5 增至 {range} m，次跳仍为 4.5 m。适合分散的远程组。", "L0"],
	"LB": ["回击线圈", "孤立时回击由 6 升到 {isolated}。遇群时仍走正常跳电。", "L0"],
	"LA2": ["接地栓", "E 的中心成为 3 秒中继；找不到下一人时可通过它跨过一次空隙。前后两段各 ≤{relay} m、各自有视线，不消耗伤害跳数。", "LA"],
	"LB2": ["蓄电肩架", "满压主射命中额外记 {extra} 格，每发至多触发一次放电，超过 3 格的余量留待下一发。", "LB"],
	"LK": ["分区供电", "X 主目标外每脉冲可再连第 3 个副目标，伤害 {third}。完全孤立时，X 首目标固定追加 {isolated}。", "见第 5 页"],
	"F0": ["热洗扇", "每体直击 12，单次最多三体；热层最多三层，主射刷新两秒。直击受满压加成，燃烧按固定跳伤。", "出发"],
	"FA": ["阔口洗头", "腰射全角增至 {spread}°，上限由 3 体增至 {limit} 体；腰射距离减为 {reach} m。", "F0"],
	"FB": ["窄焰芯", "开镜到 {reach} m，全角收至 {spread}°。距枪口超过 {threshold} m 的主目标直击 +{bonus_pct}%。", "F0"],
	"FA2": ["排汽卸压", "Q 第一次起步时，{radius} m 内可见的 3 层目标各消耗 2 层，造成 {damage} 点卸压伤；最多 3 体。", "FA"],
	"FB2": ["保温回路", "手动有效换匣完成时，{reach} m 内至多 3 个已燃烧可见目标热层剩余时间延至 3 秒，不加层。", "FB"],
	"FK": ["逆洗余温", "每次 X 扫过时额外在受击者身上留 {layers} 层热量，其持续伤害按 X 来源处理；热层总上限仍为 3。", "见第 5 页"],
	"I0": ["冻铆针", "寒壳结束或碎裂后，普通目标 1.2 秒、污王 {king_immunity} 秒内不可再积寒。污王保留 1.2 秒可碎窗，硬停仅 0.20 秒。", "出发"],
	"IA": ["脆裂铆帽", "碎冰时向周围 {radius} m 可见的其他敌人造成 {damage} 点，最多 {limit} 体。副伤不积寒。", "I0"],
	"IB": ["缓释冷媒", "普通怪的寒壳与可碎窗延至 {shell} 秒；首领仍用 1.2 秒可碎窗。", "I0"],
	"IA2": ["直列排屑", "满压碎冰时，从被碎目标向后 {reach} m 发一条碎冰线，最多 {limit} 体各 {damage} 点，不回头击中原目标。", "IA"],
	"IB2": ["封口闸", "E 置闸时，对圈内离中心最近的 {limit} 体各加 1 层寒意；遵守积寒保护，不会引发碎冰。", "IB"],
	"IK": ["双面冷排", "X 每脉冲命中已结壳者，消费寒壳额外造成 {damage} 点；同时把普通怪的碎冰范围扩大到 {radius} m（已装 IA 时）。", "见第 5 页"],
	"W0": ["贯流喷头", "30 m，发射间隔 0.128 秒，每发 1 水，最多贯穿两体。单目标无随机暴击。", "出发"],
	"WA": ["硬质水芯", "第二体倍率 0.70→0.90；前两体均命中时可穿第 3 体，倍率 {third}。", "W0"],
	"WB": ["增压叶轮", "射速 +{speed_pct}%，主射直伤 −{damage_cost_pct}%。换匣占比随射速上升，输出与水耗同时变化。", "W0"],
	"WA2": ["回线标尺", "满压贯穿至少两体时，第 2 体承受 {damage} 点额外校准伤；单发只结一次。", "WA"],
	"WB2": ["分流叉管", "每第 {every} 发射出两股 ±{angle}° 副流，射程 {reach} m，各 {damage} 点。两股与主射同根，同一目标最多受一股副流。", "WB"],
	"WK": ["贯井总管", "X 的射线宽度由 0.9 增至 {width} m，贯穿上限由 4 增至 {limit} 体，第一体额外受 {first_bonus} 点。", "见第 5 页"],
	"R0": ["快拆锁", "换匣速度 +{speed_pct}%。有效换匣时长由 1.48 降为 1.233 秒。", "任一喷头"],
	"RA": ["副水胆", "容量 +4，获得时补 4 格。毒枪一匣可从 6 发增加至 7 发。", "R0"],
	"RB": ["首发蓄水", "手动有效换匣后的第一发直伤 +{bonus_pct}%，{window} 秒失效；空打也消耗。", "R0"],
	"RK": ["回转棘爪", "有效换匣后 {window} 秒内首发命中，使 E 剩余冷却减 {reduce} 秒，全局间隔 {cooldown} 秒。", "RA、RB"],
	"M0": ["防滑胶底", "步行速度 +{speed_pct}%，同样作用于开镜与换匣移动。", "任一喷头"],
	"MA": ["随动肩托", "ADS 移速由基础步速的 62% 改为 {ads_pct}%，全局上限另计。", "M0"],
	"MB": ["侧冲垫圈", "Q 第一次移动长度 +{extra} m；落点受阻则停在最近安全处。", "M0"],
	"MK": ["切角阀", "Q 第一次移动后 {window} 秒内，首发打中落点 {range} m 内敌人追加 {damage} 点，随后失效。", "MA、MB"],
	"H0": ["加衬工装", "最大生命 +24，获得时当前生命 +24，之后不会随升级再补。", "任一喷头"],
	"HA": ["隔舱垫", "获得一枚可吸收 {shield} 伤害的隔舱盾。首次挡伤即耗尽，{cooldown} 秒后重生；溢出伤害扣血。", "H0"],
	"HB": ["应急束带", "实际扣血后，{window} 秒内的首次有效手动换匣回 {heal} HP。冷却 {cooldown} 秒，从治疗生效起算。", "H0"],
	"HK": ["检修封条", "隔舱盾恢复时，若当前 HP 低于上限的 {threshold_pct}%，额外回 {heal} HP。高血时该次治疗放弃。", "HA、HB"],
	"G0": ["软管卷盘", "基础经验吸取半径 +1.4 m，由 3.8 到 {radius} m。", "任一喷头"],
	"GA": ["随流回收", "每累计入袋 {xp} 点原始经验回 1 水，余数结转。每匣最多返还容量的四分之一。", "G0"],
	"GB": ["折返取样", "Q 回锚成功时，让返回路径 {radius} m 内经验进入吸附。只吸当前可达层。", "G0"],
	"GK": ["巡检换步", "一次入袋使自上次触发后累计面值 ≥{xp} 时，移速 +{speed_pct}% 持续 {duration} 秒，冷却 {cooldown} 秒；触发清账，冷却中不累计。", "GA、GB"],
	"O0": ["潜望测距镜", "满压所需连续停火由 0.95 减至 {focus} 秒；入镜即开始计时。", "任一喷头"],
	"OA": ["铆钉准星", "满压直击弱点另乘 {weak}。浮标、侧流、区域与链伤均无该倍率。", "O0"],
	"OB": ["稳压肩带", "松开 ADS 后聚焦进度冻结 {memory} 秒，重新入镜继续；换匣、开火和位移技清零。", "O0"],
	"OK": ["回波校尺", "满压主射命中弱点，{delay} 秒后从原枪口沿原方向追加一次 {damage} 点校准水柱，最多一体；重验遮挡。", "OA、OB"],
	"D0": ["巡检浮标", "E 着地部署 6 秒浮标，最多 1 个。每秒对 {radius} m 内最近的可见敌人喷 6 点，首次在第 1 秒。", "任一喷头"],
	"DA": ["随镜调头", "ADS 时浮标优先射击玩家准星标中的敌人；其有效射程延至 {range} m。", "D0"],
	"DB": ["止逆滤芯", "玩家距浮标 ≤{radius} m 时，换匣速度 +{speed_pct}%；换匣开始时取样，离开后本次仍有效。", "D0"],
	"DK": ["检修标线", "浮标每第 {every} 次有效喷击标记目标 {mark} 秒。下一次玩家主射直击该目标追加 {damage} 点并消耗标记。", "DA、DB"],
	"JP": ["取样管", "成功 Q 回程时，沿回程经过最近的己方普通毒池，立即以 {radius} m 半径对最多 {limit} 体各打 {damage} 点。每次 Q 一次。", "PB＋GB"],
	"JL": ["换相触点", "有效手动换匣后的第一发若命中，额外加 {extra} 电容格，与 LB2 合计每发最多触发一次放电。", "LB＋RB"],
	"JF": ["耐热围裙", "隔舱盾破裂时使 {radius} m 内最多 {limit} 个可见目标各得 {layers} 层热量，冷却 {cooldown} 秒，遵守热层上限。", "FA＋HA"],
	"JI": ["折光校镜", "满压命中可碎寒壳时，向 {range} m 内最近的另一体打 {damage} 点碎屑；不能再结壳或回压。", "IA＋OA"],
	"JW": ["并流浮尺", "水柱从浮标中心 1 m 内穿过时，最后一名被穿目标额外受 {damage} 点，至少命中两体；间隔 1 秒。", "WA＋DA"],
	"supply_med": ["急救", "恢复 {hp} 点生命。", ""],
	"supply_service": ["整备", "补满水匣并恢复 {pressure} 点压力。", ""],
	"supply_cool": ["冷却液", "Q 和 E 的剩余冷却各减 {seconds} 秒。", ""],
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
	"WB": {"speed_pct":18,"damage_cost_pct":8},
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
const SHOTS:={"P":[4,.400,25,18],"L":[1,.160,12,24],"F":[2,.180,12,8],"I":[1,.200,13,28],"W":[1,.128,11,30]}
const NOZZLES := ["P","L","F","I","W"]
const ROUTES := ["P","L","F","I","W","R","M","H","G","O","D"]
const UNIVERSAL := ["R","M","H","G","O","D"]
const NAMES := {"P":"绿泥抛投","L":"跨渠电极","F":"热洗扇","I":"冻铆针","W":"贯流水枪","R":"换匣","M":"机动","H":"护具","G":"拾取","O":"瞄具","D":"维修浮标","service":"补给"}
const PAIRS := {"JP":["PB","GB"],"JL":["LB","RB"],"JF":["FA","HA"],"JI":["IA","OA"],"JW":["WA","DA"]}
const SUPPLY := ["supply_med","supply_service","supply_cool"]
var rerolls := 2
var pinned := []
var pending_joint := ""
var seen_k := false
var last_aid := -3

static func route(id: String) -> String:
	return "service" if id in SUPPLY else (id.right(1) if id in PAIRS else id.left(1))

static func primary(s: Dictionary) -> String:
	return nozzle(s)

static func nozzle(s: Dictionary) -> String:
	for r in NOZZLES:
		if s.has(r+"0"): return r
	return ""

static func description(id: String) -> String:
	return str(DATA[id][1]).format(PARAMS[id])

static func title(id: String) -> String:
	return DATA.get(id,[id])[0]

static func points(r: String,s: Dictionary) -> int:
	var n := 0
	for id in s:
		if str(id).begins_with(r): n+=1
	return n

static func needs(id: String) -> Array:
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
	if s.has(id): return false
	var r := route(id)
	if r in NOZZLES and r!=nozzle(s): return false
	for req in needs(id):
		if not s.has(req): return false
	if id in PAIRS:
		for j in PAIRS:
			if s.has(j): return false
	if id.ends_with("0"):
		return r in UNIVERSAL and UNIVERSAL.filter(func(t): return s.has(t+"0")).size()<3
	if id.ends_with("K"):
		if r in NOZZLES: return lv>=10 and points(r,s)>=4 and (s.has(r+"A2") or s.has(r+"B2"))
		return lv>=8
	return true

static func card(id: String,s: Dictionary) -> Dictionary:
	var r := route(id)
	var req := " ＋ ".join(needs(id).map(func(k): return title(k)))
	if id.ends_with("K"):
		req = ("Lv10 · 三件付费本枪件，含一个上位件" if r in NOZZLES else "Lv8 · "+req)
	var tier := "联动" if id in PAIRS else ("补给" if id in SUPPLY else ("终式" if id.ends_with("K") else "部件"))
	return {"id":id,"title":title(id),"desc":description(id),"params":PARAMS[id],"tag":tier,"tier":tier,"route_id":r,"route":NAMES[r],"rank":int(s.has(id)),"max_rank":1,"requires":req,"is_owned":s.has(id),"available":legal(id,s,99)}

static func catalog(s: Dictionary,level: int=99) -> Array:
	var a := []
	for id in DATA:
		if id not in SUPPLY:
			var entry:=card(id,s)
			entry.available=legal(id,s,level)
			a.append(entry)
	return a

static func routes(s: Dictionary) -> Array:
	var a := []
	for r in ROUTES:
		a.append({"id":r,"name":NAMES[r],"summary":description(r+"0"),"points":points(r,s),"cap":6 if r in NOZZLES else 4})
	return a

func draw(s: Dictionary,lv: int,rng: RandomNumberGenerator,health: float,previous: Array=[]) -> Array:
	var legal_ids := DATA.keys().filter(func(i): return legal(i,s,lv))
	var main := nozzle(s)
	var key := main+"K"
	var hand := []
	if previous.is_empty():
		pinned.clear()
	else:
		if rerolls<=0: return previous
		rerolls-=1
		hand=pinned.duplicate()
	var first := not seen_k and key in legal_ids
	if first:
		hand.append(key)
		pinned.append(key)
		seen_k=true
	if not hand.has(key):
		_pick(hand,legal_ids.filter(func(i): return i.begins_with(main)),legal_ids,previous,s,rng)
	var roots := UNIVERSAL.filter(func(t): return s.has(t+"0"))
	var side := legal_ids.filter(func(i): return route(i) in UNIVERSAL and (route(i) in roots or roots.is_empty() or lv%2==0))
	_pick(hand,side,legal_ids,previous,s,rng)
	var joint := legal_ids.filter(func(i): return i in PAIRS)
	var urgent := health<0.35 and lv>=3 and lv-last_aid>=3
	if urgent:
		last_aid=lv
		pinned.append("supply_med")
		if not joint.is_empty(): pending_joint=joint[0]
		if not hand.has("supply_med") and hand.size()<3: hand.append("supply_med")
	if hand.size()<3 and pending_joint in joint and not urgent:
		if pending_joint not in hand: hand.append(pending_joint)
		pending_joint=""
	if hand.size()<3: _pick(hand,joint,legal_ids,previous,s,rng)
	while hand.size()<3: _pick(hand,legal_ids,legal_ids,previous,s,rng)
	hand.sort()
	return hand

func _pick(hand: Array,pool: Array,all: Array,prior: Array,s: Dictionary,rng: RandomNumberGenerator) -> void:
	if hand.size()>=3: return
	var fresh := pool.filter(func(i): return i not in hand)
	if fresh.is_empty(): fresh=all.filter(func(i): return i not in hand)
	var alt := fresh.filter(func(i): return i not in prior)
	if not alt.is_empty(): fresh=alt
	var weights := PackedFloat32Array()
	for id in fresh:
		weights.append(1.0 if id in SUPPLY else (2.0 if id.ends_with("K") or id in PAIRS else (6.0 if points(route(id),s)>0 else 4.0)))
	hand.append(fresh[rng.rand_weighted(weights)])
