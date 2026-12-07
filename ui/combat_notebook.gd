extends RefCounted

# Combat notes: the six water circuits, or the seven bosses' fixed chains.
const Duels = preload("res://boss_duels.gd")
const Builds = preload("res://water_builds.gd")
const Style = preload("res://ui/pump_style.gd")
const RouteSeal = preload("res://ui/route_seal.gd")
const PER_PAGE := 5

var u
var source := ""
var mode := ""
var selection := 0
var leaf := 0
var show_chart:=true

func _init(host) -> void:
	u = host

func open(from: String, chosen: String) -> void:
	source = from
	mode = chosen
	selection = 0
	leaf = 0
	if from == "pause":
		if mode == "boss_rush":
			selection = clampi(int(u.latest.get("boss_index", 1)) - 1, 0, Duels.ROSTER.size() - 1)
		else:
			var focus := Builds.primary(u.latest.get("build", {}))
			selection = maxi(Builds.ROUTES.find(focus), 0)
	_draw_book()

func close() -> void:
	if source == "pause":
		u.show_pause()
	else:
		u.menu.show_help(u.return_page, mode)

func _browse(index: int, page: int) -> void:
	selection = index
	leaf = page
	_draw_book()

func toggle_chart() -> void:
	show_chart=not show_chart
	leaf=0
	_draw_book()

func _draw_book() -> void:
	u._clear("notebook", 0.62)
	var boss := mode == "boss_rush"
	var in_run: bool = source == "pause" or (u.return_page == "pause" and u.mode == mode)
	var stamps: Dictionary = u.latest.get("build", {}) if in_run else {}
	var routes := Builds.routes(stamps)
	var p: Control = u.panel(u.stage, Rect2(46, 44, 1188, 632), "首领招式簿" if boss else "改装图谱")
	var focus: Button
	var items: Array = []
	var count: int = Duels.ROSTER.size() if boss else routes.size()
	for i in count:
		var label_text: String = str(Duels.ROSTER[i].name) if boss else str(routes[i].name)
		var hint := ""
		if not boss and in_run:
			hint = ""
		var b: Button = u.button(p, Rect2(34,110+50*i,300,44) if boss else Rect2(30+(i/6)*170,110+(i%6)*51,164,45), label_text, _browse.bind(i, 0), "line", 18, i == selection, hint)
		if not boss:
			b.leading_inset = 33
			u.route_seal(b, Rect2(0, 6, 32, 32), str(Builds.ROUTES[i]))
		items.append(b)
		if i == selection:
			focus = b
	if not boss:
		var toggle:Button=u.button(p,Rect2(179,564,165,46),"全部卡片" if show_chart else "查看分支",toggle_chart,"plate",18)
		items.append(toggle)
		if show_chart:
			var chart:=preload("res://ui/branch_chart.gd").new()
			u._place(chart,p,Rect2(383,119,768,430))
			chart.configure(u,Builds.ROUTES[selection],stamps,int(u.latest.get("level",1)) if in_run else 99,items)
			var close_book:Button=u.button(p,Rect2(34,566,155,42),"返回",close,"line",18)
			items.append(close_book)
			u.focus_loop(items)
			if focus: focus.grab_focus()
			return
	var entry_list: Array = []
	if boss:
		entry_list = Duels.catalog(selection)
	else:
		for card in Builds.catalog(stamps,int(u.latest.get("level",1)) if in_run else 99):
			if card.route_id == Builds.ROUTES[selection]:
				entry_list.append(card)
	var note := "红 · 右键弹刀　蓝 · Shift 闪避　白 · 普通招" if boss else str(routes[selection].summary)
	u._paragraph(p, Rect2(34, 470, 300, 80), note, 15, Style.DIM)
	var back: Button = u.button(p, Rect2(34, 566, 160, 42), "返回", close, "line", 18)
	items.append(back)
	var x0 := 380.0
	var ink := Style.CREAM
	var heading: String = str(Duels.ROSTER[selection].name) if boss else "%s · %s" % [routes[selection].name, RouteSeal.ACTIONS[Builds.ROUTES[selection]]]
	if not boss:
		ink = RouteSeal.ink(str(Builds.ROUTES[selection]), true)
	u.title(p, Rect2(x0, 104, 760, 40), heading, 26, ink)
	var first := leaf * PER_PAGE
	for i in range(first, mini(first + PER_PAGE, entry_list.size())):
		var entry: Dictionary = entry_list[i]
		var y := 156.0 + (i - first) * 80.0
		if boss:
			u._label(p, Rect2(x0, y, 420, 28), str(entry.name), 18, Style.CREAM, true)
			u._label(p, Rect2(x0 + 430, y, 330, 28), ("一阶段" if int(entry.phase) == 1 else "二阶段") + "　%d 拍　收势 %.1f 秒" % [entry.pattern.size(), float(entry.rest)], 13, Style.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT)
			var score := preload("res://ui/duel_score.gd").new()
			score.mouse_filter = Control.MOUSE_FILTER_IGNORE
			score.printed = true
			u._place(score, p, Rect2(x0, y + 30, 420, 30))
			score.show_beats(entry.pattern, -1)
			var tell: Label = u._label(p, Rect2(x0 + 430, y + 30, 330, 30), str(entry.tell), 13, Style.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT)
			tell.clip_text = true
			tell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			var state := "已装" if entry.is_owned else ("可装" if entry.available else "")
			u._label(p, Rect2(x0, y, 420, 28), str(entry.title), 18, Style.CREAM if entry.is_owned or not in_run else Style.BONE, true)
			u._label(p, Rect2(x0 + 430, y, 330, 28), str(entry.tier) + ("　" + state if not state.is_empty() and in_run else ""), 13, ink if entry.is_owned else Style.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT)
			u._label(p, Rect2(x0, y + 28, 760, 24), str(entry.desc), 15, Style.BONE)
			var needs := str(entry.get("requires", ""))
			if not needs.is_empty():
				u._label(p, Rect2(x0, y + 50, 760, 20), "前置　" + needs, 12, Style.FAINT)
		u.rule(p, Rect2(x0, y + 70, 760, 10), false, Color("#2e3a35"))
	var pages := maxi(1, ceili(float(entry_list.size()) / PER_PAGE))
	if pages > 1:
		if leaf > 0:
			items.append(u.button(p, Rect2(x0, 566, 120, 42), "上一页", _browse.bind(selection, leaf - 1), "line", 17))
		u._label(p, Rect2(x0 + 320, 566, 120, 42), "%d / %d" % [leaf + 1, pages], 15, Style.DIM, false, HORIZONTAL_ALIGNMENT_CENTER, true)
		if leaf + 1 < pages:
			items.append(u.button(p, Rect2(x0 + 640, 566, 120, 42), "下一页", _browse.bind(selection, leaf + 1), "line", 17))
	u.focus_loop(items)
	if is_instance_valid(focus):
		focus.grab_focus()
