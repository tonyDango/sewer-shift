extends RefCounted

# Each recipe lists a name, trigger, one or two effects, and an optional resource cost.
const RECIPES := {
	"P": [
		["菌丝踏板", "q", "gel"],
		["孢子瞄钉", "scope", "infect"],
		["回收菌床", "pick", "spore"],
		["空胆排污", "empty", "gel"],
		["孢衣脱落", "hurt", "infect"],
		["擦身萌芽", "evade", "spore"],
		["寄生滤芯", "reload", "spore", "lens"],
		["厌氧培养", "close", "rot", "water"],
		["逆走菌毯", "turn", "gel", "siphon"],
		["破囊穿刺", "e", "infect", "harpoon"],
		["腐叶回流", "low", "rot", "pressure"],
		["菌群迁徙", "last", "spore", "stride"],
		["沼泽肺", "x", "hatch"],
		["绿潮反扑", "evade", "rot", "gel"],
		["血清虹吸", "low", "rot", "guard", "water"],
	],
	"L": [
		["跳火触点", "scope", "arc"],
		["边跑边充", "q", "spark"],
		["回收电刷", "pick", "spark"],
		["放空接地", "empty", "coil"],
		["潮气引线", "close", "wet"],
		["电容护套", "hurt", "coil"],
		["负极倒灌", "reload", "arc", "feed"],
		["双端接地", "turn", "wet", "coil"],
		["绝缘破口", "e", "spark", "pierce"],
		["旁路电网", "far", "arc", "water"],
		["余电取样", "last", "coil", "siphon"],
		["悬弧启动", "evade", "arc", "charge"],
		["长夜变电站", "x", "storm"],
		["击穿保险", "low", "arc", "coil", "water"],
		["跳闸反冲", "empty", "coil", "stride"],
	],
	"F": [
		["灼热踏痕", "q", "torch"],
		["聚光引火", "scope", "ember"],
		["干烧喷嘴", "empty", "torch"],
		["焚屑取样", "pick", "ember"],
		["贴身火绒", "close", "ember"],
		["脱身火幕", "evade", "torch"],
		["二次风箱", "reload", "ignite", "water"],
		["返身回火", "turn", "torch", "feed"],
		["炉灰扬尘", "e", "ember", "siphon"],
		["回燃撞针", "last", "ignite", "stride"],
		["窄膛穿焰", "far", "pierce", "ember"],
		["负压引燃", "low", "ignite", "charge"],
		["红莲换气", "x", "fireline"],
		["绝境回火", "low", "ignite", "guard", "water"],
		["走火连营", "evade", "ember", "ignite"],
	],
	"I": [
		["踏霜垫", "q", "frost"],
		["准星结露", "scope", "icicle"],
		["冻屑回收", "pick", "frost"],
		["空胆凝霜", "empty", "mirror"],
		["碎冰护衣", "hurt", "frost"],
		["冰棱擦身", "evade", "icicle"],
		["过冷封套", "reload", "mirror", "guard"],
		["折返碎晶", "turn", "fracture", "stride"],
		["冰芯打孔", "far", "icicle", "pierce"],
		["落霰瓣", "e", "frost", "fracture"],
		["末针反照", "last", "mirror", "water"],
		["低温旁通", "low", "frost", "feed"],
		["雪线反射器", "x", "iceguard"],
		["冰川破面", "evade", "frost", "fracture"],
		["寒域换胆", "empty", "icicle", "mirror"],
	],
	"W": [
		["踏潮桨", "q", "tow"],
		["远压喷孔", "far", "pierce"],
		["回流吸头", "pick", "wet"],
		["空胆水锤", "empty", "hammer"],
		["贴身浪涌", "close", "hammer"],
		["潜望刻线", "scope", "wet"],
		["逆潮船钩", "turn", "tow", "hammer"],
		["双层射管", "reload", "pierce", "water"],
		["吸沙涌流", "e", "tow", "siphon"],
		["尾水翻浪", "last", "bore", "pressure"],
		["侧舷打捞", "evade", "bore", "feed"],
		["背水叶轮", "low", "hammer", "stride"],
		["决口泄洪", "x", "crosswake"],
		["浪尖换舵", "turn", "bore", "pierce", "pressure"],
		["深井爆管", "empty", "hammer", "bore"],
	],
	"R": [
		["空胆副泵", "empty", "charge"],
		["快接阀芯", "q", "feed"],
		["首发引线", "reload", "ember"],
		["弹簧顶杆", "last", "hammer"],
		["射后泄压", "scope", "cool"],
		["随身补瓶", "pick", "feed"],
		["冷缩套管", "empty", "frost", "guard"],
		["末发虹吸", "last", "siphon", "feed"],
		["短行程闸", "reload", "cool", "stride"],
		["干膛保险", "low", "feed", "guard"],
		["借道复压", "turn", "charge", "feed"],
		["换匣反击", "reload", "pierce", "water"],
		["倾仓倒海", "empty", "bore", "charge"],
		["末发熔断", "last", "ignite", "torch", "pressure"],
		["换水飞轮", "reload", "arc", "cool"],
	],
	"M": [
		["疾行水靴", "q", "wet"],
		["侧身取样", "evade", "siphon"],
		["折足短刺", "turn", "pierce"],
		["跑动补液", "pick", "stride"],
		["软底借力", "close", "step"],
		["返身整备", "turn", "feed"],
		["破阵冲头", "q", "hammer", "water"],
		["贴墙反撬", "evade", "tow", "coil"],
		["穿群踏火", "turn", "torch", "stride"],
		["冲锋调压", "empty", "step", "charge"],
		["穿梭取样", "e", "siphon", "step"],
		["踏浪回身", "last", "bore", "stride"],
		["游龙摆尾", "turn", "tow", "bore"],
		["险步偷时", "evade", "cool", "charge"],
		["绝路飞轮", "low", "step", "guard", "water"],
	],
	"H": [
		["卸力肩甲", "hurt", "hammer"],
		["喘息护板", "reload", "guard"],
		["应急冰袋", "low", "frost"],
		["避险隔层", "evade", "guard"],
		["冲压胸垫", "q", "guard"],
		["回收衬甲", "pick", "brace"],
		["热盾泄压", "hurt", "torch", "charge"],
		["废水屏障", "empty", "mirror", "guard"],
		["钩爪逃生", "low", "tow", "stride"],
		["碎甲短冲", "hurt", "step", "feed"],
		["借壳点火", "close", "guard", "ember", "water"],
		["护栏弹片", "e", "mirror", "pierce"],
		["生还倒计", "low", "brace", "guard"],
		["铁衣回响", "hurt", "coil", "hammer"],
		["背水护壁", "x", "mirror", "guard"],
	],
	"G": [
		["卷盘补水", "pick", "feed"],
		["急流收网", "turn", "siphon"],
		["打捞标线", "scope", "siphon"],
		["取样滚轮", "pick", "step"],
		["侧滑拖钩", "evade", "tow"],
		["采样蓄电", "pick", "charge"],
		["碎冰打捞", "e", "frost", "siphon"],
		["热屑分选", "pick", "ember", "feed"],
		["双向卷收", "q", "siphon", "stride"],
		["溢槽取样", "empty", "siphon", "guard"],
		["深水取芯", "far", "pierce", "siphon"],
		["抱团回收", "close", "hammer", "charge", "water"],
		["满仓泄洪", "pick", "bore", "charge"],
		["断粮急救", "low", "siphon", "brace", "water"],
		["船坞急拖", "x", "tow", "siphon"],
	],
	"O": [
		["引导铅线", "scope", "pierce"],
		["远点收样", "far", "siphon"],
		["准星电容", "scope", "charge"],
		["匣口校镜", "reload", "lens"],
		["侧滑定焦", "evade", "lens"],
		["贴身退距", "close", "tow"],
		["双焦击针", "scope", "icicle", "pierce"],
		["反射准星", "empty", "mirror", "lens"],
		["远点引爆", "far", "ignite", "water"],
		["追镜折转", "turn", "lens", "feed"],
		["脉冲测距", "e", "spark", "lens"],
		["破釜定焦", "low", "lens", "charge"],
		["天顶折光", "scope", "arc", "pierce", "water"],
		["极距重炮", "far", "hammer", "bore", "pressure"],
		["逆光校射", "evade", "lens", "mirror"],
	],
	"V": [
		["掠水钩","evade","tow"],["抢拍装填","evade","feed"],["薄冰脱壳","evade","mirror"],
		["侧步取样","evade","siphon"],["切镜踏板","scope","step"],["反冲鞋钉","turn","hammer"],
		["逆流拖网","evade","tow","frost"],["残像蓄电","evade","coil","charge"],["擦肩协射","evade","drone","lens"],
		["泄压滑轨","reload","step","stride"],["借力回身","turn","mirror","feed"],["险中抽薪","low","step","guard"],
		["风暴留影","evade","storm"],["溅潮双刃","evade","crosswake"],["冰镜舞步","evade","iceguard"]
	],
	"D": [
		["补水发条", "reload", "drone"],
		["拾荒发条", "pick", "feed"],
		["架座短弧", "e", "spark"],
		["拖曳电缆", "q", "tow"],
		["照明信标", "scope", "ember"],
		["压舱铁锤", "empty", "hammer"],
		["结冰转子", "e", "drone", "frost"],
		["巡航导轨", "far", "pierce", "drone", "water"],
		["疾行绞车", "turn", "tow", "stride"],
		["维修货舱", "pick", "drone", "guard"],
		["应急跳火", "hurt", "arc", "cool"],
		["随镜协射", "scope", "drone", "lens"],
		["夜巡编队", "x", "nightshift"],
		["失压自救", "low", "drone", "brace", "water"],
		["双泵齐发", "empty", "drone", "bore"],
	],
}
const KEYS := ["c","d","e","f","g","h","i","j","k","l","m","n","o","p","s"]
# A parent list is OR. Adjacent paths meet again one or two layers later.
const EDGES := [
	["0"],["0"],["0"],["0"],["0"],["0"],
	["A",":c",":d"],[":d",":e","B"],[":e",":f","A"],
	[":f",":g","B"],[":g",":h",":c"],[":h",":c","B"],
	[":i",":j",":k"],[":k",":l",":m"],[":m",":n",":i"]
]
# Cue, risk, interaction, execution cost, and the support route that helps trigger it.
const EVENTS := {
	"q":["Q 冲刺结束时",1,2,1,"M"], "turn":["第二段 Q 落地时",2,4,2,"M"],
	"e":["使用 E 时",1,2,1,"D"], "x":["释放 X 时",2,4,3,"G"],
	"reload":["半箱以下、仍有水时主动换好水",2,4,2,"R"], "empty":["打空水箱并完成换水时",3,3,3,"R"],
	"pick":["每吸收 12 点经验",1,3,1,"G"], "scope":["准星蓄满后命中时",2,3,2,"O"],
	"evade":["完美闪避时",4,4,5,"V"], "hurt":["实际掉血时",4,2,5,"H"],
	"close":["五米内射中敌人时",3,2,2,"H"], "far":["十米外射中敌人时",2,3,2,"O"],
	"last":["用水箱的最后一发命中时",3,4,3,"R"], "low":["生命低于四成时射中敌人",5,3,6,"H"]
}
# Player-facing action, theme, base utility. Each action has a concrete combat handler.
const EFFECTS := {
	"hatch":["放出追敌毒囊，并把附近最多两摊毒胶也孵化成毒囊","P",8],
	"fireline":["让飞火沿敌群接力，依次引燃相邻目标","F",8],
	"iceguard":["接下来三秒持续击散身边飞弹，每击散一发就射回一枚冰刺","I",8],
	"crosswake":["从两侧推出交叉水浪，两道浪会分别折返回身","W",8],
	"nightshift":["召出跟随你的浮标编队，开镜可为它们指定目标，射击持续六秒","D",8],
	"storm":["接下来四秒持续浸湿追兵，将电流从最近的敌人传向下一只","L",8],
	"gel":["铺下一摊毒胶","P",3], "infect":["向附近敌群传毒","P",3], "spore":["放出会追敌的毒囊","P",4], "rot":["引爆中毒目标并传染旁边的敌人","P",5],
	"torch":["向前喷出火扇","F",4], "ember":["飞火点燃附近目标","F",3], "ignite":["引爆着火目标并溅伤周围追兵","F",5],
	"arc":["引出一道连锁闪电","L",4], "spark":["电击并打断普通敌人","L",3], "coil":["向四周放电震退近敌","L",4],
	"frost":["向周围撒出减速冰霜","I",3], "icicle":["射出贯穿的冰棱","I",4], "fracture":["击碎附近冰壳，未冻结的目标会叠加寒气","I",4], "mirror":["击散身边飞弹并向追兵射出碎冰","I",4],
	"wet":["用水雾浸湿追兵","W",2], "tow":["将附近的普通敌人拖向同一处","W",3], "hammer":["水锤震退震心四周的敌人","W",4], "bore":["推出一道会折返的水浪","W",5], "pierce":["追加一束穿透射流","O",4],
	"harpoon":["射出钩枪，把命中的普通敌人拉近","W",4],
	"feed":["补回三格水量","R",3], "cool":["让 E 提前两秒恢复","D",3], "step":["让 Q 提前两秒恢复","M",3], "stride":["短时间提高移动速度","M",3], "lens":["下次开镜立刻聚焦","O",3],
	"charge":["为 X 补充能量","G",3], "siphon":["把周围经验吸过来","G",3], "guard":["架起短时护板抵消部分伤害","H",4], "brace":["抢回少量刚损失的生命","H",3], "drone":["放出短时跟随射击的双浮标","D",4]
}
const REST := {"scope":4.0,"far":5.0,"close":5.0,"low":7.0,"hurt":6.0,"pick":3.0,"evade":3.0,"last":2.0}
const COSTS := {"water":"消耗三格水量","pressure":"消耗六点 X 能量"}
static var nodes:Dictionary = _compile()

