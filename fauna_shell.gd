extends RefCounted
# Build each species once. Limbs, shell and pincer teeth share a single textured surface.
static var models:Dictionary={}
static var enamel:StandardMaterial3D

static func tube(st:SurfaceTool,path:Array,radii:Array,paint:Color,flatten:float=1.) -> void:
	var rows:Array=[]
	for i in path.size():
		var axis:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		var side:=axis.cross(Vector3.UP if absf(axis.y)<.90 else Vector3.BACK).normalized()
		var up:=side.cross(axis).normalized()
		var row:=PackedVector3Array()
		for j in 13:
			var a:=j*TAU/12.
			row.append(path[i]+(side*cos(a)+up*sin(a)*flatten)*float(radii[i]))
		rows.append(row)
	for i in range(path.size()-1):
		for j in 12:
			for ij:Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				var n:=i+ij.x
				var k:=j+ij.y
				var normal:Vector3=(rows[n][k]-path[n]).normalized()
				st.set_normal(normal)
				st.set_uv(Vector2(k/12.,n/float(path.size()-1)))
				st.set_color(paint.lightened(.13*maxf(0.,normal.y)).darkened(.12 if n==1 else 0.))
				st.add_vertex(rows[n][k])

static func dome(st:SurfaceTool,at:Vector3,ext:Vector3,paint:Color,fluted:bool) -> void:
	for i in 40:
		for j in 16:
			for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var a:=(i+uv.x)*TAU/40.
				var b:=(j+uv.y)*PI/16.
				var n:=Vector3(cos(a)*sin(b),cos(b),sin(a)*sin(b))
				var lip:=pow(sin(b),10.)
				var flare:=1.+lip*(.09+.095*pow(absf(sin(6.*a)),5.)) if fluted else 1.
				var ridge:=pow(absf(cos(3.*a)),9.)*sin(b) if fluted else 0.
				var p:=Vector3(n.x*flare,n.y+.09*ridge,n.z*(1.-.12*n.z)*flare)
				var col:=paint.lerp(Color("#ffe1aa"),.28*ridge+.30*lip)
				if not fluted:
					col=paint.lerp(Color("#a3d8ca"),.54*pow(maxf(0.,cos(n.z*22.+absf(n.x)*3.)),8.))
				st.set_uv(Vector2((i+uv.x)/40.*2.,(j+uv.y)/16.))
				st.set_normal((n/ext).normalized())
				st.set_color(col)
				st.add_vertex(at+p*ext)

static func crab(st:SurfaceTool,boss:bool) -> void:
	var rust:=Color("#af4f36") if boss else Color("#c67946")
	var blue:=Color("#325c61") if boss else Color("#664942")
	var tip:=Color("#e3b581")
	dome(st,Vector3(0,.48,-.15),Vector3(.96,.43,.63),rust,true)
	dome(st,Vector3(0,.24,.02),Vector3(.64,.21,.49),blue,false)
	for sign_x in [-1.,1.]:
		for leg in 4:
			var z:=.26-leg*.22
			var knee:=Vector3(sign_x*(1.08+.13*sin(leg)),.48,z-.12*leg)
			var foot:=Vector3(sign_x*(1.52-.07*leg),.025,z+.13-leg*.18)
			var hip:=Vector3(sign_x*.59,.37,z)
			tube(st,[hip,hip.lerp(knee,.17),hip.lerp(knee,.73),knee,knee.lerp(foot,.16),knee.lerp(foot,.71),foot],[.07,.115,.13,.077,.09,.047,.005],rust,.70)
			tube(st,[knee,knee.lerp(foot,.22),knee.lerp(foot,.28)],[.08,.09,.064],blue,.7)
		var hand:=Vector3(sign_x*1.22,.70,.64)
		tube(st,[Vector3(sign_x*.54,.51,.17),Vector3(sign_x*.78,.51,.29),Vector3(sign_x*1.06,.59,.35),hand,hand+Vector3(0,.02,.14),hand+Vector3(0,.045,.35)],[.10,.18,.11,.26,.31,.16],rust,.82)
		for claw in [-1.,1.]:
			var base:=hand+Vector3(sign_x*claw*.135,.035,.20)
			var end:=hand+Vector3(sign_x*claw*.07,.21,.96-(.10 if claw<0 else 0.))
			var turn:=base+Vector3(sign_x*claw*.20,.12,.38)
			tube(st,[base,base.lerp(turn,.45),turn,turn.lerp(end,.72),end],[.14,.134,.096,.045,.004],tip,.78)
			for tooth in 3:
				var d:=base.lerp(turn,.28+tooth*.28)
				tube(st,[d,d+Vector3(-sign_x*claw*.105,0,.063)],[.045,.004],Color("#eee0bc"))
		for j in 4:
			var base:=Vector3(sign_x*(.84-.06*j),.55,.19-j*.19)
			tube(st,[base,base+Vector3(sign_x*.19,.06,-.12)],[.09,.004],tip)
		if boss:
			for j in 3:
				var base:=Vector3(sign_x*(.34+.1*j),.82,.21-j*.23)
				tube(st,[base,base+Vector3(sign_x*.05,.15,-.04),base+Vector3(sign_x*.15,.32,-.15)],[.14,.087,.004],blue)

static func ventral(st:SurfaceTool,kind:int) -> void:
	var wide:=1.27 if kind in [15,17] else .83
	var tint:=Color("#385761") if kind in [9,10] else Color("#306c73")
	if kind==20: wide=1.04
	dome(st,Vector3(0,.12,-.10),Vector3(.59*wide,.27,.73),tint,false)
	for j in 5:
		var z:=-.55+j*.218
		var width:=(.26+.22*sin((j+1)*PI/6.))*wide
		tube(st,[Vector3(-width,.09,z),Vector3(-width*.62,-.065,z+.04),Vector3(0,-.16,z+.06),Vector3(width*.62,-.065,z+.04),Vector3(width,.09,z)],[.017,.058,.076,.058,.017],Color("#d6cc98"),.57)
		for s in [-1.,1.]:
			tube(st,[Vector3(s*width*.7,-.03,z),Vector3(s*width*.84,-.035,z-.065),Vector3(s*width,.035,z-.12)],[.019,.037,.01],Color("#68b9ab"))

static func mount(parent:Node3D,kind:int) -> void:
	if not models.has(kind):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind in [8,16]: crab(st,kind==16)
		else: ventral(st,kind)
		st.index()
		models[kind]=st.commit()
	if enamel==null:
		enamel=StandardMaterial3D.new()
		enamel.vertex_color_use_as_albedo=true
		enamel.vertex_color_is_srgb=true
		enamel.albedo_texture=preload("res://fauna_shell.png")
		enamel.roughness=.57
		enamel.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mesh:=MeshInstance3D.new()
	mesh.name="Carapace" if kind in [8,16] else "VentralPlates"
	mesh.mesh=models[kind]
	mesh.material_override=enamel
	parent.add_child(mesh)
