extends Node3D

const AQUA := Color("#40dbe9")
const PEARL := Color("#dbfff6")
const PALE := Color("#92ffdc")
var drops: MultiMesh
var seeds: Array[Dictionary] = []
var beam: Node3D
var sheath: MeshInstance3D
var core: MeshInstance3D
var halo: MeshInstance3D
var tip: MeshInstance3D
var flashes: Array[Dictionary] = []
var bonds: Array[Dictionary] = []
var audio_slots: Array[AudioStreamPlayer] = []
var next_slot := 0
const CONTACT := {
	"P":[preload("res://audio/contact_p0.wav"),preload("res://audio/contact_p1.wav")],
	"L":[preload("res://audio/contact_l0.wav"),preload("res://audio/contact_l1.wav")],
	"F":[preload("res://audio/contact_f0.wav"),preload("res://audio/contact_f1.wav")],
	"I":[preload("res://audio/contact_i0.wav"),preload("res://audio/contact_i1.wav")],
	"W":[preload("res://audio/contact_w0.wav"),preload("res://audio/contact_w1.wav")],
}
const BREAK_HIT = preload("res://audio/water_break.wav")
var hit_voices: Array[AudioStreamPlayer] = []
var break_voice: AudioStreamPlayer
var hit_slot := 0
var hit_variant := 0
var contact_gap := 0.0
var burst_gap := 0.0
var laser_contact_gap := 0.0
var laser_voice: AudioStreamPlayer
var pulse_shape := CylinderMesh.new()
var drop_shape := SphereMesh.new()
var ring_shape := TorusMesh.new()
var beam_materials: Array[ShaderMaterial] = []
var core_mat := StandardMaterial3D.new()
var water_mat := StandardMaterial3D.new()
var foam_mat := StandardMaterial3D.new()
var electric_mat := StandardMaterial3D.new()
var rng := RandomNumberGenerator.new()
const WATER_SHOTS := [preload("res://audio/water_shot.wav"),preload("res://audio/water_shot_b.wav"),preload("res://audio/water_shot_c.wav")]
const AUDIO := {
	"reload":preload("res://audio/water_reload.wav"), "lock":preload("res://audio/water_lock.wav"),
	"dash":preload("res://audio/water_dash.wav"), "control":preload("res://audio/water_control.wav"), "overdrive":preload("res://audio/water_overdrive.wav"),
	"flame":preload("res://audio/flame.wav"), "frost":preload("res://audio/frost.wav"), "rail":preload("res://audio/rail.wav"),
	"arc":preload("res://audio/arc.wav"), "blast":preload("res://audio/blast.wav"), "shatter":preload("res://audio/shatter.wav")
}
const SHOT_VOLUME := {"shot":-11.0,"flame":-13.3,"frost":-12.2,"rail":-9.0,"arc":-12.0,"blast":-11.0,"shatter":-10.0}
var water_sample := 0

