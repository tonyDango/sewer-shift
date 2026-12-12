extends SceneTree
# Offline projection pass. The two external reference plates are never shipped.
func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	var path := OS.get_environment("OUTFIT_DIR")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	assert(doc.append_from_file(path.path_join("neutral.glb"), state)==OK)
	var source := doc.generate_scene(state)
	var face := source.find_child("KeeperPortrait", true, false) as MeshInstance3D
	var pass_uv := SubViewport.new()
	pass_uv.size = Vector2i(3072,1536)
	pass_uv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(pass_uv)
	var actor := MeshInstance3D.new()
	actor.mesh = face.mesh
	var projector := ShaderMaterial.new()
	var code := Shader.new()
	code.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("project.gdshader"))
	projector.shader = code
	var reference := Image.load_from_file(path.path_join("ref.png"))
	var oblique := Image.load_from_file(path.path_join("oblique.png"))
	assert(reference.get_size()==Vector2i(1536,1024) and oblique.get_size()==reference.get_size())
	projector.set_shader_parameter("ref",ImageTexture.create_from_image(reference))
	projector.set_shader_parameter("oblique",ImageTexture.create_from_image(oblique))
	projector.set_shader_parameter("base",actor.mesh.surface_get_material(0).albedo_texture)
	actor.material_override = projector
	pass_uv.add_child(actor)
	var lens := Camera3D.new()
	lens.position = Vector3(0,0,1.5)
	pass_uv.add_child(lens)
	for i in 3:
		await RenderingServer.frame_post_draw
	var baked := pass_uv.get_texture().get_image()
	var result := baked.save_png(path.path_join("atlas.png"))
	source.free()
	pass_uv.queue_free()
	await process_frame
	quit(result)
