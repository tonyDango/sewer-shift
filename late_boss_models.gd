extends RefCounted

const Cast = preload("res://cast.gd")
const Edge = preload("res://blade_geometry.gd")
const DARK := Color("#273337")
const STEEL := Color("#b0c5b9")
const BRASS := Color("#cb9250")
const IVORY := Color("#e4dcbd")
const LEATHER := Color("#55382c")
const TEAL := Color("#397d78")
const TIDE := Color("#354661")
const WINE := Color("#8e3840")
const COPPER := Color("#ab6541")

const PROFILES := {"shears":Edge.SHEARS, "bell":Edge.HEADSMAN, "admiral":Edge.CUTLASS}

static var mesh_cache := {}
static var ring: TorusMesh

static func _box(p: Node3D, color: Color, at: Vector3, extent: Vector3, angles := Vector3.ZERO) -> void:
	Cast._part(p,Cast._shape("box"),color,at,extent,angles)

static func _tube(p: Node3D, color: Color, at: Vector3, extent: Vector3, angles := Vector3.ZERO) -> void:
	Cast._part(p,Cast._shape("tube"),color,at,extent,angles)

static func _rim(p: Node3D, color: Color, at: Vector3, extent: Vector3, angles := Vector3.ZERO) -> void:
	if ring==null:
		ring=TorusMesh.new()
		ring.inner_radius=0.38
		ring.outer_radius=0.50
		ring.rings=32
		ring.ring_segments=8
	Cast._part(p,ring,color,at,extent,angles)

static func _front_rim(p: Node3D, color: Color, at: Vector3, diameter: float) -> void:
	_rim(p,color,at,Vector3.ONE*diameter,Vector3(PI/2.0,0,0))

static func _face(p: Node3D, outfit: String) -> void:
	var coat := Color("#765040") if outfit=="shears" else (Color("#604333") if outfit=="bell" else Color("#654253"))
	Cast._part(p,Cast._swirl(),coat,Vector3.ZERO)
	for sign_x: float in [-1.0,1.0]:
		var x := sign_x*0.215
		Cast._orb(p,IVORY,Vector3(x,0.674,0.458),Vector3(0.261,0.28,0.17))
		Cast._orb(p,DARK,Vector3(x-0.015,0.671,0.541),Vector3(0.12,0.145,0.075))
		Cast._orb(p,Color.WHITE,Vector3(x+0.010,0.715,0.577),Vector3(0.045,0.045,0.025))
	Cast._smile(p,DARK,false)
	Cast._smile(p,IVORY,true)

static func _tailor(p: Node3D) -> void:
	# Welding lenses sit above the brows; a toothed flywheel breaks the shoulder silhouette.
	_tube(p,DARK,Vector3(0,0.88,-0.02),Vector3(0.95,0.11,0.79))
	for s: float in [-1,1]:
		var lens := Vector3(s*0.19,0.87,0.405)
		Cast._orb(p,TEAL,lens,Vector3(0.28,0.27,0.13))
		_front_rim(p,BRASS,lens+Vector3.BACK*0.065,0.29)
		_box(p,IVORY,lens+Vector3(0.034,0.03,0.075),Vector3(0.068,0.016,0.008),Vector3(0,0,-0.35))
		_box(p,TEAL,Vector3(s*0.30,0.23,0.24),Vector3(0.36,0.57,0.48),Vector3(0.27,0,s*0.20))
		Cast._rod(p,BRASS,Vector3(s*0.42,0.04,0.25),Vector3(s*0.27,0.41,0.44),0.036)
	var hub := Vector3(-0.43,0.86,-0.23)
	_rim(p,BRASS,hub,Vector3.ONE*0.82,Vector3(PI/2,0.24,-0.14))
	for i in 14:
		var a := TAU*i/14.0
		var spoke := Vector3(sin(a),cos(a),0)
		_box(p,STEEL,hub+spoke*0.39,Vector3(0.095,0.115,0.071),Vector3(0,0,-a-0.34))
		if i%2==0: Cast._rod(p,COPPER,hub,hub+spoke*0.32,0.035)
	for i in 3:
		_tube(p,COPPER,Vector3(0.38+i*0.09,0.88+i*0.07,-0.32),Vector3(0.105,0.65,0.105),Vector3(-0.21,0,-0.21-i*0.1))

