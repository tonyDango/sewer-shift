extends Node3D

const SHARD_CAP := 168
const RIPPLE_CAP := 18
const FOAM := Color("#fff2c5")
const WATER := Color("#94f8dd")
const GOLD := Color("#ffb757")

class Shard:
	var position := Vector3.ZERO
	var velocity := Vector3.ZERO
	var axis := Vector3.FORWARD
	var tint := Color.WHITE
	var age := 0.0
	var lifetime := 0.0
	var length := 0.0
	var width := 0.0
	var gravity := 0.0

class Ripple:
	var orientation := Basis.IDENTITY
	var position := Vector3.ZERO
	var tint := Color.WHITE
	var age := 0.0
	var lifetime := 0.0
	var spin := 0.0
	var radius := 0.0

var rng := RandomNumberGenerator.new()
var shards: Array[Shard] = []
var ripples: Array[Ripple] = []
var next_shard := 0
var next_ripple := 0
var shard_batch: MultiMesh
var ripple_batch: MultiMesh

func _ready() -> void:
	rng.randomize()
	for i in SHARD_CAP:
		shards.append(Shard.new())
	for i in RIPPLE_CAP:
		ripples.append(Ripple.new())
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	shard_batch = _batch(_shard_mesh(),material,SHARD_CAP)
	ripple_batch = _batch(_ripple_mesh(),material,RIPPLE_CAP)
	set_process(false)

