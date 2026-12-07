extends Node3D
# Open cylinder and low feathered skirt share a UV seam. The upper rim is
# transparent; the bright hem pins the same radius the damage rule measures.
func _ready() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 128:
		for q:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var u:=(j+q.x)/128.
			st.set_uv(Vector2(u,q.y))
			st.add_vertex(Vector3(cos(u*TAU),.035+q.y*5.2,sin(u*TAU)))
	var skin:=MeshInstance3D.new()
	skin.mesh=st.commit()
	var dye:=ShaderMaterial.new()
	dye.shader=preload("res://night_boundary.gdshader")
	skin.material_override=dye
	skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skin)
