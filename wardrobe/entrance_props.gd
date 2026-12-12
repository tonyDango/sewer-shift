extends Node3D

const Art = preload("res://cast.gd")
const Horse = preload("res://wardrobe/parade_horse.gd")
const IVORY := Color("#f6e5b5")
const GOLD := Color("#daaa54")
const INK := Color("#293038")

var accents := preload("res://wardrobe/showpieces.gd").new()
var foley := AudioStreamPlayer.new()
var style: String
var hand_item: Node3D
var vehicle: Node3D
var horse: Horse
var line: MeshInstance3D
var rope_mesh: ImmediateMesh
var reins := ImmediateMesh.new()
var bubbles: Array[Node3D] = []
var wheels: Array[Node3D] = []

func _rod(p: Node3D, color: Color, a: Vector3, b: Vector3, width: float) -> void:
	Art._rod(p,color,a,b,width)

func _box(p: Node3D,c: Color,at: Vector3,size: Vector3,angle := Vector3.ZERO) -> void:
	Art._part(p,Art._shape("box"),c,at,size,angle)

func _ring(p: Node3D, color: Color, inner: float, outer: float, at: Vector3) -> Node3D:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 40
	torus.ring_segments = 10
	return Art._part(p,torus,color,at,Vector3.ONE,Vector3(0,0,PI/2))

func build(id: String) -> void:
	style = id
	add_child(accents)
	# Tie the sound lifetime to the stage so replacing a costume also
	# cancels any hoofbeats, tosses or landings that have not happened yet.
	foley.stream = load("res://audio/atelier/%s.wav" % style)
	foley.volume_db = -11.
	add_child(foley)
	if DisplayServer.get_name()!="headless": foley.play()
	hand_item = Art._group(self,"HandProp",Vector3.ZERO)
	match id:
		"frontier":
			horse = Horse.new()
			horse.name = "PaintedBay"
			add_child(horse)
			var leather := MeshInstance3D.new()
			leather.mesh = reins
			leather.material_override = Art._mat(Color("#48312d"))
			add_child(leather)
		"rider":
			_motorcycle()
		"diver":
			for i in 14:
				var bubble := Art._orb(self,Color("#91dfdf"),Vector3.ZERO,Vector3.ONE*.056)
				Art._orb(bubble,IVORY,Vector3(-.15,.18,.26),Vector3.ONE*.19)
				bubbles.append(bubble)
		"polar":
			_rod(hand_item,Color("#24475a"),Vector3(0,-.61,0),Vector3(0,.18,0),.043)
			_rod(hand_item,GOLD,Vector3(0,.18,0),Vector3(.20,.12,0),.046)
			_rod(hand_item,IVORY,Vector3(.20,.12,0),Vector3(.26,.04,0),.025)
			_rod(hand_item,IVORY,Vector3(0,.16,0),Vector3(-.11,.19,0),.053)
		"ronin":
			_rod(hand_item,Color("#483737"),Vector3(0,-.11,0),Vector3(0,.12,0),.051)
			Art._orb(hand_item,GOLD,Vector3(0,.12,0),Vector3(.14,.026,.096))
			_box(hand_item,Color("#bf8651"),Vector3(0,.415,0),Vector3(.042,.61,.033))
			_rod(hand_item,Color("#d5a275"),Vector3(0,.71,0),Vector3(-.035,.86,0),.032)
		"signal":
			_box(hand_item,IVORY,Vector3.ZERO,Vector3(.30,.18,.021))
			for s in [-1.0,1.0]:
				_rod(hand_item,Color("#956aa3"),Vector3(.144*s,.083,.013),Vector3(0,-.009,.014),.013)
			Art._orb(hand_item,Color("#a14255"),Vector3(0,-.018,.018),Vector3(.038,.042,.012))
		"regent":
			_rod(hand_item,INK,Vector3(0,-.71,0),Vector3(0,.27,0),.036)
			_rod(hand_item,GOLD,Vector3(0,-.73,0),Vector3(0,-.65,0),.042)
			Art._orb(hand_item,GOLD,Vector3(0,.30,0),Vector3(.084,.11,.084))
		"festival":
			_fan()
	if id in ["frontier","rescue","harbor"]:
		rope_mesh = ImmediateMesh.new()
		line = MeshInstance3D.new()
		line.mesh = rope_mesh
		line.material_override = Art._mat(Color("#dbb679") if id!="rescue" else Color("#fcc956"))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)

