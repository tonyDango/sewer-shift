extends RefCounted

const Moves = preload("res://enemy_moves.gd")
# All authored angles are in degrees. Yaw and roll mirror with the striking hand.
# Torso poses store rotation, translation (in body lengths), and relative height.
const READY := [Vector3.ZERO, Vector3.ZERO, 1.0]
const WIND := {
	"rake":[Vector3(8, 58, -26),Vector3(0.1, -0.07, -0.1),0.9],
	"cross":[Vector3(-5, -40, -11),Vector3(-0.1, 0.04, -0.08),1.04],
	"under":[Vector3(20, 37, 19),Vector3(0.06, -0.11, -0.1),0.82],
	"hew":[Vector3(-28, -16, 9),Vector3(0, 0.11, -0.14),1.09],
	"lift":[Vector3(16, 34, -21),Vector3(0.08, -0.09, -0.09),0.88],
	"cleave":[Vector3(-11, 64, 19),Vector3(-0.11, 0.04, -0.1),0.96],
	"foil":[Vector3(-10, -38, -9),Vector3(-0.09, 0.04, -0.12),1.03],
	"wake":[Vector3(2, 69, -18),Vector3(0.11, -0.04, -0.1),0.97],
	"counter":[Vector3(-9, -30, 26),Vector3(-0.12, 0.07, -0.08),1.01],
	"hook":[Vector3(6,66,-16),Vector3(0.08,-0.06,-0.08),0.96],
	"cut":[Vector3(-10,40,19),Vector3(-0.09,0.00,-0.04),1.00],
	"royal":[Vector3(-23,-18,8),Vector3(0,0.05,-0.11),1.05],
	"snap":[Vector3(9,14,-8),Vector3(0.03,-0.04,-0.16),0.92],
	"bore":[Vector3(1,-5,8),Vector3(0.03,-0.06,-0.18),0.72],
	"vault":[Vector3(-16,2,-5),Vector3(0,-0.04,-0.14),0.66],
	"stamp":[Vector3(-31,32,-24),Vector3(0.16,0.10,-0.06),1.08],
	"dash":[Vector3(7,48,26),Vector3(-0.18,-0.05,-0.10),0.83],
	"lunge":[Vector3(-10,-21,-7),Vector3(0.08,-0.04,-0.20),0.90]
}
const IMPACT := {
	"hook":[Vector3(18,-43,-16),Vector3(-0.10,-0.05,0.10),0.94],
	"cut":[Vector3(8,-61,9),Vector3(0.08,0,0.12),0.94],
	"royal":[Vector3(23,-23,-11),Vector3(0,-0.05,0.14),0.88],
	"snap":[Vector3(14,-18,6),Vector3(0,0,0.25),1.03],
	"bore":[Vector3(8,0,-4),Vector3(0,-0.03,0.29),0.95],
	"vault":[Vector3(22,-5,2),Vector3(0,-0.08,0.10),0.72],
	"stamp":[Vector3(10,-54,17),Vector3(-0.07,-0.06,0.14),0.80],
	"dash":[Vector3(14,-30,-27),Vector3(0.18,-0.06,0.21),0.88],
	"lunge":[Vector3(19,5,3),Vector3(0.03,0.01,0.39),0.97]
}
# Shoulder rotation, elbow bend, and the tool's independent orientation.
const ARMS := {
	"rake":[Vector3(-43, 64, 72),-69.0,Vector3(33, 18, 67)],
	"cross":[Vector3(-99, -49, -21),-71.0,Vector3(10, -52, -68)],
	"under":[Vector3(-29, 41, 20),-29.0,Vector3(123, 18, 33)],
	"hew":[Vector3(-156, -13, 41),-61.0,Vector3(-48, 1, 6)],
	"lift":[Vector3(-34, 37, 57),-37.0,Vector3(128, 15, 32)],
	"cleave":[Vector3(-92, 65, 73),-40.0,Vector3(17, 67, 92)],
	"foil":[Vector3(-74, -34, 15),-73.0,Vector3(82, 0, 23)],
	"wake":[Vector3(-62, 59, 83),-51.0,Vector3(35, 29, 85)],
	"counter":[Vector3(-126, -30, 53),-59.0,Vector3(-18, -41, -57)],
	"hook":[Vector3(-38,67,56),-82.0,Vector3(21,30,71)],
	"cut":[Vector3(-101,31,88),-38.0,Vector3(4,71,79)],
	"royal":[Vector3(-160,-11,15),-42.0,Vector3(-25,-12,-8)],
	"snap":[Vector3(-33,-18,12),-49.0,Vector3(49,-17,9)],
	"vault":[Vector3(-109,13,62),-79.0,Vector3(-57,13,53)],
	"stamp":[Vector3(-145,42,48),-55.0,Vector3(-21,15,63)],
	"bore":[Vector3(-46,-14,33),-49.0,Vector3(47,12,17)],
	"dash":[Vector3(-56,55,59),-68.0,Vector3(27,-11,77)],
	"lunge":[Vector3(-73,35,14),-87.0,Vector3(77,8,7)]
}
# Opening silhouettes identify the complete string before the first glint.
const OPEN_TORSO := {
	"sickle_fold":[Vector3(-3,-8,4),Vector3(0,-0.06,-0.05),0.93],
	"sickle_weave":[Vector3(-4,26,13),Vector3(-0.06,0.03,-0.02),1.04],
	"drill_lance":[Vector3(12,0,0),Vector3(0,-0.06,-0.18),0.81],
	"drill_return":[Vector3(-6,42,-23),Vector3(0.10,-0.05,-0.13),0.81],
	"drill_fault":[Vector3(0,-19,36),Vector3(-0.13,-0.06,-0.11),0.79],
	"drill_jack":[Vector3(25,2,4),Vector3(0,-0.07,0.03),0.92],
	"pump_twin":[Vector3(5,0,3),Vector3(0,-0.06,0),0.81],
	"pump_overrun":[Vector3(-8,20,14),Vector3(0.12,-0.08,-0.07),0.53],
	"king_triplet":[Vector3(-4,28,6),Vector3(0.05,-0.02,-0.04),0.98],
	"king_coda":[Vector3(12,61,-18),Vector3(0.10,-0.065,-0.06),0.91]
}
const LATE_GUARDS := {
	"shears_mark":["rake","hew"],
	"shears_seam":["rake","rake"],
	"shears_pounce":["vault","under"],
	"shears_jaw":["under","counter"],
	"shears_hinge":["under","under"],
	"shears_mill":["wake","wake"],
	"shears_teeth":["cross","cross"],
	"bell_measure":["hew","snap"],
	"bell_toll":["lift","counter"],
	"bell_hang":["royal","lift"],
	"bell_rail":["cleave","foil"],
	"bell_echo":["under","stamp"],
	"bell_swing":["wake","rake"],
	"bell_vespers":["royal","cross"],
	"bell_funeral":["under","hew"],
	"admiral_salute":["hew","under"],
	"admiral_cross":["cross","cross"],
	"admiral_board":["vault","rake"],
	"admiral_anchor":["under","wake"],
	"admiral_chart":["foil","royal"],
	"admiral_wake":["under","under"],
	"admiral_flag":["royal","lift"],
	"admiral_blockade":["wake","wake"],
	"admiral_tempest":["hew","hew"],
}
const FOLDED_SICKLE := [Vector3(-84,-38,-7),-77.0,Vector3(9,-35,-55)]
const KING_CROSS := [Vector3(-122,-52,39),-60.0,Vector3(1,32,-72)]
const KING_DRAG := [Vector3(-30,43,53),-14.0,Vector3(129,17,42)]
const LEFT_PALM := [Vector3(-82,9,19),-15.0,Vector3(76,3,7)]
const ARM_IDLE := [Vector3(-16,5,14),-25.0,Vector3(4,14,-25)]
const ARM_CONTACT := [Vector3(-74,-45,-19),-9.0,Vector3(97,-46,-20)]
const ARM_PLANT := [Vector3(-49,-23,29),-15.0,Vector3(137,-6,-12)]
const ARM_GUARD := [Vector3(-58,-24,17),-83.0,Vector3(-28,-13,-27)]
const ARM_DROP := [Vector3(-72,22,42),-12.0,Vector3(138,14,42)]

