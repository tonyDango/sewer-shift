extends RefCounted

# This rotating mesh hugs each rubber cup. The outer edge breaks into droplets
# and the descending sweep uses the same shapes, opened into a larger stream.
static func cuff() -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for thread in 3:
		var offset := TAU*thread/3.0
		for j in 30:
			var t := j/30.0
			var u := (j+1)/30.0
			var a := _cuff_vertex(t,offset)
			var b := _cuff_vertex(u,offset)
			var outside_a := Vector3(a.x*1.11,a.y+0.006,a.z*1.11)
			var outside_b := Vector3(b.x*1.11,b.y+0.006,b.z*1.11)
			var alpha := sin(t*PI)*0.92
			var beta := sin(u*PI)*0.92
			_triangle(mesh,a,outside_a,b,alpha,alpha*0.25,beta)
			_triangle(mesh,b,outside_a,outside_b,beta,alpha*0.25,beta*0.25)
		var root := _cuff_vertex(0.93,offset)
		var tangent := (_cuff_vertex(0.96,offset)-root).normalized()
		var wing := Vector3(root.x,0,root.z).normalized()*0.008
		var tail := root+tangent*0.055+Vector3.UP*0.01
		_triangle(mesh,tail-wing,tail+wing,tail+tangent*0.045,0.35,0.92,0.0)
	mesh.surface_end()
	return mesh

static func _cuff_vertex(t: float, offset: float) -> Vector3:
	var angle := offset+t*TAU*0.74
	var radius := 0.072+0.157*t
	return Vector3(cos(angle)*radius,0.402+0.203*t,sin(angle)*radius)

static func _triangle(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, opacity_a: float, opacity_b: float, opacity_c: float) -> void:
	mesh.surface_set_color(Color(0.9,0.98,1.0,opacity_a))
	mesh.surface_add_vertex(a)
	mesh.surface_set_color(Color(0.76,0.96,1.0,opacity_b))
	mesh.surface_add_vertex(b)
	mesh.surface_set_color(Color(0.94,1.0,1.0,opacity_c))
	mesh.surface_add_vertex(c)

