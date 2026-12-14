extends Node3D

const WaterRig = preload("res://water_rig.gd")
const World = preload("res://world.gd")
const Cast = preload("res://cast.gd")
const Fight = preload("res://director.gd")
const Interface = preload("res://interface.gd")
const Impacts = preload("res://impact_fx.gd")
const PALETTE := [Color("#75e4ca"), Color("#ffcb72"), Color("#f1a7cd")]
const Catalog = preload("res://wardrobe_catalog.gd")
const PumpSoundtrack = preload("res://pump_soundtrack.gd")
const MenuSet = preload("res://menu_set.gd")
const PREFS := "user://shift.cfg"
# Read-only location used by releases through v2.5.
const LEGACY_PREFS := "零号堵塞/shift.cfg"
const MENU_ORIGIN := Vector3(0, 0, -12)
const CombatCamera = preload("res://combat_camera.gd")
const FirstPersonArms = preload("res://first_person_arms.gd")
const BurstCamera = preload("res://burst_camera.gd")
const ENEMY_LAYER := 8
const BODY_LAYER := 2
const HANDS_LAYER := 4
const ECHO_LAYER := 16

var soundtrack := PumpSoundtrack.new()
var wardrobe_fill := OmniLight3D.new()

var state: String = "menu":
	set(value):
		state = value
		if soundtrack.is_node_ready():
			soundtrack.scene_changed(value, mode)
		if value != "play":
			for source in hazard_voices:
				source.stop()
		if is_instance_valid(score_voice):
			if value in ["menu","result"]:
				score_voice.stop()
			else:
				score_voice.stream_paused = value!="play"
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if value == "play" and not free_cursor else Input.MOUSE_MODE_VISIBLE
# Automated UI captures run beside a live desktop and must never grab the cursor.
var free_cursor := OS.get_cmdline_user_args().has("--free-cursor")
const DISPLAY_SIZES:=[Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
var prefs := {"resolution":-1,"fullscreen":false,"nozzle":"W","accent": 0, "shake": true, "auto": false, "volume": 0.72, "music_volume": 0.78, "outfit": Catalog.DEFAULT_ID, "first_person": false, "sensitivity": 1.0}
var records := {"ruleset_version":4,"v3_time":0.0,"v3_kills":0,"v3_wins":0,"v2_time":0.0,"v2_kills":0,"v2_wins":0,"old_time":0.0,"old_kills":0,"old_wins":0,"time": 0.0, "kills": 0, "wins": 0, "rush_cleared": 0, "rush_best": 0.0, "rush_wins": 0, "rush7_best": 0.0, "rush7_wins": 0}
var camera := Camera3D.new()
var chapter_sky:=Sky.new()
var chapter_sky_mat:=ShaderMaterial.new()
var sewer_air:Environment
var menu_air: Environment
var ui = Interface.new()
var fight = Fight.new()
var impacts = Impacts.new()
var display_set := Node3D.new()
var mannequin: Node3D
var mode := "shooter"
var display_gun = WaterRig.new()
var display_armed := false
var inspection := false
var portrait_mix := 0.0
var portrait_detail_mix := 1.0
var portrait_angle := -0.28
var wardrobe_zoom := 0.0
var wardrobe_entrance := preload("res://wardrobe/entrance.gd").new()
# The inlet's painted "07" sits behind the title sign; the sign carries the number on the menu.
var inlet_marks: Array[Node] = []
var mascots: Array[Node3D] = []
var clock := 0.0
var burst_camera := BurstCamera.new()
var portrait_light := OmniLight3D.new()
var previous_threat
var combat_view := CombatCamera.new()
var hands := FirstPersonArms.new()
var rumble := 0.0
var refresh := 0.0
var slip_voice: AudioStreamPlayer
var slip_pulse := 0.0
var guard_frame := 0.0
var guard_focus := Vector3.ZERO
var clash_voice: AudioStreamPlayer
var score_voice: AudioStreamPlayer
var clash_kick := 0.0
var last_foot := Vector3.ZERO
var stride_distance := 0.0
var overflow: AudioStreamPlayer3D
var ambience: AudioStreamPlayer
var sound_pool: Array[AudioStreamPlayer] = []
var clips := {}
var hazard_voices: Array[AudioStreamPlayer3D] = []
var next_hazard_voice := 0
var pool_slot := 0
var last_kill_tone := -1.0
var xp_voices: Array[AudioStreamPlayer] = []
var xp_slot := 0
var xp_note := -1.0
var xp_wait := 0.0
var ready_voice: AudioStreamPlayer
var ready_pending := false

var lan:=preload("res://lan_session.gd").new()

func _ready() -> void:
	DisplayServer.window_set_min_size(Vector2i(800, 450))
	_load_prefs()
	_apply_display()
	_bind_controls()
	var world := World.new()
	add_child(world)
	for mark in world.find_children("*", "Label3D", false, false):
		if (mark as Label3D).text in ["07", "INLET  /  进水井"]:
			inlet_marks.append(mark)
	var station_env := world.get_world_3d().environment
	if station_env:
		chapter_sky_mat.shader=preload("res://chapter_sky.gdshader")
		chapter_sky.sky_material=chapter_sky_mat
		chapter_sky.radiance_size=Sky.RADIANCE_SIZE_32
		sewer_air=station_env.duplicate()
		sewer_air.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
		sewer_air.fog_depth_begin=23.0
		sewer_air.fog_depth_end=45.0
		sewer_air.fog_density=1.0
		menu_air = station_env.duplicate()
		menu_air.fog_enabled = true
		menu_air.fog_mode = Environment.FOG_MODE_DEPTH
		menu_air.fog_depth_begin = 3.8
		menu_air.fog_depth_end = 24.0
		menu_air.fog_light_color = Color("#122c30")
		menu_air.fog_density = 0.66
	fight.station=world
	add_child(fight)
	fight.add_child(impacts)
	fight.impacted.connect(impacts.impact)
	fight.duel_contact.connect(impacts.duel_contact)
	add_child(camera)
	camera.current = true
	camera.near = 0.1
	camera.far = 140.0
	portrait_light.light_color = Color("#ffe3c6")
	portrait_light.light_energy = 0.72
	portrait_light.omni_range = 5.5
	portrait_light.light_cull_mask = BODY_LAYER
	portrait_light.position = Vector3(0.35,0.54,-0.12)
	portrait_light.visible = false
	camera.add_child(portrait_light)
	camera.add_child(hands)
	hands.setup(PALETTE[int(prefs.accent)])
	hands.set_outfit(prefs.outfit)
	_set_layers(hands, HANDS_LAYER)
	hands.visible = false
	_prepare_display()
	add_child(ui)
	lan.name="LanSession"
	add_child(lan)
	fight.coop=lan
	ui.lan_requested.connect(lan.open)
	ui.outfit_previewed.connect(_preview_outfit)
	ui.outfit_entrance_requested.connect(_play_wardrobe_entrance)
	ui.wardrobe_view_adjusted.connect(wardrobe_entrance.stop)
	ui.outfit_equipped.connect(_equip_outfit)
	ui.portrait_toggled.connect(_view_portrait)
	ui.portrait_turned.connect(_turn_portrait)
	ui.portrait_faced.connect(_face_portrait)
	ui.mode_changed.connect(_select_mode)
	ui.start_requested.connect(_prepare_run)
	ui.redraw_requested.connect(fight.redraw_hand)
	ui.nozzle_selected.connect(func(id): prefs.nozzle=id; ui.sheets.prepare(id,_start,true))
	ui.training_requested.connect(func(): fight.practice=true; _start())
	ui.restart_requested.connect(func():
		if lan.active:
			_menu()
			lan.open()
		else: _start())
	ui.pause_requested.connect(_pause)
	ui.resume_requested.connect(_resume)
	ui.menu_requested.connect(_menu)
	ui.upgrade_chosen.connect(_upgrade)
	ui.settings_changed.connect(_settings)
	fight.upgrades_offered.connect(_offer)
	fight.mutation_reached.connect(_mutation_popup)
	ui.mutation_confirmed.connect(_close_mutation)
	fight.finished.connect(_finished)
	fight.feedback.connect(_feedback)
	fight.struck.connect(_struck)
	fight.hazard_sounded.connect(_hazard_sound)
	_audio()
	add_child(soundtrack)
	soundtrack.set_level(prefs.music_volume)
	_menu()
	if OS.get_cmdline_user_args().has("--station-lan"):
		lan.open.call_deferred()

func _bind_controls() -> void:
	var keys := {"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],
		"move_up":[KEY_W,KEY_UP],"move_down":[KEY_S,KEY_DOWN],
		"light":[KEY_J],"jump":[KEY_SPACE],"dodge":[KEY_SHIFT],
		"parry":[],"target_lock":[],"fire":[],"aim":[],"reload":[KEY_R],"special":[KEY_C],"shoot_ultimate":[KEY_X],"skill_q":[KEY_Q],"skill_e":[KEY_E],"ultimate":[KEY_R]}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for code in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action,event)
	for entry in [["light",MOUSE_BUTTON_LEFT],["parry",MOUSE_BUTTON_RIGHT],["target_lock",MOUSE_BUTTON_MIDDLE],["fire",MOUSE_BUTTON_LEFT],["aim",MOUSE_BUTTON_RIGHT]]:
		var click := InputEventMouseButton.new()
		click.button_index = entry[1]
		InputMap.action_add_event(entry[0],click)

	for pair in [["jump",JOY_BUTTON_A],["dodge",JOY_BUTTON_B],["reload",JOY_BUTTON_X],["special",JOY_BUTTON_DPAD_UP],["shoot_ultimate",JOY_BUTTON_Y],["skill_q",JOY_BUTTON_LEFT_SHOULDER],["skill_e",JOY_BUTTON_RIGHT_SHOULDER]]:
		var button:=InputEventJoypadButton.new()
		button.button_index=pair[1]
		InputMap.action_add_event(pair[0],button)
	for binding in [["move_left",JOY_AXIS_LEFT_X,-1],["move_right",JOY_AXIS_LEFT_X,1],["move_up",JOY_AXIS_LEFT_Y,-1],["move_down",JOY_AXIS_LEFT_Y,1],["fire",JOY_AXIS_TRIGGER_RIGHT,1],["aim",JOY_AXIS_TRIGGER_LEFT,1]]:
		var axis:=InputEventJoypadMotion.new()
		axis.axis=binding[1]
		axis.axis_value=binding[2]
		InputMap.action_add_event(binding[0],axis)

