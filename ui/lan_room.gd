extends RefCounted
var address:LineEdit
var status:Label
var message:=""
var typed:=""

func draw(lan) -> void:
	var u=lan.game.ui
	if is_instance_valid(address) and address.is_inside_tree(): typed=address.text
	u._clear("lan",.82)
	var panel:Control=u.panel(u.stage,Rect2(220,52,840,620),"联机泵站")
	var online:bool=lan.peer!=null
	var title:="房间内  %d / 4" % lan.roster.size() if online else "水枪生存　·　局域网"
	u._label(panel,Rect2(48,99,730,44),title,26,u.Style.CREAM,true)
	if online:
		var network_line:String="房主地址　"+lan.local_addresses() if lan.hosting else "正在连接房主…" if lan.roster.is_empty() else "等待房主开始"
		u._label(panel,Rect2(48,161,745,38),network_line,19,u.Style.BONE)
		for member in lan.roster.values():
			var slot:int=member.slot
			u._label(panel,Rect2(52,222+57*(slot-1),620,45),"P%d　%s"%[slot,"房主" if slot==1 else "队员"],22,u.Style.CREAM,true)
		u._label(panel,Rect2(400,210,345,38),"试试元素搭配",21,u.Style.CREAM,true)
		for i in 3:
			u._label(panel,Rect2(400,257+i*44,365,34),["水 ＋ 雷　感电跳向附近敌人","火 ＋ 冰　融化放大这次伤害","水 ＋ 冰　冻结争取救援时间"][i],17,u.Style.BONE)
		if lan.hosting:
			var launch:Button=u.button(panel,Rect2(507,505,262,63),"全员出勤",lan.launch,"plate",25)
			launch.disabled=lan.roster.size()<2
	else:
		address=LineEdit.new()
		address.placeholder_text="房主的 IPv4 地址"
		address.text=typed
		address.add_theme_font_override("font",u.regular)
		address.add_theme_font_size_override("font_size",21)
		u._place(address,panel,Rect2(48,218,475,56))
		u.button(panel,Rect2(550,216,222,59),"加入房间",func(): lan.join(address.text.strip_edges()),"plate",22)
		address.text_submitted.connect(func(value:String): lan.join(value.strip_edges()))
		u.button(panel,Rect2(48,325,260,63),"创建房间",lan.host,"plate",23)
	status=u._label(panel,Rect2(48,442,730,47),message,18,u.Style.BONE)
	u.button(panel,Rect2(42,510,205,51),"离开房间" if online else "返回",lan.back,"line",20)
