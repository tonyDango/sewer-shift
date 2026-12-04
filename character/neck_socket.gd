extends Node3D

var neck_skin: ShaderMaterial
var rest_pivot: Vector3

func _ready() -> void:
	rest_pivot = position
	set_notify_local_transform(true)
	_update_bend()

func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and is_node_ready():
		_update_bend()

func _update_bend() -> void:
	if neck_skin:
		var turn := basis.orthonormalized()
		neck_skin.set_shader_parameter("head_turn", Transform3D(turn, position-turn*rest_pivot))
