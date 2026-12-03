extends Node3D

# The pump floor stays clear inside radius 21. Machinery lives across the water channel.
var pieces: Dictionary = {}
var materials: Dictionary = {}
var meshes: Dictionary = {}
var water: ShaderMaterial
var rotors: Array[Node3D] = []
var pipe := Color("#507977")
var oxidized := Color("#9c694a")
var iron := Color("#293c41")
var brass := Color("#d49b57")
var mint := Color("#99e5ca")
var stone := Color("#687575")

func _ready() -> void:
	_light_pump_room()
	_floor_and_water()
	_walkway()
	_surface_channels()
	_outer_wall()
	_roof_structure()
	_inlet(0.0,3.65,"07","MAIN INTERCEPTOR")
	_inlet(deg_to_rad(-66),2.30,"B2","FILTER RETURN")
	_inlet(deg_to_rad(70),2.48,"C3","EAST RELIEF")
	_inlet(PI,2.76,"A1","OUTFALL BAY")
	_plant_room(-1.0)
	_plant_room(1.0)
	_flush()

func _light_pump_room() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#192e36")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b9cece")
	env.ambient_light_energy = 0.54
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var sunlight := DirectionalLight3D.new()
	sunlight.name = "InspectionFloods"
	sunlight.rotation_degrees = Vector3(-57,-35,0)
	sunlight.light_color = Color("#ffeada")
	sunlight.light_energy = 0.76
	sunlight.shadow_enabled = true
	sunlight.shadow_opacity = 0.65
	sunlight.directional_shadow_max_distance = 77.0
	sunlight.shadow_bias = 0.065
	add_child(sunlight)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-28,148,0)
	rim.light_color = Color("#88c6ce")
	rim.light_energy = 0.19
	add_child(rim)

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
	label.font_size = 52
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.no_depth_test = false
	label.transform = f*Transform3D(Basis.from_euler(rot),pos)
	add_child(label)

func _frame(a: float,radius: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,-a),Vector3(sin(a)*radius,0,-cos(a)*radius))

func _floor_and_water() -> void:
	var slab := Shader.new()
	slab.code = """
shader_type spatial;
render_mode cull_back;
varying vec3 wp;
float rand2(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p){vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);return mix(mix(rand2(i),rand2(i+vec2(1.,0.)),f.x),mix(rand2(i+vec2(0.,1.)),rand2(i+1.),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;
 vec2 tile=p/vec2(3.45,2.3); tile.x+=0.5*mod(floor(tile.y),2.);
 vec2 edge=(0.5-abs(fract(tile)-0.5))*vec2(3.45,2.3);
 float mortar=smoothstep(0.012,0.068,min(edge.x,edge.y));
 float cloud=noise2(p*0.31)*0.62+noise2(p*1.8)*0.30+noise2(p*9.)*0.08;
 float wet=smoothstep(0.37,0.85,noise2(p*0.42+noise2(p*1.4)));
 vec3 col=mix(vec3(0.081,0.111,0.124),vec3(0.146,0.180,0.181),cloud);
 col*=0.91+0.15*rand2(floor(tile));
 col=mix(col,col*vec3(0.65,0.83,0.84),wet*0.28);
 ALBEDO=mix(col*0.58,col,mortar);
 ROUGHNESS=mix(0.94,0.73,wet); METALLIC=0.01; SPECULAR=0.13;
}
"""
	var cement := ShaderMaterial.new()
	cement.shader = slab
	_save(_primitive("floor"),cement,Transform3D(Basis.IDENTITY.scaled(Vector3(43.0,0.74,43.0)),Vector3(0,-0.37,0)))
	var ripple := Shader.new()
	ripple.code = """
shader_type spatial;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;float t=TIME*0.72;
 float sw=sin(p.x*2.7+sin(p.y*2.1+t)*0.5+t)*0.6+sin(p.y*3.2+p.x*0.81-t)*0.4;
 float glint=smoothstep(0.7,0.99,sw)*0.40;
 ALBEDO=mix(vec3(0.024,0.125,0.12),vec3(0.15,0.43,0.35),glint+0.12);
 EMISSION=vec3(0.008,0.035,0.026)*(1.+glint*1.9);ROUGHNESS=0.27;METALLIC=0.18;
}
"""
	water = ShaderMaterial.new()
	water.shader = ripple
	_save(_primitive("floor"),water,Transform3D(Basis.IDENTITY.scaled(Vector3(66,0.24,66)),Vector3(0,-1.05,0)))

