extends RefCounted

const Catalog = preload("res://wardrobe_catalog.gd")
const Body = preload("res://keeper_body.gd")
const ATTACHMENT := &"WardrobeCut"
const LEG_SOCKETS := ["Hip", "Knee", "Ankle"]

# Cache only outfits that have been tried on. Their immutable meshes and PBR
# materials can be shared by the menu mannequin, player, and first-person arms.
static var patterns: Dictionary = {}
static var capped_groom: ShaderMaterial
static var shoe_materials: Dictionary = {}

static func _pattern(id: String) -> Dictionary:
	if id == Catalog.DEFAULT_ID:
		return {}
	if not patterns.has(id):
		var scene := load("res://character/outfits/%s.glb" % id) as PackedScene
		if not scene:
			return {}
		var source := scene.instantiate()
		var segments := {}
		for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			segments[String(part.name)] = part.mesh
		source.free()
		patterns[id] = segments
	return patterns[id]

static func _attach(parent: Node3D, mesh: Mesh, reference: MeshInstance3D) -> void:
	var garment := parent.get_node_or_null(NodePath(String(ATTACHMENT))) as MeshInstance3D
	if mesh == null:
		if garment != null:
			garment.free()
		return
	if garment == null:
		garment = MeshInstance3D.new()
		garment.name = ATTACHMENT
		parent.add_child(garment)
	else:
		for slot in garment.get_surface_override_material_count():
			garment.set_surface_override_material(slot, null)
	garment.layers = reference.layers
	garment.cast_shadow = reference.cast_shadow
	garment.mesh = mesh

static func _pants_color(outfit: Dictionary) -> Color:
	match outfit.id:
		"relay", "festival", "regent", "diver":
			return Color(outfit.primary).darkened(0.13)
		"pilot":
			return Color("#A68D67")
		_:
			return Color(outfit.secondary)

static func _shoe(node: MeshInstance3D, id: String, color: Color) -> void:
	if not node.has_meta("original_shoe"):
		node.set_meta("original_shoe", node.material_override)
	var base := node.get_meta("original_shoe") as ShaderMaterial
	if id == Catalog.DEFAULT_ID:
		node.material_override = base
		return
	var key := "%s:%s" % [base.get_instance_id(), color.to_html()]
	if not shoe_materials.has(key):
		var dyed := base.duplicate() as ShaderMaterial
		dyed.set_shader_parameter("dye",color)
		shoe_materials[key] = dyed
	node.material_override = shoe_materials[key]

static func apply(model: Node3D, id: String) -> void:
	var outfit := Catalog.find_outfit(id)
	id = outfit.id
	if model.get_meta("outfit_id","") == id:
		return
	var pieces := _pattern(id)
	var original := pieces.is_empty()
	var upper: Node3D = model.get_meta("upper")
	var tee := upper.get_node("CottonTee") as MeshInstance3D
	var head: Node3D = model.get_meta("head_socket")
	var hair := head.get_node("Portrait/CombedShortHair") as MeshInstance3D
	if not hair.has_meta("uncapped"):
		hair.set_meta("uncapped",hair.material_override)
	var loose: ShaderMaterial = hair.get_meta("uncapped")
	if pieces.has("Headwear") and id not in ["ronin","festival"]:
		if capped_groom == null:
			capped_groom = loose.duplicate() as ShaderMaterial
			capped_groom.set_shader_parameter("under_crown",true)
		hair.material_override = capped_groom
	else:
		hair.material_override = loose
	_attach(head,pieces.get("Headwear"),head.get_node("Portrait/FittedFace"))
	tee.visible = original
	_attach(upper,pieces.get("Body"),tee)
	apply_arms(model.get_meta("arms"), id)
	var dye := Body.TROUSER if original else _pants_color(outfit)
	var cargo_legs := original or id in ["pilot", "rescue", "polar", "signal"]
	var gusset: MeshInstance3D = model.get_meta("rig").get_node("TrouserGusset")
	(gusset.material_override as ShaderMaterial).set_shader_parameter("dye", dye)
	var legs: Array = model.get_meta("legs")
	for i in legs.size():
		var leg: Array = legs[i]
		var side := "L" if i == 0 else "R"
		var trousers := leg[0].get_node("ArticulatedTrouserLeg") as MeshInstance3D
		var cuff := leg[1].get_node("TrouserTurnup") as MeshInstance3D
		trousers.visible = cargo_legs
		cuff.visible = cargo_legs
		(leg[3] as ShaderMaterial).set_shader_parameter("dye",dye)
		(cuff.material_override as ShaderMaterial).set_shader_parameter("dye",dye)
		for j in LEG_SOCKETS.size():
			_attach(leg[j],pieces.get(LEG_SOCKETS[j]+side),trousers)
		if not cargo_legs:
			# Base and custom trousers share this character's knee correction.
			var tailored := leg[0].get_node("WardrobeCut") as MeshInstance3D
			for slot in tailored.mesh.get_surface_count():
				if tailored.mesh.surface_get_material(slot).resource_name == "pants":
					tailored.set_surface_override_material(slot, leg[3])
		var ankle: Node3D = leg[2]
		var trainer_visible := not pieces.has("Ankle"+side)
		for item in ankle.get_children():
			if item is MeshInstance3D and item.name != ATTACHMENT:
				item.visible = trainer_visible
		for name in ["MeshRunnerUpper","SuedeToeGuard","RearSuedeCounter","QuarterOverlay","HeelStabilizer"]:
			var shade := dye.darkened(0.31) if name=="MeshRunnerUpper" else Color(outfit.secondary).darkened(0.19)
			if name=="QuarterOverlay":
				shade = Color(outfit.trim).darkened(0.12)
			_shoe(ankle.get_node(name), id, shade)
	model.set_meta("outfit_id",id)

static func apply_arms(arms: Array, id: String) -> void:
	var pieces := _pattern(Catalog.find_outfit(id).id)
	for arm: Array in arms:
		var sleeve := arm[0].get_node("DropShoulderSleeve") as MeshInstance3D
		var forearm := arm[1].get_node("Forearm") as MeshInstance3D
		var side := "L" if float(arm[4].get_shader_parameter("sleeve_side")) < 0 else "R"
		sleeve.visible = pieces.is_empty()
		forearm.visible = pieces.is_empty() or id in ["ronin", "festival"]
		_attach(arm[0],pieces.get("Shoulder"+side),sleeve)
		_attach(arm[1],pieces.get("Elbow"+side),forearm)
