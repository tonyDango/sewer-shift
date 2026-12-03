extends RefCounted

const Form = preload("res://character/head_form.gd")

# The boundary vertices are shared in position with the photographed facial mask.
# The remaining rings model the cranial vault, occiput and underside of the jaw.
static var rim_uv := PackedVector2Array([
	Vector2(0.383427,0.052039), Vector2(0.501910,0.042423), Vector2(0.611403,0.048891), Vector2(0.725857,0.077564),
	Vector2(0.813808,0.129226), Vector2(0.881881,0.198138), Vector2(0.926496,0.271820), Vector2(0.955592,0.363587),
	Vector2(0.963995,0.448969), Vector2(0.965615,0.533565), Vector2(0.956147,0.623117), Vector2(0.922375,0.716176),
	Vector2(0.863820,0.788466), Vector2(0.795432,0.838507), Vector2(0.713182,0.881848), Vector2(0.643113,0.911325),
	Vector2(0.569039,0.936147), Vector2(0.490742,0.955031), Vector2(0.401624,0.963181), Vector2(0.324898,0.958763),
	Vector2(0.275789,0.943586), Vector2(0.243303,0.922652), Vector2(0.215791,0.897747), Vector2(0.182885,0.862817),
	Vector2(0.159546,0.825272), Vector2(0.137013,0.765025), Vector2(0.115923,0.680748), Vector2(0.102492,0.598028),
	Vector2(0.093549,0.519337), Vector2(0.080777,0.439189), Vector2(0.070216,0.352287), Vector2(0.071303,0.279335),
	Vector2(0.088110,0.206533), Vector2(0.128135,0.144163), Vector2(0.197784,0.096730), Vector2(0.279519,0.068814),
])

class Surface:
	var points := PackedVector3Array()
	var shades := PackedColorArray()
	var normals := PackedVector3Array()
	var coordinates := PackedVector2Array()
	var indices := PackedInt32Array()

	func vertex(p: Vector3, c: Color, coord:=Vector2.ZERO) -> int:
		coordinates.append(coord)
		points.append(p)
		shades.append(c)
		normals.append(Vector3.ZERO)
		return points.size()-1

	func face(a: int,b: int,c: int,outward: Vector3) -> void:
		var n := (points[b]-points[a]).cross(points[c]-points[a])
		if n.length_squared() < 1.0e-18:
			return
		if n.dot(outward) < 0.0:
			var saved := a
			a=b
			b=saved
			n = -n
		# Godot uses clockwise triangles when viewed from outside.
		indices.append(a)
		indices.append(c)
		indices.append(b)
		normals[a] += n
		normals[b] += n
		normals[c] += n

	func quad(a: int,b: int,c: int,d: int,outward: Vector3) -> void:
		face(a,b,c,outward)
		face(a,c,d,outward)

	func attach(parent: Node3D, label: String, mat: Material) -> void:
		for i in normals.size():
			normals[i] = normals[i].normalized()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = coordinates
		arrays[Mesh.ARRAY_COLOR] = shades
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,mat)
		var part := MeshInstance3D.new()
		part.name = label
		part.mesh = mesh
		parent.add_child(part)

static var material: StandardMaterial3D

static func _skin_mat() -> StandardMaterial3D:
	if material == null:
		material = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.88
		material.metallic_specular = 0.20
	return material

