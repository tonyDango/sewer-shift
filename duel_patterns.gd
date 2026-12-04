extends RefCounted

const Late = preload("res://late_duels.gd")
const M = preload("res://enemy_moves.gd")
const R = M.Guard.RED
const B = M.Guard.EVADE
const N = M.Guard.BASIC
const C = M.Form.CONE
const L = M.Form.LANE
const O = M.Form.RING

# Deadlines are absolute simulation seconds from the first tell. A phase never edits them.
const SICKLE_DRAW := {
	"id": "sickle_draw", "name": "探闸回镰", "tell": "右镰贴腰，两记短钩后顿肩，反手回挑。",
	"style": "hook", "start_range": 3.90, "wait": 0.52, "rest": 0.82,
	"poses": ["hook", "cut", "under"],
	"beats": [
		[0.78, C, 2.72, 85.00, 0.89, R],
		[1.27, C, 2.72, 98.00, 0.72, R],
		[1.96, C, 2.72, 79.00, 1.08, R]
	]
}

const SICKLE_FOLD := {
	"id": "sickle_fold", "name": "叠刃四响", "tell": "双镰交胸，翻腕两剪，收肘后再翻两剪。",
	"style": "hook", "start_range": 4.00, "wait": 0.48, "rest": 0.90,
	"poses": ["hook", "cut", "rake", "cross"],
	"beats": [
		[0.72, C, 2.72, 85.00, 0.89, R],
		[1.18, C, 2.72, 98.00, 0.72, R],
		[1.87, C, 2.72, 84.00, 0.89, R],
		[2.30, C, 2.72, 103.00, 1.08, R]
	]
}

const SICKLE_CHASE := {
	"id": "sickle_chase", "name": "踏浪钩返", "tell": "后脚垫起，落地封路；双镰抄底交剪，再跳出井口。",
	"style": "vault", "start_range": 7.20, "wait": 0.52, "rest": 0.87,
	"poses": ["vault", "hook", "cross", "vault"],
	"beats": [
		[0.94, O, 2.94, 0.00, 0.93, B],
		[1.62, C, 2.72, 85.00, 0.89, R],
		[2.10, C, 2.72, 103.00, 0.72, R],
		[2.99, O, 2.94, 0.00, 1.08, B]
	]
}

const SICKLE_HILT := {
	"id": "sickle_hilt", "name": "探柄抄底", "tell": "用柄试探，镰尖向下时扫脚；落脚后补一刀。",
	"style": "snap", "start_range": 3.70, "wait": 0.47, "rest": 0.85,
	"poses": ["snap", "hook", "stamp", "under"],
	"beats": [
		[0.65, C, 2.30, 70.00, 0.66, N],
		[1.23, C, 2.72, 85.00, 0.72, R],
		[2.02, O, 2.94, 0.00, 0.93, B],
		[2.74, C, 2.72, 79.00, 1.08, R]
	]
}

const SICKLE_WEAVE := {
	"id": "sickle_weave", "name": "剪潮六折", "tell": "高低错镰连剪三下，重踏后右钩左切。",
	"style": "cut", "start_range": 4.60, "wait": 0.59, "rest": 1.02,
	"poses": ["cut", "hook", "cross", "stamp", "under", "cut"],
	"beats": [
		[0.84, C, 2.72, 98.00, 0.89, R],
		[1.29, C, 2.72, 85.00, 0.72, R],
		[1.80, C, 2.72, 103.00, 0.72, R],
		[2.60, O, 2.94, 0.00, 0.93, B],
		[3.32, C, 2.72, 79.00, 0.89, R],
		[3.78, C, 2.72, 98.00, 1.08, R]
	]
}

const DRILL_LANCE := {
	"id": "drill_lance", "name": "引线破渠", "tell": "钻尖压入水线，直冲过身后，转轴顶肩再钻回。",
	"style": "bore", "start_range": 8.20, "wait": 0.50, "rest": 0.86,
	"poses": ["bore", "snap", "dash"],
	"beats": [
		[0.87, L, 1.34, 0.98, 0.93, B],
		[1.63, C, 2.30, 70.00, 0.66, N],
		[2.44, L, 1.34, 0.98, 1.08, B]
	]
}

const DRILL_COIL := {
	"id": "drill_coil", "name": "反牙旋淤", "tell": "竖起钻架震地，连顶两肩，放低钻架横穿。",
	"style": "stamp", "start_range": 4.50, "wait": 0.50, "rest": 0.91,
	"poses": ["stamp", "lunge", "snap", "dash"],
	"beats": [
		[0.84, O, 3.10, 0.00, 0.93, B],
		[1.54, C, 2.30, 70.00, 0.66, N],
		[2.04, C, 2.30, 70.00, 0.66, N],
		[2.85, L, 1.34, 0.98, 1.08, B]
	]
}

