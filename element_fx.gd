extends "res://nozzle_fx.gd"

var gel_mesh: ArrayMesh
var gel_paint := ShaderMaterial.new()
var fire_paint := ShaderMaterial.new()
var mist_paint := ShaderMaterial.new()
var orb := SphereMesh.new()
var quad := QuadMesh.new()
var coats := {}

func _ready() -> void:
	super._ready()
	gel_paint.shader=preload("res://toxic_gel.gdshader")
	fire_paint.shader=preload("res://status_flame.gdshader")
	mist_paint.shader=preload("res://toxic_mist.gdshader")
	orb.radius=.5
	orb.height=1
	orb.radial_segments=12
	orb.rings=6
	gel_mesh=_gel_mesh()

func _gel_mesh() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 9:
		for side in 48:
			for uv in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var r:=maxf(.0002,(row+uv.x)/9.0)
				var angle:float=TAU*(side+uv.y)/48.0
				var lobes:=.94+.052*cos(angle*5+.5)+.035*sin(angle*3)
				var h:=sqrt(maxf(0,1-pow(r,3)))*(.65+.10*cos(angle*3)*r)+.08*sin(r*PI)
				tool.add_vertex(Vector3(cos(angle)*r*lobes,h,sin(angle)*r*lobes))
	tool.generate_normals()
	tool.index()
	return tool.commit()

func part(parent: Node3D,shape: Mesh,paint: Material,at: Vector3,size: Vector3) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=paint
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.position=at
	n.scale=size
	return n

func gel(at: Vector3,radius: float) -> Node3D:
	var n:=Node3D.new()
	add_child(n)
	n.position=at+Vector3.UP*.025
	part(n,gel_mesh,gel_paint,Vector3.ZERO,Vector3(radius,.50+radius*.12,radius))
	for i in 6:
		var a:=i*2.40+.26
		var d:=radius*(.41+.075*(i%3))
		var height:=.24+radius*.055
		var bulb:=Vector3(cos(a)*d,height,sin(a)*d)
		part(n,orb,gel_paint,bulb,Vector3(.75,.48,.65)*(.46+radius*.16))
	return n

func field_prop(kind: String,at: Vector3,r: float) -> Node3D:
	if kind=="spore": return gel(at,minf(1.1,r*.34))
	var n:=Node3D.new()
	add_child(n)
	n.position=at+Vector3.UP*.04
	match kind:
		"volt","gate","anchor":
			var metal:=_material(Color("#345b64"))
			part(n,line_shape,metal,Vector3.UP*.28,Vector3(.25,.60,.25))
			part(n,orb,_material(ELECTRIC if kind=="volt" else RAIL),Vector3.UP*.68,Vector3(.34,.38,.34))
			for i in 3:
				var leg:=part(n,line_shape,metal,Vector3(sin(i*TAU/3)*.17,.12,cos(i*TAU/3)*.17),Vector3(.09,.42,.09))
				leg.quaternion=Quaternion(Vector3.UP,Vector3(-sin(i*TAU/3),1,-cos(i*TAU/3)).normalized())
		"drone":
			part(n,orb,_material(Color("#c78e3a")),Vector3.ZERO,Vector3(.46,.31,.50))
			for i in [-1,1]:
				part(n,line_shape,_material(RAIL),Vector3(.25*i,.05,0),Vector3(.32,.06,.32))
		"vortex":
			for i in 3:
				# The water curls down toward the center in three solid ribbons.
				for j in 9:
					var t:=j/9.0
					var a:=i*TAU/3+t*2.5
					var b:=i*TAU/3+(t+1./9)*2.5
					var start:=Vector3(sin(a)*r*(1-t*.84),.18+t*.26,cos(a)*r*(1-t*.84))
					var end:=Vector3(sin(b)*r*(1-(t+1./9)*.84),.21+t*.26,cos(b)*r*(1-(t+1./9)*.84))
					var strip:=part(n,line_shape,_material(RAIL),start.lerp(end,.5),Vector3(.13,start.distance_to(end),.13))
					strip.quaternion=Quaternion(Vector3.UP,start.direction_to(end))
		"ice":
			for i in 6:
				var a:=i*TAU/6
				var spike:=part(n,ice_shape,_material(ICE),Vector3(cos(a),.36,sin(a))*.68,Vector3(.26,1.15,.27))
				spike.rotation.z=cos(a)*.3
		"fire":
			for i in 3:
				part(n,ice_shape,_material(Color("#f87a22")),Vector3((i-1)*.35,.16,0),Vector3(.31,.42,.31))
	return n

