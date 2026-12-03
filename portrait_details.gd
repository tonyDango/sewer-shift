extends RefCounted

# Normalized scalp coordinates use +Z toward the face and +Y toward the crown.
# All fibers follow the same crown-to-hairline flow, including the short sideburns.
class Geometry:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var lifts := PackedFloat32Array()
	var faces := PackedInt32Array()
	func vertex(p:Vector3,n:Vector3,c:Color,lift:float=0.0, coverage:float=1.0) -> void:
		points.append(p)
		normals.append(n.normalized())
		colors.append(Color(c,coverage))
		lifts.append(lift)
	func quad(k:int, stride:int) -> void:
		faces.append_array(PackedInt32Array([k,k+1,k+stride,k+1,k+stride+1,k+stride]))
	func mesh(material:Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = faces
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(0,material)
		return result

static var frame_material: StandardMaterial3D
static var frames_cache: Dictionary = {}

static func _material(roughness:float,metal:float,specular:float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = roughness
	m.metallic = metal
	m.metallic_specular = specular
	return m

static func _random(i:int,k:int = 0) -> float:
	return fposmod(sin(float(i)*12.9898+float(k)*78.233+0.637)*43758.5453,1.0)

static func _edge(a:float) -> float:
	a = wrapf(a,-PI,PI)
	var u := absf(a)
	var front := 1.135 - 0.040*sin(2.1*a+0.15)
	# Expose a small window of forehead at the parted end of the fringe.
	front -= 0.034*exp(-pow((a-0.64)/0.25,2))
	# The measured temple point sits just below the arm; the helix stays exposed.
	var temple := lerpf(front,1.545,smoothstep(0.67,1.23,u))
	var sideburn := 0.116*exp(-pow((u-1.41)/0.145,2))
	var above_ear := -0.11*exp(-pow((u-1.76)/0.18,2))
	# The nape descends from the mastoid towards the center of the neck.
	var nape := 0.55*smoothstep(1.84,2.44,u) + 0.31*smoothstep(2.35,3.00,u)
	var waviness := 0.018*sin(a*13.0+0.5)+0.011*cos(a*21.0)
	return temple+sideburn+above_ear+nape+waviness


static func _cap(a:float,phi:float) -> Vector3:
	var rise := cos(phi)
	var radial := sin(phi)
	var crown := pow(maxf(rise,0.0),4.0)
	var track := a + (0.34+0.12*cos(a+0.4))*maxf(0.0,1.0-phi/2.1)
	var gutter := lerpf(.0037,.0075,smoothstep(.2,.88,cos(a)))*sin(29.0*track+0.66*sin(7*track))
	gutter += lerpf(.0016,.0036,smoothstep(.2,.88,cos(a)))*cos(51.0*track+1.1*phi)
	var body := 1.0 + gutter*minf(radial*2,1)
	var front := cos(a)
	var brow := maxf(front,0.0)*smoothstep(0.6,1.25,phi)
	var x := sin(a)*radial*body - crown*0.095
	var z := front*radial*body - crown*0.14 + 0.032*brow
	var y := rise + 0.026*sin(a*2.0-0.3)*radial*crown + gutter*crown*radial*0.32
	return Vector3(x,y,z)

static func _normal(a:float,phi:float) -> Vector3:
	var longitude := _cap(a+0.003,phi)-_cap(a-0.003,phi)
	var latitude := _cap(a,phi+0.003)-_cap(a,phi-0.003)
	return latitude.cross(longitude).normalized()

static func _cap_color(a:float,phi:float) -> Color:
	var v := sin(28*a+4*phi+0.7*sin(6*a))
	var d := 0.46+0.17*v+0.09*cos(a*49.0+phi*7.0)
	return Color("#17191c").lerp(Color("#303236"),d)

static func _shell(g:Geometry) -> void:
	const COLUMNS := 112
	const ROWS := 26
	for row in ROWS+1:
		var t := float(row)/ROWS
		for col in COLUMNS+1:
			var a := TAU*float(col)/COLUMNS - PI
			var phi := lerpf(0.002,_edge(a),t)
			var n := _normal(a,phi)
			var pos := _cap(a,phi)
			g.vertex(pos,n,_cap_color(a,phi),0.0,1.0-0.97*smoothstep(0.91,1.0,t))
			if row<ROWS and col<COLUMNS:
				g.quad(row*(COLUMNS+1)+col,COLUMNS+1)

static func _trajectory(a:float,t:float,drift:float) -> float:
	var root_sweep := 0.27+0.105*cos(a+0.5)
	var front := smoothstep(-0.28,0.78,cos(a))
	return a + root_sweep*pow(1.0-t,1.32) + drift*sin(t*PI) + 0.065*front*(1.0-t)

static func _lock(g:Geometry,id:int,total:int) -> void:
	const ROWS := 15
	const COLS := 6
	var a := -PI+TAU*(float(id)+0.47+0.27*(_random(id,0)-0.5))/total
	var front := smoothstep(0.33,0.85,cos(a))
	var seed := _random(id,1)
	var start := lerpf(0.055,0.28,_random(id,2))
	var end := _edge(a)+lerpf(0.012,0.060,seed)+front*lerpf(0.016,0.111,seed)
	# At the widest part clumps overlap the opaque base. Only the slender fringe
	# projects past that base, keeping the individual tips clean in silhouette.
	var width := TAU/total*lerpf(0.62,0.90,_random(id,3))
	var drift := lerpf(-0.065,0.069,_random(id,4))
	var color := Color("#1b1c1f").lerp(Color("#333438"),0.18+0.69*_random(id,5))
	var offset := g.points.size()
	for row in ROWS+1:
		var t := float(row)/ROWS
		var phi := lerpf(start,end,t)
		var center := _trajectory(a,t,drift)
		var taper := lerpf(0.48,1.0,smoothstep(0.0,0.34,t))*(1.0-0.991*smoothstep(0.66,1.0,t))
		for col in COLS+1:
			var side := -1.0+2.0*col/COLS
			var theta := center+side*width*taper
			var n := _normal(theta,phi)
			var ridge := maxf(0.0,1.0-side*side)
			var lift := (0.0025+0.009*pow(ridge,1.4))*(0.48+0.52*sin(t*PI))*minf(1.0,0.08+t*12.0)
			var pos := _cap(theta,phi)+n*lift
			var across := (_cap(theta+0.009,phi)-_cap(theta-0.009,phi)).normalized()
			var normal := (n+across*side*(0.17+0.14*ridge)*taper).normalized()
			var dye := color.lerp(Color("#49494b"),ridge*0.13*minf(t*4,1.0))
			g.vertex(pos,normal,dye,lift,1.0-0.94*smoothstep(0.80,1.0,t))
			if col<COLS and row<ROWS:
				g.quad(offset+row*(COLS+1)+col,COLS+1)

static func _fiber(g:Geometry,id:int) -> void:
	const ROWS := 10
	var around := -PI + TAU*fmod((id+0.5)*0.61803398875,1.0)
	var front := smoothstep(0.48,0.90,cos(around))
	var start := lerpf(0.09,0.95,_random(id,8))
	var end := _edge(around)+lerpf(0.005,0.044,_random(id,9))+front*0.105*_random(id,10)
	var drift := lerpf(-0.07,0.07,_random(id,11))
	var width := lerpf(0.0020,0.0047,_random(id,12))
	var shade := Color("#26272a").lerp(Color("#525254"),pow(_random(id,13),2.5)*0.77)
	var offset := g.points.size()
	for row in ROWS+1:
		var t := float(row)/ROWS
		var phi := lerpf(start,end,t)
		var progress := clampf((phi-0.13)/(end-0.13),0,1)
		var center := _trajectory(around,progress,drift)
		var taper := maxf(0.018,sin(PI*pow(t,1.12)))
		for col in 2:
			var theta := center + float(col*2-1)*width*taper
			var n := _normal(theta,phi)
			var lift := 0.016+0.012*sin(progress*PI)
			g.vertex(_cap(theta,phi)+n*lift,n,shade,lift)
		if row<ROWS:
			g.quad(offset+row*2,2)

static func _bang(g:Geometry,id:int) -> void:
	const ROWS := 14
	const COLS := 6
	var a := lerpf(-1.14,1.03,(float(id)+0.33+0.45*_random(id,25))/34.0)
	var start := lerpf(0.31,0.81,_random(id,26))
	var exposed := exp(-pow((a-0.64)/0.22,2))
	var end := _edge(a) + lerpf(0.095,0.235,_random(id,27))-exposed*0.018
	var width := lerpf(0.032,0.076,_random(id,28))*(1.0-exposed*0.24)
	var sweep := lerpf(-0.15,0.25,_random(id,29))
	var sway := lerpf(-0.085,0.12,_random(id,30))
	var base := Color("#212126").lerp(Color("#3a3837"),_random(id,31)*0.65)
	var offset := g.points.size()
	for row in ROWS+1:
		var t := float(row)/ROWS
		var phi := lerpf(start,end,t)
		var turn := a + sweep*(1.0-t) + sway*sin(PI*t)+0.022*sin(2.0*PI*t+id)*sin(t*PI)
		var taper := (0.60+0.4*smoothstep(0.0,0.24,t))*(1.0-0.998*smoothstep(0.51,1.0,t))
		for col in COLS+1:
			var side := float(col)*2/COLS-1.0
			var theta := turn+side*width*taper
			var n := _normal(theta,phi)
			var across := (_cap(theta+0.01,phi)-_cap(theta-0.01,phi)).normalized()
			var ridge := 1.0-side*side
			var lift := 0.012+0.023*ridge*sin(PI*t)
			var x := _cap(theta,phi) + n*lift
			var dye := base.lerp(Color("#55524e"),0.11*ridge)
			g.vertex(x,(n+across*side*taper*0.22).normalized(),dye,lift,1.0-0.92*smoothstep(0.70,1.0,t))
			if col<COLS and row<ROWS:
				g.quad(offset+row*(COLS+1)+col,COLS+1)

# Small, individually curved sections emerge from an off-center crown. Roots
# overlap the opaque crop, but the raised tips break the top silhouette in 3D.
static func _crown_lock(g:Geometry,id:int,total:int) -> void:
	const STEPS := 12
	const SIDES := 4
	var angle := TAU*(id+_random(id,46)*0.75)/total-PI
	var root_phi := lerpf(.16,.51,_random(id,47))
	var length := lerpf(.30,.71,_random(id,48))
	var sweep := lerpf(.30,.94,_random(id,49))
	var width := lerpf(.025,.072,_random(id,50))
	var height := lerpf(.015,.051,pow(_random(id,51),1.4))
	var forward := .5+.5*cos(angle)
	var tint := Color("#222123").lerp(Color("#484341"),.62*_random(id,52))
	var start := g.points.size()
	for row in STEPS+1:
		var t := float(row)/STEPS
		var theta := angle+sweep*(1.-t)+.05*sin(PI*t)
		var phi := root_phi+length*t
		var taper := (0.25+.75*smoothstep(0.,.26,t))*(1.-.996*smoothstep(.50,1.,t))
		for col in SIDES+1:
			var side := col*2.0/SIDES-1.0
			var a := theta+side*width*taper
			var n := _normal(a,phi)
			var p := _cap(a,phi)
			var lift := .005 + height*smoothstep(.05,.88,t)*(1.-.16*t)
			p+=n*(lift+.012*(1.-side*side)*sin(PI*t))
			p.y+=height*(.36+.42*forward)*smoothstep(.38,1.,t)
			p.x-=.037*(1.-t)
			p.z-=.115*(1.-t)*(1.-t)
			g.vertex(p,n,tint,lift,1.-.77*smoothstep(.82,1.,t))
			if row<STEPS and col<SIDES:
				g.quad(start+row*(SIDES+1)+col,SIDES+1)

static func _fit_skull(g:Geometry,lm:Dictionary,skull:TriangleMesh) -> void:
	if skull==null:
		return
	var center:Vector3 = lm.get("head_center",Vector3(0,0.194,-0.018))
	var w := float(lm.get("head_width",0.246))
	for i in g.points.size():
		var offset := g.points[i]-center
		var length := offset.length()
		var direction := offset/length
		var query := skull.intersect_segment(center+direction*w*2.3,center)
		if query.is_empty():
			continue
		var skin:Vector3 = query.position
		var clearance := w*(0.010+0.45*g.lifts[i])
		var min_length := center.distance_to(skin)+clearance
		if min_length>length:
			g.points[i] = center + direction*min_length

static func _hair(lm:Dictionary,skull:TriangleMesh) -> ArrayMesh:
	var g := Geometry.new()
	_shell(g)
	for i in 89:
		_lock(g,i,89)
	for i in 223:
		_fiber(g,i)
	for i in 34:
		_bang(g,i)
	for i in 85:
		_crown_lock(g,i,85)
	_fit_cap(g,lm)
	_fit_skull(g,lm,skull)
	return g.mesh(_material(0.58,0.0,0.20))

static func _fit_cap(g:Geometry, lm:Dictionary) -> void:
	var crown:Vector3 = lm.get("crown",Vector3(0,0.361,-0.031))
	var chin:Vector3 = lm.get("chin",Vector3.ZERO)
	var center:Vector3 = lm.get("head_center",Vector3(0,0.194,-0.018))
	var left:Vector3 = lm.get("eye_l",Vector3(-0.053,0.182,0.071))
	var right:Vector3 = lm.get("eye_r",Vector3(0.053,0.182,0.071))
	var forehead:Vector3 = lm.get("forehead",Vector3(0,0.259,0.090))
	var nape:Vector3 = lm.get("nape",Vector3(0,0.102,-0.13))
	var w := float(lm.get("head_width",0.24))
	var depth := float(lm.get("head_depth",0.31))
	var eye_y := (left.y+right.y)*0.5
	var equator := eye_y + (crown.y-chin.y)*0.018
	var width := w*0.525
	var height := crown.y-equator-.017
	var depth_front := maxf(w*0.39,(forehead.z-center.z+w*0.058)/0.978)
	var depth_back := minf(maxf(w*0.48,depth-depth_front),maxf(w*0.53,1.40*(center.z-nape.z)))
	var top_correction := Vector3(crown.x-center.x+0.095*width,0,crown.z-center.z+0.14*depth_back)
	for i in g.points.size():
		var v := g.points[i]
		var n := g.normals[i]
		var depth_axis := depth_front if v.z>0 else depth_back
		var low_back := smoothstep(0.0,0.50,-v.y)*smoothstep(0.15,0.73,-v.z)
		var tail_z := nape.z - (center.z-depth_back*0.86)
		var pos := Vector3(center.x+v.x*width,equator+v.y*height,center.z+v.z*depth_axis)
		pos += top_correction*pow(maxf(0.0,v.y),3)
		pos.z += tail_z*low_back
		var rear := smoothstep(0.018,0.145,-pos.z)
		pos.z -= 0.012*rear*exp(-pow((pos.y-0.202)/0.18,2))
		# The back is fullest above the ear. The clipped lower half narrows
		# on the way to the nape instead of carrying crown width to the neck.
		var nape_taper := (1.-smoothstep(.065,.186,pos.y))*rear
		var parietal := exp(-pow((pos.y-.229)/.098,2.0))
		pos.x *= 1.0+.018*rear+.066*parietal*smoothstep(-.055,.075,-pos.z)-.071*nape_taper
		pos.z -= .008*parietal*rear
		pos.y += .017*maxf(v.y,0.0)*smoothstep(-.03,.077,pos.z)
		pos.z += .014*nape_taper
		pos.y += (nape.y - (equator-height*0.50))*low_back
		g.points[i] = pos
		g.normals[i] = Vector3(n.x/width,n.y/height,n.z/depth_axis).normalized()

static func _smooth(controls:Variant, closed:bool) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for p:Vector3 in controls:
		if pts.is_empty() or pts[-1].distance_squared_to(p)>0.000000001:
			pts.append(p)
	if closed and pts.size()>2 and pts[0].distance_squared_to(pts[-1])<0.000000001:
		pts.resize(pts.size()-1)
	if pts.size()<2:
		return pts
	var n := pts.size()
	var count := n if closed else n-1
	var path := PackedVector3Array()
	var steps := 5 if n<36 else 2
	for i in count:
		var p1 := pts[i]
		var p2 := pts[(i+1)%n]
		var p0 := pts[posmod(i-1,n)] if closed or i>0 else p1
		var p3 := pts[(i+2)%n] if closed or i+2<n else p2
		var span := p1.distance_to(p2)
		var m1 := (p2-p0)*span/maxf(0.00001,p0.distance_to(p1)+span)
		var m2 := (p3-p1)*span/maxf(0.00001,p2.distance_to(p3)+span)
		for j in steps:
			var t := float(j)/steps
			var t2 := t*t
			var t3 := t2*t
			path.append(p1*(2*t3-3*t2+1) + m1*(t3-2*t2+t)+p2*(-2*t3+3*t2)+m2*(t3-t2))
	if not closed:
		path.append(pts[-1])
	return path

static func _tube(g:Geometry,path:PackedVector3Array,width:float,mode:String) -> void:
	if path.size()<2:
		return
	var closed := mode=="rim"
	var min_y := path[0].y
	var max_y := min_y
	for p in path:
		min_y = minf(min_y,p.y)
		max_y = maxf(max_y,p.y)
	var offset := g.points.size()
	var count := path.size()
	const SIDES := 9
	for i in count:
		var previous := path[posmod(i-1,count)] if closed else path[maxi(0,i-1)]
		var following := path[(i+1)%count] if closed else path[mini(i+1,count-1)]
		var tangent := previous.direction_to(following)
		var ref := Vector3.BACK if closed else Vector3.UP
		if absf(ref.dot(tangent))>0.985:
			ref = Vector3.RIGHT
		var v := tangent.cross(ref).normalized()
		var u := v.cross(tangent).normalized()
		var top := smoothstep(0.44,0.88,(path[i].y-min_y)/maxf(0.00001,max_y-min_y))
		var t := float(i)/maxi(1,count-1)
		var radius := width*0.0068
		var dye := Color("#252628")
		if closed:
			radius = width*lerpf(0.0046,0.0087,top)
			dye = Color("#454346").lerp(Color("#1b1c1f"),top)
		elif mode=="arm":
			radius = width*(0.0060+0.0016*(1.0-smoothstep(0.04,0.30,t))+0.0014*smoothstep(0.72,0.97,t))
			dye = Color("#202226").lerp(Color("#454345"),sin(t*PI)*0.35)
		for j in SIDES+1:
			var angle := TAU*float(j)/SIDES
			var normal := (u*cos(angle)+v*sin(angle)).normalized()
			var cross_section := u*cos(angle)*(0.92 if closed else 1.12) + v*sin(angle)
			g.vertex(path[i]+cross_section*radius,normal,dye)
			if j<SIDES and (closed or i<count-1):
				var k := offset+i*(SIDES+1)+j
				var k_next := offset+((i+1)%count)*(SIDES+1)+j
				g.faces.append_array(PackedInt32Array([k,k+1,k_next,k+1,k_next+1,k_next]))

static func _lens(g:Geometry,path:PackedVector3Array) -> void:
	if path.size()<3:
		return
	var center := Vector3.ZERO
	for p in path:
		center += p
	center /= float(path.size())
	center.z += 0.0009
	var start := g.points.size()
	g.vertex(center,Vector3.BACK,Color.WHITE)
	for p in path:
		g.vertex(p-Vector3.BACK*0.00035,(Vector3.BACK+(p-center)*1.18).normalized(),Color.WHITE)
	for i in path.size():
		g.faces.append_array(PackedInt32Array([start,start+i+1,start+((i+1)%path.size())+1]))

static func _fallback_rim(lm:Dictionary,sgn:float) -> Array[Vector3]:
	var el:Vector3 = lm.get("eye_l",Vector3(-0.053,0.182,0.071))
	var er:Vector3 = lm.get("eye_r",Vector3(0.053,0.182,0.071))
	var eye := el if sgn<0 else er
	var span := el.distance_to(er)
	var ring:Array[Vector3] = []
	for o in [Vector2(0.97,0.58),Vector2(0.38,0.97),Vector2(-0.45,0.95),
			Vector2(-0.92,0.57),Vector2(-0.98,-0.10),Vector2(-0.71,-0.83),
			Vector2(-0.03,-1.0),Vector2(0.66,-0.80),Vector2(0.93,-0.21)]:
		ring.append(eye+Vector3(sgn*o.x*span*0.423,(o.y*0.286-0.025)*span,(0.12-0.065*o.x)*span))
	return ring

static func _add(parent:Node3D,label:String,mesh:Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

static func attach(parent:Node3D, lm:Dictionary) -> void:
	var key := hash(lm)
	if not frames_cache.has(key):
		var cranium := parent.get_node_or_null("CranialVault") as MeshInstance3D
		var skull: TriangleMesh = cranium.mesh.generate_triangle_mesh() if cranium != null else null
		var hair := _hair(lm,skull)
		var metal := Geometry.new()
		var glass := Geometry.new()
		var width := float(lm.get("head_width",0.24))
		var rims:Array = lm.get("eyeglass_rims",[])
		var arms:Array = lm.get("eyeglass_arms",[])
		var bridge:Variant = lm.get("eyeglass_bridge",[])
		var fallback_bridge:Array[Vector3] = []
		for i in 2:
			var sgn := -1.0 if i==0 else 1.0
			var controls:Variant = rims[i] if i<rims.size() else []
			var fallback:bool = controls.size()<5
			if fallback:
				controls = _fallback_rim(lm,sgn)
			var curve := _smooth(controls,true)
			_tube(metal,curve,width,"rim")
			_lens(glass,curve)
			if fallback:
				fallback_bridge.append(controls[3])
			else:
				var inner:Vector3 = controls[0]
				for p:Vector3 in controls:
					if absf(p.x)<absf(inner.x):
						inner = p
				fallback_bridge.append(inner)
			var arm:Variant = arms[i] if i<arms.size() else []
			if arm.size()<2:
				var hinge:Vector3 = controls[0]
				var ear:Vector3 = lm.get("ear_l" if i==0 else "ear_r",Vector3(sgn*width*0.51,0.162,-0.051))
				var temple:Vector3 = Vector3(ear.x,ear.y+width*0.13,hinge.z-width*0.20)
				arm = [hinge,temple,ear+Vector3(sgn*width*0.018,width*0.12,0),ear+Vector3(0,width*0.043,-width*0.10)]
			_tube(metal,_smooth(arm,false),width,"arm")
		if bridge.size()<2:
			bridge = [fallback_bridge[0],(fallback_bridge[0]+fallback_bridge[1])*0.5+Vector3(0,width*0.015,width*0.009),fallback_bridge[1]]
		_tube(metal,_smooth(bridge,false),width,"bridge")
		if frame_material==null:
			frame_material = _material(0.34,0.43,0.42)
		var lens_material := ShaderMaterial.new()
		lens_material.shader = preload("res://character/optics.gdshader")
		frames_cache[key] = [hair,metal.mesh(frame_material),glass.mesh(lens_material)]
	var meshes:Array = frames_cache[key]
	_add(parent,"CombedShortHair",meshes[0])
	_add(parent,"OpticalFrame",meshes[1])
	_add(parent,"ClearLenses",meshes[2])
