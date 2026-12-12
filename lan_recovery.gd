extends Node3D

# Only the rig pivots. The replicated player transform stays on the floor.
const Body=preload("res://keeper_body.gd")
const DURATION:=1.68
const FOAM:=Color("#bdffed")
const GOLD:=Color("#ffce65")
const MINT:=Color("#4bfad3")
var mesh:=ImmediateMesh.new()
var caption:Label3D
var cells:Array[Label3D]=[]
var previous:=100
var pulse_at:=-1.

static func restore(body:Node3D,gun:Node3D) -> void:
	var fx:=body.get_node_or_null("Lifeline")
	if fx:
		body.remove_child(fx)
		fx.queue_free()
	if is_instance_valid(gun): gun.show()
	var rig:Node3D=body.get_meta("rig")
	rig.transform=Transform3D.IDENTITY
	Body.animate_hero(body,0.,0.,0.,1,false)

static func pose(body:Node3D,gun:Node3D,t:float,hp:int,slot:int,own:bool) -> void:
	var fx=body.get_node_or_null("Lifeline")
	if not fx:
		fx=new()
		fx.name="Lifeline"
		body.add_child(fx)
	if is_instance_valid(gun): gun.hide()
	var rising:=hp==0
	Body.inspect_pose(body,0.)
	var rig:Node3D=body.get_meta("rig")
	var chest:Node3D=body.get_meta("trunk")
	var head:Node3D=body.get_meta("head_socket")
	# Fold the knees before the shoulders roll back. The second impulse
	# is shorter than the initial fall and settles on the shoulder blades.
	var fold:=smoothstep(0.,.39,t)
	var roll:=smoothstep(.26,.76,t)
	var land:=smoothstep(.78,.95,t)-smoothstep(.95,1.10,t)
	var flat:=roll
	var bend:=fold-roll
	var spread:=roll*.45+sin(PI*roll)*.64
	var hip:=Vector3(0,lerpf(1.244,.275,fold)+.042*land,-.29*bend)
	var tilt:=-.34*bend-1.55*roll+.055*land
	var lean:=.58*bend
	var toss:=.17*sin(roll*PI)
	var air:=0.
	if rising:
		var float_up:=smoothstep(.06,1.02,t)
		flat=1.-float_up
		air=smoothstep(0.,.73,t)-smoothstep(1.02,1.37,t)
		bend=smoothstep(1.16,1.37,t)-smoothstep(1.37,DURATION,t)
		hip=Vector3(0,lerpf(.275,1.244,float_up)+.84*air-.34*bend,0)
		tilt=-1.55*flat-.11*air
		lean=-.08*air+.48*bend
		toss=0.
		spread=.45*flat+1.22*air+.48*bend
	rig.rotation=Vector3(tilt,0,toss)
	rig.position=hip-rig.basis*Vector3.UP*1.244
	chest.rotation=Vector3(lean,.04*bend,.04*flat)
	head.rotation=Vector3(.13*flat+.33*bend-.22*air,.26*flat,.08*flat)
	for i in 2:
		var side:=float(i*2-1)
		var arm:Array=body.get_meta("arms")[i]
		var leg:Array=body.get_meta("legs")[i]
		arm[0].rotation=Vector3(.045-.48*bend-.14*flat,.1*side,(.20+spread+.14*side*flat)*side)
		arm[1].rotation=Vector3(-.16-.64*bend-.12*air,0.,-.08*side)
		arm[2].rotation=Vector3(.09,.56*side*flat-.62*side*air,-.15*side*air)
		var knee:=bend*(1.82 if not rising else 1.49)+flat*(.61 if i==0 else .20)+air*(.52 if i==0 else .17)
		leg[0].rotation=Vector3(-knee*(.70 if not rising else .53),side*(.09+.32*flat),side*(.04+.16*flat+.1*air))
		leg[1].rotation=Vector3(knee,0.,0.)
		leg[2].rotation=Vector3(-.41*knee+.18*air,.09*side,0.)
	# Solve sole contact in rig space, before the deferred skeleton update.
	# Either heel or toe can become the support point during the roll.
	var lift:=0.
	for leg in body.get_meta("legs"):
		var ankle:Transform3D=rig.transform*leg[0].transform*leg[1].transform*leg[2].transform
		for z in [-.08,.205]:
			lift=maxf(lift,-(ankle*Vector3(0.,-.108,z)).y)
	rig.position.y+=lift
	fx.paint(t,hp,slot,own,hip.y+lift)