static func _headsman(p: Node3D) -> void:
	# A flared bell, slotted brow and exposed clapper on a suspended yoke.
	Cast._orb(p,COPPER,Vector3(0,1.04,-0.015),Vector3(0.95,0.74,0.89))
	_tube(p,BRASS,Vector3(0,0.87,0),Vector3(1.18,0.12,1.07))
	_rim(p,DARK,Vector3(0,0.83,0),Vector3(1.22,0.40,1.11))
	_rim(p,BRASS,Vector3(0,1.14,0),Vector3(0.94,0.44,0.90))
	_front_rim(p,BRASS,Vector3(0,1.42,-0.04),0.24)
	for s: float in [-1,1]:
		Cast._rod(p,DARK,Vector3(s*0.33,1.07,0.32),Vector3(s*0.20,1.28,0.24),0.041)
		_box(p,WINE,Vector3(s*0.46,0.33,-0.19),Vector3(0.40,0.86,0.61),Vector3(-0.20,0,s*0.25))
		Cast._orb(p,COPPER,Vector3(s*0.49,0.66,-0.04),Vector3(0.55,0.42,0.59))
		_rim(p,BRASS,Vector3(s*0.52,0.58,-0.03),Vector3(0.56,0.30,0.59))
		for j in 3:
			_rim(p,BRASS,Vector3(s*(.46+.04*j),.46-.13*j,.245),Vector3(.115,.12,.115),Vector3(PI/2,0.8*(j%2),0))
	Cast._rod(p,LEATHER,Vector3(0,.43,.54),Vector3(0,.10,.60),.044)
	Cast._orb(p,BRASS,Vector3(0,.08,.60),Vector3(.16,.17,.14))

static func _admiral(p: Node3D) -> void:
	# The swept tricorn, ivory gorget and split ensign remain legible from behind.
	Cast._orb(p,TIDE,Vector3(0,1.04,0),Vector3(0.96,0.57,0.86))
	for s: float in [-1,1]:
		Cast._rod(p,TIDE,Vector3(0,1.01,0.49),Vector3(s*.72,1.00,-0.33),.27)
		Cast._rod(p,BRASS,Vector3(0,1.09,0.50),Vector3(s*.74,1.08,-0.33),.057)
		Cast._rod(p,TIDE,Vector3(s*.70,1.0,-.32),Vector3(0,.94,-.56),.27)
		var feather := Vector3(s*0.56,1.30,-0.42)
		Cast._orb(p,IVORY,feather,Vector3(.15,.68,.16),Vector3(-.40,0,-s*.63))
		Cast._rod(p,BRASS,feather+Vector3(-s*.12,-.19,.07),feather+Vector3(s*.13,.20,-.07),.019)
		Cast._orb(p,IVORY,Vector3(s*.47,.58,-.03),Vector3(.54,.34,.47))
		for j in 5:
			Cast._rod(p,BRASS,Vector3(s*(.30+j*.073),.54,.14),Vector3(s*(.31+j*.073),.36+.015*(j%2),.16),.035)
		_box(p,TIDE,Vector3(s*.28,.17,-.35),Vector3(.55,1.03,.21),Vector3(-.29,0,s*.24))
		_box(p,WINE,Vector3(s*.38,.13,-.44),Vector3(.30,.90,.083),Vector3(-.31,0,s*.24))
	Cast._orb(p,BRASS,Vector3(0,1.10,.46),Vector3(.20,.24,.08))
	_box(p,WINE,Vector3(0,.33,.48),Vector3(.13,.65,.095),Vector3(.22,0,-.80))
	for j in 3:
		Cast._orb(p,BRASS,Vector3(-.20+j*.17,.30,.52),Vector3.ONE*.059)

static func _blade(kind: int, hand: int, outfit: String) -> ArrayMesh:
	# The outer edge follows the same grip-space curve used by the spark and blade-bind solver.
	var builder:=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sign_x := -1.0 if hand==0 else 1.0
	for i in 24:
		var rows := []
		for j in 2:
			var t := float(i+j)/24.0
			var edge := Edge.edge(PROFILES[outfit],hand,t)
			var width := (0.11+0.10*sin(PI*t))*(1.0-smoothstep(.68,1.0,t))
			var spine := edge-Vector3(sign_x*width,0,0)
			if outfit=="bell":
				spine=edge+Vector3((.21+.22*sin(PI*t))*(1.0-smoothstep(.76,1.0,t)),0,0)
			elif outfit=="shears":
				spine.y -= .075*float((i+j)%2)*(1.0-t)
			else:
				spine.y += .060*(1.0-t)
			rows.append([edge,spine,edge.lerp(spine,.61)+Vector3.BACK*.034*(1.0-.75*t),edge.lerp(spine,.61)-Vector3.BACK*.034*(1.0-.75*t)])
		var a:Array=rows[0]
		var b:Array=rows[1]
		for tri:Array in [[a[0],b[0],a[2]],[a[2],b[0],b[2]],[a[2],b[2],a[1]],[a[1],b[2],b[1]],[a[3],b[0],a[0]],[b[3],b[0],a[3]],[a[1],b[3],a[3]],[b[1],b[3],a[1]]]:
			if (kind==5 and hand==1) or kind==4: tri.reverse()
			for point:Vector3 in tri: builder.add_vertex(point)
	builder.generate_normals()
	builder.index()
	return builder.commit()