func _read_prefs(config: ConfigFile) -> Error:
	if FileAccess.file_exists(PREFS):
		return config.load(PREFS)
	var legacy := OS.get_user_data_dir().get_base_dir().path_join(LEGACY_PREFS)
	var err := config.load(legacy)
	if err != OK:
		return err
	var saved := ProjectSettings.globalize_path(PREFS)
	var staged := saved + ".migrating-" + str(OS.get_process_id())
	err = DirAccess.copy_absolute(legacy, staged)
	if err == OK and not FileAccess.file_exists(saved):
		err = DirAccess.rename_absolute(staged, saved)
	if FileAccess.file_exists(staged):
		DirAccess.remove_absolute(staged)
	if err != OK:
		push_warning("未能复制旧版纪录，本次仍使用原有纪录：" + error_string(err))
	if FileAccess.file_exists(saved):
		return config.load(saved)
	return OK

func _load_prefs() -> void:
	var config := ConfigFile.new()
	if _read_prefs(config) == OK:
		for key in prefs:
			prefs[key] = config.get_value("settings", key, prefs[key])
		for key in records:
			records[key] = config.get_value("records", key, records[key])
		var previous_rules:=int(config.get_value("records","ruleset_version",1))
		if previous_rules<4:
			for key in ["time","kills","wins"]:
				records[({2:"v2_",3:"v3_"}.get(previous_rules,"old_"))+key]=records[key]
				records[key]=0
			records.ruleset_version=4
	prefs.nozzle={"bore":"W","ember":"F","frost":"I"}.get(prefs.nozzle,prefs.nozzle)
	if prefs.nozzle not in ["P","L","F","I","W"]: prefs.nozzle="W"
	prefs.accent = clampi(int(prefs.accent), 0, 2)
	prefs.volume = clampf(float(prefs.volume), 0.0, 1.0)
	prefs.sensitivity = clampf(float(prefs.sensitivity), 0.45, 2.0)
	prefs.first_person = bool(prefs.first_person)
	prefs.music_volume = clampf(float(prefs.music_volume), 0.0, 1.0)
	prefs.outfit = Catalog.find_outfit(str(prefs.outfit)).id

