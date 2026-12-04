extends RefCounted

const Moves = preload("res://enemy_moves.gd")
const R = Moves.Guard.RED
const B = Moves.Guard.EVADE
const C = Moves.Form.CONE
const O = Moves.Form.RING

const SHEARS_MARK := {
	"id": "shears_mark", "name": "落齿双记", "tell": "两把剪刃夹住护目镜，左右两记后翻腕，重走一遍。",
	"style": "rake", "start_range": 4.45, "wait": 0.47, "rest": 0.83,
	"poses": ["rake", "cross", "under", "cross"],
	"beats": [
		[0.74, C, 3.02, 84.00, 0.89, R],
		[1.20, C, 3.02, 103.00, 0.72, R],
		[1.83, C, 3.02, 79.00, 0.72, R],
		[2.25, C, 3.02, 103.00, 1.08, R]
	]
}

const SHEARS_SEAM := {
	"id": "shears_seam", "name": "拆缝三叠", "tell": "掌心朝外，每组三剪的第三刀稍慢；收肘后重复。",
	"style": "cross", "start_range": 4.50, "wait": 0.47, "rest": 0.94,
	"poses": ["cross", "rake", "cross", "under", "rake", "cross"],
	"beats": [
		[0.74, C, 3.02, 103.00, 0.89, R],
		[1.16, C, 3.02, 84.00, 0.72, R],
		[1.83, C, 3.02, 103.00, 0.89, R],
		[2.37, C, 3.02, 79.00, 0.72, R],
		[2.79, C, 3.02, 84.00, 0.72, R],
		[3.48, C, 3.02, 103.00, 1.08, R]
	]
}

const SHEARS_POUNCE := {
	"id": "shears_pounce", "name": "飞轮回剪", "tell": "蹲跳压井；落地连剪三次，最后踏齿再追肩。",
	"style": "vault", "start_range": 7.50, "wait": 0.48, "rest": 0.98,
	"poses": ["vault", "rake", "cross", "under", "stamp", "rake"],
	"beats": [
		[0.98, O, 3.35, 0.00, 0.93, B],
		[1.72, C, 3.02, 84.00, 0.89, R],
		[2.15, C, 3.02, 103.00, 0.72, R],
		[2.66, C, 3.02, 79.00, 0.72, R],
		[3.45, O, 3.35, 0.00, 0.93, B],
		[4.14, C, 3.02, 84.00, 1.08, R]
	]
}

const SHEARS_JAW := {
	"id": "shears_jaw", "name": "锁口绞齿", "tell": "左剪藏腰，先交剪两次再扫脚，扫后左右各剪一刀。",
	"style": "under", "start_range": 4.60, "wait": 0.46, "rest": 0.88,
	"poses": ["under", "cross", "stamp", "rake", "cross"],
	"beats": [
		[0.80, C, 3.02, 79.00, 0.89, R],
		[1.23, C, 3.02, 103.00, 0.72, R],
		[2.05, O, 3.35, 0.00, 0.93, B],
		[2.74, C, 3.02, 84.00, 0.89, R],
		[3.18, C, 3.02, 103.00, 1.08, R]
	]
}

const SHEARS_HINGE := {
	"id": "shears_hinge", "name": "翻铰反刃", "tell": "双肘收紧，起手悬一拍；接三记细剪，再悬腕合闸。",
	"style": "under", "start_range": 4.60, "wait": 0.46, "rest": 0.95,
	"poses": ["under", "rake", "cross", "rake", "cross"],
	"beats": [
		[0.89, C, 3.02, 79.00, 0.89, R],
		[1.58, C, 3.02, 84.00, 0.89, R],
		[1.99, C, 3.02, 103.00, 0.72, R],
		[2.40, C, 3.02, 84.00, 0.72, R],
		[3.14, C, 3.02, 103.00, 1.08, R]
	]
}

const SHEARS_MILL := {
	"id": "shears_mill", "name": "走马八铰", "tell": "双臂成横，每四铰之间换一次脚；两轮的第四刀都故意延迟。",
	"style": "cross", "start_range": 4.80, "wait": 0.53, "rest": 1.10,
	"poses": ["cross", "rake", "cross", "under", "rake", "under", "rake", "cross"],
	"beats": [
		[0.83, C, 3.02, 103.00, 0.89, R],
		[1.26, C, 3.02, 84.00, 0.72, R],
		[1.68, C, 3.02, 103.00, 0.72, R],
		[2.37, C, 3.02, 79.00, 0.89, R],
		[2.95, C, 3.02, 84.00, 0.72, R],
		[3.38, C, 3.02, 79.00, 0.72, R],
		[3.80, C, 3.02, 84.00, 0.72, R],
		[4.56, C, 3.02, 103.00, 1.08, R]
	]
}

