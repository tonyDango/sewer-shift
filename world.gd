extends Node3D

# The accessible flood apron is surrounded by a lower wet well. Large machinery
# and railings sit outside the camera boom. Grates span real cut-outs in the slab.
const APRON_RADIUS := 21.45
const CROSS_CHANNEL_Z := -2.80
const CROSS_CHANNEL_WIDTH := 2.80
const RETURN_CHANNEL_X := -6.85
const RETURN_CHANNEL_WIDTH := 2.30
const ROUND_COVERS := [Vector2(4.2,2.4),Vector2(-11.4,-7.6),Vector2(8.3,10.6)]
const HATCHES := [Vector3(2.26,0,.65),Vector3(-4.03,0,-.68),Vector3(11.17,0,4.65)]
const HATCH_YAW := .04

static func is_grating(at: Vector3) -> bool:
	var cross_edge := absf(CROSS_CHANNEL_Z)+CROSS_CHANNEL_WIDTH*.5
	var cross_half_length := sqrt(APRON_RADIUS*APRON_RADIUS-cross_edge*cross_edge)
	if absf(at.z-CROSS_CHANNEL_Z)<=CROSS_CHANNEL_WIDTH*.5 and absf(at.x)<=cross_half_length:
		return true
	var return_edge := absf(RETURN_CHANNEL_X)+RETURN_CHANNEL_WIDTH*.5
	var return_half_length := sqrt(APRON_RADIUS*APRON_RADIUS-return_edge*return_edge)
	if absf(at.x-RETURN_CHANNEL_X)<=RETURN_CHANNEL_WIDTH*.5 and absf(at.z)<=return_half_length:
		return true
	var p := Vector2(at.x,at.z)
	for cover: Vector2 in ROUND_COVERS:
		if p.distance_squared_to(cover)<=.685*.685:
			return true
	for cover: Vector3 in HATCHES:
		var local := (p-Vector2(cover.x,cover.z)).rotated(HATCH_YAW).abs()
		if local.x<=.775 and local.y<=.545:
			return true
	return false

# Poly Haven photogrammetry, CC0 (https://polyhaven.com/license).
# factory_brick and concrete_floor_damaged_01 by Rob Tuytel; rusty_metal_05 by
# Amal Kumar; concrete_floor_worn_001 by Dimitrios Savva and Rico Cilliers.
const BRICK := "factory_brick"
const CEMENT := "concrete_floor_worn_001"
const RUST := "rusty_metal_05"
var pieces := {}
var meshes := {}
var materials := {}
var metal_cache := {}
var floor_mat: ShaderMaterial
var brick: ShaderMaterial
var brick_vault: ShaderMaterial
var masonry: ShaderMaterial
var iron: ShaderMaterial
var enamel: ShaderMaterial
var water: ShaderMaterial
var falling: ShaderMaterial
var coal := Color("#28312f")
var blued := Color("#324541")
var rust := Color("#875337")
var safety := Color("#b48b4e")
var pale := Color("#c5c2a6")
var wetstone := Color("#5e6053")

func _ready() -> void:
	_build_materials()
	_lights()
	_apron()
	_utility_access()
	_basin()
	_interceptor(Transform3D(Basis.IDENTITY,Vector3(1.6,0,-25.3)),5.1,20.0,true)
	_interceptor(Transform3D(Basis(Vector3.UP,PI),Vector3(-4,0,27.6)),3.35,13.0,false)
	_walls_and_beams()
	_machine_gallery()
	_duty_office()
	_service_lines()
	_flush()

func _surface(texture_name: String, tint: Color, scale_metres: float, saturation: float, relief: float = .8) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://station/surfaces.gdshader")
	m.set_shader_parameter("color_scan",load("res://station/"+texture_name+"_albedo.jpg"))
	m.set_shader_parameter("relief_scan",load("res://station/"+texture_name+"_normal.jpg"))
	m.set_shader_parameter("tile_metres",scale_metres)
	m.set_shader_parameter("tint",tint)
	m.set_shader_parameter("depth",relief)
	m.set_shader_parameter("saturation",saturation)
	return m

func _build_materials() -> void:
	floor_mat = _surface("concrete_floor_damaged_01",Color("#adafa5"),4.20,.37,.81)
	floor_mat.set_shader_parameter("traffic_floor",true)
	brick = _surface(BRICK,Color("#989689"),2.95,.58,.55)
	brick_vault = brick.duplicate()
	brick_vault.set_shader_parameter("arch_coords",true)
	masonry = _surface(CEMENT,Color("#96998b"),2.59,.54,.93)
	iron = _paint(Color("#877b67"))
	enamel = _paint(Color("#5e9386"))
	water=ShaderMaterial.new()
	water.shader=preload("res://station/wastewater.gdshader")
	falling=water.duplicate()
	falling.set_shader_parameter("cascade",true)

func _paint(tint: Color) -> ShaderMaterial:
	if not metal_cache.has(tint):
		var m := _surface(RUST,tint,2.1,.70,.55)
		m.set_shader_parameter("metalness",.24)
		m.set_shader_parameter("painted",true)
		metal_cache[tint]=m
	return metal_cache[tint]

func _lights() -> void:
	var room := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#172729")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a8c2c4")
	air.ambient_light_energy=.44
	air.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	air.fog_enabled=true
	air.fog_mode=Environment.FOG_MODE_DEPTH
	air.fog_depth_begin=14.
	air.fog_depth_end=74.
	air.fog_density=.46
	air.fog_light_color=Color("#294246")
	room.environment=air
	add_child(room)
	var wash := DirectionalLight3D.new()
	wash.name="WorkLightBounce"
	wash.rotation_degrees=Vector3(-53,-28,0)
	wash.light_color=Color("#ffdfb1")
	wash.light_energy=.86
	wash.shadow_enabled=true
	wash.shadow_opacity=.70
	wash.directional_shadow_max_distance=73.
	wash.shadow_bias=.04
	add_child(wash)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-32,139,0)
	rim.light_color=Color("#81c8cb")
	rim.light_energy=.23
	add_child(rim)
	_omni(Vector3(-7,4.8,-16),Color("#ffbc73"),1.85,14.)
	_omni(Vector3(10,5.0,5.0),Color("#98decb"),1.30,12.)

