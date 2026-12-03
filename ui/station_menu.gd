extends RefCounted

const SOOT: = Color("#20211c")
const TAR: = Color("#161a17")
const BONE: = Color("#f0e5c8")
const DUST: = Color("#b4b09b")
const PAPER: = Color("#dfd4b8")
const DIM: = Color("#545246")
const OXIDE: = Color("#a84530")
const COPPER: = Color("#c69a65")
const TIDE: = Color("#9ad2b5")

var u

func _init(owner_ui) -> void :
	u = owner_ui

class Surface extends Control:
	var face: = "poster"
	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func poly(points: Array, ink: Color) -> void :
		draw_colored_polygon(PackedVector2Array(points), ink)

	func tooth_sheet(box: Rect2, ink: Color, seed_value: int) -> void :
		var rng: = RandomNumberGenerator.new()
		rng.seed = seed_value
		var points: = PackedVector2Array()
		var x: = box.position.x
		var y: = box.position.y
		var w: = box.size.x
		var h: = box.size.y
		points.append(Vector2(x, y + 3))
		for i in range(1, 17):
			points.append(Vector2(x + w * i / 17.0, y + rng.randf_range(0.0, 1.7)))
		points.append(Vector2(x + w - 2, y))
		for i in range(1, 8):
			points.append(Vector2(x + w - rng.randf_range(0.0, 2.6), y + h * i / 8.0))
		points.append(Vector2(x + w - 2, y + h))
		for i in range(15, 0, -1):
			points.append(Vector2(x + w * i / 16.0, y + h - rng.randf_range(0.0, 2.0)))
		points.append(Vector2(x, y + h - 1.0))
		draw_colored_polygon(points, ink)

	func grain(box: Rect2, count: int, ink: Color, seed_value: int) -> void :
		var rng: = RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in count:
			var pt: = box.position + Vector2(rng.randf() * box.size.x, rng.randf() * box.size.y)
			var length: = rng.randf_range(0.6, 3.7)
			draw_line(pt, pt + Vector2(length, rng.randf_range(-0.65, 0.65)), ink, rng.randf_range(0.6, 1.15), true)

	func rivet(p: Vector2, radius: float) -> void :
		draw_circle(p + Vector2(1, 2), radius + 1, Color("#090b0b"))
		draw_circle(p, radius, Color("#71634a"))
		draw_circle(p - Vector2(0.6, 0.6), radius * 0.78, Color("#94836a"))
		draw_line(p + Vector2(-0.55, 0.42) * radius, p + Vector2(0.58, -0.4) * radius, Color("#38382e"), 1.6, true)

	func poster() -> void :
		var h: = size.y
		var silhouette: = [Vector2.ZERO, Vector2(552, 0), Vector2(558, 35), Vector2(548, 113), Vector2(566, 174), Vector2(552, 250), Vector2(567, 323), Vector2(557, 388), Vector2(572, 452), Vector2(553, 508), Vector2(560, 583), Vector2(552, h), Vector2(0, h)]
		var edge: = PackedVector2Array(silhouette)
		for i in range(1, edge.size() - 1):
			edge[i].x += 8
		draw_colored_polygon(edge, Color("#503928e8"))
		poly(silhouette, Color("#1c201bfa"))
		draw_rect(Rect2(0, 0, 8, h), Color("#36271f"))
		draw_rect(Rect2(10, 0, 1, h), Color("#61513b"))
		grain(Rect2(15, 0, 531, h), 1450, Color("#bca47d22"), 713)
		for i in 48:
			var y: = i * 16.0 + 6.0
			draw_line(Vector2(536 + sin(i * 2.3) * 9.0, y), Vector2(551 + sin(i * 2.4) * 8.0, y + 12.0), Color("#aa8c5b26"), 1.0, true)
		draw_line(Vector2(42, 75), Vector2(511, 75), Color("#b9986863"), 1.0, true)
		draw_line(Vector2(42, 79), Vector2(373, 79), Color("#b9986825"), 1.0, true)
		draw_line(Vector2(48, 644), Vector2(506, 644), Color("#ba976568"), 1.0, true)
		for p in [Vector2(21, 19), Vector2(529, 19), Vector2(21, h - 20), Vector2(524, h - 22)]:
			rivet(p, 3.8)

		for i in 9:
			draw_line(Vector2(19, h - 64 - i * 9), Vector2(24 + (5 if i % 4 == 0 else 0), h - 64 - i * 9), Color("#8f795153"), 1.0)
		var c: = Vector2(62, 46)
		draw_arc(c, 17, 0, TAU, 45, Color("#c1a077"), 2.2, true)
		draw_arc(c, 13.8, 0.15, 3.1, 24, Color("#96815c"), 1.15, true)
		for j in range(-2, 3):
			var len_x: = sqrt(121.0 - pow(j * 3.5, 2))
			draw_line(c + Vector2( - len_x, j * 3.5), c + Vector2(len_x, j * 3.5), Color("#c1a077"), 1.6, true)
		var ring: = Color("#bb6045c2")
		draw_set_transform(Vector2(463, 32), -0.095, Vector2.ONE)
		draw_rect(Rect2(0, 0, 48, 27), ring, false, 2.0)
		draw_rect(Rect2(3, 3, 42, 21), Color("#bb604570"), false, 0.75)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func ticket() -> void :
		var w: = size.x
		var h: = size.y
		tooth_sheet(Rect2(3, 5, w - 3, h - 5), Color("#070b08b3"), 489)
		tooth_sheet(Rect2(0, 0, w - 3, h - 5), Color("#d6caab"), 489)
		grain(Rect2(4, 3, w - 11, h - 12), 242, Color("#574b323b"), 7131)
		var seam: = w * 0.435
		for j in range(8, roundi(h) - 10, 8):
			draw_line(Vector2(seam, j), Vector2(seam, j + 4), Color("#7b6b4f85"), 1.0)
		for y in [8.0, h - 13.0]:
			draw_line(Vector2(seam + 11, y), Vector2(w - 15, y), Color("#95806180"), 1.0)
		for i in [0, 1, 2]:
			draw_line(Vector2(11 + i * 5, h - 11), Vector2(19 + i * 5, h - 18), Color("#80775770"), 1.0)

	func book() -> void :
		var w: = size.x
		var h: = size.y
		var fold: = floorf(w * 0.463)
		tooth_sheet(Rect2(8, 12, w - 10, h - 9), Color("#080c0ae0"), 116)
		tooth_sheet(Rect2(0, 0, w - 5, h - 7), Color("#5e4130"), 37)
		tooth_sheet(Rect2(6, 6, w - 17, h - 18), Color("#a58f6e"), 13)
		tooth_sheet(Rect2(8, 3, w - 20, h - 20), Color("#c3b391"), 55)
		tooth_sheet(Rect2(10, 0, fold - 8, h - 20), Color("#d5c8a8"), 126)
		tooth_sheet(Rect2(fold - 1, 1, w - fold - 12, h - 21), Color("#e3d8bb"), 24)
		grain(Rect2(18, 7, fold - 28, h - 36), 620, Color("#765e392f"), 41)
		grain(Rect2(fold + 11, 8, w - fold - 34, h - 37), 720, Color("#76634727"), 48)
		for j in 13:
			var d: = float(j) / 13.0
			draw_line(Vector2(fold - 13 + j, 4), Vector2(fold - 13 + j, h - 21), Color(0.23, 0.19, 0.125, 0.035 + 0.2 * d * d), 1.0)
			draw_line(Vector2(fold + j, 4), Vector2(fold + j, h - 21), Color(0.23, 0.19, 0.125, 0.23 * (1.0 - d) * (1.0 - d)), 1.0)
		for y in [43, 188, 341, 500, h - 66]:
			draw_circle(Vector2(fold - 4, y), 2.4, Color("#4d4535"))
			draw_circle(Vector2(fold + 4, y + 20), 2.3, Color("#4d4535"))
			draw_line(Vector2(fold - 4, y), Vector2(fold + 4, y + 20), Color("#776647"), 2.0, true)
			draw_line(Vector2(fold - 4.5, y), Vector2(fold + 3.5, y + 19.0), Color("#d5c396"), 0.8, true)
		draw_line(Vector2(34, 99), Vector2(fold - 23, 99), Color("#76684c"), 1.4)
		draw_line(Vector2(fold + 30, 99), Vector2(w - 41, 99), Color("#76684c"), 1.4)
		poly([Vector2(w - 75, h - 21), Vector2(w - 13, h - 78), Vector2(w - 13, h - 21)], Color("#83775962"))
		poly([Vector2(w - 74, h - 21), Vector2(w - 14, h - 77), Vector2(w - 23, h - 28)], Color("#cfc1a1"))

	func _draw() -> void :
		match face:
			"poster": poster()
			"ticket": ticket()
			"book": book()

