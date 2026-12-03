extends RefCounted

const Moves = preload("res://enemy_moves.gd")
const R = Moves.Guard.RED
const B = Moves.Guard.EVADE
const C = Moves.Form.CONE
const O = Moves.Form.RING

const SHEARS_MARK := {
	"id":"shears_mark", "name":"落齿双记", "tell":"两把剪刃立在护目镜两侧，左低右高。",
	"style":"rake", "start_range":4.30, "wait":0.77, "rest":0.95,
	"poses":["rake", "cross"],
	"beats":[[0.89, C, 3.02, 83.0, 0.87, R],
		[1.67, C, 3.02, 99.0, 1.15, R]]
}

const SHEARS_SEAM := {
	"id":"shears_seam", "name":"拆缝三剪", "tell":"手腕翻朝外，双剪张开，先快剪两次再顿一下合刃。",
	"style":"cross", "start_range":4.30, "wait":0.68, "rest":1.15,
	"poses":["cross", "rake", "cross"],
	"beats":[[0.85, C, 3.02, 99.0, 0.87, R],
		[1.58, C, 3.02, 83.0, 0.87, R],
		[2.60, C, 3.02, 99.0, 1.15, R]]
}

const SHEARS_POUNCE := {
	"id":"shears_pounce", "name":"飞轮回剪", "tell":"双脚并拢下蹲，腾空砸地，落脚时剪口仍然张开。",
	"style":"vault", "start_range":7.50, "wait":0.78, "rest":1.13,
	"poses":["vault", "rake", "cross"],
	"beats":[[1.13, O, 3.35, 0.0, 1.04, B],
		[2.13, C, 3.02, 83.0, 0.87, R],
		[2.90, C, 3.02, 99.0, 1.15, R]]
}

const SHEARS_JAW := {
	"id":"shears_jaw", "name":"锁口绞齿", "tell":"左手绕向腰后，右剪点地，两次交剪后踏出震波。",
	"style":"under", "start_range":4.50, "wait":0.75, "rest":1.12,
	"poses":["under", "cross", "stamp"],
	"beats":[[0.97, C, 3.02, 80.0, 0.87, R],
		[1.72, C, 3.02, 99.0, 0.87, R],
		[2.80, O, 3.35, 0.0, 1.15, B]]
}

const SHEARS_HINGE := {
	"id":"shears_hinge", "name":"翻铰反刃", "tell":"双肘贴腰，两刀之间故意停住，第三刀从腋下翻出。",
	"style":"rake", "start_range":4.60, "wait":0.68, "rest":1.18,
	"poses":["rake", "under", "cross"],
	"beats":[[0.86, C, 3.02, 83.0, 0.87, R],
		[2.00, C, 3.02, 80.0, 0.87, R],
		[2.77, C, 3.02, 99.0, 1.15, R]]
}

const SHEARS_MILL := {
	"id":"shears_mill", "name":"走马四铰", "tell":"双臂展开成一横，四刀左右交替，中间停一拍。",
	"style":"cross", "start_range":4.70, "wait":0.79, "rest":1.35,
	"poses":["cross", "rake", "cross", "under"],
	"beats":[[1.02, C, 3.02, 99.0, 0.87, R],
		[1.76, C, 3.02, 83.0, 0.87, R],
		[2.82, C, 3.02, 99.0, 0.87, R],
		[3.56, C, 3.02, 80.0, 1.15, R]]
}

const SHEARS_TEETH := {
	"id":"shears_teeth", "name":"万齿合闸", "tell":"剪尖合在额前，剪开两下，踏地后双刃再次闭合。",
	"style":"under", "start_range":5.10, "wait":0.85, "rest":1.46,
	"poses":["under", "cross", "stamp", "rake", "cross"],
	"beats":[[1.03, C, 3.02, 80.0, 0.87, R],
		[1.79, C, 3.02, 99.0, 0.87, R],
		[2.89, O, 3.35, 0.0, 1.04, B],
		[3.92, C, 3.02, 83.0, 0.87, R],
		[4.68, C, 3.02, 99.0, 1.15, R]]
}

const SHEARS := {
	"name":"环锯剪匠", "outfit":"shears", "kind":5, "hp":835.0, "power":20.0, "speed":3.68, "scale":1.45,
	"phases":["对齿","绞合"], "deck":[SHEARS_MARK, SHEARS_SEAM, SHEARS_POUNCE, SHEARS_JAW, SHEARS_HINGE],
	"fury":SHEARS_MILL, "encore":SHEARS_TEETH,
	"far":5.25, "cadence":[1,4,3,2,0]
}

const BELL_MEASURE := {
	"id":"bell_measure", "name":"问刑两刀", "tell":"斧背托在肩头，先劈再从下方回挑。",
	"style":"hew", "start_range":5.10, "wait":0.84, "rest":1.14,
	"poses":["hew", "lift"],
	"beats":[[1.16, C, 3.78, 78.0, 0.87, R],
		[2.09, C, 3.78, 89.0, 1.15, R]]
}