func _walkway() -> void:
	var faded := Color("#a59a68")
	var trench := Color("#344343")
	# Segmented curbs and alternating reflectors wrap the wharf edge.
	for i in 96:
		var a := TAU*i/96.0
		var f := _frame(a,21.02)
		_at("cube",stone.lerp(iron,0.23+0.055*(i%4)),Vector3(0,0.063,0),Vector3(1.33,0.14,0.75),Vector3.ZERO,f)
		_at("cube",faded if i%3 else trench,Vector3(0,0.143,0.15),Vector3(1.15,0.018,0.126),Vector3.ZERO,f)
		if i%4 == 0:
			_at("cube",iron,Vector3(0,0.24,-0.3),Vector3(0.25,0.35,0.23),Vector3.ZERO,f)
			_at("cube",brass,Vector3(0,0.47,-0.3),Vector3(0.104,0.40,0.104),Vector3.ZERO,f)
			_at("cube",mint,Vector3(0,0.68,-0.3),Vector3(0.14,0.105,0.14),Vector3.ZERO,f,0.52)
	# A service grate and cast-iron hub mark the center. All tops sit below the actor's feet.
	_at("drum",iron,Vector3(0,0.008,0),Vector3(4.38,0.033,4.38))
	_at("ring",oxidized,Vector3(0,0.029,0),Vector3(4.34,0.37,4.34))
	_at("ring",pipe.darkened(0.12),Vector3(0,0.039,0),Vector3(3.86,0.27,3.86))
	for row in range(-7,8):
		var z := float(row)*0.213
		var width := 2.0*sqrt(maxf(0.01,1.7*1.7-z*z))
		_at("cube",stone.darkened(0.36),Vector3(0,0.044,z),Vector3(width,0.05,0.088))
	_at("drum",oxidized,Vector3(0,0.078,0),Vector3(0.73,0.08,0.73))
	for i in 12:
		var a := TAU*i/12.0
		_at("drum",brass,Vector3(cos(a)*2.037,0.047,sin(a)*2.037),Vector3(0.083,0.043,0.083))
	for n in 4:
		var f := _frame(TAU*n/4.0,11.5)
		for side in [-1.0,1.0]:
			var x: float = side*4.82
			_at("cube",trench,Vector3(x,0.013,0),Vector3(0.84,0.039,3.3),Vector3.ZERO,f)
			for rib in 13:
				_at("cube",stone.darkened(0.29),Vector3(x,0.036,-1.52+rib*0.25),Vector3(0.72,0.035,0.092),Vector3.ZERO,f)
			for mark in 4:
				var offset := -1.125+mark*0.75
				_at("cube",faded,Vector3(x+side*0.71,0.013,offset),Vector3(0.097,0.019,0.58),Vector3.ZERO,f)
		var g := _frame(TAU*n/4.0,17.9)
		for side in [-1.0,1.0]:
			_at("cube",faded,Vector3(side*0.344,0.013,-0.63),Vector3(0.195,0.02,1.112),Vector3(0,side*0.686,0),g)
		_label(["N / 07","E / 03","S / 01","W / 02"][n],Vector3(0,0.021,1.24),0.012,Color("#a0a18a"),Vector3(-PI/2,0,0),g)
	_label("PUMP   07",Vector3(0,0.022,4.45),0.024,Color("#b2a682"),Vector3(-PI/2,0,0))
	_label("MUNICIPAL   DRAINAGE",Vector3(0,0.023,5.40),0.009,Color("#929b8a"),Vector3(-PI/2,0,0))

