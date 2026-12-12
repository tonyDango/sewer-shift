extends RefCounted

const Portrait = preload("res://character/shift_portrait.glb")
const Pigment = preload("res://character/portrait_surface.gdshader")

static var graphite := ShaderMaterial.new()
static var coating := ShaderMaterial.new()

static func make_head() -> Node3D:
	var head := Portrait.instantiate() as Node3D
	head.name = "Portrait"
	# Actor-local material parameters drive the collar and hair fit.
	for part in ["KeeperPortrait", "LidRoll", "Auricles"]:
		var surface := head.find_child(part, true, false) as MeshInstance3D
		var imported := surface.mesh.surface_get_material(0) as StandardMaterial3D
		var pigment := ShaderMaterial.new()
		pigment.shader = Pigment
		pigment.set_shader_parameter("pigment", imported.albedo_texture)
		pigment.set_shader_parameter("detail", preload("res://character/keeper_skin_detail.png"))
		pigment.set_shader_parameter("part", 2 if part == "LidRoll" else (1 if part == "Auricles" else 0))
		surface.material_override = pigment

	var scalp := head.find_child("KeeperPortrait", true, false) as MeshInstance3D
	var skin := scalp.material_override as ShaderMaterial
	for part in ["Eyes", "Crop", "BackLocks", "Brows"]:
		var mesh := head.find_child(part, true, false) as MeshInstance3D
		var finish := ShaderMaterial.new()
		if part == "Eyes":
			finish.shader = preload("res://character/cornea.gdshader")
			var film := mesh.mesh.surface_get_material(0) as StandardMaterial3D
			finish.set_shader_parameter("pigment", film.albedo_texture)
		elif part == "BackLocks":
			finish.shader = preload("res://character/rear_locks.gdshader")
			finish.set_shader_parameter("pigment", skin.get_shader_parameter("pigment"))
			mesh.visibility_range_end = 11.0
			mesh.visibility_range_end_margin = .3
		else:
			finish.shader = preload("res://character/groom.gdshader")
			finish.set_shader_parameter("brow", part == "Brows")
			finish.set_shader_parameter("pigment", skin.get_shader_parameter("pigment"))
			mesh.visibility_range_end = 11.0
			mesh.visibility_range_end_margin = .3
		mesh.material_override = finish
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if graphite.shader == null:
		graphite.shader = preload("res://character/spectacle_frame.gdshader")
		coating.shader = preload("res://character/spectacle_glass.gdshader")
	var pads := head.find_child("PadPair", true, false) as MeshInstance3D
	var hinges := head.find_child("Hinge", true, false) as MeshInstance3D
	var silicone := StandardMaterial3D.new()
	silicone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silicone.albedo_color = Color(.43, .346, .29, .42)
	silicone.roughness = .36
	pads.material_override = silicone
	pads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nickel := StandardMaterial3D.new()
	nickel.albedo_color = Color("#b2a79a")
	nickel.metallic = .64
	nickel.roughness = .26
	hinges.material_override = nickel
	var frame := head.find_child("OpticalFrame", true, false) as MeshInstance3D
	frame.material_override = graphite
	var lenses := head.find_child("OpticalLenses", true, false) as MeshInstance3D
	lenses.material_override = coating
	lenses.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return head
