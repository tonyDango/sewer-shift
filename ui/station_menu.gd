extends RefCounted

const Style = preload("res://ui/pump_style.gd")
const Switchboard = preload("res://ui/switchboard.gd")
const ENAMEL := Color("#1d4f46")
const ENAMEL_LIGHT := Color("#2a6458")
const CREAM := Color("#efe5c9")
const OCHRE := Color("#d0a646")
const OCHRE_DARK := Color("#9d7a2c")
const INK := Color("#141a17")
const IRON := Color("#1b1d1a")

var u

func _init(owner_ui) -> void:
	u = owner_ui

# Shared wear for enamel plates: chips show the white base coat ringing bare,
# rusting iron, and bolts bleed short streaks down the face.
class Enamel extends Control:
	var seed_value := 7

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func plate(r: Rect2, fill: Color, border: Color, cut := 14.0) -> PackedVector2Array:
		var p := r.position
		var s := r.size
		var shape := Style.blob(r, cut + 6.0, seed_value, 1.8)
		Style.ink(self, shape, fill, Style.INK, 4.5, Vector2(8, 10))
		# Domed sheen along the top third.
		for j in 10:
			var y := p.y + 4 + j * 2.0
			draw_line(Vector2(p.x + cut, y), Vector2(p.x + s.x - cut, y), Color(1, 1, 1, 0.035 * (1.0 - j / 10.0)), 2.0)
		var b := Style.blob(Rect2(p + Vector2(10, 10), s - Vector2(20, 20)), cut, seed_value + 4, 1.2)
		b.append(b[0])
		draw_polyline(b, border, 2.2, true)
		return shape

	func chips(r: Rect2, count: int, base: Color) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in count:
			var edge := rng.randi_range(0, 3)
			var c: Vector2
			match edge:
				0: c = Vector2(rng.randf_range(r.position.x + 26, r.end.x - 26), r.position.y + rng.randf_range(9, 14))
				1: c = Vector2(r.end.x - rng.randf_range(9, 14), rng.randf_range(r.position.y + 26, r.end.y - 26))
				2: c = Vector2(rng.randf_range(r.position.x + 26, r.end.x - 26), r.end.y - rng.randf_range(9, 14))
				_: c = Vector2(r.position.x + rng.randf_range(9, 14), rng.randf_range(r.position.y + 26, r.end.y - 26))
			var radius := rng.randf_range(2.5, 6.0)
			var ring := PackedVector2Array()
			var core := PackedVector2Array()
			var n := 9
			for k in n:
				var a := TAU * k / n
				var wob := rng.randf_range(0.65, 1.25)
				ring.append(c + Vector2.RIGHT.rotated(a) * radius * wob * 1.35)
				core.append(c + Vector2.RIGHT.rotated(a) * radius * wob * 0.9)
			draw_colored_polygon(ring, base)
			draw_colored_polygon(core, Color("#20221e"))
			draw_circle(c + Vector2(radius * 0.2, radius * 0.3), radius * 0.45, Color("#6e3a22a0"))

	func bolt(c: Vector2, streak := 0.0) -> void:
		if streak > 0.0:
			for k in 5:
				var x := c.x - 2.0 + k
				var a := 0.20 - absf(k - 2.0) * 0.05
				draw_line(Vector2(x, c.y + 4), Vector2(x + 0.6 * (k - 2), c.y + streak * (1.0 - absf(k - 2.0) * 0.22)), Color(0.45, 0.22, 0.11, a), 1.4)
		draw_circle(c + Vector2(0.8, 1.2), 5.0, Color("#07090880"))
		draw_circle(c, 4.4, Color("#5d5a4e"))
		draw_circle(c - Vector2(0.8, 0.8), 3.0, Color("#8e8a78"))
		draw_line(c + Vector2(-2.6, 1.4), c + Vector2(2.6, -1.4), Color("#3a3830"), 1.3, true)