func _omni(pos: Vector3, tint: Color, energy: float, distance: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position=pos
	lamp.light_color=tint
	lamp.light_energy=energy
	lamp.omni_range=distance
	lamp.omni_attenuation=1.05
	lamp.light_specular=.31
	add_child(lamp)

func _stock(key: String, mat: Material, pos: Vector3, dims: Vector3, f:=Transform3D.IDENTITY, rot:=Vector3.ZERO) -> void:
	_save(_primitive(key),mat,f*Transform3D(Basis.from_euler(rot).scaled_local(dims),pos))
	# Physical walls, gallery floors and piers match their rendered stock. The
	# thousands of tread and rivet details are covered by their structural slab.
	if key=="cube" and mat==masonry and dims.length()>2.6 and dims.y>.22:
		_solid_box(dims,Vector3.ZERO,f*Transform3D(Basis.from_euler(rot),pos))

func _tube(a: Vector3,b: Vector3,diameter: float,mat: Material,f:=Transform3D.IDENTITY) -> void:
	var axis := b-a
	if axis.length_squared()<.000001: return
	var basis := Basis(Quaternion(Vector3.UP,axis.normalized()))
	_save(_primitive("drum"),mat,f*Transform3D(basis.scaled_local(Vector3(diameter,axis.length(),diameter)),(a+b)*.5))

func _flatbar(a: Vector3,b: Vector3,wide: float,deep: float,mat: Material,f:=Transform3D.IDENTITY) -> void:
	var d := b-a
	var basis := Basis(Quaternion(Vector3.UP,d.normalized()))
	_save(_primitive("cube"),mat,f*Transform3D(basis.scaled_local(Vector3(wide,d.length(),deep)),(a+b)*.5))

func _tri(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3,uvs: PackedVector2Array) -> void:
	var points := [a,b,c]
	var order := [0,2,1] if (b-a).cross(c-a).dot(n)>0.0 else [0,1,2]
	for i: int in order:
		s.set_normal(n)
		s.set_uv(uvs[i])
		s.add_vertex(points[i])

func _quad(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3,uv: PackedVector2Array=PackedVector2Array()) -> void:
	if uv.is_empty():
		uv=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	_tri(s,a,b,c,n,PackedVector2Array([uv[0],uv[1],uv[2]]))
	_tri(s,a,c,d,n,PackedVector2Array([uv[0],uv[2],uv[3]]))

func _finish(s: SurfaceTool,mat: Material,node_name: String,f:=Transform3D.IDENTITY,shadow:=true) -> void:
	s.index()
	var item := MeshInstance3D.new()
	item.name=node_name
	item.mesh=s.commit()
	item.material_override=mat
	item.transform=f
	if node_name in ["ArchedHeadwall","BrickBarrelVault"]:
		var shape:=item.mesh.create_trimesh_shape()
		shape.backface_collision=true
		_solid(shape,f)
	if not shadow: item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)

func _primitive(key: String) -> Mesh:
	if meshes.has(key):
		return meshes[key]
	var shape: Mesh
	match key:
		"cube":
			shape = BoxMesh.new()
		"ring":
			var tor := TorusMesh.new()
			tor.inner_radius = 0.433
			tor.outer_radius = 0.5
			tor.rings = 48
			tor.ring_segments = 8
			shape = tor
		"ball":
			var globe := SphereMesh.new()
			globe.radius = 0.5
			globe.height = 1.0
			globe.radial_segments = 12
			globe.rings = 7
			shape = globe
		_:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.5
			cyl.bottom_radius = 0.5
			cyl.height = 1.0
			cyl.radial_segments = 96 if key == "floor" else 24
			shape = cyl
	meshes[key] = shape
	return shape

func _material(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var key := c.to_html()+str(emission)
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.83
		m.metallic_specular = 0.21
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = emission
		materials[key] = m
	return materials[key]

func _save(mesh: Mesh, mat: Material, t: Transform3D) -> void:
	var key := str(mesh.get_instance_id())+"_"+str(mat.get_instance_id())
	if not pieces.has(key):
		pieces[key] = [mesh,mat,[]]
	pieces[key][2].append(t)

func _at(key: String, c: Color, pos: Vector3, extent: Vector3, rot: Vector3 = Vector3.ZERO, origin: Transform3D = Transform3D.IDENTITY, emit: float = 0.0) -> void:
	_save(_primitive(key),_material(c,emit), origin*Transform3D(Basis.from_euler(rot).scaled_local(extent),pos))

func _beam(a: Vector3, b: Vector3, d: float, c: Color, f: Transform3D = Transform3D.IDENTITY) -> void:
	var axis := (b-a).normalized()
	var q := Quaternion(Vector3.UP,axis)
	_save(_primitive("drum"),_material(c),f*Transform3D(Basis(q).scaled_local(Vector3(d,a.distance_to(b),d)),(a+b)*0.5))

func _flush() -> void:
	for parts in pieces.values():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = parts[0]
		batch.instance_count = parts[2].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,parts[2][i])
		var display := MultiMeshInstance3D.new()
		display.multimesh = batch
		display.material_override = parts[1]
		add_child(display)
	pieces.clear()

func _label(t: String, pos: Vector3, px: float, color: Color, rot: Vector3 = Vector3.ZERO, f: Transform3D = Transform3D.IDENTITY) -> void:
	var label := Label3D.new()
	label.text = t
	label.pixel_size = px
	label.font = preload("res://ui/type/SluiceSigncut.ttf")
	label.font_size = 52
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.no_depth_test = false
	label.transform = f*Transform3D(Basis.from_euler(rot),pos)
	add_child(label)