static func arm(shoulder: Node3D, angles: Vector3, bend: float, tool_angles: Vector3) -> void:
	var elbow: Node3D = shoulder.get_meta("elbow")
	var grip: Node3D = shoulder.get_meta("grip")
	shoulder.rotation = angles * (PI/180.0)
	elbow.rotation.x = deg_to_rad(bend)
	grip.basis = (shoulder.basis*elbow.basis).inverse()*Basis.from_euler(tool_angles*(PI/180.0))

static func _mirror(a: Vector3, side: float) -> Vector3:
	return Vector3(a.x,a.y*side,a.z*side)

static func _hand(kind: int, beat_index: int) -> int:
	return beat_index%2 if kind==5 else 0

static func _mix(a: Array, b: Array, t: float) -> Array:
	return [a[0].lerp(b[0],t), a[1].lerp(b[1],t), lerpf(a[2],b[2],t)]

static func _arm_mix(a: Array, b: Array, t: float) -> Array:
	return [a[0].lerp(b[0],t),lerpf(a[1],b[1],t),a[2].lerp(b[2],t)]

static func _body(key: Array, side: float) -> Array:
	return [_mirror(key[0],side), Vector3(key[1].x*side,key[1].y,key[1].z), key[2]]

static func _style(attack: Dictionary, n: int) -> String:
	var poses: Array = attack.get("poses",[])
	var key := String(poses[n]) if n<poses.size() else String(attack.get("style","snap"))
	return key if WIND.has(key) else "snap"

