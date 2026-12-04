extends RefCounted

# Cloth, skin and hardware are separate tailored meshes. Y is up; the face points toward +Z.
const COTTON_MAP = preload("res://character/cotton_fabric.png")
const CHEST_INK = preload("res://character/keeper_chest_ink.png")
const SKIN_DETAIL = preload("res://character/keeper_skin_detail.png")
const TEE_PANEL = preload("res://character/tee_panel.png")
const SKIN_GRAIN = preload("res://character/skin_grain.png")
const TWILL_MAP = preload("res://character/twill_fabric.png")
const Trails = preload("res://keeper_trails.gd")
const Choreography = preload("res://keeper_motion.gd")
const Head = preload("res://portrait_head.gd")
const HEAD_PIVOT := Vector3(0,2.137,.006)
const HEAD_SCALE := .90216
const NECK_TAPER := .84
const Uniform = preload("res://character/keeper_uniform.glb")
const SKIN = Color("#be8f74")
const SHIRT = Color("#dedfdf")
const HEM = Color("#cfd0cd")
const TROUSER = Color("#9b907f")
const STITCH = Color("#918974")
const SOLE = Color("#363a3c")
static var mats: Dictionary = {}
static var trainer_colors: Dictionary = {}
static var uniform_meshes: Dictionary = {}

static var skin_shader: ShaderMaterial

static func _skin() -> ShaderMaterial:
	if skin_shader == null:
		skin_shader = ShaderMaterial.new()
		skin_shader.shader = preload("res://character/body_skin.gdshader")
		skin_shader.set_shader_parameter("grain",SKIN_GRAIN)
		skin_shader.set_shader_parameter("skin_detail",SKIN_DETAIL)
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
static func _point(sec: Vector4,a: float,kind: String,_side: float) -> Vector3:
	var y := sec.x
	var cx := cos(a)
	var sz := sin(a)
	var x := signf(cx)*pow(absf(cx),0.89)
	var z := signf(sz)*pow(absf(sz),0.94)
	var dx := sec.y
	var dz := sec.z
	var offset := sec.w
	match kind:
		"neck":
			# The lower throat follows the front collar dip. The nuchal plate
			# stays upright behind the ears and sits inside the cranial base.
			y -= maxf(sz,0.0)*.065*(1.0-smoothstep(2.067,2.119,sec.x))
			var tendon := exp(-pow((absf(cx)-lerpf(.30,.80,smoothstep(2.065,2.196,y)))/.16,2))
			dz += .0028*maxf(sz,0.0)*tendon
			var fitted := lerpf(1.0,NECK_TAPER,smoothstep(2.080,2.135,sec.x))
			# The throat stays narrow below the jaw and opens nearer the tee.
			# Keep the low rim beneath the fabric and the mastoid fit above it.
			var throat := smoothstep(2.044,2.061,sec.x)*(1.0-smoothstep(2.121,2.169,sec.x))
			var lower := 1.0-smoothstep(2.079,2.122,sec.x)
			var front := smoothstep(-.82,-.10,sz)
			var waist := smoothstep(2.046,2.105,sec.x)*(1.0-smoothstep(2.185,2.224,sec.x))
			dx *= (1.0-0.085*waist)
			dz *= (1.0-0.055*waist)
			dx *= fitted*(1.0-throat*(.068+.048*lower)*front)
			offset -= .0050*throat*maxf(sz,0.0)
			dz *= fitted
			offset = HEAD_PIVOT.z+(offset-HEAD_PIVOT.z)*fitted
			y = HEAD_PIVOT.y+(y-HEAD_PIVOT.y)*fitted
			# Sagittal profile measured at the hyoid, larynx and sternal notch.
			# The throat recedes below the jaw, then meets the clavicle and tee.
			var throat_front := .016+.034*smoothstep(2.058,2.130,y)
			var clavicle := .100*(1.0-smoothstep(1.956,2.072,y))
			var join := (1.0-smoothstep(2.116,2.133,y))*maxf(0.0,sz)
			offset += (throat_front+clavicle-offset-dz)*join
			var submental := exp(-pow((y-2.125)/.0075,2.0))
			offset += .0138*submental*pow(maxf(0.0,sz),7.0)
			var under_tee := (1.0-smoothstep(2.009,2.042,y))*maxf(0.0,sz)
			offset -= .070*under_tee
			dx *= 1.0-.19*under_tee
		"shoe":
			x *= 1.0+0.11*sz
			y += 0.014*smoothstep(0.73,1.0,sz)
	return Vector3(x*maxf(dx,0.0001),y,z*maxf(dz,0.0001)+offset)

static func _loft(p: Node3D,key: String,sections: Array,c: Color,kind := "",side := 1.0,count := 40) -> MeshInstance3D:
	if kind == "neck":
		var sampled := []
		for row in sections.size()-1:
			var bottom: Vector4 = sections[row]
			var top: Vector4 = sections[row+1]
			var count_y := maxi(1,ceili(absf(top.x-bottom.x)/0.0045))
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

static func _skin_limb(p: Node3D,key: String,sections: Array) -> MeshInstance3D:
	var palm := _loft(p,key,sections,SKIN,"",1.0,40)
	var skin := _skin().duplicate() as ShaderMaterial
	skin.set_shader_parameter("palm",true)
	palm.material_override = skin
	return palm

