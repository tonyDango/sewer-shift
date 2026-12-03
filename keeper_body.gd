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
const SHIRT = Color("#dedfdf")
const HEM = Color("#cfd0cd")
const TROUSER = Color("#a39b88")
const STITCH = Color("#918974")
const SOLE = Color("#363a3c")
static var mats: Dictionary = {}
static var trainer_colors: Dictionary = {}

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
			dx += 0.014*smoothstep(1.18,1.55,y) + 0.004*hip_clearance
			dz += 0.012+hip_clearance*(0.015+0.019*maxf(-sz,0.0))
			var folds := sin(9.0*a+1.48*y)+0.50*sin(15*a-4.1*y+0.5)
			dx += (0.0018+low*0.0035)*folds
			dx *= 0.94
			dz += (0.0020+low*0.0045)*folds
			y += (sin(a*3.0+0.9)*0.0045+0.003*cx)*low
			y += 0.048*(1.0-smoothstep(1.13,1.45,sec.x))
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
			dz -= back*0.014*(1.0-smoothstep(1.24,1.56,sec.x))
			dz += back*side*0.021*exp(-pow((sec.x-1.235)/0.108,2))
			# Fabric gathers under the arms and over the front hem.
			dz -= 0.010*side*exp(-pow((sec.x-1.81)/0.078,2))
		"neck":
			var top := smoothstep(2.07,2.225,y)
			y -= maxf(sz,0.0)*0.067*(1.0-smoothstep(2.071,2.116,sec.x))
			y += (1.0-sz)*0.021*top
			var ridge := exp(-pow((absf(cx)-(0.30+top*0.46))/0.15,2))
			dz += 0.0043*maxf(sz,0.0)*ridge
			# Sink the upper posterior rings under the occipital skin; the
			# throat and collar still use their original contact profiles.
			var tuck := smoothstep(2.10,2.194,sec.x)*smoothstep(-.06,.75,-sz)
			offset += .014*tuck
			dx -= .007*tuck
			dz -= .004*tuck
		"collar":
			y -= maxf(sz,0.0)*0.069*smoothstep(1.93,2.10,sec.x)
		"sleeve":
			var hem := 1.0-smoothstep(-0.33,-0.05,y)
			var tension := y+0.145+0.08*sz-0.042*cx*s
			dx += 0.0065*exp(-pow(tension/0.048,2))-0.0035*exp(-pow((tension-0.036)/0.025,2))
			dx += hem*0.008*sin(6*a+1.2*s)
			dz += hem*0.008*sin(7*a+0.4)
			y += hem*0.016*s*cx + 0.003*sz
		"thigh","shin":
			var relaxed := smoothstep(0.15,0.52,-y)
			dx += 0.021*relaxed
			dz += 0.012*relaxed
			var under_tee := smoothstep(-0.175,-0.055,y)
			dx -= 0.012*under_tee
			dz -= 0.024*under_tee*maxf(-sz,0.0)
			var knee_fold := y+0.56+0.038*s*cx-0.021*sz
			var ankle_fold := y+1.035+0.041*s*cx+0.024*sz
			var creasing := 0.009*exp(-pow(knee_fold/0.032,2)) - 0.006*exp(-pow((knee_fold-0.038)/0.033,2))
			creasing += 0.013*exp(-pow(ankle_fold/0.026,2)) - 0.009*exp(-pow((ankle_fold-0.030)/0.024,2))
			creasing += 0.007*exp(-pow((ankle_fold+0.068)/0.028,2))
			dx += creasing*(0.65+0.35*absf(cx))
			dz += creasing*(0.65+0.35*absf(sz))
			dz += 0.003*cos(5*a+y*4.3)*relaxed
		"shoe":
			x *= 1.0+0.11*sz
			y += 0.014*smoothstep(0.73,1.0,sz)
	var inward := s*(0.017-0.063*smoothstep(-0.13,0.049,sec.x)) if kind=="sleeve" else 0.0
	if kind in ["thigh","shin"]:
		inward = -s*0.038*smoothstep(-0.39,-0.15,sec.x)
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

