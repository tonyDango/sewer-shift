extends RefCounted

# Pause, leave confirmation, the gun-modding choice and the end-of-run sheet.
const Style = preload("res://ui/pump_style.gd")
const RouteSeal = preload("res://ui/route_seal.gd")
const Builds = preload("res://water_builds.gd")

# Kept for pages that still address the old print colours.
const COPPER := Style.BRASS
const PALE := Style.CREAM
const INK := Style.CREAM
const FADED := Style.DIM
const VERDIGRIS := Style.WATER
const VERMILION := Style.RUST

var u
var cards: Array = []
var pending_card:=""
var confirm:Button
var redraw:Button
const Sticker=preload("res://ui/ink_sticker.gd")
const Cores=preload("res://pump_cores.gd")
const DUEL_ART:={"counter_tide":"V","counter_flow":"L","counter_edge":"F","counter_shell":"H",
	"force":"F","reach":"plunger","tempo":"V","vital":"H","repair":"H","speed":"M",
	"charge":"R","skill":"L","crush":"M","blades":"W","capacitor":"L","patch":"H"}

func _init(owner_ui) -> void:
	u = owner_ui

# Compatibility helpers used by the combat notebook.
func _label(holder: Control, x: float, y: float, w: float, h: float, txt: String, px: int, color: Color, strong := false, align := HORIZONTAL_ALIGNMENT_LEFT, serif := false) -> Label:
	var l: Label = u._label(holder, Rect2(x, y, w, h), txt, px, color, strong, align)
	if serif: l.add_theme_font_override("font", u.display_font)
	return l

func _rule(parent: Control, x: float, y: float, w: float, tint: Color, _height := 1.0) -> void:
	u.rule(parent, Rect2(x, y - 5, w, 10), false, tint)

# ------------------------------------------------------------------ pause

func show_pause() -> void:
	u._clear("pause", 0.42)
	var rush: bool = u.mode == "boss_rush"
	var p: Control = u.panel(u.stage, Rect2(46, 44, 420, 632), "暂停")
	var summary: String
	if rush:
		summary = "%d / %d　%s" % [int(u.latest.get("boss_index", 1)), int(u.latest.get("boss_total", u.DuelBook.ROSTER.size())), str(u.latest.get("boss_name", ""))]
	else:
		var remain := ceilf(float(u.latest.get("day_left",240.)))
		summary = "剩 %s　清除 %d　%d 级" % [u._time(remain), int(u.latest.get("kills", 0)), int(u.latest.get("level", 1))]
		if u.latest.get("overtime",false): summary="夜幕降临　·　"+str(u.latest.get("boss_name",""))
	u._label(p, Rect2(34, 100, 352, 26), summary, 15, Style.DIM)
	var items: Array = []
	var resume: Button = u.button(p, Rect2(34, 148, 352, 46), "继续", func(): u.resume_requested.emit(), "line", 21)
	resume.name = "Resume"
	items.append(resume)
	items.append(u.button(p, Rect2(34, 200, 352, 46), "首领招式簿" if rush else "改装图谱", u.notebook.open.bind("pause", u.mode), "line", 19))
	items.append(u.button(p, Rect2(34, 252, 352, 46), "操作速查", func(): u._show_help("pause"), "line", 19))
	items.append(u.button(p, Rect2(34, 304, 352, 46), "设置", func(): u._show_settings("pause"), "line", 19))
	u.rule(p, Rect2(34, 364, 352, 10), false)
	items.append(u.button(p, Rect2(34, 386, 352, 46), "重新组队" if u.latest.get("lan",false) else "重来", func(): u._confirm_leave(true), "line", 19))
	items.append(u.button(p, Rect2(34, 438, 352, 46), "回主菜单", func(): u._confirm_leave(false), "line", 19))
	if not rush:
		_loadout(p, Rect2(34, 520, 352, 70))
	var inventory:Array=u.latest.get("cores",[])
	if not rush and not inventory.is_empty():
		var notes:Control=u.panel(u.stage,Rect2(500,44,730,632),"泵芯")
		var rig:Dictionary=u.latest.get("build",{})
		for i in inventory.size():
			var id:String=inventory[i]
			var row:Array=Cores.DATA[id]
			var hot:=Cores.linked(id,rig)
			var y:=98+i*85
			Sticker.stamp(u,notes,Rect2(33,y,63,63),row[1])
			u.title(notes,Rect2(114,y,170,26),row[0],19,Style.BRASS)
			u._label(notes,Rect2(296,y,396,25),"已共鸣" if hot else Cores.socket_text(id,rig),15,Style.WATER if hot else Style.DIM)
			u._label(notes,Rect2(114,y+26,583,22),row[3],15,Style.CREAM)
			u._label(notes,Rect2(114,y+49,583,22),row[4],15,Style.WATER if hot else Style.DIM)
	u.focus_loop(items)
	resume.grab_focus()