const BELL_TOLL := {
	"id":"bell_toll", "name":"三叩铜门", "tell":"钟帽前倾，斧面向外，两短一长叩三次。",
	"style":"lift", "start_range":5.00, "wait":0.76, "rest":1.35,
	"poses":["lift", "hew", "cleave"],
	"beats":[[0.96, C, 3.78, 89.0, 0.87, R],
		[1.79, C, 3.78, 78.0, 0.87, R],
		[2.97, C, 3.78, 116.0, 1.15, R]]
}

const BELL_HANG := {
	"id":"bell_hang", "name":"吊钟出井", "tell":"斧头竖在身前，整身跃起，落地反抡行刑斧。",
	"style":"vault", "start_range":8.10, "wait":0.79, "rest":1.24,
	"poses":["vault", "cleave"],
	"beats":[[1.23, O, 3.82, 0.0, 1.04, B],
		[2.36, C, 3.78, 116.0, 1.15, R]]
}

const BELL_RAIL := {
	"id":"bell_rail", "name":"撞槌追刑", "tell":"盾面翻向前方，抡斧后以钟盾撞地，再回刀。",
	"style":"cleave", "start_range":5.00, "wait":0.84, "rest":1.27,
	"poses":["cleave", "stamp", "lift"],
	"beats":[[1.05, C, 3.78, 116.0, 0.87, R],
		[2.06, O, 3.82, 0.0, 1.04, B],
		[3.14, C, 3.78, 89.0, 1.15, R]]
}

const BELL_ECHO := {
	"id":"bell_echo", "name":"隔岸回声", "tell":"将斧刃压低，第一次劈下后悬斧，迟一拍再落。",
	"style":"under", "start_range":5.00, "wait":0.72, "rest":1.26,
	"poses":["under", "hew"],
	"beats":[[0.93, C, 3.78, 80.0, 0.87, R],
		[2.26, C, 3.78, 78.0, 1.15, R]]
}

const BELL_SWING := {
	"id":"bell_swing", "name":"摆钟换肩", "tell":"斧柄横在肩前，左摆、右摆，再由上向下封门。",
	"style":"cleave", "start_range":4.80, "wait":0.74, "rest":1.26,
	"poses":["cleave", "lift", "hew"],
	"beats":[[1.05, C, 3.78, 116.0, 0.87, R],
		[1.94, C, 3.78, 89.0, 0.87, R],
		[2.88, C, 3.78, 78.0, 1.15, R]]
}

const BELL_VESPERS := {
	"id":"bell_vespers", "name":"暮钟四响", "tell":"盾牌护住胸口，行刑斧独自举高，三叩之后拖一记重劈。",
	"style":"hew", "start_range":5.40, "wait":0.87, "rest":1.47,
	"poses":["hew", "cleave", "lift", "hew"],
	"beats":[[1.15, C, 3.78, 78.0, 0.87, R],
		[1.98, C, 3.78, 116.0, 0.87, R],
		[2.82, C, 3.78, 89.0, 0.87, R],
		[4.06, C, 3.78, 78.0, 1.15, R]]
}

const BELL_FUNERAL := {
	"id":"bell_funeral", "name":"送葬钟列", "tell":"斧尖指向地面，跺地起钟，连劈三刀，末尾再震地。",
	"style":"stamp", "start_range":5.50, "wait":0.84, "rest":1.58,
	"poses":["stamp", "hew", "cleave", "lift", "stamp"],
	"beats":[[1.13, O, 3.82, 0.0, 1.04, B],
		[2.20, C, 3.78, 78.0, 0.87, R],
		[3.05, C, 3.78, 116.0, 0.87, R],
		[3.91, C, 3.78, 89.0, 0.87, R],
		[5.05, O, 3.82, 0.0, 1.15, B]]
}

const BELL := {
	"name":"沉钟刽子手", "outfit":"bell", "kind":4, "hp":985.0, "power":23.0, "speed":2.95, "scale":1.00,
	"phases":["试鸣","丧钟"], "deck":[BELL_MEASURE, BELL_TOLL, BELL_HANG, BELL_RAIL, BELL_ECHO, BELL_SWING],
	"fury":BELL_VESPERS, "encore":BELL_FUNERAL,
	"far":5.65, "cadence":[1,4,5,3,2,0]
}

const ADMIRAL_SALUTE := {
	"id":"admiral_salute", "name":"鸣舷三礼", "tell":"右刃斜举在盔沿，先平刺，再两次换舷横斩。",
	"style":"foil", "start_range":4.90, "wait":0.72, "rest":1.05,
	"poses":["foil", "wake", "counter"],
	"beats":[[0.89, C, 3.02, 65.0, 0.87, R],
		[1.64, C, 3.02, 105.0, 0.87, R],
		[2.49, C, 3.02, 87.0, 1.15, R]]
}

const ADMIRAL_CROSS := {
	"id":"admiral_cross", "name":"交舷急令", "tell":"双刀交于胸口，迅速换侧三次，停半拍补第四刀。",
	"style":"counter", "start_range":4.80, "wait":0.70, "rest":1.22,
	"poses":["counter", "wake", "foil", "wake"],
	"beats":[[0.91, C, 3.02, 87.0, 0.87, R],
		[1.64, C, 3.02, 105.0, 0.87, R],
		[2.38, C, 3.02, 65.0, 0.87, R],
		[3.41, C, 3.02, 105.0, 1.15, R]]
}

