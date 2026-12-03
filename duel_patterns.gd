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
	"id": "sickle_draw", "name": "错金拔镰", "tell": "右镰贴腰，左手让出刀路。",
	"style": "hook", "start_range": 3.9, "wait": 0.82, "rest": 0.88,
	"poses": ["hook"],
	"beats": [[0.93, C, 2.72, 85.0, 0.96, R]]
}
const SICKLE_FOLD := {
	"id": "sickle_fold", "name": "叠刃双响", "tell": "双镰交胸，先右钩再左切。",
	"style": "hook", "start_range": 3.9, "wait": 0.74, "rest": 1.02,
	"poses": ["hook","cut"],
	"beats": [[0.83, C, 2.72, 85.0, 0.96, R], [1.66, C, 2.72, 98.0, 1.07, R]]
}
const SICKLE_CHASE := {
	"id": "sickle_chase", "name": "踏浪钩返", "tell": "脚跟撤半步，起跳封路再回镰。",
	"style": "vault", "start_range": 7.2, "wait": 0.86, "rest": 1.12,
	"poses": ["vault","hook"],
	"beats": [[1.08, O, 2.85, 0.0, 1.12, B], [2.03, C, 2.72, 85.0, 1.07, R]]
}
const SICKLE_HILT := {
	"id": "sickle_hilt", "name": "探柄抄底", "tell": "横出镰柄推肩，压低身形扫脚。",
	"style": "snap", "start_range": 3.4, "wait": 0.74, "rest": 0.92,
	"poses": ["snap","stamp"],
	"beats": [[0.69, C, 2.2, 70.0, 0.72, N], [1.62, O, 3.1, 0.0, 1.04, B]]
}
const SICKLE_WEAVE := {
	"id": "sickle_weave", "name": "剪潮三折", "tell": "两柄镰刀高低分开，交剪两次后腾身。",
	"style": "cut", "start_range": 4.6, "wait": 0.92, "rest": 1.36,
	"poses": ["cut","hook","vault"],
	"beats": [[0.97, C, 2.72, 98.0, 0.96, R], [1.78, C, 2.72, 85.0, 1.07, R], [2.83, O, 2.85, 0.0, 1.12, B]]
}

const DRILL_LANCE := {
	"id": "drill_lance", "name": "引线破渠", "tell": "钻头压到水线，沿标定直线贯穿。",
	"style": "bore", "start_range": 8.2, "wait": 0.88, "rest": 1.0,
	"poses": ["bore"],
	"beats": [[1.02, L, 1.34, 0.98, 0.95, B]]
}
const DRILL_COIL := {
	"id": "drill_coil", "name": "反牙旋淤", "tell": "钻头竖起，震地后顺肩顶出。",
	"style": "stamp", "start_range": 4.1, "wait": 0.94, "rest": 1.05,
	"poses": ["stamp","lunge"],
	"beats": [[0.96, O, 3.1, 0.0, 1.04, B], [1.77, C, 2.2, 70.0, 0.72, N]]
}
const DRILL_RETURN := {
	"id": "drill_return", "name": "贯流回钻", "tell": "肩轴向外绞紧，两次冲钻各锁一条线。",
	"style": "bore", "start_range": 8.6, "wait": 0.83, "rest": 1.21,
	"poses": ["bore","dash"],
	"beats": [[0.96, L, 1.34, 0.98, 0.95, B], [1.98, L, 1.34, 0.98, 1.08, B]]
}
const DRILL_JACK := {
	"id": "drill_jack", "name": "沉头试压", "tell": "先点地探位，再抬起整具钻架砸下。",
	"style": "snap", "start_range": 3.6, "wait": 0.8, "rest": 1.06,
	"poses": ["snap","stamp"],
	"beats": [[0.69, C, 2.2, 70.0, 0.72, N], [1.62, O, 3.1, 0.0, 1.04, B]]
}
const DRILL_FAULT := {
	"id": "drill_fault", "name": "断层三掘", "tell": "钻尖侧倾，两次折线穿行后原地崩井。",
	"style": "bore", "start_range": 8.8, "wait": 0.94, "rest": 1.38,
	"poses": ["bore","dash","stamp"],
	"beats": [[1.06, L, 1.34, 0.98, 0.95, B], [2.02, L, 1.34, 0.98, 1.08, B], [3.13, O, 3.1, 0.0, 1.04, B]]
}