func _loadout(p: Control, r: Rect2) -> void:
	var rig: Dictionary = u.latest.get("build", {})
	var any:=false
	var count:=0
	for id in Builds.ROUTES:
		var n:=Builds.points(id,rig)
		if n==0: continue
		any=true
		var at:=r.position+Vector2((count%4)*88,(count/4)*30)
		u.route_seal(p,Rect2(at,Vector2(23,23)),id)
		u._label(p,Rect2(at+Vector2(29,0),Vector2(140,25)),"× %d"%n,14,RouteSeal.ink(id,true))
		count+=1
	if not any:
		u._label(p, r, "还没装改装件", 14, Style.FAINT)

func confirm_leave(again: bool) -> void:
	u._clear("confirm", 0.62)
	var p: Control = u.panel(u.stage, Rect2(440, 238, 400, 230))
	var action:="重新组队" if again and u.latest.get("lan",false) else "重来" if again else "回主菜单"
	u.title(p, Rect2(34, 26, 332, 44), action+"？", 28)
	u._label(p, Rect2(34, 78, 332, 26), "将离开房间。房主离开会结束本局。" if u.latest.get("lan",false) else "本局进度不保留。", 16, Style.DIM)
	var safe: Button = u.button(p, Rect2(34, 140, 150, 50), "继续", func(): u.resume_requested.emit(), "plate", 20)
	var leave := func():
		if again: u.restart_requested.emit()
		else: u.menu_requested.emit()
	var go: Button = u.button(p, Rect2(206, 144, 160, 44), action, leave, "line", 19)
	u.focus_loop([safe, go])
	safe.grab_focus()

# ------------------------------------------------------------------ upgrades

# One card per school: the body is dyed in the school's colour, the header
# band is the colour at full strength with the school's sticker logo on it.
class ModCard extends "res://ui/station_button.gd":
	var route := ""
	var core:=false
	var face: Font
	var tilt := 0.0
	var slide: Tween
	var seed_value := 1
	var selected:=false

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for changed in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
			changed.connect(queue_redraw)
		highlight_changed.connect(_settle)
		resized.connect(func(): pivot_offset = size * 0.5)
		rotation = tilt

	func _settle(on: bool) -> void:
		if not is_inside_tree(): return
		if slide: slide.kill()
		slide = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		slide.tween_property(self, "rotation", 0.0 if on else tilt, 0.18)
		slide.parallel().tween_property(self, "scale", Vector2.ONE * (1.035 if on else 1.0), 0.18)

	func _draw() -> void:
		var on := highlighted
		var w := size.x
		var h := size.y
		var sink := 2.0 if is_pressed() else 0.0
		var hue := RouteSeal.ink(route, true)
		var paper:=Color("#fff0c6") if core else Color("#f8efd6")
		var edge:=Color("#ffc249") if core else hue
		var rim:=Style.blob(Rect2(0,sink,w,h),13.,seed_value,1.2)
		Style.ink(self,rim,paper,Style.INK,5.,Vector2(7,9))
		if on or selected:
			draw_polyline(rim,Color("#ffffff") if on and not selected else edge,6.,true)
		var sky:=Color("#091a25")
		var field:=PackedVector2Array([Vector2(6,7),Vector2(w-6,7),Vector2(w-6,168),Vector2(6,187)])
		draw_colored_polygon(field,sky)
		for i in 16:
			var x:=18.+19.*i
			draw_line(Vector2(x+23,30),Vector2(x,162),Color(edge,.11),1.5,true)
		for j in 3:
			draw_line(Vector2(16,125+9*j),Vector2(82+22*j,121+9*j),Color(edge,.8),3.,true)
		draw_line(Vector2(6,188),Vector2(w-6,169),edge,7.,true)
		draw_circle(Vector2(w-31,h-30),13.,Style.INK,true,-1,true)
		if selected:
			draw_circle(Vector2(w-31,h-30),11.,edge,true,-1,true)
			draw_polyline(PackedVector2Array([Vector2(w-37,h-30),Vector2(w-33,h-25),Vector2(w-24,h-35)]),Style.INK,3.,true)
		else: draw_circle(Vector2(w-31,h-30),10.,paper,true,-1,true)

