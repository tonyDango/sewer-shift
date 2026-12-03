extends RefCounted

const DuelPose = preload("res://duel_poses.gd")
const Bind = preload("res://blade_bind.gd")
const Warning = preload("res://enemy_warning.gd")
const Blade = preload("res://blade_geometry.gd")
static var edge_shader: ShaderMaterial
static var edge_cache: = {}
const Moves = preload("res://enemy_moves.gd")
static var flare_material: ShaderMaterial
static var outline: ShaderMaterial
static var flare_quad: QuadMesh
static var blue_flare: ShaderMaterial
static var blue_rim: ShaderMaterial

static func setup(model: Node3D) -> void :
	if flare_quad == null:
		flare_quad = QuadMesh.new()
		flare_quad.size = Vector2(1.25, 1.25)
		flare_material = ShaderMaterial.new()
		flare_material.shader = preload("res://enemy_red_glint.gdshader")
		blue_flare = ShaderMaterial.new()
		blue_flare.shader = preload("res://boss_blue_glint.gdshader")
		blue_rim = ShaderMaterial.new()
		blue_rim.shader = preload("res://boss_blue_rim.gdshader")
		outline = ShaderMaterial.new()
		outline.shader = preload("res://enemy_red_rim.gdshader")
	if edge_shader == null:
		edge_shader = ShaderMaterial.new()
		edge_shader.shader = preload("res://blade_edge.gdshader")
	var star: = MeshInstance3D.new()
	star.name = "ParryGlint"
	star.mesh = flare_quad
	star.material_override = flare_material
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.layers = 8
	star.visible = false
	star.extra_cull_margin = 2.0
	star.position = Vector3(0, 1.13, 0.33) * float(model.get_meta("size"))
	model.add_child(star)
	model.set_meta("flare", star)
	model.set_meta("red", false)
	var kind: = int(model.get_meta("kind"))
	for hand in (2 if kind == 5 else (1 if kind == 4 else 0)):
		var grip: = Blade.grip(model, hand)
		(grip.get_node("HotSteel") as MeshInstance3D).material_override = outline
		var key: = kind * 2 + hand
		if not edge_cache.has(key): edge_cache[key] = Blade.glow_mesh(kind, hand)
		var blade: = MeshInstance3D.new()
		blade.name = "LiveEdge"
		blade.mesh = edge_cache[key]
		blade.material_override = edge_shader
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade.layers = 8
		blade.visible = false
		grip.add_child(blade)
	var puppet: = model.get_meta("puppet") as Node3D
	var body_mesh: = puppet.get_child(0) as MeshInstance3D
	model.set_meta("skin_mesh", body_mesh)

static func set_red(model: Node3D, enabled: bool) -> void :
	enabled = enabled and model.get_meta("boss_duel", false) and int(model.get_meta("kind")) in [4, 5]
	if bool(model.get_meta("red", false)) == enabled:
		return
	model.set_meta("red", enabled)
	var marker: = model.get_meta("flare") as MeshInstance3D
	if enabled:
		marker.material_override = flare_material
	marker.visible = enabled or bool(model.get_meta("blue", false))
	if not enabled and model.has_meta("live_edge"):
		var edge: = model.get_meta("live_edge") as MeshInstance3D
		edge.visible = false
		(edge.get_parent().get_node("HotSteel") as MeshInstance3D).visible = false

static func set_blue(model: Node3D, enabled: bool) -> void :
	if enabled == bool(model.get_meta("blue", false)): return
	model.set_meta("blue", enabled)
	var flare: = model.get_meta("flare") as MeshInstance3D
	var skin: = model.get_meta("skin_mesh") as MeshInstance3D
	skin.material_overlay = blue_rim if enabled else null
	if enabled:
		flare.material_override = blue_flare
		flare.scale = Vector3.ONE * clampf(float(model.get_meta("size")) * 1.28, 1.5, 2.28)
	flare.visible = enabled or bool(model.get_meta("red", false))

static func neutral(model: Node3D) -> void :
	set_blue(model, false)
	set_red(model, false)
	var puppet: = model.get_meta("puppet") as Node3D
	puppet.rotation = Vector3.ZERO
	puppet.position = Vector3.ZERO
	puppet.scale = Vector3.ONE * float(model.get_meta("size"))
	if model.has_meta("boots"):
		stride(model, 0, 0)
		return
	for limb: Node3D in model.get_meta("appendages", []):
		limb.rotation = Vector3.ZERO
		limb.scale = Vector3.ONE

static func stride(model: Node3D, phase: float, move: float) -> void :
	var arms: Array = model.get_meta("appendages")
	var boots: Array = model.get_meta("boots")
	for i in 2:
		var side: = -1.0 if i == 0 else 1.0
		var gait: = sin(phase * 5.4) * side * move
		boots[i].rotation.x = 0.39 * gait
		DuelPose.arm(arms[i], Vector3(-16.0 - 15 * gait, side * 5.0, side * 14.0), -25.0, Vector3(4.0, side * 14.0, - side * 25.0))


