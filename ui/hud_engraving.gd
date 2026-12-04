extends Control

# Canvas reliefs use local coordinates so the engraved parts scale with the HUD.
const SOOT := Color("#171a18")
const BLACK := Color("#10110f")
const IRON := Color("#393931")
const BRONZE := Color("#936e46")
const RIM := Color("#ceaa73")
const PAPER := Color("#efe0b7")
const FADED := Color("#ad9e7f")
const RED := Color("#e86643")
const AQUA := Color("#77cec1")

var part := ""
var ratio := 1.0
var accent := AQUA
var warm := false
var melee := false
var steps := 0
var idx := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func update_state(value: float, tint: Color, lit := false) -> void:
	var next := clampf(value,0,1)
	if not is_equal_approx(next,ratio) or accent!=tint or warm!=lit:
		ratio = next
		accent = tint
		warm = lit
		queue_redraw()

func poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),color)

func line(p: Array, color: Color, width := 1.0) -> void:
	draw_polyline(PackedVector2Array(p),color,width,true)

func arc(c: Vector2, r: float, a: float, b: float, color: Color, width: float) -> void:
	draw_arc(c,r,deg_to_rad(a),deg_to_rad(b),maxi(6,ceili(absf(b-a)/5.0)),color,width,true)

func bolt(c: Vector2,r: float=2.0) -> void:
	draw_circle(c+Vector2(0,1),r+1,BLACK,true,-1,true)
	draw_circle(c,r,RIM,true,-1,true)
	draw_line(c+Vector2(-r*0.72,r*0.35),c+Vector2(r*0.72,-r*0.35),IRON,1.1,true)

func drop(c: Vector2,s: float,col: Color) -> void:
	var points := PackedVector2Array()
	for v in [Vector2(0,-1.03),Vector2(0.20,-0.64),Vector2(0.56,-0.16),Vector2(0.67,0.16),Vector2(0.62,0.49),Vector2(0.39,0.76),Vector2(0.03,0.88),Vector2(-0.31,0.83),Vector2(-0.60,0.59),Vector2(-0.70,0.22),Vector2(-0.62,-0.12),Vector2(-0.32,-0.55)]:
		points.append(c+v*s)
	draw_colored_polygon(points,col)

func _draw() -> void:
	match part:
		"health_pipe","xp_pipe","boss_pipe","tank_window":
			_pipe()
		"posture":
			_posture()
		"life_seals":
			_life_seals()
		"seal":
			_seal()
		"receiver":
			_receiver()
		"warning":
			_warning()
		"gauge":
			_gauge()
		"combo":
			_combo()
		"watch":
			_watch()
		"skill":
			_skill()
		"boss_crest":
			_boss_crest()
		"burstroke":
			_burst_ink()

func _seal() -> void:
	var c:=Vector2(31,32)
	poly([c+Vector2(-15,-25),c+Vector2(14,-27),c+Vector2(27,-15),c+Vector2(29,11),c+Vector2(15,25),c+Vector2(-12,27),c+Vector2(-28,12),c+Vector2(-29,-10)],BLACK)
	arc(c,25.6,0,360,BRONZE,3.2)
	draw_circle(c,23.3,SOOT,true,-1,true)
	arc(c,21,132,337,RIM,1.0)
	arc(c,20.3,-16,66,BRONZE,1.0)
	# Two stamped handle lugs flank the red, drop-shaped enamel insert.
	for i in 2:
		var sign_x := -1.0 if i==0 else 1.0
		line([c+Vector2(sign_x*22,-11),c+Vector2(sign_x*17,-9),c+Vector2(sign_x*15,0)],RIM,2.2)
		line([c+Vector2(sign_x*22,10),c+Vector2(sign_x*16,7)],BRONZE,2.2)
	drop(c+Vector2(0,-0.4),13.5,RED)
	line([c+Vector2(-4,0),c+Vector2(-5,4),c+Vector2(-2,7)],PAPER,1.8)
	bolt(c+Vector2(0,22),1.5)