func _save() -> void:
	var config := ConfigFile.new()
	if FileAccess.file_exists(PREFS):
		config.load(PREFS)
	for key in prefs:
		config.set_value("settings", key, prefs[key])
	for key in records:
		config.set_value("records", key, records[key])
	config.save(PREFS)

func _preview_outfit(id: String) -> void:
	Cast.Outfits.apply(mannequin, id)

func _play_wardrobe_entrance(id: String) -> void:
	portrait_angle = 0.0
	wardrobe_zoom = 0.0
	wardrobe_entrance.start(id,mannequin)

func _face_portrait(angle: float) -> void:
	wardrobe_entrance.stop()
	portrait_angle = angle

func _equip_outfit(id: String) -> void:
	var suit := Catalog.find_outfit(id)
	if prefs.outfit == suit.id:
		return
	prefs.outfit = suit.id
	hands.set_outfit(prefs.outfit)
	_set_layers(hands, HANDS_LAYER)
	_save()

func _apply_display() -> void:
	if DisplayServer.get_name()=="headless": return
	var window:=get_window()
	var index:=clampi(int(prefs.resolution),-1,DISPLAY_SIZES.size()-1)
	var screen:=DisplayServer.screen_get_size(window.current_screen)
	if prefs.fullscreen:
		window.mode=Window.MODE_FULLSCREEN
		window.scaling_3d_scale=clampf(float(DISPLAY_SIZES[index].y)/maxi(1,screen.y),.25,2.) if index>=0 else 1.
	else:
		if window.mode!=Window.MODE_WINDOWED: window.mode=Window.MODE_WINDOWED
		window.scaling_3d_scale=1.
		if index>=0:
			var area:=DisplayServer.screen_get_usable_rect(window.current_screen)
			var chosen:Vector2i=DISPLAY_SIZES[index]
			var factor:=minf(1.,minf(float(area.size.x)/chosen.x,float(area.size.y-36)/chosen.y))
			window.size=Vector2i(Vector2(chosen)*factor)
			window.position=area.position+(area.size-window.size)/2

func _settings(value: Dictionary) -> void:
	var display_changed:bool=value.get("resolution",prefs.resolution)!=prefs.resolution or value.get("fullscreen",prefs.fullscreen)!=prefs.fullscreen
	var previous_first := bool(prefs.first_person)
	for key in prefs:
		if value.has(key):
			prefs[key] = value[key]
	if display_changed: _apply_display()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(prefs.volume), 0.0001)))
	soundtrack.set_level(prefs.music_volume)
	Cast.set_accent(mannequin, PALETTE[int(prefs.accent)])
	fight.set_settings(prefs)
	if is_instance_valid(fight.hero):
		Cast.set_accent(fight.hero, PALETTE[int(prefs.accent)])
	hands.set_accent(PALETTE[int(prefs.accent)])
	if previous_first != bool(prefs.first_person) and state != "menu" and is_instance_valid(fight.hero):
		_apply_perspective()
		_game_camera(0.0, true)
	if not prefs.shake:
		rumble = 0.0
	_save()

func _prepare_display() -> void:
	add_child(display_set)
	display_set.position = MENU_ORIGIN
	mannequin = Cast.make_hero(PALETTE[int(prefs.accent)], prefs.outfit)
	mannequin.rotation.y = -0.28
	display_set.add_child(mannequin)
	# The first of the tide has already reached the boardwalk: one at the
	# keeper's heel, two silhouetted against the light in the inlet.
	for i in 3:
		var mob: Node3D = Cast.make_enemy([0, 1, 3][i])
		mob.position = [Vector3(-1.25,0,-2.3),Vector3(0.9,0,-8.6),Vector3(3.0,0,-10.6)][i]
		mob.scale = Vector3.ONE * [0.72,1.0,1.0][i]
		mob.rotation.y = [0.62,0.25,-0.55][i]
		mascots.append(mob)
		display_set.add_child(mob)
	MenuSet.build(display_set)
	var key := OmniLight3D.new()
	key.position = Vector3(-1.5, 3.2, 2.6)
	key.light_color = Color("#ffe4c3")
	key.light_energy = 0.49
	key.omni_range = 8.0
	display_set.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(2.0, 2.4, -1.3)
	rim.light_color = Color("#65ffe5")
	rim.light_energy = 0.58
	rim.omni_range = 6.8
	display_set.add_child(rim)
	wardrobe_fill.position = Vector3(0.4, 2.15, 2.8)
	wardrobe_fill.light_color = Color("#fff3de")
	wardrobe_fill.light_energy = 0.72
	wardrobe_fill.omni_range = 4.8
	wardrobe_fill.visible = false
	display_set.add_child(wardrobe_fill)