class InkButton extends Button:
	var look: = "text"
	var selected: = false
	var dark_text: = false
	var label_size: = 20
	var ink_font: Font
	var swatch: = Color.WHITE
	func _ready() -> void :
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		var empty: = StyleBoxEmpty.new()
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, empty)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void :
		if ink_font == null: return
		var w: = size.x
		var h: = size.y
		var hot: = is_hovered() or has_focus()
		var mark: = Color("#e0b57d") if not dark_text else Color("#a44733")
		var fg: = Color("#322e23") if dark_text else Color("#efdfb9")
		var x: = 0.0
		var label_align: = HORIZONTAL_ALIGNMENT_LEFT
		var label_width: = w
		if look == "lead":
			var shadow: = PackedVector2Array([Vector2(5, 8), Vector2(w - 2, 2), Vector2(w - 11, h), Vector2(3, h - 1)])
			draw_colored_polygon(shadow, Color("#090c09"))
			var red: = Color("#b64d34") if hot else Color("#a33f2d")
			var ink_fill: = PackedVector2Array([Vector2(1, 3), Vector2(w - 7, 0), Vector2(w - 1, 8), Vector2(w - 11, h - 5), Vector2(0, h - 1)])
			draw_colored_polygon(ink_fill, red.darkened(0.12) if is_pressed() else red)
			draw_line(Vector2(8, 7), Vector2(w - 20, 4), Color("#e89866"), 1.3)
			draw_line(Vector2(8, h - 7), Vector2(w - 18, h - 10), Color("#6a3025"), 1.1)
			for j in 9:
				var xx: = w - 89 + j * 5.2
				draw_line(Vector2(xx, 11), Vector2(xx - 18, h - 12), Color("#74342755"), 1.8, true)
			var p: = Vector2(w - 43, h * 0.5)
			draw_line(p - Vector2(16, 0), p + Vector2(9, 0), Color("#f7e9c1"), 2.5, true)
			draw_polyline(PackedVector2Array([p + Vector2(2, -7), p + Vector2(10, 0), p + Vector2(2, 7)]), Color("#f7e9c1"), 2.5, true)
			x = 22
			fg = Color("#fff1cc")
		elif look == "mode":
			var y: = h - 4.5
			draw_line(Vector2(0, y), Vector2(w - 1, y), Color("#8f795a"), 1.0)
			if selected:
				draw_line(Vector2(0, y), Vector2(w - 4, y - 0.4), Color("#daad72"), 3.0, true)
				draw_colored_polygon(PackedVector2Array([Vector2(1, h * 0.5), Vector2(8, h * 0.5 - 4.5), Vector2(8, h * 0.5 + 4.5)]), Color("#d8a46a"))
			x = 16
			fg = Color("#f4e6c6") if selected or hot else Color("#aaa58f")
		elif look == "tab":
			x = 12
			fg = Color("#a3442f") if selected or hot else Color("#5d5544")
			draw_line(Vector2(3, h - 4), Vector2(w - 2, h - 4), Color("#927d58"), 1)
			if selected: draw_line(Vector2(3, h - 4), Vector2(w - 7, h - 5), Color("#a84a32"), 3.0, true)
		elif look == "sample":
			var a: = Vector2(5, 3)
			var strips: = PackedVector2Array([a, a + Vector2(w - 23, -1), a + Vector2(w - 14, 2), a + Vector2(w - 19, 4), a + Vector2(w - 9, 6), a + Vector2(w - 23, 8), a + Vector2(w - 15, 10), a + Vector2(w - 32, 12), a + Vector2(0, 13)])
			draw_colored_polygon(strips, swatch.darkened(0.18))
			draw_line(a + Vector2(2, 3), a + Vector2(w - 28, 2), swatch, 4.0, true)
			draw_line(a + Vector2(6, 10), a + Vector2(w - 40, 9), swatch, 2.0, true)
			if selected:
				var tick: = PackedVector2Array([a + Vector2(4, 7), a + Vector2(8, 10), a + Vector2(15, 2)])
				draw_polyline(tick, Color("#393a2d"), 2.3, true)
			x = 5
		elif look == "sign":
			draw_colored_polygon(PackedVector2Array([Vector2(1, 2), Vector2(w - 2, 0), Vector2(w - 8, h - 2), Vector2(3, h)]), Color("#1b201ad9"))
			x = 13
		elif look == "switch":
			var p: = Vector2(3, h / 2)
			draw_line(p, p + Vector2(13, 0), mark, 1.5)
			draw_circle(p + Vector2(10 if selected else 3, 0), 3.4, mark)
			x = 25
		else:
			x = 3
		if hot and look != "lead":
			draw_line(Vector2(2, h - 2), Vector2(w - 4, h - 2), mark, 2, true)
		if has_focus() and look == "lead":
			draw_line(Vector2(10, 14), Vector2(10, h - 15), Color("#fae5a8"), 2.4, true)
		if is_pressed(): x += 1
		var baseline: = (h + ink_font.get_ascent(label_size) - ink_font.get_descent(label_size)) * 0.5
		if look == "sample": baseline += 9.0
		draw_string(ink_font, Vector2(x, baseline), text, label_align, label_width - x - 4, label_size, fg)

