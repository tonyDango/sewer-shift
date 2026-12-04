extends RefCounted

# The pause tag, issue ledger and shift receipt sit over the live station.
const COAL := Color("#212823")
const SOOT := Color("#171d19")
const PAPER := Color("#e6d8ae")
const PALE := Color("#f5e9c5")
const KRAFT := Color("#c9b88e")
const FADED := Color("#645e4b")
const COPPER := Color("#e7ab70")
const VERMILION := Color("#ac482f")
const VERDIGRIS := Color("#35675e")
const MUTED_LIGHT := Color("#cabfa0")
const INK := Color("#2c3029")

const RouteSeal = preload("res://ui/route_seal.gd")

var u
var preview_host: Control
var options_view: Array = []
var issue_rows: Array[Button] = []
var selected := -1

func _init(owner_ui) -> void:
	u = owner_ui

class PrintSurface extends Control:
	var form: String
	var ink: Color
	var deckle := PackedVector2Array()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _line(points: Array, c: Color, w: float = 1.0) -> void:
		draw_polyline(PackedVector2Array(points),c,w,true)

	func _paper_edge(w: float, h: float, tear_bottom: bool) -> PackedVector2Array:
		var outline := PackedVector2Array([Vector2(0,3),Vector2(w*0.32,1),Vector2(w*0.67,3),Vector2(w-3,0),Vector2(w,11),Vector2(w-2,h-8)])
		var rng := RandomNumberGenerator.new()
		rng.seed = 1937
		if tear_bottom:
			for j in 82:
				outline.append(Vector2(w-(j+1)*w/83.0,h-rng.randf_range(0,5)))
		else:
			outline.append(Vector2(w*0.44,h))
		outline.append(Vector2(3,h-1))
		outline.append(Vector2(0,h-12))
		return outline

	func _grain(bounds: Rect2, tint: Color, count: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4711+int(bounds.size.x)
		for i in count:
			var p := bounds.position+Vector2(rng.randf()*bounds.size.x,rng.randf()*bounds.size.y)
			var n := Vector2(rng.randf_range(0.6,3.6),rng.randf_range(-0.5,0.5))
			draw_line(p,p+n,tint,1.0,false)

	func _draw() -> void:
		var w:=size.x
		var h:=size.y
		match form:
			"tag":
				var silhouette:=PackedVector2Array([Vector2(0,34),Vector2(33,0),Vector2(w-31,0),Vector2(w,31),Vector2(w-1,h-8),Vector2(w-8,h),Vector2(8,h),Vector2(1,h-7)])
				var shadow:=silhouette.duplicate()
				for i in shadow.size(): shadow[i]+=Vector2(8,9)
				draw_colored_polygon(shadow,Color("#101612a1"))
				draw_colored_polygon(silhouette,Color("#26302a"))
				_line([Vector2(9,37),Vector2(36,9),Vector2(w-35,9),Vector2(w-9,35),Vector2(w-9,h-10),Vector2(10,h-10),Vector2(9,37)],Color("#7a785c"),1.6)
				_grain(Rect2(13,16,w-26,h-30),Color("#e4c9a225"),int(w*h/145))
				for x in [51.0,w-51.0]:
					var hole:=Vector2(x,28)
					draw_circle(hole,11,Color("#b7a077"))
					draw_circle(hole,7.5,Color("#0b1211"))
					for j in 7:
						var middle:=hole-Vector2(0,7+j*18)
						draw_rect(Rect2(middle-Vector2(3.5,8),Vector2(7,16)),Color("#322f29"),false,3)
						draw_line(middle-Vector2(2,7),middle+Vector2(-2,5),Color("#a09276"),1.6)
				for i in 18:
					var x:=13.0+i*24.0
					draw_colored_polygon(PackedVector2Array([Vector2(x,h-23),Vector2(x+9,h-23),Vector2(x+2,h-14),Vector2(x-5,h-14)]),Color("#a97b51"))
			"book":
				draw_colored_polygon(PackedVector2Array([Vector2(-9,3),Vector2(w+2,-6),Vector2(w+9,h+3),Vector2(w-4,h+13),Vector2(3,h+12)]),Color("#503d2b"))
				draw_rect(Rect2(0,4,w,h),Color("#a78d62"))
				draw_rect(Rect2(2,1,w-4,h-1),Color("#ded0a6"))
				var spine:=w*0.405
				draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(spine-9,5),Vector2(spine-9,h-4),Vector2(1,h-1)]),Color("#28362e"))
				draw_rect(Rect2(spine-9,5,10,h-9),Color("#6f6b52"))
				draw_rect(Rect2(spine+1,5,5,h-8),Color("#b29c74"))
				draw_line(Vector2(spine+8,3),Vector2(spine+8,h-1),Color("#f8eccb"),2)
				for y in [65.0,h*0.50,h-60]:
					draw_circle(Vector2(spine-17,y),6.0,Color("#151916"))
					draw_circle(Vector2(spine+18,y),5.5,Color("#7d725a"))
					draw_line(Vector2(spine-16,y+1),Vector2(spine+18,y-2),Color("#635970"),4.0,true)
					draw_line(Vector2(spine-16,y),Vector2(spine+17,y-3),Color("#b1a78a"),2.0,true)
				_grain(Rect2(8,8,spine-29,h-16),Color("#f0d9ac26"),800)
				_grain(Rect2(spine+24,8,w-spine-33,h-18),Color("#4b413320"),900)
				for j in 4:
					draw_line(Vector2(6,h+j*1.6),Vector2(w-7,h+j*1.6),Color("#7b6b51" if j%2 else "#bdac86"),1)
			"receipt","slip":
				deckle = _paper_edge(w,h,true)
				var back:=deckle.duplicate()
				for i in back.size(): back[i]+=Vector2(8,8)
				draw_colored_polygon(back,Color("#100f0dcc"))
				draw_colored_polygon(deckle,Color("#e5d6ae") if form=="receipt" else Color("#e8c999"))
				_grain(Rect2(6,7,w-12,h-15),Color("#62503d2c"),int(w*h/220))
				draw_line(Vector2(11,9),Vector2(w-10,7),Color("#f4e6bf"),1)
				if form=="receipt":
					var stub:=w-184
					for j in range(8,int(h)-8,10): draw_line(Vector2(stub,j),Vector2(stub,j+4),Color("#8b7856"),1.6)
					for yy in [13.0,h-12]:
						draw_arc(Vector2(stub,yy),6,0,TAU,20,Color("#958564"),1.4,true)
					for j in range(30,int(h)-20,30):
						draw_circle(Vector2(15,j),3,Color("#a78f67"))
				else:
					draw_rect(Rect2(0,9,w,8),Color("#9b5034"))
					draw_rect(Rect2(0,19,w,2),Color("#9b5034"))
			"stamp":
				var c:=ink
				var r:=minf(w,h)*0.45
				var at:=size*0.5
				draw_arc(at,r,0.01,TAU-0.04,80,c,3.2,true)
				draw_arc(at,r-5,0.11,TAU-0.08,80,c,1.6,true)
				for j in 32:
					var a:=TAU*j/32.0
					var axis:=Vector2.RIGHT.rotated(a)
					draw_line(at+axis*(r-9),at+axis*(r-6),c,1.2,true)
				draw_line(at+Vector2(-r*.67,-r*.31),at+Vector2(r*.67,-r*.31),c,1.5,true)
				draw_line(at+Vector2(-r*.67,r*.31),at+Vector2(r*.67,r*.31),c,1.5,true)

