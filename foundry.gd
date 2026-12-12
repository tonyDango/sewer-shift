extends RefCounted
# A single indexed, vertex-painted mesh per kit. Reuse the geometry across sectors
# and across all enemies wearing the same kit, including their hit-test meshes.
static var library:Dictionary={}
const IRON:=Color("#19343c")
const EDGE:=Color("#86a299")
const BRASS:=Color("#ef9335")
const LIGHT:=Color("#ffe897")
const DARK:=Color("#0a1826")
const TEAL:=Color("#39eac9")
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var paint:=PackedColorArray()
var indices:=PackedInt32Array()

func part(shape:PrimitiveMesh, at:Vector3, color:Color, rot:=Basis.IDENTITY) -> void:
	var arrays:=shape.get_mesh_arrays()
	var base:=vertices.size()
	for v:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		vertices.append(rot*v+at)
		paint.append(color)
	for n:Vector3 in arrays[Mesh.ARRAY_NORMAL]: normals.append(rot*n)
	for i in arrays[Mesh.ARRAY_INDEX]: indices.append(i+base)

func box(at:Vector3, size:Vector3, color:Color, rot:=Basis.IDENTITY) -> void:
	var cube:=BoxMesh.new()
	cube.size=size
	part(cube,at,color,rot)

func pin(a:Vector3,b:Vector3,r:float,col:Color,end:=-1.,steps:=12) -> void:
	var tube:=CylinderMesh.new()
	tube.radial_segments=steps
	tube.rings=0
	tube.bottom_radius=r
	tube.top_radius=r if end<0 else end
	tube.height=a.distance_to(b)
	part(tube,(a+b)*.5,col,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func rim(at:Vector3,r:float,thick:float,color:Color,rot:=Basis.IDENTITY) -> void:
	var ring:=TorusMesh.new()
	ring.inner_radius=r-thick
	ring.outer_radius=r+thick
	ring.rings=28
	ring.ring_segments=8
	part(ring,at,color,rot)

func bake() -> ArrayMesh:
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vertices
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=paint
	arr[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.39
	mat.metallic=.26
	mat.diffuse_mode=BaseMaterial3D.DIFFUSE_BURLEY
	mat.emission_enabled=true
	mat.emission=Color.WHITE
	mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_energy_multiplier=.24
	mesh.surface_set_material(0,mat)
	return mesh

func mount(parent:Node3D,id:String,at:=Vector3.ZERO) -> MeshInstance3D:
	if not library.has(id):
		match id:
			"pump": pump()
			"rotor": rotor()
			"crown": crown()
			"vault": vault()
			_: armor(int(id))
		library[id]=bake()
	var piece:=MeshInstance3D.new()
	piece.mesh=library[id]
	parent.add_child(piece)
	piece.position=at
	return piece

func pump() -> void:
	for layer in [[.01,.13,1.5,1.46,IRON],[.13,.18,1.42,1.4,BRASS],[.18,.38,1.18,.91,DARK],[.38,.43,.96,.96,EDGE],[.43,.59,.84,.78,IRON],[.59,1.65,.56,.56,TEAL],[1.65,1.82,.82,.78,IRON],[1.82,1.88,.69,.69,BRASS],[1.88,2.,.62,.52,DARK]]:
		pin(Vector3.UP*layer[0],Vector3.UP*layer[1],layer[2],layer[4],layer[3],28)
	for i in 12:
		var n:=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12.)
		pin(n*1.26+Vector3.UP*.18,n*1.26+Vector3.UP*.24,.056,EDGE,-1.,6)
		pin(n*.66+Vector3.UP*.53,n*.66+Vector3.UP*1.7,.067,BRASS if i%3==0 else IRON)
		var reach:=n*4.85
		for signum in [-1,1]:
			box(reach+Vector3.UP*.064+n.cross(Vector3.UP)*signum*.2,Vector3(.48,.065,.13),LIGHT,Basis(Vector3.UP,i*TAU/12.+.52*signum))
	for y in [.56,1.62]: rim(Vector3.UP*y,.81,.05,BRASS)
	for i in 4:
		var n:=Vector3.FORWARD.rotated(Vector3.UP,i*PI*.5)
		pin(n*.51+Vector3.UP,n*1.03+Vector3.UP,.14,IRON)
		var axis:=Basis(Vector3.UP,i*PI*.5)*Basis(Vector3.RIGHT,PI*.5)
		rim(n+Vector3.UP,.32,.048,Color("#ff5126"),axis)
		for j in 6:
			pin(n+Vector3.UP,n+Vector3.UP+axis*Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)*.32,.023,BRASS)

