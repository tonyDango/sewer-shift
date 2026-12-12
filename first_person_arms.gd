extends Node3D

const Techniques = preload("res://first_person_techniques.gd")
const Body = preload("res://keeper_body.gd")
const Outfits = preload("res://wardrobe_models.gd")
const Motion = preload("res://melee_motion.gd")

# Keyframes give the grip center and the axis from the hand to the rubber cup.
# Positive X points toward the outside of each hand before mirroring into camera space.
const GUARD := Vector3(0.325, -0.285, -0.435)
const READY := Vector3(0.24, 0.49, -0.84)
const SWEEP := [
	[0.0, GUARD, READY],
	[0.22, Vector3(0.46,-0.19,-0.34), Vector3(0.63,0.66,-0.40)],
	[Motion.LIGHT_HIT[0], Vector3(0.11,-0.17,-0.58), Vector3(-0.62,0.27,-0.73)],
	[0.60, Vector3(-0.045,-0.20,-0.56), Vector3(-0.90,0.02,-0.44)],
	[0.83, Vector3(0.19,-0.31,-0.45), Vector3(-0.17,0.21,-0.96)],
	[1.0, GUARD, READY]
]
const RISING := [
	[0.0, GUARD, READY],
	[0.22, Vector3(0.415,-0.395,-0.36), Vector3(0.62,-0.24,-0.75)],
	[Motion.LIGHT_HIT[1], Vector3(0.12,-0.135,-0.57), Vector3(-0.51,0.50,-0.69)],
	[0.66, Vector3(0.005,-0.045,-0.48), Vector3(-0.77,0.58,-0.27)],
	[0.84, Vector3(0.20,-0.19,-0.38), Vector3(-0.21,0.79,-0.59)],
	[1.0, GUARD, READY]
]
const THRUST := [
	[0.0, GUARD, READY],
	[0.24, Vector3(0.38,-0.24,-0.29), Vector3(-0.12,0.20,-0.97)],
	[Motion.LIGHT_HIT[2], Vector3(0.115,-0.11,-0.76), Vector3(-0.12,0.13,-0.98)],
	[0.59, Vector3(0.097,-0.105,-0.79), Vector3(-0.13,0.09,-0.99)],
	[0.78, Vector3(0.27,-0.24,-0.49), Vector3(0.05,0.25,-0.97)],
	[1.0, GUARD, READY]
]
const SCISSORS := [
	[0.0, GUARD, READY],
	[0.24, Vector3(0.45,-0.05,-0.385), Vector3(0.49,0.71,-0.50)],
	[Motion.LIGHT_HIT[3], Vector3(0.12,-0.20,-0.60), Vector3(-0.67,0.10,-0.74)],
	[0.67, Vector3(0.045,-0.32,-0.55), Vector3(-0.76,-0.21,-0.61)],
	[0.85, Vector3(0.26,-0.335,-0.45), Vector3(-0.08,0.13,-0.99)],
	[1.0, GUARD, READY]
]
const COUNTERWEIGHT := [
	[0.0, GUARD, READY],
	[0.23, Vector3(0.285,-0.235,-0.45), Vector3(-0.02,0.65,-0.76)],
	[0.49, Vector3(0.397,-0.31,-0.35), Vector3(0.57,0.52,-0.64)],
	[0.72, Vector3(0.36,-0.27,-0.38), Vector3(0.42,0.61,-0.68)],
	[1.0, GUARD, READY]
]
const SLAM := [
	[0.0, GUARD, READY],
	[0.14, Vector3(0.38,-0.365,-0.38), Vector3(0.31,0.32,-0.90)],
	[Motion.TAKEOFF, Vector3(0.405,-0.25,-0.37), Vector3(0.39,0.67,-0.63)],
	[0.39, Vector3(0.38,0.025,-0.43), Vector3(0.26,0.82,-0.52)],
	[Motion.APEX, Vector3(0.33,0.085,-0.41), Vector3(0.14,0.87,-0.47)],
	[0.55, Vector3(0.32,0.082,-0.43), Vector3(0.11,0.84,-0.54)],
	[Motion.LANDING, Vector3(0.235,-0.385,-0.635), Vector3(-0.11,-0.48,-0.87)],
	[0.77, Vector3(0.23,-0.406,-0.62), Vector3(-0.09,-0.58,-0.81)],
	[0.88, Vector3(0.28,-0.295,-0.51), Vector3(0.04,0.14,-0.99)],
	[1.0, GUARD, READY]
]
const LIGHT_TRACKS := [SWEEP, RISING, THRUST, SCISSORS]

var action_id := ""
var action_phase := 0.0
var action_side := 1.0

