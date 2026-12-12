extends SceneTree

# Exercise the same controls that mouse, keyboard and controller activate.
const Catalog = preload("res://wardrobe_catalog.gd")
const Clips = preload("res://wardrobe/entrance_clips.gd")
var game
var failures := 0
var snapshots := ""
const PEAK := {"original":1.48,"harbor":1.91,"relay":.64,"rescue":.63,"ronin":.94,
	"pilot":.49,"polar":.52,"noir":1.92,"diver":.68,"rider":.58,"signal":.81,
	"festival":1.04,"regent":1.62,"frontier":.84,"bunny":1.72,"host":2.25}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func sample(at: float) -> void:
	game.wardrobe_entrance.elapsed = at
	game._process(0)

func shot(label: String) -> void:
	if snapshots.is_empty(): return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(snapshots.path_join(label+".png"))

# Sample between keys as well. A flipped pole can look fine at both ends
# while rolling a wrist by a quarter turn in a single rendered frame.
func sweep(id: String) -> void:
	var model: Node3D = game.mannequin
	var clip = game.wardrobe_entrance
	var prev := {}
	var maximum := 0.
	var worst := ""
	var handle_error := 0.
	var visible_cue := false
	for frame in ceili(clip.duration()*60.):
		var sec := frame/60.
		clip.elapsed = sec
		preload("res://keeper_body.gd").inspect_pose(model,sec)
		clip.pose()
		visible_cue = visible_cue or clip.props.accents.ink.get_surface_count()>0
		for group in ["arms","legs"]:
			for chain in model.get_meta(group):
				for i in 3:
					var joint: Node3D = chain[i]
					var rotation := joint.quaternion
					if prev.has(joint):
						var change := rad_to_deg(rotation.angle_to(prev[joint]))
						if change>maximum:
							maximum=change
							worst="%s at %.3fs" % [joint.name,sec]
					prev[joint]=rotation
					if not joint.global_transform.is_finite() or absf(joint.basis.determinant()-1.)>.002:
						check(false,"Invalid pose "+id+" "+str(sec))
						return
		if id=="rider" and sec<=1.:
			for j in 2:
				var hand: Node3D = model.get_meta("arms")[j][2]
				var bar: Vector3 = clip.props.vehicle.to_global(Vector3((j*2-1)*.31,1.36,.38))
				handle_error=maxf(handle_error,hand.to_global(Vector3(0,-.088,.017)).distance_to(bar))
	check(maximum<31., "%s discontinuous %s (%.2f degrees)" % [id,worst,maximum])
	check(handle_error<.01, "Lost contact with handlebars "+str(handle_error))
	check(visible_cue, "Missing stage cue "+id)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): snapshots = arg.trim_prefix("--shots=")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var room = game.ui.wardrobe
	var entrance = game.wardrobe_entrance
	var worn: String = game.prefs.outfit
	room.open()
	var socket: Node3D = game.mannequin.get_meta("head_socket")
	var portrait := socket.get_node("Portrait")
	var crop := portrait.find_child("Crop",true,false) as MeshInstance3D
	var locks := portrait.find_child("BackLocks",true,false) as MeshInstance3D
	check(locks != null and locks.get_parent() == crop, "Rear hair must follow the cut under a hat")
	for part in ["Eyes", "LidRoll", "KeeperPortrait", "Crop", "BackLocks", "Brows", "PadPair", "Hinge"]:
		var piece := portrait.find_child(part,true,false) as MeshInstance3D
		check(piece != null and piece.material_override != null, "Missing portrait part " + part)
		if piece != null and part in ["Eyes", "LidRoll", "Crop", "BackLocks", "Brows", "KeeperPortrait"]:
			if part == "KeeperPortrait":
				# The full-body turnaround gives a head width near 64/612.
				# Measure in the socket's rest frame, excluding hats and hair tips.
				var head_box := piece.get_aabb()
				var stature := socket.position.y + socket.scale.y * head_box.end.y
				var fraction := head_box.size.x * socket.scale.x / stature
				check(fraction > .099 and fraction < .11,"Head width outside sheet proportions")
				# Compare the two hair layers directly. Hair overhang at the
				# back is independent of the width of the exposed temples.
				if locks != null and crop != null:
					var extra_width := locks.get_aabb().size.x / crop.get_aabb().size.x
					check(extra_width > 1.025 and extra_width < 1.105,"Rear hair taper outside sheet proportions")
					var rear_fraction := locks.get_aabb().size.x * socket.scale.x / stature
					check(rear_fraction > .108 and rear_fraction < .115, "Rear hair width relative to stature")
				var lateral := AABB()
				var points: PackedVector3Array = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				for point in points:
					# The region just above the arms of the glasses, in sheet coordinates.
					var height := 312.0 - 750.0 * point.y
					if height >= 130.0 and height <= 155.0:
						lateral = lateral.expand(point)
				var width := lateral.size.x * socket.scale.x / stature
				check(width > .096 and width < .102,"Temple width relative to stature")
			if part in ["Eyes", "LidRoll", "Crop", "BackLocks"]:
				var film := (piece.material_override as ShaderMaterial).get_shader_parameter("pigment") as Texture2D
				check(film != null and film.get_width() >= 3072, "Missing portrait texture on " + part)
			var fmt: int = (piece.mesh as ArrayMesh).surface_get_format(0)
			check((fmt & Mesh.ARRAY_FORMAT_TEX_UV2) != 0, "Secondary UVs missing on " + part)
	check(entrance.id==worn,"Opening should cue the worn skin")
	check(Clips.CLIPS.size()==Catalog.OUTFITS.size(),"Catalog/clip coverage differs")
	for entry: Dictionary in Catalog.OUTFITS:
		var id: String = entry.id
		room.samples[id].pressed.emit()
		check(entrance.id==id and entrance.elapsed==0,"Select "+id)
		check(crop.visible == (id=="bunny" or socket.get_node_or_null("WardrobeCut") == null), "Hair under headwear " + id)
		if locks != null:
			check(locks.is_visible_in_tree() == crop.is_visible_in_tree(),"Rear layers under headwear " + id)
		check(game.mannequin.get_meta("outfit_id")==id,"Real mannequin outfit "+id)
		check(game.display_set.get_node_or_null("EntranceProps")==entrance.props,"One prop set for "+id)
		for beat: Array in Clips.CLIPS[id]:
			sample(beat[0])
			for group in ["arms","legs"]:
				for chain in game.mannequin.get_meta(group):
					for j in 3:
						check(chain[j].global_transform.is_finite(),"Invalid joint "+id)
		var audio: AudioStream = entrance.props.foley.stream
		check(audio!=null and audio.get_length()<=entrance.duration(),"Sound cue "+id)
		sweep(id)
		sample(PEAK[id])
		await shot(id)
		if id in ["frontier","noir"] and not snapshots.is_empty():
			var frames := ceili(entrance.duration()*12)
			for i in frames:
				sample(i/12.0)
				await shot("%s_%03d" % [id,i])
		if id=="noir":
			sample(1.91)
			var palm: Node3D = game.mannequin.get_meta("arms")[1][2]
			var head: Node3D = game.mannequin.get_meta("head_socket")
			check(palm.to_global(Vector3(0,-.154,0)).distance_to(head.to_global(Vector3(.156,.269,.155)))<.045,"Detective's fingers should meet his brim")
		if id=="frontier":
			sample(.60)
			var seat: Node3D = entrance.props.horse
			var hips: Vector3 = game.mannequin.to_global(Vector3(0,1.14,0))
			check(hips.distance_to(seat.to_global(Vector3(0,1.71,0)))<.09,"Cowboy should sit in the saddle")
			check(entrance.props.line.visible,"Lasso should be unfurled")
			sample(2.48)
			check(game.mannequin.position.y<.05 and seat.position.x< -1.2,"Dismount should separate rider and mount")
		if id=="rider":
			sample(.56)
			for i in 2:
				var wrist: Node3D = game.mannequin.get_meta("arms")[i][2]
				var handle: Vector3 = entrance.props.vehicle.to_global(Vector3((i*2-1)*.31,1.36,.38))
				var distance := wrist.to_global(Vector3(0,-.088,.017)).distance_to(handle)
				check(distance<.115,"Rider hand/handlebar distance "+str(distance))
		room.samples[id].pressed.emit()
		check(entrance.id==id and entrance.elapsed==0,"Replaying "+id)
		game._process(entrance.duration()+.08)
		check(entrance.id.is_empty() and game.mannequin.position==Vector3.ZERO and not game.display_set.has_node("EntranceProps"),"Clean finish for "+id)
	room.samples["frontier"].pressed.emit()
	sample(.39)
	room._toggle_zoom()
	check(room.zoom and entrance.id.is_empty(),"Zoom interrupt")
	room._toggle_zoom()
	check(room.zoom_level == 2 and room.view_button.caption == "全身","Head close-up")
	room._toggle_zoom()
	check(not room.zoom and room.zoom_level == 0,"Return to full length")
	room._set_zoom(2)
	room.samples["noir"].pressed.emit()
	check(not room.zoom,"Reset close-up when switching outfits")
	room._flip()
	check(entrance.id.is_empty() and is_equal_approx(game.portrait_angle,PI),"Back view interrupt")
	room.samples["festival"].pressed.emit()
	game.ui.portrait_turned.emit(.16)
	check(entrance.id.is_empty(),"Drag interrupt")
	room.samples["rescue"].pressed.emit()
	room.close()
	game._process(.016)
	check(game.ui.page=="menu" and entrance.id.is_empty() and not game.display_set.has_node("EntranceProps"),"Close mid-entrance")
	check(game.prefs.outfit==worn and game.mannequin.get_meta("outfit_id")==worn,"Browsing must preserve worn outfit")
	# Equipping writes a real save. Run the persistence check only when the
	# launcher has redirected the game's profile into a temporary directory.
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path().to_lower()
	var data := OS.get_user_data_dir().replace("\\","/").simplify_path().to_lower()
	if not temp.is_empty() and data.begins_with(temp+"/"):
		room.open()
		for item: Dictionary in Catalog.OUTFITS:
			room.samples[str(item.id)].pressed.emit()
		var equip_id := "host" if worn=="bunny" else "bunny"
		room.samples[equip_id].pressed.emit()
		room.equip_button.pressed.emit()
		check(game.prefs.outfit==equip_id and room.equip_button.disabled,"Equip during entrance")
		room.close()
		check(game.mannequin.get_meta("outfit_id")==equip_id,"Equipped skin stays on after closing")
	print("WARDROBE ENTRANCES: ",Catalog.OUTFITS.size()," skins, ",failures," failures")
	for voice: AudioStreamPlayer in root.find_children("*","AudioStreamPlayer",true,false):
		voice.stop()
	await create_timer(.32).timeout
	game.queue_free()
	await create_timer(.35).timeout
	quit(0 if failures==0 else 1)