const IRON_EDGE := Color("#191b18")

class StationSign extends Enamel:
	var numeral_font: Font
	var caption_font: Font

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		plate(r, Color("#1d4f46"), Color("#e8dcbc"), 16.0)
		# Station roundel: the number the night shift answers to.
		var c := Vector2(92, size.y * 0.5)
		draw_circle(c, 62, Color("#e8dcbc"))
		draw_circle(c, 57, Color("#133a34"))
		draw_arc(c, 51, 0, TAU, 48, Color("#e8dcbc"), 1.4, true)
		if numeral_font:
			var seven := "7"
			var px := 92
			var w := numeral_font.get_string_size(seven, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(numeral_font, Vector2(c.x - w * 0.5, c.y + 26), seven, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("#efe5c9"))
		if caption_font:
			var cap := "号泵站"
			var w2 := caption_font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(caption_font, Vector2(c.x - w2 * 0.5, c.y + 45), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#c8bd9f"))
		draw_line(Vector2(170, 30), Vector2(170, size.y - 30), Color("#e8dcbc80"), 1.0)
		chips(r, 9, Color("#a9a493"))
		for b in [Vector2(24, 24), Vector2(size.x - 24, 24), Vector2(24, size.y - 24), Vector2(size.x - 24, size.y - 24)]:
			bolt(b, 26.0 if b.y < 40 else 14.0)

# The diversion sign is the mode chooser: one trunk, two branches.
class DiversionSign extends Enamel:
	var branches: Array = []

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		plate(r, Color("#cfa649"), Color("#1a1d1a"), 14.0)
		chips(r, 10, Color("#e6dcbe"))
		var lit := -1
		for i in branches.size():
			if branches[i].hot():
				lit = i
		# Trunk and fork.
		var trunk_y := size.y * 0.5
		var fork := Vector2(96, trunk_y)
		draw_line(Vector2(30, trunk_y), fork, Color("#141a17"), 11.0)
		for i in branches.size():
			var b: Control = branches[i]
			var tip_y := b.position.y + b.size.y * 0.5
			var ink := Color("#141a17") if lit == -1 or lit == i else Color("#141a1766")
			var pts := PackedVector2Array([fork, Vector2(fork.x + 24, tip_y), Vector2(b.position.x - 6, tip_y)])
			draw_polyline(pts, ink, 11.0 if lit == i else 9.0, true)
			var tip := Vector2(b.position.x + 6, tip_y)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 0), tip + Vector2(-18, -14), tip + Vector2(-18, 14)]), ink)
		for b in [Vector2(18, 18), Vector2(size.x - 18, 18), Vector2(18, size.y - 18), Vector2(size.x - 18, size.y - 18)]:
			bolt(b, 18.0 if b.y < 40 else 0.0)