func _audio() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(prefs.volume), 0.0001)))
	if DisplayServer.get_name() == "headless":
		return
	for cue in ["light","heavy","q","e","ult","hurt","kill","level","click","boss","red","blue_tell","guard","deflect","perfect_deflect","boss_block","boss_deflect","guard_break","boss_break","deathblow","concrete_step","grate_step","jump","dodge","perfect_dodge"]:
		clips[cue] = load("res://audio/%s.wav" % cue)
	for cue in ["sludge_inhale","sludge_jet","seismic_windup","seismic_impact"]:
		clips[cue] = load("res://audio/%s.wav" % cue)
	for cue in ["xp_pickup","ult_ready","shield_hit","sludge_pop","sludge_burst","flood_reversal"]:
		clips[cue] = load("res://audio/%s.wav" % cue)
	for i in 3:
		var droplet := AudioStreamPlayer.new()
		add_child(droplet)
		droplet.stream = clips.xp_pickup
		xp_voices.append(droplet)
	ready_voice = AudioStreamPlayer.new()
	add_child(ready_voice)
	ready_voice.stream = clips.ult_ready
	ready_voice.volume_db = -5.5
	for i in 5:
		var source := AudioStreamPlayer3D.new()
		source.unit_size = 7.5
		source.max_distance = 38.0
		source.max_db = -8.0
		add_child(source)
		hazard_voices.append(source)
	slip_voice = AudioStreamPlayer.new()
	add_child(slip_voice)
	slip_voice.stream = clips.perfect_dodge
	slip_voice.volume_db = -4.1
	clash_voice = AudioStreamPlayer.new()
	add_child(clash_voice)
	clash_voice.stream = clips.perfect_deflect
	clash_voice.volume_db = -2.4
	score_voice = AudioStreamPlayer.new()
	add_child(score_voice)
	score_voice.stream = clips.ult
	score_voice.volume_db = -3.5
	for i in 10:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		sound_pool.append(voice)
	ambience = AudioStreamPlayer.new()
	add_child(ambience)
	var loop := load("res://audio/pump_room.wav") as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	ambience.stream = loop
	ambience.volume_db = -3
	ambience.play()
	overflow = AudioStreamPlayer3D.new()
	add_child(overflow)
	overflow.position = Vector3(1.6,0.15,-23.1)
	var current := load("res://audio/weir.wav") as AudioStreamWAV
	current.loop_mode = AudioStreamWAV.LOOP_FORWARD
	current.loop_end = int(current.get_length()*current.mix_rate)
	overflow.stream = current
	overflow.unit_size = 9.3
	overflow.max_distance = 53.0
	overflow.volume_db = -18.8
	overflow.play()

func _hazard_sound(cue: String, at: Vector3) -> void:
	if state != "play" or mode != "shooter" or hazard_voices.is_empty() or not clips.has(cue):
		return
	var source := hazard_voices[next_hazard_voice]
	next_hazard_voice = (next_hazard_voice + 1) % hazard_voices.size()
	source.global_position = at
	source.stream = clips[cue]
	source.volume_db = -11.0 if cue == "seismic_impact" else -13.0
	source.pitch_scale = randf_range(0.96,1.04)
	source.play()

func _tone(cue: String, strength: float = 1.0) -> void:
	if cue in ["red", "blue_tell"]:
		soundtrack.accent(0.68, 0.18)
	elif cue in ["perfect_dodge", "perfect_deflect", "boss_deflect", "deathblow"]:
		soundtrack.accent(0.50, 0.30)
	if not clips.has(cue):
		return
	if cue=="perfect_dodge":
		slip_voice.play()
		return
	if cue in ["perfect_deflect", "boss_deflect", "deathblow"]:
		clash_voice.stream = clips[cue]
		clash_voice.pitch_scale = randf_range(0.965,1.04)
		clash_voice.play()
		return
	if cue=="ult":
		score_voice.play()
		return
	var voice := sound_pool[pool_slot]
	pool_slot = (pool_slot + 1) % sound_pool.size()
	voice.stream = clips[cue]
	voice.pitch_scale = randf_range(0.94, 1.07)
	voice.volume_db = (-15.0 if clash_kick>0.0 else -10.0) + 4.0 * clampf(strength, 0, 1)
	if cue=="jump":
		voice.volume_db = -13.5
	if cue in ["concrete_step","grate_step"]:
		voice.volume_db = -22.0
	voice.play()

func _feedback(cue: String, power: float) -> void:
	if cue=="flood_reversal":
		soundtrack.accent(.8,.6)
		_tone("flood_reversal",1.0)
		return
	if cue=="chapter_swapped":
		_game_camera(0.,true)
		return
	if cue=="passage":
		soundtrack.accent(.45,1.3)
		return
	if cue == "xp_pickup":
		xp_note = maxf(xp_note,power)
		return
	if cue == "ult_ready":
		soundtrack.accent(0.60, 0.36)
		ready_pending = true
		return
	if cue == "level" and xp_note >= 0.0:
		xp_wait = 0.0
		_play_notices(0.0)
	if cue == "ult" and mode == "boss_rush":
		burst_camera.prepare(fight)
	if state == "play" and cue in ["perfect_deflect", "boss_deflect"]:
		clash_kick = 0.22
		if cue == "perfect_deflect":
			ui.show_notice("完美弹刀")
		else:
			ui.show_notice("被首领弹开", Color("#c9c2ad"))
	if cue == "perfect_dodge" and state == "play":
		slip_pulse = 0.23
		ui.show_notice("完美闪避")
	if cue == "boss" and state == "play" and mode == "shooter":
		ui.show_notice(fight.tide.boss_title(),Color("#ffbd6a"))
	if cue == "guard_break" and state == "play":
		ui.show_notice("架势崩溃",Color("#f0a648"))
	elif cue == "block" and state == "play":
		_tone("guard", 0.48)
	if cue == "kill":
		if power < 0.95 and clock - last_kill_tone < 0.095:
			return
		last_kill_tone = clock
		_tone("sludge_burst" if power >= 0.58 else "sludge_pop",power)
		return
	_tone(cue, power)
	if prefs.shake and cue in ["hurt","q","e","ult","perfect_deflect","boss_deflect","deathblow"]:
		rumble = maxf(rumble, minf(0.24, power * 0.18))

func _struck(toward_source: Vector3, strength: float, absorbed: bool) -> void:
	var forward := combat_view.forward()
	var bearing := Vector2(toward_source.dot(forward.cross(Vector3.UP)), -toward_source.dot(forward))
	ui.show_damage(bearing.normalized(), strength, absorbed)

