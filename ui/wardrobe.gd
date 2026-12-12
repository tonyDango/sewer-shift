extends RefCounted

# The changing room gives the screen to the figure. Fabric tags sit in a
# narrow rail on the left; the outfit being tried on is framed in brass, the
# one being worn carries a corner tag.
const Catalog = preload("res://wardrobe_catalog.gd")
const Style = preload("res://ui/pump_style.gd")

var u
var selection := ""
var samples := {}
var zoom_level := 0
var zoom: bool:
	get: return zoom_level > 0
var garment_name: Label
var materials: Label
var description: Label
var status: Label
var equip_button: Button
var view_button: Button
var facing_button: Button
var facing_back := false

# Where the figure stands on the 1280x720 design canvas.
const FIGURE := Vector2(830, 360)

func _init(owner_ui) -> void:
	u = owner_ui

class FabricTag extends "res://ui/station_button.gd":
	var entry: Dictionary
	var face: Font
	var chosen := false
	var worn := false

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for changed in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
			changed.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var hot := highlighted
		var lift := -2.0 if chosen else 0.0
		var body := Rect2(0, lift, w, h)
		var seed_value: int = absi(hash(str(entry.id))) % 89
		if chosen:
			Style.ink(self, Style.blob(Rect2(-5, -5 + lift, w + 10, h + 10), 18.0, seed_value + 2, 1.2), Style.BRASS, Style.INK, 2.5, Vector2.ZERO)
		Style.ink(self, Style.blob(body, 14.0, seed_value, 1.2), Color("#1d3f39") if chosen or hot else Color("#132a26e8"), Style.INK, 2.5, Vector2(3, 4))
		# Swatch: a pinked fabric circle, main cloth over second cloth, with trim stitches.
		var upper := Color(str(entry.primary))
		var lower := Color(str(entry.secondary))
		var trim := Color(str(entry.trim))
		var c := Vector2(h * 0.5 + 2, h * 0.5 + lift)
		var rad := h * 0.5 - 7.0
		var pinked := PackedVector2Array()
		var lower_half := PackedVector2Array()
		for k in 28:
			var ang := TAU * k / 28.0
			var p := c + Vector2.RIGHT.rotated(ang) * (rad + (2.0 if k % 2 == 0 else -0.5))
			pinked.append(p)
		Style.ink(self, pinked, upper, Style.INK, 2.0, Vector2(1, 2))
		for k in 15:
			var ang := -0.35 + PI * k / 14.0
			lower_half.append(c + Vector2.RIGHT.rotated(ang) * (rad - 1.0))
		draw_colored_polygon(lower_half, lower)
		var a := c + Vector2.RIGHT.rotated(-0.35) * (rad - 4.0)
		var b := c + Vector2.RIGHT.rotated(PI - 0.35) * (rad - 4.0)
		for i in 5:
			draw_line(a.lerp(b, i / 5.0), a.lerp(b, (i + 0.55) / 5.0), trim, 2.0, true)
		var ink := Color("#f1e8d0") if chosen or hot else Color("#bdb8a3")
		if face:
			draw_string(face, Vector2(h + 2, h * 0.5 + 6 + lift), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, w - h - 8, 16, ink)
		if hot and not chosen:
			draw_dashed_line(Vector2(h+2,h-6+lift),Vector2(w-12,h-6+lift),Style.CREAM,1.8,4,true)
			draw_colored_polygon(PackedVector2Array([Vector2(w-15,2),Vector2(w-2,3),Vector2(w-3,16)]),Style.BRASS)
		if worn:
			# Round sticker: the outfit currently worn.
			var p := Vector2(w - 4, 4 + lift)
			draw_circle(p + Vector2(1, 2), 10.0, Style.INK)
			draw_circle(p, 10.0, Color("#f7eed6"))
			draw_arc(p, 10.0, 0, TAU, 20, Style.INK, 2.0, true)
			draw_polyline(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(-1.5, 3.5), p + Vector2(5, -3.5)]), Style.INK, 2.4, true)

