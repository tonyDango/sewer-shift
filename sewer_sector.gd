extends "res://world.gd"

const SPAN := 32.0
const SIGNS := ["沉砂池","增压泵房","滤芯回廊","溢流井","排风机房","回水闸"]
const PAINT := ["#dfad55","#eb8156","#70b49f","#78b6d0","#c6ab64","#b38ab3"]
var stage:=0
var gallery_offset:int
var layout_seed: int
var address := Vector2i.ZERO
var room_kind: int
var obstacles: Array[Rect2] = []
var obstacle_tops: Array[float] = []
var blueprint: Array[Vector3] = []

func setup(source,cell: Vector2i,run_seed: int,chapter:=0) -> void:
	stage=chapter
	gallery_offset=posmod(run_seed,3)
	address=cell
	layout_seed=hash(Vector3i(cell.x,run_seed,cell.y))
	position=Vector3(cell.x*SPAN,0,cell.y*SPAN)
	for key in ["floor_mat","brick","brick_vault","masonry","iron","enamel","water","falling","meshes","materials","metal_cache"]:
		set(key,source.get(key))

static var canal_floor:ShaderMaterial

func _ready() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=layout_seed
	room_kind=rng.randi_range(0,SIGNS.size()-1)
	if stage>0:
		preload("res://chapter_land.gd").build(self,stage,rng)
		return
	for z in [-8.,8.]:
		preload("res://foundry.gd").new().mount(self,"vault",Vector3(0,0,z))
		for side in [-1,1]:
			_at("cube",Color("#ffc361"),Vector3(6*side,6.31,z),Vector3(.33,.44,.33),Vector3.ZERO,Transform3D.IDENTITY,3.)
	_omni(Vector3(5,4.,6.),Color("#ffac5b"),2.1,10.)
	if canal_floor==null:
		canal_floor=floor_mat.duplicate()
		canal_floor.set_shader_parameter("conduit",true)
	floor_mat=canal_floor
	var light_color:=Color(PAINT[room_kind])
	# Slabs flank two real recessed waterways. Gratings join all four exits.
	var width:=2.4
	var deck:float=(SPAN-width)*.5
	for x in [-1,1]:
		for z in [-1,1]:
			_stock("cube",floor_mat,Vector3(x*(SPAN+width)*.25,-.22,z*(SPAN+width)*.25),Vector3(deck,.44,deck))
	_stock("cube",water,Vector3(0,-.45,0),Vector3(SPAN,.05,width))
	_stock("cube",water,Vector3(0,-.48,0),Vector3(width,.05,SPAN))
	_solid_box(Vector3(SPAN,.32,SPAN),Vector3(0,-.16,0),Transform3D.IDENTITY)
	for i in 64:
		var along:float=-15.75+i*.5
		_stock("cube",iron,Vector3(along,-.025,0),Vector3(.105,.08,width))
		if absf(along)>1.2: _stock("cube",iron,Vector3(0,-.025,along),Vector3(width,.08,.105))
	for side in [-1,1]:
		_stock("cube",iron,Vector3(0,0,side*1.22),Vector3(SPAN,.075,.14))
		_stock("cube",iron,Vector3(side*1.22,.005,0),Vector3(.14,.075,SPAN))
	var turns:=rng.randi_range(0,3)
	for corner in 4:
		var a:=PI*.25+PI*.5*(corner+turns)
		var pos:=Vector3(signf(cos(a))*rng.randf_range(6.8,9.6),0,signf(sin(a))*rng.randf_range(6.8,9.6))
		var type:=room_kind if corner==0 else rng.randi_range(0,7)
		blueprint.append(Vector3(pos.x,type,pos.z))
		if type<6: _machine(type,pos,corner%2==1,light_color)
	# Arched brick portals carry the ceiling and a continuous run of pipe.
	for side in [-1,1]:
		var col:=Vector3(side*13.5,0,-13.5)
		_block(col,Vector2(1.05,1.05),7.1,brick)
	for i in 11:
		var a:=float(i)*PI/11
		var b:=float(i+1)*PI/11
		var p:=Vector3(cos(a)*13.5,7.1+sin(a)*2.8,-13.5)
		var q:=Vector3(cos(b)*13.5,7.1+sin(b)*2.8,-13.5)
		_flatbar(p,q,.71,.93,brick_vault)
	for j in 16:
		var x:=-16.+2.*j
		var a:=Vector3(x,7.15+2.90*sin((x+16.)*PI/32.),0)
		var b:=Vector3(x+2.,7.15+2.90*sin((x+18.)*PI/32.),0)
		_flatbar(a,b,.35,SPAN,brick_vault)
		var basis:=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
		_solid_box(Vector3(.35,a.distance_to(b),SPAN),Vector3.ZERO,Transform3D(basis,(a+b)*.5))
	for x in [-13.5,-12.6,12.4]:
		var d:=.65 if x>0 else .41
		_tube(Vector3(x,5.95,-16),Vector3(x,5.95,16),d,iron)
		for z in [-11,0,11]:
			_tube(Vector3(x,5.95,z-.08),Vector3(x,5.95,z+.08),d+.09,enamel)
	for z in [-11,8]:
		_stock("cube",iron,Vector3(0,7.85,z),Vector3(6,.28,.54))
		_at("cube",light_color,Vector3(0,7.65,z),Vector3(4.4,.14,.33),Vector3.ZERO,Transform3D.IDENTITY,2.3)
	_stock("cube",iron,Vector3(-3.6,4.65,-13.5),Vector3(4.3,1.36,.17))
	_flatbar(Vector3(-5.2,5.25,-13.5),Vector3(-5.2,8.9,-13.5),.07,.07,iron)
	_label("%s\n%d / %d"%[SIGNS[room_kind],address.x,address.y],Vector3(-3.6,4.63,-13.34),.012,light_color)
	_omni(Vector3(-1.9,5.8,-10),light_color.lightened(.13),1.55,12.)
	if posmod(address.x+2*address.y+gallery_offset,3)==0: _gallery(turns,light_color)
	_flush()