func _batch(mesh: Mesh, material: Material, capacity: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	var field := MultiMeshInstance3D.new()
	field.multimesh = batch
	field.material_override = material
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(field)
	return batch

func _mesh(vertices: PackedVector3Array, faces: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _shard_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array([Vector3(0,0,-1),Vector3(1,0,0.12),
		Vector3(0,1,0.12),Vector3(-1,0,0.12),Vector3(0,-1,0.12),Vector3(0,0,0.78)])
	return _mesh(vertices,PackedInt32Array([0,1,2, 0,2,3, 0,3,4, 0,4,1,
		5,2,1, 5,3,2, 5,4,3, 5,1,4]))

func _ripple_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for arc in 4:
		for segment in 7:
			var t := float(segment)/6.0
			var angle := arc*PI*0.5 + t*1.22
			var spoke := Vector3(cos(angle),0,sin(angle))
			var inner_radius := 0.90 - sin(t*PI)*0.095
			vertices.append(spoke*inner_radius)
			vertices.append(spoke)
			if segment < 6:
				var i := arc*14 + segment*2
				indices.append_array(PackedInt32Array([i,i+1,i+2,i+1,i+3,i+2]))
	return _mesh(vertices,indices)

func impact(at: Vector3, direction: Vector3, lethal: bool, tint: Color, heavy: bool = false) -> void:
	if shard_batch == null:
		return
	var center := to_local(at)
	center.y = maxf(center.y,0.43)
	var along := global_transform.basis.inverse()*direction
	along.y = 0
	if along.length_squared() < 0.001:
		along = Vector3.FORWARD.rotated(Vector3.UP,rng.randf_range(0.0,TAU))
	along = along.normalized()
	var count := 10 if lethal else (7 if heavy else 4)
	var start_angle := rng.randf_range(0.0,TAU)
	var color := tint.lerp(WATER,0.32)
	if heavy or lethal:
		color = tint.lerp(GOLD,0.60)
	for i in count:
		var theta := start_angle + TAU*float(i)/count + rng.randf_range(-0.16,0.16)
		var radial := Vector3(cos(theta),0,sin(theta))
		var spread := radial + along*(0.2 if lethal else 0.62)
		var speed := rng.randf_range(1.9,3.1)*(1.40 if heavy or lethal else 1.0)
		var motion := spread*speed + Vector3.UP*rng.randf_range(1.2,3.7)
		var point := center + radial*rng.randf_range(0.04,0.15)
		var pigment := FOAM if i%4 == 0 else (WATER if lethal and i%3 == 0 else color)
		var life := rng.randf_range(0.20,0.32) + (0.13 if lethal else 0.0)
		_emit(point,motion,motion.normalized(),pigment,life,rng.randf_range(0.11,0.26),rng.randf_range(0.047,0.093),11.5)
	if heavy or lethal:
		_emit(center,Vector3.ZERO,Vector3(0.94,0.10,0.32).normalized(),FOAM,0.12,0.46,0.083,0.0)
		_emit(center,Vector3.ZERO,Vector3(-0.15,0.95,0.12).normalized(),FOAM,0.14,0.40,0.071,0.0)
		var r := ripples[next_ripple]
		next_ripple = (next_ripple+1)%RIPPLE_CAP
		r.age = 0.0
		r.orientation = Basis.IDENTITY
		r.position = Vector3(center.x,0.095+rng.randf_range(0,0.018),center.z)
		r.tint = color.lightened(0.14)
		r.lifetime = 0.31 if lethal else 0.23
		r.radius = 1.12 if lethal else 0.87
		r.spin = start_angle
	set_process(true)

func duel_contact(at: Vector3, incoming: Vector3, kind: String) -> void:
	if shard_batch == null:
		return
	var center := to_local(at)
	var along := (global_transform.basis.inverse() * incoming).slide(Vector3.UP).normalized()
	if along.length_squared() < 0.1:
		along = Vector3.FORWARD
	var tangent := along.cross(Vector3.UP).normalized()
	var tint := Color("#c8d0ce")
	var rays := 5
	var energy := 0.55
	match kind:
		"perfect_deflect":
			tint = Color("#ffc251")
			rays = 26
			energy = 1.35
		"boss_deflect":
			tint = Color("#82d7ff")
			rays = 21
			energy = 1.18
		"deflect":
			tint = Color("#eda366")
			rays = 11
			energy = 0.85
		"boss_break", "guard_break", "deathblow":
			tint = Color("#f48854") if kind == "guard_break" else Color("#ffd781")
			rays = 30 if kind == "deathblow" else 17
			energy = 1.55 if kind == "deathblow" else 1.04
	for i in rays:
		var angle := TAU*float(i)/rays + rng.randf_range(-0.10,0.10)
		var ray := (tangent*cos(angle)*1.22 + Vector3.UP*sin(angle) - along*rng.randf_range(-0.16,0.32)).normalized()
		var velocity := ray*rng.randf_range(3.4,7.1)*energy
		var pigment := tint.lerp(Color.WHITE,0.75 if i%4==0 else 0.05)
		_emit(center,velocity,ray,pigment,rng.randf_range(.12,.25),rng.randf_range(.08,.21)*energy,.018,5.6)
	if kind in ["perfect_deflect","boss_deflect","deathblow"]:
		# A pale expanding shock ring reads even when several swings overlap.
		_contact_ring(center,along,tint,.83*energy)
		var axis := (tangent + Vector3.UP*(0.24 if kind=="perfect_deflect" else -0.92)).normalized()
		_emit(center,Vector3.ZERO,axis,Color.WHITE,.085,.62*energy,.052,0.0)
		if kind == "boss_deflect":
			_emit(center,Vector3.ZERO,(tangent+Vector3.UP).normalized(),tint,.10,.44,.035,0.0)
	set_process(true)

func _contact_ring(at: Vector3, normal: Vector3, tint: Color, radius: float) -> void:
	var r := ripples[next_ripple]
	next_ripple = (next_ripple+1)%RIPPLE_CAP
	r.position = at
	r.orientation = Basis(Quaternion(Vector3.UP,normal))
	r.age = 0.0
	r.tint = tint
	r.lifetime = .22
	r.radius = radius
	r.spin = .28

func _emit(at: Vector3, velocity: Vector3, axis: Vector3, color: Color, duration: float, length: float, width: float, gravity: float) -> void:
	var s := shards[next_shard]
	next_shard = (next_shard+1)%SHARD_CAP
	s.position = at
	s.velocity = velocity
	s.axis = axis
	s.tint = color
	s.age = 0
	s.lifetime = duration
	s.length = length
	s.width = width
	s.gravity = gravity

func clear_effects() -> void:
	for s in shards:
		s.lifetime = 0
	for r in ripples:
		r.lifetime = 0
	if shard_batch != null:
		shard_batch.visible_instance_count = 0
		ripple_batch.visible_instance_count = 0
	set_process(false)

func _process(delta: float) -> void:
	var shown := 0
	for s in shards:
		if s.age >= s.lifetime:
			continue
		s.age += delta
		if s.age >= s.lifetime:
			continue
		var fraction := s.age/s.lifetime
		var remain := 1.0-fraction*fraction
		var point := s.position + s.velocity*s.age - Vector3.UP*(0.5*s.gravity*s.age*s.age)
		var axis := s.axis
		if s.gravity > 0:
			axis = (s.velocity - Vector3.UP*s.gravity*s.age).normalized()
		var top := Vector3.RIGHT if absf(axis.y)>0.97 else Vector3.UP
		var basis := Basis.looking_at(axis,top) * Basis.from_scale(Vector3(s.width,s.width,s.length)*remain)
		shard_batch.set_instance_transform(shown,Transform3D(basis,point))
		shard_batch.set_instance_color(shown,s.tint.lerp(FOAM,maxf(0.0,0.5-fraction*2.0)))
		shown += 1
	shard_batch.visible_instance_count = shown
	var rings := 0
	for r in ripples:
		if r.age >= r.lifetime:
			continue
		r.age += delta
		if r.age >= r.lifetime:
			continue
		var t := r.age/r.lifetime
		var radius := r.radius*(0.23+0.77*(1.0-pow(1.0-t,2)))
		var b := r.orientation * Basis(Vector3.UP,r.spin+t*0.18) * Basis.from_scale(Vector3(radius,1,radius))
		ripple_batch.set_instance_transform(rings,Transform3D(b,r.position))
		ripple_batch.set_instance_color(rings,r.tint.darkened(t*t*0.55))
		rings += 1
	ripple_batch.visible_instance_count = rings
	if shown+rings == 0:
		set_process(false)