const SHEARS_TEETH := {
	"id": "shears_teeth", "name": "万齿合闸", "tell": "剪尖在额前并拢。左右三剪后踏齿，落地两急一慢，再三次绞合。",
	"style": "under", "start_range": 5.10, "wait": 0.54, "rest": 1.11,
	"poses": ["under", "cross", "rake", "stamp", "rake", "cross", "under", "rake", "under", "cross"],
	"beats": [
		[0.89, C, 3.02, 79.00, 0.89, R],
		[1.34, C, 3.02, 103.00, 0.72, R],
		[1.75, C, 3.02, 84.00, 0.72, R],
		[2.60, O, 3.35, 0.00, 0.93, B],
		[3.31, C, 3.02, 84.00, 0.89, R],
		[3.74, C, 3.02, 103.00, 0.72, R],
		[4.43, C, 3.02, 79.00, 0.89, R],
		[4.91, C, 3.02, 84.00, 0.72, R],
		[5.33, C, 3.02, 79.00, 0.72, R],
		[6.06, C, 3.02, 103.00, 1.08, R]
	]
}

const SHEARS := {
	"name":"环锯剪匠", "outfit":"shears", "kind":5, "hp":835.0, "power":20.0, "speed":3.68, "scale":1.45,
	"phases":["对齿","绞合"], "deck":[SHEARS_MARK, SHEARS_SEAM, SHEARS_POUNCE, SHEARS_JAW, SHEARS_HINGE],
	"fury":SHEARS_MILL, "encore":SHEARS_TEETH,
	"far":5.25, "cadence":[1,4,3,2,0]
}

const BELL_MEASURE := {
	"id": "bell_measure", "name": "问刑四刀", "tell": "斧背搭肩，两次劈挑都先轻后重，第二次落斧更迟。",
	"style": "hew", "start_range": 5.10, "wait": 0.53, "rest": 0.99,
	"poses": ["hew", "lift", "hew", "cleave"],
	"beats": [
		[0.96, C, 3.78, 79.00, 0.89, R],
		[1.60, C, 3.78, 90.00, 0.72, R],
		[2.19, C, 3.78, 79.00, 0.72, R],
		[3.00, C, 3.78, 112.00, 1.08, R]
	]
}

const BELL_TOLL := {
	"id": "bell_toll", "name": "六叩铜门", "tell": "钟帽前倾，三刀一组；每组最后一记压住钟舌再落。",
	"style": "lift", "start_range": 5.00, "wait": 0.53, "rest": 1.01,
	"poses": ["lift", "hew", "cleave", "lift", "hew", "cleave"],
	"beats": [
		[0.86, C, 3.78, 90.00, 0.89, R],
		[1.39, C, 3.78, 79.00, 0.72, R],
		[2.17, C, 3.78, 112.00, 0.89, R],
		[2.84, C, 3.78, 90.00, 0.89, R],
		[3.36, C, 3.78, 79.00, 0.72, R],
		[4.19, C, 3.78, 112.00, 1.08, R]
	]
}

const BELL_HANG := {
	"id": "bell_hang", "name": "吊钟出井", "tell": "竖斧跃出井口，落脚横抡三次，拖着斧尾补一记落钟。",
	"style": "vault", "start_range": 8.10, "wait": 0.53, "rest": 1.03,
	"poses": ["vault", "cleave", "lift", "under", "stamp"],
	"beats": [
		[1.02, O, 3.82, 0.00, 0.93, B],
		[1.77, C, 3.78, 112.00, 0.89, R],
		[2.32, C, 3.78, 90.00, 0.72, R],
		[2.99, C, 3.78, 79.00, 0.89, R],
		[3.87, O, 3.82, 0.00, 1.08, B]
	]
}