func open() -> void:
	var worn: Dictionary = Catalog.find_outfit(str(u.config.get("outfit", Catalog.DEFAULT_ID)))
	selection = str(worn.id)
	zoom_level = 0
	facing_back = false
	u.portrait_detail = false
	u._clear("wardrobe", 0.0)
	u.close_portrait = true
	u.portrait_toggled.emit(true)
	u.portrait_faced.emit(0.0)
	u.outfit_previewed.emit(selection)
	_build()
	_refresh()
	samples[selection].grab_focus()
	u.outfit_entrance_requested.emit(selection)

func close() -> void:
	var worn: Dictionary = Catalog.find_outfit(str(u.config.get("outfit", Catalog.DEFAULT_ID)))
	u.outfit_previewed.emit(str(worn.id))
	u.close_portrait = false
	zoom_level = 0
	u.portrait_toggled.emit(false)
	samples.clear()
	u.show_menu()
	var opener := u.stage.find_child("Wardrobe", true, false) as Button
	if opener != null:
		opener.grab_focus()

func _build() -> void:
	var rail := ColorRect.new()
	rail.color = Color("#0a100ee6")
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u._place(rail, u.stage, Rect2(-400, 0, 790, 720))
	rail.set_meta("design_origin", Vector2(-400, 0))
	u.title(u.stage, Rect2(46, 34, 200, 44), "更衣", 32)
	samples.clear()
	var buttons := []
	var i := 0
	for item: Dictionary in Catalog.OUTFITS:
		var col := i % 2
		var row := floori(i / 2.0)
		var tag := FabricTag.new()
		tag.name = "Sample_" + str(item.id)
		tag.entry = item
		tag.face = u.Style.FACE
		tag.accessibility_name = str(item.name)
		tag.pressed.connect(_select.bind(str(item.id)))
		u._place(tag, u.stage, Rect2(46 + col * 164, 88 + row * 47, 156, 39))
		samples[str(item.id)] = tag
		buttons.append(tag)
		i += 1
	garment_name = u.title(u.stage, Rect2(46, 468, 320, 38), "", 26)
	materials = u._label(u.stage, Rect2(46, 504, 320, 22), "", 14, Style.DIM)
	description = u._paragraph(u.stage, Rect2(46, 532, 320, 50), "", 15, Style.BONE)
	status = u._label(u.stage, Rect2(46, 584, 320, 22), "", 14, Style.BRASS)
	equip_button = u.button(u.stage, Rect2(46, 620, 150, 50), "穿上", _equip, "plate", 20)
	equip_button.name = "EquipOutfit"
	var back: Button = u.button(u.stage, Rect2(214, 624, 140, 42), "返回", close, "line", 18)
	back.name = "LeaveWardrobe"
	buttons.append_array([equip_button, back])
	var spin := Control.new()
	spin.name = "TurnMannequin"
	spin.mouse_filter = Control.MOUSE_FILTER_STOP
	spin.mouse_default_cursor_shape = Control.CURSOR_DRAG
	spin.gui_input.connect(_spin)
	u._place(spin, u.stage, Rect2(420, 0, 860, 620))
	# Keep the turntable controls legible over light fabrics in both zoomed views.
	var strip := Style.InkPanel.new()
	strip.name = "TurntableStrip"
	strip.fill = Color("#0b2422f5")
	u._place(strip, u.stage, Rect2(FIGURE.x - 245, 643, 490, 54))
	var turn_left: Button = u.button(u.stage, Rect2(FIGURE.x - 230, 650, 96, 40), "← 转", func(): u.portrait_turned.emit(-PI / 6.0), "quiet", 17)
	facing_button = u.button(u.stage, Rect2(FIGURE.x - 108, 650, 96, 40), "看背面", _flip, "quiet", 17)
	view_button = u.button(u.stage, Rect2(FIGURE.x + 12, 650, 96, 40), "近看", _toggle_zoom, "quiet", 17)
	var turn_right: Button = u.button(u.stage, Rect2(FIGURE.x + 134, 650, 96, 40), "转 →", func(): u.portrait_turned.emit(PI / 6.0), "quiet", 17)
	for b in [turn_left, facing_button, view_button, turn_right]:
		b.align = HORIZONTAL_ALIGNMENT_CENTER
	turn_left.name = "WardrobeTurnLeft"
	turn_right.name = "WardrobeTurnRight"
	facing_button.name = "WardrobeFacing"
	view_button.name = "WardrobeZoom"
	buttons.append_array([turn_left, facing_button, view_button, turn_right])
	_focus_grid(buttons)