func splash(at: Vector3,r: float,tint: Color) -> void:
	for i in 10:
		var a:=TAU*i/10+.08*sin(i)
		var d:=Vector3(cos(a),.20+.2*(i%2),sin(a))
		line(at+d*r*.16,at+d*r*(.60+.08*(i%3)),tint,.11,.22)

func ice_fan(at: Vector3,r: float) -> void:
	for i in 9:
		var a:=i*2.40
		var spot:=at+Vector3(cos(a),0,sin(a))*(.19+r*(i%4)/5.0)
		needle(spot+Vector3.UP*.06,spot+Vector3(.14,.9+.21*(i%4),.24),true)

func coat(body: Node3D) -> Dictionary:
	var key:=body.get_instance_id()
	if coats.has(key): return coats[key]
	var skin: MeshInstance3D=body.get_meta("skin_mesh")
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://element_coat.gdshader")
	var overlay:=part(skin,skin.mesh,mat,Vector3.ZERO,Vector3.ONE)
	overlay.layers=skin.layers
	var entry:={"node":weakref(overlay),"mat":mat,"flash":0.0,"next":0.0,"electro":0.0,"status":false}
	coats[key]=entry
	return entry

func hit(body: Node3D) -> void:
	var c:=coat(body)
	if c.flash<=.045:
		c.flash=.14
		c.node.get_ref().show()
		c.mat.set_shader_parameter("flash",1.0)

func discharge(body: Node3D,at: Vector3,r: float) -> void:
	var c:=coat(body)
	if c.electro>.19: return
	c.electro=.36
	c.node.get_ref().show()
	c.mat.set_shader_parameter("spark",1.)
	var previous:=Vector3.ZERO
	for i in 13:
		var a:=TAU*i/12
		var radius:=r*(.90 if i%2==0 else 1.30)
		var next:=at+Vector3(cos(a)*radius,r*(.38 if i%2==0 else -.18),sin(a)*radius)
		if i: line(previous,next,ELECTRIC,.13,.23)
		if i%4==1: line(next,next+(next-at)*.44+Vector3.UP*.32,Color("#fff9a1"),.085,.19)
		previous=next

func show_state(body: Node3D,at: Vector3,r: float,burn: bool,poisoned: bool,chill: float,now: float) -> void:
	if not (burn or poisoned or chill>0 or coats.has(body.get_instance_id())): return
	var c:=coat(body)
	c.status=burn or poisoned or chill>0
	c.node.get_ref().visible=c.status or c.flash>0 or c.electro>0
	c.mat.set_shader_parameter("fire",float(burn))
	c.mat.set_shader_parameter("poison",float(poisoned))
	c.mat.set_shader_parameter("frost",chill)
	if burn and not c.has("flames"):
		var flames:=Node3D.new()
		body.add_child(flames)
		flames.global_position=at
		for i in 5:
			var angle:=TAU*i/5
			var sprite:=part(flames,quad,fire_paint,Vector3.ZERO,Vector3.ONE)
			sprite.global_position=at+Vector3(cos(angle)*r*.73,r*(.62+.22*(i%2)),sin(angle)*r*.73)
			sprite.global_basis=Basis.from_scale(Vector3(.86,1.55,1)*r)
		c.flames=weakref(flames)
	if c.has("flames"): c.flames.get_ref().visible=burn
	if now<c.next: return
	c.next=now+.19
	if burn:
		burning(at+Vector3.UP*.35*r)
		burning(at-Vector3.UP*.20*r)
	if poisoned:
		for i in 3:
			var a:=rng.randf()*TAU
			var puff:=_visual(quad,Color("#99db54"),.88)
			puff.material_override=mist_paint
			puff.position=at+Vector3(cos(a)*r*.88,r*(.54+.37*i),sin(a)*r*.88)
			puff.scale=Vector3.ONE*(.78+r*.72)
			streaks.back().mist=true
			streaks.back().width=puff.scale.x

func tick(dt: float) -> void:
	for s in streaks:
		if s.has("mist"):
			s.node.position.y+=dt*.98
			s.node.scale.y=s.width*(1.20-.42*s.left)
	super.tick(dt)
	for key in coats.keys():
		var c: Dictionary=coats[key]
		var n:Node=c.node.get_ref()
		if not is_instance_valid(n):
			coats.erase(key)
			continue
		if c.flash>0:
			c.flash=maxf(0,c.flash-dt)
			c.mat.set_shader_parameter("flash",smoothstep(0,.10,c.flash))
		if c.electro>0:
			c.electro=maxf(0,c.electro-dt)
			c.mat.set_shader_parameter("spark",minf(1,c.electro*5))
		n.visible=c.status or c.flash>0 or c.electro>0