func _pipe() -> void:
	var w:=size.x
	var h:=size.y
	var rim:=BRONZE
	var inset:=2.4 if h>=12 else 1.4
	poly([Vector2(0,h*0.5),Vector2(5,0),Vector2(w-5,0),Vector2(w,h*0.5),Vector2(w-5,h),Vector2(4,h)],BLACK)
	line([Vector2(0,h*.50),Vector2(5,0.5),Vector2(w-5,0.5),Vector2(w,h*.48)],rim,1.5)
	draw_line(Vector2(5,h-0.7),Vector2(w-6,h-0.7),IRON,1.3)
	var length:=(w-12.0)*ratio
	if length>0.3:
		var ink:=accent.lightened(0.05) if warm else accent
		draw_rect(Rect2(6,inset,length,maxf(1,h-inset*2)),ink)
		if h>9.0:
			draw_line(Vector2(6,inset+0.65),Vector2(6+length,inset+0.65),ink.lightened(.38),1.0)
			draw_line(Vector2(6,h-inset-1.0),Vector2(6+length,h-inset-1.0),ink.darkened(.39),1.4)
		if part=="tank_window" and ratio>0.02 and ratio<0.99:
			draw_line(Vector2(5+length,inset),Vector2(5+length,h-inset),PAPER,2)
	var ticks:=6 if part=="boss_pipe" else 4
	if part=="tank_window": ticks=8
	for i in range(1,ticks):
		var x:=6+(w-12)*float(i)/ticks
		draw_line(Vector2(x,1.4),Vector2(x,maxf(3,h*.46)),Color("#151811ba"),1.6)
	if part=="health_pipe" or part=="boss_pipe":
		line([Vector2(w-12,0),Vector2(w-8,h*0.5),Vector2(w-12,h)],rim,1.2)

func _posture() -> void:
	# Twin brass slide indicators travel out from the idle notch to the two stops.
	var half_width := size.x * .5
	var half_height := size.y * .5
	var span := half_width - 7.0
	var face := PackedVector2Array([Vector2(0,half_height),Vector2(5,0),Vector2(size.x-5,0),
		Vector2(size.x,half_height),Vector2(size.x-5,size.y),Vector2(5,size.y)])
	draw_colored_polygon(face,SOOT)
	draw_line(Vector2(5,0),Vector2(size.x-5,0),BRONZE,1.2)
	for sign_x in [-1.0,1.0]:
		var direction := float(sign_x)
		var center := Vector2(half_width,half_height)
		var tip := center + Vector2(direction * span * ratio,0)
		if ratio > .005:
			draw_line(center,tip,accent,maxf(2.0,size.y-3.0))
			draw_line(tip+Vector2(0,-half_height+1),tip+Vector2(0,half_height-1),PAPER,1.5)
		for cut in [.5,.8,1.]:
			var x := half_width + direction * span * float(cut)
			draw_line(Vector2(x,1),Vector2(x,half_height),RIM if cut==1. else IRON,1.)
	draw_line(Vector2(half_width,-1),Vector2(half_width,size.y+1),RIM,2.)

func _life_seals() -> void:
	# Each enamel rivet is a whole life. An empty brass seat remains after extraction.
	for i in idx:
		var c := Vector2(8.0 + i*17.0,size.y*.5)
		draw_circle(c,7,BLACK,true,-1,true)
		draw_arc(c,5.8,0,TAU,20,RIM,1.3,true)
		if i < steps:
			drop(c,4.7,RED)
			draw_line(c+Vector2(-1.5,-1),c+Vector2(-1.9,1),PAPER,1,true)
		else:
			draw_line(c+Vector2(-2.8,2.8),c+Vector2(2.8,-2.8),BRONZE,1.2,true)

func _receiver() -> void:
	# The hanging reservoir is pinned to the back of the manometer casting.
	poly([Vector2(62,19),Vector2(111,19),Vector2(119,15),Vector2(215,15),Vector2(220,21),Vector2(251,21),Vector2(259,31),Vector2(275,31),Vector2(281,38),Vector2(281,72),Vector2(268,82),Vector2(131,82),Vector2(124,76),Vector2(64,76)],Color("#151a17df"))
	line([Vector2(100,21),Vector2(117,21),Vector2(121,17),Vector2(213,17),Vector2(219,23),Vector2(247,23)],Color("#a58452ce"),1.3)
	line([Vector2(117,76),Vector2(125,76),Vector2(131,81),Vector2(267,81),Vector2(277,73)],Color("#65573cd9"),1.4)
	for i in 4:
		var x:=254+i*5.0
		draw_line(Vector2(x,37),Vector2(x-4,43),Color("#75664d"),1.2)
	bolt(Vector2(268,54),2.1)

func _warning() -> void:
	var w:=size.x
	var h:=size.y
	# A broken ink edge, with a colour-independent stamp for each counter.
	poly([Vector2(0,h*.46),Vector2(25,h*.23),Vector2(7,h*.18),Vector2(51,h*.1),Vector2(w*.7,2),Vector2(w*.88,3),Vector2(w,0),Vector2(w-21,8),Vector2(w-1,10),Vector2(w-14,h*.53),Vector2(w-5,h*.59),Vector2(w-33,h*.83),Vector2(w-12,h*.86),Vector2(w*.59,h*.95),Vector2(54,h-2),Vector2(13,h),Vector2(26,h-9),Vector2(6,h-7)],Color("#171916ed"))
	line([Vector2(20,h-1),Vector2(w*.58,h-3),Vector2(w*.85,h-6)],Color(accent,.82),1.5)
	for i in 3:
		draw_line(Vector2(18+i*4,h-9),Vector2(25+i*4,h-14),Color(accent,.8),1.1)
	var c:=Vector2(38,h*.50)
	if warm:
		for j in 2:
			var p:=c+Vector2((j-1)*6,0)
			line([p+Vector2(-3,-7),p+Vector2(3,0),p+Vector2(-3,7)],accent,2.8)
	else:
		line([c+Vector2(-5,-7),c+Vector2(5,6)],accent,2.8)
		line([c+Vector2(6,-7),c+Vector2(-6,6)],accent,2.8)