static func attach(parent: Node3D, outline: Array, lm: Dictionary) -> void:
	if outline.size() < 8:
		return
	var skin: Color = lm.get("skin",Color("#b98970"))
	var seam_colors: Array = lm.get("outline_colors",[])
	var head_center: Vector3 = lm.get("head_center",Vector3(0,0.194,-0.018))
	var shell := Surface.new()
	var paths: Array[PackedVector3Array] = []
	for raw in outline:
		paths.append(_skull_profile(raw))
	var around := 5
	var count := outline.size()*around
	var subdivisions := 7
	var ring_count := (paths[0].size()-1)*subdivisions+1
	for ring in ring_count:
		var segment := mini(ring/subdivisions,paths[0].size()-2)
		var t := float(ring-segment*subdivisions)/subdivisions
		for i in count:
			var section := i / around
			var u := float(i % around)/around
			var path := paths[section]
			var prev := paths[posmod(section-1,paths.size())]
			var next := paths[(section+1)%paths.size()]
			var after := paths[(section+2)%paths.size()]
			var pa := _along(path,segment,t)
			var pb := _along(next,segment,t)
			var p := pa.cubic_interpolate(pb,_along(prev,segment,t),_along(after,segment,t),u)
			# The scanned face border is piecewise linear at its original landmarks.
			p = pa.lerp(pb,u).lerp(p,smoothstep(0.0,0.12,float(ring)/(ring_count-1)))
			# Follow the curve of the submental pad and lift the jaw angle in
			# front of the ear. Keep the first ring welded to the fitted GLB.
			var underside := 1.0 - smoothstep(0.035,0.106,p.y)
			var pad := exp(-pow((p.z-0.030)/0.044,2.0))
			var angle := exp(-pow((p.z+0.065)/0.037,2.0))
			p.y += (-0.011*pad+0.012*angle)*underside*smoothstep(0.0,7.0,float(ring))
			p = Form.skin(p)
			var seam := skin
			if seam_colors.size()==outline.size():
				seam = (seam_colors[section] as Color).lerp(seam_colors[(section+1)%outline.size()],u)
			var warm := skin.lerp(Color("#9d6a56"),0.13*clampf((0.16-p.y)/0.15,0,1))
			var blend := smoothstep(0.0,12.0,float(ring))
			var color := seam.lerp(warm,blend)
			color.a = blend
			shell.vertex(p,color,rim_uv[section].lerp(rim_uv[(section+1)%rim_uv.size()],u))
		if ring == 0:
			continue
		for i in count:
			var a := (ring-1)*count+i
			var b := (ring-1)*count+(i+1)%count
			var c := ring*count+(i+1)%count
			var d := ring*count+i
			var center := (shell.points[a]+shell.points[b]+shell.points[c]+shell.points[d])*0.25
			shell.quad(a,b,c,d,center-head_center)
	var rear := shell.vertex(Form.skin(Vector3(0,0.197,-0.164)),skin)
	for i in count:
		var first := (ring_count-1)*count+i
		var next := (ring_count-1)*count+(i+1)%count
		shell.face(first,next,rear,Vector3.FORWARD)
	shell.attach(parent,"CranialVault",_skin_mat())
	for side in [-1.0,1.0]:
		var root: Vector3 = lm.get("ear_l" if side < 0 else "ear_r",Vector3(side*0.123,0.162,-0.051))
		_ear(parent,root,side,skin)

static func _along(path: PackedVector3Array, i: int,t: float) -> Vector3:
	return path[i].cubic_interpolate(path[i+1],path[maxi(i-1,0)],path[mini(i+2,path.size()-1)],t)

