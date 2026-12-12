extends CanvasLayer

signal portrait_toggled(close: bool)
signal portrait_turned(amount: float)
signal portrait_faced(angle: float)
signal outfit_previewed(id: String)
signal outfit_entrance_requested(id: String)
signal wardrobe_view_adjusted
signal outfit_equipped(id: String)
signal mode_changed(mode: String)
signal start_requested
signal resume_requested
signal restart_requested
signal menu_requested
signal pause_requested
signal mutation_confirmed
signal upgrade_chosen(id: String)
signal settings_changed(settings: Dictionary)

const Style = preload("res://ui/pump_style.gd")
const PAPER := Style.CREAM
const MUTED := Style.DIM
const GOLD := Style.BRASS
const RED := Style.RUST
const PALETTE := [Color("#75e4ca"), Color("#ffcb72"), Color("#f1a7cd")]
const DESIGN := Vector2(1280, 720)

var config := {"accent": 0, "shake": true, "auto": false, "volume": 0.75, "music_volume": 0.78, "first_person": false, "sensitivity": 1.0}
var gamepad:=false
signal redraw_requested(keep: String)
signal nozzle_selected(id: String)
signal lan_requested
signal training_requested
var records := {}
var mode := "shooter"
var page := ""
var return_page := ""
var close_portrait := false
var portrait_detail := false
var latest := {}
var upgrade_keys: Array[String] = []
var cinema: Control
var cinema_grade := ShaderMaterial.new()
var cinema_plate: ColorRect
var cinema_top: ColorRect
var cinema_bottom: ColorRect
var stage: Control
var backdrop: ColorRect
var pointer_navigation := false
var highlighted_button: Control

var regular: Font = preload("res://ui/type/SluiceInk.ttf")
var bold := FontVariation.new()
var numerals: Font = preload("res://ui/type/SluiceSigncut.ttf")
var widgets := {}
var toast_text: Label
var toast_time := 0.0
var damage_fade: Tween
var hud_fade := 1.0

const RouteSeal = preload("res://ui/route_seal.gd")
const DuelBook = preload("res://boss_duels.gd")
const ORDINALS := ["一","二","三","四","五","六","七","八","九","十"]
var display_font: Font = preload("res://ui/type/SluiceSigncut.ttf")
var extra_canvas := Vector2.ZERO
var printed_scene := ColorRect.new()
var page_voice := AudioStreamPlayer.new()
var page_turn: Tween
var menu = preload("res://ui/station_menu.gd").new(self)
var hud = preload("res://ui/station_hud.gd").new(self)
var notebook = preload("res://ui/combat_notebook.gd").new(self)
var sheets = preload("res://ui/station_sheets.gd").new(self)
var wardrobe = preload("res://ui/wardrobe.gd").new(self)

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	bold.base_font = regular
	bold.variation_embolden = 0.28
	printed_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grade := ShaderMaterial.new()
	grade.shader = preload("res://ui/menu_print.gdshader")
	printed_scene.material = grade
	add_child(printed_scene)
	printed_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	printed_scene.visible = false
	add_child(page_voice)
	page_voice.volume_db = -19.0
	backdrop = ColorRect.new()
	backdrop.color = Color.TRANSPARENT
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.theme = Theme.new()
	stage.theme.default_font = regular
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = DESIGN
	add_child(stage)
	hud.build_burst_frame()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var area := get_viewport().get_visible_rect().size
	var factor := minf(area.x / DESIGN.x, area.y / DESIGN.y)
	stage.scale = Vector2.ONE * factor
	stage.position = (area - DESIGN * factor) * 0.5
	extra_canvas = (area/factor - DESIGN)*0.5
	hud.fit_edges(extra_canvas)
	cinema.scale = stage.scale
	cinema.position = stage.position
	cinema_plate.position = -cinema.position/factor
	cinema_plate.size = area/factor
	for band in [cinema_top,cinema_bottom]:
		band.position.x = cinema_plate.position.x
		band.size.x = cinema_plate.size.x

func _tone() -> Color:
	return PALETTE[clampi(int(config.get("accent", 0)), 0, 2)]

func _clear(next: String, darkness := 0.0) -> void:
	if not is_node_ready() and not is_instance_valid(stage):
		return
	for n in stage.get_children():
		stage.remove_child(n)
		n.queue_free()
	stage.visible = true
	cinema.visible = false
	var previous := page
	page = next
	var over_menu := next == "menu" or (next in ["help","settings","records"] and return_page == "menu")
	printed_scene.visible = over_menu
	(printed_scene.material as ShaderMaterial).set_shader_parameter("sheet", 0.0 if next == "menu" else 1.0)
	if page_turn and page_turn.is_valid():
		page_turn.kill()
	stage.modulate.a = 1.0
	hud_fade = 1.0
	if previous != next and next != "hud" and not previous.is_empty():
		stage.modulate.a = 0.0
		page_turn = stage.create_tween()
		page_turn.tween_property(stage,"modulate:a",1.0,0.16)
		_voice(preload("res://ui/page_turn.wav"))
	widgets.clear()
	toast_text = null
	toast_time = 0
	backdrop.color = Color(0.03, 0.05, 0.047, darkness)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE if next == "hud" else Control.MOUSE_FILTER_STOP