func rotor() -> void:
	rim(Vector3.ZERO,.54,.061,LIGHT,Basis(Vector3.RIGHT,PI*.5))
	for i in 10:
		var axis:=Basis(Vector3.BACK,i*TAU/10.)
		box(axis*Vector3.UP*.61,Vector3(.15,.14,.16),BRASS,axis)
	pin(Vector3.DOWN*.41,Vector3.ZERO,.018,TEAL,.26,6)
	pin(Vector3.ZERO,Vector3.UP*.41,.26,LIGHT,.018,6)

func crown() -> void:
	rim(Vector3.ZERO,.51,.071,BRASS)
	rim(Vector3.UP*.12,.53,.035,LIGHT)
	for i in 9:
		var p:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9.)
		pin(p*.52,p*.68+Vector3.UP*(.35 if i%3 else .54),.135,BRASS,.015,5)
		pin(p*.6+Vector3.UP*.10,p*.67+Vector3.UP*.1,.054,LIGHT,-1.,6)

func vault() -> void:
	# Paired iron ribs, porcelain insulators, copper service lines and hanging lamps.
	for side in [-1,1]:
		for i in 12:
			var a:=float(i)*PI/24.
			var b:=float(i+1)*PI/24.
			var p:=Vector3(side*13.4*cos(a),6.4+sin(a)*2.9,0)
			var q:=Vector3(side*13.4*cos(b),6.4+sin(b)*2.9,0)
			var frame:=Basis(Quaternion(Vector3.RIGHT,p.direction_to(q)))
			box((p+q)*.5,Vector3(p.distance_to(q)+.03,.28,.33),IRON,frame)
			box((p+q)*.5-Vector3.UP*.14,Vector3(p.distance_to(q)+.04,.062,.47),BRASS,frame)
			if i%2==0: box(p,Vector3(.18,.46,.52),EDGE,frame)
		var v:=Vector3(side*6.,6.8,0)
		pin(v,v+Vector3.UP*1.94,.057,IRON)
		pin(v,v+Vector3.DOWN*.22,.22,IRON,.49)
		rim(v+Vector3.DOWN*.22,.48,.045,BRASS)
		pin(v+Vector3.DOWN*.27,v+Vector3.DOWN*.73,.22,LIGHT,.19)
		for j in 7:
			var post:=v+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7.)*.25
			pin(post-Vector3.UP*.22,post-Vector3.UP*.75,.022,IRON,-1.,6)
		pin(v-Vector3.UP*.74,v-Vector3.UP*.82,.29,IRON,.22)
		for y in [4.2,4.7,5.04]:
			var at:=Vector3(side*13.5,y,0)
			var r:=.21 if y<4.3 else .12
			pin(at-Vector3.BACK*8.,at+Vector3.BACK*8.,r,BRASS if y==4.7 else IRON)
			for j in [-6,0,6]:
				rim(at+Vector3.BACK*j,r+.02,.05,EDGE,Basis(Vector3.RIGHT,PI*.5))

func armor(breed:int) -> void:
	var torch:=breed in [25,26,27]
	var bright:=Color("#ff5025") if torch else (TEAL if breed<23 else Color("#b593ff"))
	for signum in [-1,1]:
		var p:=Vector3(signum*.50,.61,-.16)
		if breed in [21,22]:
			# Pressure tanks and tap assemblies.
			p.z=-.32
			p.x*=.86
			pin(p-Vector3.UP*.4,p+Vector3.UP*.28,.15,BRASS)
			for y in [-.37,-.23,.15,.26]: rim(p+Vector3.UP*y,.15,.033,IRON)
			pin(p+Vector3.UP*.26,p+Vector3.UP*.38,.17,EDGE,.062)
			rim(p+Vector3.UP*.42,.11,.024,Color("#e53e28"))
			for j in 3: box(p+Vector3(.15*signum,.08*j-.11,0),Vector3(.04,.045,.17),bright)
			pin(p+Vector3.UP*.36,Vector3(.24*signum,1.,-.12),.034,IRON)
		else:
			for i in 3:
				var loc:=p+Vector3(.058*signum*i,.14*i,0)
				var axis:=Basis(Vector3.BACK,-signum*.22)
				box(loc,Vector3(.27,.17,.54),IRON,axis)
				box(loc+Vector3.UP*.07,Vector3(.30,.042,.58),BRASS,axis)
				for j in [-1,1]:
					pin(loc+Vector3(.14*signum,0,j*.18),loc+Vector3(.20*signum,0,j*.18),.036,bright,.021,6)
			for j in [-1,0,1]:
				pin(p+Vector3(signum*.1,.28,j*.17),p+Vector3(signum*.32,.58-.1*abs(j),j*.26),.105,bright,.004,6)
