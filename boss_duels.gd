extends RefCounted

const M = preload("res://enemy_moves.gd")
const R = M.Guard.RED
const B = M.Guard.EVADE
const N = M.Guard.BASIC
const C = M.Form.CONE
const L = M.Form.LANE
const O = M.Form.RING


const SICKLE_DRAW = {"name": "错金拔镰", "style": "hook", "wait": 0.84, "rest": 0.39, "beats": [[0.88, C, 2.65, 100, 1.04, R]]}
const SICKLE_FOLD = {"name": "叠刃双响", "style": "cut", "wait": 0.88, "rest": 0.43, "beats": [[0.74, C, 2.54, 78, 0.82, R], [1.48, C, 2.58, 94, 1.12, R]]}
const SICKLE_LEAP = {"name": "脱钩践浪", "style": "vault", "wait": 1.05, "rest": 0.52, "beats": [[1.06, O, 2.72, 0, 1.17, B]]}
const SICKLE_HILT = {"name": "探手推柄", "style": "snap", "wait": 0.67, "rest": 0.34, "beats": [[0.53, C, 1.9, 62, 0.73, N]]}

const DRILL_LANCE = {"name": "引线破渠", "style": "bore", "wait": 0.86, "rest": 0.53, "beats": [[0.98, L, 1.45, 0.92, 1.02, B]]}
const DRILL_RING = {"name": "反牙旋淤", "style": "stamp", "wait": 0.87, "rest": 0.53, "beats": [[0.92, O, 3.12, 0, 1.13, B]]}
const DRILL_DOUBLE = {"name": "贯流回钻", "style": "bore", "wait": 1.05, "rest": 0.53, "beats": [[0.85, L, 1.45, 0.88, 0.85, B], [1.67, O, 2.65, 0, 1.1, B]]}
const DRILL_JAB = {"name": "沉头试压", "style": "snap", "wait": 0.68, "rest": 0.32, "beats": [[0.56, C, 2.05, 55, 0.73, N]]}

const PISTON_DROP = {"name": "高压坠井", "style": "vault", "wait": 0.87, "rest": 0.5, "beats": [[1.16, O, 3.03, 0, 1.14, B]]}
const PISTON_TWIN = {"name": "弹簧二叠", "style": "vault", "wait": 0.93, "rest": 0.45, "beats": [[0.93, O, 2.56, 0, 0.84, B], [1.81, O, 3.48, 0, 1.15, B]]}
const PISTON_SWEEP = {"name": "开阀扫线", "style": "dash", "wait": 0.78, "rest": 0.42, "beats": [[0.85, L, 1.58, 1.06, 0.97, B]]}
const PISTON_RAM = {"name": "顶杆点额", "style": "lunge", "wait": 0.66, "rest": 0.3, "beats": [[0.56, C, 2.08, 70, 0.75, N]]}

const KING_DRAW = {"name": "金阀斩令", "style": "royal", "wait": 0.8, "rest": 0.43, "beats": [[0.88, C, 3.55, 89, 1.0, R]]}
const KING_TRIPLET = {"name": "断流三奏", "style": "royal", "wait": 1.03, "rest": 0.57, "beats": [[0.76, C, 3.55, 89, 0.8, R], [1.51, C, 3.62, 96, 0.93, R], [2.39, O, 3.83, 0, 1.08, B]]}
const KING_BREAK = {"name": "越闸坠冠", "style": "vault", "wait": 0.91, "rest": 0.51, "beats": [[1.13, O, 3.26, 0, 1.17, B]]}
const KING_CODA = {"name": "蓝潮·赤断", "style": "royal", "wait": 0.92, "rest": 0.56, "beats": [[0.82, O, 3.28, 0, 0.79, B], [1.67, C, 3.62, 96, 1.13, R]]}
const KING_PALM = {"name": "铜印压肩", "style": "lunge", "wait": 0.72, "rest": 0.4, "beats": [[0.61, C, 2.9, 63, 0.71, N]]}