func _fan() -> void:
	var paper := SurfaceTool.new()
	paper.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var a := lerpf(-1.18,1.18,i/18.0)
		var b := lerpf(-1.18,1.18,(i+1)/18.0)
		var v := Vector3(sin(a),cos(a),0)
		var w := Vector3(sin(b),cos(b),0)
		var ridge := .026*(i%2)
		var next := .026*((i+1)%2)
		for side in [-1,1]:
			var quad := [v*.14+Vector3.BACK*ridge,w*.14+Vector3.BACK*next,w*.55+Vector3.BACK*next,v*.55+Vector3.BACK*ridge]
			for k in ([0,1,2,0,2,3] if side==1 else [2,1,0,3,2,0]):
				paper.set_color(Color("#dc5947") if i%2==0 else Color("#ac3739"))
				paper.add_vertex(quad[k])
		_rod(hand_item,GOLD,Vector3.ZERO,v*.52+Vector3.BACK*(ridge+.005),.013)
		_rod(hand_item,IVORY,v*.505+Vector3.BACK*(ridge+.012),w*.505+Vector3.BACK*(next+.012),.014)
	paper.generate_normals()
	var leaf := MeshInstance3D.new()
	leaf.mesh = paper.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	leaf.material_override = paint
	hand_item.add_child(leaf)
	Art._orb(hand_item,GOLD,Vector3.ZERO,Vector3.ONE*.049)

func _motorcycle() -> void:
	vehicle = Art._group(self,"Scrambler",Vector3.ZERO)
	var chrome := Color("#bcc5bc")
	for z in [-.67,.69]:
		var hub := Art._group(vehicle,"Axle",Vector3(0,.345,z))
		_ring(hub,INK,.231,.344,Vector3.ZERO)
		_ring(hub,chrome,.202,.234,Vector3.ZERO)
		for j in 8:
			var a := j*PI/8
			var tip := Vector3(0,sin(a),cos(a))*.215
			_rod(hub,chrome,-tip,tip,.015)
		wheels.append(hub)
		for s in [-1.0,1.0]:
			_rod(vehicle,chrome,Vector3(.105*s,.345,z),Vector3(.105*s,.84,z*.49),.045)
	Art._orb(vehicle,Color("#843d48"),Vector3(0,.81,.17),Vector3(.38,.34,.62),Vector3(-.12,0,0))
	Art._orb(vehicle,INK,Vector3(0,.81,-.27),Vector3(.36,.13,.56))
	_box(vehicle,INK,Vector3(0,.47,-.02),Vector3(.30,.28,.38))
	for i in 4:
		_box(vehicle,chrome,Vector3(0,.42+i*.055,0),Vector3(.322,.017,.27))
	_rod(vehicle,chrome,Vector3(.16,.33,.20),Vector3(.19,.33,-.68),.067)
	_rod(vehicle,chrome,Vector3(0,.61,.38),Vector3(0,1.36,.38),.062)
	_rod(vehicle,chrome,Vector3(-.34,1.36,.38),Vector3(.34,1.36,.38),.048)
	for side in [-1.0,1.0]:
		_rod(vehicle,INK,Vector3(side*.25,1.36,.38),Vector3(side*.37,1.36,.38),.059)
	Art._orb(vehicle,IVORY,Vector3(0,1.05,.53),Vector3(.20,.20,.14))