static func _weapon_pose(model: Node3D, attack: Dictionary, elapsed: float, beat_index: int, stun: float) -> void :
	var arms: Array = model.get_meta("appendages")
	var legs: Array = model.get_meta("boots")
	var puppet: Node3D = model.get_meta("puppet")
	var mag: = float(model.get_meta("size"))
	var kind: = int(model.get_meta("kind"))
	if stun > 0:
		for i in 2:
			var sign_side: = -1.0 if i == 0 else 1.0
			DuelPose.arm(arms[i], Vector3(-67, sign_side * 20, sign_side * 56), -30.0, Vector3(-28, 0, - sign_side * 68))
			legs[i].rotation.x = sign_side * 0.24
		puppet.rotation = Vector3(-0.3, 0.11, 0.12)
		puppet.position.y = -0.02 * mag
		Bind.recoil(model, stun)
		return
	var beats: Array = attack.beats
	var n: = mini(beat_index, beats.size() - 1)
	var prev: = float(beats[n - 1][Moves.AT]) if n > 0 else 0.0
	var deadline: = float(beats[n][Moves.AT])
	var local: = elapsed - prev
	var gap: = deadline - prev
	var left: = deadline - elapsed
	var load_pose: = smoothstep(0.0, maxf(0.1, gap - Moves.RED_WINDOW - 0.04), local)
	var swing: = smoothstep(-0.135, 0.0, - left)
	var reset: = smoothstep(0.035, float(attack.rest), elapsed - deadline) if n == beats.size() - 1 else 0.0
	var prep: = load_pose * (1.0 - swing) * (1.0 - reset)
	var slash: = swing * (1.0 - reset)
	var previous_cut: = (1.0 - load_pose) if n > 0 else 0.0
	var strike_hand: = n % 2 if kind == 5 else 0
	var hero_side: = -1.0 if strike_hand == 0 else 1.0
	var both: bool = attack.style in ["stamp", "vault"] or (kind == 4 and n == 2)
	for i in 2:
		var side: = -1.0 if i == 0 else 1.0
		var primary: = i == strike_hand or both
		var reach: = 1.0 if primary else 0.4
		var last: = previous_cut * (1.0 if i == (n - 1) % 2 or kind != 5 else 0.45)
		var high: = Vector3(-153.0, side * 17.0, side * 42.0) if kind != 5 or both else Vector3(-138.0, side * 40.0, side * 68.0)
		var low: = Vector3(-74.0, - side * 45.0, - side * 19.0)
		var rest: = Vector3(-14.0, side * 7.0, side * 16.0)
		var angles: = rest + (high - rest) * prep * reach + (low - rest) * (slash * reach + last)
		var pole_start: = Vector3(4.0, side * 14.0, - side * 25.0)
		var pole_high: = Vector3(-27.0, side * 18.0, - side * 34.0)
		var pole_strike: = Vector3(97.0, - side * 46.0, - side * 20.0)
		var tool: = pole_start + (pole_high - pole_start) * prep * reach + (pole_strike - pole_start) * (slash * reach + last)
		DuelPose.arm(arms[i], angles, -25.0 - 39.0 * prep * reach + 16.0 * slash * reach, tool)
		legs[i].rotation.x = side * hero_side * (prep * 0.34 - slash * 0.38)
	puppet.rotation = Vector3(-0.12 * prep + 0.24 * slash, hero_side * (0.45 * prep - 0.52 * slash), hero_side * (0.092 * prep - 0.17 * slash))
	puppet.position.y = mag * (-0.01 * prep - 0.052 * slash)
	puppet.scale = Vector3.ONE * mag
	if attack.style == "vault" or attack.style == "stamp":
		var travel: = clampf((local / gap - 0.3) / 0.7, 0, 1)
		puppet.position.y += 4.0 * travel * (1.0 - travel) * mag * (1.45 if attack.style == "vault" else 0.31)

static func duel_stance(model: Node3D, progress: float) -> void :
	set_red(model, false)
	set_blue(model, false)
	Warning.pulse(model, Moves.Guard.BASIC)
	DuelPose.phase(model, clampf(progress, 0.0, 1.0))

