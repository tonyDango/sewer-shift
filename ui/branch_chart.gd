extends Control

const Builds=preload("res://water_builds.gd")
const Seal=preload("res://ui/route_seal.gd")
const Style=preload("res://ui/pump_style.gd")
var boxes:Dictionary={}
var buttons:Dictionary={}
var selected:=""
var owned:Dictionary
var ink:Color
var detail:Label
var parents:Label

func configure(u,route:String,stacks:Dictionary,level:int,items:Array) -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	ink=Seal.ink(route,true)
	owned=stacks
	var tiers:Array=[[route+"0"],[route+"A",route+"B"],[],[]]
	for id:String in Builds.Branches.nodes:
		var b:Dictionary=Builds.Branches.nodes[id]
		if b.route==route: tiers[int(b.layer)-1].append(id)
	if route in Builds.NOZZLES:
		tiers[2].append_array([route+"A2",route+"B2"])
	for layer in tiers.size():
		var x:=float(layer)*191.
		u._label(self,Rect2(x,0,145,25),["起点","分支","进阶","终式"][layer],16,Style.DIM,true,HORIZONTAL_ALIGNMENT_CENTER)
		var tier:Array=tiers[layer]
		for row in tier.size():
			var id:String=tier[row]
			var y:=37.+((row+.5)*300./tier.size())-15.
			var box:=Rect2(x,y,145,30)
			boxes[id]=box
			var caption:=("◆ " if owned.has(id) else "")+Builds.title(id)
			var b:Button=u.button(self,box,caption,select_node.bind(id),"tab",15,false)
			b.name="Branch_"+id.replace(":","_")
			b.accessibility_name=Builds.title(id)+"。"+Builds.description(id)
			b.modulate=Color.WHITE if owned.has(id) or Builds.legal(id,stacks,level) else Color(.75,.79,.75)
			b.focus_entered.connect(select_node.bind(id))
			buttons[id]=b
			items.append(b)
	detail=u._label(self,Rect2(0,347,755,53),"",17,Style.CREAM)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parents=u._label(self,Rect2(0,403,755,26),"",14,Style.DIM)
	select_node(route+"0")

func select_node(id:String) -> void:
	selected=id
	if detail==null: return
	detail.text=Builds.title(id)+"　"+Builds.description(id)
	var prev:=Builds.needs(id)
	parents.text="起点　升级时可抽到" if prev.is_empty() else "从这里解锁　"+" 或 ".join(prev.map(func(k): return Builds.title(k)))
	queue_redraw()

func _draw() -> void:
	for target:String in boxes:
		for source:String in Builds.needs(target):
			if not boxes.has(source): continue
			var a:Rect2=boxes[source]
			var b:Rect2=boxes[target]
			var chosen:=source==selected or target==selected
			var color:=ink if chosen else Style.FAINT
			color.a=.88 if chosen else .24
			var start:=Vector2(a.end.x,a.get_center().y)
			var end:=Vector2(b.position.x,b.get_center().y)
			draw_line(start,end,color,2.4 if chosen else 1.,true)
	if boxes.has(selected):
		draw_rect(boxes[selected].grow(3),ink,false,2.,true)