func set_action(id: String,t: float,side: float = 1.0) -> void:
	action_id = id if (Techniques.CLIPS.has(id) or Techniques.Field.HANDS.has(id) or id=="air_slam") else ""
	action_phase = clampf(t,0.0,1.0)
	action_side = side

var finish_shader := Shader.new()
var bells: Array = []
var limbs: Array = []
var ease_walk := 0.0

func setup(accent: Color) -> void:
	if not limbs.is_empty():
		set_accent(accent)
		return
	finish_shader.code = """
shader_type spatial;
render_mode unshaded;

uniform vec4 pigment : source_color;
uniform bool timber = false;
varying vec3 object_point;
varying vec3 eye_normal;
void vertex() {
	object_point = VERTEX;
	eye_normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 n = normalize(eye_normal);
	float light = 0.80 + 0.26 * dot(n, normalize(vec3(-0.45,0.70,0.75)));
	float grain = 1.0;
	if (timber) {
		float azimuth = atan(object_point.z,object_point.x);
		float fiber = sin(azimuth*21.0 + 0.75*sin(azimuth*5.0 + object_point.y*8.3));
		grain = 0.96 + 0.04*fiber + 0.018*sin(azimuth*53.0 - object_point.y*4.0);
	}
	float gloss = timber ? 0.023 : 0.065;
	float rim = pow(max(0.0, dot(n,normalize(vec3(-0.21,0.58,0.80)))),15.0);
	ALBEDO = pigment.rgb * light * grain + vec3(gloss*rim);
}
"""
	for side: float in [-1.0, 1.0]:
		# The real hands and tools are shared with the visible full-body model.
		# Viewed from behind, the character's -X hand is screen-right.
		var arm: Array = Body._arm(self, -side, "FPLeft" if side < 0 else "FPRight", accent)
		(arm[1] as Node3D).reparent(self, false)
		(arm[2] as Node3D).reparent(self, false)
		limbs.append(arm)
		_finish_tools(arm)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pose(0.0, 0.0, 0.0, 0.0, 1, false, false)

func set_outfit(id: String) -> void:
	Outfits.apply(self, id, limbs)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _finish_tools(arm: Array) -> void:
	var plunger := (arm[2] as Node3D).get_node("Plunger") as Node3D
	for pair: Array in [["BeechHandle",Color("#ba8a52")],["RubberBell",Color("#ce503e")],["SuctionCavity",Color("#8c352c")]]:
		var mat := ShaderMaterial.new()
		mat.shader = finish_shader
		mat.set_shader_parameter("timber",pair[0] == "BeechHandle")
		mat.set_shader_parameter("pigment",pair[1])
		(plunger.get_node(pair[0]) as MeshInstance3D).material_override = mat
	var cups: Array[Node3D] = [plunger.get_node("RubberBell"),plunger.get_node("SuctionCavity")]
	bells.append(cups)

func _compress_cup(i: int, progress: float, landing: bool) -> void:
	var squeeze := 0.0
	if landing:
		squeeze = smoothstep(Motion.LANDING-0.022,Motion.LANDING+0.012,progress)*(1.0-smoothstep(Motion.LANDING+0.020,Motion.LANDING+0.105,progress))
	for cup: Node3D in bells[i]:
		cup.scale = Vector3(1.0+0.065*squeeze,1.0-0.19*squeeze,1.0+0.065*squeeze)
		# Compress the bell toward its socket, keeping rubber and wooden handle joined.
		cup.position.y = 0.392*(1.0-cup.scale.y)

func set_accent(accent: Color) -> void:
	for arm: Array in limbs:
		for band: MeshInstance3D in arm[3]:
			band.material_override = Body._mat(accent)

func pose(dt: float, phase: float, walk: float, progress: float, stage: int, heavy: bool, active: bool, link_next: int = 0, link_at: float = 1.0, prepared_entry: float = 0.0) -> void:
	ease_walk = lerpf(ease_walk, clampf(walk, 0.0, 1.0), 1.0-exp(-12.0*dt))
	var sway := Vector3(sin(phase*7.5)*0.012, absf(cos(phase*7.5))*0.014, cos(phase*7.5)*0.008)*ease_walk
	sway.y += sin(phase*2.1)*0.0025
	for i in limbs.size():
		var side := -1.0 if i == 0 else 1.0
		_compress_cup(i,action_phase if action_id=="air_slam" else progress,action_id=="air_slam")
		var grip := GUARD
		var shaft := READY
		if action_id=="air_slam":
			var dive := _grip_pose(i,1,true,action_phase)
			grip = dive[0]
			shaft = dive[1]
		elif not action_id.is_empty():
			var action_pose := Techniques.sample(action_id,action_phase,i,action_side)
			grip = action_pose[0]
			shaft = action_pose[1]
		elif active:
			var time := clampf(progress,0.0,1.0)
			if prepared_entry > 0.0 and not heavy and time < 0.23:
				time += prepared_entry * (1.0-smoothstep(0.0,0.23,time))
			var sample := _grip_pose(i, stage, heavy, time)
			var locked_time := clampf(link_at,0.70,0.999)
			if link_next > 0 and not heavy and time >= locked_time:
				var follow_through := _grip_pose(i, stage, false, minf(time, locked_time+0.06))
				var entry := 0.12*smoothstep(0.0,0.16,1.0-locked_time)
				var next_windup := _grip_pose(i, link_next, false, entry)
				var blend := smoothstep(locked_time, 1.0, time)
				sample[0] = follow_through[0].lerp(next_windup[0],blend)
				sample[1] = follow_through[1].lerp(next_windup[1],blend)
			grip = sample[0]
			shaft = sample[1]
		grip.x *= side
		shaft.x *= side
		_place_arm(limbs[i], side, grip+sway, shaft.normalized())