func _surface_channels() -> void:
	# Shallow cast-iron gratings cross the pump floor. Water moves directly below the ribs.
	for axis in 2:
		var shift := -6.80 if axis == 0 else -4.75
		var length := sqrt(20.6*20.6-shift*shift)*2.0
		var center := Vector3(shift,0,0) if axis == 0 else Vector3(0,0,shift)
		var f := Transform3D(Basis(Vector3.UP,0.0 if axis == 0 else PI/2),center)
		_at("cube",Color("#293a3c"),Vector3(0,0.010,0),Vector3(0.825,0.026,length),Vector3.ZERO,f)
		_save(_primitive("cube"),water,f*Transform3D(Basis.from_scale(Vector3(0.657,0.015,length)),Vector3(0,0.029,0)))
		for side in [-1.0,1.0]:
			_at("cube",Color("#637370"),Vector3(side*0.383,0.045,0),Vector3(0.077,0.05,length),Vector3.ZERO,f)
		_at("cube",Color("#3b4d50"),Vector3(0,0.048,0),Vector3(0.065,0.046,length),Vector3.ZERO,f)
		var count := ceili(length/0.25)
		for idx in count:
			var z := (float(idx)+0.5)/count*length-length*0.5
			var joint := idx%9 == 0
			var metal := Color("#69736a") if joint else Color("#4e605f")
			_at("cube",metal,Vector3(0,0.057+axis*0.002,z),Vector3(0.725,0.048,0.115 if joint else 0.068),Vector3.ZERO,f)
		for idx in 7:
			var z := (idx-3)*4.9
			_at("cube",Color("#ab945b"),Vector3(-0.59,0.017,z),Vector3(0.078,0.025,0.49),Vector3.ZERO,f)
	var hatch := Transform3D(Basis(Vector3.UP,-0.20),Vector3(6.0,0,4.63))
	_at("cube",Color("#364b4d"),Vector3(0,0.012,0),Vector3(1.98,0.06,1.30),Vector3.ZERO,hatch)
	_at("cube",Color("#5c6c67"),Vector3(0,0.048,0),Vector3(1.81,0.04,1.13),Vector3.ZERO,hatch)
	for j in 5:
		_at("cube",Color("#758077"),Vector3(0.36,0.076,(j-2)*0.19),Vector3(0.71,0.024,0.063),Vector3.ZERO,hatch)
	_label("V–8",Vector3(-0.43,0.078,0),0.010,Color("#d2b580"),Vector3(-PI/2,0,0),hatch)

func _masonry_material(shade: Color) -> ShaderMaterial:
	var key := "masonry_" + shade.to_html()
	if not materials.has(key):
		var stone_material := ShaderMaterial.new()
		stone_material.shader = preload("res://pump_masonry.gdshader")
		stone_material.set_shader_parameter("base_color", shade)
		materials[key] = stone_material
	return materials[key]

func _outer_wall() -> void:
	var block_a := Color("#45585a")
	var block_b := Color("#536362")
	var grime := Color("#42585c")
	for i in 72:
		var angle := TAU*i/72.0
		var f := _frame(angle,28.49)
		var height := 10.6
		var step_height := height/7.0
		for row in 7:
			var off := 0.21 if row%2 else -0.21
			var tint := block_a.lerp(block_b,float((i*11+row*7)%9)/10.0)
			var size := Vector3(2.44,step_height-0.052,0.62)
			var position_in_wall := Vector3(off,-1.27+(row+0.5)*step_height,0)
			_save(_primitive("cube"),_masonry_material(tint),f*Transform3D(Basis.IDENTITY.scaled(size),position_in_wall))
		_at("cube",grime,Vector3(0,height-1.19,0),Vector3(2.53,0.24,0.87),Vector3.ZERO,f)
		if i%3 == 0:
			_at("cube",grime,Vector3(0,height*0.5-1.22,0.26),Vector3(0.35,height+0.21,0.73),Vector3.ZERO,f)
			if i%6 == 0:
				_at("cube",iron,Vector3(0,5.73,0.78),Vector3(0.54,0.66,0.32),Vector3.ZERO,f)
				_at("cube",Color("#ffce7e"),Vector3(0,height-1.64,0.993),Vector3(0.38,0.37,0.12),Vector3.ZERO,f,1.45)
	# Paired utility mains continue around the whole chamber.
	for n in 2:
		for i in 72:
			var a := TAU*i/72.0
			var b := TAU*(i+1)/72.0
			var v := _frame(a,27.75-n*0.38).origin
			var w := _frame(b,27.75-n*0.38).origin
			v.y = 3.10-0.57*n
			w.y = 3.10-0.57*n
			_beam(v,w,0.45-0.17*n,pipe if n == 0 else oxidized)
			if i%2 == 0:
				var tangent := (w-v).normalized()
				_beam(v-tangent*0.096,v+tangent*0.096,0.551-0.17*n,iron)