static func _compile() -> Dictionary:
	var result:={}
	for route:String in RECIPES:
		for i in KEYS.size():
			var row:Array=RECIPES[route][i]
			var effects:=row.slice(2)
			var price:String=effects.pop_back() if effects.back() in COSTS else ""
			var parents:Array=[]
			for prefix:String in EDGES[i]: parents.append(route+prefix)
			if route in ["P","L","F","I","W"]:
				if i==12: parents.append(route+"A2")
				if i==14: parents.append(route+"B2")
			var level:=2 if i<6 else (3 if i<12 else 4)
			var text:String=EVENTS[row[1]][0]+"，"+"，并".join(effects.map(func(k): return EFFECTS[k][0]))+"。"
			if price!="": text+="每次"+str(COSTS[price])+"。"
			if row[1] in REST: text+="冷却 %d 秒。"%int(REST[row[1]])
			var id:String=route+":"+str(KEYS[i])
			result[id]={"name":row[0],"event":row[1],"effects":effects,"cost":price,"parents":parents,"layer":level,"desc":text,"route":route}
	return result

static func phase_weights(phase:int) -> Vector3:
	return [Vector3(1.3,1.2,1.7),Vector3(1.7,1.5,1.4),Vector3(2.2,2.0,1.1)][clampi(phase,0,2)]