func _block(base: Vector3,size_xz: Vector2,height: float,material: Material) -> void:
	var dim:=Vector3(size_xz.x,height,size_xz.y)
	var mid:=base+Vector3.UP*height*.5
	_stock("cube",material,mid,dim)
	_solid_box(dim,mid,Transform3D.IDENTITY)
	obstacles.append(Rect2(Vector2(base.x,base.z)-size_xz*.5,size_xz))
	obstacle_tops.append(height)

func _machine(type: int,base: Vector3,rotate: bool,accent: Color) -> void:
	var f:=Transform3D(Basis(Vector3.UP,PI*.5 if rotate else 0.0),base)
	var size_xz:Vector2=[Vector2(4.4,3.0),Vector2(4.4,2.4),Vector2(2.6,4.1),Vector2(2.8,2.8),Vector2(3.4,2.0),Vector2(4.8,1.55)][type]
	_block(base,Vector2(size_xz.y,size_xz.x) if rotate else size_xz,.62,brick)
	var height:float=[1.65,2.05,2.62,1.8,2.75,2.75][type]
	obstacle_tops[-1]=height+.62
	_solid_box(Vector3(size_xz.x*.83,height,size_xz.y*.83),Vector3(0,.62+height*.5,0),f)
	match type:
		0:
			_stock("cube",iron,Vector3(0,.93,0),Vector3(4.25,.7,2.8),f)
			for j in 9: _stock("cube",enamel,Vector3(j*.45-1.8,1.45,0),Vector3(.19,.85,2.4),f,Vector3(0,0,.33))
		1:
			for j in [-1,1]:
				_stock("drum",iron,Vector3(j*1.08,1.55,0),Vector3(1.62,1.56,1.62),f,Vector3(PI*.5,0,0))
				_stock("ring",enamel,Vector3(j*1.08,1.55,.83),Vector3(1.62,.29,1.62),f,Vector3(PI*.5,0,0))
				_at("cube",accent,Vector3(j*1.08,1.55,.92),Vector3(.25,.8,.09),Vector3(.06,0,.41),f)
		2:
			for j in [-1,0,1]:
				_stock("drum",enamel,Vector3(0,1.75,j*1.16),Vector3(1.26,2.25,1.26),f)
				for h in [1.0,2.4]: _stock("drum",iron,Vector3(0,h,j*1.16),Vector3(1.39,.19,1.39),f)
		3:
			_stock("drum",brick,Vector3(0,1.32,0),Vector3(2.72,1.48,2.72),f)
			_stock("ring",iron,Vector3(0,2.15,0),Vector3(3,.64,3),f)
			_stock("drum",water,Vector3(0,2.04,0),Vector3(2.25,.1,2.25),f)
		4:
			_stock("cube",iron,Vector3(0,1.91,0),Vector3(3.14,2.58,1.46),f)
			_stock("ring",enamel,Vector3(0,1.91,.8),Vector3(2.55,.21,2.55),f,Vector3(PI*.5,0,0))
			for j in 4: _stock("cube",enamel,Vector3(0,1.91,.85),Vector3(2.1,.13,.08),f,Vector3(0,0,j*PI*.25))
		5:
			_stock("cube",brick,Vector3(0,1.76,0),Vector3(4.45,2.3,1.25),f)
			for j in 10: _stock("cube",iron,Vector3(j*.39-1.75,1.7,.68),Vector3(.12,1.95,.16),f)
			_stock("ring",enamel,Vector3(0,2.85,.87),Vector3(1.25,.19,1.25),f,Vector3(PI*.5,0,0))
	_at("cube",accent,Vector3(0,.52,size_xz.y*.5+.018),Vector3(size_xz.x*.64,.12,.065),Vector3.ZERO,f,.38)

