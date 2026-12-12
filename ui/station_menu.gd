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

# Full-bleed pulp cover. The particles are drawn in poster space, never
# receive pointer events, and do not displace the actual button rectangles.
class Cover extends Control:
	var t:=0.
	func _process(dt:float) -> void:
		t+=dt
		queue_redraw()
	func _draw() -> void:
		var art:=preload("res://ui/cover.png")
		draw_texture_rect(art,Rect2(Vector2.ZERO,size),false)
		for i in 52:
			var k:=float(i)
			var y:=fposmod(99.*k-t*(14.+float(i%6)*4.),720.)
			var pos:=Vector2(fposmod(273.5*k,1280.)+sin(t+k)*6.,y)
			var col:=Color("#ffdd78") if pos.x>620. else Color("#92ffed")
			col.a=.24+.23*sin(k+t*1.3)
			draw_line(pos,pos+Vector2(3,-4)*(1.+float(i%4)*.38),col,1.+float(i%2),true)

class Masthead extends Control:
	func _draw() -> void:
		var points:=PackedVector2Array([Vector2(-90,12),Vector2(532,0),Vector2(508,18),Vector2(573,14),Vector2(537,132),Vector2(564,129),Vector2(488,162),Vector2(-90,174)])
		Style.ink(self,points,Color("#09404a"),Color("#ffcf77"),5.,Vector2(3,10))
		for i in 5:
			draw_line(Vector2(0,168+i*3),Vector2(450-i*58,157+i*3),Color("#fea842"),2.,true)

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
		var on:=hot()
		var h:=size.y
		var sink:=3. if is_pressed() else 0.
		var w:=size.x
		var dark:=Color("#071b20")
		var accent:=Color("#68f4dc") if mode_id=="shooter" else Color("#ff9b5b")
		var fill:=accent if on else Color("#092832fa")
		var fg:=dark if on else Color("#ffedc4")
		draw_set_transform(Vector2(7 if on else 0,sink))
		var points:=PackedVector2Array([Vector2(12,3),Vector2(w-8,0),Vector2(w-28,h*.55),Vector2(w-13,h*.51),Vector2(w-38,h-3),Vector2(0,h)])
		Style.ink(self,points,fill,accent if not on else Color("#fff5ce"),3.,Vector2(6,7))
		var box:=Rect2(26, (h-46)*.5,74,46)
		if mode_id=="shooter": _gun(box,fg)
		else: _plungers(box,fg)
		draw_line(Vector2(113,13),Vector2(106,h-13),Color(fg,.4),2.,true)
		draw_string(face,Vector2(124,h*.5+11),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,34,fg)
		draw_string(small,Vector2(291,h*.5+6),note,HORIZONTAL_ALIGNMENT_LEFT,-1,16,fg if on else accent)
		for j in (2 if on else 1):
			var at:=Vector2(w-72+j*12,h*.5)
			draw_polyline(PackedVector2Array([at-Vector2(6,11),at+Vector2(4,0),at-Vector2(6,-11)]),fg,4.,true)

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
	u.backdrop.color=Color("#02141d")
	var cover:=Cover.new()
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u._place(cover,stage,Rect2(0,0,1280,720))
	var sign:=Masthead.new()
	sign.name="StationSign"
	sign.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u._place(sign,stage,Rect2(0,83,580,184))
	sign.rotation=-.076
	var mark := TextureRect.new()
	mark.name = "TitleWordmark"
	mark.texture = preload("res://ui/wordmark.svg")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.accessibility_name = "又是类涂"
	u._place(mark,sign,Rect2(24,14,501,136))
	var issue:Label=u.title(cover,Rect2(54,258,365,40),"VOL. 05   /   泵站争夺战",22,Color("#ffd475"))
	issue.rotation=-.076
	var board:=Control.new()
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.name="DiversionSign"
	u._place(board,stage,Rect2(48,354,464,191))
	var shooter:=_branch(board,Rect2(0,0,451,77),"shooter","水枪生存","1-4 人")
	shooter.name="ShooterMode"
	var rush:=_branch(board,Rect2(0,98,451,77),"boss_rush","首领连战","%d 场"%u.DuelBook.ROSTER.size())
	rush.name="BossRushMode"
	var row: Array = [shooter, rush]
	var links := [["更衣", "Wardrobe", u.wardrobe.open], ["设置", "Settings", func(): show_settings("menu")],
		["纪录", "Records", func(): show_records("menu")], ["操作速查", "FieldManual", func(): show_help("menu")],
		["退出", "Quit", func(): u.get_tree().quit()]]
	var rail := Control.new()
	rail.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rail.name = "RightSwitchboard"
	u._place(rail,stage,Rect2(1102,405,178,294))
	for i in links.size():
		var link: Array = links[i]
		var button: Button = u.button(rail,Rect2(0,4+i*55,174,47),link[0],link[2],"ticket",21)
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
	["左键", "按住连发，基础水枪每五次命中溅射"], ["右键", "开镜蓄满后，命中会标记敌人"], ["R / C", "换水，黄区再按 R / 绝技"],
	["Q", "二段冲刺，可转向"], ["E", "轰击准星，打中标记会加快 Q"], ["X", "持续水柱，五件同系改装触发异变"]]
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
	u._label(p, Rect2(34, 514, 832, 26), "红光点右键，蓝光按 Shift。完美化解三次，下一次普攻破防反击。", 16, Style.DIM)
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
	_stat(p, 34, 288, "三夜通关", "%d 次" % int(rec.get("wins", 0)))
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
