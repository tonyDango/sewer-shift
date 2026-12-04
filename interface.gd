extends CanvasLayer

signal portrait_toggled(close: bool)
signal portrait_turned(amount: float)
signal portrait_faced(angle: float)
signal outfit_previewed(id: String)
signal outfit_equipped(id: String)
signal mode_changed(mode: String)
signal start_requested
signal resume_requested
signal restart_requested
signal menu_requested
signal pause_requested
signal upgrade_chosen(id: String)
signal settings_changed(settings: Dictionary)

const INK := Color("#202622")
const PLATE := Color("#2c3028")
const DEEP := Color("#181f1d")
const LINE := Color("#695c44")
const PAPER := Color("#f3e6c6")
const MUTED := Color("#c4bba1")
const GOLD := Color("#e9b763")
const RED := Color("#ec7454")
const PALETTE := [Color("#75e4ca"), Color("#ffcb72"), Color("#f1a7cd")]
const DESIGN := Vector2(1280, 720)

var config := {"accent": 0, "shake": true, "auto": false, "volume": 0.75, "music_volume": 0.78, "first_person": false, "sensitivity": 1.0}
var mode := "shooter"
var page := ""
var return_page := ""
var close_portrait := false
var portrait_detail := true
var latest := {}
var upgrade_keys: Array[String] = []
var cinema: Control
var cinema_grade := ShaderMaterial.new()
var cinema_plate: ColorRect
var cinema_top: ColorRect
var cinema_bottom: ColorRect
var stage: Control
var backdrop: ColorRect
var regular: SystemFont
var bold: SystemFont
var mono: SystemFont
var widgets := {}
var toast_text: Label
var toast_time := 0.0
var damage_fade: Tween

const IMPRESSIONS = preload("res://ui/press_atlas.png")
const CUTS := {
	"gun":Rect2(0,0,520,512), "plungers":Rect2(521,0,503,512), "valve":Rect2(1024,0,512,512),
	"king":Rect2(0,512,512,512), "wrench":Rect2(512,512,512,512), "gauge":Rect2(1024,512,512,512)
}

const RouteSeal = preload("res://ui/route_seal.gd")
const DuelBook = preload("res://boss_duels.gd")
const ORDINALS := ["一","二","三","四","五","六","七","八","九","十"]
var display_font: Font = preload("res://ui/type/StationLedgerSerif.ttf")
var impressions := {}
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
	regular = _font(false)
	bold = _font(true)
	var title_face := FontVariation.new()
	title_face.base_font = display_font
	title_face.fallbacks = [bold]
	display_font = title_face
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "DejaVu Sans Mono", "Microsoft YaHei UI", "Noto Sans CJK SC"])
	mono.font_weight = 650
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
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = DESIGN
	add_child(stage)
	hud.build_burst_frame()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _font(heavy: bool) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC", "WenQuanYi Zen Hei", "Droid Sans Fallback", "Arial Unicode MS", "sans-serif"])
	f.font_weight = 750 if heavy else 450
	return f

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
	printed_scene.visible = (next == "menu" and not close_portrait) or (next in ["help","settings"] and return_page == "menu")
	if page_turn and page_turn.is_valid():
		page_turn.kill()
	stage.modulate.a = 1.0
	if previous != next and next != "hud" and not previous.is_empty():
		stage.modulate.a = 0.65
		page_turn = stage.create_tween()
		page_turn.tween_property(stage,"modulate:a",1.0,0.14)
		if DisplayServer.get_name() != "headless":
			page_voice.stream = preload("res://ui/page_turn.wav")
			page_voice.play()
	widgets.clear()
	toast_text = null
	toast_time = 0
	backdrop.color = Color(0.066, 0.077, 0.064, darkness)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE if next == "hud" else Control.MOUSE_FILTER_STOP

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
	l.add_theme_font_override("font", mono if technical else (bold if strong else regular))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(l,parent,b)
	return l

func _paragraph(parent: Control, b: Rect2, value: String, px: int, c := MUTED) -> Label:
	var l := _label(parent,b,"",px,c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = value
	l.size = b.size
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return l

func _time(value: float) -> String:
	var t := maxi(0,ceili(value))
	return "%02d:%02d" % [floori(t / 60.0), t % 60]

func _print_art(parent: Control, box: Rect2, key: String, tint := Color.WHITE) -> TextureRect:
	if not impressions.has(key):
		var cut := AtlasTexture.new()
		cut.atlas = IMPRESSIONS
		cut.region = CUTS[key]
		cut.filter_clip = true
		impressions[key] = cut
	var print := TextureRect.new()
	print.texture = impressions[key]
	print.modulate = tint
	print.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	print.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	print.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(print,parent,box)
	return print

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
	if chosen != mode and DisplayServer.get_name() != "headless":
		page_voice.stream = preload("res://ui/selector.wav")
		page_voice.play()
	mode = chosen
	mode_changed.emit(chosen)
	show_menu()

func _toggle_portrait() -> void:
	close_portrait = not close_portrait
	portrait_detail = true
	portrait_toggled.emit(close_portrait)
	show_menu()

func _toggle_portrait_framing() -> void:
	portrait_detail = not portrait_detail
	show_menu()

func _return_from_sheet() -> void:
	if return_page == "pause":
		show_pause()
	else:
		show_menu()

func _choose(id: String) -> void:
	if page != "upgrade":
		return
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

func show_notice(message: String, tint: Color = GOLD) -> void:
	if page == "hud" and is_instance_valid(toast_text):
		toast_text.add_theme_color_override("font_color",tint)
		toast_text.modulate.a = 1.0
		toast_text.text = message
		toast_time = 1.7

func _process(delta: float) -> void:
	if toast_time > 0 and is_instance_valid(toast_text):
		toast_time = maxf(0,toast_time-delta)
		toast_text.modulate.a = minf(1,toast_time*3)
		if toast_time <= 0:
			toast_text.text = ""

func handle_escape() -> bool:
	if page == "wardrobe":
		wardrobe.close()
		return true
	if page == "notebook":
		notebook.close()
		return true
	if page == "settings" or page == "help":
		_return_from_sheet()
		return true
	if page == "confirm":
		show_pause()
		return true
	return false

func _input(event: InputEvent) -> void:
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

func route_seal(holder: Control, box: Rect2, id: String, dark: bool) -> Control:
	var mark := RouteSeal.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_route(id,dark)
	_place(mark,holder,box)
	return mark

func set_target_lock(locked: bool, screen_uv: Vector2, has_boss_projection := false) -> void:
	hud.set_target_lock(locked,screen_uv,has_boss_projection)