func _play_notices(dt: float) -> void:
	xp_wait = maxf(0.0, xp_wait - dt)
	if xp_note >= 0.0 and xp_wait <= 0.0:
		if not xp_voices.is_empty():
			var voice := xp_voices[xp_slot]
			xp_slot = (xp_slot + 1) % xp_voices.size()
			voice.pitch_scale = 0.76 * pow(2.0, 1.35 * xp_note)
			voice.volume_db = lerpf(-16.5, -11.2, xp_note)
			voice.play()
		xp_note = -1.0
		xp_wait = 0.065
	if ready_pending and ui.page == "hud":
		ready_pending = false
		if fight.ult >= 100.0:
			ui.hud.signal_ready()
			if ready_voice:
				ready_voice.play()

func _menu() -> void:
	if lan.peer!=null or lan.searching: lan.close()
	fight.close_network()
	wardrobe_entrance.stop()
	fight.practice=false
	if mode == "shooter" and is_instance_valid(fight.hero):
		fight.water.suspend()
	state = "menu"
	fight.locked_mob = null
	portrait_light.visible = false
	previous_threat = null
	clash_kick = 0.0
	slip_pulse = 0.0
	guard_frame = 0.0
	hands.visible = false
	camera.far=140.0
	camera.cull_mask = 1
	camera.near = 0.10
	camera.environment = menu_air
	inspection = false
	ui.close_portrait = false
	portrait_mix = 0.0
	portrait_angle = -0.28
	fight.running = false
	fight.process_mode = Node.PROCESS_MODE_DISABLED
	fight.visible = false
	display_set.visible = true
	for mark in inlet_marks:
		mark.visible = false
	rumble = 0
	camera.fov = 39.0
	_menu_camera()
	_select_mode(mode)
	ui.records = records.duplicate()
	ui.show_menu(prefs)

func _select_mode(chosen: String) -> void:
	if chosen not in ["shooter","boss_rush"]:
		return
	mode = chosen
	ui.mode = mode
	if mode == "shooter" and not display_armed:
		display_gun.mount(mannequin)
		display_armed = true
	elif mode == "boss_rush" and display_armed:
		display_gun.unmount(mannequin)
		display_armed = false
	_show_inspection_gear()

func _view_portrait(close: bool) -> void:
	wardrobe_entrance.stop()
	inspection = close
	if not close:
		portrait_angle = -0.28
	_show_inspection_gear()
	_tone("click", 0.6)

func _show_inspection_gear() -> void:
	if display_armed:
		display_gun.gun.visible = not inspection
	for arm in mannequin.get_meta("arms"):
		arm[2].get_node("Plunger").visible = not inspection and not display_armed
	for mob in mascots:
		mob.visible = not inspection

func _turn_portrait(amount: float) -> void:
	if not wardrobe_entrance.id.is_empty():
		portrait_angle = mannequin.rotation.y
	wardrobe_entrance.stop()
	portrait_angle = wrapf(portrait_angle + amount, -PI, PI)

func _menu_camera() -> void:
	var trying_on: bool = ui.page == "wardrobe"
	wardrobe_fill.visible = trying_on
	if trying_on:
		# At the last stop use a longer lens instead of pushing the camera up
		# to the nose. Keep the pivot fixed on the turntable for all three stops.
		camera.environment = menu_air
		var bounds := get_viewport().get_visible_rect()
		var design_height: float = ui.DESIGN.y * ui.stage.scale.y
		wardrobe_zoom = lerpf(wardrobe_zoom, float(ui.wardrobe.zoom_level), 1.0 - exp(-10.0 * get_process_delta_time()))
		var frame := wardrobe_entrance.framing()
		var mid := minf(wardrobe_zoom, 1.0)
		var close := maxf(0., wardrobe_zoom-1.)
		var distance := lerpf(4.7, 2.6, mid) + frame.x
		var high_hat: bool = ui.wardrobe.selection in ["regent", "frontier", "noir", "harbor", "polar", "bunny"]
		var aim_y := lerpf(1.13, 1.91, mid) + frame.y + close * (.386 if high_hat else .336)
		var long_ears: bool = ui.wardrobe.selection=="bunny"
		if long_ears:
			aim_y+=.085+.064*close
			distance+=.27-.13*mid
		var half_angle := lerpf(20.5, 11.8 if long_ears else 9.65 if high_hat else 7.79, close)
		camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(half_angle)) * bounds.size.y / design_height))
		camera.position = MENU_ORIGIN + Vector3(0, aim_y + 0.08, distance)
		camera.look_at(MENU_ORIGIN + Vector3(0, aim_y, 0))
		var center: Vector2 = ui.stage.get_global_transform() * ui.wardrobe.FIGURE
		var offset := (center - bounds.get_center()) / maxf(bounds.size.y, 1.0)
		var height := 2.0 * distance * tan(deg_to_rad(camera.fov * 0.5))
		camera.position += (-camera.basis.x * offset.x + camera.basis.y * offset.y) * height
		mannequin.rotation.y = portrait_angle
		return
	camera.environment = menu_air
	# Beside the night-shift console, looking past the keeper to the inlet.
	var wide := Vector3(0.62 + 0.03*sin(clock*0.16), 1.58, 4.55)
	var stand := Vector3(0,1.36,5.05).lerp(Vector3(0,2.23,1.11),portrait_detail_mix)
	var inspect_at := Vector3(0,1.18,0).lerp(Vector3(0,2.255,0.014),portrait_detail_mix)
	var subject := Vector3(-1.05, 1.50, 0).lerp(inspect_at,portrait_mix)
	camera.fov = lerpf(40.0,lerpf(36.8,27.0,portrait_detail_mix),portrait_mix)
	camera.position = MENU_ORIGIN + wide.lerp(stand,portrait_mix)
	camera.look_at(MENU_ORIGIN + subject)
	mannequin.rotation.y = portrait_angle

func _prepare_run() -> void:
	fight.practice=false
	if mode=="boss_rush":
		_start()
		return
	ui.sheets.prepare(prefs.nozzle,_start)

