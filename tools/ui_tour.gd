extends SceneTree

# Developer capture tour: walks the real game through every page and the two
# combat HUDs, saving screenshots. It never grabs the cursor and should be run
# with the dummy audio driver, off-screen, against a scratch user directory:
#
#   godot --path . --audio-driver Dummy --position -4000,-4000 --resolution 1280x720 \
#         -s tools/ui_tour.gd -- --free-cursor --shots=<dir>
const Builds = preload("res://water_builds.gd")

var shots := "user://tour"
var game: Node
var guard_hp := true
var aim_at_mobs := false
var face_boss := false
var type_errors := {}
var type_checks := 0
const FACE = preload("res://ui/pump_style.gd").FACE

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	DirAccess.make_dir_recursive_absolute(shots)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	process_frame.connect(_keep)
	_run.call_deferred()

func _keep() -> void:
	if not is_instance_valid(game) or game.state != "play":
		return
	var fight = game.fight
	if guard_hp and is_instance_valid(fight.hero):
		fight.hp = fight.max_hp
	if aim_at_mobs and is_instance_valid(fight.hero):
		var best = null
		var best_d := 1e9
		for mob in fight.mobs:
			if not is_instance_valid(mob.body) or mob.hp <= 0.0: continue
			var d: float = fight.hero.position.distance_to(mob.body.position)
			if d < best_d and d > 2.5:
				best_d = d
				best = mob
		if best != null:
			var delta: Vector3 = best.body.position + Vector3.UP * 0.8 - (fight.hero.position + Vector3.UP * 1.6)
			game.combat_view.yaw = lerp_angle(game.combat_view.yaw, atan2(-delta.x, -delta.z), 0.25)
			game.combat_view.pitch = clampf(atan2(delta.y, Vector2(delta.x, delta.z).length()), -0.35, 0.25)
			fight.view_forward = game.combat_view.forward()
	if face_boss and not fight.mobs.is_empty() and is_instance_valid(fight.mobs[0].body):
		var to: Vector3 = fight.mobs[0].body.position - fight.hero.position
		game.combat_view.yaw = lerp_angle(game.combat_view.yaw, atan2(-to.x, -to.z), 0.2)
		fight.view_forward = game.combat_view.forward()

func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout

func until(test: Callable, timeout: float) -> bool:
	var left := timeout
	while left > 0.0:
		if test.call():
			return true
		await process_frame
		left -= root.get_process_delta_time() if root.get_process_delta_time() > 0.0 else 0.016
	return false

func check_type() -> void:
	# Custom-drawn HUD items use FACE directly. Check the resulting theme on
	# stock widgets too, including controls outside the main menu stage.
	for node in root.find_children("*", "", true, false):
		var font: Font
		var text: String
		if node is Label3D and node.is_visible_in_tree():
			font = node.font
			text = node.text
		elif (node is Label or node is Button or node is LineEdit) and node.is_visible_in_tree():
			font = node.get_theme_font("font")
			text = node.text
			if node is LineEdit: text += node.placeholder_text
		else:
			continue
		if text.is_empty(): continue
		type_checks += 1
		if font != FACE:
			type_errors[str(node.get_path())] = "unexpected font"
		for c in text:
			if c.unicode_at(0) > 32 and not FACE.has_char(c.unicode_at(0)):
				type_errors[c] = text

func snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	check_type()
	var img := root.get_texture().get_image()
	img.save_png(shots.path_join(name + ".png"))
	print("shot ", name, " ", img.get_size(), " page=", game.ui.page)

func press(action: String, hold := 0.0) -> void:
	Input.action_press(action)
	await process_frame
	if hold > 0.0:
		await wait(hold)
	Input.action_release(action)

