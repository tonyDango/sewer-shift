extends Node3D

var neck_skin: ShaderMaterial
var rest: Transform3D

func _ready() -> void:
	# The bottom rings were sculpted to the original shirt opening.
	# Hold that position through the new cervical alignment and head turns.
	rest = Transform3D(Basis.IDENTITY.scaled(scale),Vector3(0,2.1245,.006))
	set_notify_local_transform(true)
	_update_bend()

func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and is_node_ready():
		_update_bend()

func _update_bend() -> void:
	if neck_skin:
		neck_skin.set_shader_parameter("collar_from_head", transform.affine_inverse() * rest)