const ROSTER: = [
	{"name": "双镰守闸人", "kind": 5, "hp": 220.0, "power": 12.0, "speed": 3.1, "scale": 1.12, 
	"deck": [SICKLE_DRAW, SICKLE_LEAP, SICKLE_FOLD, SICKLE_HILT, SICKLE_LEAP], "fury": SICKLE_FOLD}, 
	{"name": "沉渠钻师", "kind": 6, "hp": 305.0, "power": 14.0, "speed": 2.82, "scale": 1.31, 
	"deck": [DRILL_LANCE, DRILL_RING, DRILL_DOUBLE, DRILL_JAB, DRILL_LANCE], "fury": DRILL_DOUBLE}, 
	{"name": "九折泵胆", "kind": 7, "hp": 390.0, "power": 16.5, "speed": 3.35, "scale": 1.42, 
	"deck": [PISTON_DROP, PISTON_SWEEP, PISTON_TWIN, PISTON_RAM, PISTON_DROP], "fury": PISTON_TWIN}, 
	{"name": "冠冕污王", "kind": 4, "hp": 545.0, "power": 19.0, "speed": 2.75, "scale": 1.0, 
	"deck": [KING_DRAW, KING_BREAK, KING_TRIPLET, KING_PALM, KING_CODA], "fury": KING_TRIPLET}
]

const RESPITE: = 2.2
var index: = -1
var cleared: = 0
var break_left: = 0.0

func reset() -> void :
	index = -1
	cleared = 0
	break_left = 0.0

func summon(fight) -> void :
	index += 1
	var spec: Dictionary = ROSTER[index]
	var player: Vector3 = fight.hero.position
	var place: Vector3 = fight._bound(player + fight._view_direction() * 7.0, fight.LIMIT - 1.5)
	if place.distance_squared_to(player) < 25.0:
		place = player.move_toward(Vector3.ZERO, 7.0)
	var mob = fight._spawn_at(spec.kind, place)
	mob.life = spec.hp
	mob.hp = mob.life
	mob.speed = spec.speed
	mob.size *= float(spec.scale)
	mob.timer = 0.55
	mob.body.name = "DuelBoss%d" % (index + 1)
	mob.body.set_meta("boss_duel", true)
	mob.body.set_meta("size", float(mob.body.get_meta("size")) * float(spec.scale))
	mob.body.rotation.y = atan2(player.x - place.x, player.z - place.z)
	fight.EnemyVisual.neutral(mob.body)
	fight.feedback.emit("boss", 1.0)

func choose(chain: int, enraged: bool) -> Dictionary:
	var entry: Dictionary = ROSTER[index]
	var deck: Array = entry.deck
	var slot: = chain % (deck.size() + 1 if enraged else deck.size())
	return entry.fury if slot == deck.size() else deck[slot]

func cleared_boss(fight) -> void :
	cleared += 1
	if cleared == ROSTER.size():
		return
	break_left = RESPITE
	fight.hp = minf(fight.max_hp, fight.hp + 24.0)
	fight._gain_pressure(18.0)
	fight.xp = fight.xp_next

func tick(fight, dt: float) -> void :
	if not fight.mobs.is_empty() or fight.xp >= fight.xp_next:
		return
	if cleared == ROSTER.size():
		fight._end(true)
		return
	break_left = maxf(0.0, break_left - dt)
	if break_left <= 0.0:
		summon(fight)

func current_tell(fight) -> Dictionary:
	if index < 0 or fight.mobs.is_empty(): return {}
	var mob = fight.mobs[0]
	if mob.hp <= 0.0 or mob.move.is_empty() or mob.beat_index >= mob.move.beats.size(): return {}
	var beat: Array = mob.move.beats[mob.beat_index]
	var guard: = int(beat[M.GUARD])
	if guard != R and guard != B: return {}
	var window: = M.RED_WINDOW if guard == R else M.BLUE_WINDOW
	var left: = float(beat[M.AT]) - float(mob.attack_elapsed)
	if left <= 0.0 or left > window: return {}
	return {"mob": mob, "name": str(mob.move.name), "cue": "red" if guard == R else "blue", 
		"remaining": left, "window": window, "direction": fight.hero.position.direction_to(mob.body.position)}

func describe(fight) -> Dictionary:
	var boss_name: = str(ROSTER[maxi(0, index)].name)
	var data: = {"boss_index": index + 1, "boss_total": ROSTER.size(), "boss_name": boss_name, "boss_cleared": cleared, 
		"boss_rest": break_left, "boss_move": "", "boss_cue": "", "boss_enraged": false, "boss_hp": 0.0, "boss_max": 0.0, 
		"wave": "决斗 %d / %d   ·   %s" % [index + 1, ROSTER.size(), boss_name]}
	if fight.mobs.is_empty(): return data
	var mob = fight.mobs[0]
	data.boss_hp = maxf(0.0, mob.hp)
	data.boss_max = mob.life
	data.boss_enraged = mob.hp < mob.life * 0.5
	if not mob.move.is_empty() and mob.beat_index < mob.move.beats.size():
		data.boss_move = mob.move.name
	data.boss_cue = current_tell(fight).get("cue", "")
	return data
