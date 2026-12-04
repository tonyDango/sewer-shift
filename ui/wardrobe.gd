extends RefCounted

const Catalog = preload("res://wardrobe_catalog.gd")
const Print = preload("res://ui/station_menu.gd")
const CHARCOAL := Color("#252d28")
const TWILL := Color("#d7c8a5")
const SEAM := Color("#97886b")
const INK := Color("#302e25")
const RUST := Color("#9b4531")

var u
var selection := ""
var samples := {}
var garment_name: Label
var materials: Label
var description: Label
var worn_label: Label
var equip_button: Button

func _init(owner_ui) -> void:
	u = owner_ui

# A stitched sample-book cover with a soft cloth edge and brass press studs.
class SampleBoard extends Print.Surface:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		tooth_sheet(Rect2(4,7,w-4,h-7),Color("#111713d1"),97)
		tooth_sheet(Rect2(0,0,w-5,h-7),Color("#313d35"),318)
		tooth_sheet(Rect2(8,9,w-22,h-28),Color("#d7c8a5"),717)
		grain(Rect2(12,12,w-31,h-37),1250,Color("#6a634a30"),97)
		for y in range(17,int(h)-22,8):
			draw_line(Vector2(13,y),Vector2(13,y+3),Color("#796b52"),1.0)
		for x in range(18,int(w)-21,8):
			draw_line(Vector2(x,h-26),Vector2(x+4,h-26),Color("#887b60"),1.0)
		for y in [91,466]:
			draw_line(Vector2(26,y),Vector2(w-32,y),Color("#8a7d61"),1.0)
		for p in [Vector2(18,18),Vector2(w-22,18),Vector2(w-22,h-24)]:
			rivet(p,3.0)

class FabricSample extends Button:
	var entry: Dictionary
	var lettering: Font
	var chosen := false
	var worn := false

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
			add_theme_stylebox_override(state,StyleBoxEmpty.new())
		for changed in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
			changed.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var hot := is_hovered() or has_focus()
		var bg := Color("#37483d") if chosen else (Color("#e9ddc0") if hot else Color("#cabc9c"))
		draw_rect(Rect2(1,2,w-1,h-2),Color("#786e56"))
		draw_rect(Rect2(0,0,w-2,h-3),bg)
		draw_line(Vector2(3,h-5),Vector2(w-5,h-5),Color("#867b6166"),1.0)
		var upper := Color(str(entry.primary))
		var lower := Color(str(entry.secondary))
		var trim := Color(str(entry.trim))
		var y := floorf((h-25)*0.5)
		draw_rect(Rect2(7,y,32,24),Color("#726d59"))
		draw_colored_polygon(PackedVector2Array([Vector2(8,y+1),Vector2(37,y+1),
			Vector2(36,y+19),Vector2(32,y+22),Vector2(8,y+21)]),upper)
		draw_colored_polygon(PackedVector2Array([Vector2(8,y+17),Vector2(37,y+5),
			Vector2(36,y+19),Vector2(32,y+22),Vector2(8,y+21)]),lower)
		draw_line(Vector2(9,y+16),Vector2(36,y+5),trim,2.3,true)
		for x in [12,18,24,30]:
			draw_line(Vector2(x,y+3),Vector2(x+2,y+3),Color("#ffffff6b"),1.0)
		var font_size := 19
		var fg := Color("#fff1d0") if chosen else Color("#332f25")
		var baseline := (h+lettering.get_ascent(font_size)-lettering.get_descent(font_size))*0.5-1.0
		draw_string(lettering,Vector2(47,baseline),str(entry.name),HORIZONTAL_ALIGNMENT_LEFT,
			w-(73 if worn else 54),font_size,fg)
		if worn:
			var p := Vector2(w-15,h*0.5-1.0)
			var copper := Color("#efc079") if chosen else Color("#81402e")
			draw_arc(p,7.5,0,TAU,22,copper,1.2,true)
			draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,3),p+Vector2(4,-3)]),copper,1.8,true)
		if hot:
			draw_line(Vector2(1,2),Vector2(1,h-4),Color("#b75335"),3.0)

func open() -> void:
	var worn: Dictionary = Catalog.find_outfit(str(u.config.get("outfit",Catalog.DEFAULT_ID)))
	selection = str(worn.id)
	u.portrait_detail = false
	u._clear("wardrobe",0.06)
	u.portrait_toggled.emit(true)
	u.outfit_previewed.emit(selection)
	_build()
	_refresh()
	samples[selection].grab_focus()