# The stock number doubles as the keyboard shortcut. Each row is one full-width hit target.
class PressButton extends Button:
	var paper_stock := true
	var main_action := false
	var option := false
	var selected := false

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for style in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
			add_theme_stylebox_override(style,StyleBoxEmpty.new())
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			add_theme_color_override(state,Color.TRANSPARENT)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var over:=is_hovered() or has_focus()
		var w:=size.x
		var h:=size.y
		var fill:=Color("#ddaf73") if main_action else Color("#17221d")
		if option:
			if selected or over:
				draw_rect(Rect2(Vector2.ZERO,size),Color("#7e693822"))
				draw_rect(Rect2(0,0,4,h-2),Color("#a04d32"))
			draw_line(Vector2(0,h-1),Vector2(w,h-1),Color("#938566"),1)
			if has_focus(): draw_rect(Rect2(3,4,w-7,h-8),Color("#786046"),false,1)
		else:
			if over or main_action:
				if over: fill=fill.lightened(0.12) if main_action else (Color("#554d3c") if paper_stock else Color("#394237"))
				var corners:=PackedVector2Array([Vector2(4,0),Vector2(w-12,0),Vector2(w,12),Vector2(w-3,h),Vector2(0,h),Vector2(0,6)])
				draw_colored_polygon(corners,fill)
				if over: draw_line(Vector2(7,h-3),Vector2(w-8,h-3),Color("#a9794c"),2.4)
			elif paper_stock:
				draw_rect(Rect2(0,h-2,w,1),Color("#8f7e5e"))
			else:
				draw_rect(Rect2(0,h-2,w,1),Color("#827c60"))
			if main_action:
				var v:=Vector2(w-26,h*0.5)
				var c:=Color("#3c352a")
				draw_line(v-Vector2(12,0),v+Vector2(3,0),c,2,true)
				draw_polyline(PackedVector2Array([v+Vector2(-3,-6),v+Vector2(3,0),v+Vector2(-3,6)]),c,2,true)