func _frame(a: float,radius: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,-a),Vector3(sin(a)*radius,0,-cos(a)*radius))


func _solid(shape: Shape3D,t: Transform3D) -> void:
	var body:=StaticBody3D.new()
	body.collision_layer=128
	body.collision_mask=0
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	body.add_child(hit)
	body.transform=t
	add_child(body)

func _solid_box(dim: Vector3,at: Vector3,frame: Transform3D) -> void:
	var box:=BoxShape3D.new()
	box.size=dim
	_solid(box,frame*Transform3D(Basis.IDENTITY,at))

func _apron() -> void:
	var deck:=CylinderShape3D.new()
	deck.radius=APRON_RADIUS
	deck.height=.16
	_solid(deck,Transform3D(Basis.IDENTITY,Vector3.DOWN*.08))
	var concrete := SurfaceTool.new()
	concrete.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := PackedVector2Array()
	for i in 112:
		var a := TAU*i/112.
		rim.append(Vector2(cos(a),sin(a))*APRON_RADIUS)
	var xs := [-22.,-8.00,-5.70,22.]
	var zs := [-22.,-4.20,-1.40,22.]
	for x in 3:
		for z in 3:
			if x==1 or z==1: continue
			var box := PackedVector2Array([Vector2(xs[x],zs[z]),Vector2(xs[x+1],zs[z]),Vector2(xs[x+1],zs[z+1]),Vector2(xs[x],zs[z+1])])
			for polygon in Geometry2D.intersect_polygons(rim,box):
				var ids := Geometry2D.triangulate_polygon(polygon)
				for j in range(0,ids.size(),3):
					var a: Vector2=polygon[ids[j]]
					var b: Vector2=polygon[ids[j+1]]
					var c: Vector2=polygon[ids[j+2]]
					_tri(concrete,Vector3(a.x,0,a.y),Vector3(b.x,0,b.y),Vector3(c.x,0,c.y),Vector3.UP,PackedVector2Array([a,b,c]))
				for j in polygon.size():
					var a: Vector2=polygon[j]
					var b: Vector2=polygon[(j+1)%polygon.size()]
					var p := Vector3(a.x,0,a.y)
					var q := Vector3(b.x,0,b.y)
					_quad(concrete,p,p+Vector3.DOWN*1.69,q+Vector3.DOWN*1.69,q,(q-p).cross(Vector3.UP).normalized())
	_finish(concrete,floor_mat,"PouredApron")
	var main_span := sqrt(APRON_RADIUS*APRON_RADIUS-4.2*4.2)
	var front := Transform3D(Basis(Vector3.UP,PI/2.),Vector3(0,0,CROSS_CHANNEL_Z))
	_grating(front,CROSS_CHANNEL_WIDTH,-main_span,main_span)
	var side_span := sqrt(APRON_RADIUS*APRON_RADIUS-8.*8.)
	var side := Transform3D(Basis.IDENTITY,Vector3(RETURN_CHANNEL_X,0,0))
	_grating(side,RETURN_CHANNEL_WIDTH,-side_span,-4.20)
	_grating(side,RETURN_CHANNEL_WIDTH,-1.40,side_span)
	for i in 72:
		var f := _frame(TAU*i/72.,21.35)
		_stock("cube",masonry,Vector3(0,-.01,-.01),Vector3(1.88,.20,.33),f)
		if i%7==1 or i%7==2:
			_at("cube",safety.darkened(.28),Vector3(0,.094,-.07),Vector3(1.53,.009,.12),Vector3.ZERO,f)
	# The two corner access covers are flush with the footing.
	for point: Vector2 in ROUND_COVERS:
		var f := Transform3D(Basis.IDENTITY,Vector3(point.x,0,point.y))
		_stock("drum",iron,Vector3(0,.005,0),Vector3(1.37,.038,1.37),f)
		_stock("ring",_paint(Color("#88785d")),Vector3(0,.04,0),Vector3(1.31,.39,1.31),f)
		for j in range(-4,5):
			var l := sqrt(.315-(j*.105)*(j*.105))*2.
			_at("cube",blued,Vector3(0,.045,j*.105),Vector3(l,.027,.04),Vector3.ZERO,f)
		for j in 8:
			var a:=TAU*j/8.
			_at("drum",safety.darkened(.45),Vector3(cos(a)*.59,.036,sin(a)*.59),Vector3(.045,.018,.045),Vector3.ZERO,f)

func _grating(f: Transform3D,width: float,start: float,end: float) -> void:
	var l := end-start
	var sections:=ceili(l/1.8)
	var unit:=l/sections
	for side in [-1.,1.]:
		_stock("cube",_paint(Color("#686f64")),Vector3(side*width*.48,-.055,(start+end)*.5),Vector3(.09,.17,l),f)
		_stock("cube",masonry,Vector3(side*(width*.50+.02),-.76,(start+end)*.5),Vector3(.12,1.6,l),f)
	# Rows of tread bars rest on cross members with visible depth to the water.
	for i in sections:
		var z:=start+unit*(i+.5)
		_stock("cube",iron,Vector3(0,-.10,z-unit*.5),Vector3(width,.25,.095),f)
		for j in 10:
			var zz:=z-unit*.5+unit*(j+.5)/10.
			_stock("cube",iron,Vector3(0,-.014,zz),Vector3(width-.09,.115,.050),f)
		for j in 4:
			_stock("cube",iron,Vector3((j-1.5)*width/4.,-.045,z),Vector3(.026,.055,unit),f)
		if i%2==0:
			for face in [-1.,1.]:
				_at("drum",pale.darkened(.33),Vector3(face*(width*.5-.08),.021,z+.48),Vector3(.052,.018,.052),Vector3.ZERO,f)
	_stock("cube",enamel,Vector3(-width*.25,-.75,(start+end)*.5),Vector3(.20,.15,l),f)

