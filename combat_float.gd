extends Node3D

const INK=preload("res://ui/type/SluiceSigncut.ttf")
const COLORS=preload("res://element_mix.gd").COLORS
var live:Array[Dictionary]=[]
var serial:=0

func show_hit(at:Vector3,amount:float,element:String,reaction:String) -> void:
	var tint:Color=COLORS.get(element,Color.WHITE)
	for entry in live:
		if reaction=="" and entry.key==element and entry.age<.105 and entry.origin.distance_squared_to(at)<.38:
			entry.value+=amount
			entry.label.text=str(maxi(1,roundi(entry.value)))
			return
	if live.size()>=52:
		live.pop_front().label.queue_free()
	var label:=Label3D.new()
	label.font=INK
	label.font_size=38 if reaction!="" else 31
	label.outline_size=8
	label.outline_modulate=Color("#201722")
	label.modulate=tint
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test=true
	label.render_priority=6
	label.text=reaction if amount<=0. else (reaction+"\n" if reaction!="" else "")+str(maxi(1,roundi(amount)))
	add_child(label)
	var cam:=get_viewport().get_camera_3d()
	var side:=cam.global_basis.x if cam else Vector3.RIGHT
	label.position=at+Vector3.UP*.45+side*((serial%3)-1)*.27
	serial+=1
	live.append({"label":label,"origin":at,"value":amount,"key":element if reaction=="" else reaction,"age":0.,"life":.79 if reaction=="" else 1.12,"side":side*float((serial%3)-1)*.23})

func _process(dt:float) -> void:
	var cam:=get_viewport().get_camera_3d()
	for i in range(live.size()-1,-1,-1):
		var e:=live[i]
		var label:Label3D=e.label
		e.age+=dt
		if e.age>=e.life:
			label.queue_free()
			live.remove_at(i)
			continue
		label.position+=(Vector3.UP*(1.45-e.age*.7)+e.side)*dt
		if cam: label.pixel_size=clampf(cam.global_position.distance_to(label.global_position)*.00105,.005,.042)
		label.scale=Vector3.ONE*(1.+.28*(1.-smoothstep(0.,.19,e.age)))
		label.modulate.a=1.-smoothstep(e.life*.58,e.life,e.age)
