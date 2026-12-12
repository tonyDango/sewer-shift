extends RefCounted
var field:LineEdit
var status:Label
var message:=""
var typed:=""

func draw(lan) -> void:
	var u=lan.game.ui
	u._clear("lan",.82)
	var panel:Control=u.panel(u.stage,Rect2(220,52,840,620),"联机泵站")
	var online:bool=lan.peer!=null or lan.searching
	var title:="房间内  %d / 4" % lan.roster.size() if online and not lan.roster.is_empty() else "水枪生存　·　局域网"
	u._label(panel,Rect2(48,99,730,44),title,26,u.Style.CREAM)
	if online:
		u._rect(panel,Rect2(51,164,349,78),u.Style.INK)
		u._rect(panel,Rect2(46,159,349,78),u.Style.BRASS)
		u.title(panel,Rect2(46,159,349,78),"房间号  "+lan.room_code,33,u.Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
		var hint:="等待房主开始"
		if lan.roster.is_empty(): hint="正在搜索房间…" if lan.searching else "正在连接房主…"
		if lan.hosting:
			var copy:=func():
				DisplayServer.clipboard_set(lan.room_code)
				status.text="房间号已复制"
			u.button(panel,Rect2(420,169,167,58),"复制号码",copy,"line",21)
		else:
			u._label(panel,Rect2(421,159,370,78),hint,22,u.Style.CREAM)
		for member in lan.roster.values():
			var slot:int=member.slot
			u._label(panel,Rect2(53,263+45*(slot-1),315,41),"P%d　%s"%[slot,"房主" if slot==1 else "队员"],22,lan.TINTS[slot-1])
		u.title(panel,Rect2(421,268,345,38),"倒地救援",22,u.Style.BRASS)
		for i in 3:
			u._label(panel,Rect2(421,314+i*40,370,36),["靠近倒地队友，瞄准后开火","打空救援条，队友就能复活","全队倒地则挑战失败"][i],18,u.Style.BONE)
		if lan.hosting:
			var launch:Button=u.button(panel,Rect2(507,505,262,63),"全员出勤",lan.launch,"plate",25)
			launch.disabled=lan.roster.size()<2
	else:
		u.button(panel,Rect2(48,166,260,63),"创建房间",lan.host,"plate",23)
		u._label(panel,Rect2(347,166,449,63),"同一局域网，支持 2 到 4 人",19,u.Style.BONE)
		u._rect(panel,Rect2(48,266,721,2),u.Style.BONE.darkened(.56))
		u.title(panel,Rect2(48,285,570,43),"输入房间号",22,u.Style.BRASS)
		field=LineEdit.new()
		field.placeholder_text="6 位数字"
		field.text=typed
		field.alignment=HORIZONTAL_ALIGNMENT_CENTER
		field.max_length=6
		field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
		field.add_theme_font_override("font",u.Style.FACE)
		field.add_theme_font_size_override("font_size",26)
		var inset:=StyleBoxFlat.new()
		inset.bg_color=u.Style.INK
		inset.set_corner_radius_all(9)
		field.add_theme_stylebox_override("normal",inset)
		var border:=inset.duplicate() as StyleBoxFlat
		border.draw_center=false
		border.border_color=u.Style.BRASS
		border.set_border_width_all(3)
		field.add_theme_stylebox_override("focus",border)
		u._place(field,panel,Rect2(48,347,440,65))
		u.button(panel,Rect2(519,346,250,65),"加入房间",func(): lan.join(field.text),"plate",23)
		field.text_changed.connect(func(value:String): typed=value)
		field.text_submitted.connect(lan.join)
		field.grab_focus()
		field.select_all()
	status=u._label(panel,Rect2(48,444,738,46),message,18,u.Style.BRASS)
	u.button(panel,Rect2(42,510,205,51),("取消" if lan.roster.is_empty() else "离开房间") if online else "返回",lan.back,"line",20)