static func links(id: String, stacks: Dictionary) -> Array:
	var out:=[]
	for req in Builds.needs(id):
		if stacks.has(req): out.append([Builds.route(req),Builds.title(req)])
	return out

func prepare(selected: String,launch: Callable,practice_menu:=false) -> void:
	u._clear("prepare",.74)
	if not practice_menu:
		u.title(u.stage,Rect2(80,44,900,70),"水枪生存",45)
		u._label(u.stage,Rect2(80,115,900,34),"每章四分钟，入夜后留在紫圈内击败首领。",20,Style.CREAM)
		var pages:=[["W","七号下水道","抢占泵站","守住金色齿轮周围 9 秒，挑一枚泵芯。离开太久会丢失进度。"],["L","大便古堡","追猎金冠","每章后半段追击金冠精英。限时击败它，额外再拿一枚泵芯。"],["F","狗屎地狱","泵芯共鸣","在泵芯标记的任一路线装上两种部件，就能激活它的第二种效果。"]]
		for i in pages.size():
			var x:=80+382*i
			var row:Array=pages[i]
			var tint:=RouteSeal.ink(row[0],true)
			u._rect(u.stage,Rect2(x,181,348,292),Color("#0a1c24ed"))
			u._rect(u.stage,Rect2(x,181,348,5),tint)
			u.title(u.stage,Rect2(x+24,212,165,40),"0%d /"%[i+1],30,tint)
			u.title(u.stage,Rect2(x+24,263,216,36),row[1],25,Style.CREAM)
			Sticker.stamp(u,u.stage,Rect2(x+194,198,135,135),row[0])
			u.title(u.stage,Rect2(x+24,332,269,35),row[2],22,tint)
			u._paragraph(u.stage,Rect2(x+24,378,301,90),row[3],17,Style.CREAM)
		u._label(u.stage,Rect2(80,493,1112,37),"换水指针进黄区再按 R，可立刻装满并加速射击。     同系五件触发 X 异变，首领掉落 C 绝技。",18,Style.CREAM)
		var start:Button=u.button(u.stage,Rect2(888,563,285,68),"开闸出勤",launch,"plate",26)
		var practice:Button=u.button(u.stage,Rect2(616,574,214,50),"去试射台",prepare.bind(selected,launch,true),"line",20)
		var back:Button=u.button(u.stage,Rect2(80,574,155,50),"返回",u.menu_requested.emit,"line",20)
		var room:Button=u.button(u.stage,Rect2(326,574,236,50),"局域网联机",u.lan_requested.emit,"line",20)
		u.focus_loop([start,room,practice,back])
		start.grab_focus()
		return
	u.title(u.stage,Rect2(74,55,600,66),"试射台",43)
	u.rule(u.stage,Rect2(76,135,1125,10))
	var descriptions:=["在追兵脚下留池，折返时守住路口。","第三次命中放电。把两队怪引到同一条渠。","近身横扫叠热，开镜收束成窄扇。","第三针冻住敌人。趁机换水，或补一针碎冰。","寻找一条直线，一枪打穿前后两个敌人。"]
	var chosen: Button
	var buttons:=[]
	for i in Builds.NOZZLES.size():
		var id:String=Builds.NOZZLES[i]
		var x:=76+i*230
		var tint:=RouteSeal.ink(id,true)
		u.route_seal(u.stage,Rect2(x+48,183,108,108),id)
		if id==selected: u._label(u.stage,Rect2(x,151,209,26),"试射",16,tint,true,HORIZONTAL_ALIGNMENT_CENTER)
		var b:Button=u.button(u.stage,Rect2(x,310,209,54),Builds.NAMES[id],u.nozzle_selected.emit.bind(id),"plate",21,id==selected)
		buttons.append(b)
		if id==selected: chosen=b
		u.rule(u.stage,Rect2(x+5,386,196,8),true,tint)
		u._paragraph(u.stage,Rect2(x+5,410,196,104),descriptions[i],18,Style.CREAM)
	buttons.append(u.button(u.stage,Rect2(76,593,155,50),"返回",prepare.bind(selected,launch),"line",21))
	buttons.append(u.button(u.stage,Rect2(740,585,190,62),"替身试射",u.training_requested.emit,"line",21))
	buttons.append(u.button(u.stage,Rect2(960,585,238,62),"开闸出勤",launch,"plate",24))
	u.focus_loop(buttons)
	if chosen: chosen.grab_focus()