static func _skull_profile(front: Vector3) -> PackedVector3Array:
	var normalized_y := (front.y-0.134)/(0.125 if front.y>0.134 else 0.134)
	var angle := atan2(normalized_y,front.x/0.12)
	var lateral := cos(angle)
	var vertical := sin(angle)
	var path := PackedVector3Array([front])
	# radius, midline height, height above midline, height below midline
	var sections := [
		Vector4(0.123,0.143,0.135,0.145),Vector4(0.127,0.154,0.155,0.150),
		Vector4(0.129,0.172,0.180,0.146),Vector4(0.127,0.180,0.179,0.128),
		Vector4(0.117,0.186,0.158,0.108),Vector4(0.095,0.190,0.126,0.092),
		Vector4(0.068,0.193,0.088,0.073),Vector4(0.035,0.195,0.047,0.040)]
	var last_z := front.z
	for j in sections.size():
		var section: Vector4 = sections[j]
		var depth: float
		match j:
			0: depth = front.z-0.013
			1: depth = lerpf(last_z,-0.050+0.019*vertical,0.52)
			2: depth = -0.051+0.021*vertical
			3: depth = -0.077+0.010*vertical
			4: depth = -0.101+0.006*vertical
			5: depth = -0.125
			6: depth = -0.145
			_: depth = -0.158
		depth = minf(depth,last_z-0.003)
		var px := lateral*section.x*(1.0-0.055*maxf(-vertical,0.0))
		var py := section.y+vertical*(section.z if vertical>0 else section.w)
		if j < 2:
			var blend := 0.55 if j == 0 else 0.84
			px = lerpf(front.x,px,blend)
			py = lerpf(front.y,py,blend)
		path.append(Vector3(px,py,depth))
		last_z = depth
	return path

static func _ear_p(root: Vector3,side: float,uv: Vector2,out: float) -> Vector3:
	var outward := Vector3(side*0.952,0.015,0.305).normalized()
	var front := Vector3(-side*0.305,0,0.952).normalized()
	return root+Vector3(side*0.007,0,0)+front*(uv.x*0.025-uv.y*0.007)+Vector3.UP*(uv.y*0.045)+outward*out

static func _contour() -> PackedVector2Array:
	# +u is anterior. The superior helix is broader than the free earlobe.
	var knots := PackedVector2Array([Vector2(0.12,1.0),Vector2(-0.38,0.94),Vector2(-0.78,0.73),
		Vector2(-0.99,0.41),Vector2(-1.0,0.03),Vector2(-0.87,-0.36),Vector2(-0.61,-0.68),
		Vector2(-0.36,-0.92),Vector2(-0.02,-1.0),Vector2(0.31,-0.92),Vector2(0.48,-0.71),
		Vector2(0.47,-0.50),Vector2(0.62,-0.32),Vector2(0.64,-0.10),Vector2(0.66,0.16),
		Vector2(0.86,0.45),Vector2(0.82,0.70),Vector2(0.54,0.92)])
	var result := PackedVector2Array()
	for i in knots.size():
		for sub in 3:
			result.append(knots[i].cubic_interpolate(knots[(i+1)%knots.size()],knots[posmod(i-1,knots.size())],knots[(i+2)%knots.size()],sub/3.0))
	return result

