extends RefCounted

const SHADE = preload("res://dodge_echo.gdshader")
const CLOTH = preload("res://character/garment.gdshader")
const LIFE := 0.88

var source_parts: Array[MeshInstance3D] = []
var pose: Array[Transform3D] = []
var cloth_samples := {}
var surface: ShaderMaterial
var cloth_materials := {}
var shells: Array[MeshInstance3D] = []
var body: Node3D
var anchor := Transform3D.IDENTITY
var age := -1.0

func reset() -> void:
	if is_instance_valid(body):
		body.queue_free()
	body = null
	source_parts.clear()
	shells.clear()
	pose.clear()
	cloth_samples.clear()
	cloth_materials.clear()
	surface = null
	age = -1.0

func capture(hero: Node3D) -> void:
	anchor = hero.global_transform
	if source_parts.is_empty():
		# Keep the actual silhouette, its clothes, hair and weapons. Omit tiny
		# seams and screw heads that cannot resolve in a translucent silhouette.
		var rig: Node3D = hero.get_meta("rig")
		for item: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
			if not item.is_visible_in_tree() or item.mesh==null or item.mesh is ImmediateMesh:
				continue
			var box := item.get_aabb().size*item.global_basis.get_scale().abs()
			if maxf(box.x,maxf(box.y,box.z))<0.09:
				continue
			source_parts.append(item)
			var m := item.material_override as ShaderMaterial
			if m!=null and m.shader==CLOTH:
				cloth_samples[m] = Transform3D.IDENTITY
	var base := anchor.affine_inverse()
	pose.resize(source_parts.size())
	for i in source_parts.size():
		pose[i] = base*source_parts[i].global_transform
	for m: ShaderMaterial in cloth_samples:
		var current: Variant = m.get_shader_parameter("joint_correction")
		cloth_samples[m] = current if current is Transform3D else Transform3D.IDENTITY

func show(arena: Node3D) -> void:
	if source_parts.is_empty():
		return
	if not is_instance_valid(body):
		body = Node3D.new()
		body.name = "DodgeAfterimage"
		arena.add_child(body)
		surface = ShaderMaterial.new()
		surface.shader = SHADE
		for src: ShaderMaterial in cloth_samples:
			var copy := surface.duplicate() as ShaderMaterial
			copy.set_shader_parameter("is_cloth",true)
			for uniform_name in ["cut","sleeve_side","blend_zone"]:
				var value: Variant = src.get_shader_parameter(uniform_name)
				if value!=null:
					copy.set_shader_parameter(uniform_name,value)
			cloth_materials[src] = copy
		for src in source_parts:
			var part := MeshInstance3D.new()
			part.mesh = src.mesh
			part.material_override = cloth_materials.get(src.material_override,surface)
			part.layers = 16
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(part)
			shells.append(part)
	body.global_transform = anchor
	for i in shells.size():
		shells[i].transform = pose[i]
	for src: ShaderMaterial in cloth_materials:
		cloth_materials[src].set_shader_parameter("joint_correction",cloth_samples[src])
	age = 0.0
	body.visible = true
	_fade(0.0)

func _fade(t: float) -> void:
	surface.set_shader_parameter("dissolve",t)
	for m: ShaderMaterial in cloth_materials.values():
		m.set_shader_parameter("dissolve",t)

func tick(dt: float) -> void:
	if age<0.0:
		return
	age += dt
	if age >= LIFE:
		body.visible = false
		age = -1.0
	else:
		_fade(age/LIFE)