func show_mutation(id:String) -> void:
	u._clear("mutation",.72)
	u.upgrade_keys.clear()
	var route:=Builds.route(id)
	var ink:=RouteSeal.ink(route,true)
	var panel:Control=u.panel(u.stage,Rect2(296,142,688,432),"X 异变完成")
	u.route_seal(panel,Rect2(38,112,105,105),route)
	u._label(panel,Rect2(165,105,445,36),Builds.NAMES[route],21,ink,true)
	u.title(panel,Rect2(163,141,478,68),Builds.title(id),40,Style.CREAM)
	u.rule(panel,Rect2(42,230,596,7),true,ink)
	u._paragraph(panel,Rect2(48,251,591,76),Builds.description(id),22,Style.CREAM)
	var go:Button=u.button(panel,Rect2(435,345,200,56),"继续战斗",u.mutation_confirmed.emit,"plate",22)
	go.name="AcceptMutation"
	u.focus_loop([go])
	go.grab_focus()

func select_card(id:String) -> void:
	pending_card=id
	for i in cards.size():
		cards[i].selected=u.upgrade_keys[i]==id
		cards[i].queue_redraw()
	confirm.disabled=false
	if is_instance_valid(redraw):
		redraw.text="保留这张重抽 ×%d"%int(u.latest.get("rerolls",0))
		redraw.accessibility_name=redraw.text

func show_upgrades(options: Array) -> void:
	u._clear("upgrade", 0.78)
	redraw=null
	u.upgrade_keys.clear()
	cards.clear()
	pending_card=""
	var rig: Dictionary = u.latest.get("build", {})
	var boss_reward:=not options.is_empty() and str(options[0].id).begins_with("boss_")
	var core:=not options.is_empty() and str(options[0].id) in Cores.DATA
	var heading:="绝技" if u.latest.get("relic","")=="" else "绝技改装"
	if not boss_reward: heading="泵芯" if core else ("战后整备" if u.mode=="boss_rush" else "水枪改装")
	u.title(u.stage,Rect2(80,34,456,63),heading,42,Style.BRASS if core else Style.CREAM)
	if core:
		u._label(u.stage,Rect2(226,48,920,40),"任选一条标记路线，装上两种部件激活共鸣。",19,Style.BONE)
	if u.mode=="shooter" and not boss_reward and not core:
		var n:=int(u.latest.get("rerolls",0))
		redraw=u.button(u.stage,Rect2(955,41,240,50),"整手重抽 ×%d"%n,func(): u.redraw_requested.emit(pending_card),"plate",19)
		redraw.disabled=n==0
	var shown := options.slice(0, 3)
	for i in shown.size():
		var o: Dictionary = shown[i]
		var id := str(o.get("id", ""))
		u.upgrade_keys.append(id)
		var card := ModCard.new()
		card.route = _route_of(o)
		card.core=core
		card.tilt = [-0.022, 0.012, -0.014][i]
		card.seed_value = 11 + i * 5
		card.name = "IssueOption%d" % (i + 1)
		card.accessibility_name = "%d　%s　%s" % [i + 1, str(o.get("title", "")), str(o.get("desc", ""))]
		u._place(card, u.stage, Rect2(80 + i * 384, 131, 352, 422))
		_card_face(card, o, rig, i)
		card.pressed.connect(func():
			u.click()
			u._choose(id))
		cards.append(card)
	confirm=u.button(u.stage,Rect2(958,606,240,64),"确认",func(): u.confirm_upgrade(pending_card),"plate",24)
	confirm.name="ConfirmUpgrade"
	confirm.disabled=true
	_hand(Rect2(80, 599, 840, 30), rig)
	if not cards.is_empty():
		for i in cards.size():
			var c: Control = cards[i]
			c.focus_neighbor_bottom=c.get_path_to(confirm)
			c.focus_neighbor_left = c.get_path_to(cards[posmod(i - 1, cards.size())])
			c.focus_neighbor_right = c.get_path_to(cards[(i + 1) % cards.size()])
		confirm.focus_neighbor_top=confirm.get_path_to(cards[0])
		cards[0].grab_focus()