static func _strike(style: String, guard: int, side: float) -> Array:
	if guard==Moves.Guard.RED:
		# BladeBind predicts this same root transform for the contact frame.
		return [Vector3(0.24,-side*0.52,-side*0.17)*(180.0/PI), Vector3(0,-0.052,0), 1.0]
	return _body(IMPACT[style],side)

static func _strike_arm(style: String, primary: bool, guard: int) -> Array:
	if style in ["vault","stamp"] and guard!=Moves.Guard.RED: return ARM_DROP
	if not primary: return ARM_GUARD
	if guard==Moves.Guard.RED: return ARM_CONTACT
	return [Vector3(-86,-14,5),-11.0,Vector3(89,-6,9)]

static func _prepped_arm(style: String, primary: bool, kind: int, opening_id: String) -> Array:
	if LATE_GUARDS.has(opening_id):
		return ARMS[LATE_GUARDS[opening_id][0 if primary else 1]]
	match opening_id:
		"sickle_draw": return ARMS[style] if primary else [Vector3(-12,42,64),-26.0,Vector3(-9,16,73)]
		"sickle_fold": return FOLDED_SICKLE
		"sickle_weave": return ARMS["royal"] if primary else ARMS["hook"]
		"king_triplet": return KING_CROSS if primary else ARM_GUARD
		"king_coda": return KING_DRAG if primary else ARM_IDLE
		"king_seal": return ARM_PLANT if primary else LEFT_PALM
	if primary or style in ["vault","stamp"] or (kind==5 and style=="cut"): return ARMS[style]
	return ARM_GUARD

static func _finish(model: Node3D, frame: Array) -> void:
	var puppet: Node3D = model.get_meta("puppet")
	var size := float(model.get_meta("size"))
	var height := float(frame[2])
	puppet.rotation = frame[0]*(PI/180.0)
	puppet.position = frame[1]*size
	puppet.scale = Vector3(1.0+(1.0-height)*0.37,height,1.0+(1.0-height)*0.24)*size