func _run() -> void:
	var ui = game.ui
	await wait(2.5)
	await snap("01_menu")
	ui.stage.find_child("BossRushMode", true, false).grab_focus()
	await wait(0.6)
	await snap("01b_menu_rush_focus")
	if OS.get_cmdline_user_args().has("--menu-only"):
		quit()
		return
	ui.stage.find_child("ShooterMode", true, false).grab_focus()
	await wait(0.2)
	ui.menu.show_records("menu")
	await wait(0.4)
	await snap("02_records")
	ui.menu.show_settings("menu")
	await wait(0.4)
	await snap("03_settings")
	ui.menu.show_display()
	await wait(.3)
	await snap("03b_display")
	ui.menu.show_help("menu")
	await wait(0.4)
	await snap("04_quickref")
	ui.notebook.open("help", "shooter")
	await wait(0.4)
	await snap("05_notes_mods")
	ui.notebook.open("help", "boss_rush")
	await wait(0.4)
	await snap("05b_notes_bosses")
	ui.show_menu()
	ui.wardrobe.open()
	await wait(0.8)
	ui.wardrobe._select("festival")
	await wait(1.2)
	await snap("06_wardrobe")
	ui.wardrobe._flip()
	await wait(1.4)
	await snap("06b_wardrobe_back")
	ui.wardrobe._toggle_zoom()
	await wait(1.0)
	await snap("06c_wardrobe_close")
	ui.wardrobe.close()
	await wait(0.4)

	# ---------------- Water gun survival
	game._select_mode("shooter")
	game.prefs.nozzle="I"
	game._prepare_run()
	await wait(.3)
	await snap("07_prepare")
	game.lan.open()
	await wait(.3)
	await snap("07_lan")
	game.lan.back()
	await wait(.3)
	game._start()
	await wait(1.0)
	var fight = game.fight
	fight.xp = fight.xp_next
	fight._offer_if_ready()
	await wait(0.6)
	await snap("07_upgrade_nozzle")
	ui._choose(fight.chosen_ids[0])
	ui.confirm_upgrade(fight.chosen_ids[0])
	await wait(0.3)
	fight.clock = 176.0
	aim_at_mobs = true
	await wait(3.0)
	Input.action_press("move_down")
	Input.action_press("fire")
	await wait(1.6)
	await snap("08_firefight")
	await wait(1.2)
	await snap("08b_firefight")
	await wait(1.2)
	await snap("08d_firefight")
	Input.action_release("fire")
	Input.action_release("move_down")
	Input.action_press("aim")
	await wait(1.5)
	await snap("08c_scoped_full")
	Input.action_release("aim")
	await wait(0.3)
	guard_hp = false
	fight.hp = fight.max_hp * 0.14
	await wait(0.6)
	await snap("09_lowhp_survival")
	fight.hp = fight.max_hp
	guard_hp = true
	for id in ["IA", "IA2", "O0", "OA", "R0", "RA"]:
		fight.stacks[id] = 1
	var offer := [Builds.card("JI", fight.stacks), Builds.card("IB", fight.stacks), Builds.card("RB", fight.stacks)]
	fight.chosen_ids.clear()
	for c in offer: fight.chosen_ids.append(c.id)
	fight.running = false
	fight.upgrades_offered.emit(offer)
	await wait(0.6)
	await snap("10_upgrade_links")
	ui._choose("JI")
	ui.confirm_upgrade("JI")
	await wait(0.4)
	game._pause()
	await wait(0.4)
	await snap("11_pause")
	ui._confirm_leave(true)
	await wait(0.3)
	await snap("11b_confirm")
	ui._confirm_leave(false)
	await wait(.3)
	await snap("11c_return")
	game._resume()
	await wait(0.3)
	aim_at_mobs = false
	game._finished(false)
	await wait(0.5)
	await snap("12_result_survival")

	# ---------------- Boss rush
	game._menu()
	await wait(0.3)
	game._select_mode("boss_rush")
	game._start()
	await wait(0.5)
	fight = game.fight
	face_boss = true
	if fight.lock_target() == null:
		fight.toggle_target_lock()
	var tell_at := func(cue: String) -> bool:
		var t: Dictionary = fight.rush.current_tell(fight)
		return str(t.get("cue", "")) == cue and float(t.get("remaining", 1.0)) < float(t.get("window", 0.3)) * 0.65
	if await until(tell_at.bind("red"), 40.0):
		await snap("13_boss_red")
	else:
		print("no red tell seen")
		await snap("13_boss_red_missing")
	if await until(tell_at.bind("blue"), 40.0):
		await snap("13b_boss_blue")
	else:
		print("no blue tell seen")
	guard_hp = false
	fight.hp = fight.max_hp * 0.14
	await wait(0.2)
	if await until(tell_at.bind("red"), 30.0):
		fight.hp = fight.max_hp * 0.14
		await snap("14_boss_lowhp_with_red")
	fight.hp = fight.max_hp * 0.14
	await until(func(): return fight.rush.current_tell(fight).is_empty(), 6.0)
	await wait(0.1)
	await snap("14b_boss_lowhp_only")
	fight.hp = fight.max_hp
	guard_hp = true
	var boss = fight.mobs[0]
	fight.duel.add_pressure(fight, boss, boss.max_posture * 2.0)
	await wait(0.5)
	await snap("15_deathblow_open")
	fight.hero.position = boss.body.position + (fight.hero.position - boss.body.position).normalized() * 1.6
	await until(func(): return bool(fight.duel.describe(fight).get("deathblow_ready", false)), 2.0)
	await wait(0.1)
	await snap("15b_deathblow_in_reach")
	await press("light")
	await wait(0.35)
	await snap("16_execution_fade")
	await wait(3.0)
	await snap("16b_after_execution")
	if game.state=="upgrade" and not fight.chosen_ids.is_empty():
		game.ui._choose(fight.chosen_ids[0])
		game.ui.sheets.confirm.pressed.emit()
		await wait(.25)
	game._pause()
	await wait(0.4)
	await snap("17_pause_rush")
	game._resume()
	game._finished(false)
	await wait(0.5)
	await snap("18_result_rush")
	process_frame.disconnect(_keep)
	game._menu()
	game.queue_free()
	await wait(.5)
	print("FONT checks=",type_checks," errors=",type_errors)
	quit(0 if type_errors.is_empty() and type_checks > 0 else 1)