func surface(face: String, box: Rect2, parent: Control) -> Surface:
	var art: = Surface.new()
	art.face = face
	u._place(art, parent, box)
	return art

func label(parent: Control, box: Rect2, value: String, px: int, c: Color, heavy: = false, display: = false) -> Label:
	var l: Label = u._label(parent, box, value, px, c, heavy)
	if display: l.add_theme_font_override("font", u.display_font)
	return l

func button(parent: Control, box: Rect2, text_value: String, action: Callable, look: String, px: int, dark: = false, selected: = false) -> InkButton:
	var btn: = InkButton.new()
	btn.look = look
	btn.selected = selected
	btn.label_size = px
	btn.dark_text = dark
	btn.ink_font = u.display_font if look in ["lead", "mode", "tab"] else u.bold
	btn.text = text_value
	btn.accessibility_name = text_value
	btn.add_theme_font_override("font", btn.ink_font)
	btn.add_theme_font_size_override("font_size", px)
	u._place(btn, parent, box)
	btn.pressed.connect(action)
	return btn

func show_menu(settings: Dictionary = {}) -> void :
	u.config.merge(settings, true)
	u._clear("menu")
	var stage: Control = u.stage
	if u.close_portrait:
		_portrait_menu(stage)
		return
	surface("poster", Rect2(0, 0, 580, 720), stage)
	label(stage, Rect2(92, 26, 309, 38), "市政排水署 · 第七泵站", 18, BONE, true, true)
	var stamp: = label(stage, Rect2(469, 30, 42, 26), "夜勤", 14, Color("#dc8361"), true, true)
	stamp.rotation = -0.095
	var title: = TextureRect.new()
	title.name = "TitleWordmark"
	title.texture = preload("res://title_wordmark.svg")
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.accessibility_name = "又是类涂🤮"
	u._place(title, stage, Rect2(29, 98, 504, 147))
	var shooter: bool = u.mode == "shooter"
	var wet: = button(stage, Rect2(51, 269, 210, 53), "水枪生存", _pick_mode.bind("shooter"), "mode", 27, false, shooter)
	wet.name = "ShooterMode"
	var melee: = button(stage, Rect2(277, 269, 230, 53), "近战首领连战", _pick_mode.bind("boss_rush"), "mode", 25, false, not shooter)
	melee.name = "BossRushMode"
	var stub: = surface("ticket", Rect2(49, 347, 461, 135), stage)
	stub.rotation = -0.015
	u._print_art(stub, Rect2(7, 3, 184, 116), "gun" if shooter else "plungers", Color.WHITE)
	label(stub, Rect2(214, 15, 225, 42), "封闸十二分钟" if shooter else "四场首领决斗", 25, SOOT, true, true)
	label(stub, Rect2(215, 63, 220, 24), "水枪清淤，迎击污潮。" if shooter else "双搋上阵，逐个击破。", 16, DIM, true)
	label(stub, Rect2(215, 88, 224, 24), "守到闸门重开即可撤班。" if shooter else "红光弹刀，蓝光闪避。", 16, DIM)
	var start: = button(stage, Rect2(50, 508, 457, 64), "开始值守" if shooter else "挑战首领", func(): u.start_requested.emit(), "lead", 31)
	start.name = "StartRun"
	var setup: = button(stage, Rect2(51, 588, 168, 39), "值勤整备", func(): u._show_settings("menu"), "text", 19)
	setup.name = "Settings"
	var sep: = u._rect(stage, Rect2(247, 597, 1, 18), Color("#b4a07d88")) as ColorRect
	sep.rotation = 0.22
	var guide: = button(stage, Rect2(277, 588, 174, 39), "操作手册", func(): u._show_help("menu"), "text", 19)
	guide.name = "FieldManual"

	for i in 3:
		u._rect(stage, Rect2(53 + i * 8, 672, 4, 11), COPPER.darkened(0.08 * i))
	label(stage, Rect2(88, 659, 350, 38), "地下排水系统　清淤夜班", 14, DUST, true)
	var close: = button(stage, Rect2(1055, 645, 177, 43), "查看人物近照", u._toggle_portrait, "sign", 17)
	close.name = "InspectKeeper"
	_focus_loop([wet, melee, start, setup, guide, close])
	start.grab_focus()