const DRILL_RETURN := {
	"id": "drill_return", "name": "贯流回钻", "tell": "钻柄外拧，两次折线直钻；收钻时挑肩，再旋过身。",
	"style": "bore", "start_range": 8.60, "wait": 0.49, "rest": 0.93,
	"poses": ["bore", "dash", "snap", "bore"],
	"beats": [
		[0.88, L, 1.34, 0.98, 0.93, B],
		[1.69, L, 1.34, 0.98, 0.93, B],
		[2.36, C, 2.30, 70.00, 0.66, N],
		[3.16, L, 1.34, 0.98, 1.08, B]
	]
}

const DRILL_JACK := {
	"id": "drill_jack", "name": "沉头试压", "tell": "小幅点地两次，抬高整座钻架，砸地后用钻柄追顶。",
	"style": "snap", "start_range": 3.80, "wait": 0.48, "rest": 0.86,
	"poses": ["snap", "lunge", "stamp", "lunge"],
	"beats": [
		[0.62, C, 2.30, 70.00, 0.66, N],
		[1.14, C, 2.30, 70.00, 0.66, N],
		[1.98, O, 3.10, 0.00, 0.93, B],
		[2.68, C, 2.30, 70.00, 1.08, N]
	]
}

const DRILL_FAULT := {
	"id": "drill_fault", "name": "断层六掘", "tell": "折线钻两趟，架肩点两下，崩井后沿裂口直穿。",
	"style": "bore", "start_range": 8.80, "wait": 0.59, "rest": 1.08,
	"poses": ["bore", "dash", "snap", "lunge", "stamp", "bore"],
	"beats": [
		[0.93, L, 1.34, 0.98, 0.93, B],
		[1.71, L, 1.34, 0.98, 0.93, B],
		[2.38, C, 2.30, 70.00, 0.66, N],
		[2.86, C, 2.30, 70.00, 0.66, N],
		[3.72, O, 3.10, 0.00, 0.93, B],
		[4.53, L, 1.34, 0.98, 1.08, B]
	]
}

const PUMP_DROP := {
	"id": "pump_drop", "name": "高压坠井", "tell": "泵胆压到底，先高坠，顶出短杆，再二次回弹。",
	"style": "vault", "start_range": 7.50, "wait": 0.54, "rest": 0.85,
	"poses": ["vault", "lunge", "vault"],
	"beats": [
		[1.01, O, 3.38, 0.00, 0.93, B],
		[1.69, C, 2.30, 70.00, 0.66, N],
		[2.53, O, 3.38, 0.00, 1.08, B]
	]
}

const PUMP_TWIN := {
	"id": "pump_twin", "name": "弹簧四叠", "tell": "泵胆先轻震再重弹，落脚点杆，收腹再震。",
	"style": "stamp", "start_range": 4.60, "wait": 0.53, "rest": 0.96,
	"poses": ["stamp", "vault", "snap", "stamp"],
	"beats": [
		[0.82, O, 3.38, 0.00, 0.93, B],
		[1.71, O, 3.38, 0.00, 0.93, B],
		[2.41, C, 2.30, 70.00, 0.66, N],
		[3.23, O, 3.38, 0.00, 1.08, B]
	]
}

const PUMP_SWEEP := {
	"id": "pump_sweep", "name": "开阀扫线", "tell": "活塞斜压，沿直线横冲；短杆追身，转向冲回。",
	"style": "dash", "start_range": 8.10, "wait": 0.51, "rest": 0.90,
	"poses": ["dash", "lunge", "dash"],
	"beats": [
		[0.90, L, 1.34, 1.18, 0.93, B],
		[1.58, C, 2.30, 70.00, 0.66, N],
		[2.42, L, 1.34, 1.18, 1.08, B]
	]
}

const PUMP_KNOCK := {
	"id": "pump_knock", "name": "顶杆点额", "tell": "短杆探两下，泵胆压下时震地，最后一步贴肩。",
	"style": "lunge", "start_range": 3.90, "wait": 0.48, "rest": 0.85,
	"poses": ["lunge", "snap", "stamp", "lunge"],
	"beats": [
		[0.64, C, 2.30, 70.00, 0.66, N],
		[1.15, C, 2.30, 70.00, 0.66, N],
		[1.99, O, 3.38, 0.00, 0.93, B],
		[2.67, C, 2.30, 70.00, 1.08, N]
	]
}

const PUMP_OVERRUN := {
	"id": "pump_overrun", "name": "九折过载", "tell": "长跳起势，直冲后连续探杆；重弹接直冲，压实后才落最后一震。",
	"style": "vault", "start_range": 7.80, "wait": 0.60, "rest": 1.12,
	"poses": ["vault", "dash", "lunge", "snap", "vault", "dash", "stamp"],
	"beats": [
		[1.00, O, 3.38, 0.00, 0.93, B],
		[1.86, L, 1.34, 1.18, 0.93, B],
		[2.53, C, 2.30, 70.00, 0.66, N],
		[3.01, C, 2.30, 70.00, 0.66, N],
		[3.92, O, 3.38, 0.00, 0.93, B],
		[4.70, L, 1.34, 1.18, 0.93, B],
		[5.70, O, 3.38, 0.00, 1.08, B]
	]
}

