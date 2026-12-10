extends Node3D
const Sector = preload("res://sewer_sector.gd")
const SPAN := Sector.SPAN
const NAV_STEP:=2.0
const NAV_RADIUS:=14
var route_goal:=Vector2i.MAX
var route_next:Dictionary={}
var station
var stage:=0
var map_seed: int
var sectors: Dictionary = {}
var waiting: Array[Vector2i] = []
var current:=Vector2i(2147483647,2147483647)

func configure(source,seed_value: int) -> void:
	station=source
	map_seed=seed_value

func change_stage(next:int,seed_value:int) -> void:
	for sector:Node in sectors.values():
		remove_child(sector)
		sector.queue_free()
	sectors.clear()
	waiting.clear()
	route_next.clear()
	route_goal=Vector2i.MAX
	current=Vector2i.MAX
	team_cells=[]
	stage=next
	map_seed=seed_value

static func cell_at(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x/SPAN+.5),floori(pos.z/SPAN+.5))

var team_cells:Array=[]

func stream_team(positions:Array) -> void:
	var cells:Array=[]
	for pos:Vector3 in positions:
		var cell:=cell_at(pos)
		if cell not in cells: cells.append(cell)
	if cells!=team_cells:
		team_cells=cells
		current=cells[0]
		var desired:Dictionary={}
		for cell:Vector2i in cells:
			for x in range(-2,3):
				for z in range(-2,3):
					var address:=cell+Vector2i(x,z)
					desired[address]=true
					if absi(x)<=1 and absi(z)<=1 and not sectors.has(address): _load_sector(address)
		for old:Vector2i in sectors.keys():
			if desired.has(old): continue
			var sector:Node=sectors[old]
			remove_child(sector)
			sector.queue_free()
			sectors.erase(old)
		waiting.clear()
		for address:Vector2i in desired:
			if not sectors.has(address): waiting.append(address)
	if not waiting.is_empty(): _load_sector(waiting.pop_front())

func stream(pos: Vector3) -> void:
	var cell:=cell_at(pos)
	if cell!=current:
		current=cell
		waiting.clear()
		for old: Vector2i in sectors.keys():
			if absi(old.x-cell.x)>2 or absi(old.y-cell.y)>2:
				var retired:Node=sectors[old]
				remove_child(retired)
				retired.queue_free()
				sectors.erase(old)
		for x in range(-2,3):
			for z in range(-2,3):
				var next:=cell+Vector2i(x,z)
				if sectors.has(next): continue
				var delta:=Vector2(absf(pos.x-next.x*SPAN),absf(pos.z-next.y*SPAN))-Vector2.ONE*SPAN*.5
				if delta.max(Vector2.ZERO).length()<=59.0: _load_sector(next)
				else: waiting.append(next)
	if not waiting.is_empty(): _load_sector(waiting.pop_front())

func _load_sector(cell: Vector2i) -> void:
	var sector:=Sector.new()
	sector.setup(station,cell,map_seed,stage)
	sectors[cell]=sector
	add_child(sector)

func obstacle(pos: Vector3,r: float) -> bool:
	var sector=sectors.get(cell_at(pos))
	if sector==null: return false
	var local:=Vector2(pos.x-sector.position.x,pos.z-sector.position.z)
	for i in sector.obstacles.size():
		var footprint:Rect2=sector.obstacles[i]
		if pos.y<sector.obstacle_tops[i]+.12 and footprint.grow(r).has_point(local): return true
	return false

func slide(from: Vector3,to: Vector3,r: float) -> Vector3:
	var delta:=to-from
	if delta.length_squared()>.64:
		var count:=ceili(delta.length()/.65)
		var pos:=from
		for i in count: pos=_slide_step(pos,pos+delta/count,r)
		return pos
	return _slide_step(from,to,r)

func _slide_step(from:Vector3,to:Vector3,r:float) -> Vector3:
	if not obstacle(to,r): return to
	var x_step:=Vector3(to.x,from.y,from.z)
	if not obstacle(x_step,r): return x_step
	var z_step:=Vector3(from.x,from.y,to.z)
	return z_step if not obstacle(z_step,r) else from

func clearance(pos: Vector3,r: float) -> Vector3:
	if not obstacle(pos,r): return pos
	for radius in [2,4,7,11]:
		for i in 8:
			var p:=pos+Vector3(sin(i*TAU/8.),0,cos(i*TAU/8.))*float(radius)
			if not obstacle(p,r): return p
	# Intersecting service walks always cross exactly at the sector origin.
	var cell:=cell_at(pos)
	return Vector3(cell.x*SPAN,0,cell.y*SPAN)

func district(pos: Vector3) -> String:
	var sector=sectors.get(cell_at(pos))
	if sector==null: return ""
	if stage==0: return Sector.SIGNS[sector.room_kind]
	return [["钟塔回廊","灰玫瑰堂","王座侧庭"],["灰烬裂谷","硫火断桥","黑石刑庭"]][stage-1][sector.room_kind%3]

func grate(pos: Vector3) -> bool:
	return absf(fposmod(pos.x+SPAN*.5,SPAN)-SPAN*.5)<1.2 or absf(fposmod(pos.z+SPAN*.5,SPAN)-SPAN*.5)<1.2

func _nav_cell(at:Vector3) -> Vector2i:
	return Vector2i(roundi(at.x/NAV_STEP),roundi(at.z/NAV_STEP))

func _nav_point(cell:Vector2i) -> Vector3:
	return Vector3(cell.x*NAV_STEP,0,cell.y*NAV_STEP)

# Nearby pursuers share one return path field through the machinery.
func detour(at:Vector3,target:Vector3) -> Vector3:
	var goal:=_nav_cell(target)
	if goal!=route_goal:
		route_goal=goal
		route_next.clear()
		var queue:Array[Vector2i]=[goal]
		route_next[goal]=goal
		var index:=0
		while index<queue.size():
			var cell:=queue[index]
			index+=1
			var current_pos:=_nav_point(cell)
			for step:Vector2i in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
				var neighbor:=cell+step
				if route_next.has(neighbor) or absi(neighbor.x-goal.x)>NAV_RADIUS or absi(neighbor.y-goal.y)>NAV_RADIUS: continue
				var next_pos:=_nav_point(neighbor)
				if obstacle(next_pos,.74) or obstacle(current_pos.lerp(next_pos,.5),.74): continue
				route_next[neighbor]=cell
				queue.append(neighbor)
	var local:=_nav_cell(at)
	var next:Vector2i=route_next.get(local,local)
	var flat:=Vector3(at.x,0,at.z)
	if next==local: return flat.direction_to(Vector3(target.x,0,target.z))
	return flat.direction_to(_nav_point(next))
