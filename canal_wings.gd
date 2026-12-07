extends RefCounted

# Cross sections of one continuous membrane. Each species has a different leading edge,
# trailing edge and vein pattern. Both sides reuse the same baked vertex-painted mesh.
static var meshes:Dictionary={}
static var skin:StandardMaterial3D
static func point(kind:int,u:float,v:float) -> Vector3:
	var mantle:=kind in [15,17]
	var span:=1.78 if kind==17 else (1.50 if kind==15 else 1.27)
	var arch:=sin(PI*u)
	var lead:=.10+arch*(.49 if kind==10 else .26)-u*u*(.91 if mantle else .22)
	var chord:=maxf(.012,pow(maxf(0.,sin(PI*pow(u,.78))),.70))*(1.08 if kind==10 else 1.32 if mantle else .52)
	if kind==10: chord*=1.-.13*pow(sin(4.*PI*u),2)
	return Vector3(u*span,arch*(.27 if mantle else .16)+sin(v*PI)*arch*.16+u*u*(.34 if kind==17 else .10),lead-v*chord)

static func pigment(k:int,u:float,v:float) -> Color:
	var dark:=Color("#233a40")
	var base:Color={9:Color("#b7dace"),10:Color("#bd85c3"),15:Color("#5aada5"),17:Color("#3e9199")}[k]
	var c:=dark.lerp(base,.46+.44*sin(PI*v))
	var vein:=absf(sin((u*(6 if k==9 else 4)+v*(.4+u*.7))*PI))
	if vein<.14 or v<.08 or v>.95: c=c.darkened(.52)
	if k==10:
		var eye:=Vector2((u-.65)*1.5,v-.55).length()
		if eye<.20: c=Color("#e4bb74") if eye>.12 else dark
	if k in [17,15] and absf(v-(.33+.14*sin(u*PI*2)))<.055: c=Color("#94eee0")
	return c

static func mount(hinge:Node3D,kind:int,side:int) -> void:
	if skin==null:
		skin=StandardMaterial3D.new()
		skin.vertex_color_use_as_albedo=true
		skin.vertex_color_is_srgb=true
		skin.cull_mode=BaseMaterial3D.CULL_DISABLED
		skin.roughness=.48
		skin.albedo_texture=preload("res://fauna_shell.png")
	if not meshes.has(kind):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in [1.,-1.]:
			for i in 30:
				for j in 12:
					var corners:=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]
					if face>0: corners.reverse()
					for corner:Vector2 in corners:
						var u:float=(i+corner.x)/30.
						var v:float=(j+corner.y)/12.
						var p:=point(kind,u,v)
						var du:=point(kind,minf(1.,u+.004),v)-point(kind,maxf(0.,u-.004),v)
						var dv:=point(kind,clampf(u,.005,.995),minf(1.,v+.008))-point(kind,clampf(u,.005,.995),maxf(0.,v-.008))
						var normal:=du.cross(dv).normalized()
						var edge:=maxf(0.,sin(u*PI)*sin(v*PI))
						var marking:=pow(maxf(0.,cos(u*31.+sin(v*4.)*1.3)),9.)
						p.y+=face*edge*(.052+.017*marking)
						var dye:=pigment(kind,u,v)
						if face<0: dye=dye.lightened(.21).lerp(Color("#ebd2a1"),marking*.65)
						st.set_normal(normal*face)
						st.set_color(dye)
						st.set_uv(Vector2(u*2.,v))
						st.add_vertex(p)
		st.index()
		meshes[kind]=st.commit()
	var wing:=MeshInstance3D.new()
	wing.mesh=meshes[kind]
	wing.material_override=skin
	wing.scale.x=side
	hinge.add_child(wing)
	if kind in [9,10]:
		var hind:=MeshInstance3D.new()
		hind.mesh=wing.mesh
		hind.material_override=skin
		hind.position=Vector3(0,-.04,-.24)
		hind.scale=Vector3(side*.72,.85,.83)
		hind.rotation.y=.48*side
		hinge.add_child(hind)