static func _ear(parent: Node3D,root: Vector3,side: float,skin: Color) -> void:
	var s := Surface.new()
	var contour := _contour()
	var count := contour.size()
	var outer := Vector3(side*0.952,0.015,0.305).normalized()
	var warm := skin.lerp(Color("#b56f61"),0.27)
	var helix := skin.lightened(0.11)
	var bowl := skin.lerp(Color("#82483d"),0.53)
	var hollow := skin.lerp(Color("#673b35"),0.64)
	# Closed back, seamless outer lip, helix crest, scapha and conchal bowl.
	var scales := [0.47,0.81,0.96,1.0,0.95,0.83,0.68,0.49,0.28]
	var levels := [-0.014,-0.010,-0.003,0.0035,0.010,0.015,0.0085,0.0033,0.0015]
	var shades := [warm.darkened(0.1),warm,warm,warm,helix,helix,warm,bowl,hollow]
	var concha_uv := Vector2(0.20,-0.14)
	for ring in scales.size():
		var scale: float = scales[ring]
		for uv in contour:
			var shape := concha_uv.lerp(uv,scale) if ring >= 4 else uv*scale
			var lobe := smoothstep(0.40,0.95,-uv.y)
			var depth: float = levels[ring]+lobe*(0.005 if ring>=6 else 0.001)
			var tint: Color = shades[ring]
			tint = tint.lerp(warm.lightened(0.03),lobe*0.64)
			s.vertex(_ear_p(root,side,shape,depth),tint)
		if ring>0:
			for i in count:
				var a := (ring-1)*count+i
				var b := (ring-1)*count+(i+1)%count
				var c := ring*count+(i+1)%count
				var d := ring*count+i
				var radial := (s.points[d]-_ear_p(root,side,Vector2.ZERO,0)).slide(outer).normalized()
				var expected := (-outer if ring<=2 else (radial if ring==3 else outer))
				s.quad(a,b,c,d,expected)
	var back := s.vertex(_ear_p(root,side,Vector2.ZERO,-0.016),warm)
	var deep := s.vertex(_ear_p(root,side,concha_uv,0.001),hollow)
	for i in count:
		s.face(back,i,(i+1)%count,-outer)
		s.face(deep,(scales.size()-1)*count+i,(scales.size()-1)*count+(i+1)%count,outer)
	# Curved posterior antihelix forks into the superior and anterior crura.
	_ear_ridge(s,root,side,[Vector3(-0.05,-0.52,0.011),Vector3(-0.25,-0.33,0.014),Vector3(-0.38,-0.04,0.015),Vector3(-0.33,0.25,0.016),Vector3(-0.18,0.53,0.016),Vector3(-0.07,0.67,0.014)],0.0027,helix)
	_ear_ridge(s,root,side,[Vector3(-0.34,0.19,0.014),Vector3(-0.16,0.31,0.015),Vector3(0.10,0.36,0.014),Vector3(0.32,0.37,0.013)],0.0023,warm.lightened(0.085))
	# Anterior tragus partially overlaps the entrance to the concha.
	_ear_ridge(s,root,side,[Vector3(0.56,0.06,0.010),Vector3(0.41,0.00,0.016),Vector3(0.40,-0.13,0.018),Vector3(0.47,-0.25,0.013)],0.0042,helix)
	_ear_ridge(s,root,side,[Vector3(-0.02,-0.49,0.010),Vector3(0.10,-0.45,0.014),Vector3(0.22,-0.44,0.012)],0.0023,warm.lightened(0.08))
	s.attach(parent,"LeftAuricle" if side<0 else "RightAuricle",_skin_mat())

static func _ear_ridge(s: Surface,root: Vector3,side: float,local: Array,radius: float,color: Color) -> void:
	var pts := PackedVector3Array()
	for knot: Vector3 in local:
		pts.append(_ear_p(root,side,Vector2(knot.x,knot.y),knot.z))
	var path := PackedVector3Array()
	for i in pts.size()-1:
		for j in 4:
			path.append(pts[i].cubic_interpolate(pts[i+1],pts[maxi(i-1,0)],pts[mini(i+2,pts.size()-1)],j/4.0))
	path.append(pts[-1])
	var first := s.points.size()
	var outer := Vector3(side*0.952,0.015,0.305).normalized()
	const SIDES := 8
	for i in path.size():
		var tangent := (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var along := tangent.cross(outer).normalized()
		var normal := along.cross(tangent).normalized()
		var taper := 0.08+0.92*pow(sin(PI*float(i)/(path.size()-1)),0.48)
		for k in SIDES:
			var angle := TAU*k/SIDES
			var offset := (along*cos(angle)+normal*sin(angle))*radius*taper
			s.vertex(path[i]+offset,color)
		if i>0:
			for k in SIDES:
				var a := first+(i-1)*SIDES+k
				var b := first+(i-1)*SIDES+(k+1)%SIDES
				var c := first+i*SIDES+(k+1)%SIDES
				var d := first+i*SIDES+k
				s.quad(a,b,c,d,s.points[d]-path[i])
	for k in range(1,SIDES-1):
		s.face(first,first+k,first+k+1,path[0]-path[1])
		var end := first+(path.size()-1)*SIDES
		s.face(end,end+k,end+k+1,path[-1]-path[-2])