class Branch extends "res://ui/station_button.gd":
	var mode_id := "shooter"
	var heading := ""
	var note := ""
	var face: Font
	var small: Font
	var sign: Control

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)
		for changed in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
			changed.connect(_changed)
		highlight_changed.connect(func(active: bool):
			_changed()
			if active and not has_focus(): grab_focus())

	func _changed() -> void:
		queue_redraw()
		if is_instance_valid(sign):
			sign.queue_redraw()

	func hot() -> bool:
		return highlighted

	func _draw() -> void:
		var on := hot()
		var h := size.y
		var sink := 1.0 if is_pressed() else 0.0
		var ink := Color("#141a17") if on else Color("#141a17b0")
		if on:
			# Focus: a dark enamel slot behind the destination, the same notch as every button.
			Style.ink(self, Style.blob(Rect2(14, 4, size.x - 14, h - 8), 14.0, 5 if mode_id == "shooter" else 9, 1.4), Color("#141a17"), Style.BRASS, 3.0, Vector2(3, 4))
		if on:
			var accent := Color("#86d8c0") if mode_id == "shooter" else Color("#f6a76a")
			draw_line(Vector2(118,h-12),Vector2(200,h-12),accent,2.5,true)
			for k in 3:
				var a := Vector2(208+k*7,h-10)
				draw_line(a,a+Vector2(4,-5),accent,2.0,true)
		var fg := Color("#efe5c9") if on else ink
		var icon_box := Rect2(30, (h - 46) * 0.5 + sink, 74, 46)
		if mode_id == "shooter":
			_gun(icon_box, fg)
		else:
			_plungers(icon_box, fg)
		if face:
			draw_string(face, Vector2(118 + sink, h * 0.5 + 6 + sink), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, fg)
		if small:
			var tw := small.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(small, Vector2(size.x - tw - 16, h * 0.5 + 6 + sink), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#d8a95e") if on else Color("#141a1799"))

	func _gun(r: Rect2, c: Color) -> void:
		var s := r.size.x / 74.0
		var o := r.position
		var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
		# Tank, receiver, barrel and nozzle, grip and pump: a water gun from the side.
		draw_colored_polygon(PackedVector2Array([P.call(16,6),P.call(42,4),P.call(46,8),P.call(46,17),P.call(18,18),P.call(14,13)]), c)
		draw_colored_polygon(PackedVector2Array([P.call(8,19),P.call(60,18),P.call(62,16),P.call(72,17),P.call(72,25),P.call(62,26),P.call(58,27),P.call(8,28)]), c)
		draw_colored_polygon(PackedVector2Array([P.call(12,27),P.call(24,27),P.call(19,44),P.call(8,44)]), c)
		draw_colored_polygon(PackedVector2Array([P.call(32,28),P.call(52,28),P.call(50,34),P.call(34,34)]), c)
		draw_arc(P.call(28,30), 5.0 * s, 0.2, 2.6, 10, c, 2.0, true)

	func _plungers(r: Rect2, c: Color) -> void:
		var center := r.get_center()
		for side in [-1.0, 1.0]:
			var dir := Vector2(side * 0.52, -1.0).normalized()
			var foot := center - dir * 22.0
			var head := center + dir * 12.0
			draw_line(foot, head, c, 4.0, true)
			var n := dir.orthogonal()
			var bell := PackedVector2Array()
			for k in 13:
				var a := PI * k / 12.0
				bell.append(head + n * cos(a) * 11.0 + dir * sin(a) * 11.0)
			bell.append(head - dir * 1.5 - n * 11.0)
			bell.append(head - dir * 1.5 + n * 11.0)
			draw_colored_polygon(bell, c)
			draw_circle(foot, 3.2, c)

func show_menu(settings: Dictionary = {}) -> void:
	u.config.merge(settings, true)
	u._clear("menu")
	var stage: Control = u.stage
	var sign := StationSign.new()
	sign.name = "StationSign"
	sign.seed_value = 71
	sign.numeral_font = u.display_font
	sign.caption_font = u.bold
	u._place(sign, stage, Rect2(46, 44, 640, 196))
	var mark := TextureRect.new()
	mark.name = "TitleWordmark"
	mark.texture = preload("res://ui/wordmark.svg")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.accessibility_name = "又是类涂"
	u._place(mark, sign, Rect2(186, 30, 430, 136))
	var board := DiversionSign.new()
	board.name = "DiversionSign"
	board.seed_value = 23
	u._place(board, stage, Rect2(46, 438, 520, 182))
	var shooter := _branch(board, Rect2(150, 22, 350, 66), "shooter", "水枪生存", "无限渠网")
	shooter.name = "ShooterMode"
	var rush := _branch(board, Rect2(150, 94, 350, 66), "boss_rush", "首领连战", "%d 场" % u.DuelBook.ROSTER.size())
	rush.name = "BossRushMode"
	board.branches = [shooter, rush]
	var row: Array = [shooter, rush]
	var links := [["更衣", "Wardrobe", u.wardrobe.open], ["设置", "Settings", func(): show_settings("menu")],
		["纪录", "Records", func(): show_records("menu")], ["操作速查", "FieldManual", func(): show_help("menu")],
		["退出", "Quit", func(): u.get_tree().quit()]]
	var rail := Switchboard.new()
	rail.name = "RightSwitchboard"
	u._place(rail,stage,Rect2(1000,184,234,350))
	for i in links.size():
		var link: Array = links[i]
		var button: Button = u.button(rail,Rect2(16,30+i*59,202,48),link[0],link[2],"rail",23)
		button.name = link[1]
		row.append(button)
	_menu_focus(row)
	(shooter if u.mode == "shooter" else rush).grab_focus()

func _branch(board: Control, box: Rect2, id: String, heading: String, note: String) -> Button:
	var b := Branch.new()
	b.mode_id = id
	b.heading = heading
	b.note = note
	b.face = u.display_font
	b.small = u.bold
	b.sign = board
	b.accessibility_name = heading
	b.text = ""
	u._place(b, board, box)
	b.focus_entered.connect(u._pick_mode.bind(id))
	b.pressed.connect(func():
		u.click()
		u._pick_mode(id)
		u.start_requested.emit())
	return b

func _menu_focus(items: Array) -> void:
	for i in items.size():
		var c: Control = items[i]
		c.focus_next = c.get_path_to(items[(i+1)%items.size()])
		c.focus_previous = c.get_path_to(items[posmod(i-1,items.size())])
		if i < 2:
			c.focus_entered.connect(func():
				for side in items.slice(2): side.focus_neighbor_left = side.get_path_to(c))
			c.focus_neighbor_top = c.get_path_to(items[1-i])
			c.focus_neighbor_bottom = c.focus_neighbor_top
			c.focus_neighbor_right = c.get_path_to(items[2])
		else:
			c.focus_neighbor_top = c.get_path_to(items[2+posmod(i-3,items.size()-2)])
			c.focus_neighbor_bottom = c.get_path_to(items[2+(i-1)%(items.size()-2)])
			c.focus_neighbor_left = c.get_path_to(items[0] if u.mode == "shooter" else items[1])

func _restore(name: String) -> void:
	var control: Control = u.stage.find_child(name, true, false)
	if control != null: control.grab_focus()

# ---------------------------------------------------------------- quick reference

const KEYS_SHOOTER := [
	["左键", "按住连发，水枪第五次命中会溅射"], ["右键", "开镜蓄满后，命中会标记敌人"], ["F / R", "换水匣 / 首领遗物"],
	["Q", "二段冲刺，可转向"], ["E", "轰击准星，打中标记会加快 Q"], ["X", "持续水柱，三次同系升级触发异变"]]
const KEYS_RUSH := [
	["左键", "四段普攻；空中下砸；破势时近身处决"], ["右键", "点按弹刀，按住防御"],
	["Q / E", "破流钻击 / 翻潮剪"], ["R", "满压大招"], ["中键", "锁定"], ["V", "第一 / 第三人称"]]
const KEYS_SHARED := [["WASD", "移动"], ["空格", "跳跃"], ["Shift", "闪避"], ["Esc", "暂停"]]

func show_help(origin: String, _manual_mode: String = "") -> void:
	u.return_page = origin
	u._clear("help", 0.45 if origin == "pause" else 0.0)
	var p: Control = u.panel(u.stage, Rect2(46, 44, 900, 632), "操作速查")
	_key_column(p, Rect2(34, 110, 400, 330), "水枪生存", KEYS_SHOOTER, "shooter")
	_key_column(p, Rect2(470, 110, 400, 330), "首领连战", KEYS_RUSH, "boss_rush")
	u.rule(p, Rect2(34, 452, 832, 10), false)
	var x := 34.0
	for entry in KEYS_SHARED:
		var cap_w := 20.0 + 9.0 * str(entry[0]).length()
		u.keycap(p, Rect2(x, 476, cap_w, 26), entry[0])
		u._label(p, Rect2(x + cap_w + 8, 474, 80, 30), entry[1], 16, Style.BONE)
		x += cap_w + 100.0
	u._label(p, Rect2(34, 514, 832, 26), "红光：右键弹刀　　蓝光：Shift 闪避", 16, Style.DIM)
	var notes: Button = u.button(p, Rect2(34, 566, 210, 42), "改装图谱", u.notebook.open.bind("help", "shooter"), "line", 18)
	notes.name = "ShooterNotes"
	var duels: Button = u.button(p, Rect2(270, 566, 210, 42), "首领招式簿", u.notebook.open.bind("help", "boss_rush"), "line", 18)
	duels.name = "DuelNotes"
	var back: Button = u.button(p, Rect2(706, 566, 160, 42), "返回", u._return_from_sheet, "line", 18)
	back.name = "ReturnFromManual"
	u.focus_loop([notes, duels, back])
	back.grab_focus()

func _key_column(p: Control, r: Rect2, heading: String, rows: Array, _id: String) -> void:
	u.title(p, Rect2(r.position.x, r.position.y, r.size.x, 34), heading, 22, Style.CREAM)
	var y := r.position.y + 48
	for row in rows:
		var cap_w := 24.0 + 9.0 * str(row[0]).length()
		u.keycap(p, Rect2(r.position.x, y + 2, cap_w, 26), row[0])
		u._label(p, Rect2(r.position.x + 82, y, r.size.x - 82, 30), row[1], 16, Style.BONE)
		y += 44

# ---------------------------------------------------------------- records

func show_records(origin: String) -> void:
	u.return_page = origin
	u._clear("records")
	var rec: Dictionary = u.records
	var p: Control = u.panel(u.stage, Rect2(46, 44, 640, 560), "纪录")
	u.title(p, Rect2(34, 112, 280, 30), "水枪生存", 20, Style.CREAM)
	u._label(p,Rect2(34,332,560,32),"十二分钟生存　%s　清除 %d　通关 %d"%[u._time(float(rec.get("v3_time",0))),int(rec.get("v3_kills",0)),int(rec.get("v3_wins",0))],15,Style.DIM)
	u._label(p,Rect2(34,365,560,32),"早期生存　%s　清除 %d　通关 %d"%[u._time(float(rec.get("v2_time",0))),int(rec.get("v2_kills",0)),int(rec.get("v2_wins",0))],15,Style.DIM)
	u._label(p,Rect2(34,406,552,32),"旧规则　%s　清除 %d　通关 %d"%[u._time(float(rec.get("old_time",0))),int(rec.get("old_kills",0)),int(rec.get("old_wins",0))],15,Style.DIM)
	var best_rush := float(rec.get("rush7_best", 0.0))
	_stat(p, 34, 156, "最长坚守", u._time(float(rec.get("time", 0.0))))
	_stat(p, 34, 222, "单局最多清除", str(int(rec.get("kills", 0))))
	_stat(p, 34, 288, "击破总泵", "%d 次" % int(rec.get("wins", 0)))
	u.title(p, Rect2(340, 112, 280, 30), "首领连战", 20, Style.CREAM)
	_stat(p, 340, 156, "最多击破", "%d / %d" % [int(rec.get("rush_cleared", 0)), u.DuelBook.ROSTER.size()])
	_stat(p, 340, 222, "七战最快", u._time(best_rush) if best_rush > 0.0 else "—")
	_stat(p, 340, 288, "七战全破", "%d 次" % int(rec.get("rush7_wins", 0)))
	var back: Button = u.button(p, Rect2(34, 488, 160, 42), "返回", u._return_from_sheet, "line", 18)
	back.name = "ReturnFromRecords"
	back.grab_focus()

func _stat(p: Control, x: float, y: float, caption: String, value: String) -> void:
	u._label(p, Rect2(x, y, 260, 22), caption, 14, Style.DIM)
	u._label(p, Rect2(x, y + 20, 260, 40), value, 30, Style.CREAM, true, HORIZONTAL_ALIGNMENT_LEFT, true)

# ---------------------------------------------------------------- settings

func _change_pref(key: String, value, source: String) -> void:
	u.config[key] = value
	u.settings_changed.emit(u.config.duplicate(true))
	show_settings(u.return_page, source)

func _slider(p: Control, y: float, title_value: String, key: String, lo: float, hi: float, step_value: float) -> HSlider:
	u.title(p, Rect2(557, y, 225, 34), title_value, 23, Color("#263d32"))
	var val: Label = u._label(p, Rect2(812, y, 82, 34), "", 23, Color("#714227"), true, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var shown := func(v: float) -> String:
		return ("%.2f×" % v) if key == "sensitivity" else ("%d%%" % roundi(v * 100.0))
	val.text = shown.call(float(u.config[key]))
	var scale = Style.Scale.new()
	scale.steps = 20
	u._place(scale, p, Rect2(561, y + 65, 330, 6))
	var s := preload("res://ui/station_slider.gd").new()
	s.name = {"sensitivity":"Sensitivity","volume":"Volume","music_volume":"MusicVolume"}[key]
	s.accessibility_name = title_value
	s.focus_mode = Control.FOCUS_ALL
	s.min_value = lo
	s.max_value = hi
	s.step = step_value
	s.value = float(u.config[key])
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("#9c9475")
	groove.content_margin_top = 3
	groove.content_margin_bottom = 3
	var filled := groove.duplicate() as StyleBoxFlat
	filled.bg_color = Color("#327363")
	s.add_theme_stylebox_override("slider", groove)
	s.add_theme_stylebox_override("grabber_area", filled)
	s.add_theme_stylebox_override("grabber_area_highlight", filled)
	s.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	s.rest_knob = _knob(false)
	s.active_knob = _knob(true)
	s.add_theme_icon_override("grabber", s.rest_knob)
	s.add_theme_icon_override("grabber_highlight", s.rest_knob)
	u._place(s, p, Rect2(556, y + 40, 339, 24))
	s.value_changed.connect(func(v: float):
		u.config[key] = v
		val.text = shown.call(v)
		u.settings_changed.emit(u.config.duplicate(true)))
	return s

func _knob(hot: bool) -> Texture2D:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	for y in 24:
		for x in 24:
			var d := Vector2(x-11.5,y-11.5)
			if d.length() <= 11.5:
				var col := Color("#24433a")
				if d.length() < 8.7:
					col = Color("#ffb75c") if hot else Color("#efd493")
					if absf(d.x+d.y*0.45) < 1.4: col = Color("#624a30")
				img.set_pixel(x,y,col)
	return ImageTexture.create_from_image(img)

func show_settings(origin: String, focus_target: String = "") -> void:
	u.return_page = origin
	u._clear("settings", 0.45 if origin == "pause" else 0.0)
	var p := Switchboard.new()
	p.settings = true
	u._place(p,u.stage,Rect2(164,78,952,560))
	u.title(p,Rect2(32,14,450,52),"设置",39,Style.CREAM)
	u.title(p,Rect2(32,102,190,34),"装备配色",23,Style.CREAM)
	var controls: Array = []
	var names := ["薄荷青", "警示黄", "莓果粉"]
	for i in 3:
		var control_name := "Swatch%d" % i
		var sw: Button = u.button(p, Rect2(32 + i * 155, 150, 144, 40), names[i], _change_pref.bind("accent", i, control_name), "tab", 16, int(u.config.accent) == i)
		sw.name = control_name
		sw.caption = "　" + names[i]
		var chip := ColorRect.new()
		chip.color = u.PALETTE[i]
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		u._place(chip, sw, Rect2(12, 14, 12, 12))
		controls.append(sw)
	var toggles := [["近战视角", "first_person", "第一人称", "第三人称"], ["镜头震动", "shake", "开", "关"], ["近战自动普攻", "auto", "开", "关"]]
	for i in toggles.size():
		var entry: Array = toggles[i]
		var y := 230.0 + 79.0 * i
		u.title(p, Rect2(32, y, 167, 40), entry[0], 22, Style.CREAM)
		var on := bool(u.config[entry[1]])
		for k in 2:
			var value := k == 0
			var name_id := "Option%s%d" % [entry[1], k]
			var opt: Button = u.button(p, Rect2(208 + k * 148, y, 139, 40), entry[2 + k], _change_pref.bind(entry[1], value, name_id), "tab", 16, on == value)
			opt.name = name_id
			controls.append(opt)
	controls.append(_slider(p, 151, "鼠标灵敏度", "sensitivity", 0.45, 2.0, 0.05))
	controls.append(_slider(p, 269, "主音量", "volume", 0.0, 1.0, 0.01))
	controls.append(_slider(p, 380, "配乐音量", "music_volume", 0.0, 1.0, 0.01))
	var graphics:Button=u.button(p,Rect2(32,488,200,48),"画面设置",show_display,"plate",21)
	graphics.name="Graphics"
	controls.append(graphics)
	var back: Button = u.button(p, Rect2(764, 495, 150, 44), "完成", u._return_from_sheet, "plate", 22)
	back.name = "ReturnFromSettings"
	controls.append(back)
	u.focus_loop(controls)
	if focus_target.is_empty():
		controls[clampi(int(u.config.accent), 0, 2)].grab_focus()
	else:
		_restore(focus_target)

func show_display(focus_target:String="") -> void:
	u._clear("settings",.45 if u.return_page=="pause" else 0.)
	var p:Control=u.panel(u.stage,Rect2(200,98,880,506),"画面设置")
	u.title(p,Rect2(40,112,215,44),"显示模式",25,Style.CREAM)
	var controls:Array=[]
	for i in 2:
		var full:=i==1
		var key:="DisplayMode%d"%i
		var button:Button=u.button(p,Rect2(270+i*200,110,180,48),"全屏" if full else "窗口",_display_pref.bind("fullscreen",full,key),"tab",21,bool(u.config.get("fullscreen",false))==full)
		button.name=key
		controls.append(button)
	u.title(p,Rect2(40,196,250,40),"渲染分辨率" if u.config.get("fullscreen",false) else "窗口分辨率",24,Style.CREAM)
	for i in 4:
		var key:="Resolution%d"%i
		var button:Button=u.button(p,Rect2(265+(i%2)*222,197+floori(i/2.)*65,202,50),["1280 × 720","1600 × 900","1920 × 1080","2560 × 1440"][i],_display_pref.bind("resolution",i,key),"tab",19,int(u.config.get("resolution",-1))==i)
		button.name=key
		controls.append(button)
	if DisplayServer.get_name()!="headless":
		var win:=p.get_window()
		var pixels:=Vector2i(Vector2(win.size)*win.scaling_3d_scale)
		u.title(p,Rect2(265,326,435,44),"当前画面　%d × %d"%[pixels.x,pixels.y],20,Style.CREAM)
	var back:Button=u.button(p,Rect2(605,397,200,48),"完成",show_settings.bind(u.return_page,"Graphics"),"plate",21)
	controls.append(back)
	u.focus_loop(controls)
	if focus_target=="": controls[int(bool(u.config.get("fullscreen",false)))].grab_focus()
	else: _restore(focus_target)

func _display_pref(key:String,value,focus_target:String) -> void:
	u.config[key]=value
	u.settings_changed.emit(u.config.duplicate(true))
	show_display(focus_target)
