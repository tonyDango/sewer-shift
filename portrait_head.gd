extends RefCounted

const Portrait = preload("res://character/shift_portrait.glb")
const Pigment = preload("res://character/portrait_surface.gdshader")
const AngleDetail = preload("res://character/portrait_angle_detail.png")

static var graphite := ShaderMaterial.new()
static var coating := ShaderMaterial.new()

static func make_head() -> Node3D:
	var head := Portrait.instantiate() as Node3D
	head.name = "Portrait"
	var face := head.find_child("KeeperPortrait", true, false) as MeshInstance3D
	var imported := face.mesh.surface_get_material(0) as StandardMaterial3D
	# Each actor's neck bend and headwear affect only their own skin.
	var pigment := ShaderMaterial.new()
	pigment.shader = Pigment
	pigment.set_shader_parameter("pigment", imported.albedo_texture)
	pigment.set_shader_parameter("angle_detail", AngleDetail)
	face.material_override = pigment

	if graphite.shader == null:
		graphite.shader = preload("res://character/spectacle_frame.gdshader")
		coating.shader = preload("res://character/spectacle_glass.gdshader")
	var frame := head.find_child("OpticalFrame", true, false) as MeshInstance3D
	frame.material_override = graphite
	var lenses := head.find_child("OpticalLenses", true, false) as MeshInstance3D
	lenses.material_override = coating
	lenses.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return head
