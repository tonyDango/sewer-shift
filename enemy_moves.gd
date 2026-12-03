extends RefCounted

const RED_WINDOW := 0.34
const BLUE_WINDOW := 0.15
enum Form { CONE, LANE, RING, BOLT, FAN, GEYSER, STREAM, SHOCKWAVE }
enum Guard { BASIC, RED, EVADE }
# Each beat stores contact time, shape, reach, half-angle or lane width,
# damage multiplier, and its defensive response.
const AT := 0
const FORM := 1
const REACH := 2
const WIDTH := 3
const POWER := 4
const GUARD := 5

const NAMES := ["淤泥团","漂流快客","沉箱重甲","孢囊喷手","冠冕污王","双镰切泥手","螺钻破渠兽","弹簧泵胆"]
const NUDGE := {"name":"顶撞","style":"snap","wait":0.75,"rest":0.24,"beats":[[0.44,Form.CONE,1.55,78.0,0.78,Guard.BASIC]]}
const POUNCE := {"name":"吸气前扑","style":"lunge","wait":1.35,"rest":0.34,"beats":[[0.77,Form.CONE,1.65,65.0,1.02,Guard.BASIC]]}
const QUICK_PAIR := {"name":"摆尾连拍","style":"cut","wait":1.20,"rest":0.26,"beats":[[0.40,Form.CONE,1.65,62.0,0.75,Guard.BASIC],[0.95,Form.CONE,1.95,80.0,1.22,Guard.BASIC]]}
const SKATE := {"name":"滑步冲肩","style":"dash","wait":1.18,"rest":0.44,"beats":[[0.81,Form.LANE,1.60,0.80,1.10,Guard.BASIC]]}
const ANVIL := {"name":"铸铁横抡","style":"cut","wait":1.68,"rest":0.40,"beats":[[0.91,Form.CONE,2.95,90.0,1.20,Guard.BASIC]]}
const STAMP := {"name":"沉箱震脚","style":"stamp","wait":1.60,"rest":0.45,"beats":[[1.06,Form.RING,2.85,0.0,1.05,Guard.EVADE]]}
const SPIT := {"name":"孢囊连喷","style":"spit","wait":1.62,"rest":0.26,"beats":[[0.64,Form.BOLT,8.4,0.0,1.0,Guard.BASIC],[1.01,Form.BOLT,9.4,0.0,0.76,Guard.BASIC]]}
const TRIDENT := {"name":"三叉酸涎","style":"spit","wait":1.82,"rest":0.30,"beats":[[0.84,Form.FAN,6.6,0.22,1.05,Guard.BASIC]]}
const SICKLES := {"name":"双镰错剪","style":"cut","wait":1.15,"rest":0.34,"beats":[[0.47,Form.CONE,2.02,62.0,0.78,Guard.BASIC],[1.06,Form.CONE,2.49,82.0,1.24,Guard.RED]]}
const REAP := {"name":"回身收镰","style":"hook","wait":1.28,"rest":0.38,"beats":[[0.91,Form.CONE,2.68,102.0,1.28,Guard.RED]]}
const BORE := {"name":"破渠钻刺","style":"bore","wait":1.82,"rest":0.60,"beats":[[1.07,Form.LANE,2.25,0.96,1.25,Guard.BASIC]]}
const SCRAPE := {"name":"钻尖挑击","style":"snap","wait":1.08,"rest":0.26,"beats":[[0.48,Form.CONE,2.02,55.0,0.82,Guard.BASIC]]}
const VAULT := {"name":"弹簧坠井","style":"vault","wait":1.90,"rest":0.44,"beats":[[1.21,Form.RING,2.42,0.0,1.18,Guard.EVADE]]}
const BOUNCE := {"name":"泵胆头槌","style":"lunge","wait":1.25,"rest":0.30,"beats":[[0.77,Form.CONE,1.86,75.0,0.95,Guard.BASIC]]}
const CROWN_CUT := {"name":"王刃三奏","style":"royal","wait":1.86,"rest":0.56,"beats":[[0.65,Form.CONE,3.42,81.0,0.75,Guard.BASIC],[1.32,Form.CONE,4.04,95.0,1.03,Guard.RED],[2.09,Form.RING,3.48,0.0,0.96,Guard.EVADE]]}
const CROWN_DROP := {"name":"王冠坠潮","style":"vault","wait":2.0,"rest":0.64,"beats":[[1.40,Form.GEYSER,3.15,0.0,1.24,Guard.EVADE]]}
const CROWN_RAM := {"name":"御驾冲闸","style":"bore","wait":2.12,"rest":0.55,"beats":[[1.03,Form.LANE,2.35,1.18,1.22,Guard.BASIC],[1.63,Form.CONE,3.10,92.0,0.80,Guard.BASIC]]}
# For a stream WIDTH is its sweep half-angle (radians); for a shockwave it is propagation speed.
const PRESSURE_JET := {"name":"酸囊直喷","style":"spit","wait":2.3,"rest":1.05,"duration":0.94,"beats":[[0.91,Form.STREAM,12.2,0.0,0.95,Guard.BASIC]]}
const BRINE_SWEEP := {"name":"摆头扫喷","style":"spit","wait":2.5,"rest":1.53,"duration":1.43,"beats":[[1.12,Form.STREAM,11.6,0.37,1.04,Guard.BASIC]]}
const SUMP_WAVE := {"name":"沉箱裂地","style":"stamp","wait":2.30,"rest":0.59,"beats":[[1.04,Form.SHOCKWAVE,8.4,5.8,0.92,Guard.BASIC]]}
const PUMP_WAVE := {"name":"弹簧破浪","style":"vault","wait":2.30,"rest":0.57,"beats":[[1.17,Form.SHOCKWAVE,6.7,6.5,1.04,Guard.BASIC]]}
const CROWN_WAVES := {"name":"王冠双震","style":"stamp","wait":2.82,"rest":0.60,"beats":[[1.14,Form.SHOCKWAVE,10.0,6.4,0.80,Guard.BASIC],[2.38,Form.SHOCKWAVE,10.8,7.2,0.85,Guard.BASIC]]}
const PATTERNS := [
	[POUNCE,NUDGE,NUDGE], [SKATE,QUICK_PAIR], [ANVIL,STAMP],
	[SPIT,TRIDENT], [CROWN_CUT,CROWN_DROP,CROWN_RAM],
	[SICKLES,REAP], [BORE,SCRAPE,BORE], [VAULT,BOUNCE]
]
const START_RANGE := [2.30,3.55,7.70,11.3,9.0,2.45,5.80,5.2]
const ENCOUNTERS := [
	[0,0,0,0,0,1,3,5,5],
	[0,0,0,1,1,2,3,5,5,7],
	[0,0,0,1,1,2,2,3,5,5,6,7],
	[0,0,1,1,2,2,3,3,5,5,6,7,7],
	[0,1,1,2,2,3,3,5,5,6,6,7]
]

