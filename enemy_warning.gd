extends RefCounted

const Moves = preload("res://enemy_moves.gd")
const AMBER := Color("#ffd27a")
const CRIMSON := Color("#ff2d50")
const AZURE := Color("#37beff")
const VIOLET := Color("#c58aff")
static var materials := {}

static func _material(tint: Color) -> StandardMaterial3D:
	if not materials.has(tint):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = tint
		materials[tint] = m
	return materials[tint]

static func _line(mesh: ImmediateMesh, a: Vector3, b: Vector3, thickness: float) -> void:
	var delta := b-a
	var side := Vector3(-delta.z,0,delta.x).normalized()*thickness*0.5
	for vertex: Vector3 in [a-side,a+side,b+side,a-side,b+side,b-side]:
		mesh.surface_add_vertex(vertex)

# These small cut-outs are always brass until the corresponding input window
# opens. Crossed blades and separated chevrons stay legible without color.
static func _duel_mark(mesh: ImmediateMesh, guard: int, at: float) -> void:
	if guard==Moves.Guard.RED:
		for side in [-1.0,1.0]:
			_line(mesh,Vector3(-side*0.27,0,at-0.23),Vector3(side*0.26,0,at+0.27),0.066)
			_line(mesh,Vector3(-side*0.29,0,at-0.06),Vector3(-side*0.12,0,at-0.23),0.064)
	elif guard==Moves.Guard.EVADE:
		for side in [-1.0,1.0]:
			_line(mesh,Vector3(side*0.20,0,at-0.21),Vector3(side*0.46,0,at),0.070)
			_line(mesh,Vector3(side*0.46,0,at),Vector3(side*0.20,0,at+0.21),0.070)

static func clear(body: Node3D) -> void:
	if not body.has_meta("attack_warning"):
		return
	var node := body.get_meta("attack_warning") as MeshInstance3D
	if is_instance_valid(node):
		node.visible = false
		node.queue_free()
	body.remove_meta("attack_warning")

static func pulse(body: Node3D, guard: int) -> void:
	if not body.has_meta("attack_warning"): return
	var node := body.get_meta("attack_warning") as MeshInstance3D
	if guard==Moves.Guard.RED:
		node.material_override=_material(CRIMSON)
	elif guard==Moves.Guard.EVADE:
		node.material_override=_material(AZURE)
	else:
		node.material_override=null

static func show(body: Node3D, arena: Node3D, center: Vector3, aim: Vector3, beat: Array, travel: float) -> void:
	clear(body)
	var mesh := ImmediateMesh.new()
	var radius := float(beat[Moves.REACH])
	var width := float(beat[Moves.WIDTH])
	var form := int(beat[Moves.FORM])
	var tint := VIOLET if not body.get_meta("boss_duel",false) and beat[Moves.GUARD] == Moves.Guard.EVADE else AMBER
	if form == Moves.Form.STREAM: tint=Color("#c2ef63")
	elif form == Moves.Form.SHOCKWAVE: tint=Color("#ffb573")
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_material(tint))
	match form:
		Moves.Form.STREAM:
			# Long dashed borders leave the floor and other attacks legible in a crowd.
			for side in [-1.0,1.0]:
				var yaw: float = side*width
				var heading := Vector3(sin(yaw),0,cos(yaw))
				var offset := Vector3(side*0.41,0.0,0)
				for dash in 9:
					var a := (float(dash)+0.1)/9.0
					var b := (float(dash)+0.78)/9.0
					_line(mesh,offset+heading*radius*a,offset+heading*radius*b,0.075)
				_line(mesh,heading*(radius-0.5)+offset*1.65,heading*radius+offset,0.085)
			for j in 16:
				var a := lerpf(-width,width,float(j)/16.0)
				var b := lerpf(-width,width,float(j+1)/16.0)
				if width>0.001:
					_line(mesh,Vector3(sin(a),0,cos(a))*radius,Vector3(sin(b),0,cos(b))*radius,0.055)
		Moves.Form.SHOCKWAVE:
			for j in 56:
				var a := TAU*float(j)/56.0
				var b := TAU*(float(j)+0.60)/56.0
				var unit := Vector3(sin(a),0,cos(a))
				var after := Vector3(sin(b),0,cos(b))
				_line(mesh,unit*radius,after*radius,0.065)
				_line(mesh,unit*1.15,after*1.15,0.105)
				if j%7 == 0:
					var side := Vector3(unit.z,0,-unit.x)
					_line(mesh,unit*1.36-side*0.16,unit*1.72,0.1)
					_line(mesh,unit*1.72,unit*1.36+side*0.16,0.1)
		Moves.Form.LANE:
			var length := travel+radius
			for side in [-1.0,1.0]:
				_line(mesh,Vector3(side*width,0,0),Vector3(side*width,0,length),0.055)
				_line(mesh,Vector3(side*width,0,length-0.34),Vector3(0,0,length),0.055)
		Moves.Form.FAN, Moves.Form.BOLT:
			var spread: Array = [-width,0.0,width] if form==Moves.Form.FAN else [0.0]
			for yaw: float in spread:
				_line(mesh,Vector3.ZERO,Vector3(sin(yaw),0,cos(yaw))*clampf(travel+1.0,2.4,11.0),0.045)
		_:
			var half_angle := deg_to_rad(width) if form == Moves.Form.CONE else PI
			var steps := ceili(half_angle*12.0)
			var last := Vector3(-sin(half_angle),0,cos(half_angle))*radius
			if form == Moves.Form.CONE:
				_line(mesh,last,last*0.73,0.055)
			for i in range(1,steps+1):
				var angle := lerpf(-half_angle,half_angle,float(i)/steps)
				var next := Vector3(sin(angle),0,cos(angle))*radius
				_line(mesh,last,next,0.070)
				last = next
			if form == Moves.Form.CONE:
				_line(mesh,last,last*0.73,0.055)
			else:
				for i in 4:
					var axis := Vector3(sin(i*PI/2),0,cos(i*PI/2))
					var crosswise := Vector3(-axis.z,0,axis.x)
					_line(mesh,axis*(radius-0.28)+crosswise*0.16,axis*(radius-0.07),0.065)
					_line(mesh,axis*(radius-0.28)-crosswise*0.16,axis*(radius-0.07),0.065)
	if body.get_meta("boss_duel",false):
		_duel_mark(mesh,beat[Moves.GUARD],maxf(1.05,radius-0.58))
	mesh.surface_end()
	var vis := MeshInstance3D.new()
	vis.name = "AttackFootprint"
	vis.mesh = mesh
	vis.layers = 8
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.add_child(vis)
	vis.position = center+Vector3.UP*0.105
	vis.rotation.y = atan2(aim.x,aim.z)
	body.set_meta("attack_warning",vis)
