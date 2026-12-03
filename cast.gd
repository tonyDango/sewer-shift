extends RefCounted

# Shared geometry is baked per moving body part so a whole creature draws as one mesh.
static var shapes: Dictionary = {}
static var bodies: Dictionary = {}
static var palette: Dictionary = {}
static var painted: StandardMaterial3D

static func _shape(key: String) -> Mesh:
	if shapes.has(key):
		return shapes[key]
	var mesh: Mesh
	match key:
		"box":
			mesh = BoxMesh.new()
		"orb":
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 16
			sphere.rings = 8
			mesh = sphere
		_:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.0 if key == "cone" else 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			cylinder.radial_segments = 16
			mesh = cylinder
	shapes[key] = mesh
	return mesh

static func _mat(tint: Color) -> StandardMaterial3D:
	if not palette.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 0.72
		palette[tint] = material
	return palette[tint]

static func _part(p: Node3D, mesh: Mesh, tint: Color, xyz: Vector3, size: Vector3 = Vector3.ONE, angles: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = _mat(tint)
	item.position = xyz
	item.rotation = angles
	item.scale = size
	p.add_child(item)
	return item

static func _orb(p: Node3D, c: Color, xyz: Vector3, size: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _part(p, _shape("orb"), c, xyz, size, rot)

static func _box(p: Node3D, c: Color, xyz: Vector3, size: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _part(p, _shape("box"), c, xyz, size, rot)

static func _rod(p: Node3D, c: Color, a: Vector3, b: Vector3, diameter: float) -> void:
	var item := _part(p, _shape("tube"), c, (a + b) * 0.5)
	item.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	item.scale = Vector3(diameter, a.distance_to(b), diameter)

static func _group(p: Node3D, label: String, xyz: Vector3) -> Node3D:
	var group := Node3D.new()
	group.name = label
	group.position = xyz
	p.add_child(group)
	return group

static func _fuse(p: Node3D) -> ArrayMesh:
	if painted == null:
		painted = StandardMaterial3D.new()
		painted.vertex_color_use_as_albedo = true
		painted.vertex_color_is_srgb = true
		painted.roughness = 0.88
		painted.metallic_specular = 0.15
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	for child in p.get_children():
		if not child is MeshInstance3D:
			continue
		var item := child as MeshInstance3D
		var src := item.mesh.surface_get_arrays(0)
		var local_points: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var local_normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		var normal_basis: Basis = item.transform.basis.inverse().transposed()
		var start := points.size()
		for k in local_points.size():
			points.append(item.transform * local_points[k])
			normals.append((normal_basis * local_normals[k]).normalized())
			colors.append((item.material_override as StandardMaterial3D).albedo_color)
		for k in index:
			triangles.append(start + k)
		p.remove_child(item)
		item.free()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	var baked := ArrayMesh.new()
	baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	baked.surface_set_material(0, painted)
	var geometry := MeshInstance3D.new()
	geometry.mesh = baked
	p.add_child(geometry)
	return baked

# A tapered spiral with a curled tip. A single continuous surface keeps the silhouette soft.
static func _swirl() -> Mesh:
	if shapes.has("swirl"):
		return shapes["swirl"]
	var pts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	const SIDES := 36
	const ROWS := 55
	for row in range(ROWS + 1):
		var t := float(row) / ROWS
		for side in range(SIDES):
			var a := TAU * side / SIDES
			var pos := _swirl_at(t,a)
			var vertical := _swirl_at(minf(t + 0.001, 1.0), a) - _swirl_at(maxf(t - 0.001, 0.0), a)
			var horizontal := _swirl_at(t,a+0.001) - _swirl_at(t,a-0.001)
			pts.append(pos)
			norms.append(vertical.cross(horizontal).normalized())
			if row < ROWS:
				var i := row*SIDES + side
				var j := row*SIDES + (side+1)%SIDES
				idx.append_array(PackedInt32Array([i,j,i+SIDES,j,j+SIDES,i+SIDES]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = pts
	data[Mesh.ARRAY_NORMAL] = norms
	data[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	shapes["swirl"] = mesh
	return mesh

static func _swirl_at(t: float, a: float) -> Vector3:
	var foot := lerpf(0.62,1.0,smoothstep(0.0,0.12,t))
	var radius := 0.69 * pow(maxf(0.0001,1.0-t),0.69) * foot
	var bulge := 1.0 + (0.15 - t*0.06) * cos(t*TAU*2.75+a)
	var curl := smoothstep(0.60,1.0,t)
	return Vector3(cos(a)*radius*bulge+curl*curl*0.25, 0.055+t*1.28, sin(a)*radius*bulge-curl*0.055)

static func _ring(p: Node3D, c: Color, center: Vector3, rx: float, ry: float, wire: float, count: int = 16) -> void:
	for j in count:
		var a := TAU*j/count
		var b := TAU*(j+1)/count
		_rod(p,c,center+Vector3(cos(a)*rx,sin(a)*ry,0),center+Vector3(cos(b)*rx,sin(b)*ry,0),wire)

# Rolled rubber, cloth and the mouth use fitted profiles to keep their silhouettes readable.
static func _profile(points: Array, sides: int = 32) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in points.size():
		var section: Vector2 = points[i]
		var before: Vector2 = points[maxi(i-1,0)]
		var after: Vector2 = points[mini(i+1,points.size()-1)]
		var along := (after-before).normalized()
		for j in sides:
			var a := TAU*j/sides
			v.append(Vector3(cos(a)*section.x,section.y,sin(a)*section.x))
			n.append(Vector3(cos(a)*along.y,-along.x,sin(a)*along.y))
			if i < points.size()-1:
				var h := i*sides+j
				var k := i*sides+(j+1)%sides
				idx.append_array(PackedInt32Array([h,k,h+sides,k,k+sides,h+sides]))
	return _arrays_mesh(v,n,idx)

static func _arrays_mesh(v: PackedVector3Array,n: PackedVector3Array,idx: PackedInt32Array) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return m

static func _on_cheek(x: float,y: float,lift: float) -> Vector3:
	var t := (y-0.055)/1.28
	var lo := 0.0
	var hi := PI
	for j in 12:
		var a := (lo+hi)*0.5
		if _swirl_at(t,a).x > x:
			lo = a
		else:
			hi = a
	var p := _swirl_at(t,(lo+hi)*0.5)
	return Vector3(x,y,p.z+lift)

static func _smile(p: Node3D, c: Color, teeth: bool) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var indices := PackedInt32Array()
	const NX := 21
	const NY := 5
	for j in NY:
		var frac := float(j)/(NY-1)
		for i in NX:
			var u := lerpf(-1.0,1.0,float(i)/(NX-1))
			var top := 0.455+0.046*u*u
			var bottom := top-(1.0-u*u)*(0.042 if teeth else 0.119)
			var y := lerpf(bottom,top,frac)
			verts.append(_on_cheek(0.197*u,y,0.015 if teeth else 0.011))
			norms.append(Vector3(0,0.12,1).normalized())
			if j < NY-1 and i < NX-1:
				var h := j*NX+i
				indices.append_array(PackedInt32Array([h,h+NX,h+1,h+1,h+NX,h+NX+1]))
	_part(p,_arrays_mesh(verts,norms,indices),c,Vector3.ZERO)

static func _plunger(p: Node3D, hand: Vector3, side: float, accent: Color) -> void:
	var tool := _group(p,"Plunger",hand)
	tool.rotation = Vector3(0.36,0.0,-0.67*side)
	var rubber := Color("#cc462d")
	_rod(tool,Color("#e1a265"),Vector3(0,-0.18,0),Vector3(0,0.82,0),0.082)
	_part(tool,_shape("tube"),Color("#733321"),Vector3(0,0.67,0),Vector3(0.13,0.16,0.13))
	var cup := _profile([Vector2(0.054,0.678),Vector2(0.085,0.686),Vector2(0.09,0.753),Vector2(0.15,0.773),Vector2(0.198,0.81),Vector2(0.236,0.889),Vector2(0.257,0.943),Vector2(0.274,0.956),Vector2(0.276,0.977),Vector2(0.260,0.989)])
	_part(tool,cup,rubber,Vector3.ZERO)
	var hollow := _profile([Vector2(0.26,0.989),Vector2(0.226,0.975),Vector2(0.207,0.913),Vector2(0.163,0.85),Vector2(0.074,0.819),Vector2(0.002,0.815)])
	_part(tool,hollow,Color("#942f28"),Vector3.ZERO)
	_fuse(tool)
	var grip := _part(tool,_shape("tube"),accent,Vector3(0,0.20,0),Vector3(0.111,0.25,0.111))
	grip.name = "Grip"
	var band := _part(tool,_shape("tube"),accent,Vector3(0,0.59,0),Vector3(0.124,0.09,0.124))
	band.name = "Collar"

static func make_hero(accent: Color = Color("#dc9b3f")) -> Node3D:
	var model := Node3D.new()
	model.name = "PumpKeeper"
	var rig := _group(model,"Rig",Vector3.ZERO)
	var body := _group(rig,"Torso",Vector3.ZERO)
	var skin := Color("#e7ac85")
	var hair := Color("#282b31")
	var ink := Color("#202329")
	var white := Color("#dfdfd9")
	var khaki := Color("#7d765b")
	var shirt := _profile([Vector2(0.02,0.903),Vector2(0.409,0.899),Vector2(0.422,0.929),Vector2(0.397,1.027),Vector2(0.374,1.140),Vector2(0.408,1.316),Vector2(0.438,1.440),Vector2(0.412,1.533),Vector2(0.320,1.606),Vector2(0.176,1.649),Vector2(0.021,1.64)])
	_part(body,shirt,white,Vector3.ZERO,Vector3(1.0,1.0,0.745))
	_part(body,_shape("tube"),Color("#c2c5bd"),Vector3(0,0.915,0),Vector3(0.835,0.017,0.622))
	var hips := _profile([Vector2(0.03,0.64),Vector2(0.313,0.643),Vector2(0.375,0.692),Vector2(0.391,0.809),Vector2(0.355,0.938),Vector2(0.01,0.942)])
	_part(body,hips,khaki,Vector3.ZERO,Vector3(1.0,1.0,0.738))
	_orb(body,skin,Vector3(0,1.67,0.015),Vector3(0.29,0.28,0.27))
	var neckline := _profile([Vector2(0.157,-0.018),Vector2(0.209,-0.013),Vector2(0.215,0.008),Vector2(0.204,0.023),Vector2(0.151,0.025)])
	_part(body,neckline,Color("#a8b5ae"),Vector3(0,1.638,0.008),Vector3(1,1,0.90),Vector3(0.192,0,0))
	var frames := _group(body,"Spectacles",Vector3.ZERO)
	_orb(body,skin,Vector3(0,1.98,0.014),Vector3(0.766,0.80,0.68))
	for s in [-1.0,1.0]:
		_orb(body,skin,Vector3(s*0.376,1.96,0),Vector3(0.135,0.204,0.13))
		_orb(body,Color("#c18a70"),Vector3(s*0.415,1.96,0.025),Vector3(0.066,0.116,0.086))
		_orb(body,ink,Vector3(s*0.153,2.017,0.325),Vector3(0.062,0.072,0.039))
		_ring(frames,ink,Vector3(s*0.161,2.025,0.345),0.152,0.107,0.025,14)
		_rod(frames,ink,Vector3(s*0.3,2.056,0.341),Vector3(s*0.374,2.045,0.004),0.025)
	_rod(frames,ink,Vector3(-0.033,2.036,0.35),Vector3(0.033,2.036,0.35),0.022)
	_orb(body,skin.lightened(0.08),Vector3(0,1.942,0.342),Vector3(0.125,0.105,0.119))
	_orb(body,Color("#6c3f36"),Vector3(0,1.839,0.316),Vector3(0.164,0.051,0.024))
	_orb(body,hair,Vector3(0,2.166,-0.012),Vector3(0.793,0.54,0.692))
	_orb(body,hair,Vector3(0,2.009,-0.195),Vector3(0.717,0.55,0.34))
	for i in 8:
		var x := (i-3.5)*0.084
		var edge := absf(x)/0.31
		_orb(body,hair.lightened(0.012*(i%3)),Vector3(x,2.176+0.047*edge,0.273-0.09*edge*edge),Vector3(0.112,0.219-0.045*edge,0.074),Vector3(0.19,0.0,-0.20+0.027*i))
	_fuse(frames)
	(frames.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuse(body)
	var badge := _group(body,"Badge",Vector3(-0.162,1.425,0.300))
	_box(badge,accent,Vector3.ZERO,Vector3(0.173,0.066,0.025),Vector3(0,0,0.09))
	for s in [-1.0,1.0]:
		var suffix := "L" if s < 0 else "R"
		var leg := _group(rig,"Leg"+suffix,Vector3(s*0.214,0.82,0))
		var trouser_leg := _profile([Vector2(0.093,-0.734),Vector2(0.155,-0.728),Vector2(0.166,-0.686),Vector2(0.147,-0.482),Vector2(0.166,-0.374),Vector2(0.182,-0.301),Vector2(0.186,-0.168),Vector2(0.211,-0.044),Vector2(0.196,0.051),Vector2(0.112,0.102)])
		_part(leg,trouser_leg,khaki,Vector3.ZERO,Vector3(1.0,1.0,1.16))
		_box(leg,khaki.darkened(0.10),Vector3(s*0.164,-0.229,0.017),Vector3(0.070,0.193,0.229),Vector3(0.047,0,s*0.04))
		_box(leg,khaki.lightened(0.08),Vector3(s*0.171,-0.141,0.024),Vector3(0.072,0.045,0.237))
		_orb(leg,Color("#484b45"),Vector3(0,-0.727,0.066),Vector3(0.347,0.201,0.492))
		_fuse(leg)
		var arm := _group(rig,"Arm"+suffix,Vector3(s*0.397,1.513,0))
		var sleeve := _profile([Vector2(0.081,-0.232),Vector2(0.151,-0.23),Vector2(0.158,-0.195),Vector2(0.165,-0.126),Vector2(0.155,-0.054),Vector2(0.119,0.023),Vector2(0.063,0.066),Vector2(0.012,0.074)])
		var sleeve_angle := Vector3(0,0,s*0.39)
		_part(arm,sleeve,white,Vector3(s*0.022,0.005,0),Vector3(1,1,1.10),sleeve_angle)
		_rod(arm,Color("#c5c9c2"),Vector3(s*0.102,-0.19,0),Vector3(s*0.109,-0.207,0),0.313)
		var elbow := Vector3(s*0.169,-0.341,0.064)
		var hand := Vector3(s*0.282,-0.268,0.322)
		_rod(arm,skin,Vector3(s*0.09,-0.17,0),elbow,0.197)
		_orb(arm,skin,elbow,Vector3(0.204,0.204,0.204))
		_rod(arm,skin,elbow,hand,0.169)
		_orb(arm,skin.lightened(0.025),hand,Vector3(0.218,0.221,0.226))
		_fuse(arm)
		_plunger(arm,hand,s,accent)
	model.set_meta("joints",[rig,rig.get_node("LegL"),rig.get_node("LegR"),rig.get_node("ArmL"),rig.get_node("ArmR")])
	return model

static func set_accent(model: Node3D, accent: Color) -> void:
	for side in ["L","R"]:
		for band in ["Grip","Collar"]:
			var colored := model.get_node_or_null("Rig/Arm"+side+"/Plunger/"+band) as MeshInstance3D
			if colored != null:
				colored.material_override = _mat(accent)
	var badge := model.get_node_or_null("Rig/Torso/Badge")
	if badge != null and badge.get_child_count() > 0:
		(badge.get_child(0) as MeshInstance3D).material_override = _mat(accent)

static func animate_hero(model: Node3D, phase: float, move: float, attack: float, stage: int, heavy: bool) -> void:
	var joints: Array = model.get_meta("joints")
	var rig := joints[0] as Node3D
	var a := clampf(attack,0.0,1.0)
	var stride := sin(phase*8.0)*move
	var stroke := sin(a*PI)
	var swing := sin(a*TAU)
	var side := -1.0 if stage % 2 == 0 else 1.0
	rig.position.y = absf(stride)*0.066 + sin(phase*2.6)*0.012
	rig.rotation = Vector3(-move*0.066,side*swing*(0.97 if heavy else 0.48),side*stroke*0.078)
	(joints[1] as Node3D).rotation.x = -stride*0.49
	(joints[2] as Node3D).rotation.x = stride*0.49
	for j in 2:
		var limb := joints[3+j] as Node3D
		var sign_x := -1.0 if j == 0 else 1.0
		var active := 1.0 if sign_x == side or heavy or stage == 4 else 0.22
		var reach := stroke*active
		var lift := -0.55 if stage == 3 else 0.0
		limb.rotation = Vector3(stride*sign_x*0.25+reach*(-1.08+lift),-sign_x*reach*(1.45 if stage == 2 else 1.08),sign_x*(swing*active*(1.42 if heavy else 0.84)))

static func _monster(p: Node3D, kind: int) -> void:
	var coats := [Color("#774126"),Color("#a15d32"),Color("#71402b"),Color("#805345"),Color("#753f32")]
	var coat: Color = coats[clampi(kind,0,4)]
	var dark := Color("#37262d")
	var ivory := Color("#fff2d7")
	_part(p,_swirl(),coat,Vector3.ZERO)
	for s in [-1.0,1.0]:
		var x: float = s*0.215
		_orb(p,ivory,Vector3(x,0.676,0.458),Vector3(0.261,0.29,0.17))
		_orb(p,dark,Vector3(x-0.012,0.674,0.539),Vector3(0.116,0.15,0.075))
		_orb(p,Color.WHITE,Vector3(x+0.007,0.711,0.577),Vector3(0.045,0.045,0.025))
		if kind >= 2:
			_rod(p,dark,Vector3(s*0.085,0.778,0.524),Vector3(s*0.319,0.855,0.429),0.058)
	_smile(p,dark,false)
	_smile(p,ivory,true)
	match kind:
		1:
			var band := Color("#36d7bf")
			_part(p,_shape("tube"),band,Vector3(0,0.875,0),Vector3(0.792,0.103,0.804))
			for s in [-1.0,1.0]:
				_orb(p,band,Vector3(s*0.404,0.883,-0.27),Vector3(0.14,0.12,0.65),Vector3(-0.25,s*0.63,0))
		2:
			var steel := Color("#626c64")
			_orb(p,steel,Vector3(0,0.948,-0.02),Vector3(1.02,0.55,0.97))
			_part(p,_shape("tube"),Color("#bc944a"),Vector3(0,0.891,0),Vector3(1.112,0.077,1.04))
			_orb(p,Color("#f4c45c"),Vector3(0,1.018,0.43),Vector3(0.246,0.224,0.134))
			for s in [-1.0,1.0]:
				_orb(p,steel,Vector3(0.53*s,0.44,0),Vector3(0.43,0.46,0.63))
		3:
			var slime := Color("#bfd35e")
			for j in 6:
				var a := TAU*j/6.0
				var spores := Vector3(cos(a)*0.43,0.84+0.10*(j%2),sin(a)*0.29-0.19)
				_orb(p,slime,spores,Vector3(0.217,0.287,0.208))
				_orb(p,slime.lightened(0.35),spores + Vector3(0,0.087,0.043),Vector3.ONE*0.092)
			_orb(p,Color("#b9ea60"),Vector3(0,0.426,0.576),Vector3(0.219,0.152,0.126))
		4:
			var brass := Color("#f4bd55")
			_part(p,_shape("tube"),brass,Vector3(0.08,1.04,0),Vector3(0.94,0.18,0.81))
			for j in 7:
				var a := TAU*j/7.0
				var x := cos(a)*0.393+0.08
				var z := sin(a)*0.342
				_part(p,_shape("cone"),brass,Vector3(x,1.25,z),Vector3(0.229,0.36,0.228))
				_orb(p,Color("#ec7844"),Vector3(x,1.431,z),Vector3.ONE*0.067)
			for s in [-1.0,1.0]:
				_orb(p,Color("#783643"),Vector3(s*0.552,0.381,-0.061),Vector3(0.46,0.65,0.68))
				_rod(p,brass,Vector3(s*0.591,0.543,-0.19),Vector3(s*0.557,0.559,0.21),0.095)

static func make_enemy(kind: int) -> Node3D:
	kind = clampi(kind,0,4)
	var root := Node3D.new()
	root.name = "Sludge"
	var model := _group(root,"Body",Vector3.ZERO)
	if not bodies.has(kind):
		_monster(model,kind)
		bodies[kind] = _fuse(model)
	else:
		var item := MeshInstance3D.new()
		item.mesh = bodies[kind]
		model.add_child(item)
	var magnitudes := [1.0,0.77,1.43,1.1,2.29]
	var size: float = magnitudes[kind]
	model.scale = Vector3.ONE*size
	root.set_meta("size",size)
	root.set_meta("puppet",model)
	return root

static func animate_enemy(model: Node3D, phase: float, move: float) -> void:
	var body := model.get_meta("puppet") as Node3D
	var size: float = model.get_meta("size")
	var hop := absf(sin(phase*5.4))*move
	body.position.y = hop*0.096*size
	body.rotation.z = sin(phase*5.4)*0.077*move
	body.scale = Vector3(1.0+0.029*hop,1.0-0.047*hop,1.0+0.029*hop)*size
