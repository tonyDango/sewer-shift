extends RefCounted

# The facial boundary is already fitted in the GLB. Only the unseen posterior
# skull needs a correction to carry the short crop naturally towards the nape.
static func skin(p: Vector3) -> Vector3:
	var rear := smoothstep(0.035, 0.148, -p.z)
	p.z -= 0.011 * rear * exp(-pow((p.y - 0.19) / 0.15, 2.0))
	return p