func _roof_structure() -> void:
	var roof := MeshInstance3D.new()
	roof.name = "VaultCeiling"
	roof.mesh = _primitive("floor")
	roof.material_override = _material(Color("#24383a"))
	roof.position.y = 9.53
	roof.scale = Vector3(58.0,0.42,58.0)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roof)
	var beam := Color("#354d50")
	var joint := Color("#23373b")
	var lamp := Color("#b8e3d4")
	for i in range(-3,4):
		var x := float(i)*7.15
		var half_span := sqrt(28.1*28.1-x*x)
		_at("cube",beam,Vector3(x,9.0,0),Vector3(0.23,0.53,half_span*2.0))
		_at("cube",joint,Vector3(x,8.75,0),Vector3(0.52,0.10,half_span*2.0))
		for j in range(-2,3):
			var z := float(j)*7.9 + (1.1 if i%2 else 0.0)
			if absf(z)>half_span-1.9:
				continue
			_at("cube",iron,Vector3(x,8.62,z),Vector3(0.64,0.18,2.6))
			_at("cube",lamp,Vector3(x,8.51,z),Vector3(0.39,0.045,2.31),Vector3.ZERO,Transform3D.IDENTITY,0.75)
	for i in 4:
		var z := -17.5+float(i)*11.1
		var half_span := sqrt(28.0*28.0-z*z)
		_beam(Vector3(-half_span,8.28,z),Vector3(half_span,8.28,z),0.23,pipe.darkened(0.17))
		for j in range(-4,5):
			var x := float(j)*5.3
			if absf(x) < half_span-0.25:
				_beam(Vector3(x-0.07,8.28,z),Vector3(x+0.07,8.28,z),0.31,iron)

