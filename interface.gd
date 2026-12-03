extends CanvasLayer

signal portrait_toggled(close: bool)
signal portrait_turned(amount: float)
signal mode_changed(mode: String)
signal start_requested
signal resume_requested
signal restart_requested
signal menu_requested
signal pause_requested
signal upgrade_chosen(id: String)
signal settings_changed(settings: Dictionary)

const INK: = Color("#0c2427")
const PLATE: = Color("#102d30")
const DEEP: = Color("#081c1f")
const LINE: = Color("#365355")
const PAPER: = Color("#edf3e7")
const MUTED: = Color("#a1b6b0")
const GOLD: = Color("#fac568")
const RED: = Color("#fc896d")
const PALETTE: = [Color("#75e4ca"), Color("#ffcb72"), Color("#f1a7cd")]
const DESIGN: = Vector2(1280, 720)
const SKILL_KEYS: = ["Q", "E", "R"]
const SKILL_NAMES: = ["破流钻击", "翻潮剪", "逆流断潮"]
const Motion = preload("res://melee_motion.gd")

var config: = {"accent": 0, "shake": true, "auto": false, "volume": 0.75, "first_person": false, "sensitivity": 1.0}
var mode: = "shooter"
var page: = ""
var return_page: = ""
var close_portrait: = false
var latest: = {}
var upgrade_keys: Array[String] = []
var cinema: Control
var cinema_grade: = ShaderMaterial.new()
var cinema_plate: ColorRect
var cinema_top: ColorRect
var cinema_bottom: ColorRect
var stage: Control
var backdrop: ColorRect
var regular: SystemFont
var bold: SystemFont
var mono: SystemFont
var widgets: = {}
var toast_text: Label
var toast_time: = 0.0
var damage_fade: Tween

class Sight extends Control:
	var on_target: = false
	var blue: = false
	var scoped: = false
	var hit_pulse: = 0.0
	var kill_pulse: = 0.0
	var tell: = -1.0
	var charge: = -1.0
	var guard_bearing: = Vector2.ZERO
	var danger: = Vector2.ZERO

	func _draw() -> void :
		var center: = size * 0.5
		var ink: = Color("#102124ce")
		var line: = Color("#ffcc76") if on_target else Color("#ebf7f1e8")
		var warning_color: = Color("#56ccff") if blue else Color("#ff514d")
		if scoped:
			for i in 4:
				draw_arc(center, 17.0, PI * 0.5 * i + 0.2, PI * 0.5 * i + 1.36, 12, Color("#80dacbad"), 1.4, true)
		if hit_pulse > 0.0 or kill_pulse > 0.0:
			var pulse: = maxf(hit_pulse, kill_pulse)
			var fade: = smoothstep(0.0, 0.45, pulse)
			var tint: = Color("#ffd070") if kill_pulse > 0.0 else Color("#d5fff5")
			tint.a = fade
			var inner: = 6.0 + 3.0 * pulse * pulse
			var outer: = inner + (10.0 if kill_pulse > 0.0 else 6.0)
			for i in 4:
				var d: = Vector2.ONE.normalized().rotated(PI * 0.5 * i)
				draw_line(center + d * inner, center + d * outer, Color(0.03, 0.09, 0.1, 0.8 * fade), 4.2, true)
				draw_line(center + d * inner, center + d * outer, tint, 2.1, true)
				if kill_pulse > 0.0:
					draw_circle(center + d * (outer + 3.0), 1.3, tint)
		draw_circle(center, 2.2, ink)
		draw_circle(center, 1.05, line)
		for axis in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(center + axis * 5.5, center + axis * 10.0, ink, 3.0, true)
			draw_line(center + axis * 5.5, center + axis * 10.0, line, 1.3, true)
		if charge >= 0.0:
			var a: = - PI / 2.0
			draw_arc(center, 18.0, 0.0, TAU, 44, Color("#152020b0"), 3.5, true)
			if charge > 0.005:
				draw_arc(center, 18.0, a, a + TAU * charge, 44, Color("#ffcc76") if charge >= 0.99 else Color("#97e6d3"), 2.6, true)
		if tell >= 0.0:
			var span: = 21.0 + tell * 19.0
			for side in [-1.0, 1.0]:
				var point: = center + Vector2(float(side) * span, 0)
				var outer: = Vector2(float(side) * 6.0, 0)
				draw_polyline(PackedVector2Array([point + outer + Vector2.UP * 8, point, point + outer + Vector2.DOWN * 8]), warning_color, 3.0, true)
		if tell >= 0.0 and guard_bearing.y > -0.72:
			var tip: = center + guard_bearing * 61.0
			var back: = tip - guard_bearing * 9.0
			var side: = guard_bearing.orthogonal() * 5.0
			draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), warning_color)
		elif danger.length_squared() > 0.01:
			var tip: = center + danger * 66.0
			var back: = tip - danger * 7.5
			var lateral: = Vector2( - danger.y, danger.x) * 6.0
			draw_colored_polygon(PackedVector2Array([tip, back + lateral, back - lateral]), Color("#ffae54ed"))

class Insignia extends Control:
	var tint: Color
	func _draw() -> void :
		var s: = size.x / 48.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		draw_rect(Rect2(0, 0, 48, 48), tint)
		var ink: = Color("#10282a")
		draw_line(Vector2(12, 34), Vector2(34, 12), ink, 3.6, true)
		draw_line(Vector2(35, 34), Vector2(14, 13), ink, 3.6, true)
		draw_colored_polygon(PackedVector2Array([Vector2(13, 8), Vector2(8, 13), Vector2(12, 18), Vector2(19, 11)]), ink)
		draw_colored_polygon(PackedVector2Array([Vector2(35, 8), Vector2(40, 13), Vector2(36, 18), Vector2(29, 11)]), ink)