func _basin() -> void:
	_stock("cube",water,Vector3(0,-1.16,0),Vector3(67,.10,68))
	# The maintenance footbridges land outside the collision and camera extents.
	for heading in [-53.,54.,127.,-139.]:
		var f:=_frame(deg_to_rad(heading),25.7)
		_bridge(f,1.42,6.0,.35)
	for x in [-13.,11.]:
		var f:=Transform3D(Basis.IDENTITY,Vector3(x,0,-25.0))
		_ladder(f,3.5,-.9)
	var far_surface:=Transform3D(Basis.IDENTITY,Vector3(1.6,0,-34.68))
	_stock("cube",water,Vector3(0,.43,0),Vector3(7.96,.14,20.08),far_surface)
	var spill:=SurfaceTool.new()
	spill.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in 48:
		for j in 20:
			for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var u:float=(x+corner.x)/48.
				var t:float=(j+corner.y)/20.
				var px:float=lerpf(-2.38,5.58,u)
				var irregular:=sin(px*7.2+1.7)*.031+sin(px*16.3)*.014
				var pz:float=-24.64+(1.73+irregular)*t
				var py:=.50-1.67*pow(t,2.08)+irregular*t*.60
				spill.set_normal(Vector3(-irregular*t*.63,1.73,3.47*pow(t,1.08)).normalized())
				spill.set_uv(Vector2(u,t))
				spill.add_vertex(Vector3(px,py,pz))
	_finish(spill,falling,"OverflowWeir",Transform3D.IDENTITY,false)

func _bridge(f: Transform3D,width: float,length: float,h: float) -> void:
	_solid_box(Vector3(width,.08,length),Vector3(0,h-.01,0),f)
	for side in [-1.,1.]:
		for height in [.49,1.04]:
			_solid_box(Vector3(.063,.063,length),Vector3(side*width*.5,h+height,0),f)
	for s in [-1.,1.]:
		_stock("cube",iron,Vector3(s*(width*.5-.05),h-.10,0),Vector3(.12,.26,length),f)
		var n:=ceili(length/1.65)
		for i in n+1:
			var z:float=lerpf(-length*.5,length*.5,float(i)/n)
			_tube(Vector3(s*width*.5,h,z),Vector3(s*width*.5,h+1.04,z),.063,iron,f)
		for y in [.49,1.04]:
			_tube(Vector3(s*width*.5,h+y,-length*.5),Vector3(s*width*.5,h+y,length*.5),.058,_paint(safety),f)
	var count:=ceili(length/.16)
	for i in count:
		_stock("cube",iron,Vector3(0,h,-length*.5+(i+.5)*length/count),Vector3(width,.061,.085),f)

func _ladder(f: Transform3D,top: float,bottom: float) -> void:
	for s in [-1.,1.]:
		_tube(Vector3(s*.37,bottom,.0),Vector3(s*.37,top+.58,.0),.069,iron,f)
		for y in [top-.13,bottom+.20]:
			_flatbar(Vector3(s*.37,y,0),Vector3(s*.37,y,-.35),.07,.05,iron,f)
	var n:=ceili((top-bottom)/.32)
	for i in n:
		var y:=bottom+i*.32
		_tube(Vector3(-.37,y,0),Vector3(.37,y,0),.048,_paint(safety),f)

