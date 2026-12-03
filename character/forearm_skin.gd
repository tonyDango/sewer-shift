extends MeshInstance3D

var wrist: Node3D
const REST := Vector3(0,-0.34,0)

func _process(_dt: float) -> void:
	if is_instance_valid(wrist) and is_visible_in_tree():
		var joint := global_transform.affine_inverse()*wrist.global_transform
		var spin := joint.basis.orthonormalized().get_rotation_quaternion()
		if spin.w < 0.0:
			spin = -spin
		var skin := material_override as ShaderMaterial
		skin.set_shader_parameter("wrist_spin",Vector4(spin.x,spin.y,spin.z,spin.w))
		skin.set_shader_parameter("wrist_slide",joint.origin-REST)
