extends RefCounted

# Cloth, skin and hardware are separate tailored meshes. Y is up; the face points toward +Z.
const COTTON_MAP = preload("res://character/cotton_fabric.png")
const TWILL_MAP = preload("res://character/twill_fabric.png")
const Head = preload("res://portrait_head.gd")
const SKIN = Color("#be8f74")
const SHIRT = Color("#bbc0bd")
const HEM = Color("#b2b8b2")
const TROUSER = Color("#8b8062")
const STITCH = Color("#746a50")
const SOLE = Color("#494b48")
static var mats: Dictionary = {}

static var skin_shader: ShaderMaterial

static func _skin() -> ShaderMaterial:
	if skin_shader == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded;
uniform vec4 dermis : source_color = vec4(0.69,0.50,0.41,1.0);
varying vec3 world_normal;
varying float submental;
void vertex(){
 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 submental=smoothstep(2.10,2.17,VERTEX.y);
}
void fragment(){
 vec3 n=normalize(world_normal);
 float key=dot(n,normalize(vec3(-0.4,0.62,0.70)))*0.17;
 float cheek_fill=0.88+key+0.05*n.y;
 ALBEDO=dermis.rgb*cheek_fill*(1.0-0.10*submental);
}
"""
		skin_shader = ShaderMaterial.new()
		skin_shader.shader = shader
		skin_shader.set_shader_parameter("dermis",Color("#b5856d"))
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

static func _mesh(p: Node3D,key: String,v: PackedVector3Array,n: PackedVector3Array,idx: PackedInt32Array,c: Color) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = idx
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
			if j < pts.size()-1:
				var h := j*sides+i
				var k := j*sides+(i+1)%sides
				idx.append_array(PackedInt32Array([h,k,h+sides,k,k+sides,h+sides]))
	return _mesh(p,key,v,ns,idx,c)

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
			var folds := sin(9.0*a+1.48*y)+0.50*sin(15*a-4.1*y+0.5)
			dx += (0.004+low*0.008)*folds
			dz += (0.005+low*0.012)*folds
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
			dx += hem*0.008*sin(6*a+1.2*s)
			dz += hem*0.008*sin(7*a+0.4)
			y += hem*0.014*s*cx + 0.003*sz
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
	return Vector3(x*maxf(dx,0.0001),y,z*maxf(dz,0.0001)+offset)

static func _loft(p: Node3D,key: String,sections: Array,c: Color,kind := "",side := 1.0,count := 40) -> MeshInstance3D:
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

static func _skin_limb(p: Node3D,key: String,sections: Array) -> void:
	_loft(p,key,sections,SKIN,"",1.0,26)

static var cloth_shader: Shader

static func _skinned_cloth(tint: Color, lower: float, upper: float, twill := false) -> ShaderMaterial:
	if cloth_shader == null:
		cloth_shader = Shader.new()
		cloth_shader.code = """
