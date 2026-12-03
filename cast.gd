extends RefCounted

const EnemyVisual = preload("res://enemy_visual.gd")
static var appendage_meshes: Dictionary = {}

const Wardrobe = preload("res://keeper_body.gd")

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

static func make_hero(accent: Color = Color("#36d9bd")) -> Node3D:
	return Wardrobe.make_hero(accent)

static func set_accent(model: Node3D, accent: Color) -> void:
	Wardrobe.set_accent(model,accent)

static func animate_hero(model: Node3D,phase: float,move: float,attack: float,stage: int,heavy: bool) -> void:
	Wardrobe.animate_hero(model,phase,move,attack,stage,heavy)

static func _monster(p: Node3D, kind: int) -> void:
	var coats := [Color("#774126"),Color("#a15d32"),Color("#71402b"),Color("#805345"),Color("#753f32"),Color("#6c443a"),Color("#70513b"),Color("#93523a")]
	var coat: Color = coats[clampi(kind,0,7)]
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

		5:
			var plum := Color("#794769")
			_part(p,_shape("tube"),plum,Vector3(0,0.86,-0.015),Vector3(0.91,0.115,0.86))
			_orb(p,plum,Vector3(0.38,0.845,-0.26),Vector3(0.18,0.17,0.19))
			for side in [-1.0,1.0]:
				_part(p,_shape("box"),plum,Vector3(side*0.18,0.60,-0.55),Vector3(0.20,0.66,0.07),Vector3(-0.48,0,side*0.28))
				_orb(p,Color("#677a76"),Vector3(side*0.46,0.61,0.075),Vector3(0.32,0.31,0.36))
		6:
			var plate := Color("#4f6468")
			_orb(p,plate,Vector3(0,1.02,0.035),Vector3(1.02,0.63,1.00))
			_part(p,_shape("box"),Color("#d99649"),Vector3(0,1.22,0.02),Vector3(0.19,0.12,0.78),Vector3.ZERO)
			for side in [-1.0,1.0]:
				_part(p,_shape("tube"),plate,Vector3(side*0.48,0.74,-0.19),Vector3(0.20,0.81,0.20),Vector3(-0.17,0,side*0.17))
				_orb(p,Color("#e2a556"),Vector3(side*0.48,0.43,0.18),Vector3(0.32,0.34,0.53))
		7:
			var copper := Color("#bd6f45")
			for side in [-1.0,1.0]:
				_part(p,_shape("tube"),copper,Vector3(side*0.29,0.81,-0.35),Vector3(0.42,0.91,0.42))
				_orb(p,Color("#728b7a"),Vector3(side*0.29,1.24,-0.35),Vector3(0.44,0.25,0.44))
				for h in [0.55,1.10]:
					_part(p,_shape("tube"),Color("#4e6a64"),Vector3(side*0.29,h,-0.35),Vector3(0.445,0.075,0.445))
				_part(p,_shape("tube"),Color("#dfb978"),Vector3(side*0.29,1.39,-0.35),Vector3(0.11,0.1,0.11))
				_part(p,_shape("box"),Color("#8e4944"),Vector3(side*0.29,1.45,-0.35),Vector3(0.23,0.05,0.059))
			_part(p,_shape("tube"),Color("#e19b56"),Vector3(0,1.03,0.38),Vector3(0.36,0.075,0.36),Vector3(PI/2,0,0))
			_part(p,_shape("tube"),Color("#dce2bb"),Vector3(0,1.03,0.419),Vector3(0.282,0.025,0.282),Vector3(PI/2,0,0))
			for j in 7:
				var a := lerpf(-2.14,2.14,j/6.0)
				var spoke := Vector3(sin(a),cos(a),0)
				var dial := Vector3(0,1.03,0.437)
				_rod(p,Color("#4a5046"),dial+spoke*0.093,dial+spoke*0.125,0.012)
			_rod(p,Color("#9d4b35"),Vector3(0,1.03,0.444),Vector3(0.076,1.11,0.448),0.025)

