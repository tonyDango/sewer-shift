extends RefCounted

# Shared by the prop sockets and the skinned hands. The frame follows
# the shaft so that pronating a wrist never changes the finger contacts.
static func axis(side: float) -> Vector3:
	return Vector3(side*.23,.16,.94).normalized()

static func centre(side: float, wide := 0.) -> Vector3:
	return Vector3(side*(-.028-.008*wide),-.097,.016)

static func frame(direction: Vector3, shaft: Vector3) -> Basis:
	var y := -direction.normalized()
	var x := y.cross(shaft).normalized()
	return Basis(x,y,x.cross(y))

# Points in the shaft frame, across, above and along the handle.
# The little finger sits slightly higher than the other three.
static func contact(digit: int, wide: float) -> PackedVector3Array:
	if digit==4:
		return PackedVector3Array([
			Vector3(.008,.072,.014),
			Vector3(-.019,.040,.050),
			Vector3(-.034-.007*wide,.006,.044),
			Vector3(-.033-.007*wide,-.022,.025)])
	var z: float = [-.042,-.017,.010,.037][digit]
	var shortness: float = [.008,.001,0.,.002][digit]
	var r := .007*wide
	return PackedVector3Array([
		Vector3(.039+r,.008+shortness,z),
		Vector3(.027+r,-.033+shortness-.55*r,z),
		Vector3(-.002+r,-.036-r,z),
		Vector3(-.023+r,-.022-1.36*r,z)])

static func bind(bones: Skeleton3D, suffix: String, side: float, wide: float, pinch:=false) -> Array:
	var wrist := bones.find_bone("Wrist"+suffix)
	var palm := bones.find_bone("Palm"+suffix)
	var base := bones.get_bone_global_rest(wrist).origin
	var shaft := axis(side)
	var across := Vector3.UP.cross(shaft).normalized()
	var above := shaft.cross(across)
	var hold := Transform3D(Basis(side*across,above,shaft),centre(side,wide))
	var anchors := []
	var metacarpal := bones.get_bone_global_rest(palm).origin-base
	var cup := Basis(Vector3.UP,.17*side)*Basis(Vector3.BACK,.084*side)
	anchors.append([palm,Transform3D(Basis.IDENTITY,metacarpal),Transform3D(cup,cup*metacarpal)])
	for i in 5:
		var pts := contact(i,wide)
		var parent := Vector3.ZERO
		var last := Vector3.ZERO
		var bend := Basis.IDENTITY
		for j in 3:
			var idx := bones.find_bone("Digit"+suffix+str(i)+str(j))
			var start := bones.get_bone_global_rest(idx).origin-base
			var next := bones.find_bone("Digit"+suffix+str(i)+str(mini(j+1,2)))
			var delta := bones.get_bone_rest(next).origin
			var position := start if j==0 else last+bend*(start-parent)
			if i==4:
				var opposition:float = [.17,.26,.21][j] if pinch else [.072,.115,.152][j]
				bend *= Basis(Vector3.RIGHT,opposition)*Basis(Vector3.BACK,-side*(.095 if pinch else .045))
			else:
				var curl: float = [[.24,.48,.28],[.19,.42,.24],[.15,.36,.19],[.112,.29,.15]][i][j]
				if pinch: curl=[[.55,.88,.42],[.40,.76,.42],[.24,.41,.23],[.048,.094,.09]][i][j]
				if j==0: bend=Basis(Vector3.RIGHT,(i-1.5)*.054)
				bend *= Basis(Vector3.BACK,-side*curl)
			var closed := hold*pts[j]
			var dir := (hold*pts[j+1]-closed).normalized()
			var rotation := frame(dir,shaft)*frame(delta,Vector3.BACK).transposed()
			if i==4:
				rotation = Basis(Quaternion(delta.normalized(),dir))
				rotation = Basis(dir,side*.54*(j*.5))*rotation
			anchors.append([idx, Transform3D(bend,position),Transform3D(rotation,closed)])
			parent=start
			last=position
	return anchors