static func _weapon(p: Node3D, outfit: String, hand: int) -> void:
	var kind := 4 if outfit=="bell" else 5
	var s := -1.0 if hand==0 else 1.0
	if outfit=="bell" and hand==1:
		Cast._orb(p,COPPER,Vector3(0,.20,.05),Vector3(.77,.80,.19))
		_front_rim(p,BRASS,Vector3(0,.20,.15),.74)
		Cast._orb(p,DARK,Vector3(0,.20,.17),Vector3(.22,.24,.10))
		for j in 10:
			var a := TAU*j/10.0
			Cast._orb(p,IVORY,Vector3(sin(a)*.31,.20+cos(a)*.31,.16),Vector3.ONE*.04)
		return
	Cast._rod(p,LEATHER,Vector3.DOWN*.17,Vector3.UP*.48,.075)
	for j in 4:
		_rim(p,BRASS,Vector3.UP*(j*.082-.1),Vector3(.094,.09,.094))
	var blade := _blade(kind,hand,outfit)
	Cast._part(p,blade,STEEL if outfit!="bell" else Color("#c1b395"),Vector3.ZERO)
	if outfit=="shears":
		_front_rim(p,BRASS,Vector3(s*.065,.24,0),.30)
		Cast._rod(p,STEEL,Vector3.UP*.38,Vector3(s*.12,.385,.01),.075)
		Cast._orb(p,COPPER,Vector3(s*.065,.385,.025),Vector3.ONE*.13)
	elif outfit=="bell":
		_box(p,DARK,Vector3(.075,.53,0),Vector3(.22,.24,.14),Vector3(0,0,-.10))
		Cast._orb(p,BRASS,Vector3(.11,.53,.073),Vector3.ONE*.077)
		_front_rim(p,BRASS,Vector3(.10,.78,.045),.14)
	else:
		_front_rim(p,BRASS,Vector3(s*.09,.20,0),.34)
		Cast._rod(p,BRASS,Vector3(-.15,.33,0),Vector3(.15,.33,0),.057)
		Cast._orb(p,IVORY,Vector3(0,-.17,0),Vector3.ONE*.105)

static func fit(model: Node3D, outfit: String) -> void:
	model.set_meta("outfit",outfit)
	model.set_meta("edge_profile",PROFILES[outfit])
	if not mesh_cache.has(outfit):
		var stock:=Node3D.new()
		_face(stock,outfit)
		match outfit:
			"shears": _tailor(stock)
			"bell": _headsman(stock)
			"admiral": _admiral(stock)
		mesh_cache[outfit]=Cast._fuse(stock)
		stock.free()
	var skin: MeshInstance3D = model.get_meta("skin_mesh")
	skin.mesh=mesh_cache[outfit]
	var arms: Array=model.get_meta("appendages")
	for hand in 2:
		var grip: Node3D = arms[hand].get_meta("grip")
		var key := "%s_%d" % [outfit,hand]
		if not mesh_cache.has(key):
			var stock:=Node3D.new()
			_weapon(stock,outfit,hand)
			mesh_cache[key]=Cast._fuse(stock)
			stock.free()
		var tool:=grip.get_child(0) as MeshInstance3D
		tool.mesh=mesh_cache[key]
		# HotSteel uses local coordinates under the grip; the overlay must match the visible blade.
		if grip.has_node("HotSteel"):
			var hot:=grip.get_node("HotSteel") as MeshInstance3D
			var edge_key:=key+"_blade"
			if not mesh_cache.has(edge_key):
				mesh_cache[edge_key]=_blade(int(model.get_meta("kind")),hand,outfit)
			hot.transform=Transform3D.IDENTITY
			hot.mesh=mesh_cache[edge_key]
			var shine_key:=key+"_shine"
			if not mesh_cache.has(shine_key):
				mesh_cache[shine_key]=Edge.glow_mesh(PROFILES[outfit],hand)
			(grip.get_node("LiveEdge") as MeshInstance3D).mesh=mesh_cache[shine_key]