# A single dynamic tube follows palm, loop and tail even through a fast turn.
func _rope(mesh: ImmediateMesh, points: PackedVector3Array, radius: float) -> void:
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	var previous_normals := PackedVector3Array()
	for i in points.size():
		var tangent := (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var right := tangent.cross(Vector3.UP if absf(tangent.y)<.86 else Vector3.RIGHT).normalized()
		var up := right.cross(tangent)
		var ring := PackedVector3Array()
		var normals := PackedVector3Array()
		for j in 6:
			var normal := right*cos(j*TAU/6)+up*sin(j*TAU/6)
			ring.append(points[i]+radius*normal)
			normals.append(normal)
		if i>0:
			for j in 6:
				var k := (j+1)%6
				var vertices := PackedVector3Array([previous[j],ring[j],ring[k],previous[j],ring[k],previous[k]])
				var radial := PackedVector3Array([previous_normals[j],normals[j],normals[k],previous_normals[j],normals[k],previous_normals[k]])
				for n in 6:
					mesh.surface_set_normal(radial[n])
					mesh.surface_add_vertex(vertices[n])
		previous = ring
		previous_normals = normals
	mesh.surface_end()

func move_vehicle(model: Node3D, seconds: float) -> void:
	if vehicle==null: return
	var away := smoothstep(1.08,2.25,seconds)
	vehicle.rotation = Vector3(0,deg_to_rad(-68-46*away),.12*(1-away))
	if seconds<1.0:
		vehicle.position = Vector3(model.position.x,0,model.position.z)
	else:
		vehicle.position = Vector3(-.11-3.45*away,0,-.04-.63*away)
	for wheel in wheels: wheel.rotation.x = seconds*13
	vehicle.visible = away<.998

func update(model: Node3D, seconds: float, strength: float) -> void:
	var arms: Array = model.get_meta("arms")
	var hand: Node3D = arms[1][2]
	var palm := to_local(hand.to_global(Vector3(0,-.088,.017)))
	var other_palm := to_local((arms[0][2] as Node3D).to_global(Vector3(0,-.09,0)))
	accents.play(style,seconds,palm,other_palm,model)
	hand_item.position = palm
	hand_item.scale = Vector3.ONE*maxf(.001,strength)
	var yaw := model.rotation.y
	match style:
		"frontier":
			var ride := smoothstep(0,1.45,seconds)
			var depart := smoothstep(1.50,3.28,seconds)
			# Match the saddle directly to the pelvis on the riding beats.
			if seconds<=1.44:
				horse.position = Vector3(model.position.x,model.position.y-.56,model.position.z)
			else:
				horse.position = Vector3(-.26-3.80*depart,0,-.17-.92*depart)
			horse.rotation.y = deg_to_rad(-67+10*ride-42*depart)
			horse.gallop(seconds, .45+.55*maxf(1-ride,depart))
			horse.visible = depart<.998
			var left_bit := to_local(horse.bit.to_global(Vector3(-.13,0,0)))
			var right_bit := to_local(horse.bit.to_global(Vector3(.13,0,0)))
			var loose := smoothstep(1.45,1.85,seconds)
			var held := other_palm.lerp(to_local(horse.to_global(Vector3(0,1.81,.21))),loose)
			var sag := Vector3.DOWN*(.11+.15*loose)
			if horse.visible:
				_rope(reins,PackedVector3Array([left_bit,left_bit.lerp(held,.54)+sag,held,held.lerp(right_bit,.48)+sag,right_bit]),.012)
			elif reins.get_surface_count()>0:
				reins.clear_surfaces()
			var stow := 1.0-smoothstep(1.40,2.19,seconds)
			line.visible = stow>.025
			if line.visible:
				var points := PackedVector3Array([palm])
				var theta := seconds*TAU*1.72
				var radius := (.49+.055*sin(seconds*3))*stow
				var hub := palm+Vector3(0,.19+.10*stow,0)
				for i in 37:
					var a := theta+TAU*i/36
					points.append(hub+Vector3(cos(a)*radius,sin(a)*radius*.27,sin(a)*radius))
				_rope(rope_mesh,points,.0165*maxf(.4,stow))
		"harbor","rescue":
			var retract := smoothstep(1.32,1.93,seconds)
			line.visible = retract<.998
			if line.visible:
				var anchor := Vector3(-1.32,.62,-.46) if style=="harbor" else Vector3(.33,4.9,-.22)
				var grip := other_palm.lerp(anchor,retract)
				var end := palm.lerp(anchor,retract)
				_rope(rope_mesh,PackedVector3Array([anchor,anchor.lerp(grip,.46)+Vector3.DOWN*.055,grip,end,end+Vector3(.035,-.26,.055)*(1-retract)]),.02)
		"regent":
			var toss:=clampf((seconds-.51)/.62,0.,1.)
			hand_item.position+=Vector3(.32,.47,.16)*sin(PI*toss)
			hand_item.rotation=Vector3(0,.45*sin(yaw),TAU*2.*toss-.18)
		"polar":
			hand_item.rotation = Vector3(.12,yaw,.16+.23*(1-smoothstep(.16,.49,seconds)))
		"ronin":
			var draw := smoothstep(.54,.86,seconds)*(1-smoothstep(1.23,1.77,seconds))
			hand_item.rotation = Vector3(.16,yaw,lerpf(-1.66,-1.10,draw))
			hand_item.scale.y *= maxf(.01,draw)
		"festival":
			hand_item.rotation = Vector3(-.18,.34*sin(yaw),.53*sin(seconds*3.1))
			hand_item.scale.x *= .09+.91*smoothstep(.21,.58,seconds)*(1.-smoothstep(1.72,2.18,seconds))
		"signal":
			var toss := clampf((seconds-1.52)/.56,0,1)
			hand_item.position += Vector3(.28,.43,.37)*sin(PI*toss)
			hand_item.rotation = Vector3(0,TAU*toss,.23)
		"diver":
			for i in bubbles.size():
				var age := fposmod(seconds*1.08+i*.137,1.42)
				bubbles[i].position = Vector3(.36+sin(i*2.6+age)*.32,1.6+age*1.08,-.1+sin(i*1.7)*.22)
				var radius := (.020+.041*(i%4)/3.0)*sin(PI*age/1.42)*strength
				bubbles[i].scale = Vector3.ONE*maxf(.001,radius)