const KING_DRAW := {
	"id": "king_draw", "name": "金阀斩令", "tell": "王刃高举，直斩起手；横切两次，缓一拍再劈。",
	"style": "royal", "start_range": 5.00, "wait": 0.52, "rest": 0.91,
	"poses": ["royal", "cut", "wake", "hew"],
	"beats": [
		[0.85, C, 3.68, 86.00, 0.89, R],
		[1.37, C, 3.68, 98.00, 0.72, R],
		[1.85, C, 3.68, 104.00, 0.72, R],
		[2.62, C, 3.68, 79.00, 1.08, R]
	]
}

const KING_TRIPLET := {
	"id": "king_triplet", "name": "断流双奏", "tell": "刃横冠前，两斩一踏。翻掌后重复这三拍。",
	"style": "royal", "start_range": 4.90, "wait": 0.55, "rest": 0.98,
	"poses": ["royal", "cut", "stamp", "royal", "hook", "stamp"],
	"beats": [
		[0.76, C, 3.68, 86.00, 0.89, R],
		[1.26, C, 3.68, 98.00, 0.72, R],
		[2.06, O, 3.82, 0.00, 0.93, B],
		[2.75, C, 3.68, 86.00, 0.89, R],
		[3.21, C, 3.68, 85.00, 0.72, R],
		[4.07, O, 3.82, 0.00, 1.08, B]
	]
}

const KING_GATE := {
	"id": "king_gate", "name": "越闸回诏", "tell": "跨闸重落，回诏三刀由高转低，最后一刀停肩蓄势。",
	"style": "vault", "start_range": 8.40, "wait": 0.52, "rest": 0.99,
	"poses": ["vault", "royal", "cut", "under"],
	"beats": [
		[0.99, O, 3.82, 0.00, 0.93, B],
		[1.71, C, 3.68, 86.00, 0.89, R],
		[2.20, C, 3.68, 98.00, 0.72, R],
		[2.94, C, 3.68, 79.00, 1.08, R]
	]
}

const KING_SEAL := {
	"id": "king_seal", "name": "铜印压肩", "tell": "先出铜印推肩，再横斩，冠压地后上挑补斩。",
	"style": "snap", "start_range": 4.50, "wait": 0.49, "rest": 0.93,
	"poses": ["snap", "cut", "stamp", "lift", "hew"],
	"beats": [
		[0.68, C, 2.95, 70.00, 0.66, N],
		[1.26, C, 3.68, 98.00, 0.72, R],
		[2.12, O, 3.82, 0.00, 0.93, B],
		[2.81, C, 3.68, 90.00, 0.89, R],
		[3.38, C, 3.68, 79.00, 1.08, R]
	]
}

const KING_CODA := {
	"id": "king_coda", "name": "赤潮终律", "tell": "剑尖拖地，两刀一踏；落地连斩四刀，悬刃落下收尾。",
	"style": "royal", "start_range": 5.40, "wait": 0.58, "rest": 1.12,
	"poses": ["royal", "hook", "stamp", "cut", "under", "wake", "lift", "hew"],
	"beats": [
		[0.91, C, 3.68, 86.00, 0.89, R],
		[1.42, C, 3.68, 85.00, 0.72, R],
		[2.24, O, 3.82, 0.00, 0.93, B],
		[2.95, C, 3.68, 98.00, 0.89, R],
		[3.40, C, 3.68, 79.00, 0.72, R],
		[3.88, C, 3.68, 104.00, 0.72, R],
		[4.43, C, 3.68, 90.00, 0.72, R],
		[5.31, C, 3.68, 79.00, 1.08, R]
	]
}

const ROSTER := [
	{"name": "双镰守闸人", "kind": 5, "hp": 345.0, "power": 12.0, "speed": 3.4, "scale": 1.12,
	"phases": ["交镰", "绞潮"], "deck": [SICKLE_DRAW, SICKLE_FOLD, SICKLE_CHASE, SICKLE_HILT], "fury": SICKLE_WEAVE},
	{"name": "沉渠钻师", "kind": 6, "hp": 430.0, "power": 14.0, "speed": 3.0, "scale": 1.31,
	"phases": ["引线", "断层"], "deck": [DRILL_LANCE, DRILL_COIL, DRILL_RETURN, DRILL_JACK], "fury": DRILL_FAULT},
	{"name": "九折泵胆", "kind": 7, "hp": 530.0, "power": 16.5, "speed": 3.38, "scale": 1.42,
	"phases": ["蓄压", "过载"], "deck": [PUMP_DROP, PUMP_TWIN, PUMP_SWEEP, PUMP_KNOCK], "fury": PUMP_OVERRUN},
	{"name": "冠冕污王", "kind": 4, "hp": 720.0, "power": 19.0, "speed": 3.08, "scale": 1.0,
	"phases": ["御闸", "宣诏"], "deck": [KING_DRAW, KING_TRIPLET, KING_GATE, KING_SEAL], "fury": KING_CODA},
	Late.SHEARS, Late.BELL, Late.ADMIRAL
]