func _interceptor(f: Transform3D,r: float,length: float,primary: bool) -> void:
	var spring:=1.05 if primary else .74
	var height:=10.2
	var outer:=r+.76
	var side_extent:=35.5
	for s in [-1.,1.]:
		_stock("cube",brick,Vector3(s*(side_extent+outer)*.5,4.35,-.38),Vector3(side_extent-outer,11.7,1.25),f)
		_stock("cube",brick,Vector3(s*(r+.38),spring*.5-.56,.03),Vector3(.76,spring+1.12,1.15),f)
		_stock("cube",brick,Vector3(s*(r+.18),(spring-1.35)*.5,-length*.5),Vector3(.36,spring+1.35,length),f)
		_stock("cube",masonry,Vector3(s*(r+.39),spring,.16),Vector3(1.06,.26,1.40),f)
	var shell:=SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spandrel:=SurfaceTool.new()
	spandrel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments:=32
	for i in segments:
		var a:=PI*i/segments
		var b:=PI*(i+1)/segments
		var u:=Vector3(cos(a),sin(a),0)
		var v:=Vector3(cos(b),sin(b),0)
		var c:=Vector3.UP*spring
		var p:=c+u*r
		var q:=c+v*r
		_quad(shell,p,q,q+Vector3.FORWARD*length,p+Vector3.FORWARD*length,-(u+v).normalized(),PackedVector2Array([Vector2(r*a,0),Vector2(r*b,0),Vector2(r*b,length),Vector2(r*a,length)]))
		p=c+u*outer
		q=c+v*outer
		_quad(spandrel,p+Vector3.BACK*.13,q+Vector3.BACK*.13,Vector3(q.x,height,.13),Vector3(p.x,height,.13),Vector3.BACK)
	_finish(shell,brick_vault,"BrickBarrelVault",f)
	_finish(spandrel,brick,"ArchedHeadwall",f)
	for i in (5 if primary else 3):
		var z:float=-i*(length/(5.3 if primary else 3.45))
		_arch_ring(f,spring,r-(.12 if i>0 else 0.),.74 if i==0 else .27,z,.91 if i==0 else .45)
	_stock("cube",masonry,Vector3(0,-1.20,-length*.5),Vector3(r*2.20,.75,length+1.4),f)
	for ledge in [-1.,1.]:
		_stock("cube",masonry,Vector3(ledge*(r-.42),-.12,-length*.5),Vector3(.91,.91,length+.35),f)
		for j in range(0,ceili(length),3):
			_tube(Vector3(ledge*(r-.79),.30,-j),Vector3(ledge*(r-.79),1.07,-j),.058,iron,f)
		_tube(Vector3(ledge*(r-.79),1.07,0),Vector3(ledge*(r-.79),1.07,-length),.054,iron,f)
	var end:=Transform3D(f.basis,f*Vector3(0,0,-length))
	_stock("cube",masonry,Vector3(0,(spring+r)*.50,-.95),Vector3(2*r+1.6,spring+r+3.5,1.4),end)
	for i in range(-5,6):
		var x:=i*r*.14
		var h:=spring+sqrt(maxf(.1,r*r-x*x))
		_stock("cube",iron,Vector3(x,(h-1.)*.5,.08),Vector3(.10,h+1.,.14),end)
	_stock("cube",iron,Vector3(0,1.04,0),Vector3(r*1.88,.15,.32),end)
	for s in [-1.,1.]:
		for j in (3 if primary else 2):
			var z:float=-2.3-j*4.7
			_lamp(f,Vector3(s*(r-.20),spring+.91,z),Color("#ffd59c") if j%2 else Color("#b5ead5"),.30)
	_omni(f*Vector3(0,spring+1.0,-length+3.0),Color("#edb46d"),3.25 if primary else 2.20,15.4)
	_omni(f*Vector3(-r+.6,spring+.7,-3.2),Color("#82d4c6"),2.7,9.4)
	if primary:
		# A sluice gate is lifted above the flow. The crosshead, hoist drums,
		# chain falls and guides all connect to the same vertical gate.
		for side in [-1.,1.]:
			var x:float=side*(r-.13)
			_stock("cube",iron,Vector3(x,3.0,1.02),Vector3(.32,7.81,.52),f)
			_stock("cube",_paint(safety),Vector3(x+side*.31,3.04,.93),Vector3(.17,7.79,.52),f)
			_stock("cube",iron,Vector3(x,6.89,.95),Vector3(.94,.53,1.22),f)
			_stock("drum",_paint(rust),Vector3(x,7.06,1.17),Vector3(.75,.62,.75),f,Vector3(0,0,PI/2.))
			for i in 18:
				_stock("ring",iron,Vector3(side*(r-.52),6.93-i*.142,1.2),Vector3(.12,.18,.23),f,Vector3(PI/2.,0,.32 if i%2 else -.32))
		_stock("cube",_paint(safety),Vector3(0,7.37,1.02),Vector3(2*r+.96,.35,.69),f)
		_stock("cube",iron,Vector3(0,7.57,1.02),Vector3(2*r+1.02,.11,.85),f)
		_stock("cube",_paint(Color("#766a50")),Vector3(0,5.12,.99),Vector3(2*r-.83,.91,.21),f)
		for i in 11:
			_stock("cube",iron,Vector3((i-5)*.88,5.11,1.16),Vector3(.066,.96,.14),f)
		_label("07",Vector3(-r-2.10,3.26,.36),.038,Color("#d8c59b"),Vector3.ZERO,f)
		_label("INLET  /  进水井",Vector3(-r-2.09,2.10,.35),.0064,Color("#d7c8a6"),Vector3.ZERO,f)
		for j in 11:
			_at("cube",pale.darkened(.19),Vector3(r+1.80,(j-2)*.37,.35),Vector3(.31 if j%2 else .55,.043,.025),Vector3.ZERO,f)
		_lamp(f,Vector3(-r-3.25,5.18,.95),Color("#ffbb77"),.56)
		_omni(f*Vector3(-r-3.2,4.85,2.1),Color("#ffb36d"),2.35,10.0)
	else:
		_lamp(f,Vector3(-r-1.25,3.21,.91),Color("#ffc889"),.48)
		_label("巡检通道",Vector3(r+2.10,2.61,.33),.012,pale,Vector3.ZERO,f)

func _arch_ring(f: Transform3D,spring: float,r: float,thick: float,z: float,depth_m: float) -> void:
	var geometry:=SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments:=27
	var c:=Vector3(0,spring,z)
	for i in segments:
		var a:=PI*(i+.022)/segments
		var b:=PI*(i+.978)/segments
		var u:=Vector3(cos(a),sin(a),0)
		var v:=Vector3(cos(b),sin(b),0)
		var p:=c+u*r
		var q:=c+v*r
		var s:=c+u*(r+thick)
		var t:=c+v*(r+thick)
		var back:=Vector3.FORWARD*depth_m
		_quad(geometry,p,q,t,s,Vector3.BACK)
		_quad(geometry,p,p+back,q+back,q,-(u+v).normalized())
		_quad(geometry,p,s,s+back,p+back,Vector3(-u.y,u.x,0))
		_quad(geometry,q,t,t+back,q+back,Vector3(v.y,-v.x,0))
	_finish(geometry,masonry,"StoneVoussoirs",f)

func _lamp(f: Transform3D,at: Vector3,color: Color,length: float) -> void:
	_stock("cube",iron,at+Vector3(0,0,-.11),Vector3(length+.25,.48,.19),f)
	_at("cube",color,at+Vector3(0,-.035,.055),Vector3(length,.20,.12),Vector3.ZERO,f,.83)
	_stock("cube",iron,at+Vector3(0,.145,.09),Vector3(length+.30,.05,.37),f)
	for side in [-1.,1.]:
		_at("cube",coal,at+Vector3(side*length*.255,-.03,.13),Vector3(.024,.23,.023),Vector3.ZERO,f)