static func value(base:float,synergy:float,theme:float,risk:float,interaction:float,cost:float,phase:int) -> float:
	var w:=phase_weights(phase)
	return base+synergy+theme+w.x*risk+w.y*interaction-w.z*cost

static func score(id:String,stacks:Dictionary,phase:int,health:=1.0) -> float:
	var n:Dictionary=nodes[id]
	var cue:Array=EVENTS[n.event]
	var base:=0.
	var theme:=2.
	var synergy:=1.5 if stacks.has(str(cue[4])+"0") else 0.
	if n.event=="low":
		synergy+=2. if health<.4 else -1.5
	for key:String in n.effects:
		var effect:Array=EFFECTS[key]
		base+=float(effect[2])
		if effect[1]==n.route: theme+=1.
		if stacks.has(str(effect[1])+"0"): synergy+=1.
		if key in ["rot","ignite","fracture","arc"] and stacks.has({"rot":"P0","ignite":"F0","fracture":"I0","arc":"W0"}[key]): synergy+=2.
	for parent:String in n.parents:
		if stacks.has(parent): synergy+=.55
	var paid:=2. if n.cost!="" else 0.
	return value(base,synergy,theme,float(cue[1])+paid*.5,float(cue[2])+n.effects.size()-1,float(cue[3])+paid,phase)