func _start(run_options:Dictionary={}) -> void:
	wardrobe_entrance.stop()
	ready_pending = false
	xp_note = -1.0
	xp_wait = 0.0
	if is_instance_valid(score_voice):
		score_voice.stop()
		clash_voice.stop()
		slip_voice.stop()
	clash_kick = 0.0
	slip_pulse = 0.0
	guard_frame = 0.0
	state = "play"
	camera.environment = sewer_air if mode=="shooter" and not fight.practice else null
	camera.far=48.0 if mode=="shooter" and not fight.practice else 140.0
	_tone("click")
	display_set.visible = false
	for mark in inlet_marks:
		mark.visible = true
	fight.process_mode = Node.PROCESS_MODE_INHERIT
	fight.visible = true
	impacts.clear_effects()
	combat_view.reset()
	if mode == "shooter":
		combat_view.pitch = 0.0
	fight.view_forward = combat_view.forward()
	fight.start_run(prefs if run_options.is_empty() else run_options, mode)
	_set_layers(fight.hero, BODY_LAYER)
	_apply_perspective()
	rumble = 0.0
	_game_camera(0.0, true)
	ui.latest = fight.snapshot()
	ui.show_hud()
	if mode=="shooter":
		ui.show_notice("试射 · "+fight.water.Builds.NAMES[fight.water.nozzle] if fight.practice else "基础水枪　·　升级时选择打法")

func _pause() -> void:
	if lan.active: lan.request_pause(true)
	else: _pause_local()

func _pause_local() -> void:
	if fight.practice:
		_menu()
		ui.sheets.prepare(prefs.nozzle,_start,true)
		return
	if state != "play":
		return

	if mode == "shooter":
		fight.water.suspend()
	state = "pause"
	fight.process_mode = Node.PROCESS_MODE_DISABLED
	ui.latest = fight.snapshot()
	ui.show_pause()
	_tone("click")

func _resume() -> void:
	if lan.active: lan.request_pause(false)
	else: _resume_local()

func _resume_local() -> void:
	if state != "pause":
		return
	if mode=="shooter": fight.water.suspend()
	state = "play"
	fight.process_mode = Node.PROCESS_MODE_INHERIT
	ui.show_hud()
	ui.update_hud(fight.snapshot())

func _offer(options: Array) -> void:

	if lan.active and lan.hosting and not lan.draft: lan.start_draft(not options.is_empty() and str(options[0].id).begins_with("boss_"))
	state = "upgrade"
	fight.process_mode = Node.PROCESS_MODE_DISABLED
	ui.latest = fight.snapshot()
	ui.show_upgrades(options)

func _upgrade(id: String) -> void:
	if state != "upgrade" or not fight.chosen_ids.has(id):
		return
	var label_text: String = fight.upgrade_title(id)
	fight.choose_upgrade(id)
	if fight.running:
		state = "play"
		fight.process_mode = Node.PROCESS_MODE_INHERIT
		if mode=="shooter": fight.water.suspend()
		ui.show_hud()
		ui.update_hud(fight.snapshot())
		ui.show_notice("装上 " + label_text)
		lan.picked()
	_tone("click")

func _mutation_popup(id:String) -> void:
	state="mutation"
	fight.process_mode=Node.PROCESS_MODE_DISABLED
	ui.latest=fight.snapshot()
	ui.sheets.show_mutation(id)

func _close_mutation() -> void:
	if state!="mutation" or fight.pending_mutation.is_empty(): return
	fight.water.suspend()
	fight.acknowledge_mutation()
	if fight.running:
		state="play"
		fight.process_mode=Node.PROCESS_MODE_INHERIT
		ui.show_hud()
		ui.update_hud(fight.snapshot())

		lan.picked()

func _finished(won: bool) -> void:
	if lan.active: lan.finish(won)
	state = "result"
	fight.process_mode = Node.PROCESS_MODE_DISABLED
	var report: Dictionary = fight.snapshot()
	if mode == "boss_rush":
		records.rush_cleared = maxi(int(records.rush_cleared), int(report.boss_cleared))
		if won:
			records.rush7_wins += 1
			if float(records.rush7_best) <= 0.0 or float(report.time) < float(records.rush7_best):
				records.rush7_best = float(report.time)
	else:
		records.time = maxf(float(records.time), float(report.time))
		records.kills = maxi(int(records.kills), int(report.kills))
		if won:
			records.wins += 1
	_save()
	report["records"] = records.duplicate()
	ui.records = records.duplicate()
	ui.show_result(won, report)
	_tone("level" if won else "hurt")

func _input(event: InputEvent) -> void:
	var executing: bool = state == "play" and mode == "boss_rush" and fight.duel.execution_target != null
	if state=="play" and mode=="boss_rush" and not executing and event.is_action_pressed("target_lock"):
		fight.toggle_target_lock()
		get_viewport().set_input_as_handled()
		return
	if state == "play" and not executing and fight.skill_id != "r" and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not free_cursor:
		if fight.lock_target()==null:
			combat_view.rotate_mouse(event.screen_relative, float(prefs.sensitivity))
			fight.view_forward = combat_view.forward()
		get_viewport().set_input_as_handled()
		return
	if state == "play" and mode == "boss_rush" and not executing and fight.skill_id != "r" and event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_V or event.keycode == KEY_V):
		var first := not bool(prefs.first_person)
		ui.config.first_person = first
		_settings({"first_person":first})
		ui.show_notice("第一人称" if first else "第三人称")
		get_viewport().set_input_as_handled()
		return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START):
		if ui.has_method("handle_escape") and ui.handle_escape():
			get_viewport().set_input_as_handled()
			return
		if state == "play":
			_pause()
		elif state == "pause":
			_resume()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not lan.active and state == "play" and is_node_ready():
		_pause()

func _set_layers(root: Node3D, layer_mask: int) -> void:
	for visual in root.find_children("*", "VisualInstance3D", true, false):
		(visual as VisualInstance3D).layers = layer_mask