func _walls_and_beams() -> void:
	for side in [-1.,1.]:
		var f:=Transform3D(Basis(Vector3.UP,-side*PI/2.),Vector3(side*29.,0,0))
		_stock("cube",masonry,Vector3(0,4.36,0),Vector3(59.0,11.65,1.10),f)
		_stock("cube",brick,Vector3(0,.98,.54),Vector3(59.,4.15,.28),f)
		for i in 7:
			var x:float=(i-3)*8.15
			_stock("cube",masonry,Vector3(x,3.98,1.00),Vector3(.88,10.9,.95),f)
			_stock("cube",masonry,Vector3(x,7.32,1.15),Vector3(1.38,.72,1.34),f)
			_stock("cube",masonry,Vector3(x,-.39,1.07),Vector3(1.52,2.36,1.37),f)
		_stock("cube",masonry,Vector3(0,7.82,1.1),Vector3(59.,.64,1.07),f)
	# Steel roof trusses have full depth. Their triangular web transfers into
	# the concrete side piers instead of ending in midair.
	var roof:=MeshInstance3D.new()
	roof.mesh=_primitive("cube")
	roof.name="CofferedDampCeiling"
	roof.scale=Vector3(62.,.32,60.)
	roof.position.y=10.24
	_solid_box(roof.scale,roof.position,Transform3D.IDENTITY)
	roof.material_override=masonry
	roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roof)
	for j in 7:
		var z:=float(j-3)*8.15
		for h in [7.95,9.34]:
			_stock("cube",iron,Vector3(0,h,z),Vector3(57.0,.18,.42))
			_stock("cube",iron,Vector3(0,h-.11,z),Vector3(57.,.062,.66))
		for k in 14:
			var x:float=-28.+k*4.
			_flatbar(Vector3(x,8.03,z),Vector3(x+2.,9.29,z),.13,.18,iron)
			_flatbar(Vector3(x+2.,9.29,z),Vector3(x+4.,8.03,z),.13,.18,iron)
	# A suspended travelling hoist belongs to the north intake.
	for x in [-13.25,-8.85]:
		_stock("cube",_paint(safety),Vector3(x,7.24,-13.8),Vector3(.20,.49,22.))
		_stock("cube",iron,Vector3(x,7.01,-13.8),Vector3(.43,.08,22.))
	_stock("cube",_paint(safety),Vector3(-11.05,6.80,-16.2),Vector3(5.10,.69,.70))
	_stock("cube",iron,Vector3(-11.05,6.28,-16.2),Vector3(.91,.48,.64))
	# Hook stays well above the largest enemy.
	_beam(Vector3(-11.11,6.27,-16.15),Vector3(-11.11,5.13,-16.15),.044,coal)
	_beam(Vector3(-10.97,6.27,-16.15),Vector3(-10.97,5.13,-16.15),.044,coal)
	_stock("ring",_paint(safety),Vector3(-11.04,4.98,-16.15),Vector3(.39,.48,.40),Transform3D.IDENTITY,Vector3(PI/2.,0,0))

func _machine_gallery() -> void:
	var f:=_frame(deg_to_rad(44.0),26.8)
	_stock("cube",masonry,Vector3(0,-.27,0),Vector3(12.8,1.94,4.9),f)
	# Two horizontal induction motors drive the intake volutes. A flanged elbow
	# joins each discharge to the common overhead rising main.
	for i in 2:
		var x:=float(i)*5.2-3.15
		_stock("cube",masonry,Vector3(x+.40,.82,.18),Vector3(3.98,.42,2.52),f)
		_stock("cube",iron,Vector3(x+.40,1.09,.18),Vector3(3.51,.13,2.05),f)
		for z in [-.49,.80]:
			_stock("cube",enamel,Vector3(x-.22,1.24,z),Vector3(1.55,.32,.31),f)
		var a:=Vector3(x-1.04,1.95,.13)
		var b:=Vector3(x+.57,1.95,.13)
		_tube(a,b,1.24,enamel,f)
		_stock("ball",enamel,a,Vector3(.49,1.21,1.21),f)
		for k in 16:
			var theta:=TAU*k/16.
			var off:=Vector3(0,sin(theta)*.64,cos(theta)*.64)
			_stock("cube",enamel,Vector3(x-.23,1.95,.13)+off,Vector3(1.35,.094,.11),f,Vector3(-theta,0,0))
		_tube(b,Vector3(x+.97,1.95,.13),.51,iron,f)
		_stock("drum",enamel,Vector3(x+1.40,1.94,.15),Vector3(1.77,.72,1.77),f,Vector3(0,0,PI/2.))
		_stock("ball",enamel,Vector3(x+1.52,1.96,.13),Vector3(.71,1.65,1.65),f)
		_tube(Vector3(x+1.46,2.08,.16),Vector3(x+1.46,3.71,.16),.67,enamel,f)
		_pipe_elbow(Vector3(x+1.46,3.66,.16),Vector3.UP,Vector3.FORWARD,.65,.68,enamel,f)
		_tube(Vector3(x+1.46,4.31,-.49),Vector3(x+1.46,4.31,-2.32),.68,enamel,f)
		_flange(Vector3(x+1.46,2.99,.16),Vector3.UP,.70,f)
		_flange(Vector3(x+1.46,4.31,-1.40),Vector3.FORWARD,.70,f)
		_tube(Vector3(x+1.43,1.71,.70),Vector3(x+1.43,1.71,1.82),.70,enamel,f)
		_pipe_elbow(Vector3(x+1.43,1.71,1.82),Vector3.BACK,Vector3.DOWN,.68,.68,enamel,f)
		_tube(Vector3(x+1.43,1.03,2.50),Vector3(x+1.43,-1.05,2.50),.68,enamel,f)
		_flange(Vector3(x+1.43,1.71,1.56),Vector3.BACK,.72,f)
		_stock("cube",iron,Vector3(x-.42,2.62,.02),Vector3(.70,.31,.62),f)
		_stock("cube",_paint(safety),Vector3(x-.45,2.69,.34),Vector3(.36,.175,.028),f)
	_tube(Vector3(-6.48,4.31,-2.35),Vector3(6.58,4.31,-2.35),.96,enamel,f)
	for i in 4:
		_flange(Vector3(-5.10+i*3.29,4.31,-2.35),Vector3.RIGHT,.96,f)
		_stock("cube",iron,Vector3(-5.10+i*3.29,2.29,-2.37),Vector3(.21,3.74,.29),f)
	_stock("cube",masonry,Vector3(2.80,5.82,-3.24),Vector3(5.7,.70,1.01),f)
	_label("提升泵房",Vector3(2.80,5.83,-2.69),.011,pale,Vector3.ZERO,f)
	_lamp(f,Vector3(-1.43,3.40,-2.14),Color("#c4f0d9"),.91)
	_omni(f*Vector3(.50,3.86,2.1),Color("#b9e4cc"),1.73,10.)