static func _sickle_blade(side: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for j in 17:
		var t := j/16.0
		var arc := Vector3(side*(0.04*t+0.39*sin(PI*t)),0.63*t,0.07*t)
		var tangent := Vector2(0.04+0.39*PI*cos(PI*t),0.63).normalized()
		var crosswise := Vector3(side*tangent.y,-tangent.x,0)
		var width := (0.031+0.082*sin(pow(t,0.81)*PI))*(1.0-smoothstep(0.72,1.03,t))
		var thickness := 0.026*(1.0-0.76*t)
		for point: Vector3 in [crosswise*width,Vector3.BACK*thickness,-crosswise*width,Vector3.FORWARD*thickness]:
			vertices.append(arc+point)
			normals.append(point.normalized())
		if j==16:
			break
		for k in 4:
			var a := j*4+k
			var b := j*4+(k+1)%4
			var quad := [a,b,a+4,b,b+4,a+4] if side<0.0 else [a,a+4,b,b,a+4,b+4]
			indices.append_array(PackedInt32Array(quad))
	return _arrays_mesh(vertices,normals,indices)

static func _appendages(p: Node3D, kind: int) -> Array:
	var parts := []
	if not kind in [5,6,7]:
		return parts
	var count := 1 if kind==6 else 2
	for i in count:
		var side := -1.0 if i==0 else 1.0
		var group := _group(p,"Joint%d"%i,Vector3.ZERO)
		parts.append(group)
		var key := kind*2+i
		group.position = Vector3(side*0.49,0.62,0.08) if kind==5 else (Vector3(0,1.02,0.32) if kind==6 else Vector3(side*0.51,0.14,0))
		if appendage_meshes.has(key):
			var part := MeshInstance3D.new()
			part.mesh = appendage_meshes[key]
			group.add_child(part)
			continue
		if kind == 5:
			var grip := Vector3(side*0.21,0.02,0.30)
			_rod(group,Color("#58615c"),Vector3.ZERO,grip,0.12)
			_rod(group,Color("#9a633f"),grip+Vector3(0,-0.18,0),grip+Vector3(0,0.27,0),0.087)
			_part(group,_sickle_blade(side),Color("#9bc4c1"),grip+Vector3(0,0.22,0))
			_rod(group,Color("#d2a154"),grip+Vector3(0,0.17,0),grip+Vector3(0,0.23,0),0.122)
			for j in 3:
				var wrap := grip+Vector3(0,-0.115+j*0.068,0)
				_rod(group,Color("#44394b"),wrap,wrap+Vector3.UP*0.030,0.099)
			_orb(group,Color("#bb9259"),grip+Vector3(0,-0.18,0),Vector3(0.12,0.067,0.12))
		elif kind == 6:
			_part(group,_shape("tube"),Color("#b68848"),Vector3(0,0,0.09),Vector3(0.50,0.18,0.50),Vector3(PI/2,0,0))
			_part(group,_shape("cone"),Color("#7e9390"),Vector3(0,0,0.57),Vector3(0.466,0.83,0.466),Vector3(PI/2,0,0))
			var prev := Vector3(0.221,0,0.16)
			for j in range(1,43):
				var t := j/42.0
				var theta := t*TAU*2.8
				var radius := lerpf(0.221,0.022,t)
				var next := Vector3(cos(theta)*radius,sin(theta)*radius,0.16+t*0.80)
				_rod(group,Color("#ced3bd"),prev,next,lerpf(0.038,0.015,t))
				prev=next
		else:
			_part(group,_shape("box"),Color("#536a64"),Vector3(0,0.015,0.095),Vector3(0.33,0.115,0.56),Vector3.ZERO)
			var prev := Vector3(0.096,0.080,0)
			for j in range(1,30):
				var t := j/29.0
				var theta := t*TAU*3.3
				var next := Vector3(cos(theta)*0.096,0.08+t*0.36,sin(theta)*0.096)
				_rod(group,Color("#d0ad6d"),prev,next,0.040)
				prev=next
			_orb(group,Color("#758c7e"),Vector3(0,0.48,0),Vector3(0.29,0.16,0.33))
		appendage_meshes[key] = _fuse(group)
	return parts

static func make_enemy(kind: int) -> Node3D:
	kind = clampi(kind,0,7)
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
	var magnitudes := [1.0,0.77,1.43,1.1,2.29,1.08,1.32,1.19]
	var size: float = magnitudes[kind]
	model.scale = Vector3.ONE*size
	root.set_meta("size",size)
	root.set_meta("puppet",model)
	root.set_meta("appendages",_appendages(model,kind))
	EnemyVisual.setup(root)
	return root

static func animate_enemy(model: Node3D, phase: float, move: float) -> void:
	var body := model.get_meta("puppet") as Node3D
	var size: float = model.get_meta("size")
	var hop := absf(sin(phase*5.4))*move
	body.position.y = hop*0.096*size
	body.rotation.z = sin(phase*5.4)*0.077*move
	body.scale = Vector3(1.0+0.029*hop,1.0-0.047*hop,1.0+0.029*hop)*size