static func apply(model: Node3D, attack: Dictionary, elapsed: float, beat_index: int) -> void:
	var beats: Array = attack.beats
	var n := clampi(beat_index,0,beats.size()-1)
	var kind := int(model.get_meta("kind"))
	var hand := _hand(kind,n)
	var prev_hand := _hand(kind,maxi(n-1,0))
	var side := -1.0 if hand==0 else 1.0
	var prev_side := -1.0 if prev_hand==0 else 1.0
	var style := _style(attack,n)
	var opening_id := String(attack.get("id","")) if n==0 else ""
	var prev_style := _style(attack,maxi(n-1,0))
	var guard := int(beats[n][Moves.GUARD])
	var prev_guard := int(beats[maxi(0,n-1)][Moves.GUARD])
	var start := float(beats[n-1][Moves.AT]) if n>0 else 0.0
	var deadline := float(beats[n][Moves.AT])
	var duration := maxf(deadline-start,0.01)
	var progress := clampf((elapsed-start)/duration,0,1)
	var swing_length := minf(duration*0.36,0.14 if style in ["hook","snap","lunge"] else 0.19)
	var swing := smoothstep(deadline-swing_length,deadline,elapsed)
	var wind := smoothstep(0.0,minf(duration*0.54,maxf(0.12,duration-0.38)),elapsed-start)
	var after := maxf(0,elapsed-deadline) if n==beats.size()-1 else 0.0
	var rest := maxf(float(attack.rest),0.01)
	var exhausted := smoothstep(0.0,minf(0.16,rest*0.30),after)
	var recover := smoothstep(rest*0.65,rest,after)
	var previous := _strike(prev_style,prev_guard,prev_side) if n>0 else READY
	var frame := _mix(_mix(previous,_body(OPEN_TORSO.get(opening_id,WIND[style]),side),wind),_strike(style,guard,side),swing)
	var flight := 0.0
	if style=="vault":
		var airborne := clampf((progress-0.26)/0.74,0,1)
		flight = sin(airborne*PI)
		if kind==7: flight = 1.0-pow(1.0-flight,1.7)
		frame[1].y += flight*(1.48 if kind==7 else 1.12)
		frame[2] += flight*0.37
	elif style=="stamp":
		frame[1].y += sin(progress*PI)*0.16
	var open_pose := _body([Vector3(25,-13,13),Vector3(-0.07,-0.065,0.12),0.83],side)
	if kind==6: open_pose = [Vector3(36,9,10),Vector3(0,-0.02,0.12),0.80]
	if kind==7: open_pose = [Vector3(10,23,18),Vector3(0,-0.06,0),0.64]
	_finish(model,_mix(_mix(frame,open_pose,exhausted),READY,recover))
	var parts: Array = model.get_meta("appendages")
	if model.has_meta("boots"):
		var legs: Array = model.get_meta("boots")
		for i in 2:
			var limb_side := -1.0 if i==0 else 1.0
			var from_arm := _strike_arm(prev_style,i==prev_hand,prev_guard) if n>0 else ARM_IDLE
			var pose := _arm_mix(from_arm,_prepped_arm(style,i==hand,kind,opening_id),wind)
			pose = _arm_mix(pose,_strike_arm(style,i==hand,guard),swing)
			pose = _arm_mix(_arm_mix(pose,ARM_PLANT if i==hand else ARM_IDLE,exhausted),ARM_IDLE,recover)
			arm(parts[i],_mirror(pose[0],limb_side),pose[1],_mirror(pose[2],limb_side))
			var previous_leg := -prev_side*0.38 if n>0 else 0.0
			var step := lerpf(lerpf(previous_leg,side*0.34,wind),-side*0.38,swing)
			legs[i].rotation = Vector3(lerpf(step*limb_side-flight*0.76,-0.31*limb_side,exhausted)*(1-recover),0,flight*limb_side*0.23)
	elif kind==6:
		var drill := parts[0] as Node3D
		var pointing := deg_to_rad(-45.0 if style=="stamp" else (11.0 if style=="bore" else 18.0))
		var nose := lerpf(lerpf(-0.10 if n>0 else 0.0,pointing,wind),-0.10,swing)
		drill.rotation = Vector3(lerpf(nose,0.34,exhausted)*(1-recover),0.0,elapsed*18.0+sin(progress*PI)*2.7)
		if recover>0.0: drill.rotation.z = lerp_angle(drill.rotation.z,0.0,recover)
	elif kind==7:
		for i in parts.size():
			var piston := parts[i] as Node3D
			var lead := -1.0 if i==0 else 1.0
			var tuck := wind*(1-swing)
			var spring := lerpf(0.73 if n>0 else 1.0,0.48,wind)+0.65*flight
			spring = lerpf(spring,0.73,swing)
			var angle := lead*(0.48 if style=="dash" else 0.18)*tuck-0.35*flight
			piston.scale.y = lerpf(lerpf(spring,0.60,exhausted),1.0,recover)
			piston.rotation.x = lerpf(angle,-lead*0.17,exhausted)*(1-recover)