const PUMP_DROP := {
	"id": "pump_drop", "name": "高压坠井", "tell": "活塞压缩到底，悬停一拍才下坠。",
	"style": "vault", "start_range": 7.5, "wait": 0.95, "rest": 1.12,
	"poses": ["vault"],
	"beats": [[1.28, O, 3.4, 0.0, 1.12, B]]
}
const PUMP_TWIN := {
	"id": "pump_twin", "name": "弹簧二叠", "tell": "泵胆小幅下沉，轻震之后重弹。",
	"style": "stamp", "start_range": 4.3, "wait": 0.9, "rest": 1.22,
	"poses": ["stamp","vault"],
	"beats": [[0.9, O, 3.1, 0.0, 1.04, B], [2.12, O, 3.4, 0.0, 1.12, B]]
}
const PUMP_SWEEP := {
	"id": "pump_sweep", "name": "开阀扫线", "tell": "活塞斜向压缩，贴地横冲后急停。",
	"style": "dash", "start_range": 8.1, "wait": 0.84, "rest": 0.98,
	"poses": ["dash"],
	"beats": [[1.05, L, 1.34, 1.18, 0.95, B]]
}
const PUMP_KNOCK := {
	"id": "pump_knock", "name": "顶杆点额", "tell": "短杆向前探一次，然后沉身压地。",
	"style": "lunge", "start_range": 3.7, "wait": 0.84, "rest": 1.03,
	"poses": ["lunge","stamp"],
	"beats": [[0.68, C, 2.2, 70.0, 0.72, N], [1.73, O, 3.1, 0.0, 1.04, B]]
}
const PUMP_OVERRUN := {
	"id": "pump_overrun", "name": "九折过载", "tell": "弹簧深卷，先跳再冲，最后一次慢坠。",
	"style": "vault", "start_range": 7.8, "wait": 0.97, "rest": 1.46,
	"poses": ["vault","dash","vault"],
	"beats": [[1.22, O, 3.4, 0.0, 1.12, B], [2.17, L, 1.34, 1.18, 1.08, B], [3.57, O, 3.4, 0.0, 1.12, B]]
}

const KING_DRAW := {
	"id": "king_draw", "name": "金阀斩令", "tell": "王刃单手举过冠顶，沉肩直斩。",
	"style": "royal", "start_range": 5.0, "wait": 0.78, "rest": 0.98,
	"poses": ["royal"],
	"beats": [[1.03, C, 3.68, 85.0, 0.96, R]]
}
const KING_TRIPLET := {
	"id": "king_triplet", "name": "断流三奏", "tell": "王刃横于冠前，连斩两次再踏地。",
	"style": "royal", "start_range": 4.8, "wait": 0.82, "rest": 1.22,
	"poses": ["royal","cut","stamp"],
	"beats": [[0.9, C, 3.68, 85.0, 0.96, R], [1.72, C, 3.68, 98.0, 1.07, R], [2.69, O, 3.86, 0.0, 1.04, B]]
}
const KING_GATE := {
	"id": "king_gate", "name": "越闸回诏", "tell": "冠冕后仰，跨闸落地后转刃回斩。",
	"style": "vault", "start_range": 8.4, "wait": 0.92, "rest": 1.18,
	"poses": ["vault","royal"],
	"beats": [[1.2, O, 3.48, 0.0, 1.12, B], [2.1, C, 3.68, 85.0, 1.07, R]]
}
const KING_SEAL := {
	"id": "king_seal", "name": "铜印压肩", "tell": "空手向外探出，反手以冠压地。",
	"style": "snap", "start_range": 4.1, "wait": 0.83, "rest": 1.02,
	"poses": ["snap","stamp"],
	"beats": [[0.76, C, 2.95, 70.0, 0.72, N], [1.77, O, 3.86, 0.0, 1.04, B]]
}
const KING_CODA := {
	"id": "king_coda", "name": "赤潮终律", "tell": "剑尖拖地，斩、坠、提刃、终斩。",
	"style": "royal", "start_range": 5.4, "wait": 1.0, "rest": 1.52,
	"poses": ["royal","vault","hook","royal"],
	"beats": [[1.04, C, 3.68, 85.0, 0.96, R], [2.08, O, 3.48, 0.0, 1.12, B], [3.01, C, 3.68, 85.0, 1.07, R], [3.94, C, 3.68, 85.0, 1.07, R]]
}

const ROSTER := [
	{"name": "双镰守闸人", "kind": 5, "hp": 275.0, "power": 12.0, "speed": 3.4, "scale": 1.12,
	"phases": ["交镰", "绞潮"], "deck": [SICKLE_DRAW, SICKLE_FOLD, SICKLE_CHASE, SICKLE_HILT], "fury": SICKLE_WEAVE},
	{"name": "沉渠钻师", "kind": 6, "hp": 340.0, "power": 14.0, "speed": 3.0, "scale": 1.31,
	"phases": ["引线", "断层"], "deck": [DRILL_LANCE, DRILL_COIL, DRILL_RETURN, DRILL_JACK], "fury": DRILL_FAULT},
	{"name": "九折泵胆", "kind": 7, "hp": 414.0, "power": 16.5, "speed": 3.38, "scale": 1.42,
	"phases": ["蓄压", "过载"], "deck": [PUMP_DROP, PUMP_TWIN, PUMP_SWEEP, PUMP_KNOCK], "fury": PUMP_OVERRUN},
	{"name": "冠冕污王", "kind": 4, "hp": 566.0, "power": 19.0, "speed": 3.08, "scale": 1.0,
	"phases": ["御闸", "宣诏"], "deck": [KING_DRAW, KING_TRIPLET, KING_GATE, KING_SEAL], "fury": KING_CODA},
	Late.SHEARS, Late.BELL, Late.ADMIRAL
]
