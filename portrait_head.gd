extends RefCounted

const Fit = preload("res://character/face_fit.gd")
const FittedFace = preload("res://character/fitted_face.glb")
const Details = preload("res://portrait_details.gd")
const Cranium = preload("res://cranium.gd")

static func make_head() -> Node3D:
	var head := Node3D.new()
	head.name = "Portrait"
	var face := FittedFace.instantiate()
	head.add_child(face)
	for part: MeshInstance3D in face.find_children("*", "MeshInstance3D", true, false):
		var original := part.get_active_material(0) as StandardMaterial3D
		if original != null:
			var pigment := ShaderMaterial.new()
			pigment.shader = preload("res://character/face_skin.gdshader")
			pigment.set_shader_parameter("pigment", original.albedo_texture)
			pigment.set_shader_parameter("grain", preload("res://character/skin_grain.png"))
			part.material_override = pigment
	var marks: Dictionary = Fit.landmarks()
	Cranium.attach(head, Fit.outline(), marks)
	var vault := head.get_node("CranialVault") as MeshInstance3D
	var scalp := ShaderMaterial.new()
	scalp.shader = preload("res://character/upper_head.gdshader")
	scalp.set_shader_parameter("scalp", preload("res://character/scalp_photo.png"))
	scalp.set_shader_parameter("grain", preload("res://character/skin_grain.png"))
	vault.material_override = scalp
	for key in ["LeftAuricle", "RightAuricle"]:
		var ear := head.get_node(key) as MeshInstance3D
		var ear_material := ShaderMaterial.new()
		ear_material.shader = preload("res://character/ear_skin.gdshader")
		ear_material.set_shader_parameter("source_ear", preload("res://character/ear_photo.png"))
		var right: bool = key == "RightAuricle"
		ear_material.set_shader_parameter("side", 1.0 if right else -1.0)
		ear_material.set_shader_parameter("anchor", marks.ear_r if right else marks.ear_l)
		ear.material_override = ear_material
	preload("res://character/portrait_eyes.gd").attach(head)
	Details.attach(head, marks)
	var hair := head.get_node("CombedShortHair") as MeshInstance3D
	var fibers := ShaderMaterial.new()
	fibers.shader = preload("res://character/photo_hair.gdshader")
	fibers.set_shader_parameter("photo", preload("res://character/hair_photo.png"))
	fibers.set_shader_parameter("scalp", preload("res://character/scalp_photo.png"))
	fibers.set_shader_parameter("flow", preload("res://character/strand_flow.png"))
	hair.material_override = fibers
	return head
