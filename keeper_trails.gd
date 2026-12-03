extends MeshInstance3D

const Timing = preload("res://melee_motion.gd")
var tint := Color("#75e4ca")
var surface := ImmediateMesh.new()
var pigment := StandardMaterial3D.new()
var samples := [[], []]
var tools: Array[Node3D] = []
var old_progress := 0.0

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
	model.add_child(self)

func _strip_point(point: Vector3, shade: Color) -> void:
	surface.surface_set_color(shade)
	surface.surface_add_vertex(to_local(point))

func draw_motion(clock: float, progress: float, stage: int, heavy: bool) -> void:
	if not is_inside_tree():
		return
	if progress < old_progress:
		for points in samples:
			points.clear()
	old_progress = progress
	var contact: float = Timing.LANDING if heavy else Timing.LIGHT_HIT[clampi(stage-1,0,3)]
	var tracing := progress > contact-(0.19 if heavy else 0.23) and progress < contact+(0.016 if heavy else 0.19)
	var lifetime := 0.094 if heavy else 0.085
	var faces := false
	for i in 2:
		var points: Array = samples[i]
		if tracing and (heavy or stage==4 or (i==1 and stage==2) or (i==0 and stage!=2)):
			var tip := tools[i].to_global(Vector3.UP*0.575)
			if points.is_empty() or tip.distance_squared_to(points[-1][2]) > 0.0005:
				points.append([clock,tools[i].to_global(Vector3.UP*0.407),tip])
		while not points.is_empty() and (clock-points[0][0] > lifetime or points.size()>12):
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
	for points in samples:
		for k in range(1,points.size()):
			var a: Array = points[k-1]
			var b: Array = points[k]
			var a_opacity := clampf(1.0-(clock-a[0])/lifetime,0.0,1.0)
			var b_opacity := clampf(1.0-(clock-b[0])/lifetime,0.0,1.0)
			var inner_a := Color(ink,0.045*a_opacity)
			var inner_b := Color(ink,0.045*b_opacity)
			var outer_a := Color(ink.lightened(0.17),0.59*a_opacity)
			var outer_b := Color(ink.lightened(0.17),0.59*b_opacity)
			_strip_point(a[1],inner_a)
			_strip_point(a[2],outer_a)
			_strip_point(b[2],outer_b)
			_strip_point(a[1],inner_a)
			_strip_point(b[2],outer_b)
			_strip_point(b[1],inner_b)
	surface.surface_end()
