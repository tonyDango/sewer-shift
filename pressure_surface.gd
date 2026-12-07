extends RefCounted

static var meshes:Dictionary={}
static var paints:Dictionary={}
const QUAD:=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]

static func profile(form:String,u:float,v:float) -> Vector3:
	var a:=u*TAU
	match form:
		"funnel","eddy":
			var twist:=a+v*8.
			var radius:=.26+2.84*pow(v,1.58) if form=="funnel" else .48+.62*sin(v*PI)
			radius*=1.+.105*sin(3.*twist)+.06*cos(7.*a+v*18.)
			return Vector3(radius*cos(a)+.33*v*sin(v*7.),v*(6.6 if form=="funnel" else 2.1)+.11*v*sin(4.*twist),radius*sin(a)+.19*v*cos(v*5.))
		"bell":
			var r:=.45+.23*pow(1.-v,2.)+.29*exp(-v*11.)-.20*pow(v,5.)
			var ridges:=.054*exp(-pow((v-.09)/.037,2.))+.035*exp(-pow((v-.67)/.025,2.))+.034*exp(-pow((v-.82)/.025,2.))
			return Vector3((r+ridges)*cos(a),2.1*v-.83,(r+ridges)*sin(a))
		"scale":
			var b:=PI*v
			var ridges:=1.+.11*pow(absf(cos(3.*a)),5.)*sin(b)
			return Vector3(cos(a)*sin(b)*ridges,.72*sin(a)*sin(b)*ridges,-cos(b))
		"surge":
			var ridge:=pow(maxf(0.,sin(v*PI)),.82)
			var r:=.14+.37*v
			return Vector3(r*cos(a),(.12+.57*ridge)*(.72+.22*sin(a*9.)+.12*sin(a*15.)),r*sin(a))
		"jet":
			var r:=(.34+.08*sin(v*33.+a*3.)+.04*cos(v*71.-2.*a))*(.88+.12*sin(PI*v))
			return Vector3(r*cos(a),v-.5,r*sin(a))
		"shard":
			var r:=maxf(.004,1.-absf(v-.32)/( .68 if v>.32 else .32))
			return Vector3(.56*cos(a)*r+.18*v,v-.5,sin(a)*r*.47)
		_: # An asymmetric licked flame with ribbed shoulders and a curled tip.
			var r:=.48*pow(maxf(.0001,sin(pow(v,.66)*PI)),.77)*(1.+.13*sin(3.*a+v*7.))
			return Vector3(r*cos(a)+.33*v*v,v-.5,r*sin(a)-.20*v*v*v)

static func shape(form:String) -> Mesh:
	if meshes.has(form): return meshes[form]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:=6 if form=="shard" else (48 if form in ["funnel","surge"] else 20)
	var rows:=5 if form=="shard" else (24 if form in ["funnel","jet"] else 12)
	for col in cols:
		for row in rows:
			for pt:Vector2 in QUAD:
				var u:=(col+pt.x)/cols
				var v:=(row+pt.y)/rows
				var du:=profile(form,u+.001,v)-profile(form,u-.001,v)
				var dv:=profile(form,u,minf(1.,v+.001))-profile(form,u,maxf(0.,v-.001))
				st.set_normal(dv.cross(du).normalized())
				st.set_uv(Vector2(u,v))
				st.add_vertex(profile(form,u,v))
	st.index()
	meshes[form]=st.commit()
	return meshes[form]

static func paint(form:String,tint:Color) -> Material:
	var key:=form+tint.to_html()
	if paints.has(key): return paints[key]
	var m:=ShaderMaterial.new()
	m.shader=preload("res://pressure_surface.gdshader")
	m.set_shader_parameter("dye",tint)
	m.set_shader_parameter("mist",form in ["eddy","funnel"])
	m.set_shader_parameter("stone",form=="shard")
	paints[key]=m
	return m