const BELL_RAIL := {
	"id": "bell_rail", "name": "撞槌追刑", "tell": "盾面左转，斧刃横开，钟盾扫地。随后劈挑两轮。",
	"style": "cleave", "start_range": 5.00, "wait": 0.53, "rest": 1.01,
	"poses": ["cleave", "stamp", "lift", "hew", "lift", "cleave"],
	"beats": [
		[0.90, C, 3.78, 112.00, 0.89, R],
		[1.71, O, 3.82, 0.00, 0.93, B],
		[2.42, C, 3.78, 90.00, 0.89, R],
		[2.95, C, 3.78, 79.00, 0.72, R],
		[3.57, C, 3.78, 90.00, 0.72, R],
		[4.30, C, 3.78, 112.00, 1.08, R]
	]
}

const BELL_ECHO := {
	"id": "bell_echo", "name": "隔岸回声", "tell": "斧刃低垂，劈下后牢牢刹住。拖一拍落第二刀，再接快慢两刀。",
	"style": "under", "start_range": 5.00, "wait": 0.49, "rest": 1.03,
	"poses": ["under", "hew", "lift", "cleave"],
	"beats": [
		[0.79, C, 3.78, 79.00, 0.89, R],
		[1.78, C, 3.78, 79.00, 0.89, R],
		[2.31, C, 3.78, 90.00, 0.72, R],
		[3.07, C, 3.78, 112.00, 1.08, R]
	]
}

const BELL_SWING := {
	"id": "bell_swing", "name": "摆钟换肩", "tell": "斧柄横肩，左右摆两轮，最后从举过头顶的一侧封门。",
	"style": "cleave", "start_range": 4.80, "wait": 0.50, "rest": 0.98,
	"poses": ["cleave", "lift", "wake", "lift", "hew"],
	"beats": [
		[0.88, C, 3.78, 112.00, 0.89, R],
		[1.42, C, 3.78, 90.00, 0.72, R],
		[1.98, C, 3.78, 104.00, 0.72, R],
		[2.60, C, 3.78, 90.00, 0.72, R],
		[3.37, C, 3.78, 79.00, 1.08, R]
	]
}

const BELL_VESPERS := {
	"id": "bell_vespers", "name": "暮钟八响", "tell": "盾牌抵胸，三叩一顿，重劈后再次三叩再重劈。",
	"style": "hew", "start_range": 5.40, "wait": 0.56, "rest": 1.15,
	"poses": ["hew", "cleave", "lift", "hew", "lift", "cleave", "under", "hew"],
	"beats": [
		[0.98, C, 3.78, 79.00, 0.89, R],
		[1.50, C, 3.78, 112.00, 0.72, R],
		[2.04, C, 3.78, 90.00, 0.72, R],
		[2.85, C, 3.78, 79.00, 0.89, R],
		[3.49, C, 3.78, 90.00, 0.72, R],
		[4.03, C, 3.78, 112.00, 0.72, R],
		[4.58, C, 3.78, 79.00, 0.72, R],
		[5.49, C, 3.78, 79.00, 1.08, R]
	]
}

const BELL_FUNERAL := {
	"id": "bell_funeral", "name": "送葬钟列", "tell": "盾缘先撞地，连续四斧接一次钟震；震后缓一拍，再落三斧。",
	"style": "stamp", "start_range": 5.50, "wait": 0.57, "rest": 1.19,
	"poses": ["stamp", "hew", "cleave", "lift", "under", "stamp", "lift", "cleave", "hew"],
	"beats": [
		[0.99, O, 3.82, 0.00, 0.93, B],
		[1.72, C, 3.78, 79.00, 0.89, R],
		[2.25, C, 3.78, 112.00, 0.72, R],
		[2.77, C, 3.78, 90.00, 0.72, R],
		[3.47, C, 3.78, 79.00, 0.89, R],
		[4.35, O, 3.82, 0.00, 0.93, B],
		[5.12, C, 3.78, 90.00, 0.89, R],
		[5.67, C, 3.78, 112.00, 0.72, R],
		[6.56, C, 3.78, 79.00, 1.08, R]
	]
}

const BELL := {
	"name":"沉钟刽子手", "outfit":"bell", "kind":4, "hp":985.0, "power":23.0, "speed":2.95, "scale":1.00,
	"phases":["试鸣","丧钟"], "deck":[BELL_MEASURE, BELL_TOLL, BELL_HANG, BELL_RAIL, BELL_ECHO, BELL_SWING],
	"fury":BELL_VESPERS, "encore":BELL_FUNERAL,
	"far":5.65, "cadence":[1,4,5,3,2,0]
}