func _card_face(card: Control, o: Dictionary, rig: Dictionary, index: int) -> void:
	var route := _route_of(o)
	var ink := RouteSeal.ink(route, true)
	var id:String=o.id
	var core:=id in Cores.DATA
	if core: ink=Color("#ffd57b")
	Sticker.stamp(u,card,Rect2(133,12,160,160),route)
	var path_name:String=RouteSeal.NAMES.get(route,str(o.get("route","")))
	if u.mode=="boss_rush": path_name=o.get("tag","双搋")
	if id.begins_with("boss_"): path_name="绝技  C"
	if core: path_name="泵芯"
	u.title(card,Rect2(21,18,148,40),path_name,23,ink)
	var badge:=LayerBadge.new()
	badge.rank=4 if core else Builds.layer(id)
	badge.tint=ink
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u._place(badge,card,Rect2(23,63,96,20))
	u.keycap(card,Rect2(302,20,27,27),"A" if u.gamepad else str(index+1))
	var heading:String=o.get("title","")
	u.title(card,Rect2(23,197,305,43),heading,27 if heading.length()<11 else 21,Style.INK)
	var desc:String=o.get("desc","")
	u._paragraph(card,Rect2(24,250,302,112),desc,18 if desc.length()<=50 else 16,Color("#1c393b"))
	if core:
		var linked:=Cores.linked(id,rig)
		var tag:=Color("#006c55") if linked else Color("#885323")
		u._rect(card,Rect2(24,314,302,2),Color(tag,.55))
		u._label(card,Rect2(24,319,300,29),"已共鸣" if linked else Cores.socket_text(id,rig),16,tag,true)
		u._paragraph(card,Rect2(24,354,275,63),Cores.DATA[id][4],16,tag)
	elif u.mode=="shooter" and not id.begins_with("boss_") and not id.begins_with("supply_"):
		var matches:=[]
		for key:String in u.latest.get("cores",[]):
			var row:Array=Cores.DATA[key]
			if route in [row[1],row[2]] and not Cores.linked(key,rig) and not rig.has(id):
				matches.append(row[0])
		if not matches.is_empty():
			var n:=Cores.depth(rig,route)+1
			u._label(card,Rect2(23,370,276,32),"%s  %s"%["共鸣" if n>=2 else "1/2","、".join(matches.slice(0,2))],16,Color("#805220"),true)
		elif route in Builds.NOZZLES and Builds.mutation_points(rig,route)<Builds.MUTATION_COST:
			u._label(card,Rect2(23,370,278,32),"X 异变    %d / 5"%mini(Builds.MUTATION_COST,Builds.mutation_points(rig,route)+1),16,Color("#066453"),true)

class LayerBadge extends Control:
	var rank:=1
	var tint:Color
	func _draw() -> void:
		for j in rank:
			var at:=Vector2(5+j*14,9)
			var points:=PackedVector2Array([at+Vector2(-5,2),at+Vector2(0,-4),at+Vector2(5,2)])
			draw_polyline(points,tint,3.,true)

func _route_of(o: Dictionary) -> String:
	if o.has("route_id"):
		return str(o.route_id)
	return DUEL_ART.get(str(o.id),"plunger") if u.mode=="boss_rush" else "service"