func _inlet(a: float, r: float, number: String, title: String) -> void:
	var f := _frame(a,26.61)
	var center := Vector3(0,r*0.504,0)
	# Filled aperture, receding rim, stone arch blocks, bars, and a spinning extraction fan.
	_at("drum",Color("#17282a"),center,Vector3(r*1.93,0.27,r*1.93),Vector3(PI/2,0,0),f)
	_at("ring",iron,center+Vector3(0,0,0.18),Vector3(r*2.20,r*1.62,r*2.20),Vector3(PI/2,0,0),f)
	_at("ring",oxidized,center+Vector3(0,0,0.33),Vector3(r*2.063,r*0.71,r*2.063),Vector3(PI/2,0,0),f)
	_at("ring",Color("#6c807a"),center+Vector3(0,0,0.365),Vector3(r*1.91,r*0.43,r*1.91),Vector3(PI/2,0,0),f)
	for j in 17:
		var t := PI*j/16.0
		var point := center+Vector3(cos(t)*r*1.151,sin(t)*r*1.151,0)
		_at("cube",stone.lightened(0.055*((j*7)%4)),point,Vector3(r*0.255,r*0.182,r*0.34),Vector3(0,0,t),f)
	for s in [-1.0,1.0]:
		var x: float = s*r*1.16
		_at("cube",stone,Vector3(x,center.y-1.16,0),Vector3(r*0.245,2.6,r*0.34),Vector3.ZERO,f)
		_at("cube",iron,Vector3(x,center.y+0.25,0.42),Vector3(0.392,0.92,0.25),Vector3.ZERO,f)
		_at("cube",Color("#ffb663"),Vector3(x,center.y+0.25,0.59),Vector3(0.203,0.676,0.096),Vector3.ZERO,f,1.58)
	var rotor := Node3D.new()
	rotor.transform = f*Transform3D(Basis.IDENTITY,center+Vector3(0,0,0.235))
	add_child(rotor)
	rotors.append(rotor)
	for j in 7:
		var theta := TAU*j/7.0
		var blade := MeshInstance3D.new()
		blade.mesh = _primitive("cube")
		blade.material_override = _material(Color("#345357"))
		blade.transform = Transform3D(Basis(Vector3.BACK,theta-0.21).scaled_local(Vector3(r*0.821,r*0.17,0.067)),Vector3(cos(theta)*r*0.418,sin(theta)*r*0.418,0))
		rotor.add_child(blade)
	_at("drum",iron,center+Vector3(0,0,0.41),Vector3(r*0.353,0.31,r*0.353),Vector3(PI/2,0,0),f)
	for j in range(-3,4):
		var x := r*j*0.235
		var y := sqrt(maxf(0.0,r*r*0.81-x*x))
		_beam(center+Vector3(x,-y,0.49),center+Vector3(x,y,0.49),0.073,faded_metal(),f)
	var plate_y := center.y+r*1.31
	_at("cube",iron,Vector3(0,plate_y,0),Vector3(r*1.75,1.01,0.32),Vector3.ZERO,f)
	_at("cube",oxidized,Vector3(-r*0.806,plate_y,0.196),Vector3(0.15,0.742,0.06),Vector3.ZERO,f)
	_label(title,Vector3(0,plate_y+0.130,0.207),0.014 if r>3.0 else 0.009,Color("#f2d7a3"),Vector3.ZERO,f)
	_label("DRAINAGE   /   "+number,Vector3(0,plate_y-0.249,0.207),0.0067,Color("#b8d1c6"),Vector3.ZERO,f)
	# Narrow service bridges reach the sluice from the floor edge.
	for side in [-1.0,1.0]:
		var x: float = side*r*1.44
		_at("cube",iron,Vector3(x,0.08,3.27),Vector3(0.88,0.24,4.88),Vector3.ZERO,f)
		for slat in 13:
			_at("cube",stone,Vector3(x,0.24,1.05+slat*0.366),Vector3(0.871,0.09,0.19),Vector3.ZERO,f)
		for end in [1.18,5.32]:
			_beam(Vector3(x+side*0.38,0.24,end),Vector3(x+side*0.38,1.13,end),0.083,brass,f)
		_beam(Vector3(x+side*0.38,1.13,1.18),Vector3(x+side*0.38,1.13,5.32),0.086,brass,f)

func faded_metal() -> Color:
	return Color("#616e68")

func _plant_room(s: float) -> void:
	var f := _frame(deg_to_rad(s*34),26.2)
	for i in 3:
		var x := float(i-1)*1.91
		var top := 3.19+0.21*(i%2)
		_at("drum",pipe,Vector3(x,1.21,0),Vector3(1.35,top+1.22,1.35),Vector3.ZERO,f)
		_at("ball",pipe,Vector3(x,top+0.01,0),Vector3(1.40,0.65,1.40),Vector3.ZERO,f)
		for h in [0.11,2.55]:
			_at("drum",iron,Vector3(x,h,0),Vector3(1.48,0.14,1.48),Vector3.ZERO,f)
		_beam(Vector3(x,0.41,0.29),Vector3(x,0.41,1.32),0.43,oxidized,f)
		_at("drum",iron,Vector3(x,0.41,1.19),Vector3(0.64,0.16,0.64),Vector3(PI/2,0,0),f)
		_at("ring",Color("#c6683e"),Vector3(x,0.41,1.39),Vector3(0.77,1.26,0.77),Vector3(PI/2,0,0),f)
		for j in 3:
			var theta := PI*j/3
			var axis := Vector3(cos(theta),sin(theta),0)*0.34
			_beam(Vector3(x,0.41,1.39)-axis,Vector3(x,0.41,1.39)+axis,0.057,oxidized,f)
		_label(str(4+i),Vector3(x,1.62,0.693),0.018,Color("#e3cf95"),Vector3.ZERO,f)
	_beam(Vector3(-2.77,3.57,0.0),Vector3(2.77,3.57,0.0),0.36,iron,f)

func _process(delta: float) -> void:
	for rotor in rotors:
		rotor.rotate_object_local(Vector3.BACK, delta*0.19)
