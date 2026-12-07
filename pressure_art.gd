extends Node3D
const Flow=preload("res://pressure_surface.gd")
const Cast=preload("res://cast.gd")
static var ribbons:Dictionary={}
static var spray_shader:Shader
static var breaker_mesh:Mesh

static func flowing_skin(tint:Color) -> ShaderMaterial:
	if spray_shader==null:
		spray_shader=Shader.new()
		spray_shader.code="""shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
uniform vec4 dye : source_color;
void fragment() {
	float rivulet = sin(UV.x*63.0 - TIME*5.0 + 2.0*sin(UV.y*7.0+UV.x*22.0));
	float feather = smoothstep(0.0,0.25,UV.y)*smoothstep(0.0,0.30,1.0-UV.y);
	float crest = smoothstep(0.55,1.0,UV.y)*0.55;
	ALBEDO = mix(dye.rgb,vec3(0.82,0.97,1.0),crest+0.10*rivulet);
	ALPHA = feather*(0.32+0.16*rivulet+crest);
}"""
	var mat:=ShaderMaterial.new()
	mat.shader=spray_shader
	mat.set_shader_parameter("dye",tint)
	return mat

static func breaker() -> Mesh:
	if breaker_mesh!=null: return breaker_mesh
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for j in 9:
			for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var u:=(i+corner.x)/28.
				var v:=(j+corner.y)/9.
				var x:=(u-.5)*8.
				var height:=.4+pow(sin(PI*u),.7)*2.
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(x,v*height-.9+.12*sin(x*3.)*v,cos(v*PI)*.6+v*v*1.85-.073*x*x))
	st.generate_normals()
	st.index()
	breaker_mesh=st.commit()
	return breaker_mesh
var kind:String
var color:Color
var moving:Array[Node3D]=[]
var phase:=0.0

