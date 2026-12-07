extends Node3D
const Flow=preload("res://pressure_surface.gd")

const ICE := Color("#8ae7ff")
const RAIL := Color("#9af9db")
const FLAME := Color("#ff7724")
const ELECTRIC := Color("#ffdc35")
var rng := RandomNumberGenerator.new()
var batch := MultiMeshInstance3D.new()
var flame_cloud := MultiMesh.new()
var embers: Array[Dictionary] = []
var streaks: Array[Dictionary] = []
var surfaces := {}
var line_shape := CylinderMesh.new()
var ice_shape := PrismMesh.new()
var ring_shape := TorusMesh.new()
var plume_shape := CylinderMesh.new()
var plume_material := ShaderMaterial.new()
var crystals := {}

func _ready() -> void:
	rng.randomize()
	line_shape.top_radius=0.43
	line_shape.bottom_radius=0.5
	line_shape.height=1.0
	line_shape.radial_segments=6
	line_shape.rings=0
	ice_shape.size=Vector3(1,1,1)
	ring_shape.outer_radius=0.5
	ring_shape.inner_radius=0.46
	ring_shape.rings=36
	ring_shape.ring_segments=4
	plume_shape.height=1.0
	plume_shape.bottom_radius=0.032
	plume_shape.top_radius=0.50
	plume_shape.radial_segments=22
	plume_shape.rings=3
	plume_shape.cap_top=false
	plume_shape.cap_bottom=false
	plume_material.shader=preload("res://nozzle_plume.gdshader")
	flame_cloud.transform_format=MultiMesh.TRANSFORM_3D
	flame_cloud.use_colors=true
	flame_cloud.use_custom_data=true
	flame_cloud.instance_count=224
	flame_cloud.visible_instance_count=0
	var quad := QuadMesh.new()
	quad.size=Vector2.ONE
	flame_cloud.mesh=quad
	batch.multimesh=flame_cloud
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://nozzle_fire.gdshader")
	batch.material_override=mat
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func _material(tint: Color) -> StandardMaterial3D:
	if not surfaces.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color=tint
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		surfaces[tint]=mat
	return surfaces[tint]

func _visual(shape: Mesh,tint: Color,life: float) -> MeshInstance3D:
	if streaks.size()>=225:
		var retired:Dictionary=streaks.pop_front()
		retired.node.queue_free()
	var mesh := MeshInstance3D.new()
	mesh.mesh=shape
	mesh.material_override=_material(tint)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	streaks.append({"node":mesh,"left":life,"life":life,"width":1.0,"ring":false})
	return mesh

func line(a: Vector3,b: Vector3,tint: Color=RAIL,width:=0.065,life:=0.13) -> void:
	var v:=b-a
	if v.length_squared()<0.0001: return
	var mesh:=_visual(Flow.shape("jet") if width>=.22 else line_shape,tint,life)
	if width>=.22: mesh.material_override=Flow.paint("jet",tint)
	mesh.position=(a+b)*0.5
	mesh.quaternion=Quaternion(Vector3.UP,v.normalized())
	mesh.scale=Vector3(width,v.length(),width)
	streaks.back().width=width

func needle(a: Vector3,b: Vector3,large: bool) -> void:
	line(a,b,Color("#67b6fc"),0.16 if large else 0.072,0.19)
	var length:=a.distance_to(b)
	if length<0.2: return
	var count:=clampi(ceili(length/3.0),1,6)
	for i in count:
		var f:=float(i+1)/count
		var n:=_visual(Flow.shape("shard"),ICE,.19)
		n.material_override=Flow.paint("shard",ICE)
		n.position=a.lerp(b,f)
		n.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
		var width:=0.23 if large else 0.14
		n.scale=Vector3(width,0.74,width)
		streaks.back().width=width

func flare(a: Vector3,heading: Vector3,reach: float,spread: float,overdrive: bool) -> void:
	var body:=_visual(plume_shape,FLAME,0.17 if overdrive else 0.14)
	body.material_override=plume_material
	body.quaternion=Quaternion(Vector3.UP,heading)
	body.position=a+heading*reach*0.48
	var diameter:=maxf(0.6,reach*spread*1.15)
	body.scale=Vector3(diameter,reach*0.96,diameter)
	streaks.back().width=diameter
	var across:=heading.cross(Vector3.UP)
	if across.length_squared()<0.001: across=Vector3.RIGHT
	across=across.normalized()
	var vertical:=across.cross(heading).normalized()
	var count:=28 if overdrive else 16
	for i in count:
		var t:float=(i+rng.randf())/count
		var angle:=rng.randf()*TAU
		var side:Vector3=(across*cos(angle)+vertical*sin(angle))*rng.randf()*spread*t*reach
		var direction:Vector3=(heading+side/maxf(1.0,reach*t)).normalized()
		var position:=a+heading*reach*t+side
		var radius:float=0.18+t*(1.55 if overdrive else 0.98)+spread*t*2.2
		var tint:=Color("#fff0a1").lerp(Color("#ffad29"),clampf(t*2.4,0,1)).lerp(Color("#fa4515"),t*t)
		if i%5==0: tint=Color("#ffb53e")
		_add_ember(position,direction*rng.randf_range(4,8)+Vector3.UP*0.8,radius,tint,rng.randf_range(0.13,0.29))

