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
		r.position = Vector3(center.x,0.095+rng.randf_range(0,0.018),center.z)
		r.tint = color.lightened(0.14)
		r.lifetime = 0.31 if lethal else 0.23
		r.radius = 1.12 if lethal else 0.87
		r.spin = start_angle
	set_process(true)

func clash(at: Vector3, incoming: Vector3) -> void:
	if shard_batch == null:
		return
	var center := to_local(at)
	var normal := incoming.slide(Vector3.UP).normalized()
	if normal.length_squared()<0.2:
		normal = Vector3.FORWARD
	var fan := normal.cross(Vector3.UP).normalized()
	for i in 24:
		var angle := TAU*i/24.0+rng.randf_range(-0.12,0.12)
		var ray := (fan*cos(angle)*1.30+Vector3.UP*sin(angle)*0.92-normal*rng.randf_range(-0.15,0.44)).normalized()
		var speed := rng.randf_range(3.9,8.0)
		var tint := Color("#fff6c4") if i%3==0 else (Color("#ffae36") if i%3==1 else Color("#ff722b"))
		_emit(center,ray*speed,ray,tint,rng.randf_range(0.12,0.32),rng.randf_range(0.15,0.39),rng.randf_range(0.013,0.033),6.8)
	for i in 4:
		var axis := (fan*(1.0 if i%2==0 else -1.0)+Vector3.UP*(0.47 if i<2 else -0.82)).normalized()
		_emit(center+axis*0.26,Vector3.ZERO,axis,Color("#fff4ca"),0.082,0.46,0.039,0.0)
	_emit(center,Vector3.ZERO,Vector3.UP,Color.WHITE,0.082,0.24,0.13,0.0)
	set_process(true)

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
		var b := Basis(Vector3.UP,r.spin+t*0.18) * Basis.from_scale(Vector3(radius,1,radius))
		ripple_batch.set_instance_transform(rings,Transform3D(b,r.position))
		ripple_batch.set_instance_color(rings,r.tint.darkened(t*t*0.55))
		rings += 1
	ripple_batch.visible_instance_count = rings
	if shown+rings == 0:
		set_process(false)