const ADMIRAL_SALUTE := {
	"id": "admiral_salute", "name": "鸣舷双礼", "tell": "右刀停在盔沿，刺、横、反手三礼后换手，以同样三拍答礼。",
	"style": "foil", "start_range": 4.90, "wait": 0.45, "rest": 0.89,
	"poses": ["foil", "wake", "counter", "foil", "wake", "counter"],
	"beats": [
		[0.76, C, 3.02, 66.00, 0.89, R],
		[1.18, C, 3.02, 104.00, 0.72, R],
		[1.71, C, 3.02, 89.00, 0.72, R],
		[2.33, C, 3.02, 66.00, 0.72, R],
		[2.75, C, 3.02, 104.00, 0.72, R],
		[3.37, C, 3.02, 89.00, 1.08, R]
	]
}

const ADMIRAL_CROSS := {
	"id": "admiral_cross", "name": "交舷急令", "tell": "两刀交胸，每侧快速换刃三次；刀停在肩上才补发末令。",
	"style": "counter", "start_range": 4.80, "wait": 0.46, "rest": 0.94,
	"poses": ["counter", "wake", "foil", "wake", "counter", "foil", "wake"],
	"beats": [
		[0.77, C, 3.02, 89.00, 0.89, R],
		[1.16, C, 3.02, 104.00, 0.72, R],
		[1.57, C, 3.02, 66.00, 0.72, R],
		[2.19, C, 3.02, 104.00, 0.72, R],
		[2.61, C, 3.02, 89.00, 0.72, R],
		[3.00, C, 3.02, 66.00, 0.72, R],
		[3.70, C, 3.02, 104.00, 1.08, R]
	]
}

const ADMIRAL_BOARD := {
	"id": "admiral_board", "name": "接舷踏浪", "tell": "船首盔仰起，登舷落脚刺斩两轮，末一刀稍迟。",
	"style": "vault", "start_range": 8.40, "wait": 0.48, "rest": 0.95,
	"poses": ["vault", "foil", "counter", "under", "wake"],
	"beats": [
		[0.98, O, 3.35, 0.00, 0.93, B],
		[1.68, C, 3.02, 66.00, 0.89, R],
		[2.09, C, 3.02, 89.00, 0.72, R],
		[2.57, C, 3.02, 79.00, 0.72, R],
		[3.25, C, 3.02, 104.00, 1.08, R]
	]
}

const ADMIRAL_ANCHOR := {
	"id": "admiral_anchor", "name": "抛锚扣舷", "tell": "背鳍侧亮，低劈后踩地。借锚链回转，连换四次刀路。",
	"style": "under", "start_range": 5.00, "wait": 0.47, "rest": 0.98,
	"poses": ["under", "stamp", "counter", "wake", "foil", "under"],
	"beats": [
		[0.80, C, 3.02, 79.00, 0.89, R],
		[1.60, O, 3.35, 0.00, 0.93, B],
		[2.29, C, 3.02, 89.00, 0.89, R],
		[2.68, C, 3.02, 104.00, 0.72, R],
		[3.12, C, 3.02, 66.00, 0.72, R],
		[3.82, C, 3.02, 79.00, 1.08, R]
	]
}

const ADMIRAL_CHART := {
	"id": "admiral_chart", "name": "偏航修线", "tell": "左刀立在面前，先快刺后悬舵；连切两刀再迟一拍回正。",
	"style": "foil", "start_range": 5.10, "wait": 0.44, "rest": 0.90,
	"poses": ["foil", "counter", "wake", "foil", "counter"],
	"beats": [
		[0.75, C, 3.02, 66.00, 0.89, R],
		[1.53, C, 3.02, 89.00, 0.89, R],
		[1.98, C, 3.02, 104.00, 0.72, R],
		[2.36, C, 3.02, 66.00, 0.72, R],
		[3.06, C, 3.02, 89.00, 1.08, R]
	]
}

