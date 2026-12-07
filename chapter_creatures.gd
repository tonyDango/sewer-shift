extends RefCounted
const Cast=preload("res://cast.gd")
const IRON:=Color("#485257")
const BRASS:=Color("#d69f55")
const WAX:=Color("#ffdfa1")
const CLOTH:=Color("#732f50")
const BONE:=Color("#e9d0a3")
const ASH:=Color("#41343e")
const COAL:=Color("#6a3331")
const FIRE:=Color("#ff8b36")
static var cache:Dictionary={}

# A tapered, bent horn has a definite silhouette even viewed straight from the side.
static func horn(p:Node3D,path:Array,radii:Array,tint:Color) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array=[]
	for j in path.size():
		var d:Vector3=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		var a:=d.cross(Vector3.BACK if absf(d.z)<.9 else Vector3.UP).normalized()
		var b:=d.cross(a).normalized()
		var ring:=PackedVector3Array()
		for i in 10:
			var t:=i*TAU/10.
			ring.append(path[j]+(a*cos(t)+b*sin(t))*float(radii[j]))
		rings.append(ring)
	for j in path.size()-1:
		for i in 10:
			for idx:Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(0,1),Vector2i(0,0),Vector2i(1,0),Vector2i(1,1)]:
				var point:Vector3=rings[j+idx.x][(i+idx.y)%10]
				st.set_normal((point-path[j+idx.x]).normalized())
				st.add_vertex(point)
	st.index()
	Cast._part(p,st.commit(),tint,Vector3.ZERO)

static func plate(p:Node3D,at:Vector3,outline:Array,depth:float,c:Color) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xy:=PackedVector2Array()
	for pt:Vector2 in outline: xy.append(pt)
	var ix:=Geometry2D.triangulate_polygon(xy)
	for face in [-1.,1.]:
		for k in range(0,ix.size(),3):
			for j in ([0,2,1] if face>0. else [0,1,2]):
				var v:=xy[ix[k+j]]
				st.set_normal(Vector3.BACK*face)
				st.add_vertex(Vector3(v.x,v.y,depth*face))
	for i in xy.size():
		var a:=xy[i]
		var b:=xy[(i+1)%xy.size()]
		var normal:=Vector3(b.y-a.y,a.x-b.x,0).normalized()
		for v in [Vector3(a.x,a.y,depth),Vector3(b.x,b.y,-depth),Vector3(b.x,b.y,depth),Vector3(a.x,a.y,depth),Vector3(a.x,a.y,-depth),Vector3(b.x,b.y,-depth)]:
			st.set_normal(normal)
			st.add_vertex(v)
	st.index()
	Cast._part(p,st.commit(),c,at)

static func candle(p:Node3D,at:Vector3,h:float) -> void:
	Cast._rod(p,BRASS,at,at+Vector3.UP*.07,.22)
	Cast._rod(p,WAX,at+Vector3.UP*.06,at+Vector3.UP*h,.115)
	horn(p,[at+Vector3.UP*h,at+Vector3(.02,h+.09,0),at+Vector3(-.02,h+.22,0)],[.03,.058,.005],FIRE)

static func tool_head(p:Node3D,at:Vector3) -> void:
	Cast._rod(p,IRON,at,at+Vector3.UP*1.02,.09)
	plate(p,at+Vector3.UP*1.02,[Vector2(-.25,.14),Vector2(-.19,-.12),Vector2(.14,-.18),Vector2(.32,.05),Vector2(.29,.27),Vector2(.13,.08),Vector2(-.04,.04),Vector2(-.10,.27)],.057,BRASS)

static func mount(p:Node3D,id:int) -> void:
	if not cache.has(id):
		var raw:=Node3D.new()
		sculpt(raw,id)
		cache[id]=Cast._fuse(raw)
		raw.free()
	var item:=MeshInstance3D.new()
	item.name="ChapterRegalia"
	item.mesh=cache[id]
	p.add_child(item)

