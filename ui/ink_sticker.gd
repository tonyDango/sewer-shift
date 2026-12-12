extends RefCounted

const SCHOOLS:=["P","L","F","I","W","R","M","H","G","O","D","V"]
const SHEET=preload("res://ui/stickers.png")

static func stamp(u,parent:Control,r:Rect2,id:String) -> void:
	var cell:=SCHOOLS.find(id)
	if cell<0:
		u.route_seal(parent,r.grow(-15),id)
		return
	var t:=TextureRect.new()
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var atlas:=AtlasTexture.new()
	atlas.atlas=SHEET
	var extent:=SHEET.get_size()/Vector2(4,3)
	atlas.region=Rect2(Vector2(cell%4,cell/4)*extent,extent)
	# Uneven gutters on the third row, especially between the drone and scarf.
	if cell>=8:
		var cuts:Array=[[0,221],[222,438],[441,658],[649,890]][cell-8]
		var pixel:=SHEET.get_size()/Vector2(890,668)
		atlas.region=Rect2(Vector2(cuts[0],444)*pixel,Vector2(cuts[1]-cuts[0],224)*pixel)
	atlas.filter_clip=true
	t.texture=atlas
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://ui/sticker.gdshader")
	mat.set_shader_parameter("cell",cell)
	t.material=mat
	u._place(t,parent,r)
