extends RefCounted

# Piecewise cubic interpolation with limited tangents. A key that is mid-swing
# carries velocity through the pose. A stop or reversal gets a zero tangent.
static func _slope(a: float, b: float, c: float, left: float, right: float) -> float:
	if (b-a)*(c-b)<=0. or left<=0. or right<=0.: return 0.
	var x:=(b-a)/left
	var y:=(c-b)/right
	return 2.*x*y/(x+y)

static func channel(values: Array, times: Vector4, u: float) -> float:
	var span:=times.z-times.y
	var v0:=span*_slope(values[0],values[1],values[2],times.y-times.x,span)
	var v1:=span*_slope(values[1],values[2],values[3],span,times.w-times.z)
	return lerpf(values[1],values[2],u*u*(3.-2.*u)) + u*(1.-u)*((1.-u)*v0-u*v1)

static func track(k: Array, field: int, times: Vector4, u: float) -> Vector3:
	var v:=Vector3.ZERO
	for j in 3:
		v[j]=channel([k[0][field][j],k[1][field][j],k[2][field][j],k[3][field][j]],times,u)
	return v

# All coordinates here are local to the chest (arm) or pelvis (leg).
# Rotate the pole WITH the target direction, avoiding the old straight-arm
# singularity when a wrist happened to pass through a fixed elbow pole.
static func chain(nodes: Array, reach: Vector3, side: float, arm: bool, touch:=0.) -> Basis:
	var root: Node3D=nodes[0]
	var joint: Node3D=nodes[1]
	var end: Node3D=nodes[2]
	var a:=joint.position.length()
	var b:=end.position.length()
	var length:=clampf(reach.length(),.307 if arm else .493,a+b-.0018)
	var axis:=reach.normalized()
	var ref:=Vector3(0,-.25,1).normalized() if arm else Vector3.DOWN
	var along:=(a*a-b*b+length*length)/(2.*length)
	var depth:=sqrt(maxf(0.,a*a-along*along))
	var guide:=Vector3(.46*side,-1,-.25) if arm else Vector3(.13*side,0,1)
	var pole:=Quaternion(ref,axis)*guide.normalized()
	if arm:
		# Lead from the outside on a reach across the chest or up to the brim.
		var flare:=maxf(touch,.68*(1.-smoothstep(-.31,.02,side*reach.x)))
		var outward:=Vector3(side,-.25,.14).slide(axis)
		pole=(pole+outward*(flare*1.6)).normalized()
	var mid:=axis*along+depth*pole
	var first:=mid.normalized()
	var second:=(axis*length-mid).normalized()
	if arm:
		# Both segments share the same flexion axis. The elbow only closes
		# about that hinge, even if the wrist reaches above the shoulder.
		var x:=second.cross(first).normalized()
		var upper:=Basis(x,-first,first.cross(x))
		var fore:=Basis(x,-second,second.cross(x))
		root.basis=upper
		joint.basis=upper.transposed()*fore
		return fore
	var thigh:=Basis(Quaternion(Vector3.DOWN,first))
	var shin:=Basis(Quaternion(Vector3.DOWN,second))
	root.basis=thigh
	joint.basis=thigh.transposed()*shin
	return shin

# Limit swing independently from pronation. Direct world-space wrist rolls
# used to bend the hand backwards when the actor changed facing.
static func palm(fore: Basis, mark: Vector4, side: float, touch: float, turn: float) -> Basis:
	var guide:=Vector3.DOWN.rotated(Vector3.BACK,deg_to_rad(mark.w))
	var local:=fore.transposed()*guide
	var bend:=Quaternion(Vector3.DOWN,local)
	var limit:=lerpf(.54,.87,touch)
	# If the mark directly opposes the forearm the shortest arc swaps sides.
	# Ease through a neutral hand instead of flipping between bend limits.
	var angle:=bend.get_angle()
	limit*=1.-smoothstep(2.32,PI,angle)
	var swing:=Quaternion.IDENTITY.slerp(bend,minf(1.,limit/maxf(.001,angle)))
	var align:=Basis(swing)
	if touch>0.:
		var axis:=(fore*align).y
		var x:=(fore*align).x
		var goal:=(Vector3.BACK*side).slide(axis)
		# Only steer into the pinch when its direction is defined. If
		# facing away, either half-turn is valid, so retain the authored roll.
		var pull:=smoothstep(.08,.46,goal.length())
		if pull>0.:
			var roll:=x.signed_angle_to(goal.normalized(),axis)
			pull*=1.-smoothstep(1.67,PI,absf(roll))
			turn=lerpf(turn,clampf(roll,-1.39,1.39),smoothstep(.55,1.,touch)*pull)
	return align*Basis(Vector3.UP,turn)

static func ankle(shin: Basis, foot: Vector3, side: float, airborne: float) -> Basis:
	var roll:=clampf((-foot.z+.15)*airborne,0.,.78)
	var goal:=Basis(Vector3.UP,side*.075)*Basis(Vector3.RIGHT,roll)
	var relative:=(shin.transposed()*goal).get_rotation_quaternion()
	return Basis(Quaternion.IDENTITY.slerp(relative,minf(1.,.91/maxf(.001,relative.get_angle()))))