static func blade_guard(model: Node3D, amount: float, poised: bool) -> void:
	var arms: Array = model.get_meta("appendages")
	for i in 2:
		_brace_arm(arms[i],i,int(model.get_meta("kind")),amount,poised)

static func _brace_arm(limb: Node3D, slot: int, kind: int, amount: float, poised: bool) -> void:
	var side := -1.0 if slot==0 else 1.0
	# The counter presents the edge at eye level; an ordinary catch closes
	# the grips across the chest. Blend from the actual current swing.
	var shoulder := Vector3(-84,-32,14) if poised else Vector3(-62,-29,26)
	var elbow := -72.0 if poised else -84.0
	var blade := Vector3(-18,44,66) if poised else Vector3(-9,21,46)
	if slot==1 and kind==4:
		shoulder = Vector3(-49,-18,55)
		blade = Vector3(0,-12,33)
	var forearm: Node3D = limb.get_meta("elbow")
	var grip: Node3D = limb.get_meta("grip")
	var before := [limb.quaternion,forearm.quaternion,grip.quaternion]
	arm(limb,_mirror(shoulder,side),elbow,_mirror(blade,side))
	limb.quaternion = (before[0] as Quaternion).slerp(limb.quaternion,amount)
	forearm.quaternion = (before[1] as Quaternion).slerp(forearm.quaternion,amount)
	grip.quaternion = (before[2] as Quaternion).slerp(grip.quaternion,amount)

static func parrying_hand(model: Node3D, attack_index: int, amount: float, perfect: bool) -> void:
	var kind := int(model.get_meta("kind"))
	var offhand := 1-_hand(kind,attack_index)
	var arms: Array = model.get_meta("appendages")
	_brace_arm(arms[offhand],offhand,kind,amount,perfect)

static func guard_reaction(model: Node3D, t: float, perfect: bool) -> void:
	var release := smoothstep(0.46,1.0,t)
	var impact := 1.0-smoothstep(0.12,0.74,t)
	var braced := [Vector3(-9,14,-7),Vector3(-0.05,-0.065,-0.06),0.91]
	var turn := [Vector3(2,-31,7),Vector3(0.045,-0.035,0.07),0.98]
	_finish(model,_mix(turn if perfect else braced,READY,release))
	var arms: Array = model.get_meta("appendages")
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		arm(arms[i],_mirror(ARM_IDLE[0],side),ARM_IDLE[1],_mirror(ARM_IDLE[2],side))
	blade_guard(model,1.0-release,perfect)
	if perfect:
		var hand := arms[0].get_meta("grip") as Node3D
		hand.rotate_y(0.55*sin(t*PI))
	var legs: Array = model.get_meta("boots")
	(legs[0] as Node3D).rotation.x = -0.39*impact
	(legs[1] as Node3D).rotation.x = 0.22*impact

