extends RefCounted

const Moves = preload("res://enemy_moves.gd")
static var flare_material: ShaderMaterial
static var outline: ShaderMaterial
static var flare_quad: QuadMesh

static func setup(model: Node3D) -> void:
	if flare_quad == null:
		flare_quad = QuadMesh.new()
		flare_quad.size = Vector2(1.25,1.25)
		flare_material = ShaderMaterial.new()
		flare_material.shader = preload("res://enemy_red_glint.gdshader")
		outline = ShaderMaterial.new()
		outline.shader = preload("res://enemy_red_rim.gdshader")
	var star := MeshInstance3D.new()
	star.name = "ParryGlint"
	star.mesh = flare_quad
	star.material_override = flare_material
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.layers = 8
	star.visible = false
	star.extra_cull_margin = 2.0
	star.position = Vector3(0,1.13,0.33)*float(model.get_meta("size"))
	model.add_child(star)
	model.set_meta("flare",star)
	model.set_meta("red",false)
	var puppet := model.get_meta("puppet") as Node3D
	var body_mesh := puppet.get_child(0) as MeshInstance3D
	model.set_meta("skin_mesh",body_mesh)

static func set_red(model: Node3D, enabled: bool) -> void:
	if bool(model.get_meta("red",false)) == enabled:
		return
	model.set_meta("red",enabled)
	(model.get_meta("flare") as MeshInstance3D).visible = enabled
	(model.get_meta("skin_mesh") as MeshInstance3D).material_overlay = outline if enabled else null

static func neutral(model: Node3D) -> void:
	set_red(model,false)
	var puppet := model.get_meta("puppet") as Node3D
	puppet.rotation = Vector3.ZERO
	puppet.position = Vector3.ZERO
	puppet.scale = Vector3.ONE*float(model.get_meta("size"))
	for limb: Node3D in model.get_meta("appendages",[]):
		limb.rotation = Vector3.ZERO
		limb.scale = Vector3.ONE

static func pose(model: Node3D, attack: Dictionary, elapsed: float, beat_index: int, stagger: float) -> void:
	var puppet := model.get_meta("puppet") as Node3D
	var mag := float(model.get_meta("size"))
	var attachments: Array = model.get_meta("appendages",[])
	if stagger > 0.0:
		set_red(model,false)
		puppet.position.y = 0.03*mag
		puppet.rotation = Vector3(-0.31,0.0,0.18+0.045*sin(stagger*24.0))
		puppet.scale = Vector3(1.10,0.78,1.10)*mag
		return
	var beats: Array = attack.beats
	var n := mini(beat_index,beats.size()-1)
	var b: Array = beats[n]
	var last_contact := float(beats[n-1][Moves.AT]) if n > 0 else 0.0
	var contact := float(b[Moves.AT])
	var progress := clampf((elapsed-last_contact)/maxf(0.01,contact-last_contact),0.0,1.0)
	var remaining := contact-elapsed
	var red: bool = beat_index < beats.size() and b[Moves.GUARD] == Moves.Guard.RED and remaining <= Moves.RED_WINDOW
	set_red(model,red)
	if red:
		var star := model.get_meta("flare") as MeshInstance3D
		star.scale = Vector3.ONE*(1.0+0.34*clampf(remaining/Moves.RED_WINDOW,0,1))*clampf(mag,0.82,1.6)
	var swing := smoothstep(0.65,1.0,progress)
	var recovery := 1.0-smoothstep(0.0,float(attack.rest),maxf(0.0,elapsed-float(beats[-1][Moves.AT])))
	var coil := sin(progress*PI)*recovery
	var angle := Vector3.ZERO
	var lift := 0.0
	var compress := 0.0
	match String(attack.style):
		"cut","hook","royal":
			var side := -1.0 if n%2 else 1.0
			angle = Vector3(-0.18*coil,side*(0.85*coil-0.68*swing),side*(0.23*coil-0.19*swing))
			lift = 0.18*coil
			for i in attachments.size():
				var limb := attachments[i] as Node3D
				var hand := -1.0 if i == 0 else 1.0
				limb.rotation = Vector3(-0.42*coil,hand*(0.64*coil-1.70*swing)*recovery,hand*(0.75*coil-0.29*swing)*recovery)
		"dash","bore":
			angle.x = -0.32*coil + 0.32*swing
			compress = 0.18*coil
			if not attachments.is_empty():
				(attachments[0] as Node3D).rotation.z = elapsed*(8.0 + 22.0*swing)
		"vault","stamp":
			var flight := clampf((progress-0.30)/0.70,0.0,1.0)
			lift = (4.0*flight*(1.0-flight))*(1.72 if attack.style=="vault" else 0.32)
			compress = 0.36*sin(clampf(progress/0.30,0,1)*PI) + 0.26*swing
			angle.x = -0.12*coil+0.20*swing
			for limb: Node3D in attachments:
				limb.scale.y = 1.0 - 0.49*compress + 0.19*sin(flight*PI)
		"spit":
			angle.x = -0.29*coil+0.40*swing
			compress = -0.20*coil+0.12*swing
		_:
			lift = 0.36*coil
			angle.x = -0.34*coil+0.34*swing
			compress = 0.24*coil
	puppet.rotation = angle*recovery
	puppet.position.y = lift*mag*recovery
	puppet.scale = Vector3(1.0+compress*0.49,1.0-compress,1.0+compress*0.30)*mag
