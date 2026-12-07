extends RefCounted
const GOLD:=Color("#bf965c")
const GLASS:=[Color("#ad3450"),Color("#607fb9"),Color("#eda946"),Color("#997fc4")]
const INFERNO:=[Color("#fb6926"),Color("#f29d37"),Color("#c04424")]
static var floors:Dictionary={}

static func build(g,stage:int,rng:RandomNumberGenerator) -> void:
	if not floors.has(stage):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://chapter_stone.gdshader")
		mat.set_shader_parameter("nether",stage==2)
		floors[stage]=mat
	g._stock("cube",floors[stage],Vector3.DOWN*.2,Vector3(32,.4,32))
	g._solid_box(Vector3(32,.4,32),Vector3.DOWN*.2,Transform3D.IDENTITY)
	var turn:=rng.randi_range(0,3)
	if stage==1: castle(g,turn)
	else: underworld(g,turn,rng)
	g._flush()

static func lancet(g,at:Vector3,width:float,spring:float,rise:float,frame:Transform3D,mat:Material) -> void:
	# Two meeting arcs make the pointed profile readable from the central aisle.
	for side in [-1.,1.]:
		var last:=at+Vector3(side*width,spring,0)
		g._flatbar(at+Vector3(side*width,0,0),last,.34,.5,mat,frame)
		for j in 8:
			var t:=(j+1)/8.
			var next:=at+Vector3(side*width*(1.-t*t),spring+rise*t,0)
			g._flatbar(last,next,.39,.57,mat,frame)
			last=next