func _grip_pose(index: int, stage: int, heavy: bool, t: float) -> Array[Vector3]:
	var strike := clampi(stage, 1, 4)
	var dominant := (strike == 2 and index == 0) or (strike != 2 and index == 1)
	var track: Array = SLAM if heavy else (LIGHT_TRACKS[strike-1] if dominant or strike == 4 else COUNTERWEIGHT)
	var result := _sample(track, t)
	if strike == 4 and not heavy:
		var side := -1.0 if index == 0 else 1.0
		var separation := sin(t*PI)
		result[0] += Vector3(0,side*0.044,-side*0.047)*separation
	return result

func _sample(track: Array, t: float) -> Array[Vector3]:
	var k := 1
	while k < track.size()-1 and t > float(track[k][0]):
		k += 1
	var before: Array = track[k-1]
	var after: Array = track[k]
	var u := inverse_lerp(float(before[0]),float(after[0]),t)
	var prev: Array = track[maxi(0,k-2)]
	var next: Array = track[mini(track.size()-1,k+1)]
	var grip := (before[1] as Vector3).cubic_interpolate(after[1],prev[1],next[1],u)
	var dir := (before[2] as Vector3).cubic_interpolate(after[2],prev[2],next[2],u)
	return [grip,dir]

func _bone_transform(a: Vector3, b: Vector3, rest_length: float) -> Transform3D:
	var y := a.direction_to(b)*-1.0
	var x := Vector3.RIGHT.slide(y).normalized()
	if x.length_squared() < 0.03:
		x = Vector3.FORWARD.slide(y).normalized()
	var z := x.cross(y).normalized()
	var axes := Basis(x,y*(a.distance_to(b)/rest_length),z)
	return Transform3D(axes,a)

func _place_arm(arm: Array, side: float, grip: Vector3, axis: Vector3) -> void:
	var shoulder := Vector3(side*0.35,-0.38,0.06)
	shoulder.z -= clampf((-grip.z-0.50)*0.50,0.0,0.17)
	shoulder.y += clampf((grip.y+0.22)*0.38,0.0,0.13)
	var pole := Vector3(side*0.81,-0.92,0.08)
	var body_side := -side
	var local_axis := preload("res://character/hand_pose.gd").axis(body_side)
	var local_z := Vector3.UP.slide(local_axis).normalized()
	var local_frame := Basis(local_axis.cross(local_z),local_axis,local_z)
	var elbowward := (shoulder-grip).normalized().lerp((pole-grip).normalized(),0.40)
	var fore_z := elbowward.slide(axis).normalized()
	if fore_z.length_squared() < 0.01:
		fore_z = Vector3.DOWN.slide(axis).normalized()
	var wrist_basis := Basis(axis.cross(fore_z),axis,fore_z)*local_frame.transposed()
	var wrist := grip-wrist_basis*preload("res://character/hand_pose.gd").centre(body_side)
	# Analytic two-bone solve keeps the forearm attached even at full extension.
	var reach := shoulder.distance_to(wrist)
	var chain := shoulder.direction_to(wrist)
	var upper := 0.390
	var lower := 0.340
	var length_scale := maxf(1.0,reach/(upper+lower-0.004))
	upper *= length_scale
	lower *= length_scale
	var along := (reach*reach+upper*upper-lower*lower)/(2.0*maxf(0.001,reach))
	var away := (pole-shoulder).slide(chain).normalized()
	var elbow := shoulder+chain*along+away*sqrt(maxf(0.0,upper*upper-along*along))
	(arm[0] as Node3D).transform = _bone_transform(shoulder,elbow,0.390)
	(arm[1] as Node3D).transform = _bone_transform(elbow,wrist,0.340)
	(arm[2] as Node3D).transform = Transform3D(wrist_basis,wrist)
