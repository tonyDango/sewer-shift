extends RefCounted

# Cloth, skin and hardware are separate tailored meshes. Y is up; the face points toward +Z.
const COTTON_MAP = preload("res://character/cotton_fabric.png")
const TEE_PANEL = preload("res://character/tee_panel.png")
const SKIN_GRAIN = preload("res://character/skin_grain.png")
const TWILL_MAP = preload("res://character/twill_fabric.png")
const Trails = preload("res://keeper_trails.gd")
const Choreography = preload("res://keeper_motion.gd")
const Head = preload("res://portrait_head.gd")
const SKIN = Color("#be8f74")
const SHIRT = Color("#c8c9c5")
const HEM = Color("#b2b8b2")
const TROUSER = Color("#827861")
const STITCH = Color("#746a50")
const SOLE = Color("#494b48")
static var mats: Dictionary = {}

static var skin_shader: ShaderMaterial

static func _skin() -> ShaderMaterial:
	if skin_shader == null:
		skin_shader = ShaderMaterial.new()
		skin_shader.shader = preload("res://character/body_skin.gdshader")
		skin_shader.set_shader_parameter("grain",SKIN_GRAIN)
		skin_shader.set_shader_parameter("dermis",Color("#ab806b"))
	return skin_shader

static func _mat(c: Color) -> Material:
	if c == SKIN:
		return _skin()
	if not mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.91
		m.metallic_specular = 0.17
		mats[c] = m
	return mats[c]

static func _joint(p: Node3D, key: String, xyz := Vector3.ZERO) -> Node3D:
	var g := Node3D.new()
	g.name = key
	g.position = xyz
	p.add_child(g)
	return g

static func _mesh(p: Node3D,key: String,v: PackedVector3Array,n: PackedVector3Array,idx: PackedInt32Array,c: Color,uv := PackedVector2Array()) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = idx
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var part := MeshInstance3D.new()
	part.name = key
	part.mesh = m
	part.material_override = _mat(c)
	p.add_child(part)
	return part

static func _seam_mesh(p: Node3D,key: String,pts: Array,radii: Array,c: Color,sides := 9) -> MeshInstance3D:
	var v := PackedVector3Array()
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	var uv := PackedVector2Array()
	var last_side := Vector3.UP
	for j in pts.size():
		var before: Vector3 = pts[maxi(0,j-1)]
		var after: Vector3 = pts[mini(pts.size()-1,j+1)]
		var tangent := (after-before).normalized()
		if j == 0:
			last_side = Vector3.FORWARD if absf(tangent.z)<0.88 else Vector3.RIGHT
		var u := (last_side-tangent*tangent.dot(last_side)).normalized()
		var w := u.cross(tangent).normalized()
		last_side = u
		for i in sides:
			var a := TAU*i/sides
			var normal := u*cos(a)+w*sin(a)
			v.append(pts[j]+normal*float(radii[j]))
			ns.append(normal)
			uv.append(Vector2(float(i)/sides,float(j)/(pts.size()-1)))
			if j < pts.size()-1:
				var h := j*sides+i
				var k := j*sides+(i+1)%sides
				idx.append_array(PackedInt32Array([h,k,h+sides,k,k+sides,h+sides]))
	return _mesh(p,key,v,ns,idx,c,uv)