func _pick_mode(chosen: String) -> void :
	u._pick_mode(chosen)
	var active: Control = u.stage.get_node_or_null("ShooterMode" if chosen == "shooter" else "BossRushMode")
	if active != null: active.grab_focus()

func _portrait_menu(stage: Control) -> void :
	var pg: = surface("ticket", Rect2(42, 48, 229, 63), stage)
	pg.rotation = -0.025
	label(pg, Rect2(11, 9, 80, 41), "夜勤", 19, OXIDE, true, true)
	label(pg, Rect2(105, 9, 111, 41), "值勤员近照", 16, SOOT, true)
	var back: = button(stage, Rect2(44, 631, 214, 54), "返回全身", u._toggle_portrait, "lead", 22)
	back.name = "ReturnFullBody"
	var left: = button(stage, Rect2(947, 642, 118, 42), "向左转", func(): u.portrait_turned.emit(-0.33), "sign", 17)
	var right: = button(stage, Rect2(1082, 642, 118, 42), "向右转", func(): u.portrait_turned.emit(0.33), "sign", 17)
	_focus_loop([back, left, right])
	back.grab_focus()

func _focus_loop(items: Array) -> void :
	for i in items.size():
		var ctrl: Control = items[i]
		ctrl.focus_next = ctrl.get_path_to(items[(i + 1) % items.size()])
		ctrl.focus_previous = ctrl.get_path_to(items[posmod(i - 1, items.size())])