static func _duel_pose(model: Node3D, attack: Dictionary, elapsed: float, beat_index: int) -> void :
	DuelPose.apply(model, attack, elapsed, beat_index)
	var cue: = Moves.Guard.BASIC
	var left: = 0.0
	if beat_index < attack.beats.size():
		var beat: Array = attack.beats[beat_index]
		left = float(beat[Moves.AT]) - elapsed
		if left > 0.0:
			if beat[Moves.GUARD] == Moves.Guard.RED and left <= Moves.RED_WINDOW: cue = Moves.Guard.RED
			if beat[Moves.GUARD] == Moves.Guard.EVADE and left <= Moves.BLUE_WINDOW: cue = Moves.Guard.EVADE
	Warning.pulse(model, cue)
	set_red(model, cue == Moves.Guard.RED)
	set_blue(model, cue == Moves.Guard.EVADE)
	var marker: Node3D = model.get_meta("flare")
	var kind: = int(model.get_meta("kind"))
	if cue == Moves.Guard.RED and kind in [4, 5]:
		var hand: = beat_index % 2 if kind == 5 else 0
		var grip: = Blade.grip(model, hand)
		var live: = grip.get_node("LiveEdge") as MeshInstance3D
		if model.has_meta("live_edge") and model.get_meta("live_edge") != live:
			var old: MeshInstance3D = model.get_meta("live_edge")
			old.hide()
			(old.get_parent().get_node("HotSteel") as Node3D).hide()
		live.show()
		(grip.get_node("HotSteel") as Node3D).show()
		model.set_meta("live_edge", live)
		marker.global_position = grip.to_global(Blade.edge(kind, hand, 0.6 + 0.32 * (1.0 - left / Moves.RED_WINDOW)))
		marker.scale = Vector3.ONE * clampf(float(model.get_meta("size")), 0.85, 1.4) * (1.0 + 0.13 * left / Moves.RED_WINDOW)
	elif cue == Moves.Guard.EVADE:
		var puppet: Node3D = model.get_meta("puppet")
		if kind == 6:
			var drill: Node3D = model.get_meta("appendages")[0]
			marker.global_position = drill.to_global(Vector3(0, 0, 0.85))
		else:
			marker.global_position = puppet.to_global(Vector3(0, 1.08, 0.68))

static func pose(model: Node3D, attack: Dictionary, elapsed: float, beat_index: int, stagger: float) -> void :
	var puppet: = model.get_meta("puppet") as Node3D
	var mag: = float(model.get_meta("size"))
	var attachments: Array = model.get_meta("appendages", [])
	if model.get_meta("boss_duel", false):
		if stagger <= 0.0:
			if attack.is_empty():
				neutral(model)
			else:
				_duel_pose(model, attack, elapsed, beat_index)
			return
		set_red(model, false)
		set_blue(model, false)
		Warning.pulse(model, Moves.Guard.BASIC)
	if model.has_meta("boots"):
		if stagger > 0.0: set_red(model, false)
		_weapon_pose(model, attack, elapsed, beat_index, stagger)
		return
	if stagger > 0.0:
		set_red(model, false)
		puppet.position.y = 0.03 * mag
		puppet.rotation = Vector3(-0.31, 0.0, 0.18 + 0.045 * sin(stagger * 24.0))
		puppet.scale = Vector3(1.1, 0.78, 1.1) * mag
		return
	var beats: Array = attack.beats
	var n: = mini(beat_index, beats.size() - 1)
	var b: Array = beats[n]
	var last_contact: = float(beats[n - 1][Moves.AT]) if n > 0 else 0.0
	var contact: = float(b[Moves.AT])
	var progress: = clampf((elapsed - last_contact) / maxf(0.01, contact - last_contact), 0.0, 1.0)
	set_red(model, false)
	var swing: = smoothstep(0.65, 1.0, progress)
	var recovery: = 1.0 - smoothstep(0.0, float(attack.rest), maxf(0.0, elapsed - float(beats[-1][Moves.AT])))
	var coil: = sin(progress * PI) * recovery
	var angle: = Vector3.ZERO
	var lift: = 0.0
	var compress: = 0.0
	match String(attack.style):
		"cut", "hook", "royal":
			var side: = -1.0 if n % 2 else 1.0
			angle = Vector3(-0.18 * coil, side * (0.85 * coil - 0.68 * swing), side * (0.23 * coil - 0.19 * swing))
			lift = 0.18 * coil
			for i in attachments.size():
				var limb: = attachments[i] as Node3D
				var hand: = -1.0 if i == 0 else 1.0
				limb.rotation = Vector3(-0.42 * coil, hand * (0.64 * coil - 1.7 * swing) * recovery, hand * (0.75 * coil - 0.29 * swing) * recovery)
		"dash", "bore":
			angle.x = -0.32 * coil + 0.32 * swing
			compress = 0.18 * coil
			if not attachments.is_empty():
				(attachments[0] as Node3D).rotation.z = elapsed * (8.0 + 22.0 * swing)
		"vault", "stamp":
			var flight: = clampf((progress - 0.3) / 0.7, 0.0, 1.0)
			lift = (4.0 * flight * (1.0 - flight)) * (1.72 if attack.style == "vault" else 0.32)
			compress = 0.36 * sin(clampf(progress / 0.3, 0, 1) * PI) + 0.26 * swing
			angle.x = -0.12 * coil + 0.2 * swing
			for limb: Node3D in attachments:
				limb.scale.y = 1.0 - 0.49 * compress + 0.19 * sin(flight * PI)
		"spit":
			angle.x = -0.29 * coil + 0.4 * swing
			compress = -0.2 * coil + 0.12 * swing
		_:
			lift = 0.36 * coil
			angle.x = -0.34 * coil + 0.34 * swing
			compress = 0.24 * coil
	puppet.rotation = angle * recovery
	puppet.position.y = lift * mag * recovery
	puppet.scale = Vector3(1.0 + compress * 0.49, 1.0 - compress, 1.0 + compress * 0.3) * mag
