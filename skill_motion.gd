extends RefCounted

const Q_SECONDS := 0.84
const E_SECONDS := 1.02
const R_SECONDS := 2.38
const COOLDOWN := 10.0
const NAMES := {"q":"破流钻击", "e":"翻潮剪", "r":"逆流断潮"}
const Q_HITS := [0.29, 0.50, 0.72]
const E_HITS := [0.38, 0.72]
const R_HITS := [0.45, 0.54, 0.63, 0.82]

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
			var advance := 0.54*smoothstep(0.32,0.45,t) + 0.16*smoothstep(0.46,0.54,t) + 0.13*smoothstep(0.56,0.63,t) + 0.17*smoothstep(0.72,0.82,t)
			var weave := 0.32*smoothstep(0.34,0.45,t)-0.63*smoothstep(0.46,0.54,t)+0.58*smoothstep(0.55,0.63,t)-0.27*smoothstep(0.70,0.82,t)
			return Vector2(finisher_travel*advance,weave)
	return Vector2.ZERO