func _book(title_value: String, section_title: String) -> Control:
	var page: = surface("book", Rect2(98, 43, 1082, 640), u.stage)
	label(page, Rect2(43, 23, 397, 70), title_value, 40, SOOT, true, true)
	label(page, Rect2(538, 30, 488, 59), section_title, 29, SOOT, true, true)
	return page

func _pick_guide(chosen: String) -> void :
	show_help(u.return_page, chosen)
	var active: Control = u.stage.find_child("ManualShooter" if chosen == "shooter" else "ManualMelee", true, false)
	if active != null: active.grab_focus()

func show_help(origin: String, manual_mode: String = "") -> void :
	u.return_page = origin
	u._clear("help", 0.73)
	var chosen: String = u.mode if manual_mode.is_empty() else manual_mode
	var shooter: = chosen == "shooter"
	var p: = _book("操作手册", "水枪操作" if shooter else "近战操作")
	var wet: = button(p, Rect2(43, 113, 161, 43), "水枪生存", _pick_guide.bind("shooter"), "tab", 20, true, shooter)
	wet.name = "ManualShooter"
	var melee: = button(p, Rect2(219, 113, 207, 43), "首领连战", _pick_guide.bind("boss_rush"), "tab", 20, true, not shooter)
	melee.name = "ManualMelee"
	u._print_art(p, Rect2(50, 173, 382, 181), "gun" if shooter else "plungers", Color.WHITE)
	_rule(p, 42, 365, 417)
	_help_entry(p, 43, 378, "WASD / 鼠标", "移动与环视", "移动方向跟随镜头。" + ("" if shooter else "按 V 切换第一人称。"), 417)
	if shooter:
		_help_entry(p, 43, 445, "F / 空格", "起跳与闪避", "跳过震波，或配合方向键闪开喷流。", 417)
	else:
		_help_entry(p, 43, 445, "F → 空中左键", "跳跃下砸", "腾空后挥下双搋，落地击打面前敌人。", 417)
	var rows: Array
	if shooter:
		rows = [
			["左键", "射水", "点按射一发，按住持续连发。"], 
			["右键", "开镜", "按住瞄准，松开回到腰射。"], 
			["R", "更换水匣", "打空会自动换匣，也可提前手动更换。"], 
			["Q", "水压突进", "向移动方向推进，无移动输入时向前冲。"], 
			["E", "凝流弹", "朝准星发射，束缚命中处附近的敌人。"], 
			["X", "超压光束", "满压后启动，持续喷射期间不耗弹。"]
		]
	else:
		rows = [
			["左键 / J", "四段轻击", "连按衔接四段，每段均可接重突刺。"], 
			["Shift + 左键 / K", "重突刺", "短按松开突刺，按住蓄力再松开。"], 
			["右键", "格挡与防御", "红光时点按弹刀，持续按住维持防御。"], 
			["空格", "闪避", "蓝光招式穿透防御，迎击点闪避。"], 
			["Q / E", "破流钻击 / 翻潮剪", "突进连刺或侧移回剪，各冷却十秒。"], 
			["R", "逆流断潮", "压力蓄满后施放近战终结技。"]
		]
	for i in rows.size():
		var item: Array = rows[i]
		_help_entry(p, 539, 112 + i * 71, item[0], item[1], item[2], 491)
	var tip: = label(p, Rect2(43, 528, 425, 58), "命中时准星亮青白，击破时变金。" if shooter else "攻击与防御消耗体力，弹刀与完美闪避可回体。", 15, OXIDE, true)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back: = button(p, Rect2(887, 550, 141, 46), "返回", u._return_from_sheet, "tab", 20, true, true)
	back.name = "ReturnFromManual"
	var notes: = button(p, Rect2(537, 550, 240, 46), "改装图谱" if shooter else "首领招式簿", u.notebook.open.bind("help", chosen), "tab", 20, true)
	_focus_loop([wet, melee, notes, back])
	(wet if shooter else melee).grab_focus()

