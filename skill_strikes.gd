extends RefCounted

static func contact(d, hit: int) -> void:
	var id: String = d.skill_id
	var forward: Vector3 = d.skill_direction
	var side: Vector3 = d.skill_side
	var feet: Vector3 = d.hero.position
	var nozzle_rank: int = d._rank("skill") if id != "r" else 0
	var span := (1.0+0.08*nozzle_rank)*(1.0+0.15*int(d._rank("reach")))
	var power := 1.0+0.28*nozzle_rank
	if id == "q":
		var lateral := [-0.18,0.18,0.0]
		var lane: Vector3 = side*float(lateral[hit])
		var start: Vector3 = d.skill_last_contact + lane - forward*0.28
		var end := feet + lane + forward*2.10*span
		_pierce(d,start,end,(0.58 if hit < 2 else 0.90)*span,[21.0,24.0,38.0][hit]*power,forward*(1.45 if hit < 2 else 7.8),true)
		for i in (2 if hit == 2 else 1):
			var shift := side * (float(i)-0.5)*0.54 if hit == 2 else lane
			var height := 0.91+0.13*hit
			d._streak(feet+shift+Vector3.UP*height,feet+forward*2.55*span+shift+Vector3.UP*height,d.accent.lightened(0.18*hit),0.14,0.12)
	elif id == "e":
		# Sweep inward across the player's new lane, followed by a rising cut.
		var inward := (forward - side*(0.38 if hit == 0 else 0.22)).normalized()
		var reach := (3.12 if hit == 0 else 3.38)*span
		var angle := 112.0 if hit == 0 else 76.0
		_sweep(d,feet,inward,reach,angle,(32.0 if hit == 0 else 48.0)*power,2.0 if hit == 0 else 8.4,true)
		_slash(d,feet,inward,reach,angle,0.86 if hit == 0 else 0.52,1.12 if hit == 0 else 1.66,d.accent if hit == 0 else Color("#ffe2a4"),hit == 0)
	else:
		if hit == 3:
			var radius := 5.15*span
			_sweep(d,feet,forward,radius,69,130.0,12.0,false,true)
			_slash(d,feet,forward,radius,62,1.76,0.36,Color("#fff4d8"),false)
			_slash(d,feet+forward*0.10,forward,radius*0.94,65,1.82,0.40,Color("#70ffe1"),true)
		else:
			var from: Vector3 = d.skill_last_contact - forward*0.30
			var to := feet + forward*3.35*span
			_pierce(d,from,to,(1.35+0.10*hit)*span,[42.0,46.0,52.0][hit],forward*1.55,false)
			_slash(d,feet,forward,3.5*span,55+7*hit,1.41 if hit != 1 else 0.48,0.66 if hit != 1 else 1.60,d.accent if hit!=1 else Color("#ffcb76"),hit == 1)
	d.skill_last_contact = feet

static func _pierce(d, start: Vector3, end: Vector3, width: float, damage: float, impulse: Vector3, charge: bool) -> void:
	for mob in d.mobs:
		if mob.hp <= 0:
			continue
		var nearest := Geometry3D.get_closest_point_to_segment(mob.body.position,start,end)
		if nearest.distance_to(mob.body.position) <= width+mob.size*0.48:
			d._hit(mob,damage,impulse,charge)

static func _sweep(d, center: Vector3, axis: Vector3, reach: float, angle: float, damage: float, impulse: float, charge: bool, heavy_hit := false) -> void:
	var threshold := cos(deg_to_rad(angle))
	for mob in d.mobs:
		if mob.hp <= 0:
			continue
		var delta: Vector3 = mob.body.position-center
		var distance := delta.length()
		if distance > reach+mob.size*0.48:
			continue
		if distance > 0.45 and delta.normalized().dot(axis) < threshold:
			continue
		var outward := delta.normalized() if distance > 0.01 else axis
		d._hit(mob,damage,outward*impulse,charge,heavy_hit)

# An airborne edge follows a finite weapon arc. It fades immediately after contact.
static func _slash(d, base: Vector3, forward: Vector3, reach: float, angle: float, from_y: float, to_y: float, tint: Color, reverse: bool) -> void:
	var pigment := StandardMaterial3D.new()
	pigment.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pigment.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pigment.cull_mode = BaseMaterial3D.CULL_DISABLED
	pigment.albedo_color = Color(tint,0.82)
	var side := forward.cross(Vector3.UP)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 29:
		var t := i/28.0
		var bearing := deg_to_rad(lerpf(-angle,angle,1.0-t if reverse else t))
		var ray := forward*cos(bearing)+side*sin(bearing)
		var width := 0.007 + 0.13*pow(maxf(0.0,sin(PI*t)),0.65)
		var edge := ray*reach*(0.72+0.21*sin(PI*t))+Vector3.UP*lerpf(from_y,to_y,t)
		mesh.surface_add_vertex(edge)
		mesh.surface_add_vertex(edge-ray*width+Vector3.UP*(0.44*width))
	mesh.surface_end()
	var trail := MeshInstance3D.new()
	trail.mesh = mesh
	trail.material_override = pigment
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.arena_content.add_child(trail)
	trail.position = base
	var fade := trail.create_tween()
	fade.tween_property(pigment,"albedo_color:a",0.0,0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade.tween_callback(trail.queue_free)