func _focus_grid(buttons: Array) -> void:
	var tags := samples.values()
	for k in tags.size():
		var t: Control = tags[k]
		var up := k - 2
		var down := k + 2
		t.focus_neighbor_top = t.get_path_to(tags[up] if up >= 0 else tags[k])
		t.focus_neighbor_bottom = t.get_path_to(tags[down] if down < tags.size() else equip_button)
		t.focus_neighbor_left = t.get_path_to(tags[k - 1] if k % 2 == 1 else tags[k])
		t.focus_neighbor_right = t.get_path_to(tags[k + 1] if k % 2 == 0 and k + 1 < tags.size() else facing_button)
	for k in buttons.size():
		var c: Control = buttons[k]
		c.focus_next = c.get_path_to(buttons[(k + 1) % buttons.size()])
		c.focus_previous = c.get_path_to(buttons[posmod(k - 1, buttons.size())])
	equip_button.focus_neighbor_top = equip_button.get_path_to(tags[tags.size() - 1])

func _spin(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		u.portrait_turned.emit(event.relative.x * 0.012)
	elif event is InputEventScreenDrag:
		u.portrait_turned.emit(event.relative.x * 0.012)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var closer: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
		_set_zoom(clampi(zoom_level + (1 if closer else -1), 0, 2))

func _flip() -> void:
	facing_back = not facing_back
	u.portrait_faced.emit(PI if facing_back else 0.0)
	facing_button.caption = "看正面" if facing_back else "看背面"
	facing_button.queue_redraw()

func _toggle_zoom() -> void:
	_set_zoom((zoom_level + 1) % 3)

func _set_zoom(level: int) -> void:
	if level == zoom_level:
		return
	u.wardrobe_view_adjusted.emit()
	zoom_level = level
	view_button.caption = ["近看", "特写", "全身"][zoom_level]
	view_button.queue_redraw()

func _select(id: String) -> void:
	u.click()
	if id != selection:
		selection = id
		u.outfit_previewed.emit(id)
		_refresh()
	facing_back = false
	facing_button.caption = "看背面"
	facing_button.queue_redraw()
	zoom_level = 0
	view_button.caption = "近看"
	view_button.queue_redraw()
	u.outfit_entrance_requested.emit(id)

func _equip() -> void:
	if selection == str(u.config.get("outfit", Catalog.DEFAULT_ID)):
		return
	u.config["outfit"] = selection
	u.outfit_equipped.emit(selection)
	_refresh()
	samples[selection].grab_focus()

func _refresh() -> void:
	var worn: Dictionary = Catalog.find_outfit(str(u.config.get("outfit", Catalog.DEFAULT_ID)))
	var preview: Dictionary = Catalog.find_outfit(selection)
	garment_name.text = str(preview.name)
	materials.text = str(preview.material)
	description.text = str(preview.desc)
	var wearing := str(worn.id) == selection
	status.text = "正穿着" if wearing else "试穿中　·　身上是 %s" % str(worn.name)
	status.add_theme_color_override("font_color", Style.BRASS if wearing else Style.DIM)
	equip_button.disabled = wearing
	equip_button.text = "已穿上" if wearing else "穿上"
	equip_button.accessibility_name = equip_button.text
	equip_button.queue_redraw()
	for id: String in samples:
		var tag: FabricTag = samples[id]
		tag.chosen = id == selection
		tag.worn = id == str(worn.id)
		tag.accessibility_name = str(tag.entry.name) + ("，正穿着" if tag.worn else "")
		tag.queue_redraw()