func _rule(p: Control, x: float, y: float, w: float) -> void :
	u._rect(p, Rect2(x, y, w, 1), Color("#99896d89"))

func _help_entry(p: Control, x: int, y: int, keys: String, title_value: String, explanation: String, w: int) -> void :
	label(p, Rect2(x, y, 160, 27), keys, 16, OXIDE, true)
	label(p, Rect2(x + 166, y, w - 165, 27), title_value, 19, SOOT, true, true)
	label(p, Rect2(x, y + 28, w, 27), explanation, 16, DIM)
	_rule(p, x, y + 61, w)

func _restore(name: String) -> void :
	var control: Control = u.stage.find_child(name, true, false)
	if control != null: control.grab_focus()

func _change_pref(key: String, value, source: String) -> void :
	u.config[key] = value
	u.settings_changed.emit(u.config.duplicate(true))
	show_settings(u.return_page, source)

func _slider(p: Control, y: int, title_value: String, key: String, lo: float, hi: float, step_value: float) -> HSlider:
	label(p, Rect2(539, y, 252, 34), title_value, 21, SOOT, true, true)
	var val: = label(p, Rect2(945, y, 81, 34), "", 18, OXIDE, true)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.text = "%d%%" % roundi(float(u.config[key]) * 100.0)
	for i in 17:
		var tall: = 7.0 if i % 4 == 0 else 3.0
		u._rect(p, Rect2(541 + i * 30, y + 52, 1, tall), Color("#85755597"))
	var s: = HSlider.new()
	s.name = "Sensitivity" if key == "sensitivity" else "Volume"
	s.accessibility_name = title_value
	s.focus_mode = Control.FOCUS_ALL
	s.min_value = lo
	s.max_value = hi
	s.step = step_value
	s.value = float(u.config[key])
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var groove: = StyleBoxFlat.new()
	groove.bg_color = Color("#a99a79")
	groove.content_margin_top = 2
	groove.content_margin_bottom = 2
	var filled: = groove.duplicate() as StyleBoxFlat
	filled.bg_color = OXIDE
	s.add_theme_stylebox_override("slider", groove)
	s.add_theme_stylebox_override("grabber_area", filled)
	s.add_theme_stylebox_override("grabber_area_highlight", filled)
	var knob: = GradientTexture2D.new()
	knob.gradient = Gradient.new()
	knob.gradient.colors = PackedColorArray([Color("#f0d69c"), Color("#bb8b58"), Color("#594b32")])
	knob.width = 13
	knob.height = 15
	knob.fill_from = Vector2(0.3, 0.0)
	knob.fill_to = Vector2(0.8, 1.0)
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", knob)
	u._place(s, p, Rect2(541, y + 37, 482, 25))
	s.value_changed.connect( func(v: float):
		u.config[key] = v
		val.text = "%d%%" % roundi(v * 100.0)
		u.settings_changed.emit(u.config.duplicate(true)))
	return s