static func broken(model: Node3D, t: float) -> void:
	var sink := smoothstep(0.0,0.19,t)
	var recoil := (1.0-smoothstep(0.0,0.16,t))*0.22
	var fold := [Vector3(27,-9,14),Vector3(-0.08,-0.22,0.10),0.70]
	_finish(model,_mix([Vector3(-18,8,-5),Vector3(0,0,-0.06),1.0],fold,sink))
	var parts: Array = model.get_meta("appendages")
	if model.has_meta("boots"):
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			var pose := _arm_mix(ARMS["cross"],ARM_PLANT,sink)
			arm(parts[i],_mirror(pose[0],side),pose[1],_mirror(pose[2],side))
			(model.get_meta("boots")[i] as Node3D).rotation.x = side*(0.53*sink+recoil)
	elif int(model.get_meta("kind"))==6:
		(parts[0] as Node3D).rotation = Vector3(0.62*sink,0.0,0.0)
	else:
		for piston: Node3D in parts:
			piston.scale.y = lerpf(1.0,0.58,sink)
			piston.rotation.x = -0.18*sink

static func execution_site(model: Node3D) -> Vector3:
	var body: Node3D = model.get_meta("puppet")
	match int(model.get_meta("kind")):
		6: # The drill spindle sits in front of the shell.
			var spindle: Node3D = model.get_meta("appendages")[0]
			return spindle.to_global(Vector3(-0.05,0.055,0.20))
		7: return body.to_global(Vector3(-0.05,0.48,0.53))
		_: return body.to_global(Vector3(-0.05,0.84,0.51))

static func executed(model: Node3D, t: float, rising := 0.0) -> void:
	# Root-space staging keeps the combatants registered through every camera cut.
	var kind := int(model.get_meta("kind"))
	var catch := smoothstep(0.0,0.24,t)
	var hit := smoothstep(0.49,0.55,t)
	var fall := smoothstep(0.59,0.91,t)
	var kneel := [Vector3(27,-9,14),Vector3(-0.08,-0.22,0.10),0.70]
	var pinned := [Vector3(6,-21,11),Vector3(-0.07,-0.20,0.06),0.77]
	var thrown := [Vector3(-34,14,-17),Vector3(0.06,-0.045,-0.22),0.90]
	var spent := [Vector3(40,16,24),Vector3(0.10,-0.26,-0.09),0.64]
	if kind==6:
		pinned = [Vector3(7,11,-8),Vector3(0.03,-0.10,0.06),0.85]
		thrown = [Vector3(-21,-38,19),Vector3(-0.11,0.04,-0.16),1.02]
		spent = [Vector3(13,-37,44),Vector3(-0.15,-0.10,-0.06),0.68]
	elif kind==7:
		pinned = [Vector3(3,-13,6),Vector3(0,-0.08,0.06),0.75]
		thrown = [Vector3(-14,9,-18),Vector3(0.045,0.14,-0.12),1.17]
		spent = [Vector3(17,-8,35),Vector3(-0.12,-0.09,0),0.54]
	var torso := _mix(_mix(_mix(kneel,pinned,catch),thrown,hit),spent,fall)
	_finish(model,_mix(torso,READY,rising))
	var parts: Array = model.get_meta("appendages")
	if model.has_meta("boots"):
		_execution_arms(model,parts,catch,hit,fall,rising)
	elif kind==6:
		# Twist against the catch; the spindle kicks back and coasts to a stop.
		var spin := sin(t*PI*15.0)*0.22*catch*(1.0-hit)+hit*(2.0+smoothstep(0.53,0.80,t)*2.4)
		var drill := parts[0] as Node3D
		drill.rotation = Vector3(lerpf(lerpf(0.62,0.08,catch),-0.62,hit)+fall*1.39,
			-0.35*catch+0.91*hit-0.43*fall,spin)*(1.0-rising)
	else:
		for i in parts.size():
			# Loss of pressure travels from one support to the other.
			var off := float(i)*0.095
			var kick := smoothstep(0.49+off*0.34,0.56+off*0.34,t)
			var drop := smoothstep(0.60+off,0.76+off,t)
			var piston := parts[i] as Node3D
			var extension := lerpf(lerpf(0.58,0.45,catch),1.48-i*0.25,kick)
			piston.scale.y = lerpf(lerpf(extension,0.27+i*0.14,drop),1.0,rising)
			piston.rotation = Vector3(-0.18+0.48*kick-0.52*drop,0,(1-2*i)*(0.15*catch+0.27*drop))*(1.0-rising)

