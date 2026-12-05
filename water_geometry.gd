extends RefCounted

const Target = preload("res://survival_target.gd")
const BASE_RANGE := 30.0
const SOLID := 128
var f: Node
var aim_origin := Vector3.ZERO
var aim_direction := Vector3.FORWARD
var sphere := SphereShape3D.new()
var capsule := CapsuleShape3D.new()

func set_ray(origin: Vector3, direction: Vector3) -> void:
	if direction.is_finite() and direction.length_squared()>0.01:
		aim_origin=origin
		aim_direction=direction.normalized()

func space() -> PhysicsDirectSpaceState3D:
	return f.hero.get_world_3d().direct_space_state

func solid(a: Vector3,b: Vector3) -> Dictionary:
	if a.distance_squared_to(b)<0.000001: return {}
	return space().intersect_ray(PhysicsRayQueryParameters3D.create(a,b,SOLID))

func travel(a: Vector3,b: Vector3,shape: Shape3D) -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform.origin=a
	query.motion=b-a
	query.collision_mask=SOLID
	var result := space().cast_motion(query)
	return result[0] if result.size() else 1.0

func surface(at: Vector3) -> Dictionary:
	var h := solid(at+Vector3.UP*.04,at-Vector3.UP*3)
	if not h.is_empty() and h.normal.y>=cos(deg_to_rad(40)): return h
	return {}

func accessible(a: Vector3,b: Vector3) -> bool:
	return absf(a.y-b.y)<=.7 and solid(a+Vector3.UP*.14,b+Vector3.UP*.14).is_empty()

func center(mob) -> Vector3:
	return mob.body.position+Vector3.UP*(.3+.67*mob.size)

func nearby(at: Vector3,radius: float,excluded: Array=[],ground:=false) -> Array:
	var sorted := []
	for m in f.mobs:
		if m.hp<=0 or m in excluded: continue
		var p: Vector3=m.body.position if ground else center(m)
		var d := at.distance_squared_to(p)
		if d>radius*radius: continue
		if ground and not accessible(at,p): continue
		if not ground and not solid(at,p).is_empty(): continue
		sorted.append([m,d,m.body.get_instance_id()])
	sorted.sort_custom(_nearer)
	return sorted.map(func(t): return t[0])

func _nearer(a: Array,b: Array) -> bool:
	return a[2]<b[2] if is_equal_approx(a[1],b[1]) else a[1]<b[1]

func ray_length(origin: Vector3,dir: Vector3,reach: float) -> float:
	var wall := solid(origin,origin+dir*reach)
	return origin.distance_to(wall.position) if wall.size() else reach

func line_targets(a: Vector3,d: Vector3,reach: float,pad:=.03,skip: Array=[]) -> Array:
	var length := ray_length(a,d,reach)
	var hits := []
	for m in f.mobs:
		if m.hp<=0 or m in skip: continue
		var t := Target.hit_distance(m.body,a,d,pad)
		if t>=0 and t<length: hits.append([m,t,m.body.get_instance_id()])
	hits.sort_custom(_nearer)
	return hits.map(func(t): return t[0])

func trace(_fight,origin: Vector3,dir: Vector3,reach: float,padding:=.03) -> Dictionary:
	var t := ray_length(origin,dir,reach)
	var target=null
	for m in f.mobs:
		if m.hp<=0: continue
		var dist := Target.hit_distance(m.body,origin,dir,padding)
		if dist>=0 and dist<t:
			t=dist
			target=m
	return {"mob":target,"end":origin+dir*t}

func sight(muzzle: Vector3) -> Vector3:
	var point: Vector3=trace(f,aim_origin,aim_direction,BASE_RANGE).end
	var d := muzzle.direction_to(point)
	return aim_direction if aim_direction.dot(d)<.18 else d

func ground_aim(a: Vector3,d: Vector3,reach: float) -> Dictionary:
	var wall := solid(a,a+d*reach)
	if wall.is_empty(): return surface(a+d*reach)
	if wall.normal.y>=cos(deg_to_rad(40)): return wall
	return surface(wall.position+wall.normal*.19)

func cone(a: Vector3,d: Vector3,reach: float,angle: float,limit: int) -> Array:
	var found := []
	for m in nearby(a,reach):
		if d.dot(a.direction_to(center(m)))>=cos(deg_to_rad(angle*.5)):
			found.append(m)
			if found.size()==limit: break
	return found

func weak(m,a: Vector3,d: Vector3) -> bool:
	if not m.body.has_meta("weak_spot"): return false
	var spot: Node3D=m.body.get_meta("weak_spot")
	var point := spot.global_position
	var length := (point-a).dot(d)
	return length>=0 and a.distance_to(point)<32 and (a+d*length).distance_to(point)<=m.size*.23 and solid(a,point).is_empty()


func grounded_dash(start: Vector3,target: Vector3) -> Vector3:
	var safe:=start
	var lift:=Vector3.UP*.86
	var steps:=maxi(1,ceili(start.distance_to(target)/.35))
	for i in range(1,steps+1):
		var next:=start.lerp(target,float(i)/steps)
		var h:=surface(Vector3(next.x,safe.y+.35,next.z))
		if h.is_empty() or absf(h.position.y-safe.y)>.35: break
		next.y=h.position.y
		var fraction:=travel(safe+lift,next+lift,capsule)
		safe=safe.lerp(next,fraction)
		if fraction<.99999: break
	return safe