func close() -> void:
	var worn: Dictionary = Catalog.find_outfit(str(u.config.get("outfit",Catalog.DEFAULT_ID)))
	u.outfit_previewed.emit(str(worn.id))
	u.portrait_toggled.emit(false)
	samples.clear()
	u.show_menu()
	var opener := u.stage.get_node_or_null("Wardrobe") as Button
	if opener != null:
		opener.grab_focus()

func _build() -> void:
	var board := SampleBoard.new()
	u._place(board,u.stage,Rect2(24,18,456,687))
	u.menu.label(board,Rect2(29,24,243,58),"更衣室",42,INK,true,true)
	worn_label = u.menu.label(board,Rect2(219,35,201,39),"",15,Color("#5c5545"),true)
	worn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	samples.clear()
	var buttons := []
	var new_index := 0
	for item: Dictionary in Catalog.OUTFITS:
		var box := Rect2(27,101,395,40)
		if str(item.id) != Catalog.DEFAULT_ID:
			var column := new_index % 2
			var row := floori(new_index / 2.0)
			box = Rect2(27+column*202,154+row*50,193,41)
			new_index += 1
		var sample := FabricSample.new()
		sample.name = "Sample_" + str(item.id)
		sample.entry = item
		sample.lettering = u.bold
		sample.pressed.connect(_select.bind(str(item.id)))
		u._place(sample,board,box)
		samples[str(item.id)] = sample
		buttons.append(sample)
	garment_name = u.menu.label(board,Rect2(27,473,393,46),"",30,INK,true,true)
	materials = u.menu.label(board,Rect2(29,518,386,24),"",15,RUST,true)
	description = u._paragraph(board,Rect2(29,550,387,60),"",18,Color("#4c493d"))
	equip_button = u.menu.button(board,Rect2(27,613,216,49),"穿上这套",_equip,"lead",22)
	equip_button.name = "EquipOutfit"
	var back: Button = u.menu.button(board,Rect2(278,617,145,41),"返回主菜单",close,"tab",18,true)
	back.name = "LeaveWardrobe"
	buttons.append_array([equip_button,back])
	var spin := Control.new()
	spin.name = "TurnMannequin"
	spin.mouse_filter = Control.MOUSE_FILTER_STOP
	spin.mouse_default_cursor_shape = Control.CURSOR_DRAG
	spin.gui_input.connect(_spin)
	u._place(spin,u.stage,Rect2(486,10,788,609))
	var turns := [
		["向左转",func(): u.portrait_turned.emit(-PI/5.0)],
		["正面",func(): u.portrait_faced.emit(0.0)],
		["背面",func(): u.portrait_faced.emit(PI)],
		["向右转",func(): u.portrait_turned.emit(PI/5.0)]]
	for i in turns.size():
		var turn: Button = u.menu.button(u.stage,Rect2(628+i*116,639,105,41),
			turns[i][0],turns[i][1],"sign",17)
		turn.name = "WardrobeTurn%d" % i
		buttons.append(turn)
	u.menu._focus_loop(buttons)

func _spin(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		u.portrait_turned.emit(event.relative.x*0.012)
	elif event is InputEventScreenDrag:
		u.portrait_turned.emit(event.relative.x*0.012)

func _select(id: String) -> void:
	if id == selection:
		return
	selection = id
	u.outfit_previewed.emit(id)
	_refresh()

func _equip() -> void:
	if selection == str(u.config.get("outfit",Catalog.DEFAULT_ID)):
		return
	u.config["outfit"] = selection
	u.outfit_equipped.emit(selection)
	_refresh()
	samples[selection].grab_focus()

func _refresh() -> void:
	var worn: Dictionary = Catalog.find_outfit(str(u.config.get("outfit",Catalog.DEFAULT_ID)))
	var preview: Dictionary = Catalog.find_outfit(selection)
	worn_label.text = "已穿　" + str(worn.name)
	garment_name.text = str(preview.name)
	materials.text = str(preview.material)
	description.text = str(preview.desc)
	equip_button.disabled = str(worn.id) == selection
	equip_button.text = "已穿戴" if equip_button.disabled else "穿上这套"
	equip_button.accessibility_name = equip_button.text
	equip_button.modulate.a = 0.63 if equip_button.disabled else 1.0
	for id: String in samples:
		var sample: FabricSample = samples[id]
		sample.chosen = id == selection
		sample.worn = id == str(worn.id)
		sample.accessibility_name = str(sample.entry.name) + ("，已穿戴" if sample.worn else "")
		sample.queue_redraw()