func _gauge() -> void:
	var c:=Vector2(55,53)
	# Mount, two bolt ears, a dark back shell, then the patinated bezel.
	poly([Vector2(7,35),Vector2(13,32),Vector2(14,23),Vector2(25,18),Vector2(36,5),Vector2(61,3),Vector2(79,9),Vector2(94,22),Vector2(98,30),Vector2(106,31),Vector2(110,42),Vector2(105,46),Vector2(104,67),Vector2(94,78),Vector2(83,92),Vector2(67,96),Vector2(61,104),Vector2(40,104),Vector2(35,97),Vector2(22,92),Vector2(11,77),Vector2(5,61)],BLACK)
	draw_circle(c,47.4,BRONZE,true,-1,true)
	arc(c,46.2,167,335,RIM,2.3)
	draw_circle(c,43,SOOT,true,-1,true)
	draw_circle(c,40.6,Color("#b69765"),true,-1,true)
	draw_circle(c+Vector2(-.3,-.5),38.7,PAPER,true,-1,true)
	# The scale is printed on the ivory face. The red sector marks the reserve.
	arc(c,34,140,399,BRONZE,1.1)
	arc(c,31.3,141,183,RED,4.1)
	arc(c,31.3,185,398,IRON,1)
	for i in 25:
		var t:=float(i)/24.0
		var dir:=Vector2.RIGHT.rotated(deg_to_rad(140.0+260.0*t))
		var major:=i%4==0
		draw_line(c+dir*(25.9 if major else 29.3),c+dir*34.2,SOOT,1.7 if major else 0.8,true)
	# Fine etched arcs and oil streaks stay under the moving pointer.
	arc(c,37.5,192,308,Color("#f9edcf"),1.2)
	for i in 6:
		var x:=c.x-9+i*3.6
		draw_line(Vector2(x,c.y+19),Vector2(x+2.2,c.y+18.5),Color("#a38e6c"),1)
	drop(c+Vector2(0,-10.5),6.1,Color("#486c65"))
	var angle:=deg_to_rad(140.0+ratio*260.0)
	var along:=Vector2.RIGHT.rotated(angle)
	var perp:=along.orthogonal()
	poly([c-along*9+perp*2.6,c+along*28,c-along*9-perp*2.1],RED.darkened(.15))
	draw_circle(c,4.5,IRON,true,-1,true)
	draw_circle(c,2.25,RIM,true,-1,true)
	bolt(Vector2(10,51),2)
	bolt(Vector2(100,51),2)
	line([Vector2(109,48),Vector2(116,48),Vector2(118,51),Vector2(122,51)],BRONZE,2.6)

func _watch() -> void:
	var c:=Vector2(23,24)
	draw_rect(Rect2(18,1,10,4),BRONZE)
	draw_rect(Rect2(20,4,6,4),RIM)
	draw_circle(c,18.5,BLACK,true,-1,true)
	arc(c,17,-114,234,RIM,2)
	arc(c,12.6,11,298,BRONZE,1)
	for i in 8:
		var d:=Vector2.UP.rotated(i*PI/4)
		draw_line(c+d*11.8,c+d*14.7,PAPER,1.1,true)
	var hand:=Vector2.UP.rotated(TAU*ratio)
	draw_line(c-hand*2.5,c+hand*11.3,PAPER,1.7,true)
	draw_circle(c,1.8,RED,true,-1,true)

func _combo() -> void:
	# Each paired notch is a worn tool mark, lit in attack order.
	for i in 4:
		var x:=8.0+i*20
		var y:=3.0+float(i%2)*2.0
		var col:=RED if i<steps else Color("#80765f")
		var piece:=[Vector2(x+10,y),Vector2(x+17,y+4),Vector2(x+6,y+28),Vector2(x-2,y+32),Vector2(x+1,y+24)]
		poly([piece[0]+Vector2(1,2),piece[1]+Vector2(2,3),piece[2]+Vector2(2,3),piece[3]+Vector2(0,2)],BLACK)
		poly(piece,col)
		draw_line(Vector2(x+11,y+5),Vector2(x+4,y+23),PAPER if i<steps else IRON,1.3,true)