func _surface(holder: Control, box: Rect2, kind: String, color: Color = INK) -> PrintSurface:
	var p := PrintSurface.new()
	p.form=kind
	p.ink=color
	u._place(p,holder,box)
	return p

func _label(holder: Control, x: float,y: float,w: float,h: float, txt: String, px: int, color: Color, strong:=false, align:=HORIZONTAL_ALIGNMENT_LEFT, serif:=false) -> Label:
	var l:Label=u._label(holder,Rect2(x,y,w,h),txt,px,color,strong,align)
	if serif: l.add_theme_font_override("font",u.display_font)
	return l

func _action(parent: Control, box: Rect2, title: String, pressed_action: Callable, primary: bool, on_paper: bool, route_id: String = "") -> Button:
	var b:=PressButton.new()
	b.main_action=primary
	b.paper_stock=on_paper
	b.text=title
	b.accessibility_name=title
	u._place(b,parent,box)
	var normal:=INK if on_paper or primary else PALE
	var offset:=13
	if RouteSeal.INKS.has(route_id):
		var dark:=not primary and not on_paper
		u.route_seal(b,Rect2(8,(box.size.y-30)*0.5,30,30),route_id,dark)
		offset=49
		normal=RouteSeal.ink(route_id,dark)
	var label:=_label(b,offset,0,box.size.x-offset-16,box.size.y,title,19,normal,true)
	if not primary and on_paper:
		var brighten:=func(): label.add_theme_color_override("font_color",PALE)
		var restore:=func(): label.add_theme_color_override("font_color",PALE if b.has_focus() or b.is_hovered() else INK)
		b.mouse_entered.connect(brighten)
		b.focus_entered.connect(brighten)
		b.mouse_exited.connect(restore)
		b.focus_exited.connect(restore)
	b.pressed.connect(pressed_action)
	return b

func _rule(parent: Control,x:float,y:float,w:float,tint:Color,height:=1.0) -> void:
	u._rect(parent,Rect2(x,y,w,height),tint)

func _art(holder:Control, box:Rect2, key:String, tint:=Color.WHITE) -> void:
	u._print_art(holder,box,key,tint)

func show_pause() -> void:
	u._clear("pause",0.47)
	var rush:bool=u.mode=="boss_rush"
	var plate:=_surface(u.stage,Rect2(126,76,460,560),"tag")
	_plate_intro(plate,rush)
	var time:String=u._time(float(u.latest.get("time",0)))
	var stat: String
	if rush:
		stat="已破 %d / %d  首领" % [int(u.latest.get("boss_cleared",0)),int(u.latest.get("boss_total",u.DuelBook.ROSTER.size()))]
	else:
		stat="已清除 %d" % int(u.latest.get("kills",0))
	_label(plate,37,170,390,31,time+"    ／    "+stat,18,MUTED_LIGHT,true)
	var resume:=_action(plate,Rect2(37,226,386,57),"继续值守",func(): u.resume_requested.emit(),true,false)
	_action(plate,Rect2(37,301,185,46),"个性化整备",func(): u._show_settings("pause"),false,false)
	_action(plate,Rect2(237,301,186,46),"操作手册",func(): u._show_help("pause"),false,false)
	_action(plate,Rect2(37,354,386,42),"首领招式簿" if rush else "本局改装图谱",u.notebook.open.bind("pause",u.mode),false,false)
	_action(plate,Rect2(37,406,185,45),"重新开始",func(): u._confirm_leave(true),false,false)
	_action(plate,Rect2(237,406,186,45),"返回主菜单",func(): u._confirm_leave(false),false,false)
	_label(plate,39,490,345,28,"Esc  继续值守",15,MUTED_LIGHT)
	resume.grab_focus()