func _apply_perspective() -> void:
	var first := mode == "boss_rush" and bool(prefs.first_person)
	camera.cull_mask = 1 | ENEMY_LAYER | ECHO_LAYER | (HANDS_LAYER if first else BODY_LAYER)
	camera.near = 0.035 if first else 0.10
	camera.fov = 78.0 if first else 62.5
	hands.visible = first

func _footfalls(snap: bool) -> void:
	var here: Vector3 = fight.hero.position
	if snap or fight.skill_id!="" or fight.parry_busy() or fight.evade.busy() or fight.field_action()!="" or fight.jump_height()>0.01:
		stride_distance = 0.0
	else:
		stride_distance += minf(0.36,here.distance_to(last_foot))
		if stride_distance >= 1.34:
			stride_distance -= 1.34
			_tone("grate_step" if (fight.network.grate(here) if fight.network!=null else World.is_grating(here)) else "concrete_step",0.36)
	last_foot = here

func _frame_guard(first: bool, dt: float) -> void:
	if not first or not fight.parry_busy():
		return
	var aim = fight.guard.target
	if aim == null or not is_instance_valid(aim.body):
		return
	var eye: Vector3 = fight.hero.position+Vector3.UP*CombatCamera.EYE_HEIGHT
	var spot: Vector3 = fight.guard.contact_point if fight.guard.success else aim.body.position+Vector3.UP*(1.45*float(aim.body.get_meta("size",1.0)))
	var delta := spot-eye
	if Vector2(delta.x,delta.z).length_squared()<0.025:
		return
	var rate := 1.0-exp(-28.0*dt)
	combat_view.yaw = lerp_angle(combat_view.yaw,atan2(-delta.x,-delta.z),rate)
	var target_pitch := clampf(atan2(delta.y,Vector2(delta.x,delta.z).length()),deg_to_rad(-39.0),deg_to_rad(33.0))
	combat_view.pitch = lerpf(combat_view.pitch,target_pitch,rate*0.71)

func _shoulder_guard(dt: float) -> void:
	var target_weight := 0.0
	if fight.parry_busy() and fight.guard.target!=null and is_instance_valid(fight.guard.target.body):
		target_weight = 1.0
		if fight.guard.success:
			guard_focus = fight.guard.contact_point
			target_weight *= 1.0-smoothstep(0.56,1.0,fight.guard.phase())
		else:
			guard_focus = fight.hero.global_position.lerp(fight.guard.target.body.global_position,0.38)+Vector3.UP*1.70
	guard_frame = lerpf(guard_frame,target_weight,1.0-exp(-dt*(21.0 if target_weight>guard_frame else 15.0)))
	if guard_frame<0.002:
		return
	var forward := -camera.global_basis.z
	var pivot: Vector3 = fight.hero.global_position+Vector3.UP*1.67
	var eye := camera.global_position+(camera.global_basis.x*0.72+Vector3.UP*0.16)*guard_frame
	camera.global_position = combat_view._clip_arm(pivot,eye)
	var toward := camera.global_position.direction_to(guard_focus)
	if toward.dot(forward)>0.25:
		camera.look_at(camera.global_position+forward.slerp(toward,0.43*guard_frame),Vector3.UP)

