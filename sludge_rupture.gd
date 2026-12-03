extends Node3D

const DROP_CAP := 168
const CROWN_CAP := 14
const COATS := [Color("#985833"),Color("#bc7140"),Color("#8d5435"),Color("#94894a"),
	Color("#a5623c"),Color("#905c4b"),Color("#906e4c"),Color("#ab6240")]
const ACCENTS := [Color("#d59a55"),Color("#e7ab6b"),Color("#d1a551"),Color("#bed958"),
	Color("#ffd16a"),Color("#c59e94"),Color("#c9a473"),Color("#da975d")]

class Glob:
	var origin := Vector3.ZERO
	var velocity := Vector3.ZERO
	var pigment := Color.WHITE
	var radius := 0.0
	var land := 0.0
	var age := 0.0
	var ttl := 0.0

class Crown:
	var origin := Vector3.ZERO
	var pigment := Color.WHITE
	var radius := 0.0
	var turn := 0.0
	var age := 0.0
	var ttl := 0.0

var globs: Array[Glob] = []
var crowns: Array[Crown] = []
var next_glob := 0
var next_crown := 0
var drops: MultiMesh
var rims: MultiMesh
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	for i in DROP_CAP: globs.append(Glob.new())
	for i in CROWN_CAP: crowns.append(Crown.new())
	var bead := SphereMesh.new()
	bead.radius = 1.0
	bead.height = 2.0
	bead.radial_segments = 9
	bead.rings = 4
	drops = _batch(bead,DROP_CAP)
	rims = _batch(_torn_rim(),CROWN_CAP)
	set_process(false)

func _batch(mesh: Mesh, count: int) -> MultiMesh:
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = 0.31
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = count
	batch.visible_instance_count = 0
	var display := MultiMeshInstance3D.new()
	display.multimesh = batch
	display.material_override = skin
	display.layers = 8
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(display)
	return batch

func _torn_rim() -> ArrayMesh:
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var angle := float(i)*TAU/12.0
		var spoke := Vector3(cos(angle),0,sin(angle))
		var side := spoke.cross(Vector3.UP)
		var foot := spoke*(0.50+0.07*sin(i*3.2))
		var lip := spoke*0.92+Vector3.UP*(0.18+0.09*cos(i*7.0))
		var tip := spoke*(1.04+0.17*sin(i*1.9))+side*0.09+Vector3.UP*(0.33+0.23*sin(i*2.3))
		for point in [foot-side*0.14,lip-side*0.22,lip+side*0.19,
				foot-side*0.14,lip+side*0.19,foot+side*0.13,
				lip-side*0.22,tip,lip+side*0.19]:
			shape.add_vertex(point)
	shape.generate_normals()
	return shape.commit()

func burst(at: Vector3, size: float, kind: int, direction: Vector3, boss: bool) -> void:
	var horizontal := direction.slide(Vector3.UP).normalized()
	var count := 33 if boss else (17 if kind in [2,6] else 13)
	var start := rng.randf_range(0.0,TAU)
	var radius := clampf(size*0.56,0.65,1.9)
	var height := clampf(size*(0.87 if kind in [2,4,5] else 0.62),0.64,2.70)
	for i in count:
		var angle := start+TAU*i/count+rng.randf_range(-0.16,0.16)
		var radial := Vector3(cos(angle),0,sin(angle))
		var glob := globs[next_glob]
		next_glob = (next_glob+1)%DROP_CAP
		glob.origin = at+radial*rng.randf_range(0.12,0.58)*radius+Vector3.UP*(height*rng.randf_range(0.76,1.14))
		var speed := rng.randf_range(2.8,5.7)*(1.28 if boss else 1.0)
		glob.velocity = (radial+horizontal*0.25)*speed+Vector3.UP*rng.randf_range(1.05,4.45)
		glob.radius = radius*rng.randf_range(0.075,0.225)
		glob.pigment = ACCENTS[kind] if i%4==0 else COATS[kind].lightened(rng.randf_range(0.0,0.23))
		glob.land = (glob.velocity.y+sqrt(glob.velocity.y*glob.velocity.y+32.0*(glob.origin.y-0.055)))/16.0
		glob.ttl = glob.land+rng.randf_range(0.18,0.37)
		glob.age = -0.12 if boss and i%3 == 0 else 0.0
	for j in (2 if boss else 1):
		var rim := crowns[next_crown]
		next_crown = (next_crown+1)%CROWN_CAP
		rim.origin = at+Vector3.UP*(height*(0.55 if j == 0 else 0.22))
		rim.pigment = ACCENTS[kind] if j>0 else COATS[kind].lightened(0.23)
		rim.radius = radius*(2.0 if boss else 1.52)
		rim.turn = start+j*1.16
		rim.age = -j*0.14
		rim.ttl = 0.43 if boss else 0.32
	set_process(true)
	_process(0.0)

func _process(dt: float) -> void:
	var shown := 0
	for g in globs:
		if g.age >= g.ttl: continue
		g.age += dt
		if g.age < 0.0 or g.age >= g.ttl: continue
		var t := minf(g.age,g.land)
		var pos := g.origin+g.velocity*t-Vector3.UP*(8.0*t*t)
		var basis: Basis
		if g.age >= g.land:
			var fade := 1.0-smoothstep(g.land,g.ttl,g.age)
			var splash := g.radius*(1.8+0.55*(1.0-fade))*fade
			basis = Basis.from_scale(Vector3(splash,g.radius*0.24*fade,splash*0.84))
		else:
			var axis := (g.velocity-Vector3.UP*(16.0*t)).normalized()
			var up := Vector3.RIGHT if absf(axis.y)>0.97 else Vector3.UP
			basis = Basis.looking_at(axis,up)*Basis.from_scale(Vector3(0.87,0.92,1.50)*g.radius)
		drops.set_instance_transform(shown,Transform3D(basis,pos))
		drops.set_instance_color(shown,g.pigment)
		shown += 1
	drops.visible_instance_count = shown
	var rings := 0
	for c in crowns:
		if c.age >= c.ttl: continue
		c.age += dt
		if c.age < 0.0 or c.age >= c.ttl: continue
		var t := c.age/c.ttl
		var outer := c.radius*(0.24+0.76*(1.0-pow(1.0-t,3.0)))
		var height := c.radius*(0.10+1.15*sin(pow(t,0.71)*PI))
		var pos := c.origin
		pos.y = lerpf(c.origin.y,0.045,t*t)
		var basis := Basis(Vector3.UP,c.turn)*Basis.from_scale(Vector3(outer,height,outer))
		rims.set_instance_transform(rings,Transform3D(basis,pos))
		rims.set_instance_color(rings,c.pigment.darkened(t*t*0.42))
		rings += 1
	rims.visible_instance_count = rings
	if shown+rings == 0:
		set_process(false)
