extends RefCounted

const Moves = preload("res://enemy_moves.gd")
const Target = preload("res://survival_target.gd")
const STREAM_SKIN = preload("res://survival_attack_stream.gdshader")
const WAVE_SKIN = preload("res://survival_attack_wave.gdshader")

var jets: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var jet_mesh: ArrayMesh
var wave_mesh: ArrayMesh

func reset() -> void:
	# Nodes belong to the outgoing arena.
	jets.clear()
	waves.clear()

func _skin_mesh(is_wave: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var segments := 100 if is_wave else 20
	var rows := 5 if is_wave else 24
	for i in range(segments+1):
		var u := float(i)/segments
		var c := cos(TAU*u)
		var s := sin(TAU*u)
		for j in range(rows+1):
			var v := float(j)/rows
			if is_wave:
				verts.append(Vector3(c,0,s))
			else:
				var thickness := lerpf(0.13,0.36,smoothstep(0.0,0.46,v))*(1.0-0.54*smoothstep(0.88,1.0,v))
				verts.append(Vector3(c*thickness,s*thickness,v))
			uvs.append(Vector2(u,v))
			if i<segments and j<rows:
				var n := verts.size()-1
				indices.append_array(PackedInt32Array([n,n+1,n+rows+1,n+1,n+rows+2,n+rows+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _show(fight, is_wave: bool) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	var surface := ShaderMaterial.new()
	if is_wave:
		if wave_mesh==null: wave_mesh = _skin_mesh(true)
		shape.mesh = wave_mesh
		surface.shader=WAVE_SKIN
		shape.name="SeismicFront"
		shape.custom_aabb=AABB(Vector3(-12,0,-12),Vector3(24,1.1,24))
	else:
		if jet_mesh==null: jet_mesh = _skin_mesh(false)
		shape.mesh = jet_mesh
		surface.shader=STREAM_SKIN
		shape.name="AcidStream"
		shape.extra_cull_margin=0.45
	shape.material_override=surface
	shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape.layers=8
	fight.arena_content.add_child(shape)
	return shape

func release(fight,mob,beat: Array,damage: float) -> void:
	var reach := float(beat[Moves.REACH])
	if beat[Moves.FORM]==Moves.Form.SHOCKWAVE:
		var center: Vector3 = mob.body.global_position
		center.y=0.0
		var shape := _show(fight,true)
		shape.position=center+Vector3.UP*0.11
		var material := shape.material_override as ShaderMaterial
		material.set_shader_parameter("radius",0.42)
		waves.append({"owner":mob,"center":center,"radius":0.42,"reach":reach,"speed":float(beat[Moves.WIDTH]),"shape":shape,
			"gap":center.distance_to(fight.hero.position)-0.42,"resolved":false,"damage":damage})
		fight.hazard_sounded.emit("seismic_impact",center)
	else:
		var shape := _show(fight,false)
		shape.visible=false
		var source := Target.mouth(mob.body)
		var distance: float = maxf(1.0,mob.origin.distance_to(mob.target))
		var end_height := clampf(source.y+(1.22-source.y)*reach/distance,0.30,2.30)
		jets.append({"owner":mob,"move":mob.move,"age":0.0,"shape":shape,"reach":reach,"damage":damage,
			"base":mob.attack_dir,"sweep":float(beat[Moves.WIDTH]),"height":end_height,
			"duration":float(mob.move.duration),"resolved":false})
		fight.hazard_sounded.emit("sludge_jet",source)

func _jet_crosses(a: Vector3,b: Vector3,point: Vector3,height: float) -> bool:
	var ground := Vector2(point.x,point.z)
	var start := Vector2(a.x,a.z)
	var line := Vector2(b.x-a.x,b.z-a.z)
	var t := clampf((ground-start).dot(line)/maxf(0.00001,line.length_squared()),0.0,1.0)
	var radius := 0.35+lerpf(0.13,0.36,t)
	if ground.distance_squared_to(start+line*t)>radius*radius: return false
	var y := lerpf(a.y,b.y,t)
	return y+0.18>=height and y-0.18<=height+2.20

func _touch(fight,h: Dictionary,hit: bool,at_origin: bool) -> void:
	if h.resolved or not (hit or at_origin): return
	if fight.evade.perfect_open():
		fight.evade.perfect(fight)
	h.resolved=true
	if hit:
		var source: Vector3 = h.center if h.has("center") else h.owner.body.position
		fight._take_damage(float(h.damage),false,source-fight.hero.position,h.get("owner"))

func tick(fight,dt: float) -> void:
	for i in range(jets.size()-1,-1,-1):
		var jet: Dictionary=jets[i]
		var mob = jet.owner
		var shape := jet.shape as MeshInstance3D
		jet.age+=dt
		if mob.hp<=0 or not is_instance_valid(mob.body) or mob.stun>0.0 or mob.move!=jet.move or jet.age>=jet.duration:
			shape.queue_free()
			jets.remove_at(i)
			continue
		var t := clampf(jet.age/jet.duration,0.0,1.0)
		var yaw := lerpf(-float(jet.sweep),float(jet.sweep),smoothstep(0.10,0.90,t))
		var heading: Vector3 = (jet.base as Vector3).rotated(Vector3.UP,yaw)
		if float(jet.sweep)>0.0:
			mob.body.rotation.y=atan2(heading.x,heading.z)
		var source := Target.mouth(mob.body)
		var end: Vector3 = mob.origin+heading*float(jet.reach)
		end.y=float(jet.height)
		if fight.network!=null:
			var cover:Dictionary=fight.water.solid(source,end)
			if not cover.is_empty(): end=cover.position
		var tip := source.lerp(end,smoothstep(0.0,0.23,t))
		var tail := source.lerp(end,smoothstep(0.88,1.0,t))
		var axis := tip-tail
		if axis.length_squared()<0.00001: continue
		shape.position=tail
		shape.basis=Basis.looking_at(axis.normalized(),Vector3.UP,true).scaled_local(Vector3(1,1,axis.length()))
		shape.visible=true
		if not jet.resolved:
			var here := _jet_crosses(tail,tip,fight.hero.position,fight.jump_height())
			var there: bool = fight.evade.perfect_open() and _jet_crosses(tail,tip,fight.evade.origin,0.0)
			_touch(fight,jet,here,there)
			if not fight.running: return
	for i in range(waves.size()-1,-1,-1):
		var wave: Dictionary=waves[i]
		var before := float(wave.radius)
		wave.radius=minf(wave.reach,before+float(wave.speed)*dt)
		var r := float(wave.radius)
		var shape := wave.shape as MeshInstance3D
		(shape.material_override as ShaderMaterial).set_shader_parameter("radius",r)
		var center: Vector3 = wave.center
		var gap: float = center.distance_to(fight.hero.position)-r
		if not wave.resolved:
			var crossed := absf(gap)<0.37 or gap*float(wave.gap)<0.0 or (before<=0.421 and gap<0.37)
			var origin_distance: float = center.distance_to(fight.evade.origin)
			var via_origin: bool = fight.evade.perfect_open() and origin_distance>=before-0.37 and origin_distance<=r+0.37
			_touch(fight,wave,crossed and fight.jump_height()<0.50,via_origin)
			if not fight.running: return
		wave.gap=gap
		if r>=float(wave.reach):
			shape.queue_free()
			waves.remove_at(i)