# An inspection gallery sits against one side of the crossing. A cut brick
# aperture, recessed screen and service balcony give each intersection a wall
# to navigate by while keeping both full-length axial routes open.
func _gallery(turns:int,accent:Color) -> void:
	var rot:=Basis(Vector3.UP,turns*PI*.5)
	var frame:=Transform3D(rot,rot*Vector3(-7.5,0,-14.5))
	var center:=frame.origin+rot*Vector3(0,0,-.25)
	var wide:=Vector2(10.2,1.7) if turns%2==0 else Vector2(1.7,10.2)
	obstacles.append(Rect2(Vector2(center.x,center.z)-wide*.5,wide))
	obstacle_tops.append(8.85)
	_solid_box(Vector3(10.2,8.85,1.7),Vector3(0,4.425,-.25),frame)
	for side in [-1,1]:
		_stock("cube",brick,Vector3(side*3.78,3.38,0),Vector3(2.66,6.76,1.2),frame)
		for level in [1.0,3.6,6.65]:
			_stock("cube",masonry,Vector3(side*3.78,level,.12),Vector3(2.76,.21,1.44),frame)
	_stock("cube",brick,Vector3(0,7.32,0),Vector3(10.2,3.1,1.21),frame)
	_stock("cube",iron,Vector3(0,2.8,-.9),Vector3(5.25,6.0,.22),frame)
	for i in 13:
		var a:=PI*i/13
		var b:=PI*(i+1)/13
		var start:=Vector3(cos(a)*2.47,3.2+sin(a)*2.4,.54)
		var end:=Vector3(cos(b)*2.47,3.2+sin(b)*2.4,.54)
		_flatbar(start,end,.47,.58,masonry,frame)
	for side in [-1,1]:
		_stock("cube",masonry,Vector3(side*2.47,1.56,.53),Vector3(.51,3.2,.58),frame)
	if room_kind in [1,4]:
		_stock("ring",iron,Vector3(0,2.8,-.28),Vector3(4.35,.4,4.35),frame,Vector3(PI*.5,0,0))
		for j in 5:
			var a:=TAU*j/5.
			_stock("cube",enamel,Vector3(sin(a)*.94,2.8+cos(a)*.94,-.32),Vector3(.57,1.95,.19),frame,Vector3(.2,0,-a+.23))
		_stock("drum",iron,Vector3(0,2.8,-.10),Vector3(.91,.4,.91),frame,Vector3(PI*.5,0,0))
	else:
		for j in range(-5,6):
			var x:=float(j)*.42
			var high:=3.2+sqrt(maxf(0.,5.5-x*x))
			_tube(Vector3(x,.04,-.20),Vector3(x,high,-.20),.115,iron,frame)
		for h in [1.45,3.22]: _stock("cube",enamel,Vector3(0,h,-.07),Vector3(4.9,.12,.13),frame)
		if room_kind in [0,3]: _stock("cube",falling,Vector3(0,1.3,-.48),Vector3(2.5,2.6,.05),frame)
	_stock("cube",iron,Vector3(0,6.32,.91),Vector3(10.7,.22,1.7),frame)
	for j in range(-4,5,2):
		_tube(Vector3(j,6.38,1.64),Vector3(j,7.43,1.64),.075,enamel,frame)
	for h in [6.88,7.4]: _tube(Vector3(-5.25,h,1.64),Vector3(5.25,h,1.64),.085,enamel,frame)
	for side in [-1,1]:
		_at("cube",accent,Vector3(side*3.52,4.9,.76),Vector3(1.05,.20,.14),Vector3.ZERO,frame,1.8)
	_tube(Vector3(-4.62,.15,.85),Vector3(-4.62,8.95,.85),.48,iron,frame)
	for h in [1.2,4.45,7.74]: _tube(Vector3(-4.62,h,.85),Vector3(-4.62,h+.16,.85),.65,enamel,frame)