static func _trainer_color(color: Color) -> ShaderMaterial:
	if not trainer_colors.has(color):
		trainer_colors[color] = _skinned_cloth(color,-2.0,-1.9,true,3)
	return trainer_colors[color]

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
	_ring_line(p,"TurnedCottonEdge",Vector4(1.116,0.342,0.197,0.003),"shirt",1.0,0.0026,HEM)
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
		var shoulder := []
		var thread := []
		for j in range(sections.size()-1,14,-1):
			var a := -0.32 if s>0.0 else PI+0.32
			shoulder.append(_point(sections[j],a,"shirt",s)+Vector3.UP*0.001)
			thread.append(0.0016)
		_seam_mesh(p,"BackShoulderTopstitch",shoulder,thread,HEM,6)
	_loft(p,"RibbedNeck",[Vector4(2.060,0.157,0.123,-0.006),Vector4(2.065,0.157,0.124,-0.006),Vector4(2.073,0.146,0.120,-0.006),Vector4(2.084,0.125,0.108,-0.006),Vector4(2.091,0.108,0.096,-0.006),Vector4(2.088,0.104,0.094,-0.006)],Color("#969f9b"),"collar",1.0,60)
	_ring_line(p,"CrewNeckStitch",Vector4(2.068,0.153,0.125,-0.006),"collar",1.0,0.0022,Color("#a5b0a7"))
	var cotton := _skinned_cloth(SHIRT,1.20,1.79,false,1)
	var trim := _skinned_cloth(HEM,1.20,1.79)
	for child in p.get_children():
		if child.name == &"CottonTee":
			child.material_override = cotton
		elif child is MeshInstance3D:
			child.material_override = trim
	return [cotton,trim]

# Panels follow the same cross-sections as the garment underneath. Each row
# gives height, left and right azimuth, and the thickness of the folded fabric.
static func _section_at(sections: Array, y: float) -> Vector4:
	for i in range(1,sections.size()):
		var low: Vector4 = sections[i-1]
		var high: Vector4 = sections[i]
		if y <= high.x:
			return low.lerp(high,clampf((y-low.x)/maxf(0.0001,high.x-low.x),0.0,1.0))
	return sections[-1]

