extends SceneTree
## Synthetic viewport pointer events exercise actual GUI picking. Run in a
## separate Godot process with --script tools/ui_hover_check.gd -- --free-cursor.
var game
var ui
var failures := 0
func _initialize():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	ui=game.ui
	run.call_deferred()

func frames(n=2):
	for i in n: await process_frame

func check(value: bool, note: String):
	if not value:
		failures+=1
		printerr("FAIL ",note)

func sweep(point: Vector2, target=null):
	var e=InputEventMouseMotion.new()
	e.position=point
	e.global_position=point
	e.relative=Vector2.ONE
	root.push_input(e,true)
	await frames(3)
	var lit=[]
	for b in ui.stage.find_children("*","Control",true,false):
		if b.has_method("set_highlight") and b.highlighted: lit.append(b)
		if b.has_method("_travel") and not b.highlighted:
			check(b.travel==0,"stale travel "+b.name)
	if target:
		check(lit.size()==1 and lit[0]==target, "hover "+target.name+" got "+str(lit))
	else: check(lit.is_empty(),"blank hover")

func sweep_page():
	for b in ui.stage.find_children("*","Button",true,false):
		if not b.disabled and b.is_visible_in_tree():
			await sweep(b.get_global_rect().get_center(),b)
	await sweep(ui.stage.get_global_transform()*Vector2(8,8))

func run():
	await create_timer(1).timeout
	await sweep_page()
	var gear=ui.stage.find_child("Settings",true,false)
	await sweep(gear.get_global_rect().get_center(),gear)
	var nav=InputEventKey.new()
	nav.keycode=KEY_TAB
	nav.pressed=true
	root.push_input(nav,true)
	await frames(3)
	check(ui.highlighted_button == root.gui_get_focus_owner() and not ui.pointer_navigation,"keyboard takeover")
	ui.menu.show_settings("menu")
	await sweep_page()
	for slider in ui.stage.find_children("*","HSlider",true,false):
		await sweep(slider.get_global_rect().get_center(),slider)
	await sweep(ui.stage.get_global_transform()*Vector2(8,8))
	ui.sheets.show_pause()
	await sweep_page()
	ui.sheets.confirm_leave(false)
	await sweep_page()
	ui.notebook.open("pause","shooter")
	await sweep_page()
	var route=ui.stage.find_children("*","Button",true,false)[1]
	await sweep(route.get_global_transform()*Vector2(16,22),route)
	ui.show_upgrades([{"id":"jet_core","title":"贯流"},{"id":"flame_core","title":"焰炬"},{"id":"frost_core","title":"霜针"}])
	await sweep_page()
	ui.show_menu()
	ui.wardrobe.open()
	await sweep_page()
	print("UI hover checks: ", failures, " failures")
	game.queue_free()
	await create_timer(.7).timeout
	quit(1 if failures else 0)
