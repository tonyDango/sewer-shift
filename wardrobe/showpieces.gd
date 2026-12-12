extends MeshInstance3D

# One dynamic surface per entrance. All cues are sampled by absolute time,
# including particles and ribbons, so a replay / seek needs no simulation.
const CREAM := Color("#fff1c9")
const BRASS := Color("#f5b950")
const RUBY := Color("#ee224f")
const PINK := Color("#ff8eaa")
const BLACK := Color("#241b39")
const ICE := Color("#aef7ff")
const JADE := Color("#41916a")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var ink := ImmediateMesh.new()
var painting := false

func _init() -> void:
	name="StageAccents"
	mesh=ink
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _tri(c:Color,a:Vector3,b:Vector3,d:Vector3) -> void:
	if not painting:
		ink.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		painting=true
	ink.surface_set_color(c)
	ink.surface_add_vertex(a)
	ink.surface_add_vertex(b)
	ink.surface_add_vertex(d)

func _quad(c:Color,a:Vector3,b:Vector3,d:Vector3,e:Vector3) -> void:
	_tri(c,a,b,d)
	_tri(c,a,d,e)

func _shine(p:Vector3,r:float,angle:float,c:Color=CREAM) -> void:
	if r<.002: return
	for i in 4:
		var a:=angle+PI*.5*i
		var v:=Vector3(cos(a),sin(a),0)*r
		var w:=Z.cross(v)*.13
		_quad(c,p,p+v*.14-w,p+v,p+v*.14+w)

func _card(p:Vector3,rot:Basis,k:float,heart:bool) -> void:
	var dx:=rot.x*k
	var dy:=rot.y*k
	var dz:=rot.z*.0008
	var suit:=RUBY if heart else BLACK
	for layer in 3:
		var x:=dx*(.104-layer*.007)
		var y:=dy*(.151-layer*.007)
		var o:=p+dz*layer
		var col:Color=[BLACK,BRASS,CREAM][layer]
		var a:=x*.86
		var b:=y*.90
		_quad(col,o-x-b,o+x-b,o+x+b,o-x+b)
		_quad(col,o-x+b,o+x+b,o+a+y,o-a+y)
		_quad(col,o-x-b,o+x-b,o+a-y,o-a-y)
	for side:float in [-1.,1.]:
		for j in 2:
			var o:=p+dz*(side*3.)+(-.063*dx+.102*dy)*j
			var x:=dx*(.065 if j==0 else .017)
			var y:=dy*(.075 if j==0 else .020)
			if not heart:
				_quad(suit,o-y,o-x*.77,o+y,o+x*.77)
			else:
				_tri(suit,o-y,o-x+y*.26,o+x+y*.26)
				for h:float in [-.5,.5]:
					var center:=o+x*h+y*.26
					for n in 8:
						var a:=n*PI/8
						var b:=(n+1)*PI/8
						_tri(suit,center,center+x*.50*cos(a)+y*.45*sin(a),center+x*.50*cos(b)+y*.45*sin(b))

func _cards(t:float,palm:Vector3,other:Vector3) -> void:
	var appear:=smoothstep(.61,.82,t)
	var fan:=smoothstep(.81,1.28,t)
	if appear>.001:
		for i in 7:
			var n:=float(i-3)/3.
			var age:=clampf((t-1.50-i*.022)/.91,0.,1.)
			var size:=appear*(1.-smoothstep(.66,1.,age))
			if size<.005: continue
			var roll:=n*fan*.97-.14
			var origin:=palm+Vector3(-.207*sin(roll),.207*cos(roll),.022+.006*i)*appear
			# Fan to either side of the face. The inward cards arc behind
			# the head on their way to the opposite shoulder.
			var path:=Vector3(-n*1.39+(.42 if n<=0. else -.42),.96-.27*absf(n),.38+.26*sin(i*2.6))
			var pos:=origin.lerp(path,1.-pow(1.-age,3.))+U*(3.51*age*(1.-age))
			if n>0.: pos.z-=1.25*sin(PI*minf(age*1.85,1.))
			else: pos.x+=.23*sin(PI*age)
			var rot:=Basis(Z,roll+age*(4.5*n+1.3))*Basis(U,.1+.96*sin(age*PI*(i%3-1)))
			_card(pos,rot,size,i%2==0)
			_shine(pos+rot.y*.19, .061*sin(age*PI),t*3.+n)
	for beat:float in [.52,2.04,2.27]:
		var h:=clampf((t-beat)/.43,0.,1.)
		for side:float in [-1.,1.]:
			var hand:=palm if side>0 else other
			_shine(hand+Vector3(side*(.127+.21*h),.08+.16*h,.07),.12*sin(PI*h),h+.18,PINK)