func _pipe_elbow(start: Vector3,from: Vector3,to: Vector3,radius: float,diameter: float,mat: Material,f: Transform3D) -> void:
	var last:=start
	for i in range(1,9):
		var a:=PI*.5*i/8.
		var next:=start+radius*(from*sin(a)+to*(1.-cos(a)))
		_tube(last,next,diameter,mat,f)
		_stock("ball",mat,next,Vector3.ONE*diameter,f)
		last=next

func _flange(at: Vector3,axis: Vector3,width: float,f: Transform3D) -> void:
	var align:=Basis(Quaternion(Vector3.UP,axis.normalized()))
	var frame:=f*Transform3D(align,at)
	_stock("drum",iron,Vector3.ZERO,Vector3(width*1.32,.154,width*1.32),frame)
	for i in 8:
		var a:=TAU*i/8.
		_at("drum",safety.darkened(.45),Vector3(cos(a)*width*.56,.093,sin(a)*width*.56),Vector3(.067,.043,.067),Vector3.ZERO,frame)

func _duty_office() -> void:
	var f:=_frame(deg_to_rad(-45.),27.7)
	_stock("cube",masonry,Vector3(0,2.69,.17),Vector3(9.4,.50,3.94),f)
	_stock("cube",masonry,Vector3(0,5.78,-.13),Vector3(9.63,.42,3.94),f)
	_stock("cube",brick,Vector3(0,4.24,-1.91),Vector3(9.09,2.72,.36),f)
	for side in [-1.,1.]:
		_stock("cube",masonry,Vector3(side*4.39,3.00,-.08),Vector3(.42,5.90,3.64),f)
		_stock("cube",masonry,Vector3(side*2.51,1.04,.85),Vector3(.38,3.31,.54),f)
	_stock("cube",brick,Vector3(0,3.28,1.60),Vector3(8.75,.86,.27),f)
	for j in 7:
		var x:=float(j-3)*1.34
		_stock("cube",_paint(coal),Vector3(x,4.58,1.65),Vector3(.095,1.87,.15),f)
	for y in [3.72,4.99,5.41]:
		_stock("cube",_paint(coal),Vector3(0,y,1.65),Vector3(8.75,.12,.16),f)
	for j in 4:
		var x:=float(j-1.5)*1.68
		_stock("cube",iron,Vector3(x,3.76,-.73),Vector3(1.50,1.52,.71),f)
		_stock("cube",_paint(Color("#647164")),Vector3(x,4.50,-.54),Vector3(1.51,.71,.54),f,Vector3(-.25,0,0))
		for k in 3:
			_at("cube",Color("#bddca9") if k!=1 else Color("#f7ad61"),Vector3(x-.40+k*.23,4.65,-.19),Vector3(.13,.068,.019),Vector3.ZERO,f,.59)
	_lamp(f,Vector3(-1.5,5.43,-1.31),Color("#ffd997"),1.47)
	_lamp(f,Vector3(2.2,5.43,-1.31),Color("#ffdda5"),1.47)
	_omni(f*Vector3(0,4.88,.29),Color("#ffd296"),2.25,8.)
	_stock("cube",_paint(coal),Vector3(0,5.81,1.85),Vector3(4.28,.54,.25),f)
	_label("值 班 控 制 室",Vector3(0,5.82,1.99),.0094,pale,Vector3.ZERO,f)
	var balcony:=f*Transform3D(Basis(Vector3.UP,PI/2.),Vector3(0,0,2.63))
	_bridge(balcony,1.36,11.1,2.90)
	for i in 16:
		var x:float=5.72+i*.285
		var y:float=2.84-i*.194
		_stock("cube",iron,Vector3(x,y,2.63),Vector3(.31,.073,1.34),f)
		if i%4==0:
			_tube(Vector3(x,y,3.24),Vector3(x,y+1.02,3.24),.06,iron,f)
	var bottom:=f*Vector3(10.16,0,2.63)
	var shore:=bottom.normalized()*21.55
	var walkway_frame:=Transform3D(Basis(Vector3.UP,atan2(bottom.x-shore.x,bottom.z-shore.z)),(bottom+shore)*.5)
	_bridge(walkway_frame,1.41,shore.distance_to(bottom)+.26,.09)
	var high:=Vector3(5.65,2.90,2.03)
	var low:=Vector3(10.16,-.05,2.03)
	for s in [0.,1.2]:
		_flatbar(high+Vector3.BACK*s,low+Vector3.BACK*s,.080,.20,iron,f)
		_tube(high+Vector3.BACK*s+Vector3.UP,low+Vector3.BACK*s+Vector3.UP,.060,_paint(safety),f)
	for j in 2:
		var x:=float(j*2)-2.8
		_tube(Vector3(x,-1.0,.70),Vector3(x,1.49,.70),.49,enamel,f)
		_flange(Vector3(x,.52,.70),Vector3.UP,.48,f)
		_tube(Vector3(x,1.1,.83),Vector3(x,1.1,1.30),.14,iron,f)
		_stock("ring",_paint(rust),Vector3(x,1.1,1.37),Vector3(.74,.97,.74),f,Vector3(PI/2.,0,0))
		for k in 3:
			var dir := Vector3(cos(PI*k/3.),sin(PI*k/3.),0)*.32
			_tube(Vector3(x,1.1,1.37)-dir,Vector3(x,1.1,1.37)+dir,.041,iron,f)