static func water(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = color
	return mat

# A cut travels outward from its contact. Curved sheets, foam and detached
# drops share the same centreline, so their silhouettes agree at each angle.
static func cut(d, origin: Vector3, axis: Vector3, radius: float, beat: int, hand: int = 0) -> void:
	var side := axis.cross(Vector3.UP)
	var width := [0.16,0.19,0.19,0.32][beat] as float
	var low := [0.51,1.48,0.33,2.24][beat] as float
	var high := [1.65,1.01,2.02,0.20][beat] as float
	var aperture := deg_to_rad([69.0,85.0,53.0,63.0][beat])
	var reverse: bool = (beat==1 or (beat==3 and hand==1))
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 48:
		var t := j/48.0
		var u := (j+1)/48.0
		var angle_a := lerpf(aperture,-aperture,t) if reverse else lerpf(-aperture,aperture,t)
		var angle_b := lerpf(aperture,-aperture,u) if reverse else lerpf(-aperture,aperture,u)
		var a_ray := axis*cos(angle_a)+side*sin(angle_a)
		var b_ray := axis*cos(angle_b)+side*sin(angle_b)
		var a := a_ray*(radius*(0.65+0.33*sin(PI*t)))+Vector3.UP*lerpf(low,high,t)
		var b := b_ray*(radius*(0.65+0.33*sin(PI*u)))+Vector3.UP*lerpf(low,high,u)
		var a_width := width*pow(maxf(0.0,sin(t*PI)),0.65)
		var b_width := width*pow(maxf(0.0,sin(u*PI)),0.65)
		var a_inside := a-a_ray*a_width + Vector3.UP*a_width*(0.8 if beat==2 else 0.37)
		var b_inside := b-b_ray*b_width + Vector3.UP*b_width*(0.8 if beat==2 else 0.37)
		_triangle(mesh,a,b,a_inside,0.89,0.96,0.06)
		_triangle(mesh,b,b_inside,a_inside,0.96,0.06,0.06)
		if j%3!=2:
			var a_foam := a+a_ray*a_width*0.46+Vector3.UP*0.032
			var b_foam := b+b_ray*b_width*0.46+Vector3.UP*0.032
			_triangle(mesh,a_foam,b_foam,a_foam-a_ray*0.022,0.92,0.81,0.28)
		if j%4==1 and j>2:
			var noise := 0.5+0.5*sin(j*4.17+beat)
			var drop := a + a_ray*(0.09+noise*0.24)+Vector3.UP*(0.045+noise*0.13)
			var end := drop+a_ray*(0.14+0.15*noise)+Vector3.UP*(0.06+0.11*noise)
			var spread := axis.cross(Vector3.UP)*0.026+Vector3.UP*0.012
			_triangle(mesh,drop-spread,drop+spread,end,0.12,0.97,0.17)
	mesh.surface_end()
	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	var tint := Color("#74efef") if beat!=2 and hand==0 else Color("#ffcd89")
	var pigment := water(tint)
	vis.material_override = pigment
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.arena_content.add_child(vis)
	vis.global_position = origin+axis*0.38
	vis.scale = Vector3(0.65,0.90,0.65)
	var lifetime := 0.29 if beat==3 else 0.20
	var fade := vis.create_tween().set_parallel(true)
	fade.tween_property(vis,"scale",Vector3.ONE,lifetime).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	fade.tween_property(vis,"position",vis.position+axis*(0.48 if beat==3 else 0.30),lifetime)
	fade.tween_property(pigment,"albedo_color:a",0.0,lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade.chain().tween_callback(vis.queue_free)

# Two ballistic fans leave the exact cup contact points on touchdown.
class LandingSpray extends MeshInstance3D:
	var age := 0.0
	var directions := PackedVector3Array()
	var widths := PackedFloat32Array()
	var jets := ImmediateMesh.new()
	var ink: StandardMaterial3D
	const LIFE := 0.43

	func launch(forward: Vector3, side: Vector3, hand: float, material: StandardMaterial3D) -> void:
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ink = material
		mesh = jets
		for i in 14:
			var angle := float(i)*2.39996+hand*0.52
			var sideways := sin(angle)*1.12+hand*0.74
			var horizontal := (side*sideways+forward*(0.50+absf(cos(angle))*0.91)).normalized()
			var variation := 0.5+0.5*sin(i*2.61+hand)
			directions.append(horizontal*(1.8+4.15*variation)+Vector3.UP*(1.15+4.25*(1.0-variation)))
			widths.append(0.016+0.029*variation)
		_draw_spray()

	func _vertex(point: Vector3, opacity: float) -> void:
		jets.surface_set_color(Color(0.91,1.0,1.0,opacity))
		jets.surface_add_vertex(point)

	func _draw_spray() -> void:
		jets.clear_surfaces()
		jets.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
		var fade := 1.0-smoothstep(0.21,LIFE,age)
		var t := age+0.014
		for i in directions.size():
			var speed := directions[i]
			var front := speed*t+Vector3.DOWN*(6.7*t*t)
			if front.y<0.015:
				continue
			var earlier := maxf(0.0,t-(0.064 if i%3==0 else 0.042))
			var tail := speed*earlier+Vector3.DOWN*(6.7*earlier*earlier)
			var w := Vector3(-speed.z,0,speed.x).normalized()*widths[i]*(1.0-age/LIFE)
			var mid := front.lerp(tail,0.58)
			_vertex(front,fade*0.4)
			_vertex(mid+w,fade)
			_vertex(mid-w,fade*0.86)
			_vertex(mid-w,fade*0.86)
			_vertex(mid+w,fade)
			_vertex(tail,fade*0.13)
		jets.surface_end()

	func _process(dt: float) -> void:
		age+=dt
		if age>=LIFE:
			queue_free()
		else:
			_draw_spray()

static func touchdown(d) -> void:
	var arms: Array = d.hero.get_meta("arms")
	for hand in 2:
		var plunger := (arms[hand][2] as Node3D).get_node("Plunger") as Node3D
		var cup := plunger.to_global(Vector3.UP*0.57)
		var fan := LandingSpray.new()
		d.arena_content.add_child(fan)
		fan.global_position = Vector3(cup.x,0.065,cup.z)
		var tint := Color("#8cffff") if hand==0 else Color("#ffe4ae")
		fan.launch(d.skill_direction,d.skill_side,-1.0 if hand==0 else 1.0,water(tint))