func _ready() -> void :
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	regular = _font(false)
	bold = _font(true)
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "DejaVu Sans Mono", "Microsoft YaHei UI", "Noto Sans CJK SC"])
	mono.font_weight = 650
	backdrop = ColorRect.new()
	backdrop.color = Color.TRANSPARENT
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = DESIGN
	add_child(stage)
	_build_burst_frame()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _font(heavy: bool) -> SystemFont:
	var f: = SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC", "WenQuanYi Zen Hei", "Droid Sans Fallback", "Arial Unicode MS", "sans-serif"])
	f.font_weight = 750 if heavy else 450
	return f

func _fit() -> void :
	var area: = get_viewport().get_visible_rect().size
	var factor: = minf(area.x / DESIGN.x, area.y / DESIGN.y)
	stage.scale = Vector2.ONE * factor
	stage.position = (area - DESIGN * factor) * 0.5
	cinema.scale = stage.scale
	cinema.position = stage.position
	cinema_plate.position = - cinema.position / factor
	cinema_plate.size = area / factor
	for band in [cinema_top, cinema_bottom]:
		band.position.x = cinema_plate.position.x
		band.size.x = cinema_plate.size.x

func _tone() -> Color:
	return PALETTE[clampi(int(config.get("accent", 0)), 0, 2)]

func _clear(next: String, darkness: = 0.0) -> void :
	if not is_node_ready() and not is_instance_valid(stage):
		return
	for n in stage.get_children():
		stage.remove_child(n)
		n.queue_free()
	stage.visible = true
	cinema.visible = false
	page = next
	widgets.clear()
	toast_text = null
	toast_time = 0
	backdrop.color = Color(0.016, 0.067, 0.077, darkness)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE if next == "hud" else Control.MOUSE_FILTER_STOP

func _place(node: Control, parent: Control, box: Rect2) -> void :
	parent.add_child(node)
	node.position = box.position
	node.size = box.size

func _box(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(x, y, w, h)

func _style(fill: Color, edge: = Color.TRANSPARENT, radius: = 3, border: = 1) -> StyleBoxFlat:
	var st: = StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(border)
	st.set_corner_radius_all(radius)
	st.content_margin_left = 0
	st.content_margin_right = 0
	st.content_margin_top = 0
	st.content_margin_bottom = 0
	return st

func _panel(parent: Control, b: Rect2, fill: Color, edge: = Color.TRANSPARENT, radius: = 3) -> Panel:
	var p: = Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(fill, edge, radius))
	_place(p, parent, b)
	return p

func _rect(parent: Control, b: Rect2, c: Color) -> ColorRect:
	var r: = ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = c
	_place(r, parent, b)
	return r

func _label(parent: Control, b: Rect2, value: String, px: int, c: = PAPER, strong: = false, align: = HORIZONTAL_ALIGNMENT_LEFT, technical: = false) -> Label:
	var l: = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = value
	l.add_theme_font_override("font", mono if technical else (bold if strong else regular))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(l, parent, b)
	return l

func _paragraph(parent: Control, b: Rect2, value: String, px: int, c: = MUTED) -> Label:
	var l: = _label(parent, b, value, px, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return l

func _button(parent: Control, b: Rect2, value: String, action: Callable, primary: = false, px: = 18) -> Button:
	var btn: = Button.new()
	btn.text = value
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", bold)
	btn.add_theme_font_size_override("font_size", px)
	var fg: = INK if primary else PAPER
	var bg: = GOLD if primary else Color("#183639")
	var hover: = Color("#ffda8c") if primary else Color("#315253")
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_stylebox_override("normal", _style(bg, GOLD if primary else LINE))
	btn.add_theme_stylebox_override("hover", _style(hover, _tone()))
	btn.add_theme_stylebox_override("pressed", _style(bg.darkened(0.15), _tone()))
	btn.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, _tone(), 3, 2))
	_place(btn, parent, b)
	btn.pressed.connect(action)
	return btn

func _logo(parent: Control, x: float, y: float, size_px: float) -> void :
	var icon: = Insignia.new()
	icon.tint = GOLD
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(icon, parent, _box(x, y, size_px, size_px))

func _brand(parent: Control, x: float, y: float) -> void :
	_logo(parent, x, y, 39)
	_label(parent, _box(x + 50, y - 2, 220, 23), "市政排水署", 18, PAPER, true)
	_label(parent, _box(x + 51, y + 23, 260, 15), "MUNICIPAL DRAINAGE AUTHORITY", 11, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true)

func _meter(parent: Control, b: Rect2, c: Color) -> ColorRect:
	var track: = _rect(parent, b, Color("#385053"))
	var fill: = _rect(track, _box(0, 0, b.size.x, b.size.y), c)
	fill.set_meta("width", b.size.x)
	return fill

func _ratio(bar: ColorRect, val: float, maximum: float) -> void :
	bar.size.x = float(bar.get_meta("width")) * clampf(val / maxf(1.0, maximum), 0, 1)

func _time(value: float) -> String:
	var t: = maxi(0, ceili(value))
	return "%02d:%02d" % [floori(t / 60.0), t % 60]

func _vignette() -> void :
	var g: = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.32, 0.52, 0.72, 1.0])
	g.colors = PackedColorArray([Color("#081d20fb"), Color("#0a2023f7"), Color("#0b2023b5"), Color("#0b20232d"), Color("#0b202300")])
	var t: = GradientTexture2D.new()
	t.gradient = g
	t.width = 512
	t.height = 8
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(1, 0)
	var vignette: = TextureRect.new()
	vignette.texture = t
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(vignette, stage, _box(0, 0, 1280, 720))