# A tightly furled centre surrounded by progressively broader, rolled petals.
func _rose(p:Vector3,rot:Basis,size:float) -> void:
	var stem:=p-rot.y*.138*size
	var bud:=p+rot.y*.327*size
	var width:=rot.x*.013*size
	_quad(JADE,stem-width,stem+width,bud+width,bud-width)
	for side:float in [-1.,1.]:
		var q:=p+rot.y*(.14+.035*side)*size
		var tip:=q+rot*Vector3(.135*side,.074,.031)*size
		var rib:=(q+tip)*.5
		_tri(Color("#77bb62"),q,rib+U*.044*size,tip)
		_tri(JADE,q,rib-U*.028*size,tip)
	for i in 17:
		var u:=i/16.
		var m:=rot*Basis(U,i*2.4)
		var rad:=(.024+.136*u)*size
		var base:=bud-m.y*.042*size
		var a:=base+m.z*.34*rad
		var b:=a
		for j in 9:
			var f:=(j-4)/4.
			var lip:=bud+m.y*(.126-.063*u-.035*f*f)*size+m.z*(1.-.42*f*f)*rad+m.x*f*rad*.88
			var edge:=lip+(m.z*.019-m.y*.012)*size*(1.-f*f)
			if j>0:
				_tri(Color("#900e38").lerp(RUBY,.83*u+.13*sin(i*4.)),base,a,lip)
				_quad(RUBY.lerp(PINK,.71*u),a,b,edge,lip)
			a=lip
			b=edge

func _bouquet(t:float,palm:Vector3) -> void:
	var size:=smoothstep(.90,1.16,t)*(1.-smoothstep(2.57,2.74,t))
	var reach:=smoothstep(1.84,2.24,t)
	var rot:=Basis(Z,-.78+.51*reach)*Basis(X,.23+.85*reach)
	if size>.002:
		_rose(palm,rot,size)
		_shine(palm+rot*Vector3(.135,.42,.05),.1*sin(PI*smoothstep(2.19,2.65,t)),t)
	_spray(t-2.57, palm+rot.y*.33, Vector3(.20,1.55,1.11),1.14,1.,RUBY,PINK,27)

func _spray(age:float,start:Vector3,origin:Vector3,r:float,duration:float,col:Color,light:Color,count:int) -> void:
	if age<=0. or age>duration*1.25: return
	for i in count:
		var u:=(age/duration-.047*(i%5))/(1.-.042*(i%4))
		if u<0. or u>=1.: continue
		var a:=i*2.4
		var pos:=start.lerp(origin,smoothstep(0.,.27,u))
		pos+=Vector3(sin(a)*1.52*u,(2.05+.8*sin(3.7*i)-3.2*u)*u,cos(a)*.62*u)*r
		var k:=r*(.028+.009*(i%4))*sin(PI*pow(u,.75))
		var rot:=Basis(Z,a+u*(4.+(i%5)))*Basis(U,cos(i*3.+u*7.)*1.27)
		var v:=rot.y*k*1.29
		var w:=rot.x*k*.89
		var top:=pos+v+rot.z*.71*k
		_quad(col,pos-v,pos-w,top,pos+w)
		_tri(light,pos-w,top,pos+v*.57-w*.76)

func _glide(u:float) -> Vector3:
	return Vector3(1.18*cos(1.84*PI*u-.85),1.89+.61*sin(2.*PI*u+.2),.90*sin(1.84*PI*u-.85+PI))

func _plane(t:float,hand:Vector3) -> void:
	var u:=clampf((t-.36)/2.,0.,1.)
	var p:=(hand+.07*U).lerp(_glide(u),smoothstep(0.,.16,u))
	var f:=(_glide(u+.01)-_glide(u)).normalized()
	var k:=1.-smoothstep(.90,1.,u)
	if k<.002: return
	var wing:=f.cross(U).normalized().rotated(f,cos(7.*u)*.89)*k
	var up:=wing.cross(f)
	var tip:=p+f*.37*k
	var tail:=p-f*.217*k
	_tri(Color("#da7545"),tip,tail,tail-up*.112)
	for s:float in [-1.,1.]:
		var edge:=tail+wing*.278*s+up*.091-f*.051*k
		_tri(CREAM if s>0 else Color("#d4b58c"),tail,tip,edge)
		_tri(RUBY,edge,edge.lerp(tail,.58),edge.lerp(tip,.25)+up*.002)
		_tri(BRASS,tail,tip,tail+wing*s*.037+up*.017)
		for j in 13:
			var a:=u-.006*j
			if a<.15: continue
			var b:=a-.006
			var off:=wing*.135*s
			var v:=U*.012*k
			_tri(CREAM,_glide(a)+off,_glide(b)+off,_glide(a)+off+v*(1.-j/13.))

