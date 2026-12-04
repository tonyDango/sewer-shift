extends RefCounted

# Title-screen dressing around the menu stand: the night-shift console the
# camera sits beside, and the cyan-green water light deep in the No. 7 inlet.
# Coordinates are local to the menu stand (world MENU_ORIGIN = (0, 0, -12)).

const GATE := Vector3(1.6, 0.0, -13.3)

static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color, rot := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.position = at
	m.rotation = rot
	m.material_override = _mat(color, glow)
	parent.add_child(m)
	return m

static func _cyl(parent: Node3D, r_top: float, r_bottom: float, h: float, at: Vector3, color: Color, rot := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bottom
	mesh.height = h
	mesh.radial_segments = 20
	m.mesh = mesh
	m.position = at
	m.rotation = rot
	m.material_override = _mat(color, glow)
	parent.add_child(m)
	return m

static func _mat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.72
	mat.metallic = 0.15
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat

static func build(stand: Node3D) -> void:
	_console(stand)
	_inlet_light(stand)

static func _console(stand: Node3D) -> void:
	var desk := Node3D.new()
	desk.name = "NightShiftConsole"
	desk.position = Vector3(1.42, 0.0, 2.02)
	desk.rotation.y = 0.58
	stand.add_child(desk)
	var enamel := Color("#2a3833")
	_box(desk, Vector3(1.40, 0.78, 0.66), Vector3(0, 0.39, 0), enamel)
	_box(desk, Vector3(1.46, 0.045, 0.72), Vector3(0, 0.80, 0.0), Color("#3d3b33"))
	_box(desk, Vector3(1.40, 0.05, 0.02), Vector3(0, 0.60, 0.335), Color("#a88f55"))
	var panel := _box(desk, Vector3(1.30, 0.38, 0.07), Vector3(0, 0.99, -0.24), Color("#1f2925"), Vector3(-0.85, 0, 0))
	var lamps := [Color("#ffb45c"), Color("#7fe6a6"), Color("#7fe6a6"), Color("#6fd9e8"), Color("#ffb45c"), Color("#7fe6a6"), Color("#3b4a44"), Color("#7fe6a6")]
	for row in 3:
		for col in 8:
			var lit: Color = lamps[(col * 3 + row * 5) % lamps.size()]
			var dark := (col + row) % 4 == 3
			_box(panel, Vector3(0.034, 0.034, 0.02), Vector3(-0.50 + col * 0.14, -0.10 + row * 0.10, 0.045), Color("#2f3a35") if dark else lit.darkened(0.25), Vector3.ZERO, 0.0 if dark else 0.9)
	# Pressure gauges along the back rail.
	for i in 3:
		var g := _cyl(desk, 0.052, 0.052, 0.03, Vector3(-0.42 + i * 0.42, 1.22, -0.31), Color("#8c7442"), Vector3(PI / 2.0 - 0.3, 0, 0))
		_cyl(g, 0.042, 0.042, 0.02, Vector3(0, 0.012, 0), Color("#b9b09a"), Vector3.ZERO, 0.15)
	# Logbook, pen and a mug of cold tea.
	_box(desk, Vector3(0.34, 0.02, 0.25), Vector3(-0.30, 0.835, 0.14), Color("#bfb597"), Vector3(0, 0.25, 0))
	_box(desk, Vector3(0.012, 0.012, 0.18), Vector3(-0.18, 0.85, 0.15), Color("#1b1d1a"), Vector3(0, 0.7, 0))
	_cyl(desk, 0.045, 0.042, 0.10, Vector3(0.44, 0.875, 0.18), Color("#c9d4ce"))
	# Monitor with a live channel feed.
	var screen := _box(desk, Vector3(0.40, 0.32, 0.30), Vector3(0.36, 1.07, -0.08), Color("#1c2320"), Vector3(0, -0.35, 0))
	var feed := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.24)
	feed.mesh = quad
	feed.position = Vector3(0, 0, 0.152)
	var feed_mat := ShaderMaterial.new()
	feed_mat.shader = preload("res://menu_feed.gdshader")
	feed.material_override = feed_mat
	screen.add_child(feed)
	# Gooseneck lamp throwing warm light over the desk.
	_cyl(desk, 0.07, 0.09, 0.03, Vector3(-0.58, 0.84, -0.18), Color("#24302b"))
	_cyl(desk, 0.012, 0.012, 0.46, Vector3(-0.58, 1.06, -0.18), Color("#24302b"))
	var shade := _cyl(desk, 0.03, 0.09, 0.12, Vector3(-0.48, 1.28, -0.10), Color("#2f4a3e"), Vector3(0.6, 0, -0.9))
	_cyl(shade, 0.0, 0.07, 0.01, Vector3(0, -0.06, 0), Color("#ffe3b0"), Vector3.ZERO, 3.0)
	var warm := SpotLight3D.new()
	warm.light_color = Color("#ffcf8f")
	warm.light_energy = 2.2
	warm.spot_range = 2.6
	warm.spot_angle = 48.0
	warm.position = Vector3(-0.44, 1.22, -0.06)
	warm.rotation = Vector3(-1.25, 0.35, 0)
	desk.add_child(warm)
	var spill := OmniLight3D.new()
	spill.light_color = Color("#ffc983")
	spill.light_energy = 0.55
	spill.omni_range = 2.4
	spill.position = Vector3(-0.2, 1.3, 0.4)
	desk.add_child(spill)

static func _inlet_light(stand: Node3D) -> void:
	var glow := Node3D.new()
	glow.name = "InletWaterLight"
	stand.add_child(glow)
	var cyan := OmniLight3D.new()
	cyan.light_color = Color("#56f0cc")
	cyan.light_energy = 6.0
	cyan.omni_range = 15.0
	cyan.position = GATE + Vector3(0, 1.2, -5.0)
	glow.add_child(cyan)
	var mouth := OmniLight3D.new()
	mouth.light_color = Color("#6fe8d2")
	mouth.light_energy = 2.4
	mouth.omni_range = 9.0
	mouth.position = GATE + Vector3(0, 0.6, 1.0)
	glow.add_child(mouth)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://menu_inlet.gdshader")
	# The far wall of light, the water sheet and three slanted shafts.
	_sheet(glow, Vector2(9.5, 7.5), GATE + Vector3(0, 2.6, -17.5), Vector3.ZERO, mat, 0)
	_sheet(glow, Vector2(7.5, 17.0), GATE + Vector3(0, -0.45, -8.0), Vector3(-PI / 2.0, 0, 0), mat, 1)
	for i in 3:
		_sheet(glow, Vector2(1.1 + i * 0.4, 12.0), GATE + Vector3(-1.6 + i * 1.6, 3.4, -3.5), Vector3(-1.05, 0.0, -0.18 + i * 0.16), mat, 2)

static func _sheet(parent: Node3D, size: Vector2, at: Vector3, rot: Vector3, mat: ShaderMaterial, kind: int) -> void:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	m.mesh = quad
	m.position = at
	m.rotation = rot
	var own := mat.duplicate() as ShaderMaterial
	own.set_shader_parameter("kind", kind)
	m.material_override = own
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