func _hand(r: Rect2, rig: Dictionary) -> void:
	var x := r.position.x
	var any := false
	for id in Builds.ROUTES:
		var n := Builds.points(id, rig)
		if n == 0:
			continue
		if not any:
			u._label(u.stage, Rect2(x, r.position.y, 50, 28), "手上", 14, Style.FAINT)
			x += 50
		any = true
		u.route_seal(u.stage, Rect2(x, r.position.y + 2, 24, 24), id)
		u._label(u.stage, Rect2(x + 30, r.position.y, 80, 28), "%s %d" % [RouteSeal.NAMES[id], n], 14, RouteSeal.ink(id, true))
		x += 135
		if x>r.end.x-135:
			x=r.position.x+50
			r.position.y+=34

# ------------------------------------------------------------------ result

func show_result(won: bool, s: Dictionary) -> void:
	u.latest = s.duplicate()
	u._clear("result", 0.55)
	var rush: bool = u.mode == "boss_rush"
	var records: Dictionary = s.get("records", {})
	var p: Control = u.panel(u.stage, Rect2(46, 44, 620, 632))
	var headline: String
	if rush:
		headline = "七战全破" if won else "止步第%s战" % u.ordinal(maxi(1, int(s.get("boss_index", 1))))
	else:
		headline = "三夜破晓" if won else "失守"
	u.title(p, Rect2(34, 28, 552, 70), headline, 52, Style.CREAM if won else Style.BONE)
	var time_value: String = u._time(float(s.get("time", 0)))
	u._label(p, Rect2(34, 112, 200, 22), "用时" if rush else "坚守", 14, Style.DIM)
	u._label(p, Rect2(34, 132, 260, 56), time_value, 46, Style.CREAM, true, HORIZONTAL_ALIGNMENT_LEFT, true)
	var best := false
	if rush:
		best = won and is_equal_approx(float(records.get("rush7_best", -1.0)), float(s.get("time", 0)))
	else:
		best = float(s.get("time", 0)) > 1.0 and is_equal_approx(float(records.get("time", -1.0)), float(s.get("time", 0)))
	if best:
		u._label(p, Rect2(250, 150, 120, 26), "最佳", 15, Style.BRASS, true)
	u.rule(p, Rect2(34, 206, 552, 10))
	var stats: Array
	if rush:
		stats = [["击破", "%d / %d" % [int(s.get("boss_cleared", 0)), int(s.get("boss_total", u.DuelBook.ROSTER.size()))]],
			["处决", str(int(s.get("deathblows", 0)))], ["完美弹刀", str(int(s.get("parries", 0)))], ["完美闪避", str(int(s.get("perfect_dodges", 0)))]]
	else:
		stats = [["清除", str(int(s.get("kills", 0)))], ["等级", str(int(s.get("level", 1)))],
			["射出水弹", str(int(s.get("water_shots", 0)))], ["完美闪避", str(int(s.get("perfect_dodges", 0)))]]
	for i in stats.size():
		var x := 34.0 + (i % 2) * 280.0
		var y := 232.0 + floorf(i / 2.0) * 78.0
		u._label(p, Rect2(x, y, 240, 22), stats[i][0], 14, Style.DIM)
		u._label(p, Rect2(x, y + 22, 240, 40), stats[i][1], 30, Style.CREAM, true, HORIZONTAL_ALIGNMENT_LEFT, true)
	if not records.is_empty():
		var line: String
		if rush:
			var b := float(records.get("rush7_best", 0.0))
			line = "纪录　最多击破 %d　七战最快 %s　全破 %d 次" % [int(records.get("rush_cleared", 0)), u._time(b) if b > 0.0 else "—", int(records.get("rush7_wins", 0))]
		else:
			line = "纪录　最长 %s　最多清除 %d　三夜通关 %d 次" % [u._time(float(records.get("time", 0))), int(records.get("kills", 0)), int(records.get("wins", 0))]
		u._label(p, Rect2(34, 404, 552, 24), line, 14, Style.DIM)
	if not rush:
		_loadout(p, Rect2(34, 446, 552, 30))
	var again: Button = u.button(p, Rect2(34, 552, 180, 52), "重新组队" if u.latest.get("lan",false) else "再战", func(): u.restart_requested.emit(), "plate", 22)
	again.name = "Again"
	var home: Button = u.button(p, Rect2(240, 556, 180, 44), "回主菜单", func(): u.menu_requested.emit(), "line", 19)
	u.focus_loop([again, home])
	again.grab_focus()