func _add_ember(at: Vector3,v: Vector3,r: float,c: Color,life: float) -> void:
	if embers.size()>=flame_cloud.instance_count: embers.pop_front()
	embers.append({"at":at,"v":v,"r":r,"c":c,"left":life,"life":life,"tile":Color(rng.randf(),rng.randf(),0,0)})

func burning(at: Vector3) -> void:
	for i in 4:
		var d:=Vector3(rng.randf_range(-0.4,0.4),0,rng.randf_range(-0.4,0.4))
		_add_ember(at+d,Vector3.UP*rng.randf_range(1.5,3.1),rng.randf_range(0.42,0.79),FLAME,0.34)

func ice_shell(body: Node3D,size_factor: float,duration: float) -> void:
	var key:=body.get_instance_id()
	if crystals.has(key):
		crystals[key].time=duration
		return
	var shell:=Node3D.new()
	body.add_child(shell)
	for i in 6:
		var angle:=TAU*i/6.0
		var axis:=Vector3(cos(angle),0,sin(angle))
		var shard:=MeshInstance3D.new()
		shard.mesh=ice_shape
		shard.material_override=_material(ICE if i%2==0 else Color("#52a3df"))
		shard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.add_child(shard)
		shard.position=(axis*0.56+Vector3.UP*(0.49+0.28*(i%2)))*size_factor
		shard.quaternion=Quaternion(Vector3.UP,(axis*0.40+Vector3.UP).normalized())
		shard.scale=Vector3(0.20,0.78,0.18)*size_factor
	crystals[key]={"shell":weakref(shell),"time":duration}

func break_shell(body: Node3D) -> void:
	var key:=body.get_instance_id()
	if not crystals.has(key): return
	var shell:Node=crystals[key].shell.get_ref()
	if is_instance_valid(shell): shell.queue_free()
	crystals.erase(key)

func nova(at: Vector3,radius: float,tint: Color) -> void:
	var n:=_visual(Flow.shape("surge"),tint,.30)
	n.material_override=Flow.paint("surge",tint)
	n.position=at
	streaks.back().ring=true
	streaks.back().width=radius
	n.scale=Vector3(0.1,0.15,0.1)
	for i in 9:
		var a:=float(i)*TAU/9.0+rng.randf_range(-0.12,0.12)
		var d:=Vector3(cos(a),rng.randf_range(0.0,0.19),sin(a))
		if tint==FLAME:
			_add_ember(at+d*radius*0.38,d*radius*2,0.8,FLAME,0.35)
		else:
			line(at+d*radius*0.36,at+d*radius*0.76,tint,0.075,0.20)

func tick(dt: float) -> void:
	for key in crystals.keys():
		var entry:Dictionary=crystals[key]
		var shell:Node3D=entry.shell.get_ref()
		entry.time-=dt
		if not is_instance_valid(shell) or entry.time<=0.0:
			if is_instance_valid(shell): shell.queue_free()
			crystals.erase(key)
	for i in range(streaks.size()-1,-1,-1):
		var s:=streaks[i]
		s.left-=dt
		if s.left<=0.0:
			s.node.queue_free()
			streaks.remove_at(i)
		else:
			var life:float=s.left/s.life
			if s.ring:
				var radius:float=(1.0-life*life)*s.width*2.0
				s.node.scale=Vector3(radius,0.19*life,radius)
			else:
				var width:float=s.width*(0.22+0.78*life)
				s.node.scale.x=width
				s.node.scale.z=width
	for i in range(embers.size()-1,-1,-1):
		var e:=embers[i]
		e.left-=dt
		if e.left<=0.0:
			embers.remove_at(i)
			continue
		e.at+=e.v*dt
	var bounds:=AABB()
	for i in embers.size():
		var e:=embers[i]
		var f:float=e.left/e.life
		var r:float=e.r*(1.28-0.28*f)
		var tint:Color=e.c
		tint.a=minf(1.0,f*2.2)
		var area:=AABB(e.at-Vector3.ONE*r,Vector3.ONE*r*2.0)
		bounds=area if i==0 else bounds.merge(area)
		flame_cloud.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(r,r,1)),e.at))
		flame_cloud.set_instance_color(i,tint)
		flame_cloud.set_instance_custom_data(i,e.tile)
	batch.custom_aabb=bounds
	flame_cloud.visible_instance_count=embers.size()
