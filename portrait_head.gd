extends RefCounted

const Fit = preload("res://character/face_fit.gd")
const Anatomy = preload("res://character/keeper_anatomy.glb")
const PortraitTexture = preload("res://character/keeper_face_pigment.png")
const Complexion = preload("res://character/keeper_dermis.png")
const Details = preload("res://portrait_details.gd")
const Clipper = preload("res://character/clipper_albedo.png")

static func make_head() -> Node3D:
	var head := Anatomy.instantiate() as Node3D
	head.name = "Portrait"
	var face := head.get_node("FittedFace") as MeshInstance3D
	# Independent Blender shapes fit profile depth and lower cheek volume.
	for sculpt in [&"Profile from side reference", &"Malar and mandibular width"]:
		face.set_blend_shape_value(face.find_blend_shape_by_name(sculpt), 1.0)
	var pigment := ShaderMaterial.new()
	pigment.shader = preload("res://character/fitted_pigment.gdshader")
	pigment.set_shader_parameter("portrait", PortraitTexture)
	pigment.set_shader_parameter("keeper_pigment", Complexion)
	face.material_override = pigment
	var vault := head.get_node("CranialVault") as MeshInstance3D
	var scalp := ShaderMaterial.new()
	scalp.shader = preload("res://character/upper_head.gdshader")
	scalp.set_shader_parameter("clipper", Clipper)
	scalp.set_shader_parameter("rim_pigment", PortraitTexture)
	scalp.set_shader_parameter("keeper_pigment", Complexion)
	vault.material_override = scalp
	for node_name in ["LeftAuricle", "RightAuricle"]:
		var ear := head.get_node(node_name) as MeshInstance3D
		var tissue := ShaderMaterial.new()
		tissue.shader = preload("res://character/ear_skin.gdshader")
		tissue.set_shader_parameter("keeper_pigment", Complexion)
		tissue.set_shader_parameter("side", 1.0 if node_name == "RightAuricle" else -1.0)
		ear.material_override = tissue
	Details.attach(head, Fit.landmarks())
	return head