# A section vector contains its height, half-width, half-depth and forward displacement.
static func _point(sec: Vector4,a: float,kind: String,s: float) -> Vector3:
	var y := sec.x
	var cx := cos(a)
	var sz := sin(a)
	var x := signf(cx)*pow(absf(cx),0.89)
	var z := signf(sz)*pow(absf(sz),0.94)
	var dx := sec.y
	var dz := sec.z
	var offset := sec.w
	match kind:
		"shirt":
			var low := 1.0-smoothstep(1.17,1.95,y)
			var side := pow(absf(cx),1.8)
			var hip_clearance := 1.0-smoothstep(1.27,1.54,y)
			dx += hip_clearance*0.023
			dz += hip_clearance*(0.032+0.057*maxf(-sz,0.0))
			var folds := sin(9.0*a+1.48*y)+0.50*sin(15*a-4.1*y+0.5)
			dx += (0.0018+low*0.0035)*folds
			dz += (0.0020+low*0.0045)*folds
			y += (sin(a*3.0+0.9)*0.014+0.007*cx)*low
			var front := maxf(sz,0.0)*maxf(sz,0.0)
			var across := x*dx
			var diagonal := y-1.294-0.223*across-0.134*across*across
			dz += front*(0.014*exp(-pow(diagonal/0.043,2))-0.010*exp(-pow((diagonal-0.049)/0.034,2)))*(0.64+0.36*cx)
			var drape := y-1.495+0.374*across
			dz += front*0.011*exp(-pow(drape/0.046,2))*smoothstep(-0.20,0.22,across)
			var shoulder_fold := a-1.65-0.60*(y-1.9)
			dz -= 0.005*exp(-pow(shoulder_fold/0.109,2))*smoothstep(1.72,1.95,y)
			if sec.x>1.92:
				var neck := smoothstep(1.93,2.10,sec.x)
				y -= maxf(sz,0.0)*0.069*neck
			var back := maxf(0.0,-sz)
			var flank := absf(across)
			var shoulder_blades := 0.017*exp(-pow((flank-0.165)/0.090,2))*exp(-pow((y-1.84)/0.16,2))
			var spine := -0.012*exp(-pow((across-0.012)/0.060,2))*exp(-pow((y-1.77)/0.20,2))
			var tension := y-(1.72-0.63*flank+0.09*across)
			var stress := 0.018*exp(-pow(tension/0.047,2))-0.010*exp(-pow((tension-0.044)/0.04,2))
			var cascade := across-(0.058+0.045*sin(y*5.4))
			var hanging := (0.021*exp(-pow(cascade/0.043,2))-0.012*exp(-pow((cascade-0.059)/0.045,2)))*(1.0-smoothstep(1.42,1.80,y))
			dz += back*back*(shoulder_blades+spine+stress*smoothstep(0.05,0.28,flank)+hanging)
			# Fabric gathers under the arms and over the front hem.
			dz -= 0.010*side*exp(-pow((sec.x-1.81)/0.078,2))
		"neck":
			var top := smoothstep(2.07,2.225,y)
			y -= maxf(sz,0.0)*0.067*(1.0-smoothstep(2.071,2.116,sec.x))
			y += (1.0-sz)*0.021*top
			var ridge := exp(-pow((absf(cx)-(0.30+top*0.46))/0.15,2))
			dz += 0.0043*maxf(sz,0.0)*ridge
		"collar":
			y -= maxf(sz,0.0)*0.069*smoothstep(1.93,2.10,sec.x)
		"sleeve":
			var hem := 1.0-smoothstep(-0.285,-0.05,y)
			var tension := y+0.145+0.08*sz-0.042*cx*s
			dx += 0.0065*exp(-pow(tension/0.048,2))-0.0035*exp(-pow((tension-0.036)/0.025,2))
			dx += hem*0.008*sin(6*a+1.2*s)
			dz += hem*0.008*sin(7*a+0.4)
			y += hem*0.006*s*cx + 0.003*sz
		"thigh","shin":
			var weave := sin(5*a+7*y+s)*0.004+sin(9*a-5*y)*0.002
			dx += weave
			dz += weave
			# Local bending folds cluster around the knees and boot top.
			if kind == "shin":
				dz += (0.006*cos(2*a+42*y)+0.004*sin(4*a-65*y))*smoothstep(0.23,0.42,-y)
			elif kind == "thigh":
				dz += 0.007*cos(3*a+35*y)*smoothstep(0.23,0.39,-y)
		"shoe":
			x *= 1.0+0.11*sz
	var inward := -s*0.058*smoothstep(-0.035,0.049,sec.x) if kind=="sleeve" else 0.0
	return Vector3(x*maxf(dx,0.0001)+inward,y,z*maxf(dz,0.0001)+offset)

static func _loft(p: Node3D,key: String,sections: Array,c: Color,kind := "",side := 1.0,count := 40) -> MeshInstance3D:
	if kind in ["shirt","sleeve","shin","neck"]:
		var sampled := []
		for row in sections.size()-1:
			var bottom: Vector4 = sections[row]
			var top: Vector4 = sections[row+1]
			var count_y := maxi(1,ceili(absf(top.x-bottom.x)/0.015))
			for j in count_y:
				sampled.append(bottom.lerp(top,float(j)/count_y))
		sampled.append(sections[-1])
		sections = sampled
	var v := PackedVector3Array()
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in sections.size():
		for i in count:
			var a := TAU*i/count
			v.append(_point(sections[j],a,kind,side))
			var prev := _point(sections[maxi(0,j-1)],a,kind,side)
			var next := _point(sections[mini(sections.size()-1,j+1)],a,kind,side)
			var horizontal := _point(sections[j],a+0.002,kind,side) - _point(sections[j],a-0.002,kind,side)
			ns.append((next-prev).cross(horizontal).normalized())
			if j < sections.size()-1:
				var h := j*count+i
				var k := j*count+(i+1)%count
				idx.append_array(PackedInt32Array([h,k,h+count,k,k+count,h+count]))
	return _mesh(p,key,v,ns,idx,c)