func _label(px:int) -> Label3D:
	var tag:=Label3D.new()
	tag.font=preload("res://ui/pump_style.gd").FACE
	tag.font_size=px
	tag.pixel_size=.0042
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.outline_size=9
	tag.outline_modulate=Color("#092526")
	add_child(tag)
	return tag

func _ready() -> void:
	var art:=MeshInstance3D.new()
	art.mesh=mesh
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	art.material_override=mat
	add_child(art)
	caption=_label(38)
	for i in 5:
		var bar:=_label(44)
		bar.text="━"
		bar.offset=Vector2((i-2)*50,-44)
		cells.append(bar)

func _tri(a:Vector3,b:Vector3,c:Vector3,tint:Color,end:Color) -> void:
	mesh.surface_set_color(tint)
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)
	mesh.surface_set_color(end)
	mesh.surface_add_vertex(c)

func _spark(center:Vector3,r:float,tint:Color) -> void:
	for j in 4:
		var a:=center+Vector3(cos(j*PI*.5),0,sin(j*PI*.5))*r
		var b:=center+Vector3(cos((j+1)*PI*.5),0,sin((j+1)*PI*.5))*r
		_tri(a,b,center+Vector3.UP*r*2.6,tint,Color.WHITE)
		_tri(b,a,center-Vector3.UP*r*1.6,tint,Color(tint,.22))

func paint(t:float,hp:int,slot:int,own:bool,height:float) -> void:
	if hp!=previous:
		previous=hp
		pulse_at=t
	var pulse:=1.-smoothstep(0.,.26,t-pulse_at)
	var rise:=hp==0
	caption.visible=not own and not rise and t>.57
	caption.text="P%d   救援  %d"%[slot,hp]
	caption.modulate=GOLD.lerp(Color.WHITE,pulse)
	caption.position.y=height+1.14
	for i in 5:
		cells[i].visible=caption.visible
		cells[i].position=caption.position
		cells[i].modulate=GOLD if hp>20*i else Color("#42605b")
	mesh.clear_surfaces()
	if not rise and t<.46: return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if not rise:
		for i in 7:
			var a:=TAU*i/7.+t*.65
			_spark(Vector3(.64*cos(a),.21+.07*sin(3.*a+t),1.16*sin(a)),.023+pulse*.064,GOLD.lerp(FOAM,pulse))
	else:
		var fade:=1.-smoothstep(1.22,DURATION,t)
		var envelope:=smoothstep(0.,.19,t)*fade
		# Twisting ribbons of water travel up a fluted column, split into
		# bright droplets at the crest, then drain away as the feet land.
		for i in 36:
			var angle:=TAU*i/36.+t*1.8
			var axis:=Vector3(cos(angle),0,sin(angle))
			var radius:=.58+.22*sin(angle*4.+t*6.)
			var p:=axis*radius+Vector3.UP*.035
			var w:=axis.cross(Vector3.UP)*.12
			var top:=Vector3.UP*(1.4+2.95*envelope+.54*sin(angle*6.))+axis*.48
			_tri(p-w,p+w,top,Color(MINT,.53*envelope),Color(FOAM,0.))
			var v:=fmod(float(i)*.38197+t*.94,1.)
			_spark(axis*(.68+.31*v)+Vector3.UP*(.15+3.72*v),(.021+.038*sin(v*PI))*fade,GOLD if i%4==0 else FOAM)
		for j in 3:
			var prev:=Vector3.ZERO
			for i in 29:
				var u:=float(i)/28.
				var a:=j*TAU/3.+u*4.5-t*6.5
				var point:=Vector3(cos(a),0,sin(a))*(.98-.31*u)+Vector3.UP*(.04+3.66*u*envelope)
				if i>0:
					var width:=Vector3.UP*.21*envelope*sin(PI*u)
					_tri(prev,point,point+width,Color(FOAM,.88*envelope),Color(MINT,.03))
					_tri(point+width,prev+width,prev,Color(MINT,.03),Color(FOAM,.88*envelope))
				prev=point
	mesh.surface_end()
