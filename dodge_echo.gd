extends RefCounted

const SHADE = preload("res://dodge_echo.gdshader")
const LIFE := 0.88

var source_parts: Array[MeshInstance3D] = []
var pose: Array[Transform3D] = []
var frozen: Skeleton3D
var bone_pose: Array[Transform3D] = []
var original: Skeleton3D
var surface: ShaderMaterial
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
	bone_pose.clear()
	original = null
	frozen = null
	surface = null
	age = -1.0

func capture(hero: Node3D) -> void:
	var rig: Node3D = hero.get_meta("rig")
	var outfit = rig.get_node("FittedBody")
	if original != outfit.bones: reset()
	original = outfit.bones
	outfit.sync(0.0)
	bone_pose.resize(original.get_bone_count())
	for i in bone_pose.size():
		bone_pose[i] = original.get_bone_pose(i)
	anchor = hero.global_transform
	if source_parts.is_empty():
		# Keep the actual silhouette, its clothes, hair and weapons. Omit tiny
		# seams and screw heads that cannot resolve in a translucent silhouette.
		for item: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
			if not item.is_visible_in_tree() or item.mesh==null or item.mesh is ImmediateMesh:
				continue
			var box := item.get_aabb().size*item.global_basis.get_scale().abs()
			if maxf(box.x,maxf(box.y,box.z))<0.09:
				continue
			source_parts.append(item)
	var base := anchor.affine_inverse()
	pose.resize(source_parts.size())
	for i in source_parts.size():
		pose[i] = base*source_parts[i].global_transform

func show(arena: Node3D) -> void:
	if source_parts.is_empty():
		return
	if not is_instance_valid(body):
		body = Node3D.new()
		body.name = "DodgeAfterimage"
		arena.add_child(body)
		surface = ShaderMaterial.new()
		surface.shader = SHADE
		# The echo has its own frozen armature; reusing just the meshes would
		# put every garment back in bind pose when the dodge starts.
		frozen = Skeleton3D.new()
		body.add_child(frozen)
		for i in bone_pose.size():
			frozen.add_bone(original.get_bone_name(i))
			frozen.set_bone_parent(i,original.get_bone_parent(i))
			frozen.set_bone_rest(i,original.get_bone_rest(i))
		for src in source_parts:
			var part := MeshInstance3D.new()
			part.mesh = src.mesh
			part.material_override = surface
			part.layers = 16
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if src.skin:
				frozen.add_child(part)
				part.skeleton = NodePath("..")
				part.skin = src.skin
			else:
				body.add_child(part)
			shells.append(part)
	body.global_transform = anchor
	for i in bone_pose.size():
		frozen.set_bone_pose(i,bone_pose[i])
	for i in shells.size():
		if shells[i].skin:
			frozen.transform = pose[i]
		else:
			shells[i].transform = pose[i]
	age = 0.0
	body.visible = true
	_fade(0.0)

func _fade(t: float) -> void:
	surface.set_shader_parameter("dissolve",t)

func tick(dt: float) -> void:
	if age<0.0:
		return
	age += dt
	if age >= LIFE:
		body.visible = false
		age = -1.0
	else:
		_fade(age/LIFE)