const ADMIRAL_BOARD := {
	"id":"admiral_board", "name":"接舷踏浪", "tell":"船首盔后仰，起跳登舷，落地立刻左刺右斩。",
	"style":"vault", "start_range":8.40, "wait":0.72, "rest":1.22,
	"poses":["vault", "foil", "counter"],
	"beats":[[1.14, O, 3.35, 0.0, 1.04, B],
		[2.16, C, 3.02, 65.0, 0.87, R],
		[2.96, C, 3.02, 87.0, 1.15, R]]
}

const ADMIRAL_ANCHOR := {
	"id":"admiral_anchor", "name":"抛锚扣舷", "tell":"偏身亮出背鳍，低劈后踩地，转身补两刀。",
	"style":"under", "start_range":5.00, "wait":0.76, "rest":1.30,
	"poses":["under", "stamp", "counter", "wake"],
	"beats":[[0.94, C, 3.02, 80.0, 0.87, R],
		[2.02, O, 3.35, 0.0, 1.04, B],
		[3.05, C, 3.02, 87.0, 0.87, R],
		[3.82, C, 3.02, 105.0, 1.15, R]]
}

const ADMIRAL_CHART := {
	"id":"admiral_chart", "name":"偏航修线", "tell":"左刀垂直拦在面前，一快一慢两次转舵。",
	"style":"foil", "start_range":5.10, "wait":0.66, "rest":1.02,
	"poses":["foil", "counter"],
	"beats":[[0.87, C, 3.02, 65.0, 0.87, R],
		[2.01, C, 3.02, 87.0, 1.15, R]]
}

const ADMIRAL_WAKE := {
	"id":"admiral_wake", "name":"两舷分潮", "tell":"刀背贴腰，先斩后腾身，落地再做一记低撩。",
	"style":"wake", "start_range":5.20, "wait":0.72, "rest":1.19,
	"poses":["wake", "vault", "under"],
	"beats":[[0.94, C, 3.02, 105.0, 0.87, R],
		[2.04, O, 3.35, 0.0, 1.04, B],
		[3.11, C, 3.02, 80.0, 1.15, R]]
}

const ADMIRAL_FLAG := {
	"id":"admiral_flag", "name":"倒挂风旗", "tell":"两手一上一下成斜线，三次反手压刀后以重踏清场。",
	"style":"counter", "start_range":5.00, "wait":0.70, "rest":1.30,
	"poses":["counter", "under", "foil", "stamp"],
	"beats":[[1.00, C, 3.02, 87.0, 0.87, R],
		[1.76, C, 3.02, 80.0, 0.87, R],
		[2.52, C, 3.02, 65.0, 0.87, R],
		[3.68, O, 3.35, 0.0, 1.15, B]]
}

const ADMIRAL_BLOCKADE := {
	"id":"admiral_blockade", "name":"五道封港令", "tell":"双刃张成船锚，五记红刀左右接力，第三和第五刀略迟。",
	"style":"foil", "start_range":5.40, "wait":0.80, "rest":1.50,
	"poses":["foil", "wake", "counter", "under", "wake"],
	"beats":[[1.02, C, 3.02, 65.0, 0.87, R],
		[1.75, C, 3.02, 105.0, 0.87, R],
		[2.76, C, 3.02, 87.0, 0.87, R],
		[3.49, C, 3.02, 80.0, 0.87, R],
		[4.49, C, 3.02, 105.0, 1.15, R]]
}

const ADMIRAL_TEMPEST := {
	"id":"admiral_tempest", "name":"黑潮六裁", "tell":"双刀高举成桅，斩两次后腾空，落地三记回斩收尾。",
	"style":"counter", "start_range":5.50, "wait":0.86, "rest":1.65,
	"poses":["counter", "foil", "vault", "under", "wake", "counter"],
	"beats":[[1.02, C, 3.02, 87.0, 0.87, R],
		[1.76, C, 3.02, 65.0, 0.87, R],
		[2.91, O, 3.35, 0.0, 1.04, B],
		[3.99, C, 3.02, 80.0, 0.87, R],
		[4.74, C, 3.02, 105.0, 0.87, R],
		[5.60, C, 3.02, 87.0, 1.15, R]]
}

const ADMIRAL := {
	"name":"黑潮提督", "outfit":"admiral", "kind":5, "hp":1200.0, "power":25.0, "speed":3.85, "scale":1.59,
	"phases":["巡航","封港"], "deck":[ADMIRAL_SALUTE, ADMIRAL_CROSS, ADMIRAL_BOARD, ADMIRAL_ANCHOR, ADMIRAL_CHART, ADMIRAL_WAKE, ADMIRAL_FLAG],
	"fury":ADMIRAL_BLOCKADE, "encore":ADMIRAL_TEMPEST,
	"far":5.25, "cadence":[1,4,5,3,6,2,0]
}