static func _skinned_cloth(tint: Color, lower: float, upper: float, twill := false, cut := 0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://character/garment.gdshader")
	mat.set_shader_parameter("panel_map",TEE_PANEL)
	mat.set_shader_parameter("chest_ink",CHEST_INK)
	mat.set_shader_parameter("cut",cut)
	mat.set_shader_parameter("cotton_panel",not twill)
	mat.set_shader_parameter("dye",tint)
	mat.set_shader_parameter("photo_fabric",TWILL_MAP if twill else COTTON_MAP)
	mat.set_shader_parameter("density",Vector2(6.8,6.8) if twill else Vector2(8.6,8.0))
	mat.set_shader_parameter("blend_zone",Vector2(lower,upper))
	mat.set_shader_parameter("joint_correction",Transform3D.IDENTITY)
	return mat

static func _trainer_color(color: Color) -> ShaderMaterial:
	if not trainer_colors.has(color):
		trainer_colors[color] = _skinned_cloth(color,-2.0,-1.9,true,3)
	return trainer_colors[color]

# Garment geometry is authored in Blender around the same joint pivots as the
# action rig. Share its meshes, but keep the deformation uniforms per character.
static func _uniform_part(parent: Node3D, pattern: String, name: String, surface: Material) -> MeshInstance3D:
	if uniform_meshes.is_empty():
		var source := Uniform.instantiate()
		for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			uniform_meshes[String(part.name)] = part.mesh
		source.free()
	var garment := MeshInstance3D.new()
	garment.name = name
	garment.mesh = uniform_meshes["Uniform" + pattern]
	garment.material_override = surface
	parent.add_child(garment)
	return garment

static func _shirt(parent: Node3D) -> Array:
	var cotton := _skinned_cloth(SHIRT,1.20,1.79,false,1)
	_uniform_part(parent,"Tee","CottonTee",cotton)
	return [cotton]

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
	if piping>0:
		seam.append(seam[0])
		widths.append(piping)
		_seam_mesh(parent,key+"Topstitch",seam,widths,dye.darkened(0.12),6)
	return panel

static func _leg(rig: Node3D,s: float,tag: String) -> Array:
	var hip := _joint(rig,"Hip"+tag,Vector3(s*0.151,1.244,-0.007))
	var trouser_skin := _skinned_cloth(TROUSER,-0.635,-0.469,true)
	_uniform_part(hip,"Cargo"+tag,"ArticulatedTrouserLeg",trouser_skin)
	var knee := _joint(hip,"Knee"+tag,Vector3(0,-0.562,0.011))
	_uniform_part(knee,"Cuff"+tag,"TrouserTurnup",_skinned_cloth(TROUSER,-2.0,-1.9,true))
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
	var sleeve_skin := _skinned_cloth(SHIRT,-0.12,0.026,false,2)
	sleeve_skin.set_shader_parameter("sleeve_side",s)
	_uniform_part(shoulder,"SleeveL" if s < 0.0 else "SleeveR","DropShoulderSleeve",sleeve_skin)
	var elbow := _joint(shoulder,"Elbow"+tag,Vector3(0,-0.390,0.0))
	var wrist := _joint(elbow,"Wrist"+tag,Vector3(0,-0.34,0))
	var fore_skin := _skin().duplicate() as ShaderMaterial
	fore_skin.set_shader_parameter("articulate",true)
	var forearm := _uniform_part(elbow,"ArmL" if s < 0.0 else "ArmR","Forearm",fore_skin)
	forearm.set_script(preload("res://character/forearm_skin.gd"))
	forearm.set("wrist",wrist)
	_hand(wrist,s)
	return [shoulder,elbow,wrist,_tool(wrist,s,accent),sleeve_skin]

static func make_hero(accent: Color = Color("#36d9bd")) -> Node3D:
	var model := Node3D.new()
	model.name = "PumpKeeper"
	var rig := _joint(model,"Rig")
	var chest_pivot := _joint(rig,"TorsoPivot",Vector3(0,1.33,0))
	var trunk := _joint(chest_pivot,"UpperBody",Vector3(0,-1.33,0))
	var cloth_pose := _shirt(trunk)
	var neckline := [
		Vector4(2.044, 0.128, 0.11800, -0.02800),
		Vector4(2.065, 0.130, 0.12250, -0.02650),
		Vector4(2.079, 0.120, 0.11900, -0.03400),
		Vector4(2.096, 0.112, 0.11500, -0.04200),
		Vector4(2.116, 0.106, 0.10850, -0.05150),
		Vector4(2.136, 0.104, 0.10450, -0.05850),
		Vector4(2.152, 0.105, 0.10125, -0.06225),
		Vector4(2.170, 0.107, 0.09850, -0.06450),
		Vector4(2.184, 0.108, 0.09850, -0.06650),
		Vector4(2.197, 0.105, 0.09500, -0.06800),
		Vector4(2.215, 0.093, 0.08450, -0.07050),
		Vector4(2.239, 0.073, 0.06550, -0.06950)]
	var neck := _loft(trunk,"AnatomicalNeck",neckline,SKIN,"neck",1.0,60)
	var neck_skin := _skin().duplicate() as ShaderMaterial
	neck_skin.set_shader_parameter("nape",true)
	neck_skin.set_shader_parameter("portrait_socket", Vector4(HEAD_PIVOT.x,HEAD_PIVOT.y,HEAD_PIVOT.z,HEAD_SCALE))
	neck_skin.set_shader_parameter("clipper",preload("res://character/clipper_albedo.png"))
	neck_skin.set_shader_parameter("keeper_pigment",preload("res://character/keeper_dermis.png"))
	neck.material_override = neck_skin
	var socket := _joint(trunk,"HeadSocket",HEAD_PIVOT)
	socket.scale = Vector3.ONE*HEAD_SCALE
	socket.set_script(preload("res://character/neck_socket.gd"))
	socket.set("neck_skin",neck_skin)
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