func _service_lines() -> void:
	# Suspended steam and return headers link the plant bays and the rear sump.
	for side in [-1.,1.]:
		var f:=Transform3D(Basis(Vector3.UP,-side*PI/2.),Vector3(side*26.7,0,.5))
		for j in 3:
			var y:=4.75+j*.65
			var diameter:=.48 if j==1 else .32
			var mat:=enamel if j==0 else _paint(rust if j==1 else coal)
			_tube(Vector3(-25.8,y,0),Vector3(25.8,y,0),diameter,mat,f)
			for i in 7:
				var x:float=(i-3)*7.85
				_flange(Vector3(x,y,0),Vector3.RIGHT,diameter,f)
		for i in 9:
			var x:float=(i-4)*5.5
			_stock("cube",iron,Vector3(x,4.51,-.52),Vector3(.15,.16,1.59),f)
			_flatbar(Vector3(x,3.62,-1.18),Vector3(x,4.46,.19),.076,.09,iron,f)
		_lamp(f,Vector3(0,3.52,1.1),Color("#ffd394") if side<0 else Color("#a8dbcf"),1.28)
	_stock("cube",masonry,Vector3(12.55,1.02,25.8),Vector3(8.3,4.55,2.1))
	for i in 3:
		var x:float=10.+i*2.52
		_stock("drum",_paint(rust),Vector3(x,1.18,24.1),Vector3(1.47,2.91,1.47),Transform3D.IDENTITY,Vector3(PI/2.,0,0))
		_stock("drum",_material(Color("#1a2525")),Vector3(x,1.18,22.61),Vector3(1.24,.06,1.24),Transform3D.IDENTITY,Vector3(PI/2.,0,0))
		_flange(Vector3(x,1.18,22.72),Vector3.FORWARD,1.42,Transform3D.IDENTITY)

func _utility_access() -> void:
	for item: Vector3 in HATCHES:
		var f:=Transform3D(Basis(Vector3.UP,HATCH_YAW),item)
		_stock("cube",_paint(Color("#454a41")),Vector3.ZERO,Vector3(1.55,.038,1.09),f)
		for face in [-1.,1.]:
			_stock("cube",_paint(Color("#777c6b")),Vector3(face*.371,.020,0),Vector3(.721,.023,1.01),f)
			_stock("cube",_paint(Color("#424943")),Vector3(face*.50,.028,0),Vector3(.078,.018,.23),f)
		for k in 9:
			for j in 6:
				for sign_ in [-1.,1.]:
					var h:=Vector3((k-4)*.149+sign_*.027,.038,(j-2.5)*.153)
					_stock("cube",_paint(Color("#666b5c")),h,Vector3(.017,.009,.078),f,Vector3(0,sign_*.58,0))
		for side in [-1.,1.]:
			for front in [-1.,1.]:
				_at("drum",pale.darkened(.38),Vector3(side*.681,.045,front*.453),Vector3(.042,.016,.042),Vector3.ZERO,f)
	var wall:=Transform3D(Basis.IDENTITY,Vector3(1.6,0,-25.3))
	# Header and seized handwheel terminate at a masonry sleeve in the old wall.
	for x in [7.96,10.28]:
		_stock("cube",masonry,Vector3(x,3.86,.28),Vector3(1.30,1.72,.61),wall)
		_tube(Vector3(x,3.83,.37),Vector3(x,3.83,1.14),.46,_paint(Color("#774c37")),wall)
		_pipe_elbow(Vector3(x,3.83,1.13),Vector3.BACK,Vector3.DOWN,.42,.46,_paint(Color("#774c37")),wall)
		_tube(Vector3(x,3.41,1.55),Vector3(x,-1.1,1.55),.46,_paint(Color("#774c37")),wall)
		_flange(Vector3(x,2.46,1.55),Vector3.UP,.46,wall)
		_tube(Vector3(x,1.59,1.55),Vector3(x,1.59,1.99),.12,iron,wall)
		_stock("ring",_paint(Color("#a95935")),Vector3(x,1.59,2.02),Vector3(.71,.68,.71),wall,Vector3(PI/2,0,0))
		for j in 3:
			var spoke:=Vector3(cos(j*PI/3),sin(j*PI/3),0)*.31
			_tube(Vector3(x,1.59,2.02)-spoke,Vector3(x,1.59,2.02)+spoke,.042,iron,wall)
	# Twin armored feeds connect a meter enclosure to the hoist.
	_stock("cube",_paint(Color("#585e54")),Vector3(-11.09,2.28,.56),Vector3(1.75,1.61,.56),wall)
	_stock("cube",_paint(Color("#777a6a")),Vector3(-11.09,2.28,.87),Vector3(1.60,1.45,.056),wall)
	for j in 7:
		_stock("cube",iron,Vector3(-11.08,2.13+j*.086,.924),Vector3(.71,.032,.041),wall)
	for j in 2:
		var y:float=4.59+.16*j
		var x:float=-11.33+.14*j
		_tube(Vector3(x,3.04,.74),Vector3(x,y,.74),.063,enamel,wall)
		_tube(Vector3(x,y,.74),Vector3(-5.14,y,.74),.063,enamel,wall)
	# Small valve tags are legible at walking distance without competing with attack tells.
	_label("进水  DN450",Vector3(9.02,3.44,.363),.006,Color("#c7b99b"),Vector3.ZERO,wall)

func use_network(enabled:bool) -> void:
	# Keep the global environment and daylight, retire the old room and its colliders.
	for child in get_children():
		if child is WorldEnvironment or child is DirectionalLight3D: continue
		if child is Node3D: child.visible=not enabled
		if child is StaticBody3D: child.collision_layer=0 if enabled else 128