func show_menu(settings: Dictionary = {}) -> void :
	config.merge(settings, true)
	_clear("menu")
	_vignette()
	_brand(stage, 54, 39)
	_rect(stage, _box(55, 126, 35, 3), GOLD)
	_label(stage, _box(103, 115, 305, 24), "PUMP STATION    /    07", 15, _tone(), false, HORIZONTAL_ALIGNMENT_LEFT, true)
	var title: = TextureRect.new()
	title.name = "TitleWordmark"
	title.texture = preload("res://title_wordmark.svg")
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.accessibility_name = "又是类涂🤮"
	_place(title, stage, _box(44, 146, 566, 165))
	_label(stage, _box(56, 313, 500, 35), "07 号泵站的最后一班夜勤。", 21, PAPER, true)
	_mode_tabs(stage, 56, 365, 414, mode, _pick_mode)
	var blurb: = "连发滋水枪迎击污潮，守到十二分钟后开闸泄洪。" if mode == "shooter" else "双搋迎战四位首领。读红蓝光，调配体力，逐个击破。"
	_label(stage, _box(57, 417, 545, 32), blurb, 16, MUTED)
	_button(stage, _box(56, 472, 414, 57), "开始射击值守    →" if mode == "shooter" else "挑战首领    →", func(): start_requested.emit(), true, 21)
	_button(stage, _box(56, 543, 200, 44), "个性化整备", func(): _show_settings("menu"))
	_button(stage, _box(270, 543, 200, 44), "操作手册", func(): _show_help("menu"))
	_label(stage, _box(57, 660, 405, 28), "地下排水系统    /    应急清淤班", 14, MUTED)
	if close_portrait:
		_button(stage, _box(859, 629, 78, 50), "左转", func(): portrait_turned.emit(-0.33), false, 15)
		_button(stage, _box(947, 629, 78, 50), "右转", func(): portrait_turned.emit(0.33), false, 15)
	_button(stage, _box(1034, 629, 190, 50), "返回全身" if close_portrait else "查看人物近照", _toggle_portrait, false, 17)

func _mode_tabs(parent: Control, x: float, y: float, width: float, selected: String, action: Callable) -> void :
	var half: = (width - 8.0) / 2.0
	var ids: = ["shooter", "boss_rush"]
	var labels: = ["水枪生存", "近战 Boss Rush"]
	for i in ids.size():
		var btn: = _button(parent, _box(x + i * (half + 8.0), y, half, 44), labels[i], action.bind(ids[i]), false, 17)
		btn.name = "ShooterMode" if i == 0 else "BossRushMode"
		if ids[i] == selected:
			btn.add_theme_stylebox_override("normal", _style(Color("#24403c"), _tone(), 3, 2))
			btn.add_theme_color_override("font_color", _tone())

func _pick_mode(chosen: String) -> void :
	mode = chosen
	mode_changed.emit(chosen)
	show_menu()

func _toggle_portrait() -> void :
	close_portrait = not close_portrait
	portrait_toggled.emit(close_portrait)
	show_menu()


func _modal_header(x: float, y: float, w: float, h: float, title: String, eyebrow: String) -> Panel:
	var p: = _panel(stage, _box(x, y, w, h), Color("#112d30"), Color("#486568"), 5)
	_rect(p, _box(0, 0, w, 4), GOLD)
	_label(p, _box(30, 20, w - 60, 22), eyebrow, 13, _tone(), false, HORIZONTAL_ALIGNMENT_LEFT, true)
	_label(p, _box(29, 49, w - 58, 54), title, 36, PAPER, true)
	_rect(p, _box(30, 118, w - 60, 1), LINE)
	return p

func _return_from_sheet() -> void :
	if return_page == "pause":
		show_pause()
	else:
		show_menu()