static func _execution_arms(model: Node3D, parts: Array, catch: float, hit: float, fall: float, rising: float) -> void:
	var legs: Array = model.get_meta("boots")
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		# One wrist is trapped low; the free hand tries to peel off the bind.
		# At contact the hands spring apart and the blades fall outside the face.
		var trapped := [Vector3(-52,12,40),-44.0,Vector3(100,32,75)] if i==0 else [Vector3(-68,-33,-8),-81.0,Vector3(66,-26,10)]
		var flung := [Vector3(-38,23,87),-18.0,Vector3(62,44,102)]
		var slack := [Vector3(-8,26,36),-12.0,Vector3(137,23,41)]
		var arm_pose := _arm_mix(_arm_mix(_arm_mix(ARM_PLANT,trapped,catch),flung,hit),slack,fall)
		arm_pose = _arm_mix(arm_pose,ARM_IDLE,rising)
		arm(parts[i],_mirror(arm_pose[0],side),arm_pose[1],_mirror(arm_pose[2],side))
		var leg := legs[i] as Node3D
		var bend := lerpf(lerpf(side*0.53,side*0.35,catch),-side*0.32,hit)
		leg.rotation = Vector3(lerpf(bend,-1.15 if i==0 else 0.48,fall),0,side*(0.10*catch+0.22*fall))*(1.0-rising)

# A non-damaging entrance into the next phase. Silhouette widens and settles
# before the next opening pose. Never borrows either defensive signal color.
static func phase(model: Node3D, progress: float) -> void:
	if model.get_meta("deathblow_rise",false):
		if progress < 0.33:
			executed(model,1.0,smoothstep(0.0,0.33,progress))
			return
		progress = (progress-0.33)/0.67
	var amount := smoothstep(0.0,0.30,progress)*(1.0-smoothstep(0.68,1.0,progress))
	var kind := int(model.get_meta("kind"))
	var frame := [Vector3(-18,0,0),Vector3(0,0.10,-0.08),1.10]
	var outfit := str(model.get_meta("outfit",""))
	if outfit == "shears": frame = [Vector3(7,24,-17),Vector3(0,-0.04,-0.12),0.85]
	if outfit == "bell": frame = [Vector3(-29,-18,5),Vector3(0,0.14,-0.08),1.13]
	if outfit == "admiral": frame = [Vector3(-9,42,11),Vector3(0,0.08,-0.15),1.07]
	if kind==6: frame = [Vector3(-22,-22,9),Vector3(0,0.06,-0.12),1.12]
	if kind==7: frame = [Vector3(-8,0,0),Vector3(0,0.13,-0.03),1.22]
	_finish(model,_mix(READY,frame,amount))
	var parts: Array = model.get_meta("appendages")
	if model.has_meta("boots"):
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			var stance := "cut" if kind==5 else "royal"
			if outfit=="shears": stance="cross"
			if outfit=="bell": stance="hew" if i==0 else "foil"
			if outfit=="admiral": stance="hew" if i==0 else "under"
			var pose := _arm_mix(ARM_IDLE,ARMS[stance],amount)
			arm(parts[i],_mirror(pose[0],side),pose[1],_mirror(pose[2],side))
			(model.get_meta("boots")[i] as Node3D).rotation.x = -side*0.20*amount
	elif kind==6:
		(parts[0] as Node3D).rotation = Vector3(-0.18*amount,0,sin(progress*PI*4)*amount)
	elif kind==7:
		for part: Node3D in parts: part.scale.y=1.0+0.63*amount