static func ribbon(turns:float,wide:bool) -> Mesh:
	var key:=Vector2(turns,int(wide))
	if ribbons.has(key): return ribbons[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:
		for vertex:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var t:float=(i+vertex.x)/64.
			var angle:=TAU*t*turns
			var r:float=lerpf(.32,2.85,t) if wide else 1.+.22*sin(PI*t)
			st.set_uv(Vector2(t,vertex.y))
			st.set_normal(Vector3(cos(angle),.2,sin(angle)).normalized())
			st.add_vertex(Vector3(cos(angle)*r,t*(7. if wide else 2.5)+(vertex.y-.5)*(.12+.42*t),sin(angle)*r))
	st.index()
	ribbons[key]=st.commit()
	return ribbons[key]

func configure(id:String,tint:Color) -> void:
	kind=id
	color=tint
	match id:
		"cyclone","PX","LX":
			var form:="funnel" if id=="cyclone" else "eddy"
			var mantle:=Cast._part(self,Flow.shape(form),tint,Vector3.ZERO)
			mantle.material_override=Flow.paint(form,tint)
			mantle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if id=="cyclone":
				for j in 14:
					var t:=(j+.5)/14.
					var angle:=j*2.4-t*5.
					var r:=.6+3.*pow(t,1.45)
					var spray:=Cast._part(mantle,Flow.shape("shard"),tint.lightened(.46),Vector3(cos(angle)*r,t*6.4,sin(angle)*r),Vector3(.12+t*.2,.29+t*.4,.09+t*.2))
					spray.rotation=Vector3(.85,-angle,.8)
			for j in 4:
				var part:=Cast._part(self,ribbon(1.35,id=="cyclone"),tint.lerp(Color.WHITE,.14*j),Vector3.ZERO)
				part.material_override=flowing_skin(tint.lightened(j*.08))
				part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				part.rotation.y=TAU*j/4.
				moving.append(part)
			if id=="PX":
				Cast._orb(self,tint.darkened(.4),Vector3.UP*.78,Vector3(1.3,1.45,1.15))
				for j in 9:
					var theta:=j*2.4
					Cast._orb(self,tint.lightened(.27),Vector3(.57*cos(theta),.3+fmod(j*.27,1.),.53*sin(theta)),Vector3(.36,.32,.37))
		"serpent":
			for j in 10:
				var r:=.58-.043*j
				var ring:=Cast._part(self,Flow.shape("scale"),tint,Vector3(0,0,-j*.59),Vector3(r,r,.62))
				ring.material_override=Flow.paint("shard",tint.lerp(Color("#69bbad"),.27))
				moving.append(ring)
				if j in [1,3,5,7]:
					var crest:=Cast._part(ring,Flow.shape("flame"),Color("#d4d69b"),Vector3(0,.70,-.10),Vector3(.38,.90,.35))
					crest.rotation.x=-.53
			var head:=moving[0]
			Cast._part(head,Flow.shape("scale"),tint.lightened(.22),Vector3(0,-.12,.77),Vector3(.78,.60,.90))
			for side in [-1,1]:
				Cast._orb(head,Color("#fff49b"),Vector3(side*.61,.32,.75),Vector3(.23,.22,.28))
				Cast._orb(head,Color("#232d27"),Vector3(side*.71,.33,.81),Vector3(.075,.19,.12))
				var horn:=Cast._part(head,Flow.shape("shard"),Color("#d6bd86"),Vector3(side*.50,.84,-.16),Vector3(.32,1.2,.35))
				horn.rotation=Vector3(-.64,0,-.27*side)
		"bell":
			var bronze:=Color("#bda263")
			var bell:=Cast._part(self,Flow.shape("bell"),bronze,Vector3.UP*1.1,Vector3(1.22,1.07,1.22))
			Cast._orb(bell,bronze,Vector3.UP*1.23,Vector3(.68,.26,.68))
			for j in 10:
				var a:=j*TAU/10.
				var motif:=Cast._part(bell,Flow.shape("shard"),Color("#466b68"),Vector3(.50*cos(a),.05,.50*sin(a)),Vector3(.12,.54,.12))
				motif.rotation.y=-a
			Cast._rod(bell,Color("#4e4033"),Vector3(0,-.72,0),Vector3(0,.87,0),.08)
			Cast._orb(bell,tint,Vector3.DOWN*.85,Vector3(.37,.45,.37))
		"rails","DX","IX","FX","furnace":
			var n:=2 if id in ["rails","DX"] else 6
			for j in n:
				var hinge:=Node3D.new()
				add_child(hinge)
				if id=="DX":
					Cast._orb(hinge,Color("#385858"),Vector3.ZERO,Vector3(.9,.45,.7))
					Cast._orb(hinge,tint,Vector3(0,.06,.32),Vector3(.34,.25,.14))
					for side in [-1,1]:
						Cast._rod(hinge,Color("#827b61"),Vector3(0,.13,0),Vector3(side*.65,.13,0),.105)
						var rotor:=Cast._orb(hinge,tint.lightened(.42),Vector3(side*.62,.20,0),Vector3(.62,.045,.22))
						rotor.rotation.y=.4*side
				elif id=="rails":
					Cast._rod(hinge,Color("#825737"),Vector3(0,-.82,0),Vector3(0,.82,0),.37)
					for band in 5:
						var y:=(band-2)*.26
						Cast._rod(hinge,tint,Vector3(0,y-.04,0),Vector3(0,y+.04,0),.66)
					Cast._orb(hinge,Color("#fff4c2"),Vector3.UP*.86,Vector3.ONE*.54)
				else:
					var form:="shard" if id=="IX" else "flame"
					for k in 3:
						var at:=Vector3(.20*(k-1),.17 if k==1 else -.17,.12*cos(k*2.))
						var shard:=Cast._part(hinge,Flow.shape(form),tint,at,Vector3(.6,2.0,.58)*(1. if k==1 else .6))
						shard.material_override=Flow.paint(form,tint.lightened(.16*k))
						shard.rotation.z=.5*(k-1)+.2
				moving.append(hinge)
		"WX","WE":
			var wall:=Cast._part(self,breaker(),tint,Vector3.ZERO,Vector3.ONE*(1.1 if id=="WX" else .71))
			wall.material_override=flowing_skin(tint)
			wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for j in 17:
				var x:=(j-8)*.44
				var y:=1.15*sin((j+1)*PI/18.)+.34+.1*sin(x*3.)
				Cast._orb(wall,tint.lightened(.62),Vector3(x,y,1.04-.073*x*x),Vector3(.58,.11,.24))
		"PE":
			Cast._orb(self,tint,Vector3.ZERO,Vector3(1.15,.90,1.04))
			for j in 7: Cast._orb(self,tint.lightened(.3),Vector3(.47*cos(j),.22*sin(j*3),.47*sin(j)),Vector3.ONE*.31)

func animate(dt:float,radius:float) -> void:
	phase+=dt
	match kind:
		"cyclone","PX","LX": rotation.y+=dt*(3.7 if kind=="cyclone" else 5.3)
		"serpent":
			for j in moving.size():
				moving[j].position.x=sin(phase*7.-j*.46)*j*.075
				moving[j].position.y=cos(phase*4.-j*.4)*j*.039
		"rails","DX","IX","FX","furnace":
			for j in moving.size():
				var a:=phase*(1.45 if kind=="rails" else 2.55)+TAU*j/moving.size()
				moving[j].position=Vector3(cos(a)*radius,1.42+.38*sin(a*2.),sin(a)*radius)
				moving[j].rotation.y=-a