static func castle(g,turn:int) -> void:
	var stone:Material=g._paint(Color("#5c5665"))
	var trim:Material=g._paint(Color("#a29a8b"))
	var aisle:=Transform3D(Basis(Vector3.UP,turn*PI*.5),Vector3.ZERO)
	for s in [-1.,1.]:
		var at:=aisle*Vector3(s*10.8,0,-10.)
		g._block(at,Vector2(1.9,1.9),7.4,stone)
		for j in 3: g._stock("cube",trim,at+Vector3.UP*(.38+j*2.9),Vector3(2.27,.33,2.27))
		for j in [-1,1]:
			g._tube(at+Vector3(.74*j,0,.74),at+Vector3(.74*j,8.,.74),.42,trim)
			g._flatbar(at+Vector3(j*.45,7.2,.4),at+Vector3(j*1.6,11.,.4),.42,.6,stone)
	lancet(g,Vector3(0,0,-10.),10.8,7.3,7.8,aisle,trim)
	# A piece of the outer curtain wall, with stained windows, crenellations and a rose.
	var facade:=Transform3D(aisle.basis,aisle*Vector3(-7.5,0,13.4))
	var world:Vector3=facade.origin
	g._block(world,Vector2(10.6,1.7) if turn%2==0 else Vector2(1.7,10.6),8.8,stone)
	for j in range(-4,5,2):
		g._stock("cube",stone,Vector3(j,9.35,0),Vector3(1.08,1.15,1.5),facade)
	for side in [-1.,1.]:
		var x:float=3.15*side
		lancet(g,Vector3(x,1.4,-1.),.92,3.3,1.8,facade,trim)
		for col in 3:
			for row in 5:
				var high:=row*.78+1.92
				if row==4 and col!=1: continue
				g._at("cube",GLASS[(col+row+turn)%4],Vector3(x+(col-1)*.51,high,-.90),Vector3(.45,.70,.08),Vector3.ZERO,facade,.65)
		g._stock("cube",trim,Vector3(x,1.3,-1.),Vector3(2.3,.27,.52),facade)
	var rose:=Vector3(0,6.45,-.98)
	g._stock("ring",trim,rose,Vector3(3.5,.73,3.5),facade,Vector3(PI*.5,0,0))
	for j in 8:
		var a:=j*TAU/8.
		g._at("ball",GLASS[j%4],rose+Vector3(cos(a),sin(a),-.1)*.92,Vector3(.63,1.02,.12),Vector3(0,0,a-PI*.5),facade,.72)
	# The keep rises on both ends of the wall. Framed lancets on the reverse and
	# on the towers give approaching players a landmark from either direction.
	for side in [-1.,1.]:
		var tx:float=side*5.25
		var tower:Vector3=facade*Vector3(tx,0,0)
		var h:float=11.8+(2.4 if (side>0)==(turn%2==0) else 0.)
		g._block(tower,Vector2(2.42,2.42),h,stone)
		for j in 4:
			g._stock("cube",trim,Vector3(tx,1.+j*(h-2.)/3.,0),Vector3(2.64,.21,2.64),facade)
		for face in 4:
			var wall:=facade*Transform3D(Basis(Vector3.UP,face*PI*.5),Vector3(tx,0,0))
			g._at("cube",Color("#eeb57a"),Vector3(0,h-2.2,1.22),Vector3(.33,1.33,.04),Vector3.ZERO,wall,.55)
			g._stock("cube",trim,Vector3(0,h-2.94,1.26),Vector3(.72,.16,.18),wall)
		var spire:=CylinderMesh.new() if not g.meshes.has("court_spire") else g.meshes["court_spire"] as CylinderMesh
		if not g.meshes.has("court_spire"):
			spire.radial_segments=4
			spire.rings=0
			spire.top_radius=0.
			spire.bottom_radius=.707
			spire.height=1.
			g.meshes["court_spire"]=spire
		g._stock("court_spire",stone,Vector3(tx,h+2.55,0),Vector3(3.45,5.1,3.45),facade,Vector3(0,PI*.25,0))
		g._stock("drum",trim,Vector3(tx,h+5.48,0),Vector3(.10,1.2,.10),facade)
		g._at("cube",Color("#983754"),Vector3(tx+.62,h+5.66,0),Vector3(1.18,.43,.05),Vector3(0,0,-.1),facade)
		lancet(g,Vector3(side*3.15,1.4,1.),.92,3.3,1.8,facade,trim)
		for j in 3: g._at("cube",GLASS[(j+turn)%4],Vector3(side*3.15+(j-1)*.47,3.47,.91),Vector3(.41,2.7,.14),Vector3.ZERO,facade,.32)
		for y in [1,4,7]:
			g._stock("cube",trim,Vector3(0,y,.92),Vector3(2.12,.16,.22),facade)
	# The chapel and the courtyard alternate between a hanging standard and a tomb.
	if g.room_kind%2==0:
		for side in [-1.,1.]:
			var x:float=side*7.
			g._at("cube",Color("#882b47"),Vector3(x,8.6,-9.55),Vector3(1.5,3.3,.1),Vector3.ZERO,aisle)
			g._at("cube",GOLD,Vector3(x,8.35,-9.45),Vector3(.5,.5,.13),Vector3(0,0,PI*.25),aisle,.25)
	else:
		var tomb:Vector3=aisle*Vector3(8,0,6.5)
		g._block(tomb,Vector2(2.4,3.2),1.2,stone)
		g._stock("cube",trim,tomb+Vector3.UP*1.28,Vector3(2.65,.22,3.42))
	for s in [-1.,1.]:
		var torch:=aisle*Vector3(s*10.8,3.6,-8.85)
		g._at("drum",GOLD,torch,Vector3(.68,.32,.68))
		g._at("ball",Color("#ffc16e"),torch+Vector3.UP*.43,Vector3(.43,1.05,.43),Vector3.ZERO,Transform3D.IDENTITY,2.6)
	g._omni(aisle*Vector3(0,6.,-8.),Color("#f4bc98"),1.8,15.)