func show_settings(origin: String, focus_target: String = "") -> void :
	u.return_page = origin
	u._clear("settings", 0.73)
	var p: = _book("值勤整备", "操作校准")
	label(p, Rect2(44, 116, 401, 40), "装备配色", 23, SOOT, true, true)
	u._print_art(p, Rect2(49, 164, 384, 196), "gun" if u.mode == "shooter" else "plungers", Color.WHITE)
	_rule(p, 43, 380, 411)
	var controls: Array = []
	var names: = ["薄荷青", "警示黄", "莓果粉"]
	var colors: Array = u.PALETTE
	for i in 3:
		var control_name: = "Swatch%d" % i
		var sw: = button(p, Rect2(46 + i * 139, 410, 126, 43), names[i], _change_pref.bind("accent", i, control_name), "sample", 16, true, int(u.config.accent) == i)
		sw.name = control_name
		sw.swatch = colors[i]
		controls.append(sw)
	var vals: = [["近战视角", "first_person", "第一人称", "第三人称越肩"], ["镜头震动", "shake", "开启", "关闭"], ["近战自动轻击", "auto", "开启", "关闭"]]
	for i in vals.size():
		var entry: Array = vals[i]
		var y: = 119 + 75 * i
		label(p, Rect2(539, y, 228, 54), entry[0], 21, SOOT, true, true)
		var on: = bool(u.config[entry[1]])
		var name_id: = "Option" + str(entry[1])
		var toggle: = button(p, Rect2(839, y + 4, 182, 44), entry[2] if on else entry[3], _change_pref.bind(entry[1], not on, name_id), "switch", 18, true, on)
		toggle.name = name_id
		controls.append(toggle)
		_rule(p, 539, y + 62, 486)
	var sense: = _slider(p, 357, "鼠标灵敏度", "sensitivity", 0.45, 2.0, 0.05)
	var volume: = _slider(p, 447, "主音量", "volume", 0.0, 1.0, 0.01)
	controls.append(sense)
	controls.append(volume)
	var back: = button(p, Rect2(880, 551, 143, 44), "整备完成", u._return_from_sheet, "tab", 19, true, true)
	back.name = "ReturnFromSettings"
	controls.append(back)
	_focus_loop(controls)
	if focus_target.is_empty():
		controls[clampi(int(u.config.accent), 0, 2)].grab_focus()
	else:
		_restore(focus_target)