func _show_help(origin: String, manual_mode: String = "") -> void :
	return_page = origin
	var chosen: = mode if manual_mode.is_empty() else manual_mode
	_clear("help", 0.75)
	var p: = _modal_header(271, 32, 738, 656, "操作手册", "FIELD MANUAL   /   07")
	_mode_tabs(p, 28, 133, 682, chosen, func(value): _show_help(origin, value))
	var rows: Array
	var foot: String
	if chosen == "shooter":
		rows = [
			["WASD / 鼠标", "移动 / 环视", "越肩移动，准星指向水束落点"], 
			["左键", "射水", "点按射一发，按住持续连发"], 
			["右键", "开镜瞄准", "按住收紧越肩视角，松开回到腰射"], 
			["R", "换水匣", "弹匣打空自动换匣，也可提前手动更换"], 
			["F / 空格", "跳跃 / 闪避", "按移动方向闪身，无方向时向后闪避"], 
			["Q", "水压突进", "向移动方向推进，快速拉开或追击"], 
			["E", "凝流弹", "朝准星发射控制弹，定住命中区域的敌人"], 
			["X", "超压光束", "压力满后启动，持续喷射可转向的粗光束"]
		]
		foot = "侧移躲开喷流，起跳越过震波。青白准星确认命中，金色标记表示击破。"
	else:
		rows = [
			["WASD / 鼠标 / V", "移动 / 镜头", "V 切换越肩与第一人称"], 
			["左键 / J", "四段轻击", "连续出招，每段可衔接重突刺"], 
			["Shift + 左键 / K", "重突刺", "短按松开突刺，按住蓄力再松开"], 
			["F → 空中左键", "跳跃下砸", "F 起跳，再按左键出空中双搋砸击"], 
			["右键", "格挡 / 防御", "迎红光点按完美弹刀；继续按住维持防御"], 
			["空格", "闪避", "蓝光招式穿透防御，迎着命中时机闪避"], 
			["Q / E", "破流钻击 / 翻潮剪", "突进连刺或侧移回剪，分别冷却十秒"], 
			["R", "逆流断潮", "压力满时施放近战终结技"]
		]
		foot = "攻击、闪避和防御受体力限制。留出余力应对首领下一击。"
	for i in rows.size():
		var y: = 193 + i * 42
		var row: Array = rows[i]
		_panel(p, _box(28, y, 149, 32), DEEP, LINE)
		_label(p, _box(29, y, 147, 32), row[0], 14, GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
		_label(p, _box(189, y, 154, 32), row[1], 15, PAPER, true)
		_label(p, _box(344, y, 368, 32), row[2], 14, MUTED)
	_label(p, _box(30, 542, 676, 31), foot, 15, _tone())
	_button(p, _box(538, 592, 170, 40), "返回", _return_from_sheet)

func _show_settings(origin: String) -> void :
	return_page = origin
	_clear("settings", 0.72)
	var p: = _modal_header(330, 29, 620, 663, "个性化整备", "OPERATOR SETTINGS   /   07")
	_label(p, _box(30, 132, 250, 28), "作业配色", 19, PAPER, true)
	var names: = ["薄荷青", "警示黄", "莓果粉"]
	for i in 3:
		var btn: = _button(p, _box(30 + i * 188, 166, 178, 39), names[i], _set_accent.bind(i))
		if int(config.accent) == i:
			btn.add_theme_color_override("font_color", PALETTE[i])
			btn.add_theme_stylebox_override("normal", _style(INK, PALETTE[i], 3, 2))
	_rect(p, _box(30, 222, 560, 1), LINE)
	_label(p, _box(30, 238, 260, 39), "近战视角  ·  V", 18, PAPER, true)
	_button(p, _box(385, 240, 205, 37), "第一人称" if config.first_person else "第三人称越肩", _toggle_setting.bind("first_person"), false, 16)
	_setting_slider(p, 290, "鼠标灵敏度", "sensitivity", 0.45, 2.0, 0.05)
	_label(p, _box(30, 341, 200, 40), "镜头震动", 18, PAPER, true)
	_button(p, _box(446, 342, 144, 37), "开启" if config.shake else "关闭", _toggle_setting.bind("shake"), false, 16)
	_label(p, _box(30, 391, 200, 40), "近战自动轻击", 18, PAPER, true)
	_button(p, _box(446, 392, 144, 37), "开启" if config.auto else "关闭", _toggle_setting.bind("auto"), false, 16)
	_setting_slider(p, 445, "主音量", "volume", 0.0, 1.0, 0.01)
	_rect(p, _box(30, 531, 560, 1), LINE)
	_button(p, _box(419, 568, 171, 49), "完成", _return_from_sheet, true)

func _setting_slider(p: Control, y: int, title: String, key: String, low: float, high: float, step_size: float) -> void :
	_label(p, _box(30, y, 155, 38), title, 18, PAPER, true)
	var value_text: = _label(p, _box(514, y, 76, 38), "%d%%" % roundi(float(config[key]) * 100.0), 17, _tone(), true, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var slider: = HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step_size
	slider.value = float(config[key])
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place(slider, p, _box(190, y + 9, 312, 22))
	slider.value_changed.connect( func(v: float):
		config[key] = v
		value_text.text = "%d%%" % roundi(v * 100)
		settings_changed.emit(config.duplicate(true)))

func _set_accent(index: int) -> void :
	config.accent = index
	settings_changed.emit(config.duplicate(true))
	_show_settings(return_page)

func _toggle_setting(key: String) -> void :
	config[key] = not bool(config[key])
	settings_changed.emit(config.duplicate(true))
	_show_settings(return_page)

func show_hud() -> void :
	_clear("hud")
	var damage_edge: = ColorRect.new()
	damage_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge_material: = ShaderMaterial.new()
	edge_material.shader = preload("res://damage_edge.gdshader")
	damage_edge.material = edge_material
	damage_edge.modulate.a = 0.0
	_place(damage_edge, stage, _box(0, 0, 1280, 720))
	widgets.damage_edge = damage_edge
	var sight: = Sight.new()
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(sight, stage, _box(550, 270, 180, 180))
	widgets.sight = sight
	widgets.target_name = _label(stage, _box(530, 378, 220, 23), "", 13, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	widgets.target_name.add_theme_constant_override("outline_size", 4)
	widgets.target_name.add_theme_color_override("font_outline_color", DEEP)
	var rush: = mode == "boss_rush"
	var left_height: = 118 if rush else 89
	var left: = _panel(stage, _box(24, 22, 265, left_height), Color("#0b2527ed"), LINE)
	_rect(left, _box(0, 0, 4, left_height), _tone())
	_label(left, _box(16, 9, 104, 25), "值勤员生命", 15, PAPER, true)
	widgets.hp = _label(left, _box(110, 7, 138, 26), "100 / 100", 17, PAPER, true, HORIZONTAL_ALIGNMENT_RIGHT, true)
	widgets.health_fill = _meter(left, _box(16, 42, 232, 9), RED)
	widgets.level = _label(left, _box(16, 59, 231, 21), "LV.01    清淤班", 13, _tone(), false, HORIZONTAL_ALIGNMENT_LEFT, true)
	if rush:
		widgets.stamina_label = _label(left, _box(16, 53, 231, 23), "体力    100 / 100", 13, Color("#eacf89"), true)
		widgets.stamina_fill = _meter(left, _box(16, 81, 232, 6), Color("#dfc177"))
		widgets.level.position.y = 94
	var middle: = _panel(stage, _box(531, 19, 218, 82), Color("#0b2527ed"), LINE)
	_rect(middle, _box(74, 0, 70, 2), GOLD)
	widgets.clock = _label(middle, _box(8, 3, 202, 46), "12:00", 34, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	widgets.wave = _label(middle, _box(3, 49, 212, 24), "泵站值守", 14, _tone(), true, HORIZONTAL_ALIGNMENT_CENTER)
	var top_right: = _panel(stage, _box(1041, 22, 164, 57), Color("#0b2527ed"), LINE)
	_label(top_right, _box(13, 8, 66, 40), "已击破" if rush else "已清除", 15, MUTED)
	widgets.kills = _label(top_right, _box(76, 8, 75, 40), "0", 23, PAPER, true, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var pause_hint: = _panel(stage, _box(1212, 22, 46, 57), Color("#0b2527ed"), LINE)
	_label(pause_hint, _box(0, 4, 46, 22), "ESC", 14, GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	_label(pause_hint, _box(0, 28, 46, 19), "暂停", 12, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_label(stage, _box(1041, 82, 216, 22), "V   /   切换视角" if rush else "右键   /   开镜", 13, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var combo: = _panel(stage, _box(24, 605, 264, 66), Color("#0b2527ed"), LINE)
	if rush:
		widgets.combo_header = _label(combo, _box(13, 4, 85, 27), "轻击连段", 14, MUTED)
		widgets.combo_text = _label(combo, _box(98, 4, 150, 27), "", 14, PAPER, true, HORIZONTAL_ALIGNMENT_RIGHT)
		var segments: Array[ColorRect] = []
		for i in 4:
			segments.append(_rect(combo, _box(14 + i * 60, 40, 54, 8), LINE))
		widgets.segments = segments
	else:
		widgets.ammo = _label(combo, _box(14, 2, 105, 43), "24", 31, PAPER, true, HORIZONTAL_ALIGNMENT_LEFT, true)
		widgets.gun_state = _label(combo, _box(111, 4, 138, 39), "连发滋水枪", 16, _tone(), true, HORIZONTAL_ALIGNMENT_RIGHT)
		widgets.ammo_fill = _meter(combo, _box(14, 50, 236, 5), _tone())
	var guard_chip: = _panel(stage, _box(302, 622, 151, 49), Color("#0b2527ed"), LINE)
	if rush:
		_label(guard_chip, _box(12, 7, 83, 30), "右键  防御", 15, PAPER, true)
		widgets.guard_status = _label(guard_chip, _box(84, 7, 56, 30), "就绪", 13, _tone(), false, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_label(guard_chip, _box(12, 7, 126, 30), "R   更换水匣", 15, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	var evade_chip: = _panel(stage, _box(464, 622, 153, 49), Color("#0b2527ed"), LINE)
	_label(evade_chip, _box(12, 7, 85, 30), "空格  闪避", 15, PAPER, true)
	widgets.evade_status = _label(evade_chip, _box(89, 7, 51, 30), "就绪", 13, _tone(), false, HORIZONTAL_ALIGNMENT_RIGHT)
	var alert: = _panel(stage, _box(526, 427, 228, 32), Color("#321c22ed"), Color("#ff6866"))
	widgets.guard_alert = alert
	widgets.guard_move = _label(alert, _box(4, 1, 220, 28), "", 15, Color("#ffd2bd"), true, HORIZONTAL_ALIGNMENT_CENTER)
	alert.visible = false
	var charges: Array[Label] = []
	var skill_bars: Array[ColorRect] = []
	for i in 3:
		var skill: = _panel(stage, _box(744 + i * 173, 599, 166, 72), Color("#0b2527ed"), LINE)
		var key_chip: = _panel(skill, _box(11, 12, 26, 24), GOLD if i == 2 else _tone())
		_label(key_chip, _box(0, -1, 26, 24), ("X" if i == 2 and not rush else SKILL_KEYS[i]), 16, INK, true, HORIZONTAL_ALIGNMENT_CENTER, true)
		_label(skill, _box(45, 8, 116, 28), (SKILL_NAMES[i] if rush else ["水压突进", "凝流弹", "超压光束"][i]), 16, PAPER, true)
		charges.append(_label(skill, _box(12, 38, 143, 22), "", 13, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT))
		skill_bars.append(_meter(skill, _box(10, 63, 146, 3), GOLD if i == 2 else _tone()))
	widgets.charges = charges
	widgets.skill_bars = skill_bars
	var xp_back: = _panel(stage, _box(24, 680, 1234, 24), Color("#0b2527ed"))
	_label(xp_back, _box(10, 1, 47, 22), "首领" if rush else "EXP", 12, _tone(), false, HORIZONTAL_ALIGNMENT_LEFT, true)
	widgets.exp_fill = _meter(xp_back, _box(52, 10, 1078, 4), _tone())
	widgets.xp = _label(xp_back, _box(1133, 0, 91, 24), "0 / 0", 13, PAPER, false, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var boss: = _panel(stage, _box(472, 114, 336, 45), Color("#211e21ee"), Color("#75483e"))
	widgets.boss = boss
	widgets.boss_title = _label(boss, _box(12, 2, 312, 24), "高危污染源", 15, RED, true, HORIZONTAL_ALIGNMENT_CENTER)
	widgets.boss_fill = _meter(boss, _box(14, 32, 308, 5), RED)
	boss.visible = false
	toast_text = _label(stage, _box(330, 519, 620, 42), "", 23, GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	toast_text.add_theme_constant_override("outline_size", 5)
	toast_text.add_theme_color_override("font_outline_color", DEEP)
	if not latest.is_empty():
		update_hud(latest)

func _build_burst_frame() -> void :
	cinema = Control.new()
	cinema.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cinema.size = DESIGN
	add_child(cinema)
	cinema_plate = _rect(cinema, _box(0, 0, 1280, 720), Color.WHITE)
	cinema_grade.shader = preload("res://burst_grade.gdshader")
	cinema_plate.material = cinema_grade
	cinema_top = _rect(cinema, _box(0, 0, 1280, 40), Color("#071318"))
	cinema_bottom = _rect(cinema, _box(0, 672, 1280, 48), Color("#071318"))
	_rect(cinema_bottom, _box(48, 12, 3, 23), GOLD)
	_label(cinema_bottom, _box(62, 6, 220, 32), "逆流断潮", 21, PAPER, true)
	cinema.visible = false

func set_burst_progress(p: float) -> void :
	if page != "hud":
		return
	var active: = p >= 0.0
	stage.visible = not active
	cinema.visible = active
	if active:
		cinema_grade.set_shader_parameter("phase", p)
		var amount: = (1.0 - smoothstep(0.88, 0.995, p)) * (0.6 + 0.4 * smoothstep(0.0, 0.05, p))
		cinema_top.position.y = cinema_plate.position.y - 40.0 * (1.0 - amount)
		cinema_bottom.position.y = cinema_plate.position.y + cinema_plate.size.y - 48.0 * amount

func set_guard_state(threat: Dictionary, bearing: = Vector2.ZERO) -> void :
	if page != "hud" or not widgets.has("guard_status"):
		return
	var cue: Panel = widgets.guard_alert
	var colored: = str(threat.get("cue", ""))
	var blue: = colored == "blue"
	var visible_tell: = not colored.is_empty()
	cue.visible = visible_tell
	var sight: Sight = widgets.sight
	sight.tell = -1.0
	sight.guard_bearing = bearing
	sight.blue = blue
	if visible_tell:
		var color: = Color("#6ecbff") if blue else Color("#ff7870")
		var move: = str(threat.get("name", ""))
		widgets.guard_move.text = ("空格闪避   ·   " if blue else "右键弹刀   ·   ") + move
		widgets.guard_move.modulate = color
		if cue.get_meta("cue_color", "") != ("blue" if blue else "red"):
			cue.set_meta("cue_color", "blue" if blue else "red")
			cue.add_theme_stylebox_override("panel", _style(Color("#112c3b") if blue else Color("#341e21"), color))
		sight.tell = clampf(float(threat.get("remaining", 0.1)) / maxf(0.001, float(threat.get("window", 0.3))), 0.0, 1.0)
	sight.queue_redraw()

func show_damage() -> void :
	if page != "hud" or not widgets.has("damage_edge"):
		return
	var edge: ColorRect = widgets.damage_edge
	if damage_fade and damage_fade.is_valid():
		damage_fade.kill()
	edge.modulate.a = 1.0
	damage_fade = edge.create_tween()
	damage_fade.tween_property(edge, "modulate:a", 0.0, 0.36)

func set_water_impact(hit: float, killed: float) -> void :
	if page != "hud" or not widgets.has("sight"):
		return
	var sight: Sight = widgets.sight
	var hit_pulse: = clampf(hit / 0.16, 0.0, 1.0)
	var kill_pulse: = clampf(killed / 0.24, 0.0, 1.0)
	if sight.hit_pulse != hit_pulse or sight.kill_pulse != kill_pulse:
		sight.hit_pulse = hit_pulse
		sight.kill_pulse = kill_pulse
		sight.queue_redraw()

func set_aim_state(hot: bool, danger: Vector2, target_name: = "") -> void :
	if page != "hud" or not widgets.has("sight"):
		return
	var sight: Sight = widgets.sight
	widgets.target_name.text = target_name
	if sight.on_target != hot or not sight.danger.is_equal_approx(danger):
		sight.on_target = hot
		sight.danger = danger
		sight.queue_redraw()

func update_hud(s: Dictionary) -> void :
	latest = s.duplicate()
	if page != "hud" or not widgets.has("hp"):
		return
	var health: = float(s.get("hp", 100))
	var maximum: = float(s.get("max_hp", 100))
	widgets.hp.text = "%d / %d" % [ceili(health), ceili(maximum)]
	_ratio(widgets.health_fill, health, maximum)
	widgets.health_fill.color = RED if health / maxf(maximum, 1.0) < 0.35 else _tone()
	widgets.level.text = ("首领连战    /    双搋" if mode == "boss_rush" else "LV.%02d    水枪值守" % int(s.get("level", 1)))
	widgets.clock.text = _time(float(s.get("duration", 720.0)) - float(s.get("time", 0)))
	widgets.wave.text = str(s.get("wave", "泵站值守"))
	widgets.kills.text = str(s.get("kills", 0))
	if mode == "boss_rush":
		widgets.clock.text = "%02d  /  %02d" % [int(s.get("boss_index", 1)), int(s.get("boss_total", 4))]
		var rest: = float(s.get("boss_rest", 0.0))
		var move: = str(s.get("boss_move", ""))
		widgets.wave.text = ("下场决斗  %.1f 秒" % rest) if rest > 0.0 else (move if not move.is_empty() else ("狂暴阶段" if s.get("boss_enraged", false) else "首领连战"))
		widgets.kills.text = str(s.get("boss_cleared", 0))
		var stamina: = float(s.get("stamina", 100))
		var top: = float(s.get("max_stamina", 100))
		_ratio(widgets.stamina_fill, stamina, top)
		var gs: = str(s.get("guard_state", ""))
		var word: = "破防" if gs == "broken" else ("体力不足" if float(s.get("stamina_alert", 0)) > 0 else "体力")
		widgets.stamina_label.text = "%s    %d / %d" % [word, floori(stamina), floori(top)]
		widgets.stamina_fill.color = Color("#ef9779") if stamina < 24.0 else Color("#dfc177")
		widgets.guard_status.text = str({"open": "格挡", "hold": "防御", "riposte": "弹刀", "broken": "破防"}.get(gs, "就绪"))
		widgets.guard_status.modulate = GOLD if gs == "riposte" else _tone()
		_melee_hud(s)
	else:
		_water_hud(s)
	var cooldown: = float(s.get("dodge_cd", 0.0))
	widgets.evade_status.text = "闪身" if s.get("dodging", false) else ("%.1f 秒" % cooldown if cooldown > 0.025 else "就绪")
	widgets.evade_status.modulate = _tone() if cooldown <= 0.025 else MUTED
	var experience: = float(s.get("xp", 0))
	var next: = float(s.get("xp_next", 10))
	widgets.xp.text = "%d / %d" % [floori(experience), ceili(next)]
	_ratio(widgets.exp_fill, experience, next)
	if mode == "boss_rush":
		var cleared: = int(s.get("boss_cleared", 0))
		var total: = int(s.get("boss_total", 4))
		widgets.xp.text = "%d / %d" % [cleared, total]
		_ratio(widgets.exp_fill, cleared, total)
	var cooldowns: = [float(s.get("q_cd", 0.0)), float(s.get("e_cd", 0.0))]
	for i in 2:
		var cd: float = cooldowns[i]
		widgets.charges[i].text = "%.1f 秒" % cd if cd > 0.02 else "就绪"
		widgets.charges[i].modulate = Color.WHITE if cd > 0.02 else _tone()
		_ratio(widgets.skill_bars[i], 10.0 - cd, 10)
	var pressure: = float(s.get("ult", 0))
	widgets.charges[2].text = "满压  ·  就绪" if pressure >= 100 else "压力  %d%%" % floori(pressure)
	_ratio(widgets.skill_bars[2], pressure, 100)
	if mode == "shooter" and float(s.get("laser_time", 0)) > 0.0:
		widgets.charges[2].text = "喷射中  %.1f 秒" % float(s.laser_time)
		_ratio(widgets.skill_bars[2], float(s.laser_time), float(s.get("laser_duration", 6.0)))
	var boss_max: = float(s.get("boss_max", 0))
	widgets.boss.visible = boss_max > 0 and float(s.get("boss_hp", 0)) > 0
	if widgets.boss.visible:
		widgets.boss_title.text = str(s.get("boss_name", "高危污染源")) if mode == "boss_rush" else "高危污染源"
		_ratio(widgets.boss_fill, float(s.get("boss_hp", 0)), boss_max)

func _water_hud(s: Dictionary) -> void :
	var ammo: = int(s.get("ammo", 24))
	var capacity: = int(s.get("capacity", 24))
	var reload: = float(s.get("reload_progress", -1.0))
	var laser: = float(s.get("laser_time", 0))
	var sight: Sight = widgets.sight
	sight.scoped = bool(s.get("aiming", false))
	sight.queue_redraw()
	widgets.ammo.text = "∞" if laser > 0.0 else "%02d/%02d" % [ammo, capacity]
	widgets.gun_state.text = "超压喷射" if laser > 0.0 else ("换匣  %d%%" % roundi(reload * 100.0) if reload >= 0.0 else ("开镜瞄准" if sight.scoped else "连发滋水枪"))
	widgets.ammo_fill.color = GOLD if reload >= 0.0 or laser > 0.0 else _tone()
	if laser > 0.0:
		_ratio(widgets.ammo_fill, laser, float(s.get("laser_duration", 6.0)))
	elif reload >= 0.0:
		_ratio(widgets.ammo_fill, reload, 1.0)
	else:
		_ratio(widgets.ammo_fill, ammo, capacity)

func _melee_hud(s: Dictionary) -> void :
	var step: = clampi(int(s.get("combo", 0)), 0, 4)
	var action: = str(s.get("field_action", ""))
	var charge: = clampf(float(s.get("charge_ratio", 0.0)), 0.0, 1.0)
	var label: = str(Motion.LIGHT_NAMES[step - 1]) if step > 0 else "等待起手"
	match action:
		"charge": label = "满蓄  ·  松开突刺" if charge >= 0.99 else "蓄力  %d%%" % roundi(charge * 100.0)
		"thrust": label = "踏步突刺"
		"charged_thrust": label = "蓄力突刺"
		"jump": label = "空中左键  ·  下砸"
		"air_slam": label = "双搋下砸"
	widgets.combo_header.text = "轻击连段" if action.is_empty() else ("空中攻击" if action in ["jump", "air_slam"] else "重突刺")
	widgets.combo_text.text = label
	widgets.sight.charge = charge if action == "charge" else -1.0
	var filled: = ceili(charge * 4.0) if action == "charge" else (0 if not action.is_empty() else step)
	for i in 4:
		widgets.segments[i].color = GOLD if i < filled else LINE

func show_notice(message: String, tint: Color = GOLD) -> void :
	if page == "hud" and is_instance_valid(toast_text):
		toast_text.add_theme_color_override("font_color", tint)
		toast_text.modulate.a = 1.0
		toast_text.text = message
		toast_time = 1.7

func _process(delta: float) -> void :
	if toast_time > 0 and is_instance_valid(toast_text):
		toast_time = maxf(0, toast_time - delta)
		toast_text.modulate.a = minf(1, toast_time * 3)
		if toast_time <= 0:
			toast_text.text = ""

func show_pause() -> void :
	_clear("pause", 0.68)
	var p: = _modal_header(406, 80, 468, 560, "值守暂停", "PUMP STATION    /    STANDBY")
	var level: = int(latest.get("level", 1))
	var kills: = int(latest.get("kills", 0))
	_label(p, _box(30, 131, 408, 36), "值勤等级  %02d       已清除  %d" % [level, kills], 18, MUTED)
	_button(p, _box(30, 190, 408, 57), "继续值守", func(): resume_requested.emit(), true, 21)
	_button(p, _box(30, 264, 197, 44), "个性化整备", func(): _show_settings("pause"))
	_button(p, _box(241, 264, 197, 44), "操作手册", func(): _show_help("pause"))
	_rect(p, _box(30, 337, 408, 1), LINE)
	_button(p, _box(30, 366, 408, 45), "重新开始", func(): _confirm_leave(true), false, 17)
	_button(p, _box(30, 425, 408, 45), "返回主菜单", func(): _confirm_leave(false), false, 17)
	_label(p, _box(31, 499, 400, 28), "ESC   /   继续值守", 13, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true)

func _confirm_leave(again: bool) -> void :
	_clear("confirm", 0.76)
	var p: = _modal_header(374, 181, 532, 358, "重新值守？" if again else "结束本次值守？", "SHIFT CONTROL   /   07")
	_paragraph(p, _box(30, 145, 472, 73), "本局进度将结束。个性化整备设置会保留。", 19)
	_button(p, _box(30, 254, 228, 49), "继续本局", func(): resume_requested.emit())
	var exit_action: = func():
		if again:
			restart_requested.emit()
		else:
			menu_requested.emit()
	_button(p, _box(275, 254, 227, 49), "重新开始" if again else "返回主菜单", exit_action, true)

func show_upgrades(options: Array) -> void :
	_clear("upgrade", 0.73)
	upgrade_keys.clear()
	var count: = mini(options.size(), 3)
	_label(stage, _box(276, 85, 728, 27), "FIELD UPGRADE   /   现场改装", 16, _tone(), true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(stage, _box(248, 120, 784, 66), "选择一项升级", 43, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	var card_width: = 307
	var gap: = 19
	var total_width: = count * card_width + maxi(0, count - 1) * gap
	var left_x: = (1280 - total_width) * 0.5
	for i in count:
		var o: Dictionary = options[i]
		var key: = str(o.get("id", ""))
		upgrade_keys.append(key)
		var card: = _panel(stage, _box(left_x + i * (card_width + gap), 232, card_width, 332), Color("#112e31"), Color("#55716e"), 4)
		_rect(card, _box(0, 0, card_width, 4), _tone())
		_label(card, _box(22, 21, 169, 30), str(o.get("tag", "装备改装")), 16, _tone(), true)
		_label(card, _box(217, 21, 68, 30), "[ %d ]" % (i + 1), 15, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT, true)
		_rect(card, _box(22, 65, 262, 1), LINE)
		_label(card, _box(21, 83, 268, 54), str(o.get("title", "改装")), 27, PAPER, true)
		_paragraph(card, _box(23, 150, 258, 93), str(o.get("desc", "")), 17, MUTED)
		_button(card, _box(21, 261, 265, 48), "安装升级", _choose.bind(key), true, 18)
	_label(stage, _box(220, 604, 840, 38), "按数字键选择改装，效果持续至本班结束", 16, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)

func _choose(id: String) -> void :
	if page != "upgrade":
		return
	page = "choosing"
	upgrade_chosen.emit(id)

func show_result(won: bool, s: Dictionary) -> void :
	latest = s.duplicate()
	_clear("result", 0.74)
	var rush: = mode == "boss_rush"
	var title: = ("首领全破" if won else "首领连战结束") if rush else ("泵站守住了" if won else "本班值守结束")
	var p: = _modal_header(305, 106, 670, 508, title, "SHIFT REPORT   /   07")
	_label(p, _box(30, 140, 610, 49), ("四位首领全部击破。" if won else "连战结束，击破记录已归档。") if rush else ("闸门重开，洪峰已经退去。" if won else "污染突破了防线，值勤记录已归档。"), 21, PAPER, true)
	var values: = [_time(float(s.get("time", 0))), str(s.get("kills", 0)), str(s.get("level", 1)), str(s.get("parries", 0)), str(s.get("perfect_dodges", 0))]
	var titles: = ["值守时间", "清除数量", "值勤等级", "完美弹反", "完美闪避"]
	if rush:
		values[1] = "%d/%d" % [int(s.get("boss_cleared", 0)), int(s.get("boss_total", 4))]
		values[2] = str(int(s.get("blocks", 0)))
		titles = ["挑战时间", "击破首领", "防御成功", "完美弹刀", "完美闪避"]
	else:
		values[3] = str(int(s.get("water_shots", 0)))
		titles[3] = "发射水弹"
	for i in titles.size():
		var tile: = _panel(p, _box(30 + i * 123, 218, 118, 100), DEEP, LINE)
		_label(tile, _box(11, 9, 98, 31), titles[i], 15, MUTED)
		_label(tile, _box(11, 43, 98, 43), values[i], 31, GOLD, true, HORIZONTAL_ALIGNMENT_LEFT, true)
	_rect(p, _box(30, 350, 610, 1), LINE)
	var records: Dictionary = s.get("records", {})
	if not records.is_empty():
		var summary: = "个人最佳  %s       最高击杀  %d       累计通关  %d" % [_time(float(records.get("time", 0))), int(records.get("kills", 0)), int(records.get("wins", 0))]
		if rush:
			var best: = float(records.get("rush_best", 0))
			summary = "最多击破  %d / %d      最快全破  %s      累计全破  %d" % [int(records.get("rush_cleared", 0)), int(s.get("boss_total", 4)), _time(best) if best > 0 else "—", int(records.get("rush_wins", 0))]
		_label(p, _box(30, 354, 610, 31), summary, 16, _tone(), true)
	_button(p, _box(30, 389, 296, 59), "再值一班", func(): restart_requested.emit(), true, 21)
	_button(p, _box(345, 389, 295, 59), "返回主菜单", func(): menu_requested.emit(), false, 19)

func handle_escape() -> bool:
	if page == "settings" or page == "help":
		_return_from_sheet()
		return true
	if page == "confirm":
		show_pause()
		return true
	return false

func _input(event: InputEvent) -> void :
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and handle_escape():
		get_viewport().set_input_as_handled()
	elif page == "upgrade" and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		var index: = int(event.keycode - KEY_1)
		if index < upgrade_keys.size():
			get_viewport().set_input_as_handled()
			_choose(upgrade_keys[index])