static func _tailored_panel(parent: Node3D, key: String, sections: Array, rows: Array, s: float, kind: String, dye: Color, piping: float) -> MeshInstance3D:
	const WIDTH := 13
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var indices := PackedInt32Array()
	for j in rows.size():
		var row: Vector4 = rows[j]
		var section := _section_at(sections,row.x)
		for i in WIDTH:
			var t := float(i)/(WIDTH-1)
			var a := lerpf(row.y,row.z,t)
			var angle := a if s>0.0 else PI-a
			var normal := Vector3(cos(angle),0,sin(angle))
			var body := _point(section,angle,kind,s)
			verts.append(body+normal*row.w)
			norms.append(normal)
			if j+1<rows.size() and i+1<WIDTH:
				var v := j*WIDTH+i
				if s>0.0: indices.append_array(PackedInt32Array([v,v+1,v+WIDTH,v+1,v+WIDTH+1,v+WIDTH]))
				else: indices.append_array(PackedInt32Array([v,v+WIDTH,v+1,v+1,v+WIDTH,v+WIDTH+1]))
	var perimeter := []
	for i in WIDTH: perimeter.append(i)
	for j in range(1,rows.size()): perimeter.append(j*WIDTH+WIDTH-1)
	for i in range(WIDTH-2,-1,-1): perimeter.append((rows.size()-1)*WIDTH+i)
	for j in range(rows.size()-2,0,-1): perimeter.append(j*WIDTH)
	var seam := []
	var widths := []
	var first_inner := verts.size()
	for index: int in perimeter:
		var row: Vector4 = rows[index/WIDTH]
		verts.append(verts[index]-norms[index]*(row.w-0.0006))
		norms.append(norms[index])
		seam.append(verts[index])
		widths.append(piping)
	for i in perimeter.size():
		var j := (i+1)%perimeter.size()
		var q: int = perimeter[i]
		var r: int = perimeter[j]
		if s>0.0: indices.append_array(PackedInt32Array([r,q,first_inner+i,r,first_inner+i,first_inner+j]))
		else: indices.append_array(PackedInt32Array([r,first_inner+i,q,r,first_inner+j,first_inner+i]))
	var panel := _mesh(parent,key,verts,norms,indices,dye)
	if kind=="shin":
		panel.material_override = _skinned_cloth(dye,-2.0,-1.9,true)
	if piping>0:
		seam.append(seam[0])
		widths.append(piping)
		var line := _seam_mesh(parent,key+"Topstitch",seam,widths,dye.darkened(0.12),6)
		if kind=="shin": line.material_override = _skinned_cloth(dye.darkened(0.10),-2.0,-1.9,true)
	return panel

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
	var knee := _joint(hip,"Knee"+tag,Vector3(0,-0.562,0.011))
	var lower := [Vector4(-0.558,0.079,0.091,-0.008),Vector4(-0.551,0.091,0.104,-0.008),
		Vector4(-0.537,0.096,0.103,-0.004),Vector4(-0.519,0.094,0.098,-0.004),Vector4(-0.494,0.082,0.095,-0.012),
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
	# Broad posterior patch with clipped corners, plus a deeper side gusset
	# and a hanging flap. The rear pocket remains visible below the tee.
	_tailored_panel(hip,"BackPatch",complete,[Vector4(-.289,-2.12,-1.16,.0028),Vector4(-.264,-2.29,-.99,.0039),
		Vector4(-.19,-2.31,-.98,.0039),Vector4(-.115,-2.30,-.98,.0032),Vector4(-.076,-2.25,-.99,.0041)],s,"shin",TROUSER.lightened(.014),.0017)
	_tailored_panel(hip,"CargoBellows",complete,[Vector4(-.484,-.62,.94,.004),Vector4(-.461,-.80,1.12,.006),
		Vector4(-.402,-.80,1.14,.012),Vector4(-.308,-.78,1.15,.015),Vector4(-.252,-.76,1.11,.008)],s,"shin",TROUSER.lightened(.025),.0017)
	_tailored_panel(hip,"FoldoverFlap",complete,[Vector4(-.301,-.60,.94,.019),Vector4(-.288,-.82,1.12,.022),
		Vector4(-.251,-.83,1.14,.015),Vector4(-.224,-.78,1.14,.008)],s,"shin",TROUSER.lightened(.05),.0017)
	# The cuff moves with the shin. Use the actual hem profile after deformation.
	var cuff_points := []
	var cuff_width := []
	for i in 49:
		var q := _point(_section_at(complete,-1.102),TAU*i/48.0,"shin",s)
		cuff_points.append(q-knee.position)
		cuff_width.append(.0015)
	var cuff := _seam_mesh(knee,"TrouserTurnup",cuff_points,cuff_width,STITCH,6)
	cuff.material_override = _skinned_cloth(TROUSER.darkened(.065),-2.0,-1.9,true)
	var ankle := _joint(knee,"Ankle"+tag,Vector3(0,-0.571,-0.002))
	var sole := [Vector4(-0.105,0.086,0.174,0.067),Vector4(-0.099,0.097,0.197,0.072),Vector4(-0.092,0.103,0.203,0.073)]
	_loft(ankle,"RubberOutsole",sole,SOLE,"shoe",s)
	var midsole := [Vector4(-.094,.102,.202,.073),Vector4(-.087,.106,.204,.072),Vector4(-.069,.106,.203,.071),Vector4(-.050,.103,.198,.069)]
	_loft(ankle,"FoamMidsole",midsole,Color("#d6d5c9"),"shoe",s)
	var vamp := [Vector4(-0.053,0.104,0.198,0.069),Vector4(-0.040,0.103,0.192,0.065),Vector4(-0.023,0.102,0.181,0.061),Vector4(-0.003,0.098,0.158,0.043),Vector4(0.035,0.085,0.129,0.018),Vector4(0.058,0.077,0.104,0.005),Vector4(0.070,0.057,0.082,0.002)]
	var upper_shoe := _loft(ankle,"MeshRunnerUpper",vamp,Color("#929798"),"shoe",s)
	_tailored_panel(ankle,"SuedeToeGuard",vamp,[Vector4(-.052,.42,2.72,.002),Vector4(-.034,.44,2.70,.003),
		Vector4(-.019,.74,2.40,.003),Vector4(-.013,1.08,2.06,.002)],s,"shoe",Color("#afb0a9"),.0011)
	_tailored_panel(ankle,"RearSuedeCounter",vamp,[Vector4(-.052,-2.96,-.17,.003),Vector4(-.016,-2.86,-.28,.0035),
		Vector4(.014,-2.52,-.61,.004),Vector4(.038,-2.20,-.94,.003)],s,"shoe",Color("#b2b3ae"),.0011)
	_tailored_panel(ankle,"HeelStabilizer",midsole,[Vector4(-.084,-2.98,-.18,.0015),Vector4(-.078,-3.03,-.12,.003),
		Vector4(-.064,-2.95,-.20,.0036),Vector4(-.061,-2.78,-.35,.002)],s,"shoe",Color("#737a79"),0.0)
	_tailored_panel(ankle,"QuarterOverlay",vamp,[Vector4(-.047,-.52,-.13,.003),Vector4(-.026,-.49,.13,.0035),
		Vector4(.003,-.34,.36,.0035),Vector4(.027,-.15,.50,.0035),Vector4(.037,.03,.44,.002)],s,"shoe",Color("#c3c4bf"),.0011)
	_shoe_details(ankle,upper_shoe,s)
	for part in ankle.get_children():
		if part is MeshInstance3D and part.material_override is StandardMaterial3D:
			part.material_override = _trainer_color(part.material_override.albedo_color)
	return [hip,knee,ankle,trouser_skin]

static func _upper_point(shell: TriangleMesh, x: float, z: float) -> Vector3:
	var hit := shell.intersect_segment(Vector3(x,0.19,z),Vector3(x,-0.080,z))
	if not hit.is_empty():
		return Vector3(hit.position)+Vector3.UP*0.0024
	return Vector3(x,0.002,z)

static func _shoe_details(ankle: Node3D, shoe: MeshInstance3D, s: float) -> void:
	var shell := shoe.mesh.generate_triangle_mesh()
	var trim := Color("#797e7e")
	for i in 5:
		var z := 0.071+i*0.019
		for sign_x: float in [-1.0,1.0]:
			var a := _upper_point(shell,sign_x*0.047,z)
			var b := _upper_point(shell,0,z+0.0085)+Vector3.UP*(0.0033 if sign_x>0 else 0.0055)
			var c := _upper_point(shell,-sign_x*0.047,z+0.0165)
			_seam_mesh(ankle,"CrossLace",[a,b,c],[0.0028,0.0031,0.0026],Color("#eeeee5"),8)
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
	var sleeve := [Vector4(-0.350,0.108,0.127,0.0),Vector4(-0.354,0.132,0.145,0.0),Vector4(-0.339,0.134,0.146,0),
		Vector4(-0.284,0.130,0.145,0),Vector4(-0.205,0.123,0.139,0.002),Vector4(-0.153,0.119,0.134,0.001),Vector4(-0.084,0.118,0.133,0.0),
		Vector4(-0.021,0.112,0.128,0.0),Vector4(0.014,0.100,0.114,-0.002),Vector4(0.034,0.084,0.086,-0.002),Vector4(0.040,0.059,0.060,-0.005),Vector4(0.045,0.021,0.021,-0.007)]
	var sleeve_mesh := _loft(shoulder,"DropShoulderSleeve",sleeve,SHIRT,"sleeve",s,44)
	sleeve_mesh.material_override = _skinned_cloth(SHIRT,-0.12,0.026,false,2)
	sleeve_mesh.material_override.set_shader_parameter("sleeve_side",s)
	_ring_line(shoulder,"TurnedSleeveHem",Vector4(-0.329,0.134,0.146,0),"sleeve",s,0.0017,HEM)
	_ring_line(shoulder,"DropShoulderSeam",Vector4(-0.084,0.118,0.133,0),"sleeve",s,0.0016,HEM)
	for seam in [shoulder.get_node("TurnedSleeveHem"),shoulder.get_node("DropShoulderSeam")]:
		seam.material_override = sleeve_mesh.material_override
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
	var neck := _loft(trunk,"AnatomicalNeck",neckline,SKIN,"neck",1.0,60)
	var neck_skin := _skin().duplicate() as ShaderMaterial
	neck_skin.set_shader_parameter("nape",true)
	neck.material_override = neck_skin
	var socket := _joint(trunk,"HeadSocket",Vector3(0,2.137,0.006))
	socket.scale = Vector3.ONE*1.074
	socket.add_child(Head.make_head())
	var seat := [Vector4(1.098,0.015,0.031,0.001),Vector4(1.108,0.071,0.052,0.001),
		Vector4(1.124,0.151,0.076,-0.001),Vector4(1.145,0.205,0.093,-0.002),Vector4(1.170,0.252,0.112,-0.006),
		Vector4(1.209,0.277,0.143,-0.008),Vector4(1.263,0.282,0.155,-0.009),Vector4(1.32,0.274,0.147,-0.007),Vector4(1.346,0.266,0.145,-0.005)]
	var waistband := _loft(rig,"TrouserGusset",seat,TROUSER,"",1.0,56)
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

static func _relaxed_hand(wrist: Node3D,s: float) -> Node3D:
	var hand := _joint(wrist,"RelaxedHand")
	_skin_limb(hand,"LoosePalm",[Vector4(-.112,.014,.033,.003),Vector4(-.103,.021,.044,.002),
		Vector4(-.077,.028,.055,.003),Vector4(-.048,.032,.053,.002),Vector4(-.021,.036,.045,0),
		Vector4(.003,.040,.040,0),Vector4(.018,.030,.033,0),Vector4(.029,.001,.001,0)])
	for i in 4:
		var z: float = [-.036,-.012,.014,.038][i]
		var length: float = [.069,.083,.088,.078][i]
		var width: float = [.0095,.0107,.011,.0105][i]
		var pts := [Vector3(.005*s,-.090,z),Vector3(.007*s,-.104,z),Vector3(.006*s,-.103-length*.44,z*1.06),
			Vector3(-.001*s,-.103-length*.74,z*1.10),Vector3(-.010*s,-.101-length*.94,z*1.10),Vector3(-.017*s,-.101-length,z*1.09)]
		_digit(hand,"RestDigit"+str(i),pts,[.87,1.04,.97,1.02,.89,.55],width)
		var tip: Vector3 = pts[-1]
		var nail_dir := (tip-Vector3(pts[-3])).normalized()
		var outer := Vector3(s,-.20,0).normalized()
		_nail(hand,"RestNail"+str(i),tip-nail_dir*.007+outer*width*.72,nail_dir,outer,width*.65,width*.85)
	var thumb := [Vector3(.002*s,-.035,.032),Vector3(.004*s,-.051,.051),Vector3(.003*s,-.070,.063),
		Vector3(-.001*s,-.085,.071),Vector3(-.013*s,-.104,.073),Vector3(-.019*s,-.112,.070)]
	_digit(hand,"RestThumb",thumb,[1.0,1.16,1.06,1.01,.88,.51],.014)
	return hand

static func _inspection_hands(model: Node3D, relaxed: bool) -> void:
	if model.get_meta("inspection_hands",false) == relaxed: return
	model.set_meta("inspection_hands",relaxed)
	for i in 2:
		var wrist: Node3D = model.get_meta("arms")[i][2]
		var hand := wrist.get_node_or_null("RelaxedHand") as Node3D
		if hand == null:
			hand = _relaxed_hand(wrist,float(i*2-1))
		for part in wrist.get_children():
			if part is MeshInstance3D: part.visible = not relaxed
		hand.visible = relaxed

static func inspect_pose(model: Node3D, phase: float) -> void:
	var breath := sin(phase*1.55)
	var rig: Node3D = model.get_meta("rig")
	var chest: Node3D = model.get_meta("trunk")
	rig.position = Vector3(0,0.002*breath,0)
	rig.rotation = Vector3.ZERO
	chest.rotation = Vector3(0.006+0.003*breath,0.0,-0.004)
	var head: Node3D = model.get_meta("head_socket")
	head.rotation = Vector3(-0.005+0.003*breath,0.0,0.004)
	var upper: Node3D = model.get_meta("upper")
	var keep_hem := (chest.transform*upper.transform).affine_inverse()
	for cloth: ShaderMaterial in model.get_meta("garment"):
		cloth.set_shader_parameter("joint_correction",keep_hem)
	_inspection_hands(model,true)
	for i in 2:
		var s := float(i*2-1)
		var arm: Array = model.get_meta("arms")[i]
		var shoulder: Node3D = arm[0]
		shoulder.rotation = Vector3(.03+breath*.004,.025*s,.205*s)
		arm[1].rotation = Vector3(-.11,0.0,-.17*s)
		arm[2].rotation = Vector3(.025,-.13*s,-.025*s)
		var pin := shoulder.transform.affine_inverse()*Transform3D(Basis.IDENTITY,shoulder.position)
		arm[4].set_shader_parameter("joint_correction",pin)
		var leg: Array = model.get_meta("legs")[i]
		leg[0].rotation = Vector3(.021+s*.008,.055*s,.009*s)
		leg[1].rotation = Vector3(-.030,0.0,0.0)
		leg[2].rotation = Vector3(.012,0.015*s,0.0)
		var knee: Node3D = leg[1]
		var following := knee.transform*Transform3D(Basis.IDENTITY,-knee.position)
		leg[3].set_shader_parameter("joint_correction",following)

static func animate_hero(model: Node3D,phase: float,move: float,attack: float,stage: int,heavy: bool) -> void:
	_inspection_hands(model,false)
	Choreography.animate(model,phase,move,attack,stage,heavy)
	# The shoulder seam is sewn to the torso while the sleeve follows the upper arm.
	for arm in model.get_meta("arms"):
		var shoulder: Node3D = arm[0]
		var pin := shoulder.transform.affine_inverse()*Transform3D(Basis.IDENTITY,shoulder.position)
		(arm[4] as ShaderMaterial).set_shader_parameter("joint_correction",pin)
	(model.get_meta("trails") as Trails).draw_motion(phase,attack,stage,heavy)