func _fish(t:float,hand:Vector3,other:Vector3) -> void:
	var k:=smoothstep(.7,1.21,t)*(1.-smoothstep(2.29,2.74,t))
	if k<.002: return
	var u:=smoothstep(1.64,2.40,t)
	var p:=hand.lerp(other,u)+U*(.14-.43*sin(PI*u)+.05*sin(12.*t))+Z*.21
	p.x+=.28*(1.-u)-.20*u
	var f:=X.rotated(Z,.38*cos(t*11.))*k
	var v:=Z.cross(f)
	var tail:=p+f*.115
	var tip:=tail+f*.123+v*.034*sin(27.*t)
	_tri(RUBY,tail,tip-v*.096,tip+v*.115)
	_tri(BRASS,p+v*.07,tail,p+v*.127+f*.084)
	_quad(Color("#ff7438"),p-.155*f,p+.097*v,tail,p-.088*v)
	_tri(CREAM,p-.155*f,p-.021*v+f*.046,p-.088*v)
	for j in 2:
		var q:=p-.08*f+v*.02+Z*(.004+j*.003)
		var a:=f*(.028-j*.014)
		var b:=v*(.028-j*.014)
		_quad(CREAM if j==0 else BLACK,q-a,q+b,q+a,q-b)

func _tape(t:float) -> void:
	var u:=smoothstep(.73,1.49,t)
	if u>=.998: return
	for s:float in [-1.,1.]:
		var prev:=Vector3.ZERO
		var edge:=U
		for j in 25:
			var l:=j/24.
			var whip:=sin(9.*l+15.*u)*u
			var x:=-.73+l*.31+smoothstep(.41,.79,t)*.36+u*(-.31+1.29*l)+.16*whip
			var p:=Vector3(x,1.47+.16*l+.24*whip-.89*u*u,s*(l*1.21+u*.33))
			var w:=Vector3(.063*whip,.059,.007)*(1.-smoothstep(.57,1.,u))
			if j>0:
				for row in 2:
					var col:=BLACK if (row+j)%2==0 else CREAM
					_quad(col,prev+edge*(row-1),p+w*(row-1),p+w*row,prev+edge*row)
				_quad(RUBY,prev+edge,p+w,p+w*1.38,prev+edge*1.38)
			prev=p
			edge=w

func play(style:String, t:float, hand:Vector3, other:Vector3, model:Node3D) -> void:
	ink.clear_surfaces()
	painting=false
	match style:
		"bunny": _cards(t,hand,other)
		"host": _bouquet(t,hand)
		"pilot": _plane(t,hand)
		"diver": _fish(t,hand,other)
		"relay":
			_tape(t)
			_spray(t-.79,Vector3(-.29,1.36,.38),Vector3(-.27,1.34,.39),.87,.87,BRASS,RUBY,21)
		"original","noir":
			var at:=1.18 if style=="original" else 2.06
			var head:Node3D=model.get_meta("head_socket")
			var point:=to_local(head.to_global(Vector3(-.109,.147,.158)))
			_shine(point,.105*sin(PI*smoothstep(at,at+.35,t)),.37+t,ICE)
		"festival":
			_spray(t-.62,hand,Vector3(-.08,2.30,0),1.18,1.67,PINK,CREAM,34)
		"ronin":
			_spray(t-.75,hand,Vector3(0,1.54,.44),1.12,1.26,Color("#e85421"),BRASS,25)
			var u:=smoothstep(.665,1.07,t)
			var dir:=Vector3(1,.233,-.12)
			var p:=Vector3(-1.25+2.27*u,1.22+.52*u,.68)
			var r:=sin(PI*u)
			_quad(CREAM,p-dir*1.28*r,p+U*.035*r,p+dir*.36*r,p-U*.015*r)
		"polar","rescue","rider","frontier","harbor":
			var timing:Dictionary={"polar":1.17,"rescue":1.145,"rider":.52,"frontier":2.23,"harbor":1.23}
			var col:=ICE if style in ["polar","harbor"] else BRASS
			var center:=Vector3(-.20,.085,.29)
			if style=="rider": center.x=.91
			if style=="harbor": center=Vector3(-.85,.64,-.25)
			_spray(t-timing[style],center,center,1.,.83,col,CREAM,29)
		"regent":
			_shine(hand+Z*.09,.16*sin(PI*smoothstep(1.06,1.42,t)),t*3.)
		"signal":
			_spray(t-1.526,hand,Vector3(.25,1.98,.37),.65,.57,Color("#c7f553"),Color("#ecacfc"),17)
	if painting: ink.surface_end()