func _boss_crest() -> void:
	var w:=size.x
	for i in 2:
		var center:=Vector2(14,15) if i==0 else Vector2(w-14,15)
		var sign_x:=1 if i==0 else -1
		draw_set_transform(center,0,Vector2(sign_x,1))
		poly([Vector2(-12,1),Vector2(-3,-3),Vector2(1,-11),Vector2(5,-4),Vector2(17,-1),Vector2(8,3),Vector2(4,10),Vector2(0,6)],BRONZE)
		poly([Vector2(-5,0),Vector2(0,-1),Vector2(3,-5),Vector2(4,0),Vector2(9,1),Vector2(4,3),Vector2(3,6),Vector2(0,3)],RED)
	draw_set_transform(Vector2.ZERO)

func _skill() -> void:
	var c:=size*.5
	draw_set_transform(c)
	# A perforated brass token with a clipped crown and anti-slip teeth.
	var nr:=24
	var points:=PackedVector2Array()
	for i in nr:
		var dir:=Vector2.UP.rotated(TAU*i/nr)
		points.append(dir*(24.0 if i%3==1 else 21.8))
	draw_colored_polygon(points,BLACK)
	if idx==2:
		for axis in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
			var end: Vector2=axis*25.0
			var foot: Vector2=axis*18.0
			poly([foot-axis.orthogonal()*4.2,end,foot+axis.orthogonal()*4.2],RIM)
	elif idx==1:
		for axis in [Vector2.LEFT,Vector2.RIGHT]:
			var lug: Vector2=axis*21
			draw_rect(Rect2(lug-Vector2(3.1,4.2),Vector2(6.2,8.4)),BRONZE)
	arc(Vector2.ZERO,20.0,0,360,BRONZE,2.6)
	draw_circle(Vector2.ZERO,17.6,SOOT,true,-1,true)
	if ratio>0.001:
		arc(Vector2.ZERO,20.0,-90.0,-90.0+359.8*ratio,RIM if idx==2 else accent,2.8)
	var tint:=PAPER if ratio>=0.995 or warm else FADED
	var bg:=SOOT
	match idx:
		0:
			# A water dash is a pointed nozzle with two trailing hydraulic strokes.
			if not melee:
				poly([Vector2(-10,7),Vector2(1,-6),Vector2(11,-8),Vector2(8,0),Vector2(-5,10),Vector2(-4,4)],tint)
				line([Vector2(-12,-1),Vector2(-7,-2),Vector2(-2,-6)],accent,1.6)
				draw_line(Vector2(-9,-6),Vector2(-5,-8),tint,1.6,true)
			else:
				poly([Vector2(-10,10),Vector2(-6,2),Vector2(7,-9),Vector2(12,-11),Vector2(8,-3),Vector2(-3,7)],tint)
				line([Vector2(-8,-3),Vector2(-3,-4),Vector2(1,-9)],accent,1.8)
				draw_line(Vector2(-5,1),Vector2(0,6),bg,1.7,true)
		1:
			if not melee:
				for i in 3:
					var dir:=Vector2.UP.rotated(TAU*i/3)
					var mid:=dir*6.3
					draw_circle(mid,5.4,accent,true,-1,true)
					draw_circle(mid,3.1,bg,true,-1,true)
				draw_circle(Vector2.ZERO,4.1,tint,true,-1,true)
			else:
				line([Vector2(-10,-10),Vector2(5,7),Vector2(10,4)],tint,2.9)
				line([Vector2(10,-10),Vector2(-5,7),Vector2(-10,4)],tint,2.9)
				draw_circle(Vector2.ZERO,2.2,accent,true,-1,true)
		2:
			if not melee:
				line([Vector2(-10,7),Vector2(0,-1),Vector2(-2,-4),Vector2(11,-9)],tint,2.8)
				line([Vector2(-9,11),Vector2(4,3),Vector2(2,0),Vector2(12,-5)],RIM,1.4)
				draw_line(Vector2(-11,1),Vector2(-6,-3),tint,1.6,true)
			else:
				for offset in [-1,1]:
					var s:=float(offset)
					line([Vector2(-9*s,-10),Vector2(-3*s,2),Vector2(6*s,9)],tint,2.8)
					line([Vector2(-12*s,-5),Vector2(-9*s,-9),Vector2(-4*s,-10)],RIM,2.4)
	draw_set_transform(Vector2.ZERO)

func _burst_ink() -> void:
	poly([Vector2(2,16),Vector2(93,8),Vector2(248,2),Vector2(211,11),Vector2(271,6),Vector2(245,16),Vector2(179,23),Vector2(231,20),Vector2(206,28),Vector2(20,35),Vector2(39,29),Vector2(0,30)],Color("#a23c29"))
	line([Vector2(12,37),Vector2(103,31),Vector2(162,27)],BRONZE,1.0)
