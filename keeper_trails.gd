extends MeshInstance3D

const Timing = preload("res://melee_motion.gd")
var tint := Color("#75e4ca")
var surface := ImmediateMesh.new()
var pigment := StandardMaterial3D.new()
var samples := [[], []]
var tools: Array[Node3D] = []
var old_progress := 0.0
const Surge = preload("res://burst_surge.gd")
const SkillTiming = preload("res://skill_motion.gd")
var cuffs: Array[MeshInstance3D] = []
var last_burst := false
var charging_cuffs := false

func bind(model: Node3D, color: Color) -> void:
	name = "PlungerTrails"
	layers = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = surface
	pigment.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pigment.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pigment.cull_mode = BaseMaterial3D.CULL_DISABLED
	pigment.vertex_color_use_as_albedo = true
	pigment.vertex_color_is_srgb = true
	tint = color
	visible = false
	for arm in model.get_meta("arms"):
		tools.append(arm[2].get_node("Plunger"))
	var windings := Surge.cuff()
	for tool in tools:
		var cuff := MeshInstance3D.new()
		cuff.name = "PressurisedCup"
		cuff.mesh = windings
		cuff.material_override = Surge.water(Color.WHITE)
		cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cuff.layers = 2
		cuff.visible = false
		tool.add_child(cuff)
		cuffs.append(cuff)
	model.add_child(self)

func _pressure_cuffs(p: float) -> void:
	for i in tools.size():
		var cuff := cuffs[i]
		var winding := smoothstep(0.018,0.092,p) if i==0 else smoothstep(0.305,0.385,p)
		var final := smoothstep(0.635,0.75,p)
		var light := winding*(1.0-smoothstep(0.841,0.901,p))
		cuff.visible = light>0.015
		if not cuff.visible:
			continue
		var size := 0.72+0.28*winding+0.49*final
		# Axial scale is fixed so the spiral stays on the rubber bell.
		cuff.scale = Vector3(size,1.0,size)
		cuff.rotation.y = (1.0 if i==0 else -1.0)*(p*28.0+final*3.6)
		var tint_color := tint.lightened(0.45) if i==0 else Color("#ffd49b")
		tint_color.a = light*(0.86+0.13*sin(p*54.0))
		(cuff.material_override as StandardMaterial3D).albedo_color = tint_color

func _strip_point(point: Vector3, shade: Color) -> void:
	surface.surface_set_color(shade)
	surface.surface_add_vertex(to_local(point))

func draw_motion(clock: float, progress: float, stage: int, heavy: bool) -> void:
	if not is_inside_tree():
		return
	var burst := String(get_parent().get_meta("skill_id",""))=="r"
	if burst:
		progress = float(get_parent().get_meta("skill_progress",0.0))
	var field_action := str(get_parent().get_meta("field_action",""))
	var charging := field_action=="charge"
	if charging:
		var buildup := float(get_parent().get_meta("field_progress",0.0))
		for i in cuffs.size():
			var cuff := cuffs[i]
			cuff.visible = buildup>0.27
			cuff.scale = Vector3(0.76+0.32*buildup,1.0,0.76+0.32*buildup)
			cuff.rotation.y = clock*(6.0+buildup*7.0)*(1.0 if i==0 else -1.0)
			var tone := tint.lerp(Color("#ffd88a"),buildup*buildup)
			tone.a = smoothstep(0.26,0.85,buildup)*0.82
			(cuff.material_override as StandardMaterial3D).albedo_color = tone
	elif burst or last_burst or charging_cuffs:
		_pressure_cuffs(progress if burst else -1.0)
	charging_cuffs = charging
	if burst!=last_burst or progress<old_progress:
		for points in samples:
			points.clear()
	last_burst = burst
	old_progress = progress
	var contact: float = Timing.LANDING if heavy else Timing.LIGHT_HIT[clampi(stage-1,0,3)]
	if field_action in ["thrust","charged_thrust"]:
		contact = Timing.THRUST_HIT
	var tracing := progress > contact-(0.19 if heavy else 0.23) and progress < contact+(0.016 if heavy else 0.19)
	var lifetime := 0.094 if heavy else 0.085
	var stroke := 0
	if burst:
		while stroke<3 and progress>float(SkillTiming.R_HITS[stroke])+0.035:
			stroke+=1
		contact = SkillTiming.R_HITS[stroke]
		tracing = (progress>contact-(0.097 if stroke==3 else 0.073) and progress<contact+0.035) or (progress>0.038 and progress<0.155)
		lifetime = 0.16 if stroke==3 else 0.115
	var faces := false
	for i in 2:
		var points: Array = samples[i]
		var swing := heavy or stage==4 or (i==1 and stage==2) or (i==0 and stage!=2)
		if field_action=="thrust":
			swing = i==0
		if burst:
			swing = stroke==3 or i==(1 if stroke in [1,2] else 0)
		if tracing and swing:
			var tip := tools[i].to_global(Vector3.UP*(0.592 if burst else 0.575))
			if points.is_empty() or tip.distance_squared_to(points[-1][2])>0.0005:
				points.append([clock,tools[i].to_global(Vector3.UP*(0.265 if burst else 0.407)),tip])
		while not points.is_empty() and (clock-points[0][0]>lifetime or points.size()>15):
			points.pop_front()
		faces = faces or points.size()>1
	if not faces and not visible:
		return
	visible = faces
	surface.clear_surfaces()
	if not faces:
		return
	var ink := Color("#ffba74") if heavy else tint
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,pigment)
	for hand in samples.size():
		var points: Array = samples[hand]
		if burst:
			ink = tint.lightened(0.16) if hand==0 else Color("#ffc782")
		for k in range(1,points.size()):
			var a: Array = points[k-1]
			var b: Array = points[k]
			var a_opacity := clampf(1.0-(clock-a[0])/lifetime,0.0,1.0)
			var b_opacity := clampf(1.0-(clock-b[0])/lifetime,0.0,1.0)
			var inner_a := Color(ink,(0.11 if burst else 0.045)*a_opacity)
			var inner_b := Color(ink,(0.11 if burst else 0.045)*b_opacity)
			var outer_a := Color(ink.lightened(0.17),(0.86 if burst else 0.59)*a_opacity)
			var outer_b := Color(ink.lightened(0.17),(0.86 if burst else 0.59)*b_opacity)
			_strip_point(a[1],inner_a)
			_strip_point(a[2],outer_a)
			_strip_point(b[2],outer_b)
			_strip_point(a[1],inner_a)
			_strip_point(b[2],outer_b)
			_strip_point(b[1],inner_b)
	surface.surface_end()