static func underworld(g,turn:int,rng:RandomNumberGenerator) -> void:
	var frame:=Transform3D(Basis(Vector3.UP,turn*.5*PI),Vector3.ZERO)
	var coal:Material=g._paint(Color("#3e333c"))
	var clinker:Material=g._paint(Color("#733b38"))
	for side in [-1.,1.]:
		# Terraced voxel cliffs taper into chimneys. Collision follows each foundation.
		var x:float=side*rng.randf_range(8.,12.)
		var z:=rng.randf_range(6.8,11.)*(1. if side>0 else -1.)
		var high:=rng.randi_range(4,8)
		var at:Vector3=frame*Vector3(x,0,z)
		g._block(at,Vector2(3.8,3.8),1.3,coal)
		for j in high:
			var width:=3.6-j*2.15/high
			g._stock("cube",coal if j%3 else clinker,at+Vector3(.15*floor(j/3.),1.3+j*1.03+.52,0),Vector3(width,1.1,width))
		g.obstacle_tops[-1]=1.3+high*1.03
		g._solid_box(Vector3(2.,high,2.),at+Vector3.UP*(1.3+high*.5),Transform3D.IDENTITY)
		# A stepped lava fall and a short open channel are visible from the low trails.
		for j in high:
			var glow:Color=INFERNO[j%3]
			g._at("cube",glow,at+Vector3(.19,1.8+j*1.03,1.91-j*1./high),Vector3(.54 if j>1 else .86,1.12,.22),Vector3.ZERO,Transform3D.IDENTITY,1.8)
		for j in 6:
			g._at("cube",INFERNO[(j+turn)%3],at+Vector3(sin(j*.9)*.27,.028,2.+j*.76),Vector3(1.06,.052,.81),Vector3.ZERO,Transform3D.IDENTITY,.9)
	var arch:=frame*Vector3(5.,0,-11.)
	for side in [-1.,1.]:
		var foot:Vector3=arch+frame.basis.x*side*3.4
		g._block(foot,Vector2(1.65,2.),3.4,clinker)
		for j in 4:
			var pos:Vector3=foot-frame.basis.x*side*.69*j+Vector3.UP*(3.63+j*.65)
			g._stock("cube",coal,pos,Vector3(1.8,1.14,2.),Transform3D.IDENTITY)
			g._at("cube",INFERNO[0],pos+frame.basis.z*1.01,Vector3(.22,.63,.21),Vector3.ZERO,Transform3D.IDENTITY,1.3)
	# A fractured basalt shelf hangs over the lavafall. Broad, flat undersides
	# and staggered glowing seams read as an overhang even at shoulder height.
	var shelf:=frame*Transform3D(Basis.IDENTITY,Vector3(-8.,0,7.))
	for j in 6:
		var top:float=10.65+floorf(float(j)/2.)*.65+rng.randf_range(0.,.45)
		var x:float=(j-2.5)*1.65
		g._stock("cube",coal,Vector3(x,top,0),Vector3(2.10,2.4,4.5),shelf)
		g._stock("cube",clinker,Vector3(x,top-1.25,.3),Vector3(1.8,.63,3.7),shelf)
		g._stock("cube",coal,Vector3(x,top-1.88,.4),Vector3(1.03,1.25 if j%2 else .65,2.05),shelf)
		if j%2==0:
			g._at("cube",INFERNO[2],Vector3(x,top-.88,2.25),Vector3(1.62,.14,.07),Vector3.ZERO,shelf,1.25)
	for side in [-1.,1.]:
		var foot:Vector3=shelf*Vector3(side*4.,0,0)
		g._block(foot,Vector2(2.45,2.8),8.5,coal)
		for j in 4:
			g._stock("cube",clinker,Vector3(side*(4.-j*.17),8.7+j*.7,0),Vector3(2.81+j*.34,1.15,3.3),shelf)
	# The lava vent hangs clear of the traversable floor; layered sheets supply
	# a bright core, a darker crust and a glowing pool at the foot.
	g._at("cube",INFERNO[0],Vector3(-1.8,4.83,1.7),Vector3(1.15,9.6,.27),Vector3.ZERO,shelf,1.6)
	g._at("cube",INFERNO[1],Vector3(-1.72,4.5,1.86),Vector3(.38,8.96,.09),Vector3.ZERO,shelf,2.0)
	for j in 8:
		g._at("cube",INFERNO[j%3],Vector3(-1.8+sin(j*.67)*.77,.036,1.7+j*.66),Vector3(1.92-j*.138,.066,.72),Vector3.ZERO,shelf,.87)
	g._omni(arch+Vector3.UP*3.,Color("#ff793b"),2.6,15.)