func _ready() -> void:
	rng.randomize()
	pulse_shape.height = 1.0
	pulse_shape.top_radius = 0.5
	pulse_shape.bottom_radius = 0.5
	pulse_shape.radial_segments = 16
	pulse_shape.rings = 1
	drop_shape.radius = 0.5
	drop_shape.height = 1
	drop_shape.radial_segments = 8
	drop_shape.rings = 4
	ring_shape.inner_radius = 0.37
	ring_shape.outer_radius = 0.5
	ring_shape.rings = 32
	ring_shape.ring_segments = 6
	for entry in [[core_mat,PEARL,0.88,1.2],[water_mat,AQUA,0.75,0.95],[foam_mat,PALE,0.84,0.38],[electric_mat,Color("#f1ef7a"),0.96,1.4]]:
		var mat := entry[0] as StandardMaterial3D
		var tint: Color = entry[1]
		mat.albedo_color = Color(tint,entry[2])
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = entry[3]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	drops = MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_colors = true
	drops.mesh = drop_shape
	drops.instance_count = 256
	drops.visible_instance_count = 0
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = drops
	var droplets := StandardMaterial3D.new()
	droplets.albedo_color = Color.WHITE
	droplets.vertex_color_use_as_albedo = true
	droplets.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	batch.material_override = droplets
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	beam = Node3D.new()
	beam.name = "OverdriveBeam"
	add_child(beam)
	var flux := CylinderMesh.new()
	flux.height = 1.0
	flux.top_radius = 0.5
	flux.bottom_radius = 0.5
	flux.radial_segments = 32
	flux.rings = 64
	for tint in [Color("#16cee9a0"),Color("#a8fff9e0"),Color("#339df04d")]:
		var coat := ShaderMaterial.new()
		coat.shader = preload("res://water_beam.gdshader")
		coat.set_shader_parameter("tint",tint)
		coat.set_shader_parameter("coat",float(tint.a))
		beam_materials.append(coat)
	sheath = _mesh(beam,flux,beam_materials[0])
	core = _mesh(beam,flux,beam_materials[1])
	halo = _mesh(beam,flux,beam_materials[2])
	tip = _mesh(beam,drop_shape,core_mat)
	beam.hide()
	if DisplayServer.get_name() != "headless":
		for i in 6:
			var voice := AudioStreamPlayer.new()
			add_child(voice)
			audio_slots.append(voice)
		for i in 2:
			var contact_voice := AudioStreamPlayer.new()
			contact_voice.name = "BodyHit%d" % (i+1)
			add_child(contact_voice)
			hit_voices.append(contact_voice)
		break_voice = AudioStreamPlayer.new()
		break_voice.name = "WaterBreak"
		break_voice.stream = BREAK_HIT
		add_child(break_voice)
		laser_voice = AudioStreamPlayer.new()
		add_child(laser_voice)
		var stream: AudioStreamWAV = preload("res://audio/water_beam.wav").duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
		laser_voice.stream = stream
		laser_voice.volume_db = -12

func sound(id: String) -> void:
	if audio_slots.is_empty():
		return
	var voice := audio_slots[next_slot]
	next_slot = (next_slot+1)%audio_slots.size()
	if id == "shot":
		water_sample = (water_sample + rng.randi_range(1,2)) % WATER_SHOTS.size()
		voice.stream = WATER_SHOTS[water_sample]
	else:
		voice.stream = AUDIO[id]
	voice.pitch_scale = rng.randf_range(0.97,1.04)
	voice.volume_db = float(SHOT_VOLUME.get(id,-7.0))
	voice.play()

func confirm_hit(lethal: bool, sustained: bool,element: String="W") -> void:
	if hit_voices.is_empty():
		return
	if lethal:
		if burst_gap>0.0:
			return
		burst_gap = 0.09
		contact_gap = 0.0
		laser_contact_gap = 0.0
		break_voice.volume_db = -12.0
		break_voice.pitch_scale = rng.randf_range(0.97,1.025)
		break_voice.play()
	if (contact_gap>0.0 and not sustained) or (sustained and laser_contact_gap>0.0):
		return
	if sustained: laser_contact_gap=.20
	else: contact_gap=.065
	var voice := hit_voices[hit_slot]
	hit_slot = 1-hit_slot
	hit_variant = 1-hit_variant
	voice.stream = CONTACT.get(element,CONTACT.W)[hit_variant]
	voice.volume_db = -10.0 if sustained else -7.5
	voice.pitch_scale = rng.randf_range(0.982,1.025)
	voice.play()

func suspend_audio() -> void:
	stop_beam()
	for voice in audio_slots:
		voice.stop()
	for voice in hit_voices:
		voice.stop()
	if is_instance_valid(break_voice):
		break_voice.stop()

func _exit_tree() -> void:
	for voice in audio_slots + hit_voices:
		voice.stop()
		voice.stream = null
	for voice in [laser_voice,break_voice]:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null

