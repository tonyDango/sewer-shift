extends RefCounted

const Motion = preload("res://keeper_motion.gd")
const GUN_HEIGHT := 1.85
const STOCK_LENGTH := .66
const MUZZLE := Vector3(0.0,0.083,0.81)
var gun: Node3D
var cartridge: Node3D
var water_level: MeshInstance3D
var mats := {}
var attachment: Node3D
var installed_nozzle := "none"

func material(key: String, color: String, metal: float = 0.0, light: float = 0.0) -> StandardMaterial3D:
	if mats.has(key):
		return mats[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.32 if metal > 0.0 else 0.46
	mat.metallic = metal
	if light > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(color)
		mat.emission_energy_multiplier = light
	if mat.albedo_color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[key] = mat
	return mat

func mesh(parent: Node3D, shape: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node

func tube(parent: Node3D, mat: Material, a: Vector3, b: Vector3, r_a: float, r_b: float) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 24
	shape.rings = 1
	shape.top_radius = r_b
	shape.bottom_radius = r_a
	shape.height = a.distance_to(b)
	var node := mesh(parent,shape,mat,(a+b)*0.5)
	node.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	return node

# Each ring describes an elliptical section of the pressure casting along its bore.
func shell(parent: Node3D, mat: Material, rings: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 32
	for i in rings.size():
		var ring: Vector4 = rings[i]
		for j in sides:
			var a := TAU*j/sides
			var x := signf(cos(a))*pow(absf(cos(a)),0.66)
			var y := signf(sin(a))*pow(absf(sin(a)),0.66)
			st.add_vertex(Vector3(ring.y*x,ring.w+ring.z*y,ring.x))
	for i in rings.size()-1:
		for j in sides:
			var a := i*sides+j
			var b := i*sides+(j+1)%sides
			for idx in [a,a+sides,b,b,a+sides,b+sides]:
				st.add_index(idx)
	st.generate_normals()
	var shape := st.commit()
	# Godot front faces are clockwise when viewed along the bore from the front.
	return mesh(parent,shape,mat,Vector3.ZERO)

func barrel(mat: Material, start: float, finish: float, back: float, front: float, height := 0.083) -> MeshInstance3D:
	return tube(gun,mat,Vector3(0,height,start),Vector3(0,height,finish),back,front)

func cap_ring(parent: Node3D, mat: Material, y: float, z: float, radius: float, bead: float) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = radius-bead
	shape.outer_radius = radius+bead
	shape.rings = 48
	shape.ring_segments = 8
	var ring := mesh(parent,shape,mat,Vector3(0,y,z))
	ring.rotation.x = PI*0.5

func pressure_gauge(dark: Material, steel: Material, enamel: Material, orange: Material, water: Material) -> void:
	# The gauge faces the operator so the shoulder camera sees its dial.
	barrel(steel,-0.389,-0.403,0.107,0.101,0.061)
	barrel(dark,-0.403,-0.409,0.094,0.085,0.061)
	barrel(enamel,-0.410,-0.414,0.078,0.075,0.061)
	cap_ring(gun,steel,0.061,-0.416,0.075,0.0035)
	for i in 13:
		var a := deg_to_rad(-131.0+float(i)*21.8)
		var arrow := Vector3(sin(a),cos(a),0)
		var face := Vector3(0,0.061,-0.417)
		var length := 0.014 if i%3==0 else 0.008
		tube(gun,orange if i>9 else dark,face+arrow*(0.063-length),face+arrow*0.063,0.0022,0.0029)
	var center := Vector3(0,0.061,-0.421)
	tube(gun,orange,center+Vector3(-0.012,-0.011,0),center+Vector3(0.040,0.037,0),0.005,0.002)
	tube(gun,dark,center,center+Vector3(0,0,-0.006),0.012,0.009)
	for s in [-1.0,1.0]:
		var at := Vector3(s*0.068,0.001,-0.404)
		tube(gun,steel,at,at+Vector3(0,0,-0.007),0.009,0.006)
		tube(gun,dark,at+Vector3(-0.003,0,-0.008),at+Vector3(0.003,0,-0.008),0.0012,0.0012)
	tube(gun,water,Vector3(-0.013,0.026,-0.415),Vector3(0.013,0.026,-0.415),0.0028,0.0028)

func cartridge_caps(dark: Material, steel: Material, enamel: Material, orange: Material) -> void:
	for axis in [-1.0,1.0]:
		var edge := -0.258 if axis<0 else 0.229
		var face := Vector3(0,0,edge)
		var out := Vector3(0,0,axis)
		tube(cartridge,steel,face,face+out*0.009,0.092,0.084)
		tube(cartridge,dark,face+out*0.009,face+out*0.014,0.079,0.073)
		tube(cartridge,enamel,face+out*0.014,face+out*0.020,0.067,0.063)
		cap_ring(cartridge,steel,0,edge+axis*0.020,0.046,0.0025)
		tube(cartridge,orange,face+out*0.019,face+out*0.026,0.030,0.025)
		tube(cartridge,dark,face+out*0.026,face+out*0.028,0.016,0.012)
		for j in 3:
			var a := TAU*j/3.0
			var stud := face+Vector3(cos(a)*0.054,sin(a)*0.054,0)+out*0.020
			tube(cartridge,steel,stud,stud+out*0.004,0.0055,0.0045)

func mount(hero: Node3D) -> void:
	if is_instance_valid(gun):
		unmount(hero)
	var upper := hero.get_meta("upper") as Node3D
	for arm in hero.get_meta("arms"):
		arm[2].get_node("Plunger").hide()
	gun = Node3D.new()
	gun.name = "PressureCarbine"
	upper.add_child(gun)
	gun.scale.z=STOCK_LENGTH
	var casing := material("shell","#0c626c",0.38)
	var dark := material("rubber","#172f35",0.16)
	var enamel := material("cream","#f6dfab",0.27)
	var orange := material("orange","#ff8d38",0.27)
	var metal := material("steel","#8caaad",0.8)
	var glass := material("glass","#77e6da85",0.18)
	var fluid := material("water","#35d5e6",0.14,0.35)
	shell(gun,casing,[Vector4(-0.365,0.001,0.001,0.066),Vector4(-0.35,0.062,0.091,0.06),Vector4(-0.31,0.081,0.106,0.068),Vector4(-0.10,0.097,0.128,0.067),Vector4(0.26,0.101,0.126,0.068),Vector4(0.41,0.095,0.089,0.067),Vector4(0.445,0.081,0.071,0.083),Vector4(0.45,0.001,0.001,0.083)])
	barrel(dark,-0.389,-0.345,0.108,0.113,0.061)
	pressure_gauge(dark,metal,enamel,orange,fluid)
	barrel(enamel,0.336,0.485,0.113,0.105)
	barrel(metal,0.477,0.603,0.068,0.073)
	for z in [0.484,0.517,0.55,0.585]:
		barrel(dark,z,z+0.016,0.086,0.086)
	barrel(orange,0.598,0.727,0.090,0.123)
	barrel(orange,0.727,0.770,0.123,0.113)
	barrel(dark,0.770,0.787,0.100,0.091)
	barrel(metal,0.787,0.797,0.079,0.072)
	barrel(dark,0.797,0.804,0.067,0.066)
	barrel(fluid,0.804,0.807,0.039,0.041)
	# Soft black primary grip, forward pump handle and the trigger hoop.
	tube(gun,dark,Vector3(0,-0.186,-0.082),Vector3(0,0.04,-0.060),0.027,0.030)
	tube(gun,orange,Vector3(0,-0.181,0.22),Vector3(0,0.018,0.226),0.027,0.028)
	for z in [-0.142,-0.113,-0.084]:
		tube(gun,dark,Vector3(0,z,0.221),Vector3(0,z+0.008,0.222),0.0285,0.0285)
	tube(gun,metal,Vector3(0,-0.108,-0.065),Vector3(0,-0.105,0.064),0.010,0.010)
	tube(gun,metal,Vector3(0,-0.105,0.064),Vector3(0,0.015,0.096),0.010,0.010)
	tube(gun,orange,Vector3(0,-0.068,-0.01),Vector3(0,-0.006,0.011),0.009,0.014)
	cartridge = Node3D.new()
	cartridge.name = "DetachableWaterCell"
	gun.add_child(cartridge)
	cartridge.position = Vector3(0,0.244,0.036)
	tube(cartridge,glass,Vector3(0,0,-0.236),Vector3(0,0,0.221),0.091,0.091)
	water_level = tube(cartridge,fluid,Vector3(0,-0.005,-0.225),Vector3(0,-0.005,0.213),0.074,0.074)
	for z in [-0.241,0.213]:
		tube(cartridge,enamel,Vector3(0,0,z-0.017),Vector3(0,0,z+0.016),0.098,0.098)
	cartridge_caps(dark,metal,enamel,orange)
	for z in [-0.16,0.145]:
		tube(cartridge,dark,Vector3(0,0,z-0.011),Vector3(0,0,z+0.011),0.094,0.094)
	for side in [-1.0,1.0]:
		var x: float = side*0.100
		tube(gun,enamel,Vector3(x,0.109,-0.22),Vector3(x,0.109,0.24),0.011,0.011)
		for z in [-0.14,-0.087,-0.034]:
			tube(gun,orange,Vector3(x,0.035,z),Vector3(x,0.085,z+0.026),0.008,0.008)
		for z in [-0.21,0.184]:
			tube(gun,metal,Vector3(x-side*0.014,0.067,z),Vector3(x+side*0.004,0.067,z),0.012,0.012)
	pose(hero,0,0,0,-1,0,0)

const HandPose=preload("res://character/hand_pose.gd")

func unmount(hero: Node3D) -> void:
	if is_instance_valid(gun):
		gun.hide()
		gun.queue_free()
	gun = null
	if is_instance_valid(hero):
		for arm in hero.get_meta("arms"):
			arm[2].set_meta("wide_grip",0.)
			arm[2].get_node("Plunger").show()

func level(fraction: float) -> void:
	water_level.scale.z = lerpf(0.19,1.0,clampf(fraction,0.0,1.0))
	water_level.position.y = lerpf(-0.053,-0.005,clampf(fraction,0.0,1.0))

func muzzle() -> Vector3:
	return gun.to_global(Vector3(0.0,MUZZLE.y,MUZZLE.z+.16/STOCK_LENGTH) if installed_nozzle!="" else MUZZLE)

func set_nozzle(id: String) -> void:
	if not is_instance_valid(gun) or id==installed_nozzle: return
	installed_nozzle=id
	if is_instance_valid(attachment):
		attachment.hide()
		attachment.queue_free()
	attachment=Node3D.new()
	attachment.name="NozzleAssembly"
	gun.add_child(attachment)
	attachment.scale.z=1./STOCK_LENGTH
	attachment.position.z=MUZZLE.z*(1.-attachment.scale.z)
	var steel:=material("nozzle_steel","#54717a",0.75)
	var port:=material("port","#253639",0.54)
	var brass:=material("brass","#cb8f42",0.68)
	var core_color: String = {"F":"#ff7026","I":"#baf6ff","W":"#58f5ce","P":"#aad34c","L":"#cdacff"}.get(id,"#35d5e6")
	var fill:=material(id+"_fluid",core_color,0.18,0.68)
	water_level.material_override=fill
	var y:=MUZZLE.y
	match id:
		"P":
			tube(attachment,brass,Vector3(0,y,.63),Vector3(0,y,.85),.12,.17)
			tube(attachment,fill,Vector3(0,y,.85),Vector3(0,y,.96),.17,.13)
			cap_ring(attachment,steel,y,.96,.13,.018)
		"L":
			for side in [-1.,1.]:
				tube(attachment,brass,Vector3(side*.09,y,.67),Vector3(side*.13,y,.98),.038,.028)
				tube(attachment,fill,Vector3(side*.13,y,.98),Vector3(side*.09,y,1.04),.030,.012)
		"F":
			tube(attachment,steel,Vector3(0,y,0.65),Vector3(0,y,0.96),0.14,0.176)
			tube(attachment,port,Vector3(0,y,0.962),Vector3(0,y,0.972),0.153,0.15)
			for i in 8:
				var d:=Vector3(cos(TAU*i/8.0),sin(TAU*i/8.0),0)
				tube(attachment,brass,Vector3(0,y,0.61)+d*0.103,Vector3(0,y,0.96)+d*0.161,0.022,0.025)
			for i in 5:
				var d:=Vector3(cos(TAU*i/5.0),sin(TAU*i/5.0),0)
				tube(attachment,fill,Vector3(0,y,0.969)+d*0.077,Vector3(0,y,0.981)+d*0.077,0.032,0.026)
		"I":
			tube(attachment,port,Vector3(0,y,0.66),Vector3(0,y,0.91),0.13,0.069)
			for i in 6:
				var d:=Vector3(cos(TAU*i/6.0),sin(TAU*i/6.0),0)
				tube(attachment,steel,Vector3(0,y,0.61)+d*0.10,Vector3(0,y,0.89)+d*0.153,0.036,0.025)
				tube(attachment,fill,Vector3(0,y,0.89)+d*0.153,Vector3(0,y,1.05)+d*0.07,0.027,0.002)
		"W":
			for i in 3:
				var d:=Vector3(cos(TAU*i/3.0),sin(TAU*i/3.0),0)
				tube(attachment,steel,Vector3(0,y,0.58)+d*0.094,Vector3(0,y,1.01)+d*0.057,0.048,0.032)
				tube(attachment,fill,Vector3(0,y,0.75)+d*0.127,Vector3(0,y,0.985)+d*0.082,0.011,0.008)

func pose(hero: Node3D, pitch: float, ads: float, recoil: float, reload_progress: float, dash: float, control: float) -> void:
	if not is_instance_valid(gun):
		return
	var head := hero.get_meta("head_socket") as Node3D
	var t := maxf(0.0,reload_progress)
	var lift := smoothstep(0.06,0.28,t)*(1.0-smoothstep(0.72,0.94,t))
	var pull := smoothstep(0.20,0.39,t)*(1.0-smoothstep(0.65,0.79,t))
	var press := sin(clampf(inverse_lerp(0.71,0.91,t),0,1)*PI)
	var pitch_angle := clampf(pitch,-1.05,0.89)
	var dodging := float(hero.get_meta("dodge_phase",-1.0))
	var tuck := sin(PI*clampf(dodging,0,1))
	gun.rotation = Vector3(-pitch_angle-0.06*recoil-0.22*lift+0.53*dash+0.85*tuck,-0.48*lift+0.10*tuck,-0.53*lift+0.15*control)
	gun.position = Vector3(-0.187+0.074*lift, GUN_HEIGHT+0.094*ads+0.015*recoil-0.082*lift-0.105*dash, 0.177-0.077*recoil-0.053*ads)
	# Keep the jet origin fixed as the receiver sits farther from the chest.
	var orientation:=gun.basis.orthonormalized()
	gun.position+=orientation.z*MUZZLE.z*(1.-STOCK_LENGTH)
	cartridge.position = Vector3(0.0,0.244+0.18*pull-0.018*press,0.036-0.081*pull)
	cartridge.rotation.z = -0.39*pull
	var arms: Array = hero.get_meta("arms")
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var arm: Array = arms[i]
		var shoulder := arm[0] as Node3D
		var elbow := arm[1] as Node3D
		var wrist := arm[2] as Node3D
		var grip := Vector3(0,-0.116,-0.074) if i==0 else Vector3(0,-0.111,0.22)
		var grip_axis := HandPose.axis(side)
		wrist.set_meta("wide_grip",1.)
		var hand_basis := orientation*Basis(Quaternion(grip_axis,Vector3.UP))
		if i==1:
			var reach := smoothstep(0.01,0.23,t)*(1.0-smoothstep(0.77,0.96,t))
			grip = grip.lerp(cartridge.position+Vector3(0.072,0.016,0.006),reach)
			hand_basis = orientation*Basis(Quaternion(grip_axis,Vector3.UP.lerp(Vector3.BACK,reach).normalized()))
		var offset := HandPose.centre(side,1.)
		var target := gun.transform*grip-hand_basis*offset-shoulder.position
		var fore := Motion._bend_chain(shoulder,elbow,wrist,target,Vector3(side*0.70,-0.82,-0.32))
		wrist.basis = fore.inverse()*hand_basis
	if dodging < 0.0:
		head.rotation.x -= 0.35*pitch_angle+ads*0.07
		head.rotation.z += ads*0.045
