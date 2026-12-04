extends RefCounted

const DEFAULT_ID := "original"
const OUTFITS := [
	{"id": "original", "name": "原装白衫", "desc": "白色短袖、卡其工装裤和灰色跑鞋。", "material": "棉布 · 斜纹布", "primary": "#DDDEDE", "secondary": "#9B907F", "trim": "#85934B"},
	{"id": "harbor", "name": "海港领航", "desc": "海军蓝双排短大衣，奶白水手领下排着两列铜扣。", "material": "厚呢 · 黄铜", "primary": "#1D344D", "secondary": "#ECE0BD", "trim": "#CB9946"},
	{"id": "relay", "name": "弧光竞速", "desc": "象牙白赛车服收紧腰线，红肩斜纹一路切过车手号码。", "material": "竞赛织物 · 橡胶", "primary": "#E5DBC4", "secondary": "#AF303C", "trim": "#257F85"},
	{"id": "rescue", "name": "烬线救援", "desc": "朱橙消防服围着反光带，背后负着一对呼吸气瓶。", "material": "阻燃布 · 反光织带", "primary": "#C65531", "secondary": "#383D3C", "trim": "#EAD679"},
	{"id": "ronin", "name": "雨巷浪人", "desc": "墨青羽织交叠在腰前，宽袖和素绳随手臂展开。", "material": "粗织棉 · 编绳", "primary": "#284E50", "secondary": "#101E2C", "trim": "#C5AD77"},
	{"id": "pilot", "name": "云顶飞行", "desc": "砖棕飞行夹克配浅色羊羔领，地图袋用搭扣压实。", "material": "皮革 · 羊羔绒", "primary": "#804D39", "secondary": "#E2CC9B", "trim": "#B69A55"},
	{"id": "polar", "name": "极昼勘探", "desc": "冰蓝绗缝外套层层蓄暖，兜帽收在后颈。", "material": "防风布 · 绗缝棉", "primary": "#80B8CA", "secondary": "#24455C", "trim": "#EB813F"},
	{"id": "noir", "name": "雾灯侦探", "desc": "卡其风衣翻出宽驳领，肩后覆一片雨挡，下摆开衩。", "material": "华达呢 · 皮带", "primary": "#AA9679", "secondary": "#483F3A", "trim": "#B35548"},
	{"id": "diver", "name": "深井潜航", "desc": "深青潜水服用黄铜环锁住领口，呼吸软管绕向背瓶。", "material": "橡胶 · 黄铜", "primary": "#233B47", "secondary": "#B48C48", "trim": "#61C5B4"},
	{"id": "rider", "name": "黑曜骑手", "desc": "暗酒红骑行夹克沿斜线拉合，护肘嵌着冷银铆钉。", "material": "皮革 · 拉丝钢", "primary": "#642E40", "secondary": "#24232A", "trim": "#BFC9BD"},
	{"id": "signal", "name": "紫电信使", "desc": "荧光斜带扣住紫黑邮包，一侧手臂覆着护板。", "material": "尼龙 · 织带", "primary": "#624E83", "secondary": "#2B2942", "trim": "#B5D954"},
	{"id": "festival", "name": "赤鲤祭", "desc": "靛蓝短褂束朱红腰封，转身可见背上的赤鲤。", "material": "印花棉 · 绳带", "primary": "#263C61", "secondary": "#B63E3F", "trim": "#F3CA76"},
	{"id": "regent", "name": "白金司仪", "desc": "象牙白双尾礼服挂着金绳肩穗，孔雀蓝绶带斜过前襟。", "material": "礼服呢 · 金线", "primary": "#E4DDC9", "secondary": "#24686D", "trim": "#C89F50"}
]

static func find_outfit(id: String) -> Dictionary:
	for outfit: Dictionary in OUTFITS:
		if outfit.id == id:
			return outfit
	return OUTFITS[0]