func _plate_intro(plate:Control,rush:bool) -> void:
	_label(plate,37,63,280,28,"七号泵站　／　"+("首领连战" if rush else "水枪值守"),16,COPPER,true)
	_label(plate,34,95,312,68,"暂停值守",47,PALE,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	_art(plate,Rect2(321,70,106,96),"plungers" if rush else "valve",Color("#fff8dba9"))
	_rule(plate,37,166,385,Color("#a99a73"))

func confirm_leave(again: bool) -> void:
	u._clear("confirm",0.62)
	var slip:=_surface(u.stage,Rect2(329,194,622,332),"slip")
	slip.pivot_offset=slip.size*0.5
	slip.rotation=deg_to_rad(-1.0)
	_label(slip,34,44,505,28,"七号泵站　／　中止值班",16,VERMILION,true)
	_label(slip,32,84,558,60,"重新开始这一班？" if again else "现在结束本班？",39,INK,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	u._paragraph(slip,Rect2(35,159,552,49),"本局进度会结束，整备设置会保留。",19,FADED)
	_rule(slip,35,217,551,Color("#9b8968"))
	var safe:=_action(slip,Rect2(35,241,245,49),"继续本局",func(): u.resume_requested.emit(),true,true)
	var leave:=func():
		if again: u.restart_requested.emit()
		else: u.menu_requested.emit()
	_action(slip,Rect2(308,241,277,49),"重新开始" if again else "返回主菜单",leave,false,true)
	safe.grab_focus()

# Small stamp cuts identify individual components even when they use the same family plate.
class SpareMark extends Control:
	var part: String
	var tint := Color("#57543d")

	func wire(coords: Array, width: float = 2.2) -> void:
		draw_polyline(PackedVector2Array(coords),tint,width,true)

	func pipe(a: Vector2,b: Vector2,width: float = 8.0) -> void:
		var wall:=(b-a).orthogonal().normalized()*width*0.5
		wire([a-wall,b-wall,b+wall,a+wall,a-wall],1.8)

	func ring(at: Vector2, radius: float, width: float = 2.0) -> void:
		draw_arc(at,radius,0,TAU,32,tint,width,true)
	
	func _draw() -> void:
		draw_set_transform(Vector2(1,1),0.0,Vector2.ONE*(minf(size.x,size.y)-2)/50.0)
		var mid:=Vector2(25,25)
		match part:
			"valve":
				ring(mid,16,2.5)
				ring(mid,5)
				for i in 5:
					var axis:=Vector2.UP.rotated(TAU*i/5.0)
					wire([mid+axis*5,mid+axis*16],3)
			"tank":
				wire([Vector2(11,13),Vector2(16,8),Vector2(35,8),Vector2(40,13),Vector2(40,36),Vector2(35,42),Vector2(15,42),Vector2(11,36),Vector2(11,13)])
				wire([Vector2(15,18),Vector2(36,18),Vector2(36,34),Vector2(15,34),Vector2(15,18)],1.5)
				wire([Vector2(15,25),Vector2(19,24),Vector2(23,26),Vector2(29,24),Vector2(36,25)],1.8)
			"charge","capacitor","gauge":
				ring(mid,17); ring(mid,12,1.5)
				wire([mid,Vector2(34,16)],3)
				for i in 5:
					var n:=Vector2.LEFT.rotated(PI*i/4.0)
					wire([mid+n*8,mid+n*10.5],1.4)
			"speed":
				wire([Vector2(10,10),Vector2(28,10),Vector2(28,26),Vector2(35,29),Vector2(42,33),Vector2(42,39),Vector2(9,39),Vector2(9,28),Vector2(10,10)])
				wire([Vector2(10,34),Vector2(18,32),Vector2(24,34),Vector2(40,34)],1.8)
				for i in 3: wire([Vector2(20,14+i*4),Vector2(27,14+i*4)],1.8)
			"vital","patch":
				wire([Vector2(11,9),Vector2(19,7),Vector2(23,12),Vector2(28,12),Vector2(32,7),Vector2(40,10),Vector2(36,21),Vector2(38,40),Vector2(13,41),Vector2(14,22),Vector2(11,9)])
				wire([Vector2(24,13),Vector2(24,39)],1.6)
				for pt in [Vector2(18,21),Vector2(31,21),Vector2(18,35),Vector2(32,35)]: draw_circle(pt,1.8,tint)
			"repair":
				wire([Vector2(8,18),Vector2(41,18),Vector2(41,38),Vector2(8,38),Vector2(8,18)])
				wire([Vector2(18,16),Vector2(18,11),Vector2(30,11),Vector2(30,16)])
				wire([Vector2(19,28),Vector2(31,28)],3)
				wire([Vector2(25,22),Vector2(25,34)],3)
			"nozzle","skill","gun":
				pipe(Vector2(8,34),Vector2(28,21),10)
				wire([Vector2(24,19),Vector2(35,10),Vector2(41,19),Vector2(30,25)],2)
				for i in 3: wire([Vector2(34+i*3,8+i*3),Vector2(38+i*3,5+i*3)],1.7)
			"cadence","tempo":
				pipe(Vector2(7,34),Vector2(41,14),3)
				for i in 5:
					var x:=8+i*6
					var y:=30-i*3
					wire([Vector2(x,y+6),Vector2(x+1,y-6),Vector2(x+5,y+3)],1.9)
			"filter","reach":
				pipe(Vector2(7,35),Vector2(41,14),8)
				pipe(Vector2(17,29),Vector2(30,21),14)
				wire([Vector2(17,23),Vector2(23,33)],1.5)
				wire([Vector2(23,19),Vector2(29,29)],1.5)
			"blades","blast","crush":
				wire([Vector2(10,38),Vector2(28,19)],3.4)
				wire([Vector2(18,16),Vector2(23,14),Vector2(31,15),Vector2(35,20),Vector2(37,29),Vector2(18,16)])
				if part!="crush":
					wire([Vector2(15,13),Vector2(20,10),Vector2(30,11)],1.6)
					wire([Vector2(33,13),Vector2(39,17),Vector2(41,23)],1.6)
			"magnet":
				ring(Vector2(22,25),13)
				for i in 4:
					var n:=Vector2.RIGHT.rotated(TAU*i/4.0)
					wire([Vector2(22,25)+n*3,Vector2(22,25)+n*9+n.orthogonal()*2],2)
				wire([Vector2(24,12),Vector2(38,12),Vector2(38,20),Vector2(35,20)])
				wire([Vector2(22,38),Vector2(10,38),Vector2(10,34)])
			"rim":
				ring(mid,17);ring(mid,8)
				for i in 6:
					draw_circle(mid+Vector2.RIGHT.rotated(TAU*i/6.0)*12,1.55,tint)
			_:
				pipe(Vector2(11,37),Vector2(30,19),7)
				pipe(Vector2(24,22),Vector2(37,10),13)
				for i in 3:
					wire([Vector2(24+i*3,17-i*3),Vector2(32+i*3,25-i*3)],1.4)

func _art_key(id: String) -> String:
	if id in ["vital","patch","speed","repair"]: return "wrench"
	if id in ["charge","capacitor","cadence","tempo"]: return "gauge"
	if id in ["tank","filter","magnet","rim"]: return "valve"
	if id in ["crush","blades","blast","reach"]: return "plungers"
	return "gun" if u.mode=="shooter" else "plungers"

func show_upgrades(options: Array) -> void:
	u._clear("upgrade",0.49)
	u.upgrade_keys.clear()
	options_view=options.slice(0,3)
	issue_rows.clear()
	selected=-1
	var book:=_surface(u.stage,Rect2(110,86,1060,541),"book")
	book.pivot_offset=book.size*0.5
	book.rotation=deg_to_rad(-0.7)
	_label(book,31,26,356,25,"七号泵站　／　器材领用",16,COPPER,true)
	_label(book,28,58,362,62,"现场改装",46,PALE,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	_rule(book,32,128,355,Color("#917e61"))
	preview_host=Control.new()
	preview_host.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u._place(preview_host,book,Rect2(30,138,357,333))
	_label(book,33,478,350,33,"主喷头三选一，辅助回路可以混装。" if u.mode=="shooter" else "装配后，改装效果持续至本局结束。",16,MUTED_LIGHT)
	_label(book,462,29,380,59,"签领一项配件",34,INK,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	_label(book,847,43,180,31,"数字键或点击领取",15,FADED,true,HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(book,465,97,560,Color("#635b46"),2)
	for i in options_view.size():
		var o:Dictionary=options_view[i]
		var key:=str(o.get("id",""))
		u.upgrade_keys.append(key)
		var row:=PressButton.new()
		row.option=true
		row.text=str(o.get("title","改装"))
		row.accessibility_name="%d　%s　%s" % [i+1,row.text,str(o.get("desc",""))]
		row.name="IssueOption%d"%(i+1)
		u._place(row,book,Rect2(464,108+i*128,560,126))
		issue_rows.append(row)
		_label(row,13,12,30,38,"%d"%(i+1),24,VERMILION,true,HORIZONTAL_ALIGNMENT_CENTER,true)
		var route_id:=str(o.get("route_id",""))
		if RouteSeal.INKS.has(route_id):
			u.route_seal(row,Rect2(10,58,40,40),route_id,false)
		else:
			var mark:=SpareMark.new()
			mark.part=key
			mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
			u._place(mark,row,Rect2(9,57,40,40))
		_label(row,65,11,328,43,row.text,24,RouteSeal.ink(route_id,false) if RouteSeal.INKS.has(route_id) else INK,true,HORIZONTAL_ALIGNMENT_LEFT,true)
		_label(row,398,15,143,31,(str(o.route)+" · "+str(o.tier)) if o.has("route_id") else str(o.get("tag","")),15,RouteSeal.ink(route_id,false) if RouteSeal.INKS.has(route_id) else VERDIGRIS,true,HORIZONTAL_ALIGNMENT_RIGHT)
		u._paragraph(row,Rect2(65,61,470,60),str(o.get("desc","")),17,FADED)
		row.pressed.connect(u._choose.bind(key))
		row.focus_entered.connect(_preview.bind(i))
		row.mouse_entered.connect(row.grab_focus)
		row.mouse_entered.connect(_preview.bind(i))
	if not issue_rows.is_empty():
		_preview(0)
		issue_rows[0].grab_focus()

func _preview(index: int) -> void:
	if u.page!="upgrade" or not is_instance_valid(preview_host) or selected==index or index>=options_view.size(): return
	selected=index
	for i in issue_rows.size():
		var row:=issue_rows[i] as PressButton
		row.selected=i==index
		row.queue_redraw()
	for n in preview_host.get_children():
		preview_host.remove_child(n)
		n.queue_free()
	var option: Dictionary = options_view[index]
	if option.has("route_id"):
		_preview_route(option)
		return
	var key:=str(option.get("id",""))
	_art(preview_host,Rect2(11,4,337,224),_art_key(key))
	var build_mask:Dictionary=u.latest.get("build",{})
	var owned:=int(build_mask.get(key,0))
	_label(preview_host,4,235,345,46,str(options_view[index].get("title","配件")),28,PALE,true,HORIZONTAL_ALIGNMENT_CENTER,true)
	_label(preview_host,4,286,345,30,"初次装配" if owned==0 else "已装配 %d 层"%owned,15,COPPER,true,HORIZONTAL_ALIGNMENT_CENTER)

func _seal(stub:Control, rect:Rect2, word:String, tint:Color) -> void:
	var seal:=_surface(stub,rect,"stamp",tint)
	seal.pivot_offset=seal.size*0.5
	seal.rotation=deg_to_rad(-11)
	var h:=rect.size.y
	_label(seal,3,h*0.41-6,rect.size.x-6,h*0.24+6,word,23,tint,true,HORIZONTAL_ALIGNMENT_CENTER,true)
	_label(seal,3,h*0.21,rect.size.x-6,h*0.15,"排 水",10,tint,true,HORIZONTAL_ALIGNMENT_CENTER)
	_label(seal,3,h*0.68-1,rect.size.x-6,h*0.15,"七 站",10,tint,true,HORIZONTAL_ALIGNMENT_CENTER)

func show_result(won: bool, s: Dictionary) -> void:
	u.latest=s.duplicate()
	u._clear("result",0.56)
	var rush:bool=u.mode=="boss_rush"
	var tint:=VERDIGRIS if won else VERMILION
	var paper:=_surface(u.stage,Rect2(212,72,862,505),"receipt")
	paper.pivot_offset=paper.size*0.5
	paper.rotation=deg_to_rad(-1.1)
	_label(paper,45,24,590,37,"七号泵站　／　"+("首领连战" if rush else "水枪值守")+"交班回执",18,FADED,true)
	_rule(paper,45,69,602,INK,2)
	var headline:=("首领全破" if won else "连战中断") if rush else ("泵站守住了" if won else "泵站失守")
	_label(paper,43,78,603,83,headline,52,tint,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	var stamp_time:String=u._time(float(s.get("time",0)))
	_label(paper,46,186,188,30,"挑战用时" if rush else "本班值守时间",18,FADED,true)
	var elapsed:=_label(paper,44,216,216,65,stamp_time,43,INK,true)
	elapsed.add_theme_font_override("font",u.mono)
	var metric_names:Array
	var metric_values:Array
	if rush:
		metric_names=["击破首领","成功处决","完美弹刀","完美闪避"]
		metric_values=["%d / %d"%[int(s.get("boss_cleared",0)),int(s.get("boss_total",u.DuelBook.ROSTER.size()))],str(int(s.get("deathblows",0))),str(int(s.get("parries",0))),str(int(s.get("perfect_dodges",0)))]
	else:
		metric_names=["清除数量","值勤等级","发射水弹","完美闪避"]
		metric_values=[str(int(s.get("kills",0))),str(int(s.get("level",1))),str(int(s.get("water_shots",0))),str(int(s.get("perfect_dodges",0)))]
	for i in metric_names.size():
		var y:=169+i*42
		_label(paper,279,y,215,32,metric_names[i],18,INK)
		var n:=_label(paper,499,y,147,32,metric_values[i],22,INK,true,HORIZONTAL_ALIGNMENT_RIGHT)
		n.add_theme_font_override("font",u.mono)
		_rule(paper,279,y+36,367,Color("#b3a380"))
	_rule(paper,45,359,602,INK,2)
	var records:Dictionary=s.get("records",{})
	if not records.is_empty():
		_label(paper,46,371,500,25,"历次值勤记录",15,FADED,true)
		var captions:Array
		var values:Array
		if rush:
			var best:=float(records.get("rush7_best",0.0))
			captions=["最多击破","七战最快","七战全破"]
			values=["%d / %d"%[int(records.get("rush_cleared",0)),int(s.get("boss_total",u.DuelBook.ROSTER.size()))],u._time(best) if best>0.0 else "—",str(int(records.get("rush7_wins",0)))]
		else:
			captions=["最长值守","最高击杀","累计通关"]
			values=[u._time(float(records.get("time",0))),str(int(records.get("kills",0))),str(int(records.get("wins",0)))]
		for j in 3:
			var col:=46+j*202
			_label(paper,col,405,186,24,captions[j],16,FADED)
			_label(paper,col,432,186,37,values[j],25,INK,true)
	_label(paper,690,30,157,29,"留  存  联",16,FADED,true,HORIZONTAL_ALIGNMENT_CENTER)
	_art(paper,Rect2(702,91,134,157),"king" if rush else "valve",Color("#b6a07fcb"))
	_seal(paper,Rect2(702,263,134,134),"验讫" if won else "报损",tint)
	_label(paper,687,432,163,38,"排水署值勤档案",14,FADED,true,HORIZONTAL_ALIGNMENT_CENTER)
	var again:=_action(u.stage,Rect2(332,599,314,56),"再战首领" if rush else "再值一班",func(): u.restart_requested.emit(),true,false)
	_action(u.stage,Rect2(673,599,257,56),"返回主菜单",func(): u.menu_requested.emit(),false,false)
	again.grab_focus()

func _preview_route(option: Dictionary) -> void:
	var route: Dictionary = {}
	for candidate in u.latest.get("water_routes", []):
		if candidate.id == option.route_id:
			route = candidate
			break
	var id:=str(option.route_id)
	if id in ["bore","ember","frost"]:
		var cut:=NozzlePrint.new()
		cut.route=id
		cut.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u._place(cut,preview_host,Rect2(6,4,340,105))
	else:
		_art(preview_host,Rect2(20,-4,317,128),str(option.get("art","wrench")))
	if RouteSeal.INKS.has(id):
		u.route_seal(preview_host,Rect2(9,125,37,37),id,true)
		_label(preview_host,57,121,294,48,str(option.route)+" · "+str(RouteSeal.ACTIONS[id]),26,RouteSeal.ink(id,true),true,HORIZONTAL_ALIGNMENT_LEFT,true)
	else:
		_label(preview_host,4,121,345,48,str(option.route)+"  /  "+str(option.tier),29,PALE,true,HORIZONTAL_ALIGNMENT_CENTER,true)
	if route.is_empty():
		u._paragraph(preview_host,Rect2(12,186,330,83),str(option.desc),18,MUTED_LIGHT)
		return
	_label(preview_host,8,176,328,30,"本局装配   %d / %d" % [route.points,route.cap],17,COPPER,true)
	_rule(preview_host,8,213,326,Color("#79806b"))
	u._paragraph(preview_host,Rect2(8,226,334,53),str(route.summary),17,PALE)
	var needs:=str(option.get("requires",""))
	u._paragraph(preview_host,Rect2(8,286,334,49),"条件　"+needs if not needs.is_empty() else str(route.next),15,MUTED_LIGHT)

class NozzlePrint extends Control:
	var route := "bore"

	func _draw() -> void:
		var ink:=RouteSeal.ink(route,true)
		var faint:=Color(ink,0.24)
		var center:=Vector2(0,58)
		for x in range(12,333,16):
			draw_line(Vector2(x,13),Vector2(x,17 if x%32==12 else 20),faint,1)
		draw_line(Vector2(10,14),Vector2(332,14),faint,1.0)
		draw_rect(Rect2(10,43,68,27),Color("#192823"))
		draw_rect(Rect2(10,43,68,27),ink,false,2)
		for x in [17,24,31,38]:
			draw_line(Vector2(x,47),Vector2(x,66),faint,2)
		draw_rect(Rect2(75,49,20,16),ink,false,2)
		draw_line(Vector2(14,76),Vector2(52,76),faint,2)
		var muzzle:=center+Vector2(96,0)
		match route:
			"bore":
				for x in [157,217,275]:
					draw_arc(center+Vector2(x,0),13,-PI,PI,32,faint,2,true)
				draw_line(muzzle,center+Vector2(313,0),ink,3.5,true)
				draw_polyline(PackedVector2Array([Vector2(301,51),Vector2(316,58),Vector2(301,65)]),ink,2,true)
			"ember":
				for side in [-1,1]:
					draw_line(muzzle,Vector2(292,58+side*36),faint,1.8,true)
				for j in range(-2,3):
					var points:=PackedVector2Array([muzzle])
					for k in range(1,28):
						var t:=k/27.0
						points.append(muzzle+Vector2((188.0-absf(j)*17.0)*t,t*j*13+sin(t*16+j)*t*5))
					draw_polyline(points,ink,2.4 if j==0 else 1.6,true)
			"frost":
				for i in 6:
					var x:=116+i*28
					var y:=58 if i<3 else 58-(i-2)*8
					var p:=Vector2(x,y)
					draw_colored_polygon(PackedVector2Array([p+Vector2(-9,0),p+Vector2(0,-3),p+Vector2(12,0),p+Vector2(0,3)]),ink)
				for i in 7:
					var dir:=Vector2.RIGHT.rotated(-1.15+i*.32)
					draw_line(Vector2(271,36)+dir*7,Vector2(271,36)+dir*(15+i%3*5),ink,1.8,true)