static func choose(kind: int, index: int, distance: float, below_half: bool, wave: int = 0) -> Dictionary:
	if kind == 3:
		if index%3==0: return PRESSURE_JET
		if wave>=1 and index%3==1: return BRINE_SWEEP
		return SPIT if index%3==2 else TRIDENT
	if kind == 2 and (distance>3.2 or index%3==0): return SUMP_WAVE
	if kind == 7 and index%3==0: return PUMP_WAVE
	if kind == 4 and (index%3==0 or distance>5.45): return CROWN_WAVES
	if kind == 4 and below_half and index%4 == 3:
		return CROWN_CUT
	if kind == 4 and distance > 4.28:
		return CROWN_DROP if index%2 == 0 else CROWN_RAM
	if kind == 2 and distance > 2.65:
		return ANVIL
	if kind == 6 and distance > 2.20:
		return BORE
	if kind == 7 and distance > 2.45:
		return VAULT
	if kind == 1 and distance > 2.15:
		return SKATE
	var pattern: Array = PATTERNS[kind]
	return pattern[index % pattern.size()]

static func approach(kind: int, distance: float, phase: float, direction: Vector3, busy: bool) -> Vector3:
	var lateral := Vector3(-direction.z,0,direction.x)
	if kind == 3:
		return direction * (-0.58 if distance<4.8 else (0.0 if distance<7.8 else 1.0)) + lateral * sin(phase*0.86)*0.28
	if busy and distance < 1.6:
		return lateral * sin(phase*1.3)*0.42
	if kind in [1,5]:
		return (direction + lateral * sin(phase*1.65)*0.44).normalized()
	return direction