func _mesh(parent: Node3D, shape: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _link(node: MeshInstance3D,a: Vector3,b: Vector3,width: float) -> void:
	var d := b-a
	node.position = (a+b)*0.5
	node.quaternion = Quaternion(Vector3.UP,d.normalized() if d.length_squared()>0.000001 else Vector3.UP)
	node.scale = Vector3(width,maxf(0.008,d.length()),width)

func _drop(at: Vector3, velocity: Vector3, radius: float, color: Color, lifetime: float) -> void:
	if seeds.size()>=drops.instance_count:
		seeds.pop_front()
	seeds.append({"p":at,"v":velocity,"r":radius,"c":color,"life":lifetime,"max":lifetime})

func spray(at: Vector3, axis: Vector3, power: float, count: int) -> void:
	for i in count:
		var scatter := Vector3(rng.randf_range(-1.0,1.0),rng.randf_range(-0.28,1.1),rng.randf_range(-1.0,1.0))
		var velocity := (axis*0.72+scatter).normalized()*rng.randf_range(1.5,4.6)*power
		_drop(at,velocity,rng.randf_range(0.029,0.078)*power,PEARL.lerp(AQUA,rng.randf()),rng.randf_range(0.13,0.31))

func body_splash(at: Vector3, normal: Vector3, lethal: bool) -> void:
	# A crown of opaque water and mud flecks marks the actual struck surface.
	var across := normal.cross(Vector3.UP)
	if across.length_squared()<0.01:
		across = normal.cross(Vector3.RIGHT)
	across = across.normalized()
	var along := normal.cross(across)
	var count := 14 if lethal else 9
	var spin := rng.randf()*TAU
	for i in count:
		var angle := spin+TAU*float(i)/float(count)
		var tangent := across*cos(angle)+along*sin(angle)
		var outward := (normal*rng.randf_range(0.35,0.85)+tangent).normalized()
		var tint := Color("#b39756") if i%3==0 else PEARL.lerp(AQUA,rng.randf()*0.68)
		_drop(at+normal*0.023,outward*rng.randf_range(2.4,4.9),rng.randf_range(0.040,0.089),tint,rng.randf_range(0.11,0.25))

func pulse(a: Vector3,b: Vector3,foam := false) -> void:
	var flow:=preload("res://pressure_surface.gd")
	var jet:=_mesh(self,flow.shape("jet"),flow.paint("jet",PALE if foam else AQUA))
	var head := _mesh(self,drop_shape,core_mat)
	var inner := _mesh(self,pulse_shape,core_mat)
	var state := {"jet":jet,"head":head,"inner":inner,"a":a,"b":b,"age":0.0,"width":0.31 if foam else 0.14,"time":clampf(a.distance_to(b)/125.0,0.045,0.23),"foam":foam}
	flashes.append(state)
	_draw_pulse(state)
	spray(a,a.direction_to(b),.94 if foam else .63,7 if foam else 4)
	if foam and a.distance_squared_to(b)>.01:
		var axis:=a.direction_to(b)
		var side:=axis.cross(Vector3.UP)
		if side.length_squared()<.001: side=axis.cross(Vector3.RIGHT)
		side=side.normalized()
		for i in 7:
			var radial:=side.rotated(axis,i*TAU/7.)
			_drop(a+axis*.31+radial*.10,axis*(7.+i*.56)+radial*1.9,.065,PALE,.22)

func _draw_pulse(f: Dictionary) -> void:
	var d: Vector3 = f.b-f.a
	var front := clampf(float(f.age)/float(f.time),0.008,1.0)
	var back := clampf((float(f.age)-0.048)/float(f.time),0.0,1.0)
	var end: Vector3 = f.a+d*front
	var start: Vector3 = f.a+d*back
	_link(f.jet,start,end,float(f.width))
	_link(f.inner,start.lerp(end,0.19),end,float(f.width)*0.40)
	f.head.position = end
	f.head.scale = Vector3.ONE*float(f.width)*1.43

func bind_target(body: Node3D, radius: float, duration: float) -> void:
	var bundle := Node3D.new()
	add_child(bundle)
	for j in 3:
		var hoop := _mesh(bundle,ring_shape,foam_mat if j%2==0 else water_mat)
		hoop.position.y = radius*(0.42+j*0.61)
		hoop.rotation = Vector3(0.11*j,0.0,(j-1)*0.21)
		hoop.scale = Vector3(2.24*radius,0.34*radius,2.24*radius)
	bonds.append({"n":bundle,"body":weakref(body),"left":duration,"max":duration})

func show_mark(body: Node3D, radius: float, duration: float) -> void:
	for bond in bonds:
		if bond.get("mark", false) and bond.body.get_ref() == body:
			bond.left = maxf(bond.left, duration)
			return
	var indicator := Node3D.new()
	add_child(indicator)
	indicator.position = body.global_position
	for i in 3:
		var stud := _mesh(indicator, drop_shape, electric_mat)
		var angle := i * TAU / 3.0
		stud.position = Vector3(cos(angle) * radius * 0.62, radius * 1.8, sin(angle) * radius * 0.62)
		stud.scale = Vector3(0.13, 0.32, 0.13)
	var ring := _mesh(indicator, ring_shape, electric_mat)
	ring.position.y = radius * 1.8
	ring.scale = Vector3(radius * 1.45, 0.15, radius * 1.45)
	bonds.append({"n":indicator, "body":weakref(body), "left":duration, "mark":true})

func arc_link(a: Vector3, b: Vector3) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var aside := (b-a).cross(Vector3.UP).normalized() * 0.25
	var path := [a, a.lerp(b, 0.32) + aside + Vector3.UP * 0.2, a.lerp(b, 0.66) - aside, b]
	for i in 3:
		var filament := _mesh(holder, pulse_shape, electric_mat)
		_link(filament, path[i], path[i + 1], 0.075)
	for i in [1,2]:
		var mid:Vector3=path[i]
		var lateral:Vector3=aside*(1. if i==1 else -1.)*clampf(a.distance_to(b),1.,5.)
		var fork:=mid.lerp(b,.21)+lateral
		_link(_mesh(holder,pulse_shape,electric_mat),mid,fork,.046)
		_link(_mesh(holder,pulse_shape,electric_mat),fork,fork+(b-a)*.09-lateral*.24,.027)
	var tween := holder.create_tween()
	tween.tween_interval(0.105)
	tween.tween_callback(holder.queue_free)

func beam_live(a: Vector3,b: Vector3,width: float,phase: float) -> void:
	beam.show()
	var bore := width*(1.0+0.055*sin(phase*47.0))
	_link(sheath,a,b,bore)
	_link(core,a,b,bore*0.48)
	_link(halo,a,b,bore*1.50)
	tip.position = a
	tip.scale = Vector3.ONE*bore*0.17
	for mat in beam_materials:
		mat.set_shader_parameter("span",a.distance_to(b))
		mat.set_shader_parameter("clock_time",phase)
	if is_instance_valid(laser_voice) and not laser_voice.playing:
		laser_voice.play()

func stop_beam() -> void:
	if is_instance_valid(beam):
		beam.hide()
	if is_instance_valid(laser_voice):
		laser_voice.stop()

func tick(dt: float) -> void:
	contact_gap = maxf(0.0,contact_gap-dt)
	burst_gap = maxf(0.0,burst_gap-dt)
	laser_contact_gap = maxf(0.0,laser_contact_gap-dt)
	for i in range(flashes.size()-1,-1,-1):
		var f := flashes[i]
		f.age += dt
		if f.age>=f.time+0.05:
			f.jet.queue_free()
			f.head.queue_free()
			f.inner.queue_free()
			flashes.remove_at(i)
		else:
			_draw_pulse(f)
	for i in range(bonds.size()-1,-1,-1):
		var bond := bonds[i]
		bond.left -= dt
		var body: Node3D = bond.body.get_ref()
		if not is_instance_valid(body) or bond.left<=0.0:
			bond.n.queue_free()
			bonds.remove_at(i)
		else:
			bond.n.position = body.global_position
			bond.n.rotation.y += dt*3.3
			var fade := clampf(float(bond.left)*4.0,0.04,1.0)
			bond.n.scale = Vector3.ONE*(0.89+fade*0.11)
	for i in range(seeds.size()-1,-1,-1):
		var s := seeds[i]
		s.life -= dt
		if s.life<=0.0:
			seeds.remove_at(i)
			continue
		s.v += Vector3.DOWN*8.3*dt
		s.p += s.v*dt
	drops.visible_instance_count = seeds.size()
	for i in seeds.size():
		var s := seeds[i]
		var fraction := clampf(float(s.life)/float(s.max),0.01,1.0)
		var heading: Vector3 = s.v
		var rot := Basis(Quaternion(Vector3.UP,heading.normalized()))
		var r: float = s.r*sqrt(fraction)
		drops.set_instance_transform(i,Transform3D(rot*Basis.from_scale(Vector3(r,1.8*r,r)),s.p))
		drops.set_instance_color(i,s.c)
