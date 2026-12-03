extends RefCounted

const Q_SECONDS := 0.84
const E_SECONDS := 1.02
const R_SECONDS := 3.72
const R_APEX := 1.18
const COOLDOWN := 10.0
const NAMES := {"q":"破流钻击", "e":"翻潮剪", "r":"逆流断潮"}
const Q_HITS := [0.29, 0.50, 0.72]
const E_HITS := [0.38, 0.72]
const R_HITS := [0.415, 0.515, 0.602, 0.815]

static func duration(id: String) -> float:
	match id:
		"q": return Q_SECONDS
		"e": return E_SECONDS
		"r": return R_SECONDS
	return 0.0

static func contacts(id: String) -> Array:
	match id:
		"q": return Q_HITS
		"e": return E_HITS
		"r": return R_HITS
	return []

# Components are metres along the attack axis and toward the chosen flank.
# These are absolute displacements so a boundary clamp or dropped frame cannot add extra travel.
static func displacement(id: String, t: float, finisher_travel: float) -> Vector2:
	match id:
		"q":
			var lunge := 1.42*smoothstep(0.13,0.29,t) + 1.34*smoothstep(0.34,0.50,t) + 2.05*smoothstep(0.55,0.72,t)
			return Vector2(lunge, 0.0)
		"e":
			var flank := 1.80*smoothstep(0.10,0.36,t) - 1.14*smoothstep(0.52,0.76,t)
			return Vector2(0.70*smoothstep(0.13,0.38,t)+1.10*smoothstep(0.55,0.72,t),flank)
		"r":
			var advance := 0.50*smoothstep(0.325,R_HITS[0],t) + 0.17*smoothstep(0.430,R_HITS[1],t) + 0.13*smoothstep(0.54,R_HITS[2],t) + 0.20*smoothstep(0.65,R_HITS[3],t)
			var weave := 0.48*smoothstep(0.33,R_HITS[0],t)-0.91*smoothstep(0.432,R_HITS[1],t)+0.71*smoothstep(0.545,R_HITS[2],t)-0.28*smoothstep(0.65,R_HITS[3],t)
			var sidestep := lerpf(2.18,1.0,smoothstep(0.0,4.4,finisher_travel))
			return Vector2(finisher_travel*advance,weave*sidestep)
	return Vector2.ZERO

# The rise accelerates off the leading leg, hangs through the upper hold,
# then falls faster than the take-off as the two plungers close.
static func burst_height(t: float) -> float:
	if t<0.625 or t>=R_HITS[3]:
		return 0.0
	if t<0.718:
		var up := inverse_lerp(0.625,0.718,t)
		return R_APEX*(1.0-pow(1.0-up,2.15))
	var down := inverse_lerp(0.718,R_HITS[3],t)
	return R_APEX*(1.0-pow(down,2.9))
