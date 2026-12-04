extends RefCounted

const Duels = preload("res://boss_duels.gd")
const Builds = preload("res://water_builds.gd")
const PRINT = preload("res://ui/station_sheets.gd")
const RouteSeal = preload("res://ui/route_seal.gd")
const PER_PAGE := 4

var u
var source := ""
var mode := ""
var selection := 0
var leaf := 0

func _init(host) -> void:
	u = host

func open(from: String, chosen: String) -> void:
	source = from
	mode = chosen
	selection = 0
	leaf = 0
	if from == "pause":
		if mode == "boss_rush":
			selection = clampi(int(u.latest.get("boss_index",1))-1,0,Duels.ROSTER.size()-1)
		else:
			var focus := Builds.primary(u.latest.get("build",{}))
			selection = maxi(Builds.ROUTES.find(focus),0)
	_draw_book()

func close() -> void:
	if source == "pause":
		u.show_pause()
	else:
		u.menu.show_help(u.return_page,mode)

func _browse(index: int, page: int) -> void:
	selection = index
	leaf = page
	_draw_book()

func _draw_book() -> void:
	u._clear("notebook",0.66)
	var boss := mode == "boss_rush"
	var paper: Control = u.sheets._surface(u.stage,Rect2(92,43,1096,630),"book")
	var stamps: Dictionary = u.latest.get("build",{}) if source=="pause" or u.return_page=="pause" and source=="help" and u.mode==mode else {}
	var routes := Builds.routes(stamps)
	var headings: Array[String] = []
	if boss:
		for enemy in Duels.ROSTER:
			headings.append(str(enemy.name))
	else:
		for route in routes:
			headings.append(str(route.name)+" · "+str(RouteSeal.ACTIONS[route.id]))
	u.sheets._label(paper,34,26,365,26,"七号泵站　／　"+("交手记录" if boss else "器材科"),16,PRINT.COPPER,true)
	u.sheets._label(paper,32,59,374,62,"首领招式簿" if boss else "水路改装图谱",39,PRINT.PALE,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	u.sheets._rule(paper,35,131,350,Color("#8a8468"))
	var focus: Button
	for i in headings.size():
		var box:=Rect2(38,142+42*i,345,37)
		var b: Button = u.sheets._action(paper,box,headings[i],_browse.bind(i,0),i==selection,false,"" if boss else str(Builds.ROUTES[i]))
		if i==selection:
			focus=b
	var title := headings[selection]
	var entry_list: Array = []
	if boss:
		entry_list = Duels.catalog(selection)
	else:
		for card in Builds.catalog(stamps):
			if card.route_id==Builds.ROUTES[selection]:
				entry_list.append(card)
	var note := "红叉 · 右键弹刀　蓝箭 · Shift 闪避\n白点 · 普通招。对照招谱连拆，收势时反击。" if boss else str(routes[selection].summary)
	if not boss and (source=="pause" or (source=="help" and u.return_page=="pause" and u.mode==mode)):
		note += "\n已装配 %d / %d" % [routes[selection].points,routes[selection].cap]
	u._paragraph(paper,Rect2(40,446 if boss else 412,345,102),note,18,PRINT.PALE)
	u.sheets._action(paper,Rect2(38,548,189,45),"返回",close,false,false)
	var heading_x:=478
	var ink: Color = PRINT.INK
	if not boss:
		var route_id: String=Builds.ROUTES[selection]
		u.route_seal(paper,Rect2(478,38,48,48),route_id,false)
		heading_x=540
		ink=RouteSeal.ink(route_id,false)
	u.sheets._label(paper,heading_x,31,1028-heading_x,61,title,32,ink,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	u.sheets._rule(paper,480,101,569,PRINT.FADED,2)
	var first := leaf*PER_PAGE
	for i in range(first,mini(first+PER_PAGE,entry_list.size())):
		var entry: Dictionary = entry_list[i]
		var y := 116+(i-first)*102
		var caption: String
		var detail: String
		var name: String
		if boss:
			name = str(entry.name)
			caption = "初段" if int(entry.phase)==1 else "二阶段"
			caption += "　／　%d 拍" % entry.pattern.size()
			detail = str(entry.tell)
		else:
			name = str(entry.title)
			caption = str(entry.tier)+"    "+("已装" if entry.is_owned else ("可装" if entry.available else "待解锁"))
			detail = str(entry.desc)
		u.sheets._label(paper,482,y,310,32,name,23,PRINT.INK,true,HORIZONTAL_ALIGNMENT_LEFT,true)
		u.sheets._label(paper,769,y,275,31,caption,16,PRINT.VERDIGRIS if boss else ink,true,HORIZONTAL_ALIGNMENT_RIGHT)
		if boss:
			u._paragraph(paper,Rect2(485,y+32,554,34),detail,16,PRINT.FADED)
			var score:=preload("res://ui/duel_score.gd").new()
			score.mouse_filter=Control.MOUSE_FILTER_IGNORE
			score.printed=true
			u._place(score,paper,Rect2(482,y+62,390,31))
			score.show_beats(entry.pattern,-1)
			u.sheets._label(paper,876,y+63,165,28,"收势 %.1f 秒" % float(entry.rest),15,PRINT.FADED,true,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			u._paragraph(paper,Rect2(485,y+33,554,44),detail,16,PRINT.FADED)
			u.sheets._label(paper,485,y+73,554,22,"条件　"+str(entry.get("requires","")),14,ink,true)
		u.sheets._rule(paper,483,y+95,560,Color("#93886b"))
	var pages := maxi(1,ceili(float(entry_list.size())/PER_PAGE))
	if pages>1:
		if leaf>0:
			u.sheets._action(paper,Rect2(480,548,134,43),"上一页",_browse.bind(selection,leaf-1),false,true)
		if leaf+1<pages:
			u.sheets._action(paper,Rect2(912,548,134,43),"下一页",_browse.bind(selection,leaf+1),false,true)
		u.sheets._label(paper,691,548,142,43,"%d / %d" % [leaf+1,pages],18,PRINT.FADED,true,HORIZONTAL_ALIGNMENT_CENTER)
	if is_instance_valid(focus):
		focus.grab_focus()
