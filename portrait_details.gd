extends RefCounted

const GroomScene = preload("res://character/keeper_hair.glb")
class Geometry:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	func vertex(p:Vector3,n:Vector3,c:Color) -> void:
		points.append(p)
		normals.append(n.normalized())
		colors.append(c)
	func quad(k:int, stride:int) -> void:
		faces.append_array(PackedInt32Array([k,k+1,k+stride,k+1,k+stride+1,k+stride]))
	func mesh(material:Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = faces
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(0,material)
		return result

static var groom_mesh: Mesh
static var groom_material: ShaderMaterial
static var frame_material: StandardMaterial3D
static var frames_cache: Dictionary = {}

static func _material(roughness:float,metal:float,specular:float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = roughness
	m.metallic = metal
	m.metallic_specular = specular
	return m

static func _smooth(controls:Variant, closed:bool) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for p:Vector3 in controls:
		if pts.is_empty() or pts[-1].distance_squared_to(p)>0.000000001:
			pts.append(p)
	if closed and pts.size()>2 and pts[0].distance_squared_to(pts[-1])<0.000000001:
		pts.resize(pts.size()-1)
	if pts.size()<2:
		return pts
	var n := pts.size()
	var count := n if closed else n-1
	var path := PackedVector3Array()
	var steps := 5 if n<36 else 2
	for i in count:
		var p1 := pts[i]
		var p2 := pts[(i+1)%n]
		var p0 := pts[posmod(i-1,n)] if closed or i>0 else p1
		var p3 := pts[(i+2)%n] if closed or i+2<n else p2
		var span := p1.distance_to(p2)
		var m1 := (p2-p0)*span/maxf(0.00001,p0.distance_to(p1)+span)
		var m2 := (p3-p1)*span/maxf(0.00001,p2.distance_to(p3)+span)
		for j in steps:
			var t := float(j)/steps
			var t2 := t*t
			var t3 := t2*t
			path.append(p1*(2*t3-3*t2+1) + m1*(t3-2*t2+t)+p2*(-2*t3+3*t2)+m2*(t3-t2))
	if not closed:
		path.append(pts[-1])
	return path

static func _tube(g:Geometry,path:PackedVector3Array,width:float,mode:String) -> void:
	if path.size()<2:
		return
	var closed := mode=="rim"
	var min_y := path[0].y
	var max_y := min_y
	for p in path:
		min_y = minf(min_y,p.y)
		max_y = maxf(max_y,p.y)
	var offset := g.points.size()
	var count := path.size()
	const SIDES := 9
	for i in count:
		var previous := path[posmod(i-1,count)] if closed else path[maxi(0,i-1)]
		var following := path[(i+1)%count] if closed else path[mini(i+1,count-1)]
		var tangent := previous.direction_to(following)
		var ref := Vector3.BACK if closed else Vector3.UP
		if absf(ref.dot(tangent))>0.985:
			ref = Vector3.RIGHT
		var v := tangent.cross(ref).normalized()
		var u := v.cross(tangent).normalized()
		var top := smoothstep(0.44,0.88,(path[i].y-min_y)/maxf(0.00001,max_y-min_y))
		var t := float(i)/maxi(1,count-1)
		var radius := width*0.0068
		var dye := Color("#252628")
		if closed:
			radius = width*lerpf(0.0046,0.0087,top)
			dye = Color("#454346").lerp(Color("#1b1c1f"),top)
		elif mode=="arm":
			radius = width*(0.0060+0.0016*(1.0-smoothstep(0.04,0.30,t))+0.0014*smoothstep(0.72,0.97,t))
			dye = Color("#202226").lerp(Color("#454345"),sin(t*PI)*0.35)
		for j in SIDES+1:
			var angle := TAU*float(j)/SIDES
			var normal := (u*cos(angle)+v*sin(angle)).normalized()
			var cross_section := u*cos(angle)*(0.92 if closed else 1.12) + v*sin(angle)
			g.vertex(path[i]+cross_section*radius,normal,dye)
			if j<SIDES and (closed or i<count-1):
				var k := offset+i*(SIDES+1)+j
				var k_next := offset+((i+1)%count)*(SIDES+1)+j
				g.faces.append_array(PackedInt32Array([k,k+1,k_next,k+1,k_next+1,k_next]))

static func _lens(g:Geometry,path:PackedVector3Array) -> void:
	if path.size()<3:
		return
	var center := Vector3.ZERO
	for p in path:
		center += p
	center /= float(path.size())
	center.z += 0.0009
	var start := g.points.size()
	g.vertex(center,Vector3.BACK,Color.WHITE)
	for p in path:
		g.vertex(p-Vector3.BACK*0.00035,(Vector3.BACK+(p-center)*1.18).normalized(),Color.WHITE)
	for i in path.size():
		g.faces.append_array(PackedInt32Array([start,start+i+1,start+((i+1)%path.size())+1]))

static func _fallback_rim(lm:Dictionary,sgn:float) -> Array[Vector3]:
	var el:Vector3 = lm.get("eye_l",Vector3(-0.053,0.182,0.071))
	var er:Vector3 = lm.get("eye_r",Vector3(0.053,0.182,0.071))
	var eye := el if sgn<0 else er
	var span := el.distance_to(er)
	var ring:Array[Vector3] = []
	for o in [Vector2(0.97,0.58),Vector2(0.38,0.97),Vector2(-0.45,0.95),
			Vector2(-0.92,0.57),Vector2(-0.98,-0.10),Vector2(-0.71,-0.83),
			Vector2(-0.03,-1.0),Vector2(0.66,-0.80),Vector2(0.93,-0.21)]:
		ring.append(eye+Vector3(sgn*o.x*span*0.423,(o.y*0.286-0.025)*span,(0.12-0.065*o.x)*span))
	return ring

static func _add(parent:Node3D,label:String,mesh:Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

static func attach(parent:Node3D, lm:Dictionary) -> void:
	var key := hash(lm)
	if not frames_cache.has(key):
		var metal := Geometry.new()
		var glass := Geometry.new()
		var width := float(lm.get("head_width",0.24))
		var rims:Array = lm.get("eyeglass_rims",[])
		var arms:Array = lm.get("eyeglass_arms",[])
		var bridge:Variant = lm.get("eyeglass_bridge",[])
		var fallback_bridge:Array[Vector3] = []
		for i in 2:
			var sgn := -1.0 if i==0 else 1.0
			var controls:Variant = rims[i] if i<rims.size() else []
			var fallback:bool = controls.size()<5
			if fallback:
				controls = _fallback_rim(lm,sgn)
			var curve := _smooth(controls,true)
			_tube(metal,curve,width,"rim")
			_lens(glass,curve)
			if fallback:
				fallback_bridge.append(controls[3])
			else:
				var inner:Vector3 = controls[0]
				for p:Vector3 in controls:
					if absf(p.x)<absf(inner.x):
						inner = p
				fallback_bridge.append(inner)
			var arm:Variant = arms[i] if i<arms.size() else []
			if arm.size()<2:
				var hinge:Vector3 = controls[0]
				var ear:Vector3 = lm.get("ear_l" if i==0 else "ear_r",Vector3(sgn*width*0.51,0.162,-0.051))
				var temple:Vector3 = Vector3(ear.x,ear.y+width*0.13,hinge.z-width*0.20)
				arm = [hinge,temple,ear+Vector3(sgn*width*0.018,width*0.12,0),ear+Vector3(0,width*0.043,-width*0.10)]
			_tube(metal,_smooth(arm,false),width,"arm")
		if bridge.size()<2:
			bridge = [fallback_bridge[0],(fallback_bridge[0]+fallback_bridge[1])*0.5+Vector3(0,width*0.015,width*0.009),fallback_bridge[1]]
		_tube(metal,_smooth(bridge,false),width,"bridge")
		if frame_material==null:
			frame_material = _material(0.34,0.43,0.42)
		var lens_material := ShaderMaterial.new()
		lens_material.shader = preload("res://character/optics.gdshader")
		frames_cache[key] = [metal.mesh(frame_material),glass.mesh(lens_material)]
	var meshes:Array = frames_cache[key]
	if groom_mesh == null:
		var groom := GroomScene.instantiate()
		var surface := groom as MeshInstance3D
		if surface == null:
			surface = groom.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		groom_mesh = surface.mesh
		groom.free()
		groom_material = ShaderMaterial.new()
		groom_material.shader = preload("res://character/photo_hair.gdshader")
		groom_material.set_shader_parameter("pigment", preload("res://character/keeper_hair_pigment.png"))
		groom_material.set_shader_parameter("flow", preload("res://character/strand_flow.png"))
	var hair := _add(parent,"CombedShortHair",groom_mesh)
	hair.material_override = groom_material
	_add(parent,"OpticalFrame",meshes[0])
	_add(parent,"ClearLenses",meshes[1])