const ADMIRAL_WAKE := {
	"id": "admiral_wake", "name": "两舷分潮", "tell": "刀背贴腰，双斩后腾身越浪；落地低撩、平刺再反手。",
	"style": "wake", "start_range": 5.20, "wait": 0.47, "rest": 0.96,
	"poses": ["wake", "foil", "vault", "under", "foil", "counter"],
	"beats": [
		[0.79, C, 3.02, 104.00, 0.89, R],
		[1.24, C, 3.02, 66.00, 0.72, R],
		[2.10, O, 3.35, 0.00, 0.93, B],
		[2.80, C, 3.02, 79.00, 0.89, R],
		[3.22, C, 3.02, 66.00, 0.72, R],
		[3.85, C, 3.02, 89.00, 1.08, R]
	]
}

const ADMIRAL_FLAG := {
	"id": "admiral_flag", "name": "倒挂风旗", "tell": "双臂一高一低，三刀后踏地。踏后两刀，最后重复那一踏。",
	"style": "counter", "start_range": 5.00, "wait": 0.49, "rest": 1.02,
	"poses": ["counter", "under", "foil", "stamp", "under", "wake", "stamp"],
	"beats": [
		[0.83, C, 3.02, 89.00, 0.89, R],
		[1.25, C, 3.02, 79.00, 0.72, R],
		[1.66, C, 3.02, 66.00, 0.72, R],
		[2.50, O, 3.35, 0.00, 0.93, B],
		[3.19, C, 3.02, 79.00, 0.89, R],
		[3.66, C, 3.02, 104.00, 0.72, R],
		[4.50, O, 3.35, 0.00, 1.08, B]
	]
}

const ADMIRAL_BLOCKADE := {
	"id": "admiral_blockade", "name": "十道封港令", "tell": "双刃张成船锚，五刀一令。第三与第五记沉腕，两组节拍相同。",
	"style": "foil", "start_range": 5.40, "wait": 0.53, "rest": 1.14,
	"poses": ["foil", "wake", "counter", "under", "wake", "foil", "under", "counter", "foil", "wake"],
	"beats": [
		[0.86, C, 3.02, 66.00, 0.89, R],
		[1.27, C, 3.02, 104.00, 0.72, R],
		[1.88, C, 3.02, 89.00, 0.72, R],
		[2.27, C, 3.02, 79.00, 0.72, R],
		[2.99, C, 3.02, 104.00, 0.89, R],
		[3.57, C, 3.02, 66.00, 0.72, R],
		[3.97, C, 3.02, 79.00, 0.72, R],
		[4.59, C, 3.02, 89.00, 0.72, R],
		[4.98, C, 3.02, 66.00, 0.72, R],
		[5.73, C, 3.02, 104.00, 1.08, R]
	]
}

const ADMIRAL_TEMPEST := {
	"id": "admiral_tempest", "name": "黑潮十二裁", "tell": "两刀越浪，四刀压舷；再踏一次，四刀收潮，最后一刀拖长。",
	"style": "counter", "start_range": 5.50, "wait": 0.54, "rest": 1.21,
	"poses": ["counter", "foil", "vault", "under", "wake", "counter", "foil", "stamp", "under", "wake", "foil", "counter"],
	"beats": [
		[0.89, C, 3.02, 89.00, 0.89, R],
		[1.30, C, 3.02, 66.00, 0.72, R],
		[2.13, O, 3.35, 0.00, 0.93, B],
		[2.81, C, 3.02, 79.00, 0.89, R],
		[3.21, C, 3.02, 104.00, 0.72, R],
		[3.65, C, 3.02, 89.00, 0.72, R],
		[4.20, C, 3.02, 66.00, 0.72, R],
		[5.02, O, 3.35, 0.00, 0.93, B],
		[5.72, C, 3.02, 79.00, 0.89, R],
		[6.11, C, 3.02, 104.00, 0.72, R],
		[6.54, C, 3.02, 66.00, 0.72, R],
		[7.37, C, 3.02, 89.00, 1.08, R]
	]
}

const ADMIRAL := {
	"name":"黑潮提督", "outfit":"admiral", "kind":5, "hp":1200.0, "power":25.0, "speed":3.85, "scale":1.59,
	"phases":["巡航","封港"], "deck":[ADMIRAL_SALUTE, ADMIRAL_CROSS, ADMIRAL_BOARD, ADMIRAL_ANCHOR, ADMIRAL_CHART, ADMIRAL_WAKE, ADMIRAL_FLAG],
	"fury":ADMIRAL_BLOCKADE, "encore":ADMIRAL_TEMPEST,
	"far":5.25, "cadence":[1,4,5,3,6,2,0]
}
