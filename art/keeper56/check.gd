extends SceneTree

## Render the playable actor, including the groom and eyewear. Compare
## silhouettes in the reference sheet's units without scaling each view.
const Keeper = preload("res://keeper_body.gd")
const PIXELS := 800
const COLUMN := 512
const CAMERA_HEIGHT := 2.186847
const CROWN := Vector2i(12,168)
const TEMPLE := Vector2i(168,248)

func _initialize() -> void:
	compare.call_deferred()

func row_width(im: Image, x0: int, size: int, y: int) -> float:
	var first := -1
	var last := -1
	for i in range(size):
		var c := im.get_pixel(x0+i,y)
		if (c.r8+c.g8+c.b8) < 3*142 or c.r8-c.b8 > 28:
			if first < 0:
				first = i
			last = i
	return float(last-first)

func mean_error(sheet: Image, frame: Image, column: int, region: Vector2i) -> float:
	var scale := float(COLUMN)/PIXELS
	var total := 0.0
	for y in range(region.x,region.y):
		var target := row_width(sheet,column*COLUMN,COLUMN,y)
		var row := y/scale
		var a := row_width(frame,0,PIXELS,floori(row))
		var b := row_width(frame,0,PIXELS,floori(row)+1)
		total += absf(target-scale*lerpf(a,b,row-floorf(row)))
	return total/(region.y-region.x)

func compare() -> void:
	var out := OS.get_environment("OUTFIT_DIR")
	if out.is_empty() or not FileAccess.file_exists(out.path_join("ref.png")):
		push_error("Set OUTFIT_DIR to the local folder containing ref.png")
		quit(1)
		return
	var sheet := Image.load_from_file(out.path_join("ref.png"))
	if sheet == null or sheet.get_size() != Vector2i(1536,1024):
		quit(1)
		return
	root.size = Vector2i(PIXELS,PIXELS)
	root.content_scale_size = Vector2i.ZERO
	root.msaa_3d = Viewport.MSAA_4X
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#c4c4c8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#eae5dd")
	env.environment.ambient_light_energy = .64
	world.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-46,-30,-8)
	key.light_color = Color("#fff3e1")
	key.light_energy = .98
	key.shadow_enabled = true
	world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-28,129,0)
	fill.light_color = Color("#e0edf3")
	fill.light_energy = .32
	world.add_child(fill)
	var model := Keeper.make_hero()
	world.add_child(model)
	Keeper.inspect_pose(model,0.)
	for arm in model.get_meta("arms"):
		arm[2].get_node("Plunger").hide()
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = COLUMN * .835 / 750.
	camera.position = Vector3(0,CAMERA_HEIGHT,7)
	for view in 3:
		model.rotation.y = -PI*.5*view
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame.save_png(out.path_join("check-%d.png" % view)) != OK:
			quit(1)
			return
		print("View %d / mean absolute width error in sheet pixels / crown %.2f / ears %.2f" %
			[view,mean_error(sheet,frame,view,CROWN),mean_error(sheet,frame,view,TEMPLE)])
	quit()
