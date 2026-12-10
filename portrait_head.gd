extends RefCounted

const Portrait = preload("res://character/shift_portrait.glb")
const Pigment = preload("res://character/portrait_surface.gdshader")

static func make_head() -> Node3D:
	var head := Portrait.instantiate() as Node3D
	head.name = "Portrait"
	var face := head.find_child("KeeperPortrait", true, false) as MeshInstance3D
	var imported := face.mesh.surface_get_material(0) as StandardMaterial3D
	var pigment := ShaderMaterial.new()
	pigment.shader = Pigment
	pigment.set_shader_parameter("pigment", imported.albedo_texture)
	face.material_override = pigment
	return head
