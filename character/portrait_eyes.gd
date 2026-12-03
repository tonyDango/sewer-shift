extends RefCounted

const Form = preload("res://character/head_form.gd")
const EyeFilm = preload("res://character/cornea.gdshader")
const COLUMNS := 36
const ROWS := 9
static var mesh: ArrayMesh

# The two rims follow the photographed smile independently.
static var LEFT_TOP := PackedVector3Array([Vector3(-0.07398,0.18309,0.06546),Vector3(-0.07044,0.18327,0.06965),Vector3(-0.06657,0.18384,0.07282),Vector3(-0.06087,0.18469,0.07579),Vector3(-0.053,0.18491,0.07817),Vector3(-0.0459,0.18414,0.07859),Vector3(-0.03915,0.18315,0.07671),Vector3(-0.03463,0.18163,0.07466),Vector3(-0.03242,0.18003,0.07372)])
static var LEFT_BOTTOM := PackedVector3Array([Vector3(-0.07398,0.18309,0.06546),Vector3(-0.06996,0.18139,0.06886),Vector3(-0.06587,0.18036,0.07166),Vector3(-0.06026,0.1791,0.07484),Vector3(-0.05243,0.17793,0.07698),Vector3(-0.04508,0.17765,0.07742),Vector3(-0.03871,0.17839,0.07599),Vector3(-0.03486,0.17931,0.07382),Vector3(-0.03242,0.18003,0.07372)])
static var RIGHT_TOP := PackedVector3Array([Vector3(0.02993,0.18079,0.07546),Vector3(0.03293,0.18186,0.07678),Vector3(0.0391,0.18322,0.07823),Vector3(0.04743,0.18352,0.07944),Vector3(0.05477,0.1832,0.07913),Vector3(0.06231,0.18252,0.07677),Vector3(0.06737,0.18185,0.07341),Vector3(0.07068,0.18147,0.07011),Vector3(0.07326,0.18146,0.06596)])
static var RIGHT_BOTTOM := PackedVector3Array([Vector3(0.02993,0.18079,0.07546),Vector3(0.03246,0.18042,0.07581),Vector3(0.03766,0.17966,0.0779),Vector3(0.04507,0.17848,0.07911),Vector3(0.0527,0.17801,0.07891),Vector3(0.06048,0.17845,0.07624),Vector3(0.06573,0.17919,0.07297),Vector3(0.06975,0.18003,0.06966),Vector3(0.07326,0.18146,0.06596)])

static func _rim(points: PackedVector3Array, f: float) -> Vector3:
	var t := f * float(points.size()-1)
	var i := mini(floori(t),points.size()-2)
	return Form.skin(points[i].cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(points.size()-1,i+2)],t-i))

static func _eye(left: bool, verts: PackedVector3Array, normals: PackedVector3Array, uv: PackedVector2Array, indices: PackedInt32Array) -> void:
	var upper: PackedVector3Array = LEFT_TOP if left else RIGHT_TOP
	var lower: PackedVector3Array = LEFT_BOTTOM if left else RIGHT_BOTTOM
	var center: Vector3 = Form.skin(Vector3(-.053,.1814,.074) if left else Vector3(.0522,.1807,.075))
	var offset := verts.size()
	for x in COLUMNS+1:
		var u := float(x)/COLUMNS
		var top := _rim(upper,u)
		var bottom := _rim(lower,u)
		var lid := sin(PI*u)
		top.y += .0016*lid
		bottom.y -= .0006*lid
		for row in ROWS+1:
			var v := float(row)/ROWS
			var p := bottom.lerp(top,v)
			p.z += .0007 + lid*(.0026 + .0018*sin(PI*v))
			verts.append(p)
			normals.append(Vector3((p.x-center.x)*31.0,(p.y-center.y)*42.0,1.0).normalized())
			uv.append(Vector2((p.x-center.x)/.0104,(p.y-center.y)/.0104))
			if x < COLUMNS and row < ROWS:
				var j := offset+x*(ROWS+1)+row
				indices.append_array(PackedInt32Array([j,j+1,j+ROWS+1,j+1,j+ROWS+2,j+ROWS+1]))

static func attach(parent: Node3D) -> void:
	if mesh == null:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var coords := PackedVector2Array()
		var indices := PackedInt32Array()
		for left in [true,false]:
			_eye(left,vertices,normals,coords,indices)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TEX_UV]=coords
		arrays[Mesh.ARRAY_INDEX]=indices
		mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var wetness:=ShaderMaterial.new()
		wetness.shader=EyeFilm
		mesh.surface_set_material(0,wetness)
	var eyes:=MeshInstance3D.new()
	eyes.name="CornealSurfaces"
	eyes.mesh=mesh
	eyes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(eyes)