shader_type spatial;
uniform vec4 dye : source_color = vec4(1.0);
uniform sampler2D photo_fabric : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec2 density = vec2(1.50,2.30);
uniform vec2 blend_zone = vec2(1.1,1.75);
uniform mat4 joint_correction;
varying vec3 rest_point;
varying vec3 rest_normal;
void vertex(){
 rest_point=VERTEX;
 rest_normal=NORMAL;
 float w=1.0-smoothstep(blend_zone.x,blend_zone.y,VERTEX.y);
 VERTEX=mix(VERTEX,(joint_correction*vec4(VERTEX,1.0)).xyz,w);
 NORMAL=normalize(mix(NORMAL,mat3(joint_correction)*NORMAL,w));
}
void fragment(){
 vec3 w=pow(abs(normalize(rest_normal)),vec3(3.5));
 w/=max(dot(w,vec3(1.0)),0.0001);
 vec3 bx=texture(photo_fabric,vec2(rest_point.z,-rest_point.y)*density).rgb;
 vec3 by=texture(photo_fabric,vec2(rest_point.x,rest_point.z)*density).rgb;
 vec3 bz=texture(photo_fabric,vec2(rest_point.x,-rest_point.y)*density).rgb;
 vec3 detail=bx*w.x+by*w.y+bz*w.z-vec3(0.5);
 ALBEDO=dye.rgb*(1.0+0.25*detail.r+0.085*detail.g);
 ROUGHNESS=clamp(0.90+0.08*detail.g,0.80,0.99);
 SPECULAR=0.11;
 // Derivatives of photo relief in view space rotate the normal along the posed surface.
 float height=0.00155*detail.b+0.00012*detail.g;
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 t=cross(dy,NORMAL),b=cross(NORMAL,dx);
 float det=dot(dx,t);
 vec3 surface_gradient=(dFdx(height)*t+dFdy(height)*b)*sign(det)/max(abs(det),0.00000001);
 NORMAL=normalize(NORMAL-surface_gradient);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = cloth_shader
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
	var logo := Label3D.new()
	logo.name = "ChestEmbroidery"
	logo.text = "WADE"
	logo.font_size = 88
	logo.pixel_size = 0.00055
	logo.outline_size = 0
	logo.shaded = true
	logo.modulate = Color("#ccd095")
	logo.double_sided = false
	logo.position = Vector3(0.136,1.847,0.188)
	logo.rotation.y = 0.20
	p.add_child(logo)
	var cotton := _skinned_cloth(SHIRT,1.20,1.79)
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
	_loft(ankle,"SlateCanvasShoe",vamp,Color("#59615e"),"shoe",s)
	for j in 4:
		var z := 0.076+j*0.021
		var y := 0.044-j*0.009
		_seam_mesh(ankle,"CottonLace",[Vector3(-0.044,y,z),Vector3(0.0,y+0.01,z+0.007),Vector3(0.044,y,z+0.014)],[0.0037,0.0037,0.0037],Color("#b4b6a8"),6)
	return [hip,knee,ankle,trouser_skin]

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

static func _arm(upper: Node3D,s:float,tag: String,accent: Color) -> Array:
	var shoulder := _joint(upper,"Shoulder"+tag,Vector3(s*0.269,1.971,-0.002))
	_skin_limb(shoulder,"UpperArm",[Vector4(-0.411,0.052,0.057,0.0),Vector4(-0.391,0.063,0.063,-0.004),Vector4(-0.347,0.070,0.072,0.0),Vector4(-0.249,0.077,0.085,0.002),Vector4(-0.138,0.080,0.090,0.006),Vector4(-0.028,0.084,0.090,0),Vector4(0.045,0.048,0.050,0)])
	var sleeve := [Vector4(-0.299,0.097,0.112,0.0),Vector4(-0.302,0.117,0.141,0.0),Vector4(-0.292,0.120,0.141,0),
		Vector4(-0.261,0.120,0.140,0),Vector4(-0.203,0.119,0.129,0.002),Vector4(-0.153,0.115,0.123,0.001),Vector4(-0.084,0.117,0.123,0.0),
		Vector4(-0.021,0.116,0.127,0.0),Vector4(0.018,0.104,0.110,-0.002),Vector4(0.034,0.084,0.086,-0.002),Vector4(0.040,0.059,0.060,-0.005),Vector4(0.045,0.021,0.021,-0.007)]
	var sleeve_mesh := _loft(shoulder,"DropShoulderSleeve",sleeve,SHIRT,"sleeve",s,44)
	sleeve_mesh.material_override = _skinned_cloth(SHIRT,-1.1,-1.0)
	_ring_line(shoulder,"TurnedSleeveHem",Vector4(-0.285,0.122,0.142,0),"sleeve",s,0.0025,HEM)
	var elbow := _joint(shoulder,"Elbow"+tag,Vector3(0,-0.390,0.0))
	_skin_limb(elbow,"Forearm",[Vector4(-0.364,0.039,0.041,0.002),Vector4(-0.335,0.044,0.041,0.003),Vector4(-0.288,0.047,0.045,0.003),Vector4(-0.219,0.054,0.051,0.001),Vector4(-0.152,0.069,0.063,0.004),Vector4(-0.096,0.074,0.067,0.006),Vector4(-0.042,0.067,0.062,0.001),Vector4(0.004,0.062,0.063,-0.003),Vector4(0.031,0.049,0.051,-0.003)])
	var wrist := _joint(elbow,"Wrist"+tag,Vector3(0,-0.34,0))
	_skin_limb(wrist,"Palm",[Vector4(-0.118,0.036,0.040,0.028),Vector4(-0.107,0.051,0.051,0.022),Vector4(-0.080,0.060,0.054,0.018),Vector4(-0.051,0.054,0.046,0.011),Vector4(-0.018,0.043,0.042,0.005),Vector4(0.018,0.042,0.042,0.0)])
	for i in 4:
		var z := -0.012+i*0.026
		var a := Vector3(s*(0.046+0.002*sin(i)), -0.074-0.004*i,z)
		var b := Vector3(s*0.047,-0.109,z+0.011)
		var d := Vector3(s*0.021,-0.131,z+0.017)
		var e := Vector3(-s*0.007,-0.126,z+0.020)
		var f := Vector3(-s*0.017,-0.115,z+0.021)
		var rr := 0.0129 if i>0 else 0.011
		_seam_mesh(wrist,"CurledFinger"+str(i),[a,b,d,e,f],[rr*0.84,rr,rr*0.90,rr*0.78,0.002],SKIN,11)
	_seam_mesh(wrist,"OpposedThumb",[Vector3(-s*0.035,-0.036,0.030),Vector3(-s*0.064,-0.062,0.048),Vector3(-s*0.061,-0.083,0.071),Vector3(-s*0.039,-0.103,0.080),Vector3(-s*0.020,-0.107,0.082)],[0.021,0.022,0.019,0.015,0.003],SKIN,12)
	return [shoulder,elbow,wrist,_tool(wrist,s,accent)]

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
	animate_hero(model,0.0,0.0,0.0,1,false)
	return model

static func set_accent(model: Node3D,accent: Color) -> void:
	var arms: Array = model.get_meta("arms")
	for arm in arms:
		for mesh in arm[3]:
			(mesh as MeshInstance3D).material_override = _mat(accent)

static func animate_hero(model: Node3D,phase: float,move: float,attack: float,stage: int,heavy: bool) -> void:
	var rig := model.get_meta("rig") as Node3D
	var chest := model.get_meta("trunk") as Node3D
	var head := model.get_meta("head_socket") as Node3D
	var arms: Array = model.get_meta("arms")
	var legs: Array = model.get_meta("legs")
	var step := sin(phase*8.35)*move
	var breath := sin(phase*2.4)
	var a := clampf(attack,0.0,1.0)
	var prep := smoothstep(0.0,0.20,a)*(1.0-smoothstep(0.25,0.56,a))
	var hit := smoothstep(0.20,0.53,a)*(1.0-smoothstep(0.66,1.0,a))
	var side := -1.0 if stage%2==0 else 1.0
	var power := 1.36 if heavy else 1.0
	var twist := (hit*0.59-prep*0.46)*side*power
	rig.position = Vector3(step*0.013,0.012*absf(step)-prep*(0.074 if heavy else 0.027),0)
	chest.rotation = Vector3(0.025+move*0.065-prep*0.095+hit*0.15,step*0.064+twist,step*0.022+side*(prep-hit)*0.065)
	var upper_body := model.get_meta("upper") as Node3D
	var hem_transform := (chest.transform*upper_body.transform).affine_inverse()
	for mat in model.get_meta("garment"):
		mat.set_shader_parameter("joint_correction",hem_transform)
	head.rotation = Vector3(-chest.rotation.x*0.67+breath*0.007,-chest.rotation.y*0.66,-chest.rotation.z*0.52)
	for j in 2:
		var s := -1.0 if j==0 else 1.0
		var stride := s*step
		var pushing := float(s==side)
		var upper_leg := legs[j][0] as Node3D
		var knee := legs[j][1] as Node3D
		var foot := legs[j][2] as Node3D
		upper_leg.rotation = Vector3(-0.07-stride*0.53-prep*0.16-hit*pushing*0.17,s*0.032+twist*0.08,s*(0.026+prep*0.05))
		knee.rotation.x = 0.085+maxf(0.0,stride)*0.51+maxf(0.0,-stride)*0.18+prep*0.35
		var following := knee.transform*Transform3D(Basis.IDENTITY,-knee.position)
		(legs[j][3] as ShaderMaterial).set_shader_parameter("joint_correction",following)
		foot.rotation.x = -0.015-upper_leg.rotation.x*0.30-knee.rotation.x*0.40
		var shoulder := arms[j][0] as Node3D
		var elbow := arms[j][1] as Node3D
		var wrist := arms[j][2] as Node3D
		var active := 1.0 if s==side or stage==4 or heavy else 0.18
		var wind := active*prep
		var strike := active*hit
		var upper := Vector3(-0.14+stride*0.28+breath*0.010, -s*0.036, s*0.204)
		var bend := -0.72 if s<0.0 else -0.95
		var roll := 0.0
		match stage:
			1:
				upper += Vector3(-wind*0.27-strike*0.96,s*(wind*0.56-strike*0.83),s*(wind*0.66+strike*0.10))
				bend += -wind*0.51+strike*0.56
				roll = s*(wind*0.27-strike*0.37)
			2:
				upper += Vector3(-wind*0.76-strike*0.78,s*(-wind*0.66+strike*0.66),s*(-wind*0.24+strike*0.95))
				bend += -wind*0.43+strike*0.43
				roll = s*(-wind*0.31+strike*0.38)
			3:
				upper += Vector3(-wind*1.80-strike*0.82,s*(wind*0.27-strike*0.25),s*(wind*0.36+strike*0.06))
				bend += -wind*0.54+strike*0.71
				roll = s*wind*0.30
			_:
				upper += Vector3(-wind*0.50-strike*1.09,s*(wind*0.43-strike*0.70),s*(wind*0.97-strike*0.12))
				bend += -wind*0.45+strike*0.53
				roll = s*(wind*0.22-strike*0.30)
		if heavy:
			upper.x -= 0.40*wind+0.19*strike
			upper.z += s*0.21*wind
			bend += -0.16*wind+0.13*strike
		shoulder.rotation = upper
		elbow.rotation = Vector3(bend,-s*0.15,0)
		wrist.rotation = Vector3(0.02-strike*0.16,s*0.035,roll)
