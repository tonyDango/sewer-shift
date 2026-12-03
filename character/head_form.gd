extends RefCounted

# All fitted landmarks are expressed in the head socket, with +Z facing forward.
static func bell(x: float, y: float) -> float:
	return exp(-x*x-y*y)

static func skin(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var front := smoothstep(-0.052,0.012,p.z)
	var brow := bell((ax-0.045)/0.053,(p.y-0.209)/0.022)
	var forehead := bell(ax/0.102,(p.y-0.253)/0.051)
	var socket := bell((ax-0.053)/0.031,(p.y-0.182)/0.014)
	var cheek := bell((ax-0.079)/0.047,(p.y-0.148)/0.043)
	var hollow := bell((ax-0.096)/0.040,(p.y-0.092)/0.029)
	var muzzle := bell(ax/0.052,(p.y-0.078)/0.044)
	var chin := bell(ax/0.064,(p.y-0.021)/0.032)
	var fold := bell(ax/0.045,(p.y-0.045)/0.010)
	var tip := bell(ax/0.023,(p.y-0.130)/0.020)
	var jaw := bell((p.z+0.019)/0.059,(p.y-0.067)/0.036)*smoothstep(0.055,0.102,ax)
	var occiput := smoothstep(0.020,0.148,-p.z)*bell(0.0,(p.y-0.202)/0.17)
	var d := Vector3.ZERO
	d.z = front*(0.014*brow+0.009*forehead-0.003*socket+0.014*cheek+0.012*muzzle+0.021*chin-0.004*fold-0.004*tip)
	d.z -= 0.022*occiput + 0.009*jaw
	d.x = signf(p.x)*(front*(0.009*cheek-0.005*hollow)+0.0045*jaw)
	d.y = -0.011*jaw-0.0018*chin
	return p+d
