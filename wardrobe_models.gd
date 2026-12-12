extends RefCounted

const Catalog = preload("res://wardrobe_catalog.gd")
const Driver = preload("res://character/keeper_rig.gd")
const ATTACHMENT := &"WardrobeCut"
static var cloth: ShaderMaterial
# A small cache allows the player, menu and first-person arms to share mesh
# resources. Retain only a few recently tried-on sets on low-memory machines.
static var patterns: Dictionary = {}

static func material() -> ShaderMaterial:
	if cloth == null:
		cloth = ShaderMaterial.new()
		cloth.shader = preload("res://character/atelier.gdshader")
		cloth.set_shader_parameter("cotton",preload("res://character/cotton_fabric.png"))
		cloth.set_shader_parameter("twill",preload("res://character/twill_fabric.png"))
		cloth.set_shader_parameter("emblem",preload("res://character/keeper_chest_ink.png"))
		cloth.set_shader_parameter("dermis",preload("res://character/keeper_skin_detail.png"))
		cloth.set_shader_parameter("fibre",preload("res://character/outfits/fibre.png"))
	return cloth

static func apply(model: Node3D, id: String, fp_arms: Array = []) -> void:
	id = Catalog.find_outfit(id).id
	if model.get_meta("outfit_id","") == id:
		return
	if not patterns.has(id):
		var pattern := load("res://character/outfits/%s.glb" % id) as PackedScene
		if pattern==null: return
		if patterns.size()>=4: patterns.erase(patterns.keys()[0])
		patterns[id]=pattern
	var source: Node3D = patterns[id].instantiate()
	var hat := source.get_node_or_null("Headwear") as MeshInstance3D
	var fp := not fp_arms.is_empty()
	var parent: Node3D = model if fp else model.get_meta("rig")
	var previous := parent.get_node_or_null("FittedBody")
	var layer := 1
	if fp:
		source.get_node("Skeleton3D/Foundation").free()
		if hat: hat.free()
		layer = fp_arms[0][3][0].layers
	else:
		var head: Node3D = model.get_meta("head_socket")
		var portrait := head.get_node("Portrait").find_child("KeeperPortrait",true,false) as MeshInstance3D
		var pigment := portrait.material_override as ShaderMaterial
		var band := id in ["ronin","festival"]
		pigment.set_shader_parameter("under_crown",hat!=null and not band and id!="bunny")
		pigment.set_shader_parameter("under_band",band)
		var crop := head.get_node("Portrait").find_child("Crop",true,false) as MeshInstance3D
		crop.visible = hat==null or id=="bunny"
		layer = portrait.layers
		var old := head.get_node_or_null(NodePath(String(ATTACHMENT)))
		if old: old.free()
		if hat:
			hat.owner=null
			hat.name=ATTACHMENT
			hat.reparent(head,false)
			hat.layers=layer
			hat.material_override=material().duplicate() if id=="bunny" else material()
	for part: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		part.layers=layer
		part.material_override=material()
		part.extra_cull_margin=1.55
		if fp: part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if previous: previous.free()
	var rig := Driver.new()
	rig.bind(source,model,fp_arms)
	parent.add_child(rig)
	model.set_meta("outfit_id",id)