func _voice(stream: AudioStream) -> void:
	if DisplayServer.get_name() == "headless":
		return
	page_voice.stream = stream
	page_voice.play()

func click() -> void:
	_voice(preload("res://ui/selector.wav"))

func _place(node: Control, parent: Control, box: Rect2) -> void:
	parent.add_child(node)
	node.position = box.position
	node.size = box.size

func _rect(parent: Control, b: Rect2, c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = c
	_place(r,parent,b)
	return r

func _label(parent: Control, b: Rect2, value: String, px: int, c := PAPER, strong := false, align := HORIZONTAL_ALIGNMENT_LEFT, technical := false) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = value
	l.add_theme_font_override("font", numerals if technical else (bold if strong else regular))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = false
	_place(l,parent,b)
	return l

func title(parent: Control, b: Rect2, value: String, px: int, c := PAPER, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _label(parent, b, value, px, c, true, align)
	l.add_theme_font_override("font", display_font)
	return l

func _paragraph(parent: Control, b: Rect2, value: String, px: int, c := MUTED) -> Label:
	var l := _label(parent,b,"",px,c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = value
	l.size = b.size
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.add_theme_constant_override("line_spacing", 3)
	return l

func rule(parent: Control, b: Rect2, joint := true, tint := Color("#56605a")) -> Control:
	var r = Style.Rule.new()
	r.joint = joint
	r.tint = tint
	_place(r, parent, b)
	return r

func button(parent: Control, b: Rect2, text_value: String, action: Callable, look := "line", px := 19, selected := false, hint := "") -> Button:
	var btn = Style.PumpButton.new()
	btn.look = look
	btn.px = px
	btn.selected = selected
	btn.face = display_font if look in ["plate", "tab"] or px >= 22 else bold
	btn.hint = hint
	btn.hint_face = regular
	btn.text = text_value
	btn.accessibility_name = text_value
	btn.add_theme_font_override("font", btn.face)
	btn.add_theme_font_size_override("font_size", px)
	_place(btn, parent, b)
	btn.pressed.connect(func():
		click()
		action.call())
	return btn

func keycap(parent: Control, b: Rect2, key: String, px := 14, tint := PAPER) -> Control:
	var k = Style.Keycap.new()
	k.key = key
	k.face = numerals
	k.px = px
	k.tint = tint
	_place(k, parent, b)
	return k

# A hand-cut ink panel with a hard shadow.
func panel(parent: Control, b: Rect2, heading := "", px := 34) -> Control:
	var p = Style.InkPanel.new()
	p.seed_value = int(b.size.x + b.size.y) % 31
	_place(p, parent, b)
	if not heading.is_empty():
		title(p, Rect2(34, 20, b.size.x - 68, px + 18), heading, px, PAPER)
		rule(p, Rect2(34, 30 + px + 16, b.size.x - 68, 10))
	return p

func focus_loop(items: Array) -> void:
	for i in items.size():
		var ctrl: Control = items[i]
		ctrl.focus_neighbor_top = ctrl.get_path_to(items[posmod(i-1, items.size())])
		ctrl.focus_neighbor_bottom = ctrl.get_path_to(items[(i+1) % items.size()])
		ctrl.focus_next = ctrl.focus_neighbor_bottom
		ctrl.focus_previous = ctrl.focus_neighbor_top

func _time(value: float) -> String:
	var t := maxi(0,ceili(value))
	return "%02d:%02d" % [floori(t / 60.0), t % 60]

func show_menu(settings: Dictionary = {}) -> void:
	menu.show_menu(settings)

func _show_help(origin: String, manual_mode: String = "") -> void:
	menu.show_help(origin, manual_mode)

func _show_settings(origin: String) -> void:
	menu.show_settings(origin)

func show_hud() -> void:
	hud.show_hud()
	hud.fit_edges(extra_canvas)

func update_hud(s: Dictionary) -> void:
	hud.update_hud(s)

func set_aim_state(hot: bool,danger: Vector2,target_name := "") -> void:
	hud.set_aim_state(hot,danger,target_name)

func set_water_impact(hit: float,killed: float) -> void:
	hud.set_water_impact(hit,killed)

func set_guard_state(threat: Dictionary,bearing := Vector2.ZERO) -> void:
	hud.set_guard_state(threat,bearing)

func set_burst_progress(progress: float, deathblow: bool = false) -> void:
	hud.set_burst_progress(progress, deathblow)

func show_pause() -> void:
	sheets.show_pause()

func _confirm_leave(again: bool) -> void:
	sheets.confirm_leave(again)

func show_upgrades(options: Array) -> void:
	sheets.show_upgrades(options)

func show_result(won: bool,s: Dictionary) -> void:
	sheets.show_result(won,s)

func _pick_mode(chosen: String) -> void:
	if chosen == mode:
		return
	mode = chosen
	mode_changed.emit(chosen)

func _return_from_sheet() -> void:
	if return_page == "pause":
		show_pause()
	else:
		show_menu()

func _choose(id:String) -> void:
	if page=="upgrade" and id in upgrade_keys: sheets.select_card(id)

func confirm_upgrade(id: String) -> void:
	if page!="upgrade" or id!=sheets.pending_card or id not in upgrade_keys: return
	page = "choosing"
	upgrade_chosen.emit(id)

func show_damage(bearing: Vector2, power: float, absorbed: bool) -> void:
	if page != "hud" or not widgets.has("damage_edge"):
		return
	var edge: ColorRect = widgets.damage_edge
	var ink := edge.material as ShaderMaterial
	edge.show()
	if damage_fade and damage_fade.is_valid():
		damage_fade.kill()
	ink.set_shader_parameter("bearing", bearing)
	ink.set_shader_parameter("shielded", absorbed)
	ink.set_shader_parameter("impact", 0.52 + power * 0.48)
	damage_fade = edge.create_tween()
	damage_fade.tween_property(ink,"shader_parameter/impact",0.0,0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func show_notice(message: String, tint: Color = PAPER) -> void:
	if page == "hud" and is_instance_valid(toast_text):
		toast_text.add_theme_color_override("font_color",tint)
		toast_text.modulate.a = 1.0
		toast_text.text = message
		toast_time = 1.5

# Mouse hits and keyboard focus are separate in Godot. Resolve a single visual
# target after GUI dispatch, including on paused pages and after a page rebuild.
func _update_highlight() -> void:
	var viewport := get_viewport()
	var target := viewport.gui_get_hovered_control() if pointer_navigation else viewport.gui_get_focus_owner()
	while is_instance_valid(target) and target != stage and not target.has_method("set_highlight"):
		target = target.get_parent_control()
	var next: Control = target if target and target.has_method("set_highlight") else null
	if next and ((next is BaseButton and next.disabled) or not stage.is_ancestor_of(next) or not next.is_visible_in_tree()):
		next = null
	if is_instance_valid(highlighted_button) and highlighted_button != next:
		highlighted_button.set_highlight(false)
	highlighted_button = next
	if next:
		next.set_highlight(true)

func _process(delta: float) -> void:
	if page != "hud": _update_highlight()
	if toast_time > 0 and is_instance_valid(toast_text):
		toast_time = maxf(0,toast_time-delta)
		toast_text.modulate.a = minf(1,toast_time*3)
		if toast_time <= 0:
			toast_text.text = ""
	hud.tick(delta)

func handle_escape() -> bool:
	if page=="mutation":
		mutation_confirmed.emit()
		return true
	match page:
		"lan","prepare":
			menu_requested.emit()
			return true
		"wardrobe":
			wardrobe.close()
			return true
		"notebook":
			notebook.close()
			return true
		"settings", "help", "records":
			_return_from_sheet()
			return true
		"confirm":
			show_pause()
			return true
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.4): gamepad=true
	elif event is InputEventMouse or event is InputEventKey: gamepad=false
	if event is InputEventMouse or event is InputEventScreenTouch:
		pointer_navigation = true
	elif event is InputEventKey and event.pressed or event is InputEventJoypadButton and event.pressed:
		pointer_navigation = false
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		pointer_navigation = false
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and handle_escape():
		get_viewport().set_input_as_handled()
	elif page == "upgrade" and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		var index := int(event.keycode - KEY_1)
		if index < upgrade_keys.size():
			get_viewport().set_input_as_handled()
			_choose(upgrade_keys[index])

func ordinal(number: int) -> String:
	return ORDINALS[number-1] if number>0 and number<=ORDINALS.size() else str(number)

func route_seal(holder: Control, box: Rect2, id: String, dark := true) -> Control:
	var mark := RouteSeal.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_route(id,dark)
	_place(mark,holder,box)
	return mark

func set_target_lock(locked: bool, screen_uv: Vector2, has_boss_projection := false) -> void:
	hud.set_target_lock(locked,screen_uv,has_boss_projection)