func _game_camera(dt: float, snap: bool = false) -> void:
	var first := mode == "boss_rush" and bool(prefs.first_person)
	_footfalls(snap)
	var execution_t: float = fight.duel.execution_progress() if mode == "boss_rush" else -1.0
	var executing := execution_t >= 0.0
	var burst: bool = fight.skill_id == "r" and not executing
	_apply_perspective()
	_frame_guard(first,dt)
	combat_view.update(camera,fight,dt,first,0.0 if burst or executing else rumble,clock,snap)
	if mode == "boss_rush" and not first and not burst and not executing:
		_shoulder_guard(dt)
	else:
		guard_frame = 0.0
	rumble = maxf(0.0,rumble-dt*1.4)
	clash_kick = maxf(0.0,clash_kick-dt)
	if clash_kick>0.0 and not burst and not executing and prefs.shake:
		var pulse := clash_kick/0.22
		camera.fov -= 2.4*pulse*pulse
		camera.rotate_object_local(Vector3.BACK,deg_to_rad(0.95*pulse*sin((1.0-pulse)*5.4)))
	slip_pulse = maxf(0.0,slip_pulse-dt)
	if not burst and not executing and prefs.shake:
		if fight.evade.busy():
			camera.fov += (2.6 if first else 3.8)*sin(PI*fight.evade.phase())
		if slip_pulse>0.0:
			camera.fov += 1.8*slip_pulse/0.23
	if camera.environment==sewer_air and sewer_air!=null:
		var mist:float=fight.tide.mist()
		camera.fov=lerpf(camera.fov,26.,mist)
		var view_size:=camera.get_viewport().get_visible_rect().size
		var half_width:=tan(deg_to_rad(camera.fov*.5))*view_size.aspect()
		var depth:=minf(45.,54./sqrt(1.+half_width*half_width))
		var tone:Color=[Color("#14333c"),Color("#3c324f"),Color("#5d2928")][fight.tide.stage]
		sewer_air.fog_light_color=tone.lerp(Color("#070811"),mist)
		sewer_air.background_mode=Environment.BG_SKY if fight.tide.stage>0 else Environment.BG_COLOR
		if chapter_sky_mat.get_shader_parameter("inferno")!=(fight.tide.stage==2):
			chapter_sky_mat.set_shader_parameter("inferno",fight.tide.stage==2)
		var backdrop:=chapter_sky if fight.tide.stage>0 else null
		if sewer_air.sky!=backdrop: sewer_air.sky=backdrop
		sewer_air.fog_sky_affect=lerpf(.34,1.,mist) if fight.tide.stage>0 else 1.
		sewer_air.background_color=sewer_air.fog_light_color
		sewer_air.fog_depth_end=lerpf(depth,3.4,mist)
		sewer_air.fog_depth_begin=lerpf(depth*.51,.35,mist)
		camera.far=depth+3.
	var progress: float = fight.skill_progress()
	portrait_light.visible = burst and progress < 0.52
	if burst:
		burst_camera.frame(camera,fight,progress,first)
		hands.visible = first and (camera.cull_mask & HANDS_LAYER) != 0
		portrait_light.light_energy = 0.56 * (1.0-smoothstep(0.30,0.48,progress))
	if executing:
		burst_camera.deathblow_frame(camera, fight, execution_t, first, prefs.shake)
		hands.visible = first and (camera.cull_mask & HANDS_LAYER) != 0
	else:
		burst_camera.deathblow_side = Vector3.ZERO
	ui.set_burst_progress(execution_t if executing else (progress if burst else -1.0), executing)
	if hands.visible:
		var action: String = fight.skill_id
		var action_t := progress
		var action_side: float = fight.skill_side_sign
		if action.is_empty():
			action = fight.field_action()
			action_t = fight.field_progress()
		if fight.evade.busy():
			action = "dodge"
			action_t = fight.evade.phase()
			action_side = fight.evade.side_sign
		if fight.parry_busy():
			action = "riposte" if fight.guard.success else "parry"
			action_t = fight.guard.phase()
		if fight.guard.broken > 0.0:
			action = "guard_break"
			action_t = 1.0 - fight.guard.broken / fight.guard.BREAK_TIME
		hands.set_action(action,action_t,action_side)
		var walk := Input.get_vector("move_left","move_right","move_up","move_down").length()
		var prepared := 0.0
		if fight.linked_start and int(fight.hero.get_meta("prepared_stage",0)) == fight.attack_stage:
			prepared = float(fight.hero.get_meta("prepared_phase",0.0))
		hands.pose(dt,fight.phase,walk,fight.attack_progress(),fight.attack_stage,fight.attack_heavy,
			fight.attack_timer > 0.0,fight.link_next,fight.link_at,prepared)
		fight.guard.first_person(hands)
	var target_name := str(Fight.EnemyMoves.NAMES[combat_view.aim_kind]) if combat_view.aim_kind >= 0 else ""
	if mode=="shooter" and Fight.Fauna.SPEC.has(combat_view.aim_breed): target_name=Fight.Fauna.SPEC[combat_view.aim_breed][2]
	if mode == "boss_rush" and combat_view.aim_hot and fight.rush.index >= 0:
		target_name = fight.BossDuels.ROSTER[fight.rush.index].name
	ui.set_aim_state(combat_view.aim_hot,combat_view.rear_danger,target_name)
	var marked = fight.lock_target()
	var projected_foe = marked
	if mode == "boss_rush" and not fight.mobs.is_empty() and fight.mobs[0].body.get_meta("posture_broken", false):
		projected_foe = fight.mobs[0]
	var uv := Vector2(-1,-1)
	if projected_foe != null and is_instance_valid(projected_foe.body) and not burst and not executing:
		var focus: Vector3 = fight.lock_focus(projected_foe)
		if not camera.is_position_behind(focus):
			var bounds := get_viewport().get_visible_rect()
			var projected := camera.unproject_position(focus)
			if bounds.has_point(projected):
				uv = (projected - bounds.position) / bounds.size
	ui.set_target_lock(marked != null, uv, mode == "boss_rush" and uv.x >= 0.0)
	if mode == "shooter":
		ui.set_water_impact(fight.water.hit_flash,fight.water.kill_flash)
		if fight.water.hit_flash > 0.10:
			soundtrack.accent(0.84, 0.07)
		return
	var warning: Dictionary = fight.rush.current_tell(fight)
	var source = warning.get("mob")
	var incoming_beat := "%s/%s/%d" % [source.get_instance_id(),str(warning.name),int(source.beat_index)] if source!=null else ""
	if source != null and incoming_beat != previous_threat:
		_tone("blue_tell" if warning.cue == "blue" else "red",0.72)
	previous_threat = incoming_beat
	var bearing := Vector2.ZERO
	if source != null:
		var flat := combat_view.forward()
		var incoming: Vector3 = warning.direction
		bearing = Vector2(incoming.dot(flat.cross(Vector3.UP)),-incoming.dot(flat)).normalized()
	ui.set_guard_state(warning,bearing)


func _process(dt: float) -> void:
	clock += dt
	if state == "menu":
		portrait_mix = lerpf(portrait_mix, 1.0 if inspection else 0.0, 1.0 - exp(-9.0*dt))
		portrait_detail_mix = lerpf(portrait_detail_mix,float(ui.portrait_detail),1.0-exp(-10.0*dt))
		wardrobe_entrance.advance(dt)
		_menu_camera()
		if inspection:
			Cast.Wardrobe.inspect_pose(mannequin,clock)
			wardrobe_entrance.pose()
		else:
			Cast.animate_hero(mannequin,clock,0,0,1,false)
		if display_armed and not inspection:
			display_gun.pose(mannequin,0.0,0.0,0.0,-1.0,0.0,0.0)
		for i in mascots.size():
			Cast.animate_enemy(mascots[i], clock * 0.8 + i, 0.32)
	elif state == "play" and is_instance_valid(fight.hero):
		if mode=="shooter" and ui.gamepad and not Input.get_connected_joypads().is_empty():
			var pad:int=Input.get_connected_joypads()[0]
			var axis:=Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
			if axis.length()>.17:
				combat_view.rotate_mouse(axis*dt*900,float(prefs.sensitivity))
				fight.view_forward=combat_view.forward()
		_game_camera(dt)
		_play_notices(dt)
		refresh -= dt
		if refresh <= 0.0:
			refresh = 0.06
			var stats: Dictionary = fight.snapshot()
			ui.update_hud(stats)

func _exit_tree() -> void:
	for source in [clash_voice,slip_voice,score_voice,overflow]:
		if is_instance_valid(source):
			source.stop()
			source.stream = null
	if is_instance_valid(ambience):
		ambience.stop()
		ambience.stream = null
	for voice in sound_pool:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
