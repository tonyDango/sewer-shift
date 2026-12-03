extends RefCounted

# Each row stores right/left wrist offsets and shaft heading, followed by chest
# rotation and hip displacement. The fully drawn stance is shared with release.
const REST := [0.0,Vector3(-0.095,-0.39,0.31),Vector3(-21,38,-8),Vector3(0.11,-0.42,0.29),Vector3(24,35,8),Vector3(2,0,0),Vector3(0,-0.051,0)]
const END := [1.0,REST[1],REST[2],REST[3],REST[4],REST[5],REST[6]]
const DRAW := [1.0,Vector3(-0.22,-0.32,-0.14),Vector3(-2,8,-38),Vector3(0.22,-0.38,-0.04),Vector3(2,7,41),Vector3(16,-24,-7),Vector3(-0.065,-0.23,-0.135)]
const CHARGE := [
	REST,
	[0.27,Vector3(-0.19,-0.36,0.14),Vector3(-10,23,-26),Vector3(0.17,-0.40,0.23),Vector3(12,18,21),Vector3(8,-13,-3),Vector3(-0.023,-0.13,-0.036)],
	DRAW]
const THRUST := [
	REST,
	[0.13,Vector3(-0.15,-0.27,0.045),Vector3(-5,7,-22),Vector3(0.16,-0.35,0.31),Vector3(23,20,15),Vector3(13,-16,-5),Vector3(-0.033,-0.15,-0.059)],
	[0.41,Vector3(0.075,-0.13,0.75),Vector3(-2,1,25),Vector3(0.21,-0.42,-0.03),Vector3(36,-3,-19),Vector3(22,24,5),Vector3(.036,-.185,.175)],
	[0.58,Vector3(0.055,-0.16,0.68),Vector3(0,-2,46),Vector3(0.21,-0.42,0.03),Vector3(29,-6,-12),Vector3(17,22,4),Vector3(.035,-.15,.12)],
	END]
const POWER_THRUST := [
	[0.0,DRAW[1],DRAW[2],DRAW[3],DRAW[4],DRAW[5],DRAW[6]],
	[0.13,Vector3(-0.23,-0.35,-0.17),Vector3(-8,6,-51),Vector3(0.24,-0.38,-0.15),Vector3(8,7,63),Vector3(18,-15,-5),Vector3(-.044,-.27,-.17)],
	[0.41,Vector3(0.076,-0.12,0.70),Vector3(-3,2,64),Vector3(-0.064,-0.21,0.72),Vector3(2,0,-57),Vector3(29,2,0),Vector3(0,-.24,.25)],
	[0.54,Vector3(0.08,-0.15,0.73),Vector3(3,0,88),Vector3(-0.063,-0.23,0.70),Vector3(-2,-2,-85),Vector3(25,6,3),Vector3(.02,-.22,.23)],
	[0.75,Vector3(-0.02,-0.36,0.43),Vector3(-13,16,30),Vector3(0.06,-0.28,0.40),Vector3(19,24,-28),Vector3(12,-5,-1),Vector3(0,-.13,.062)],
	END]
const JUMP := [
	REST,
	[0.24,Vector3(-0.20,-0.45,0.15),Vector3(-47,25,-17),Vector3(0.12,-0.36,0.42),Vector3(17,33,24),Vector3(10,10,2),Vector3(0,-.15,.03)],
	[0.48,Vector3(-0.23,-0.20,0.28),Vector3(-54,26,-25),Vector3(0.25,-0.18,0.23),Vector3(50,43,33),Vector3(-5,5,2),Vector3(.024,-.07,.02)],
	[0.72,Vector3(-0.20,-0.38,0.33),Vector3(-40,21,-19),Vector3(0.18,-0.42,0.29),Vector3(38,19,17),Vector3(19,-4,1),Vector3(0,-.24,.04)],
	END]
const BODY := {"charge":CHARGE,"thrust":THRUST,"charged_thrust":POWER_THRUST,"jump":JUMP}

const G := Vector3(0.325,-0.285,-0.435)
const A := Vector3(0.24,0.49,-0.84)
const FREST := [0.0,G,A,G,A]
const FEND := [1.0,G,A,G,A]
const FDRAW := [1.0,Vector3(0.45,-.38,-.29),Vector3(-.23,.14,-.97),Vector3(.405,-.40,-.32),Vector3(-.27,.15,-.98)]
const FP_CHARGE := [
	FREST,
	[0.34,Vector3(.39,-.34,-.35),Vector3(.03,.27,-.96),Vector3(.36,-.34,-.37),Vector3(.12,.32,-.94)],
	FDRAW]
const FP_THRUST := [
	FREST,
	[.13,Vector3(.40,-.32,-.32),Vector3(-.14,.23,-.96),Vector3(.35,-.30,-.45),Vector3(.31,.45,-.82)],
	[.41,Vector3(.15,-.14,-.79),Vector3(-.07,.08,-.99),Vector3(.42,-.32,-.30),Vector3(.41,.42,-.82)],
	[.59,Vector3(.19,-.18,-.72),Vector3(-.08,.08,-.99),Vector3(.395,-.33,-.348),Vector3(.36,.38,-.85)],
	FEND]
const FP_POWER := [
	[0.0,FDRAW[1],FDRAW[2],FDRAW[3],FDRAW[4]],
	[.13,Vector3(.44,-.38,-.25),Vector3(-.18,.13,-.99),Vector3(.43,-.40,-.26),Vector3(-.21,.16,-.99)],
	[.41,Vector3(.15,-.13,-.83),Vector3(-.03,.025,-.99),Vector3(.12,-.20,-.80),Vector3(-.04,.07,-.99)],
	[.60,Vector3(.155,-.15,-.74),Vector3(-.03,.05,-.99),Vector3(.14,-.19,-.74),Vector3(-.04,.07,-.99)],
	FEND]
const FP_JUMP := [
	FREST,
	[.24,Vector3(.35,-.33,-.42),Vector3(.43,.24,-.87),Vector3(.33,-.36,-.45),Vector3(.27,.3,-.92)],
	[.48,Vector3(.42,-.22,-.36),Vector3(.47,.58,-.66),Vector3(.41,-.20,-.39),Vector3(.55,.48,-.70)],
	[.72,Vector3(.34,-.38,-.45),Vector3(.45,.31,-.83),Vector3(.32,-.35,-.44),Vector3(.36,.23,-.90)],
	FEND]
const HANDS := {"charge":FP_CHARGE,"thrust":FP_THRUST,"charged_thrust":FP_POWER,"jump":FP_JUMP}

static func feet(action: String, side: float, t: float, altitude: float) -> Vector3:
	if action=="jump" or action=="air_slam":
		var tuck := clampf(altitude/1.02,0.0,1.0)
		return Vector3(side*(.035+.028*tuck),tuck*(.29 if side<0.0 else .19),(-.18 if side<0.0 else -.26)*tuck)
	var push := smoothstep(.07,.41,t)*(1.0-smoothstep(.58,1.0,t))
	if action=="charge":
		return Vector3(side*.045*t,0.0,side*.13*t)
	var draw := 1.0-smoothstep(.0,.24,t) if action=="charged_thrust" else 0.0
	return Vector3(side*(.071*push+.045*draw),maxf(0.0,sin(PI*minf(t/.41,1.0)))*(.15 if side<0.0 else .035),-side*(.25*push-.13*draw))