static func sculpt(p:Node3D,id:int) -> void:
	match id:
		21,11,19,8,16:
			if id==21:
				Cast._orb(p,Color("#c69743"),Vector3(0,.99,.05),Vector3(.98,.37,.80))
				Cast._orb(p,BRASS,Vector3(0,.96,.18),Vector3(1.08,.08,.92))
				Cast._orb(p,WAX,Vector3(0,1.02,.44),Vector3(.24,.20,.15))
				tool_head(p,Vector3(-.56,.16,.13))
			elif id==11:
				for s in [-1.,1.]:
					horn(p,[Vector3(s*.28,.66,-.35),Vector3(s*.62,1.08,-.42),Vector3(s*.66,1.34,-.24)],[.17,.13,.025],IRON)
				Cast._orb(p,BRASS,Vector3(0,.65,-.51),Vector3(.86,.89,.71))
			elif id==19:
				for j in 3:
					Cast._part(p,Cast._shape("box"),IRON,Vector3(0,.30+j*.16,.68+j*.035),Vector3(1.52,.12,.29))
			else:
				for s in [-1.,1.]:
					Cast._rod(p,BRASS,Vector3(s*.49,.78,-.28),Vector3(s*.66,1.05,-.38),.13)
				if id==16: tool_head(p,Vector3(.73,.65,-.36))
		22,25:
			var hell:=id==25
			var skin:=COAL if hell else Color("#867365")
			Cast._orb(p,skin,Vector3(0,.38,-.29),Vector3(1.,.71,1.45))
			Cast._orb(p,skin,Vector3(0,.50,.62),Vector3(.64,.34,.62))
			Cast._orb(p,ASH,Vector3(0,.54,.89),Vector3(.26,.19,.14))
			for s in [-1.,1.]:
				horn(p,[Vector3(s*.29,.88,.10),Vector3(s*.43,1.07,.03),Vector3(s*.45,1.27,-.07)],[.17,.11,.003],skin)
				for z in [-.67,.34]:
					horn(p,[Vector3(s*.32,.36,z),Vector3(s*.43,.16,z-.10),Vector3(s*.48,.05,z+.16)],[.13,.105,.065],ASH)
				if hell:
					horn(p,[Vector3(s*.21,.46,.78),Vector3(s*.23,.28,.82),Vector3(s*.20,.18,.83)],[.08,.045,.004],BONE)
			horn(p,[Vector3(0,.37,-.68),Vector3(0,.38,-1.12),Vector3(.12,.64,-1.46),Vector3(.30,.75,-1.54)],[.13,.105,.06,.008],FIRE if hell else skin)
		23,24,13,10,15,17:
			if id in [23,24,13]:
				for s in [-1.,1.]:
					plate(p,Vector3(s*.39,.50,.13),[Vector2(-.23,.40),Vector2(.22,.38),Vector2(.29,-.35),Vector2(0,-.51),Vector2(-.26,-.32)],.15,CLOTH)
				if id==23:
					Cast._orb(p,IRON,Vector3(0,.93,0),Vector3(.97,.40,.88))
					plate(p,Vector3(0,.82,.43),[Vector2(-.37,.12),Vector2(.37,.12),Vector2(.32,-.10),Vector2(0,-.22),Vector2(-.32,-.10)],.045,IRON)
					for slit in [-1,0,1]: Cast._rod(p,BRASS,Vector3(slit*.14,.71,.49),Vector3(slit*.14,.81,.49),.022)
					var rim:=[Vector2(-.38,.39),Vector2(0,.53),Vector2(.38,.39),Vector2(.33,-.16),Vector2(0,-.49),Vector2(-.33,-.16)]
					plate(p,Vector3(-.59,.58,.47),rim,.075,BRASS)
					plate(p,Vector3(-.59,.58,.56),rim.map(func(x): return x*.86),.025,Color("#465366"))
					Cast._rod(p,BRASS,Vector3(-.59,.30,.61),Vector3(-.59,.87,.61),.061)
				else:
					var base:=Vector3(.66,.14,.26)
					Cast._rod(p,BRASS,base,base+Vector3.UP*1.24,.08)
					for j in [-1,0,1]:
						var at:=base+Vector3(j*.18,1.22-.09*abs(j),0)
						Cast._rod(p,BRASS,base+Vector3.UP*1.05,at,.055)
						candle(p,at,.18+.11*(1.-abs(j)))
					if id==13: Cast._orb(p,Color("#82e7b2"),Vector3(0,1.22,0),Vector3(.48,.48,.48))
			else:
				for s in [-1.,1.]:
					var root:=Vector3(s*.31,1.01,.04)
					horn(p,[root,root+Vector3(s*.17,.30,-.13),root+Vector3(s*.30,.53,-.33)],[.115,.081,.005],BRASS if id==10 else BONE)
				if id==17:
					Cast._orb(p,Color("#626676"),Vector3(0,.64,.52),Vector3(.83,.37,.92))
					for s in [-1.,1.]:
						for j in 3:
							var tooth:=Vector3(s*.29,.57,.60+j*.13)
							horn(p,[tooth,tooth+Vector3(0,-.16,0)],[.046,.005],BONE)
					for j in 5:
						horn(p,[Vector3(0,.80-j*.07,-.35-j*.25),Vector3(0,1.16-j*.085,-.50-j*.25)],[.12,.006],Color("#91576d"))
		_:
			var boss:=id==18
			for s in [-1.,1.]:
				var base:=Vector3(s*.34,.93,-.02)
				var spread:=1.6 if boss else 1.
				horn(p,[base,base+Vector3(s*.29,.08,-.03)*spread,base+Vector3(s*.42,.36,-.16)*spread,base+Vector3(s*.27,.62,-.23)*spread],[.17,.15,.09,.004],BONE)
				var shoulder:=Vector3(s*.56,.69,-.02)
				plate(p,shoulder,[Vector2(-.31,.13),Vector2(-.18,.31),Vector2(.25,.20),Vector2(.31,-.08),Vector2(.08,-.24),Vector2(-.29,-.10)],.25,ASH)
				if boss or id==26:
					for j in 3:
						var at:=shoulder+Vector3(s*.09*j,.14,-j*.12)
						horn(p,[at,at+Vector3(s*.22,.34,-.14)],[.10,.006],FIRE)
			if boss:
				plate(p,Vector3(0,.49,.52),[Vector2(-.42,.15),Vector2(-.27,.28),Vector2(0,.17),Vector2(.27,.28),Vector2(.42,.15),Vector2(.24,-.13),Vector2(0,-.31),Vector2(-.24,-.13)],.085,ASH)
				for s in [-1.,1.]:
					horn(p,[Vector3(s*.27,.63,.62),Vector3(s*.14,.57,.65),Vector3(0,.35,.61)],[.044,.034,.01],FIRE)
					var jaw:=Vector3(s*.27,.44,.44)
					horn(p,[jaw,jaw+Vector3(s*.04,.09,.19),jaw+Vector3(s*.03,.29,.22)],[.093,.081,.006],BONE)
				for j in range(-2,3):
					var crown:=Vector3(j*.18,1.05,.16-abs(j)*.08)
					horn(p,[crown,crown+Vector3(j*.03,.16,-.01),crown+Vector3(j*.055,.56-abs(j)*.1,-.05)],[.12,.085,.003],FIRE)
			if id in [27,18]:
				var h:=Vector3(.83,.53,.18)
				Cast._rod(p,ASH,h-Vector3.UP*.51,h+Vector3.UP*.62,.11)
				plate(p,h+Vector3.UP*.63,[Vector2(-.43,-.12),Vector2(-.37,.30),Vector2(0,.54),Vector2(.43,.30),Vector2(.40,-.17),Vector2(.13,-.01),Vector2(-.09,.07)],.1,FIRE)
			elif id==14:
				for j in 3: Cast._rod(p,FIRE,Vector3(.48,.91,.30+j*.15),Vector3(.48,.91,.36+j*.15),.46)
			elif id==9:
				for s in [-1.,1.]:
					horn(p,[Vector3(s*.35,.34,0),Vector3(s*.32,-.12,-.1),Vector3(s*.50,-.44,-.19)],[.15,.09,.01],FIRE)