static func _ring_line(p: Node3D,key: String,sec: Vector4,kind: String,side: float,t: float,c: Color) -> void:
	var pts := []
	var rr := []
	for j in 43:
		pts.append(_point(sec,TAU*j/42.0,kind,side))
		rr.append(t)
	_seam_mesh(p,key,pts,rr,c,6)

static func _skin_limb(p: Node3D,key: String,sections: Array) -> MeshInstance3D:
	return _loft(p,key,sections,SKIN,"",1.0,40)

static func _skinned_cloth(tint: Color, lower: float, upper: float, twill := false, cut := 0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://character/garment.gdshader")
	mat.set_shader_parameter("panel_map",TEE_PANEL)
	mat.set_shader_parameter("cut",cut)
	mat.set_shader_parameter("cotton_panel",not twill)
	mat.set_shader_parameter("dye",tint)
	mat.set_shader_parameter("photo_fabric",TWILL_MAP if twill else COTTON_MAP)
	mat.set_shader_parameter("density",Vector2(3.0,2.2) if twill else Vector2(1.52,2.30))
	mat.set_shader_parameter("blend_zone",Vector2(lower,upper))
	mat.set_shader_parameter("joint_correction",Transform3D.IDENTITY)
	return mat

static func _shirt(p: Node3D) -> Array:
	var sections := [
		Vector4(1.107,0.315,0.186,0.001),Vector4(1.111,0.340,0.196,0.003),Vector4(1.126,0.342,0.195,0.003),
		Vector4(1.171,0.337,0.197,0.008),Vector4(1.22,0.329,0.196,0.010),Vector4(1.28,0.328,0.193,0.012),
		Vector4(1.35,0.324,0.191,0.013),Vector4(1.42,0.315,0.187,0.014),Vector4(1.48,0.306,0.182,0.015),
		Vector4(1.55,0.305,0.176,0.016),Vector4(1.62,0.306,0.176,0.018),Vector4(1.69,0.313,0.178,0.019),
		Vector4(1.76,0.319,0.181,0.016),Vector4(1.82,0.322,0.181,0.012),Vector4(1.88,0.324,0.176,0.008),
		Vector4(1.943,0.322,0.167,0.001),Vector4(1.989,0.303,0.146,-0.003),Vector4(2.008,0.266,0.133,-0.006),
		Vector4(2.028,0.214,0.123,-0.007),Vector4(2.055,0.163,0.113,-0.007),Vector4(2.081,0.119,0.104,-0.006)]
	_loft(p,"CottonTee",sections,SHIRT,"shirt",1.0,70)
	_ring_line(p,"HemStitch",Vector4(1.132,0.342,0.198,0.004),"shirt",1.0,0.0018,HEM)
	for s in [-1.0,1.0]:
		var side_pts := []
		var radii := []
		for row in sections:
			if row.x>1.86:
				break
			var dot := _point(row,0.04 if s>0.0 else PI-0.04,"shirt",1.0)
			side_pts.append(dot)
			radii.append(0.00195)
		_seam_mesh(p,"SideSeam",side_pts,radii,HEM,6)
	_loft(p,"RibbedNeck",[Vector4(2.060,0.157,0.123,-0.006),Vector4(2.065,0.157,0.124,-0.006),Vector4(2.073,0.146,0.120,-0.006),Vector4(2.084,0.125,0.108,-0.006),Vector4(2.091,0.108,0.096,-0.006),Vector4(2.088,0.104,0.094,-0.006)],Color("#969f9b"),"collar",1.0,60)
	_ring_line(p,"CrewNeckStitch",Vector4(2.068,0.153,0.125,-0.006),"collar",1.0,0.0022,Color("#a5b0a7"))
	var cotton := _skinned_cloth(SHIRT,1.20,1.79,false,1)
	var trim := _skinned_cloth(HEM,1.20,1.79)
	for child in p.get_children():
		if child.name == &"CottonTee":
			child.material_override = cotton
		elif child is MeshInstance3D and child.name != &"RibbedNeck" and child.name != &"CrewNeckStitch":
			child.material_override = trim
	return [cotton,trim]

static func _leg(rig: Node3D,s: float,tag: String) -> Array:
	var hip := _joint(rig,"Hip"+tag,Vector3(s*0.151,1.244,-0.007))
	var upper := [
		Vector4(-0.605,0.080,0.094,0.014),Vector4(-0.587,0.099,0.113,0.014),Vector4(-0.554,0.108,0.119,0.016),
		Vector4(-0.523,0.103,0.126,0.020),Vector4(-0.484,0.103,0.125,0.017),Vector4(-0.422,0.107,0.124,0.009),
		Vector4(-0.329,0.118,0.133,0.004),Vector4(-0.234,0.127,0.142,-0.003),Vector4(-0.157,0.137,0.146,-0.008),
		Vector4(-0.088,0.151,0.151,-0.012),Vector4(-0.015,0.155,0.156,-0.013),Vector4(0.068,0.142,0.146,-0.012),
		Vector4(0.106,0.121,0.129,-0.011)]
	var stripe := []
	var radii := []
	for sec in upper:
		if sec.x < -0.50:
			continue
		var pt := _point(sec,0.049 if s>0 else PI-0.049,"thigh",s)
		stripe.append(pt)
		radii.append(0.0022)
	_seam_mesh(hip,"Outseam",stripe,radii,STITCH,6)
	# Patch pocket wraps around the thigh instead of sitting on a flat block.
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in 5:
		var yy := -0.313+float(j)*0.039
		var sec := Vector4(yy,0.125+0.011*j/4.0,0.138+0.010*j/4.0,-0.002)
		for i in 9:
			var a := lerpf(-0.66,0.80,i/8.0)
			var loc := _point(sec,a,"thigh",s)
			loc.x = (absf(loc.x)+0.006)*s
			loc.y -= 0.013*(1.0-absf(i-4.0)/4.0) if j == 0 else 0.0
			pv.append(loc)
			pn.append(Vector3(cos(a)*s,0,sin(a)).normalized())
			if i<8 and j<4:
				var h := j*9+i
				if s>0:
					ix.append_array(PackedInt32Array([h,h+1,h+9,h+1,h+10,h+9]))
				else:
					ix.append_array(PackedInt32Array([h,h+9,h+1,h+1,h+9,h+10]))
	var pocket := _mesh(hip,"CargoPocket",pv,pn,ix,TROUSER.lightened(0.035))
	pocket.material_override = _skinned_cloth(TROUSER.lightened(0.035),-1.3,-1.2,true)
	# Turn the back welt round the seat rather than projecting it as a flat mark.
	var welt := []
	var stitch := []
	for i in 15:
		var t := i/14.0
		var angle := -1.96+t*1.13
		var y := -0.145+0.030*t
		var point := _point(Vector4(y,0.142,0.151,-0.009),angle,"thigh",s)
		point.x *= s
		point.z -= 0.002
		welt.append(point)
		stitch.append(0.0041 if i>0 and i<14 else 0.0022)
	_seam_mesh(hip,"RearPocketWelt",welt,stitch,STITCH,8)
	var lid := []
	var lid_r := []
	for i in 9:
		lid.append(pv[27+i]+Vector3(s*0.002,0,0))
		lid_r.append(0.0033)
	_seam_mesh(hip,"PocketFlap",lid,lid_r,STITCH,7)
	if s>0:
		var printmark := Label3D.new()
		printmark.text = "M"
		printmark.font_size = 90
		printmark.pixel_size = 0.00074
		printmark.position = Vector3(0.027,-0.211,0.149)
		printmark.rotation = Vector3(0.02,0.19,-0.06)
		printmark.modulate = Color("#e8e4cf")
		printmark.outline_size = 0
		printmark.shaded = true
		hip.add_child(printmark)
	var knee := _joint(hip,"Knee"+tag,Vector3(0,-0.562,0.011))
	var lower := [Vector4(-0.601,0.076,0.085,-0.019),Vector4(-0.582,0.090,0.100,-0.017),
		Vector4(-0.552,0.097,0.100,0.0),Vector4(-0.531,0.095,0.095,0.002),Vector4(-0.494,0.082,0.095,-0.012),
		Vector4(-0.458,0.085,0.102,-0.012),Vector4(-0.412,0.082,0.103,-0.008),Vector4(-0.299,0.087,0.105,-0.011),
		Vector4(-0.198,0.096,0.118,-0.015),Vector4(-0.114,0.096,0.121,-0.008),Vector4(-0.048,0.092,0.115,0.0),
		Vector4(0.004,0.099,0.115,0.004),Vector4(0.038,0.090,0.108,0.003)]
	var complete := []
	for sec: Vector4 in lower:
		if sec.x <= -0.048:
			complete.append(Vector4(sec.x-0.562,sec.y,sec.z,sec.w+0.011))
	complete.append(Vector4(-0.584,0.102,0.120,0.017))
	complete.append(Vector4(-0.561,0.100,0.120,0.020))
	complete.append(Vector4(-0.545,0.103,0.124,0.020))
	for sec: Vector4 in upper:
		if sec.x >= -0.523:
			complete.append(sec)
	var trouser := _loft(hip,"ArticulatedTrouserLeg",complete,TROUSER,"shin",s,48)
	var trouser_skin := _skinned_cloth(TROUSER,-0.635,-0.469,true)
	trouser.material_override = trouser_skin
	_ring_line(knee,"AnkleStitch",Vector4(-0.568,0.095,0.104,-0.008),"shin",s,0.0021,STITCH)
	var ankle := _joint(knee,"Ankle"+tag,Vector3(0,-0.571,-0.002))
	var sole := [Vector4(-0.105,0.086,0.174,0.067),Vector4(-0.096,0.101,0.199,0.073),Vector4(-0.080,0.104,0.199,0.074),Vector4(-0.061,0.105,0.194,0.073)]
	_loft(ankle,"RubberOutsole",sole,SOLE,"shoe",s)
	var vamp := [Vector4(-0.061,0.104,0.194,0.073),Vector4(-0.042,0.102,0.189,0.065),Vector4(-0.025,0.101,0.179,0.061),Vector4(-0.003,0.097,0.155,0.043),Vector4(0.035,0.083,0.125,0.018),Vector4(0.058,0.077,0.104,0.005),Vector4(0.067,0.057,0.084,0.002)]
	var upper_shoe := _loft(ankle,"SlateCanvasShoe",vamp,Color("#454d4d"),"shoe",s)
	_shoe_details(ankle,upper_shoe,s)
	return [hip,knee,ankle,trouser_skin]

static func _upper_point(shell: TriangleMesh, x: float, z: float) -> Vector3:
	var hit := shell.intersect_segment(Vector3(x,0.19,z),Vector3(x,-0.080,z))
	if not hit.is_empty():
		return Vector3(hit.position)+Vector3.UP*0.0024
	return Vector3(x,0.002,z)

static func _shoe_details(ankle: Node3D, shoe: MeshInstance3D, s: float) -> void:
	var shell := shoe.mesh.generate_triangle_mesh()
	var trim := Color("#69706b")
	for i in 5:
		var z := 0.071+i*0.019
		for sign_x: float in [-1.0,1.0]:
			var a := _upper_point(shell,sign_x*0.047,z)
			var b := _upper_point(shell,0,z+0.0085)+Vector3.UP*(0.0033 if sign_x>0 else 0.0055)
			var c := _upper_point(shell,-sign_x*0.047,z+0.0165)
			_seam_mesh(ankle,"CrossLace",[a,b,c],[0.0028,0.0031,0.0026],Color("#a4a39a"),8)
	var toe := []
	var rr := []
	for i in 17:
		var x := (i/16.0*2.0-1.0)*0.079
		toe.append(_upper_point(shell,x,0.198-0.035*pow(absf(x)/0.079,1.8)))
		rr.append(0.0026)
	_seam_mesh(ankle,"VampTopstitch",toe,rr,trim,7)
	for side: float in [-1.0,1.0]:
		var panel := []
		var thick := []
		for k: Vector2 in [Vector2(0.089,0.025),Vector2(0.091,0.049),Vector2(0.084,0.078),Vector2(0.067,0.111),Vector2(0.055,0.150)]:
			panel.append(_upper_point(shell,k.x*side,k.y))
			thick.append(0.0028)
		_seam_mesh(ankle,"EyestaySeam",panel,thick,trim,7)
	_ring_line(ankle,"Foxing",Vector4(-0.084,0.1055,0.200,0.073),"shoe",s,0.0025,Color("#5b5c56"))

static func _tool(hand: Node3D,s: float,accent: Color) -> Array:
	var tool := _joint(hand,"Plunger",Vector3(s*0.003,-0.089,0.044))
	tool.quaternion = Quaternion(Vector3.UP,Vector3(s*0.23,0.16,0.94).normalized())
	var wood_sections := [Vector4(-0.153,0.001,0.001,0),Vector4(-0.149,0.021,0.021,0),Vector4(-0.140,0.024,0.024,0),Vector4(-0.098,0.020,0.020,0),Vector4(0.103,0.019,0.019,0),Vector4(0.39,0.021,0.021,0),Vector4(0.45,0.020,0.020,0)]
	_loft(tool,"BeechHandle",wood_sections,Color("#c49159"),"",s,24)
	var grip := _loft(tool,"GripBinding",[Vector4(0.087,0.020,0.020,0),Vector4(0.091,0.024,0.024,0),Vector4(0.145,0.024,0.024,0),Vector4(0.149,0.020,0.020,0)],accent,"",s,24)
	var band := _loft(tool,"FerruleTrim",[Vector4(0.334,0.021,0.021,0),Vector4(0.337,0.024,0.024,0),Vector4(0.352,0.024,0.024,0),Vector4(0.356,0.021,0.021,0)],accent,"",s,24)
	var sections := [Vector4(0.392,0.020,0.020,0),Vector4(0.3925,0.033,0.033,0),Vector4(0.399,0.037,0.037,0),Vector4(0.438,0.037,0.037,0),Vector4(0.446,0.052,0.052,0),Vector4(0.452,0.069,0.069,0),Vector4(0.468,0.088,0.088,0),Vector4(0.489,0.107,0.107,0),Vector4(0.518,0.124,0.124,0),Vector4(0.544,0.132,0.132,0),Vector4(0.552,0.144,0.144,0),Vector4(0.563,0.147,0.147,0),Vector4(0.570,0.145,0.145,0),Vector4(0.573,0.137,0.137,0)]
	_loft(tool,"RubberBell",sections,Color("#ba4938"),"",s,48)
	_loft(tool,"SuctionCavity",[Vector4(0.573,0.137,0.137,0),Vector4(0.567,0.132,0.132,0),Vector4(0.537,0.123,0.123,0),Vector4(0.510,0.110,0.110,0),Vector4(0.488,0.087,0.087,0),Vector4(0.469,0.060,0.060,0),Vector4(0.466,0.0003,0.0003,0)],Color("#852f2b"),"",s,48)
	return [grip,band]

# Finger stations are measured along the tilted handle. Mirroring around its axis
# keeps the pads in contact when the animation turns either wrist over.
static func _hand(wrist: Node3D, s: float) -> void:
	_skin_limb(wrist,"Palm",[Vector4(-0.126,0.006,0.009,0.021),Vector4(-0.119,0.030,0.036,0.021),Vector4(-0.105,0.049,0.050,0.018),Vector4(-0.080,0.055,0.052,0.014),Vector4(-0.054,0.049,0.047,0.009),Vector4(-0.034,0.045,0.043,0.003),Vector4(-0.012,0.042,0.041,0.000),Vector4(0.012,0.038,0.038,-0.003),Vector4(0.025,0.022,0.023,-0.004),Vector4(0.029,0.001,0.001,-0.004)])
	var grip := Vector3(s*0.003,-0.089,0.044)
	var axis := Vector3(s*0.23,0.16,0.94).normalized()
	var outward := Vector3(s*0.971,0,-0.238).normalized()
	var up := (Vector3.UP-axis*axis.y).normalized()
	for i in 4:
		var base: Vector3 = grip+axis*float([-0.065,-0.040,-0.013,0.016][i])
		var scale_f: float = [0.83,0.97,1.015,0.98][i]
		var width: float = [0.0117,0.0137,0.014,0.0130][i]
		var controls := [
			base+outward*0.026+up*0.030,base+outward*0.043+up*0.018,
			base+outward*(0.051*scale_f)+up*0.002,base+outward*(0.047*scale_f)-up*0.017,
			base+outward*(0.034*scale_f)-up*0.032,base+outward*0.014-up*0.040,
			base-outward*(0.001+0.007*scale_f)-up*0.036,base-outward*(0.007+0.013*scale_f)-up*0.024]
		_digit(wrist,"Finger"+str(i),controls,[0.83,0.95,1.09,0.93,1.03,0.84,0.81,0.44],width)
		var end: Vector3 = controls[-1]
		var path_axis := (end-Vector3(controls[-3])).normalized()
		var normal := (-up*0.84-outward*0.28).normalized()
		_nail(wrist,"DistalNail"+str(i),end-path_axis*0.008+normal*(width*0.73),path_axis,normal,width*0.69,width*0.85)
	var thumb := [Vector3(-s*0.029,-0.035,0.022),Vector3(-s*0.047,-0.044,0.038),
		Vector3(-s*0.053,-0.058,0.057),Vector3(-s*0.050,-0.067,0.075),
		Vector3(-s*0.033,-0.076,0.089),Vector3(-s*0.016,-0.084,0.093),Vector3(-s*0.005,-0.088,0.092)]
	_digit(wrist,"OpposingThumb",thumb,[1.12,1.16,1.08,0.94,0.99,0.83,0.46],0.0172)
	var tip:Vector3 = thumb[-1]
	var heading := (tip-Vector3(thumb[-3])).normalized()
	var face := Vector3(-0.22*s,0.53,0.82).normalized()
	_nail(wrist,"Thumbnail",tip-heading*0.010+face*0.0122,heading,face,0.0117,0.014)
	for j in 3:
		var z := -0.029+j*0.020
		_seam_mesh(wrist,"Metacarpal",[Vector3(s*0.030,-0.025,z*0.40),Vector3(s*0.044,-0.049,z*0.80+0.003),Vector3(s*0.052,-0.066,z+0.005),Vector3(s*0.055,-0.078,z+0.007)],[0.0001,0.0026,0.0029,0.0001],SKIN,8)

static func _digit(parent: Node3D, key: String, controls: Array, widths: Array, radius: float) -> void:
	var points := []
	var radii := []
	for i in controls.size()-1:
		var p: Vector3 = controls[i]
		for j in 4:
			var t := j*0.25
			points.append(p.cubic_interpolate(controls[i+1],controls[maxi(0,i-1)],controls[mini(controls.size()-1,i+2)],t))
			radii.append(radius*lerpf(widths[i],widths[i+1],t))
	var end: Vector3 = controls[-1]
	points.append(end)
	radii.append(radius*float(widths[-1]))
	points.append(end+(end-Vector3(controls[-2])).normalized()*radius*0.26)
	radii.append(0.0001)
	var digit := _seam_mesh(parent,key,points,radii,SKIN,16)
	var pad := _skin().duplicate() as ShaderMaterial
	pad.set_shader_parameter("finger",true)
	digit.material_override = pad

static func _nail(parent: Node3D,key: String,center: Vector3,along: Vector3,normal: Vector3,width: float,length: float) -> void:
	var flat := along.slide(normal).normalized()
	var side := flat.cross(normal).normalized()
	var v := PackedVector3Array([center+normal*0.0011])
	var ns := PackedVector3Array([normal])
	var idx := PackedInt32Array()
	for j in 21:
		var a := TAU*j/20.0
		var x := cos(a)
		var y := sin(a)
		v.append(center+side*x*width*(0.95-0.13*y)+flat*y*length-normal*0.0013*x*x)
		ns.append((normal+side*x*0.23).normalized())
		if j>0:
			idx.append_array(PackedInt32Array([0,j+1,j]))
	var patch := _mesh(parent,key,v,ns,idx,Color("#bf9a86"))
	var mat := patch.material_override as StandardMaterial3D
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=0.68

static func _arm(upper: Node3D,s:float,tag: String,accent: Color) -> Array:
	var shoulder := _joint(upper,"Shoulder"+tag,Vector3(s*0.269,1.971,-0.002))
	_skin_limb(shoulder,"UpperArm",[Vector4(-0.411,0.052,0.057,0.0),Vector4(-0.391,0.063,0.063,-0.004),Vector4(-0.347,0.070,0.072,0.0),Vector4(-0.250,0.075,0.080,0.002),Vector4(-0.217,0.067,0.068,0.003),Vector4(-0.197,0.022,0.024,0.003),Vector4(-0.195,0.001,0.001,0.003)])
	var sleeve := [Vector4(-0.299,0.097,0.112,0.0),Vector4(-0.302,0.117,0.141,0.0),Vector4(-0.292,0.120,0.141,0),
		Vector4(-0.261,0.120,0.140,0),Vector4(-0.203,0.119,0.129,0.002),Vector4(-0.153,0.115,0.123,0.001),Vector4(-0.084,0.117,0.123,0.0),
		Vector4(-0.021,0.116,0.127,0.0),Vector4(0.018,0.104,0.110,-0.002),Vector4(0.034,0.084,0.086,-0.002),Vector4(0.040,0.059,0.060,-0.005),Vector4(0.045,0.021,0.021,-0.007)]
	var sleeve_mesh := _loft(shoulder,"DropShoulderSleeve",sleeve,SHIRT,"sleeve",s,44)
	sleeve_mesh.material_override = _skinned_cloth(SHIRT,-0.12,0.026,false,2)
	sleeve_mesh.material_override.set_shader_parameter("sleeve_side",s)
	_ring_line(shoulder,"TurnedSleeveHem",Vector4(-0.285,0.122,0.142,0),"sleeve",s,0.0025,HEM)
	var elbow := _joint(shoulder,"Elbow"+tag,Vector3(0,-0.390,0.0))
	var forearm := _skin_limb(elbow,"Forearm",[Vector4(-0.363,0.001,0.001,0.001),Vector4(-0.357,0.025,0.025,0.002),Vector4(-0.346,0.038,0.039,0.002),Vector4(-0.335,0.044,0.041,0.003),Vector4(-0.288,0.047,0.045,0.003),Vector4(-0.219,0.054,0.051,0.001),Vector4(-0.152,0.069,0.063,0.004),Vector4(-0.096,0.074,0.067,0.006),Vector4(-0.042,0.067,0.062,0.001),Vector4(0.004,0.062,0.063,-0.003),Vector4(0.031,0.049,0.051,-0.003)])
	var wrist := _joint(elbow,"Wrist"+tag,Vector3(0,-0.34,0))
	var fore_skin := _skin().duplicate() as ShaderMaterial
	fore_skin.set_shader_parameter("articulate",true)
	forearm.material_override = fore_skin
	forearm.set_script(preload("res://character/forearm_skin.gd"))
	forearm.set("wrist",wrist)
	_hand(wrist,s)
	return [shoulder,elbow,wrist,_tool(wrist,s,accent),sleeve_mesh.material_override]

static func make_hero(accent: Color = Color("#36d9bd")) -> Node3D:
	var model := Node3D.new()
	model.name = "PumpKeeper"
	var rig := _joint(model,"Rig")
	var chest_pivot := _joint(rig,"TorsoPivot",Vector3(0,1.33,0))
	var trunk := _joint(chest_pivot,"UpperBody",Vector3(0,-1.33,0))
	var cloth_pose := _shirt(trunk)
	var neckline := [Vector4(2.065,0.133,0.108,-0.012),Vector4(2.077,0.116,0.095,-0.008),Vector4(2.086,0.104,0.087,-0.009),Vector4(2.100,0.092,0.076,-0.015),Vector4(2.109,0.083,0.070,-0.019),Vector4(2.119,0.078,0.066,-0.023),Vector4(2.140,0.074,0.059,-0.029),Vector4(2.158,0.069,0.055,-0.032),Vector4(2.181,0.063,0.052,-0.034),Vector4(2.209,0.055,0.046,-0.038),Vector4(2.236,0.032,0.029,-0.043)]
	_loft(trunk,"AnatomicalNeck",neckline,SKIN,"neck",1.0,60)
	var socket := _joint(trunk,"HeadSocket",Vector3(0,2.137,0.006))
	socket.scale = Vector3.ONE*1.074
	socket.add_child(Head.make_head())
	var seat := [Vector4(1.048,0.185,0.102,-0.005),Vector4(1.077,0.247,0.155,-0.009),Vector4(1.115,0.276,0.174,-0.011),Vector4(1.154,0.286,0.174,-0.012),Vector4(1.241,0.293,0.171,-0.013),Vector4(1.320,0.279,0.153,-0.007),Vector4(1.346,0.266,0.145,-0.005)]
	var waistband := _loft(rig,"CrotchAndSeat",seat,TROUSER,"",1.0,46)
	waistband.material_override = _skinned_cloth(TROUSER,0.0,0.1,true)
	var arms := [_arm(trunk,-1.0,"L",accent),_arm(trunk,1.0,"R",accent)]
	var legs := [_leg(rig,-1.0,"L"),_leg(rig,1.0,"R")]
	model.set_meta("rig",rig)
	model.set_meta("trunk",chest_pivot)
	model.set_meta("garment",cloth_pose)
	model.set_meta("upper",trunk)
	model.set_meta("head_socket",socket)
	model.set_meta("arms",arms)
	model.set_meta("legs",legs)
	var trails := Trails.new()
	trails.bind(model,accent)
	model.set_meta("trails",trails)
	animate_hero(model,0.0,0.0,0.0,1,false)
	return model

static func set_accent(model: Node3D,accent: Color) -> void:
	(model.get_meta("trails") as Trails).tint = accent
	var arms: Array = model.get_meta("arms")
	for arm in arms:
		for mesh in arm[3]:
			(mesh as MeshInstance3D).material_override = _mat(accent)

static func animate_hero(model: Node3D,phase: float,move: float,attack: float,stage: int,heavy: bool) -> void:
	Choreography.animate(model,phase,move,attack,stage,heavy)
	# The shoulder seam is sewn to the torso while the sleeve follows the upper arm.
	for arm in model.get_meta("arms"):
		var shoulder: Node3D = arm[0]
		var pin := shoulder.transform.affine_inverse()*Transform3D(Basis.IDENTITY,shoulder.position)
		(arm[4] as ShaderMaterial).set_shader_parameter("joint_correction",pin)
	(model.get_meta("trails") as Trails).draw_motion(phase,attack,stage,heavy)
