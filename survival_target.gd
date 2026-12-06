extends RefCounted

# Magnitudes are relative to the shared, 1.335 m high unarmed sludge mesh.
# Boots lift a fighter's torso. The smaller multiplier preserves that silhouette.
const SCALES := [2.15,2.07,2.42,2.20,3.12,1.88,2.47,2.25]
const MOUTH := Vector3(0.0,0.415,0.65)
const CAST_OFFSETS := [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2(0.707,0.707),Vector2(-0.707,0.707),Vector2(-0.707,-0.707),Vector2(0.707,-0.707)]
static var triangles: Dictionary[Mesh,TriangleMesh] = {}

static func fit(body: Node3D, kind: int, size_ratio:=1.0) -> float:
	var scale_factor := float(SCALES[kind])*size_ratio
	var width := 1.06 if kind==1 else 1.0
	body.scale = Vector3(width,1.0,width)
	body.set_meta("size",scale_factor)
	var puppet := body.get_meta("puppet") as Node3D
	puppet.scale = Vector3.ONE*scale_factor
	_cache_parts(body)
	return 0.65*scale_factor*width

static func mouth(body: Node3D) -> Vector3:
	var skin := body.get_meta("skin_mesh") as MeshInstance3D
	return skin.to_global(MOUTH)

static func _cache_parts(body: Node3D) -> void:
	var puppet := body.get_meta("puppet") as Node3D
	var parts: Array[MeshInstance3D] = []
	for part: MeshInstance3D in puppet.find_children("*","MeshInstance3D",true,false):
		if part.visible and part.mesh != null:
			parts.append(part)
			if not triangles.has(part.mesh):
				triangles[part.mesh] = part.mesh.generate_triangle_mesh()
	body.set_meta("water_hit_parts",parts)

static func hit_distance(body: Node3D, origin: Vector3, heading: Vector3, padding: float) -> float:
	# Cull the entire rig in the horizontal plane. Vertical motion of the
	# puppet (vaults, shockwave windups) never invalidates this test.
	var factor := float(body.get_meta("size"))
	var reach := factor*(2.85 if body.has_meta("boots") else 1.65)+padding
	if body.has_meta("pressure_rig"): reach=maxf(reach,factor*3.1+padding)
	var flat := Vector2(heading.x,heading.z)
	var offset := Vector2(body.global_position.x-origin.x,body.global_position.z-origin.z)
	var along := maxf(0.0,offset.dot(flat)/maxf(flat.length_squared(),0.000001))
	if (offset-flat*along).length_squared()>reach*reach:
		return INF

	if not body.has_meta("water_hit_parts"):
		_cache_parts(body)
	var wide := padding>0.031
	var right := Vector3.ZERO
	var up := Vector3.ZERO
	if wide:
		right = heading.cross(Vector3.UP if absf(heading.y)<0.95 else Vector3.RIGHT).normalized()*padding
		up = heading.cross(right)
	var nearest := INF
	for part: MeshInstance3D in body.get_meta("water_hit_parts"):
		var world := part.global_transform
		var inv := world.affine_inverse()
		var local_origin := inv*origin
		var local_direction := inv.basis*heading
		var bounds := part.mesh.get_aabb()
		if wide:
			var s := world.basis.get_scale().abs()
			bounds = bounds.grow(padding/maxf(0.0001,minf(s.x,minf(s.y,s.z))))
		if not bounds.has_point(local_origin) and bounds.intersects_ray(local_origin,local_direction)==null:
			continue
		var tree: TriangleMesh = triangles[part.mesh]
		var hit := tree.intersect_ray(local_origin,local_direction.normalized())
		if not hit.is_empty():
			var at: Vector3 = world*Vector3(hit.position)
			nearest = minf(nearest,(at-origin).dot(heading))
		elif wide:
			# Control foam and the overdrive beam have volume. Sample the rim
			# in the plane perpendicular to the stream, in world metres.
			for radial: Vector2 in CAST_OFFSETS:
				var shift := right*radial.x+up*radial.y
				hit = tree.intersect_ray(local_origin+inv.basis*shift,local_direction.normalized())
				if not hit.is_empty():
					var edge: Vector3 = world*Vector3(hit.position)
					nearest = minf(nearest,(edge-origin).dot(heading))
	return nearest
